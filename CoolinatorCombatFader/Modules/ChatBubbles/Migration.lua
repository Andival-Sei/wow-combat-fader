local _, addon = ...

addon.ChatBubbles = addon.ChatBubbles or {}
local Migration = { VERSION = 1 }
addon.ChatBubbles.Migration = Migration

Migration.SourceKeys = {
  "enabled", "showSender", "debug", "hideInInstances", "hideInRaids", "scale",
  "fontFace", "fontSize", "senderFontFace", "senderFontSize", "senderOffsetX",
  "senderOffsetY", "showClassIcon", "iconMode", "classIconSize", "hideBorder",
  "hideBackground", "paddingSize", "fontShadow", "fontOutline", "textCentered",
  "textRevealEnabled", "textRevealSpeed", "useClassColors", "senderColor",
  "npcSenderColor", "showMinimapIcon", "bg", "bd",
}

local function Clamp(value, minValue, maxValue, fallback)
  value = tonumber(value) or fallback
  return math.max(minValue, math.min(maxValue, value))
end

local function Color(value, fallback, defaultAlpha)
  value = type(value) == "table" and value or fallback
  return {
    Clamp(value[1], 0, 1, fallback[1]),
    Clamp(value[2], 0, 1, fallback[2]),
    Clamp(value[3], 0, 1, fallback[3]),
    Clamp(value[4], 0, 1, defaultAlpha or fallback[4] or 1),
  }
end

local function FontName(path, fallback)
  if type(path) ~= "string" then return fallback end
  local normalized = path:lower()
  if normalized:find("interface\\addons\\nbubble\\fonts\\", 1, true) or normalized:find("frizqt", 1, true) then
    return "Friz Quadrata TT"
  end
  if normalized:find("arialn", 1, true) then return "Arial Narrow" end
  if normalized:find("morpheus", 1, true) then return "Morpheus" end
  if normalized:find("skurri", 1, true) then return "Skurri" end
  return path
end

function Migration.Import(source, target, force)
  if type(source) ~= "table" or type(target) ~= "table" then return false end
  if not force and target.importVersion == Migration.VERSION then return false end

  target.enabled = source.enabled ~= false
  target.hideInInstances = source.hideInInstances and true or false
  target.hideInRaids = source.hideInRaids and true or false
  target.scale = Clamp(source.scale, 0.5, 1.5, 0.8)
  target.padding = Clamp(source.paddingSize, 0, 30, 10)
  target.showBorder = not source.hideBorder
  target.showBackground = not source.hideBackground
  target.backgroundColor = Color(source.bg and source.bg.color, { 0.11, 0.11, 0.12, 0.9 }, 0.9)
  target.borderColor = Color(source.bd and source.bd.color, { 0.72, 0.55, 0.28, 0.9 }, 1)
  target.borderSize = Clamp(source.bd and source.bd.size, 1, 20, 1)
  target.textRevealEnabled = source.textRevealEnabled ~= false
  target.revealSpeed = Clamp(source.textRevealSpeed, 5, 60, 22)
  target.revealMaxDuration = 2.2
  target.messageFont = FontName(source.fontFace, "Friz Quadrata TT")
  target.messageFontSize = Clamp(source.fontSize, 6, 32, 12)
  target.textCentered = source.textCentered and true or false
  target.fontShadow = source.fontShadow ~= false
  target.fontOutline = ({ NONE = true, NORMAL = true, THICK = true })[source.fontOutline] and source.fontOutline or "NORMAL"
  target.showSender = source.showSender ~= false
  target.useClassColors = source.useClassColors ~= false
  target.playerColor = Color(source.senderColor, { 1, 1, 1, 1 }, 1)
  target.npcColor = Color(source.npcSenderColor, { 1, 0.8, 0, 1 }, 1)
  target.showIcon = source.showClassIcon ~= false
  local sourceIconMode = type(source.iconMode) == "string" and source.iconMode or "class"
  target.iconMode = sourceIconMode:find("^jiberish_") and "rondo" or sourceIconMode
  target.iconSize = Clamp(source.classIconSize, 8, 32, 16)
  target.senderFont = FontName(source.senderFontFace, "Friz Quadrata TT")
  target.senderFontSize = Clamp(source.senderFontSize, 6, 32, 12)
  target.senderOffsetX = Clamp(source.senderOffsetX, -50, 50, 2)
  target.senderOffsetY = Clamp(source.senderOffsetY, -50, 10, -13)
  target.debug = source.debug and true or false
  target.showMinimapIcon = source.showMinimapIcon ~= false
  target.importVersion = Migration.VERSION
  return true
end
