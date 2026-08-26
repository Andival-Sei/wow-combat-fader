local ADDON_NAME, addon = ...

addon.name = ADDON_NAME
addon.title = "Combat Fader"
addon.iconTexture = "Interface\\Icons\\INV_Misc_Note_01"
addon.modules = {}
addon.orderedModules = {}

local GENERAL_DEFAULTS = {
  activeModule = "chatbubbles",
  showMinimapButton = true,
  optionsScale = 1,
  optionsWidth = 700,
  optionsHeight = 540,
}

local db
local optionsFrame
local settingsCategoryFrame
local statusText
local moduleTitleText
local moduleDescriptionText
local moduleContainer
local moduleListFrame
local settingsPane
local moduleButtons = {}
local moduleScrollFrame
local RenderActiveModule
local RenderModuleList
local SyncAddonCompartmentVisibility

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

local function IsModuleAvailable(module)
  if not module or not module.requiredAddon then
    return module ~= nil
  end

  if C_AddOns and C_AddOns.IsAddOnLoaded then
    return C_AddOns.IsAddOnLoaded(module.requiredAddon)
  end

  return IsAddOnLoaded and IsAddOnLoaded(module.requiredAddon) or false
end

local function GetAvailableModules()
  local availableModules = {}
  for _, module in ipairs(addon.orderedModules) do
    if IsModuleAvailable(module) then
      availableModules[#availableModules + 1] = module
    end
  end
  return availableModules
end

local function GetActiveModule()
  if not db then
    return nil
  end

  local configuredModule = addon.modules[db.activeModule]
  if IsModuleAvailable(configuredModule) then
    return configuredModule
  end

  return GetAvailableModules()[1]
end

local function GetActiveModuleIndex(availableModules)
  local active = GetActiveModule()
  for index, module in ipairs(availableModules) do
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
  for _, region in ipairs({ moduleContainer:GetRegions() }) do
    region:Hide()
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

RenderActiveModule = function()
  local module = GetActiveModule()
  if not module or not moduleContainer then
    return
  end

  ClearModuleContainer()
  if moduleScrollFrame then
    moduleScrollFrame:SetVerticalScroll(0)
  end
  moduleContainer:SetHeight(module.optionsHeight or 420)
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

function addon.ApplyModules(immediate)
  local activeModule = GetActiveModule()
  local activeFound = false

  for _, module in ipairs(addon.orderedModules) do
    if IsModuleAvailable(module) and module.Apply then
      local ok, found, status = pcall(module.Apply, module, addon.GetModuleDB(module), immediate)
      if module == activeModule then
        activeFound = ok and found or false
        if statusText then
          if ok then
            statusText:SetText(status or "Статус: ожидание")
          else
            statusText:SetText("Статус: ошибка модуля " .. tostring(found))
          end
        end
      end
    end
  end

  return activeFound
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

local function ToggleOptions()
  if not optionsFrame then
    return
  end

  optionsFrame:SetShown(not optionsFrame:IsShown())
  addon.ApplyActiveModule(true)
end

SyncAddonCompartmentVisibility = function()
  local compartment = _G.AddonCompartmentFrame
  if not compartment or type(compartment.registeredAddons) ~= "table" then return end
  local found
  for index = #compartment.registeredAddons, 1, -1 do
    local entry = compartment.registeredAddons[index]
    if entry and (entry.identifier == ADDON_NAME or entry.identifier == "CoolinatorCombatFader" or entry.text == addon.title) then
      if db and db.showMinimapButton ~= false and not found then
        found = entry
      else
        table.remove(compartment.registeredAddons, index)
      end
    end
  end
  if db and db.showMinimapButton ~= false and not found and compartment.RegisterAddon then
    compartment:RegisterAddon({
      identifier = ADDON_NAME, text = addon.title, icon = addon.iconTexture,
      func = CombatFader_OnAddonCompartmentClick,
      funcOnEnter = CombatFader_OnAddonCompartmentEnter,
      funcOnLeave = CombatFader_OnAddonCompartmentLeave,
    })
  elseif compartment.UpdateDisplay then
    compartment:UpdateDisplay()
  end
end

function addon.OpenModuleSettings(moduleId)
  if db and moduleId and addon.modules[moduleId] and IsModuleAvailable(addon.modules[moduleId]) then
    db.activeModule = moduleId
  end
  if optionsFrame then
    optionsFrame:Show()
    RenderModuleList()
    RenderActiveModule()
    addon.RefreshOptions()
  end
end

function addon.RefreshModuleOptions()
  if not optionsFrame then return end
  RenderModuleList()
  RenderActiveModule()
  addon.ApplyActiveModule(true)
end

function addon.SetMinimapButtonShown(shown)
  if db then
    db.showMinimapButton = shown and true or false
  end
  if SyncAddonCompartmentVisibility then SyncAddonCompartmentVisibility() end
end

function addon.GetOptionsScale()
  return db and db.optionsScale or 1
end

function addon.SetOptionsScale(scale)
  scale = math.max(0.75, math.min(1.5, tonumber(scale) or 1))
  if db then db.optionsScale = scale end
  if optionsFrame then optionsFrame:SetScale(scale) end
end

local UI_COLORS = {
  window = { 0.16, 0.095, 0.05, 0.98 },
  sidebar = { 0.11, 0.065, 0.035, 0.98 },
  panel = { 0.13, 0.075, 0.04, 0.94 },
  control = { 0.18, 0.105, 0.055, 0.96 },
  hover = { 0.27, 0.155, 0.075, 1 },
  accent = { 0.95, 0.67, 0.25, 1 },
  border = { 0.52, 0.35, 0.17, 1 },
  text = { 0.96, 0.88, 0.72, 1 },
  muted = { 0.7, 0.6, 0.46, 1 },
}

local UI_TEXTURES = {
  background = "Interface\\FrameGeneral\\UI-Background-Rock",
  control = "Interface\\Tooltips\\UI-Tooltip-Background",
  border = "Interface\\Tooltips\\UI-Tooltip-Border",
}

local function CreateTexturedPanel(frame, color, control)
  frame:SetBackdrop({
    bgFile = control and UI_TEXTURES.control or UI_TEXTURES.background,
    edgeFile = UI_TEXTURES.border,
    tile = true, tileSize = control and 16 or 64, edgeSize = control and 9 or 13,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  frame:SetBackdropColor(unpack(color or UI_COLORS.panel))
  frame:SetBackdropBorderColor(unpack(UI_COLORS.border))
end

local function CreateModernButton(parent, label)
  local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
  CreateTexturedPanel(button, UI_COLORS.control, true)
  button.Label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  button.Label:SetPoint("CENTER")
  button.Label:SetTextColor(unpack(UI_COLORS.text))
  button.Label:SetText(label or "")
  function button:SetText(value) self.Label:SetText(value or "") end
  function button:GetFontString() return self.Label end
  function button:SetSelected(selected)
    self.selected = selected
    self:SetBackdropColor(unpack(selected and UI_COLORS.hover or UI_COLORS.control))
    self:SetBackdropBorderColor(unpack(selected and UI_COLORS.accent or UI_COLORS.border))
    self.Label:SetTextColor(unpack(selected and UI_COLORS.accent or UI_COLORS.text))
  end
  button:SetScript("OnEnter", function(self)
    if not self.selected then self:SetBackdropColor(unpack(UI_COLORS.hover)) end
  end)
  button:SetScript("OnLeave", function(self)
    if not self.selected then self:SetBackdropColor(unpack(UI_COLORS.control)) end
  end)
  return button
end

local function CreateToggle(parent, label)
  local toggle = CreateFrame("Button", nil, parent, "BackdropTemplate")
  toggle:SetSize(42, 22)
  CreateTexturedPanel(toggle, UI_COLORS.control, true)
  local knob = toggle:CreateTexture(nil, "ARTWORK")
  knob:SetColorTexture(0.72, 0.76, 0.8, 1)
  knob:SetSize(14, 14)
  local text = toggle:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  text:SetPoint("LEFT", toggle, "RIGHT", 10, 0)
  text:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
  text:SetJustifyH("LEFT")
  text:SetTextColor(unpack(UI_COLORS.text))
  text:SetText(label)
  function toggle:SetChecked(checked)
    self.checked = checked and true or false
    knob:ClearAllPoints()
    knob:SetPoint(self.checked and "RIGHT" or "LEFT", self, self.checked and "RIGHT" or "LEFT", self.checked and -4 or 4, 0)
    self:SetBackdropColor(unpack(self.checked and UI_COLORS.accent or UI_COLORS.control))
    knob:SetColorTexture(self.checked and 0.04 or 0.72, self.checked and 0.09 or 0.76, self.checked and 0.08 or 0.8, 1)
  end
  function toggle:GetChecked() return self.checked end
  return toggle
end

function addon.CreateSearchBox(parent)
  local search = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
  CreateTexturedPanel(search, UI_COLORS.control, true)
  search:SetFontObject("GameFontHighlight")
  search:SetTextInsets(12, 12, 0, 0)
  search:SetAutoFocus(false)
  search:SetScript("OnEscapePressed", search.ClearFocus)
  return search
end

function addon.CreateCheckbox(parent, label, y, getter, setter)
  local checkbox = CreateToggle(parent, label)
  checkbox:SetPoint("TOPLEFT", 4, y)

  checkbox:SetChecked(getter())
  checkbox:SetScript("OnClick", function(self)
    self:SetChecked(not self:GetChecked())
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
  title:SetTextColor(unpack(UI_COLORS.text))
  title:SetText(label)

  local valueText = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  valueText:SetPoint("LEFT", title, "RIGHT", 12, 0)
  valueText:SetWidth(58)
  valueText:SetJustifyH("LEFT")
  valueText:SetTextColor(unpack(UI_COLORS.accent))

  local minus = CreateModernButton(parent, "−")
  minus:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -42, y + 6)
  minus:SetSize(28, 22)

  local plus = CreateModernButton(parent, "+")
  plus:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  plus:SetSize(28, 22)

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

function addon.CreateChoiceStepper(parent, label, y, choicesGetter, getter, setter, displayFormatter)
  local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  title:SetPoint("TOPLEFT", 4, y)
  title:SetWidth(130)
  title:SetJustifyH("LEFT")
  title:SetTextColor(unpack(UI_COLORS.text))
  title:SetText(label)

  local previous = CreateModernButton(parent, "‹")
  previous:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -42, y + 6)
  previous:SetSize(28, 22)

  local nextButton = CreateModernButton(parent, "›")
  nextButton:SetPoint("LEFT", previous, "RIGHT", 6, 0)
  nextButton:SetSize(28, 22)

  local valueText = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  valueText:SetPoint("RIGHT", previous, "LEFT", -8, 0)
  valueText:SetWidth(190)
  valueText:SetJustifyH("RIGHT")
  valueText:SetTextColor(unpack(UI_COLORS.accent))

  local function Refresh()
    local value = getter()
    valueText:SetText(value and value ~= "" and (displayFormatter and displayFormatter(value) or value) or "нет доступных значений")
  end

  local function Change(delta)
    local choices = choicesGetter() or {}
    if #choices == 0 then
      return
    end
    local current = getter()
    local index = 1
    for choiceIndex, choice in ipairs(choices) do
      if choice == current then
        index = choiceIndex
        break
      end
    end
    index = ((index - 1 + delta) % #choices) + 1
    setter(choices[index])
    Refresh()
    addon.ApplyActiveModule(true)
  end

  previous:SetScript("OnClick", function()
    Change(-1)
  end)
  nextButton:SetScript("OnClick", function()
    Change(1)
  end)

  Refresh()
  parent.refreshers[#parent.refreshers + 1] = Refresh
end

function addon.CreateActionButton(parent, label, y, onClick)
  local button = CreateModernButton(parent, label)
  button:SetPoint("TOPLEFT", 4, y)
  button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, y)
  button:SetHeight(24)
  button:SetScript("OnClick", onClick)
  return button
end

function addon.CreateColorControl(parent, label, y, getter, setter)
  local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  title:SetPoint("TOPLEFT", 4, y)
  title:SetTextColor(unpack(UI_COLORS.text))
  title:SetText(label)

  local swatch = CreateFrame("Button", nil, parent, "BackdropTemplate")
  swatch:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y + 5)
  swatch:SetSize(52, 20)
  swatch:SetBackdrop({ bgFile = UI_TEXTURES.control, edgeFile = UI_TEXTURES.border, edgeSize = 8 })
  swatch:SetBackdropBorderColor(unpack(UI_COLORS.border))

  local function Refresh()
    local color = getter() or { 1, 1, 1, 1 }
    swatch:SetBackdropColor(color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1)
  end

  swatch:SetScript("OnClick", function()
    local current = getter() or { 1, 1, 1, 1 }
    local original = { current[1] or 1, current[2] or 1, current[3] or 1, current[4] or 1 }
    local function ApplyColor()
      local r, g, b = ColorPickerFrame:GetColorRGB()
      local a = 1 - (ColorPickerFrame:GetColorAlpha() or (1 - original[4]))
      setter({ r, g, b, a })
      Refresh()
      addon.ApplyActiveModule(true)
    end
    local info = {
      r = original[1], g = original[2], b = original[3],
      opacity = 1 - original[4], hasOpacity = true,
      swatchFunc = ApplyColor, opacityFunc = ApplyColor,
      cancelFunc = function()
        setter(original)
        Refresh()
        addon.ApplyActiveModule(true)
      end,
    }
    ColorPickerFrame:SetupColorPickerAndShow(info)
  end)

  Refresh()
  parent.refreshers[#parent.refreshers + 1] = Refresh
  return swatch
end

function addon.CreateSectionTabs(parent, labels, y, selectedIndex, onSelect)
  local buttons = {}
  local width = math.max(70, math.floor((parent:GetWidth() - 8) / math.max(1, #labels)))
  for index, label in ipairs(labels) do
    local button = CreateModernButton(parent, label)
    button:SetPoint("TOPLEFT", 4 + (index - 1) * width, y)
    button:SetSize(width - 4, 24)
    button:SetScript("OnClick", function()
      onSelect(index)
    end)
    button:SetSelected(index == selectedIndex)
    buttons[index] = button
  end
  return buttons
end

RenderModuleList = function()
  if not moduleListFrame then
    return
  end

  for _, button in ipairs(moduleButtons) do
    button:Hide()
    button:SetParent(UIParent)
  end
  moduleButtons = {}

  local activeModule = GetActiveModule()
  for index, module in ipairs(GetAvailableModules()) do
    local moduleEntry = module
    local button = CreateModernButton(moduleListFrame, moduleEntry.title or moduleEntry.id)
    button:SetPoint("TOPLEFT", 10, -44 - (index - 1) * 42)
    button:SetPoint("TOPRIGHT", -10, -44 - (index - 1) * 42)
    button:SetHeight(32)
    button:SetScript("OnClick", function()
      db.activeModule = moduleEntry.id
      RenderModuleList()
      RenderActiveModule()
      addon.RefreshOptions()
    end)

    button:SetSelected(moduleEntry == activeModule)
    moduleButtons[#moduleButtons + 1] = button
  end
end

local function CreateOptionsFrame()
  optionsFrame = CreateFrame("Frame", "CombatFaderOptions", UIParent, "BackdropTemplate")
  CreateTexturedPanel(optionsFrame, UI_COLORS.window)
  optionsFrame:SetSize(700, 540)
  optionsFrame:SetSize(db.optionsWidth or 700, db.optionsHeight or 540)
  optionsFrame:SetScale(db.optionsScale or 1)
  optionsFrame:SetResizable(true)
  optionsFrame:SetResizeBounds(620, 480, 1000, 800)
  optionsFrame:SetPoint("CENTER")
  optionsFrame:SetMovable(true)
  optionsFrame:EnableMouse(true)
  optionsFrame:RegisterForDrag("LeftButton")
  optionsFrame:SetScript("OnDragStart", optionsFrame.StartMoving)
  optionsFrame:SetScript("OnDragStop", optionsFrame.StopMovingOrSizing)
  optionsFrame:Hide()
  optionsFrame.refreshers = {}
  optionsFrame:SetScript("OnSizeChanged", function(self, width, height)
    if db and self:IsShown() then
      db.optionsWidth, db.optionsHeight = math.floor(width + 0.5), math.floor(height + 0.5)
    end
    if moduleContainer and settingsPane then moduleContainer:SetWidth(math.max(360, settingsPane:GetWidth() - 52)) end
  end)

  local header = optionsFrame:CreateTexture(nil, "BACKGROUND")
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(50)
  header:SetTexture(UI_TEXTURES.background)
  header:SetVertexColor(unpack(UI_COLORS.sidebar))
  local accent = optionsFrame:CreateTexture(nil, "ARTWORK")
  accent:SetPoint("TOPLEFT", 1, -50)
  accent:SetPoint("TOPRIGHT", -1, -50)
  accent:SetHeight(2)
  accent:SetColorTexture(unpack(UI_COLORS.accent))

  local title = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 20, -15)
  title:SetTextColor(unpack(UI_COLORS.text))
  title:SetText(addon.title)

  moduleListFrame = CreateFrame("Frame", nil, optionsFrame, "BackdropTemplate")
  CreateTexturedPanel(moduleListFrame, UI_COLORS.sidebar)
  moduleListFrame:SetPoint("TOPLEFT", 14, -66)
  moduleListFrame:SetPoint("BOTTOMLEFT", 14, 58)
  moduleListFrame:SetWidth(190)

  local moduleListTitle = moduleListFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  moduleListTitle:SetPoint("TOPLEFT", 14, -14)
  moduleListTitle:SetTextColor(unpack(UI_COLORS.muted))
  moduleListTitle:SetText("МОДУЛИ")

  settingsPane = CreateFrame("Frame", nil, optionsFrame, "BackdropTemplate")
  CreateTexturedPanel(settingsPane, UI_COLORS.panel)
  settingsPane:SetPoint("TOPLEFT", moduleListFrame, "TOPRIGHT", 8, 0)
  settingsPane:SetPoint("BOTTOMRIGHT", optionsFrame, "BOTTOMRIGHT", -14, 58)

  optionsFrame.refreshers[#optionsFrame.refreshers + 1] = RenderModuleList

  moduleTitleText = settingsPane:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
  moduleTitleText:SetPoint("TOPLEFT", 16, -16)
  moduleTitleText:SetTextColor(unpack(UI_COLORS.text))
  moduleTitleText:SetText("")

  moduleDescriptionText = settingsPane:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  moduleDescriptionText:SetPoint("TOPLEFT", 16, -42)
  moduleDescriptionText:SetPoint("RIGHT", settingsPane, "RIGHT", -16, 0)
  moduleDescriptionText:SetJustifyH("LEFT")
  moduleDescriptionText:SetTextColor(unpack(UI_COLORS.muted))
  moduleDescriptionText:SetText("")

  moduleScrollFrame = CreateFrame("ScrollFrame", nil, settingsPane)
  moduleScrollFrame:SetPoint("TOPLEFT", 16, -82)
  moduleScrollFrame:SetPoint("BOTTOMRIGHT", -16, 12)
  moduleScrollFrame:EnableMouseWheel(true)
  moduleScrollFrame:SetScript("OnMouseWheel", function(self, delta)
    local nextValue = math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 42))
    self:SetVerticalScroll(nextValue)
  end)

  moduleContainer = CreateFrame("Frame", nil, moduleScrollFrame)
  moduleContainer:SetSize(420, 420)
  moduleContainer.refreshers = {}
  moduleScrollFrame:SetScrollChild(moduleContainer)

  local reset = CreateModernButton(optionsFrame, "Сбросить модуль")
  reset:SetPoint("BOTTOMRIGHT", -122, 18)
  reset:SetSize(130, 24)
  reset:SetScript("OnClick", ResetActiveModule)

  local close = CreateModernButton(optionsFrame, "Закрыть")
  close:SetPoint("BOTTOMRIGHT", -22, 18)
  close:SetSize(90, 24)
  close:SetScript("OnClick", function()
    optionsFrame:Hide()
  end)

  local resize = CreateFrame("Button", nil, optionsFrame)
  resize:SetPoint("BOTTOMRIGHT", -4, 4)
  resize:SetSize(18, 18)
  resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  resize:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  resize:SetScript("OnMouseDown", function() optionsFrame:StartSizing("BOTTOMRIGHT") end)
  resize:SetScript("OnMouseUp", function() optionsFrame:StopMovingOrSizing() end)

  statusText = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  statusText:SetPoint("BOTTOMLEFT", 16, 48)
  statusText:SetPoint("RIGHT", reset, "LEFT", -12, 0)
  statusText:SetJustifyH("LEFT")

  RenderModuleList()
  RenderActiveModule()
end

local function CreateSettingsCategory()
  if settingsCategoryFrame or not _G.Settings or not Settings.RegisterCanvasLayoutCategory then return end
  settingsCategoryFrame = CreateFrame("Frame")

  local title = settingsCategoryFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", 24, -24)
  title:SetText(addon.title)

  local description = settingsCategoryFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
  description:SetWidth(560)
  description:SetJustifyH("LEFT")
  description:SetText("Модульные настройки Combat Fader, пузырей чата и исправлений мыши.")

  local open = CreateModernButton(settingsCategoryFrame, "Открыть настройки Combat Fader")
  open:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -24)
  open:SetSize(260, 34)
  open:SetScript("OnClick", function()
    if _G.SettingsPanel then SettingsPanel:Hide() end
    addon.OpenModuleSettings(db and db.activeModule or "chatbubbles")
  end)

  local category = Settings.RegisterCanvasLayoutCategory(settingsCategoryFrame, addon.title)
  Settings.RegisterAddOnCategory(category)
end

local function InitializeDB()
  CoolinatorCombatFaderDB = CoolinatorCombatFaderDB or {}
  db = CoolinatorCombatFaderDB
  CopyDefaults(db, GENERAL_DEFAULTS)
  db.modules = db.modules or {}

  -- Coolinator 12.1 умеет управлять видимостью самостоятельно. Переводим
  -- сохранённую активную страницу с удалённого модуля на пузыри чата.
  if db.activeModule == "coolinator" then
    db.activeModule = "chatbubbles"
  end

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
    if IsModuleAvailable(module) and module.Initialize then
      module:Initialize(addon.GetModuleDB(module), addon)
    end
  end
end

local frame = CreateFrame("Frame")
local function RegisterModuleEvents()
  for _, module in ipairs(addon.orderedModules) do
    for event in pairs(module.events or {}) do
      frame:RegisterEvent(event)
    end
  end
end
frame:SetScript("OnUpdate", function(_, elapsed)
  if not db then
    return
  end

  local activeModule = GetActiveModule()
  for _, module in ipairs(addon.orderedModules) do
    if IsModuleAvailable(module) and module.Update then
      local ok, status = pcall(module.Update, module, addon.GetModuleDB(module), elapsed)
      if module == activeModule and statusText and ok and status then
        statusText:SetText(status)
      end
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
frame:RegisterEvent("CVAR_UPDATE")
frame:SetScript("OnEvent", function(_, event, ...)
  local firstArg = ...
  if event == "ADDON_LOADED" and firstArg == ADDON_NAME then
    RegisterModuleEvents()
    InitializeDB()
    InitializeModules()
    CreateOptionsFrame()
    CreateSettingsCategory()
    SyncAddonCompartmentVisibility()
    C_Timer.After(0, SyncAddonCompartmentVisibility)
    C_Timer.After(0.5, SyncAddonCompartmentVisibility)
    return
  end

  if not db then
    return
  end

  if event == "PLAYER_LOGIN" then SyncAddonCompartmentVisibility() end

  for _, module in ipairs(addon.orderedModules) do
    if IsModuleAvailable(module) and module.OnEvent then
      module:OnEvent(addon.GetModuleDB(module), event, ...)
    end
  end

  addon.ApplyModules(true)
  C_Timer.After(0.15, function()
    addon.ApplyModules(true)
  end)
end)

function CombatFader_OnAddonCompartmentClick()
  addon.OpenModuleSettings(db and db.activeModule or "chatbubbles")
end

function CombatFader_OnAddonCompartmentEnter(_, owner)
  GameTooltip:SetOwner(owner or AddonCompartmentFrame, "ANCHOR_LEFT")
  GameTooltip:SetText(addon.title)
  GameTooltip:AddLine("Открыть настройки", 0.96, 0.88, 0.72)
  GameTooltip:Show()
end

function CombatFader_OnAddonCompartmentLeave()
  GameTooltip:Hide()
end

SLASH_COMBATFADER1 = "/cfader"
SLASH_COMBATFADER2 = "/ccf"
SLASH_COMBATFADER3 = "/coolifader"
SLASH_COMBATFADER4 = "/combatfader"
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
