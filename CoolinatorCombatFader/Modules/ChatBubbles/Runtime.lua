local _, addon = ...

addon.ChatBubbles = addon.ChatBubbles or {}
local Runtime = {}
addon.ChatBubbles.Runtime = Runtime

local queue = {}
local states = setmetatable({}, { __mode = "k" })
local QUEUE_TTL = 2

local function IsSecret(value)
  return _G.issecretvalue and _G.issecretvalue(value)
end

local function SafeString(value)
  if type(value) ~= "string" or IsSecret(value) then return nil end
  return value
end

local function Normalize(text)
  text = SafeString(text)
  if not text then return nil end
  return text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
end

function Runtime.ClearQueue()
  for index = #queue, 1, -1 do queue[index] = nil end
end

function Runtime.Enqueue(event, message, sender, guid, now)
  message = SafeString(message)
  if not message or message == "" then return false end
  queue[#queue + 1] = {
    event = event, message = message, normalized = Normalize(message),
    sender = SafeString(sender), guid = SafeString(guid), timestamp = tonumber(now) or 0,
  }
  return true
end

function Runtime.ExpireQueue(now)
  now = tonumber(now) or 0
  for index = #queue, 1, -1 do
    if now - (queue[index].timestamp or 0) > QUEUE_TTL then table.remove(queue, index) end
  end
end

function Runtime.MatchMessage(text, now)
  Runtime.ExpireQueue(now)
  local normalized = Normalize(text)
  if not normalized then return nil end
  for index, entry in ipairs(queue) do
    if entry.normalized == normalized then
      table.remove(queue, index)
      return entry
    end
  end
  return nil
end

function Runtime.TakeNext(now)
  Runtime.ExpireQueue(now)
  if #queue == 0 then return nil end
  return table.remove(queue, 1)
end

function Runtime.GetState(container)
  local state = states[container]
  if not state then
    state = { reveal = {} }
    states[container] = state
  end
  return state
end

function Runtime.ResetState(state)
  state.message = nil
  state.senderInfo = nil
  state.bubbleFrame = nil
  state.blizzardString = nil
  addon.ChatBubbles.Reveal.Reset(state.reveal)
end

function Runtime.ResetContainer(container)
  local state = states[container]
  if not state then return end
  if state.blizzardString and state.blizzardString.SetAlpha then state.blizzardString:SetAlpha(1) end
  addon.ChatBubbles.Style.Hide(state)
  Runtime.ResetState(state)
end

function Runtime.ResetAll()
  for container in pairs(states) do Runtime.ResetContainer(container) end
end

function Runtime.IsExternalNBubbleLoaded()
  if _G.C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded("nBubble") end
  return _G.IsAddOnLoaded and IsAddOnLoaded("nBubble") or false
end

local function FindBubbleParts(frame, visited, depth)
  if not frame or depth > 8 or visited[frame] then return nil end
  visited[frame] = true
  if frame.String and frame.String.GetObjectType and frame.String:GetObjectType() == "FontString" then
    return frame, frame.String
  end
  if frame.GetRegions then
    for _, region in ipairs({ frame:GetRegions() }) do
      if region and region ~= frame.CombatFaderChatBubbleOverlay and region.GetObjectType and region:GetObjectType() == "FontString" then
        return region.GetParent and region:GetParent() or frame, region
      end
    end
  end
  if frame.GetChildren then
    for _, child in ipairs({ frame:GetChildren() }) do
      local bubbleFrame, fontString = FindBubbleParts(child, visited, depth + 1)
      if fontString then return bubbleFrame, fontString end
    end
  end
  return nil
end

local function GetFontText(fontString)
  if not fontString or not fontString.GetText then return nil end
  local ok, text = pcall(fontString.GetText, fontString)
  if ok then return SafeString(text) end
  return nil
end

function Runtime.ProcessContainer(container, moduleDB, now)
  local bubbleFrame, blizzardString = FindBubbleParts(container, {}, 0)
  if not bubbleFrame or not blizzardString then return false end
  local state = Runtime.GetState(container)
  local visibleText = GetFontText(blizzardString)
  local entry = Runtime.MatchMessage(visibleText, now)
  if not entry and (not visibleText or visibleText == "" or visibleText == "...") then
    entry = Runtime.TakeNext(now)
  end
  local message = entry and entry.message or visibleText
  if not message or message == "" then return false end

  if not addon.ChatBubbles.Style.Ensure(state, container, bubbleFrame, blizzardString) then return false end
  state.bubbleFrame, state.blizzardString = bubbleFrame, blizzardString
  if not state.hideHooked and bubbleFrame.HookScript then
    state.hideHooked = true
    bubbleFrame:HookScript("OnHide", function() Runtime.ResetContainer(container) end)
  end
  if not state.containerHideHooked and container.HookScript and container ~= bubbleFrame then
    state.containerHideHooked = true
    container:HookScript("OnHide", function() Runtime.ResetContainer(container) end)
  end
  if state.message ~= message then
    state.message = message
    state.senderInfo = addon.ChatBubbles.Sender.Resolve(entry and entry.sender, entry and entry.guid)
    addon.ChatBubbles.Reveal.Start(state.reveal, message, now)
  elseif entry then
    state.senderInfo = addon.ChatBubbles.Sender.Resolve(entry.sender, entry.guid)
  end
  addon.ChatBubbles.Style.Apply(state, moduleDB, bubbleFrame, blizzardString)
  local displayText = message
  if moduleDB.textRevealEnabled then
    displayText = addon.ChatBubbles.Reveal.GetText(state.reveal, now, moduleDB.revealSpeed, moduleDB.revealMaxDuration)
  end
  addon.ChatBubbles.Style.SetText(state, displayText)
  addon.ChatBubbles.Style.ApplySender(state, moduleDB, state.senderInfo)
  blizzardString:SetAlpha(0)
  return true
end

function Runtime.ProcessAll(moduleDB, now)
  if Runtime.IsExternalNBubbleLoaded() then Runtime.ResetAll(); return false, "external" end
  if not moduleDB.enabled then Runtime.ResetAll(); return false, "disabled" end
  local inInstance, instanceType = IsInInstance()
  local inDelve = false
  if _G.C_PartyInfo and C_PartyInfo.IsDelveInProgress then
    local ok, active = pcall(C_PartyInfo.IsDelveInProgress)
    inDelve = ok and active and true or false
  end
  if addon.ChatBubbles.Style.ShouldHideForInstance(moduleDB, inInstance, instanceType, inDelve) then Runtime.ResetAll(); return false, "zone" end
  if not _G.C_ChatBubbles or not C_ChatBubbles.GetAllChatBubbles then return false, "api" end
  local ok, bubbles = pcall(C_ChatBubbles.GetAllChatBubbles, false)
  if not ok or type(bubbles) ~= "table" then return false, "api" end
  for _, container in pairs(bubbles) do
    pcall(Runtime.ProcessContainer, container, moduleDB, now)
  end
  return true
end
