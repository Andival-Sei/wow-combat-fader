local _, addon = ...

local module = {
  id = "mousefix",
  title = "Мышь и камера",
  description = "Применяет профиль обхода рывков камеры и телепорта курсора через доступные клиенту CVar.",
  optionsHeight = 220,
  defaults = {
    enabled = true,
    rawMouseEnabled = true,
    rawMouseAccelerationDisabled = true,
    softwareCursorEnabled = true,
  },
}

local watchedCVars = {
  rawmouseenable = true,
  rawmouseaccelerationenable = true,
  gxcursor = true,
  cursorfreelookcentering = true,
  cursorstickycentering = true,
  cursorfreelookstartdelta = true,
}

local applying = false

local function GetGameCVar(name)
  local getter = C_CVar and C_CVar.GetCVar or GetCVar
  if not getter then
    return nil
  end

  local ok, value = pcall(getter, name)
  if not ok or value == "" then
    return nil
  end

  return value
end

local function SetGameCVar(name, value)
  local setter = C_CVar and C_CVar.SetCVar or SetCVar
  if not setter then
    return false
  end

  local ok = pcall(setter, name, value)
  return ok and tostring(GetGameCVar(name)) == tostring(value)
end

local function ApplyCVar(name, value)
  local current = GetGameCVar(name)
  if current == nil then
    return false
  end

  if tostring(current) == tostring(value) then
    return true
  end

  return SetGameCVar(name, value)
end

local function DesiredCVars(moduleDB)
  return {
    rawMouseEnable = moduleDB.rawMouseEnabled and "1" or "0",
    rawMouseAccelerationEnable = moduleDB.rawMouseAccelerationDisabled and "0" or "1",
    gxCursor = moduleDB.softwareCursorEnabled and "0" or "1",
    CursorFreelookCentering = "0",
    CursorStickyCentering = "0",
    CursorFreelookStartDelta = "0",
  }
end

function module:Apply(moduleDB)
  if not moduleDB.enabled then
    return true, "Статус: Mouse Fix выключен; текущие CVar не изменяются"
  end

  if applying then
    return true, "Статус: применяю профиль мыши"
  end

  applying = true
  local applied = 0
  local total = 0
  for name, value in pairs(DesiredCVars(moduleDB)) do
    total = total + 1
    if ApplyCVar(name, value) then
      applied = applied + 1
    end
  end
  applying = false

  if applied == total then
    return true, "Статус: профиль мыши активен (" .. total .. "/" .. total .. " CVar)"
  end

  return applied > 0, "Статус: клиент принял " .. applied .. "/" .. total .. " CVar"
end

function module:OnEvent(moduleDB, event, cvarName)
  local normalizedName = type(cvarName) == "string" and cvarName:lower() or ""
  if event == "CVAR_UPDATE" and moduleDB.enabled and watchedCVars[normalizedName] and not applying then
    self:Apply(moduleDB)
  end
end

function module:BuildOptions(parent, moduleDB, ui)
  ui.CreateCheckbox(parent, "Включить профиль Mouse Fix", 0, function()
    return moduleDB.enabled
  end, function(value)
    moduleDB.enabled = value and true or false
  end)

  ui.CreateCheckbox(parent, "Включить raw mouse input", -40, function()
    return moduleDB.rawMouseEnabled
  end, function(value)
    moduleDB.rawMouseEnabled = value and true or false
  end)

  ui.CreateCheckbox(parent, "Отключить ускорение raw mouse", -74, function()
    return moduleDB.rawMouseAccelerationDisabled
  end, function(value)
    moduleDB.rawMouseAccelerationDisabled = value and true or false
  end)

  ui.CreateCheckbox(parent, "Использовать программный курсор", -108, function()
    return moduleDB.softwareCursorEnabled
  end, function(value)
    moduleDB.softwareCursorEnabled = value and true or false
  end)

  local help = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  help:SetPoint("TOPLEFT", 4, -150)
  help:SetWidth(390)
  help:SetJustifyH("LEFT")
  help:SetText("Raw input убирает рывок камеры. Профиль также отключает возврат и центрирование курсора после freelook — в текущем Config.wtf возврат был принудительно включён. Если курсор станет менее плавным, отключи только программный курсор.")
end

addon.RegisterModule(module)
