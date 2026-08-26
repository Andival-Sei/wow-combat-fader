local _, addon = ...

addon.ChatBubbles = addon.ChatBubbles or {}
local Sender = {}
addon.ChatBubbles.Sender = Sender
Sender.QUEST_TEXTURE = "Interface\\GossipFrame\\AvailableQuestIcon"

local RONDO_ROOT = "Interface\\AddOns\\RondoMedia\\media\\Class_icons\\class_colored border\\32x32\\"
local classFiles = {
  DEATHKNIGHT = "Death Knight_32.tga", DEMONHUNTER = "Demon Hunter_32.tga",
  DRUID = "Druid_32.tga", EVOKER = "Evoker_32.tga", HUNTER = "Hunter_32.tga",
  MAGE = "Mage_32.tga", MONK = "Monk_32.tga", PALADIN = "Paladin_32.tga",
  PRIEST = "Priest_32.tga", ROGUE = "Rogue_32.tga", SHAMAN = "Shaman_32.tga",
  WARLOCK = "Warlock_32.tga", WARRIOR = "Warrior_32.tga",
}

function Sender.GetClassIconTexture(classToken, rondoLoaded)
  if rondoLoaded == nil then
    rondoLoaded = _G.C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("RondoMedia")
  end
  local file = rondoLoaded and classFiles[classToken]
  return file and (RONDO_ROOT .. file) or nil
end

local profiles = {
  rondo = { id = "rondo", shape = "asset", border = "none", crop = 0 },
  jiberish_fabled = { id = "jiberish_fabled", shape = "round", border = "gold", crop = 0.08 },
  jiberish_fabledcore = { id = "jiberish_fabledcore", shape = "round", border = "class", crop = 0.04 },
  jiberish_fableddimension = { id = "jiberish_fableddimension", shape = "diamond", border = "silver", crop = 0.08 },
  jiberish_fabledmyth = { id = "jiberish_fabledmyth", shape = "round", border = "mythic", crop = 0.12 },
  jiberish_fabledintothevoid = { id = "jiberish_fabledintothevoid", shape = "round", border = "void", crop = 0.1 },
  jiberish_fabledpixels = { id = "jiberish_fabledpixels", shape = "square", border = "dark", crop = 0.02 },
  jiberish_fabledpixelsv2 = { id = "jiberish_fabledpixelsv2", shape = "square", border = "gold", crop = 0.08 },
  jiberish_fabledrealm = { id = "jiberish_fabledrealm", shape = "round", border = "faction", crop = 0.06 },
  jiberish_fabledrealmv2 = { id = "jiberish_fabledrealmv2", shape = "diamond", border = "faction", crop = 0.1 },
  class = { id = "class", shape = "square", border = "none", crop = 0 },
  role = { id = "role", shape = "square", border = "none", crop = 0 },
  faction = { id = "faction", shape = "round", border = "none", crop = 0 },
  none = { id = "none", shape = "none", border = "none", crop = 0 },
}

function Sender.GetIconProfile(mode)
  return profiles[mode] or profiles.class
end

function Sender.ShouldShowIcon(info, mode, enabled, showQuestIcon)
  if not enabled or mode == "none" or not info then return false end
  if info.isNpc then return info.isQuest == true and showQuestIcon ~= false end
  if mode == "role" then return info.role == "TANK" or info.role == "HEALER" or info.role == "DAMAGER" end
  if mode == "faction" then return info.faction == "Alliance" or info.faction == "Horde" end
  return type(info.class) == "string" and info.class ~= ""
end

local function IsSecret(value)
  return _G.issecretvalue and _G.issecretvalue(value)
end

local function StripRealm(name)
  if type(name) ~= "string" or IsSecret(name) then return nil end
  return name:match("^([^-]+)") or name
end

function Sender.ResolveFallback(name, guid)
  local safeGuid = type(guid) == "string" and not IsSecret(guid) and guid or nil
  local unitType = safeGuid and safeGuid:match("^([^-]+)") or nil
  return {
    name = StripRealm(name) or "",
    guid = safeGuid,
    isNpc = unitType == "Creature" or unitType == "Vehicle" or unitType == "Vignette",
  }
end

function Sender.ClassColor(classToken, fallback)
  local color = classToken and _G.RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
  if color then return { color.r, color.g, color.b, 1 } end
  return fallback or { 1, 1, 1, 1 }
end

local function SafeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if ok then return a, b, c end
  return nil
end

local function UnitMatches(unit, safeName, safeGuid)
  if safeGuid then
    local guid = SafeCall(_G.UnitGUID, unit)
    if guid and not IsSecret(guid) and guid == safeGuid then return true end
  end
  if safeName then
    local name = SafeCall(_G.UnitName, unit)
    if type(name) == "string" and not IsSecret(name) and StripRealm(name) == safeName then return true end
  end
  return false
end

function Sender.Resolve(name, guid)
  local result = Sender.ResolveFallback(name, guid)
  local candidates = { "player", "target", "focus", "mouseover" }
  for index = 1, 4 do candidates[#candidates + 1] = "party" .. index end
  for index = 1, 40 do
    candidates[#candidates + 1] = "raid" .. index
    candidates[#candidates + 1] = "nameplate" .. index
  end
  for _, unit in ipairs(candidates) do
    if UnitMatches(unit, result.name ~= "" and result.name or nil, result.guid) then
      result.unit = unit
      local isPlayer = SafeCall(_G.UnitIsPlayer, unit)
      if type(isPlayer) == "boolean" then result.isNpc = not isPlayer end
      local _, class = SafeCall(_G.UnitClass, unit)
      result.class = not result.isNpc and type(class) == "string" and class or nil
      local role = SafeCall(_G.UnitGroupRolesAssigned, unit)
      result.role = type(role) == "string" and role or nil
      local faction = SafeCall(_G.UnitFactionGroup, unit)
      result.faction = type(faction) == "string" and faction or nil
      if result.isNpc and _G.C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest then
        result.isQuest = SafeCall(C_QuestLog.UnitIsRelatedToActiveQuest, unit) and true or false
      end
      break
    end
  end
  return result
end

Sender.Profiles = profiles
