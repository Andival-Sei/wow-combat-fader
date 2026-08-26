local _, addon = ...

local Runtime = addon.ChatBubbles.Runtime
local Migration = addon.ChatBubbles.Migration
local Options = addon.ChatBubbles.Options

local module = {
  id = "chatbubbles",
  title = "Пузыри чата",
  description = "Самостоятельные Blizzlike-пузыри без зависимости от nBubble.",
  optionsHeight = 720,
  defaults = {
    enabled = true, hideInInstances = true, hideInRaids = true, scale = 0.8, padding = 10,
    showBackground = true, backgroundColor = { 0.035, 0.028, 0.018, 0.82 },
    showBorder = true, borderColor = { 0.72, 0.55, 0.28, 0.9 }, borderSize = 12, showTail = true,
    textRevealEnabled = true, revealSpeed = 22, revealMaxDuration = 2.2,
    messageFont = "Friz Quadrata TT", messageFontSize = 12, textCentered = false,
    fontShadow = true, fontOutline = "NORMAL", showSender = true, useClassColors = true,
    playerColor = { 1, 1, 1, 1 }, npcColor = { 1, 0.8, 0, 1 },
    senderFont = "Friz Quadrata TT", senderFontSize = 12, senderOffsetX = 2, senderOffsetY = -13,
    showIcon = true, showQuestIcon = true, iconMode = "rondo", iconSize = 16,
    showMinimapIcon = true, debug = false, importVersion = 0, optionsTab = 1,
  },
  events = {
    CHAT_MSG_SAY = true, CHAT_MSG_YELL = true, CHAT_MSG_PARTY = true,
    CHAT_MSG_MONSTER_SAY = true, CHAT_MSG_MONSTER_YELL = true, CHAT_MSG_MONSTER_PARTY = true,
    PLAYER_ENTERING_WORLD = true,
  },
}

local updateElapsed = 0

local function ImportIfAvailable(moduleDB, force)
  if type(_G.nBubbleDB) ~= "table" then return false end
  return Migration.Import(nBubbleDB, moduleDB, force)
end

function module:Initialize(moduleDB, ui)
  local imported = ImportIfAvailable(moduleDB, false)
  ui.SetMinimapButtonShown(moduleDB.showMinimapIcon ~= false)
  if imported then ui.Print("настройки nBubble импортированы; теперь его можно отключить") end
end

function module:Apply(moduleDB)
  ImportIfAvailable(moduleDB, false)
  addon.SetMinimapButtonShown(moduleDB.showMinimapIcon ~= false)
  if Runtime.IsExternalNBubbleLoaded() then
    return false, "Статус: настройки импортированы; отключите внешний nBubble и выполните /reload"
  end
  if not moduleDB.enabled then return true, "Статус: самостоятельные пузыри выключены" end
  Runtime.ProcessAll(moduleDB, GetTime())
  return true, "Статус: самостоятельные пузыри активны"
end

function module:OnEvent(moduleDB, event, ...)
  if event == "ADDON_LOADED" and (...) == "nBubble" then
    if ImportIfAvailable(moduleDB, false) then addon.Print("настройки nBubble импортированы; теперь его можно отключить") end
  elseif event:find("^CHAT_MSG_") then
    local message, sender = ...
    local guid = select(12, ...)
    if Runtime.Enqueue(event, message, sender, guid, GetTime()) then
      Runtime.ProcessAll(moduleDB, GetTime())
      if _G.C_Timer and C_Timer.After then
        C_Timer.After(0, function() Runtime.ProcessAll(moduleDB, GetTime()) end)
        C_Timer.After(0.05, function() Runtime.ProcessAll(moduleDB, GetTime()) end)
        C_Timer.After(0.15, function() Runtime.ProcessAll(moduleDB, GetTime()) end)
      end
      if moduleDB.debug then addon.Print("bubble event: " .. event) end
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    Runtime.ClearQueue()
  end
end

function module:Update(moduleDB, elapsed)
  if Runtime.IsExternalNBubbleLoaded() or not moduleDB.enabled then Runtime.ResetAll(); return nil end
  updateElapsed = updateElapsed + elapsed
  if updateElapsed >= 0.016 then
    updateElapsed = 0
    Runtime.ProcessAll(moduleDB, GetTime())
  end
  return nil
end

function module:BuildOptions(parent, moduleDB, ui)
  Options.Build(parent, moduleDB, ui)
end

function module:ResetState()
  Runtime.ClearQueue()
end

addon.RegisterModule(module)

SLASH_NBUBBLE1 = "/nbubble"
SlashCmdList.NBUBBLE = function(input)
  input = (input or ""):lower():match("^%s*(.-)%s*$")
  local moduleDB = addon.GetModuleDB and addon.GetModuleDB(module)
  if moduleDB and (input == "debug" or input == "debug on") then
    moduleDB.debug = true
    addon.Print("bubble debug включён")
  elseif moduleDB and input == "debug off" then
    moduleDB.debug = false
    addon.Print("bubble debug выключен")
  else
    addon.OpenModuleSettings("chatbubbles")
  end
end
