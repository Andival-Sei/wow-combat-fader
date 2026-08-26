local _, addon = ...

addon.ChatBubbles = addon.ChatBubbles or {}
local Style = {}
addon.ChatBubbles.Style = Style

local BACKGROUND = "Interface\\Tooltips\\UI-Tooltip-Background"
local BORDER = "Interface\\Tooltips\\UI-Tooltip-Border"
local TAIL = "Interface\\Tooltips\\CHATBUBBLE-TAIL"

function Style.GetBackdropSpec(edgeSize)
  return { bgFile = BACKGROUND, edgeFile = BORDER, tile = true, tileSize = 16, edgeSize = edgeSize or 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
end

function Style.GetTailTexture() return TAIL end

function Style.ShouldHideForInstance(db, inInstance, instanceType, inDelve)
  if not inInstance then return false end
  if db.hideInRaids and instanceType == "raid" then return true end
  if db.hideInInstances and instanceType == "party" then return true end
  if db.hideInInstances and instanceType == "scenario" and not inDelve then return true end
  return false
end

local function OutlineFlag(value)
  if value == "THICK" then return "THICKOUTLINE" end
  if value == "NORMAL" then return "OUTLINE" end
  return ""
end

local function SetFont(fontString, path, size, outline)
  if not fontString or not fontString.SetFont then return end
  if addon.ChatBubbles.Options and addon.ChatBubbles.Options.ResolveFont then
    path = addon.ChatBubbles.Options.ResolveFont(path)
  end
  pcall(fontString.SetFont, fontString, path or "Fonts\\FRIZQT___CYR.TTF", size or 12, OutlineFlag(outline))
end

function Style.Ensure(state, container, bubbleFrame, blizzardString)
  if state.overlay then return true end
  if not bubbleFrame or not bubbleFrame.CreateFontString or not blizzardString then return false end

  local overlay = bubbleFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  overlay:SetPoint("TOPLEFT", blizzardString, "TOPLEFT", 0, 0)
  overlay:SetPoint("BOTTOMRIGHT", blizzardString, "BOTTOMRIGHT", 0, 0)
  overlay:SetWordWrap(true)
  overlay:SetNonSpaceWrap(false)
  overlay:SetMaxLines(0)
  overlay:Hide()
  bubbleFrame.CombatFaderChatBubbleOverlay = overlay
  state.overlay = overlay
  state.originalScale = bubbleFrame.GetScale and bubbleFrame:GetScale() or 1
  state.nativeTextures = {}

  local chrome = CreateFrame("Frame", nil, bubbleFrame, "BackdropTemplate")
  chrome:SetFrameLevel(math.max(0, (bubbleFrame:GetFrameLevel() or 1) - 1))
  state.chrome = chrome

  local bridge = chrome:CreateTexture(nil, "ARTWORK", nil, 1)
  bridge:SetColorTexture(0.035, 0.028, 0.018, 1)
  bridge:SetSize(24, 6)
  state.tailBridge = bridge

  local tail = bubbleFrame.Tail
  if tail then
    state.usesNativeTail = true
    state.nativeTailTexture = tail.GetTexture and tail:GetTexture() or nil
    state.nativeTailAlpha = tail.GetAlpha and tail:GetAlpha() or 1
    state.nativeTailWidth = tail.GetWidth and tail:GetWidth() or 28
    state.nativeTailHeight = tail.GetHeight and tail:GetHeight() or 28
    state.nativeTailShown = tail.IsShown and tail:IsShown() or true
  else
    tail = chrome:CreateTexture(nil, "ARTWORK", nil, 0)
    tail:SetPoint("TOP", chrome, "BOTTOM", 0, 1)
  end
  tail:SetTexture(TAIL)
  tail:SetSize(28, 28)
  state.tail = tail
  bridge:SetPoint("CENTER", tail, "TOP", 0, -1)

  local senderFrame = CreateFrame("Frame", nil, bubbleFrame, "BackdropTemplate")
  senderFrame:SetSize(160, 24)
  local iconFrame = CreateFrame("Frame", nil, senderFrame, "BackdropTemplate")
  iconFrame:SetSize(16, 16)
  iconFrame:SetPoint("LEFT", 0, 0)
  iconFrame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  local icon = iconFrame:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  local iconMask = iconFrame:CreateMaskTexture()
  iconMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  iconMask:SetAllPoints(icon)
  local senderText = senderFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  senderText:SetPoint("LEFT", iconFrame, "RIGHT", 5, 0)
  state.senderFrame, state.iconFrame, state.icon, state.iconMask, state.senderText = senderFrame, iconFrame, icon, iconMask, senderText
  return true
end

local function CaptureAndSuppressNativeTextures(state, bubbleFrame, blizzardString)
  if not bubbleFrame or not bubbleFrame.GetRegions then return end
  for _, region in ipairs({ bubbleFrame:GetRegions() }) do
    if region ~= blizzardString and region ~= state.overlay and region ~= state.tail and region.GetObjectType and region:GetObjectType() == "Texture" and region.SetAlpha then
      local known = false
      for _, item in ipairs(state.nativeTextures) do if item.region == region then known = true break end end
      if not known then
        state.nativeTextures[#state.nativeTextures + 1] = { region = region, alpha = region.GetAlpha and region:GetAlpha() or 1 }
      end
      region:SetAlpha(0)
    end
  end
end

function Style.Apply(state, db, bubbleFrame, blizzardString)
  if not state.overlay then return end
  CaptureAndSuppressNativeTextures(state, bubbleFrame, blizzardString)
  bubbleFrame:SetScale(db.scale or 0.8)
  local padding = db.padding or 10
  local edgeSize = math.max(1, math.min(20, db.borderSize or 12))
  if state.edgeSize ~= edgeSize then
    state.chrome:SetBackdrop(Style.GetBackdropSpec(edgeSize))
    state.edgeSize = edgeSize
  end
  state.chrome:ClearAllPoints()
  state.chrome:SetPoint("TOPLEFT", blizzardString, "TOPLEFT", -padding, padding)
  state.chrome:SetPoint("BOTTOMRIGHT", blizzardString, "BOTTOMRIGHT", padding, -padding)
  local bg = db.backgroundColor or { 0.035, 0.028, 0.018, 0.82 }
  local bd = db.borderColor or { 0.72, 0.55, 0.28, 0.9 }
  state.chrome:SetBackdropColor(bg[1], bg[2], bg[3], db.showBackground == false and 0 or (bg[4] or 1))
  state.chrome:SetBackdropBorderColor(bd[1], bd[2], bd[3], db.showBorder == false and 0 or (bd[4] or 1))
  state.chrome:Show()
  state.tail:SetShown(db.showTail ~= false and db.showBorder ~= false)
  state.tailBridge:SetShown(db.showTail ~= false and db.showBorder ~= false)
  state.tail:SetVertexColor(bd[1], bd[2], bd[3], bd[4] or 1)
  state.tailBridge:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
  SetFont(state.overlay, db.messageFont, db.messageFontSize, db.fontOutline)
  state.overlay:SetJustifyH(db.textCentered and "CENTER" or "LEFT")
  if db.fontShadow then
    state.overlay:SetShadowColor(0, 0, 0, 1)
    state.overlay:SetShadowOffset(1, -1)
  else
    state.overlay:SetShadowColor(0, 0, 0, 0)
  end
end

function Style.SetText(state, text)
  state.overlay:SetText(text or "")
  state.overlay:Show()
end

local profileColors = {
  gold = { 0.85, 0.66, 0.25, 1 }, class = { 0.5, 0.5, 0.5, 1 }, silver = { 0.7, 0.75, 0.8, 1 },
  mythic = { 0.75, 0.35, 0.95, 1 }, void = { 0.25, 0.12, 0.4, 1 }, dark = { 0.08, 0.08, 0.08, 1 },
  faction = { 0.65, 0.45, 0.2, 1 }, none = { 0, 0, 0, 0 },
}

local function SetClassIcon(texture, classToken, profile)
  local rondoTexture = (profile.id == "rondo" or profile.id:find("^jiberish_")) and addon.ChatBubbles.Sender.GetClassIconTexture(classToken)
  if rondoTexture then
    texture:SetTexture(rondoTexture)
    texture:SetTexCoord(0, 1, 0, 1)
    return true
  end
  texture:SetTexture("Interface\\WorldStateFrame\\Icons-Classes")
  local coords = classToken and _G.CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken]
  if coords then
    local inset = profile.crop or 0
    texture:SetTexCoord(coords[1] + inset, coords[2] - inset, coords[3] + inset, coords[4] - inset)
  else
    texture:SetTexCoord(0, 1, 0, 1)
  end
  return false
end

function Style.ApplySender(state, db, senderInfo)
  if not db.showSender or not senderInfo or senderInfo.name == "" then
    state.senderFrame:Hide()
    return
  end
  local Sender = addon.ChatBubbles.Sender
  local color = senderInfo.isNpc and (db.npcColor or { 1, 0.8, 0, 1 }) or (db.playerColor or { 1, 1, 1, 1 })
  if db.useClassColors and not senderInfo.isNpc then color = Sender.ClassColor(senderInfo.class, color) end
  state.senderText:SetText(senderInfo.name)
  state.senderText:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  SetFont(state.senderText, db.senderFont, db.senderFontSize, db.fontOutline)
  local iconSize = db.iconSize or 16
  state.iconFrame:SetSize(iconSize, iconSize)
  state.icon:ClearAllPoints()
  state.icon:SetAllPoints()
  local profile = Sender.GetIconProfile(db.showIcon == false and "none" or db.iconMode)
  local showIcon = Sender.ShouldShowIcon(senderInfo, profile.id, db.showIcon ~= false, db.showQuestIcon)
  state.icon:RemoveMaskTexture(state.iconMask)
  if senderInfo.isNpc and senderInfo.isQuest and db.showQuestIcon ~= false then
    state.icon:SetTexture(Sender.QUEST_TEXTURE)
    state.icon:SetTexCoord(0, 1, 0, 1)
  elseif profile.id == "role" then
    state.icon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
    local role = senderInfo.role
    if role == "TANK" then state.icon:SetTexCoord(0, 19/64, 22/64, 41/64)
    elseif role == "HEALER" then state.icon:SetTexCoord(20/64, 39/64, 1/64, 20/64)
    else state.icon:SetTexCoord(20/64, 39/64, 22/64, 41/64) end
  elseif profile.id == "faction" then
    state.icon:SetTexture(senderInfo.faction == "Horde" and "Interface\\TargetingFrame\\UI-PVP-Horde" or "Interface\\TargetingFrame\\UI-PVP-Alliance")
    state.icon:SetTexCoord(0, 1, 0, 1)
  else
    local usedRondo = SetClassIcon(state.icon, senderInfo.class, profile)
    if profile.shape == "round" and not usedRondo then state.icon:AddMaskTexture(state.iconMask) end
  end
  local border = profileColors[profile.border] or profileColors.none
  if profile.shape == "round" then border = profileColors.none end
  if senderInfo.isQuest then border = profileColors.none end
  state.iconFrame:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
  state.iconFrame:SetShown(showIcon)
  state.senderText:ClearAllPoints()
  state.senderText:SetPoint("LEFT", showIcon and state.iconFrame or state.senderFrame, showIcon and "RIGHT" or "LEFT", showIcon and 5 or 0, 0)
  state.senderFrame:ClearAllPoints()
  state.senderFrame:SetPoint("BOTTOM", state.chrome, "TOP", db.senderOffsetX or 2, db.senderOffsetY or -13)
  local textWidth = state.senderText.GetStringWidth and state.senderText:GetStringWidth() or 120
  state.senderFrame:SetWidth(math.max(80, textWidth + (showIcon and iconSize + 8 or 4)))
  state.senderFrame:Show()
end

function Style.Hide(state)
  for _, region in ipairs({ state.overlay, state.chrome, state.tailBridge, state.senderFrame }) do
    if region and region.Hide then region:Hide() end
  end
  if state.tail then
    if state.usesNativeTail then
      state.tail:SetTexture(state.nativeTailTexture)
      state.tail:SetAlpha(state.nativeTailAlpha or 1)
      state.tail:SetSize(state.nativeTailWidth or 28, state.nativeTailHeight or 28)
      state.tail:SetShown(state.nativeTailShown ~= false)
    else
      state.tail:Hide()
    end
  end
  for _, item in ipairs(state.nativeTextures or {}) do
    if item.region and item.region.SetAlpha then item.region:SetAlpha(item.alpha or 1) end
  end
  if state.bubbleFrame and state.bubbleFrame.SetScale then state.bubbleFrame:SetScale(state.originalScale or 1) end
end
