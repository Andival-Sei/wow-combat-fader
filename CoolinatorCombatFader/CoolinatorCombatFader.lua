local ADDON_NAME, addon = ...

addon.name = ADDON_NAME
addon.title = "Combat Fader"
addon.iconTexture = "Interface\\Icons\\INV_Misc_PocketWatch_01"
addon.modules = {}
addon.orderedModules = {}

local GENERAL_DEFAULTS = {
  activeModule = "coolinator",
  minimapAngle = 225,
}

local db
local optionsFrame
local minimapButton
local statusText
local moduleTitleText
local moduleDescriptionText
local moduleContainer

local function CopyDefaults(target, defaults)
  for key, value in pairs(defaults) do
    if type(value) == "table" then
      if type(target[key]) ~= "table" then
        target[key] = {}
      end
      CopyDefaults(target[key], value)
    elseif target[key] == nil then
      target[key] = value
    end
  end
end

local function Print(message)
  print("|cff96742a" .. addon.title .. "|r: " .. message)
end

function addon.Print(message)
  Print(message)
end

function addon.Percent(value)
  return math.floor((value or 0) * 100 + 0.5) .. "%"
end

function addon.Seconds(value)
  return string.format("%.2f c", value or 0)
end

function addon.RegisterModule(module)
  if not module or not module.id or addon.modules[module.id] then
    return
  end

  addon.modules[module.id] = module
  addon.orderedModules[#addon.orderedModules + 1] = module
end

function addon.GetDB()
  return db
end

function addon.GetModuleDB(module)
  if not db or not module then
    return nil
  end

  db.modules[module.id] = db.modules[module.id] or {}
  return db.modules[module.id]
end

local function GetActiveModule()
  if not db then
    return nil
  end

  return addon.modules[db.activeModule] or addon.orderedModules[1]
end

local function GetActiveModuleIndex()
  local active = GetActiveModule()
  for index, module in ipairs(addon.orderedModules) do
    if module == active then
      return index
    end
  end

  return 1
end

local function ClearModuleContainer()
  if not moduleContainer then
    return
  end

  for _, child in ipairs({ moduleContainer:GetChildren() }) do
    child:Hide()
    child:SetParent(UIParent)
  end
  moduleContainer.refreshers = {}
end

function addon.RefreshOptions()
  if not optionsFrame then
    return
  end

  for _, refresh in ipairs(optionsFrame.refreshers) do
    refresh()
  end

  if moduleContainer then
    for _, refresh in ipairs(moduleContainer.refreshers) do
      refresh()
    end
  end

  addon.ApplyActiveModule(true)
end

local function RenderActiveModule()
  local module = GetActiveModule()
  if not module or not moduleContainer then
    return
  end

  ClearModuleContainer()
  moduleTitleText:SetText(module.title or module.id)
  moduleDescriptionText:SetText(module.description or "")

  if module.BuildOptions then
    module:BuildOptions(moduleContainer, addon.GetModuleDB(module), addon)
  end
end

function addon.ApplyActiveModule(immediate)
  local module = GetActiveModule()
  if not module or not module.Apply then
    if statusText then
      statusText:SetText("Статус: активный модуль не найден")
    end
    return false
  end

  local ok, found, status = pcall(module.Apply, module, addon.GetModuleDB(module), immediate)
  if not ok then
    if statusText then
      statusText:SetText("Статус: ошибка модуля " .. tostring(found))
    end
    return false
  end

  if statusText then
    statusText:SetText(status or "Статус: ожидание")
  end

  return found
end

local function ResetActiveModule()
  local module = GetActiveModule()
  if not module then
    return
  end

  db.modules[module.id] = {}
  CopyDefaults(db.modules[module.id], module.defaults or {})
  if module.ResetState then
    module:ResetState()
  end
  addon.RefreshOptions()
  Print("настройки модуля сброшены")
end

local function AngleFromVector(y, x)
  if math.atan2 then
    return math.atan2(y, x)
  end

  if x > 0 then
    return math.atan(y / x)
  elseif x < 0 and y >= 0 then
    return math.atan(y / x) + math.pi
  elseif x < 0 and y < 0 then
    return math.atan(y / x) - math.pi
  elseif x == 0 and y > 0 then
    return math.pi / 2
  elseif x == 0 and y < 0 then
    return -math.pi / 2
  end

  return 0
end

local function SetMinimapButtonPosition()
  if not minimapButton then
    return
  end

  local angle = math.rad(db.minimapAngle or GENERAL_DEFAULTS.minimapAngle)
  local radius = 80
  minimapButton:ClearAllPoints()
  minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function SaveMinimapButtonPosition()
  local mx, my = Minimap:GetCenter()
  local bx, by = minimapButton:GetCenter()
  if not mx or not my or not bx or not by then
    return
  end

  db.minimapAngle = math.deg(AngleFromVector(by - my, bx - mx))
  SetMinimapButtonPosition()
end

local function ToggleOptions()
  if not optionsFrame then
    return
  end

  optionsFrame:SetShown(not optionsFrame:IsShown())
  addon.ApplyActiveModule(true)
end

function addon.CreateCheckbox(parent, label, y, getter, setter)
  local checkbox = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  checkbox:SetPoint("TOPLEFT", 0, y)
  checkbox:SetSize(26, 26)

  local text = checkbox:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  text:SetPoint("LEFT", checkbox, "RIGHT", 6, 0)
  text:SetText(label)

  checkbox:SetChecked(getter())
  checkbox:SetScript("OnClick", function(self)
    setter(self:GetChecked())
    addon.ApplyActiveModule(true)
  end)

  parent.refreshers[#parent.refreshers + 1] = function()
    checkbox:SetChecked(getter())
  end

  return checkbox
end

function addon.CreateStepper(parent, label, y, formatter, step, minValue, maxValue, getter, setter)
  local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  title:SetPoint("TOPLEFT", 4, y)
  title:SetText(label)

  local valueText = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  valueText:SetPoint("LEFT", title, "RIGHT", 12, 0)
  valueText:SetWidth(58)
  valueText:SetJustifyH("LEFT")

  local minus = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  minus:SetPoint("TOPLEFT", 276, y + 6)
  minus:SetSize(28, 22)
  minus:SetText("-")

  local plus = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  plus:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  plus:SetSize(28, 22)
  plus:SetText("+")

  local function Refresh()
    valueText:SetText(formatter(getter()))
  end

  local function Change(delta)
    local value = math.max(minValue, math.min(maxValue, getter() + delta))
    setter(value)
    Refresh()
    addon.ApplyActiveModule(true)
  end

  minus:SetScript("OnClick", function()
    Change(-step)
  end)
  plus:SetScript("OnClick", function()
    Change(step)
  end)

  Refresh()
  parent.refreshers[#parent.refreshers + 1] = Refresh
end

local function SwitchActiveModule(delta)
  if #addon.orderedModules <= 1 then
    return
  end

  local index = GetActiveModuleIndex() + delta
  if index < 1 then
    index = #addon.orderedModules
  elseif index > #addon.orderedModules then
    index = 1
  end

  db.activeModule = addon.orderedModules[index].id
  RenderActiveModule()
  addon.RefreshOptions()
end

local function CreateOptionsFrame()
  optionsFrame = CreateFrame("Frame", "CombatFaderOptions", UIParent, "BasicFrameTemplateWithInset")
  optionsFrame:SetSize(450, 470)
  optionsFrame:SetPoint("CENTER")
  optionsFrame:SetMovable(true)
  optionsFrame:EnableMouse(true)
  optionsFrame:RegisterForDrag("LeftButton")
  optionsFrame:SetScript("OnDragStart", optionsFrame.StartMoving)
  optionsFrame:SetScript("OnDragStop", optionsFrame.StopMovingOrSizing)
  optionsFrame:Hide()
  optionsFrame.refreshers = {}

  local title = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  title:SetPoint("TOPLEFT", 12, -7)
  title:SetText(addon.title)

  local moduleLabel = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  moduleLabel:SetPoint("TOPLEFT", 22, -38)
  moduleLabel:SetText("Модуль")

  local moduleName = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  moduleName:SetPoint("LEFT", moduleLabel, "RIGHT", 10, 0)
  moduleName:SetText("Coolinator")

  local previousModule = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
  previousModule:SetPoint("TOPRIGHT", -72, -34)
  previousModule:SetSize(24, 22)
  previousModule:SetText("<")
  previousModule:SetScript("OnClick", function()
    SwitchActiveModule(-1)
  end)

  local nextModule = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
  nextModule:SetPoint("LEFT", previousModule, "RIGHT", 6, 0)
  nextModule:SetSize(24, 22)
  nextModule:SetText(">")
  nextModule:SetScript("OnClick", function()
    SwitchActiveModule(1)
  end)

  optionsFrame.refreshers[#optionsFrame.refreshers + 1] = function()
    local module = GetActiveModule()
    moduleName:SetText(module and (module.title or module.id) or "нет")
    local canSwitch = #addon.orderedModules > 1
    previousModule:SetEnabled(canSwitch)
    nextModule:SetEnabled(canSwitch)
  end

  moduleTitleText = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
  moduleTitleText:SetPoint("TOPLEFT", 22, -70)
  moduleTitleText:SetText("")

  moduleDescriptionText = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  moduleDescriptionText:SetPoint("TOPLEFT", 22, -94)
  moduleDescriptionText:SetWidth(390)
  moduleDescriptionText:SetJustifyH("LEFT")
  moduleDescriptionText:SetText("")

  moduleContainer = CreateFrame("Frame", nil, optionsFrame)
  moduleContainer:SetPoint("TOPLEFT", 22, -126)
  moduleContainer:SetPoint("BOTTOMRIGHT", -22, 62)
  moduleContainer.refreshers = {}

  local reset = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
  reset:SetPoint("BOTTOMLEFT", 22, 18)
  reset:SetSize(130, 24)
  reset:SetText("Сбросить модуль")
  reset:SetScript("OnClick", ResetActiveModule)

  local close = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
  close:SetPoint("BOTTOMRIGHT", -22, 18)
  close:SetSize(90, 24)
  close:SetText("Закрыть")
  close:SetScript("OnClick", function()
    optionsFrame:Hide()
  end)

  statusText = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  statusText:SetPoint("BOTTOMLEFT", 22, 50)
  statusText:SetWidth(390)
  statusText:SetJustifyH("LEFT")

  RenderActiveModule()
end

local function CreateMinimapButton()
  minimapButton = CreateFrame("Button", "CombatFaderMinimapButton", Minimap)
  minimapButton:SetSize(32, 32)
  minimapButton:SetFrameStrata("MEDIUM")
  minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  minimapButton:RegisterForDrag("LeftButton")

  local border = minimapButton:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT")

  local background = minimapButton:CreateTexture(nil, "BACKGROUND")
  background:SetColorTexture(0.02, 0.025, 0.035, 1)
  background:SetSize(24, 24)
  background:SetPoint("CENTER")

  local icon = minimapButton:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture(addon.iconTexture)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:SetSize(22, 22)
  icon:SetPoint("CENTER")

  local badge = minimapButton:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  badge:SetPoint("BOTTOM", minimapButton, "BOTTOM", 0, 3)
  badge:SetText("CF")
  badge:SetTextColor(0.95, 0.82, 0.35, 1)

  minimapButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  minimapButton:SetScript("OnClick", ToggleOptions)
  minimapButton:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", SaveMinimapButtonPosition)
  end)
  minimapButton:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    SaveMinimapButtonPosition()
  end)
  minimapButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(addon.title)
    GameTooltip:AddLine("ЛКМ: настройки", 1, 1, 1)
    GameTooltip:AddLine("Перетащи: позиция кнопки", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  minimapButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
  end)

  SetMinimapButtonPosition()
end

local function InitializeDB()
  CoolinatorCombatFaderDB = CoolinatorCombatFaderDB or {}
  db = CoolinatorCombatFaderDB
  CopyDefaults(db, GENERAL_DEFAULTS)
  db.modules = db.modules or {}

  for _, module in ipairs(addon.orderedModules) do
    db.modules[module.id] = db.modules[module.id] or {}
    for _, key in ipairs(module.legacyKeys or {}) do
      if db[key] ~= nil and db.modules[module.id][key] == nil then
        db.modules[module.id][key] = db[key]
      end
    end
    CopyDefaults(db.modules[module.id], module.defaults or {})
  end
end

local function InitializeModules()
  for _, module in ipairs(addon.orderedModules) do
    if module.Initialize then
      module:Initialize(addon.GetModuleDB(module), addon)
    end
  end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnUpdate", function(_, elapsed)
  local module = GetActiveModule()
  if db and module and module.Update then
    local ok, status = pcall(module.Update, module, addon.GetModuleDB(module), elapsed)
    if statusText and ok and status then
      statusText:SetText(status)
    end
  end
end)
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("PLAYER_TARGET_CHANGED")
frame:RegisterEvent("ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
frame:RegisterEvent("TRAIT_CONFIG_UPDATED")
frame:SetScript("OnEvent", function(_, event, addonName)
  if event == "ADDON_LOADED" and addonName == ADDON_NAME then
    InitializeDB()
    InitializeModules()
    CreateOptionsFrame()
    CreateMinimapButton()
    return
  end

  if not db then
    return
  end

  local module = GetActiveModule()
  if module and module.OnEvent then
    module:OnEvent(addon.GetModuleDB(module), event, addonName)
  end

  addon.ApplyActiveModule(true)
  C_Timer.After(0.15, function()
    addon.ApplyActiveModule(true)
  end)
end)

SLASH_COMBATFADER1 = "/cfader"
SLASH_COMBATFADER2 = "/ccf"
SLASH_COMBATFADER3 = "/coolifader"
SlashCmdList.COMBATFADER = function(input)
  input = (input or ""):lower()
  local module = GetActiveModule()
  local moduleDB = module and addon.GetModuleDB(module)
  if input == "on" and moduleDB then
    moduleDB.enabled = true
    addon.RefreshOptions()
    Print("включён")
  elseif input == "off" and moduleDB then
    moduleDB.enabled = false
    addon.RefreshOptions()
    Print("выключен")
  elseif input == "reset" then
    ResetActiveModule()
  else
    ToggleOptions()
  end
end
