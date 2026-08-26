local _, addon = ...

addon.ChatBubbles = addon.ChatBubbles or {}
local Options = {}
addon.ChatBubbles.Options = Options

local fallbackFonts = {
  ["Arial Narrow"] = "Fonts\\ARIALN.TTF",
  ["Friz Quadrata TT"] = "Fonts\\FRIZQT___CYR.TTF",
  ["Morpheus"] = "Fonts\\MORPHEUS_CYR.TTF",
  ["Skurri"] = "Fonts\\SKURRI_CYR.TTF",
}

local fontNames, fontPaths
local function BuildFontCatalog()
  if fontNames then return fontNames, fontPaths end
  fontPaths = {}
  for name, path in pairs(fallbackFonts) do fontPaths[name] = path end
  local LSM = _G.LibStub and LibStub("LibSharedMedia-3.0", true)
  if LSM and LSM.HashTable then
    for name, path in pairs(LSM:HashTable("font") or {}) do fontPaths[name] = path end
  end
  fontNames = {}
  for name in pairs(fontPaths) do fontNames[#fontNames + 1] = name end
  table.sort(fontNames)
  return fontNames, fontPaths
end

function Options.GetFontChoices()
  return BuildFontCatalog()
end

function Options.ResolveFont(nameOrPath)
  local _, paths = BuildFontCatalog()
  return paths[nameOrPath] or (type(nameOrPath) == "string" and nameOrPath:find("\\") and nameOrPath) or fallbackFonts["Friz Quadrata TT"]
end

local tabs = { "Основное", "Внешний вид", "Текст", "Отправитель" }
local iconModes = {
  "rondo", "class", "role", "faction", "none",
}
local iconModeLabels = {
  rondo = "RondoMedia — цвет класса", class = "Стандартная иконка класса",
  role = "Роль в группе", faction = "Фракция", none = "Без иконки",
}

local function CreateSearch(parent, db, ui)
  local search = ui.CreateSearchBox(parent)
  search:SetPoint("TOPLEFT", 4, -2)
  search:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -2)
  search:SetHeight(24)
  local groups = {
    [1] = "включ подзем рейд миникарт debug импорт",
    [2] = "масштаб отступ фон рамк хвост цвет прозрач",
    [3] = "текст печат reveal скорость длительность шрифт тень обвод центр",
    [4] = "отправитель имя класс npc икон роль фракц смещение",
  }
  search:SetScript("OnTextChanged", function(self, userInput)
    if not userInput then return end
    local query = self:GetText():lower()
    if #query < 2 then return end
    for index, words in ipairs(groups) do
      if words:find(query, 1, true) and db.optionsTab ~= index then
        db.optionsTab = index
        ui.RefreshModuleOptions()
        return
      end
    end
  end)
end

local function BuildGeneral(parent, db, ui)
  ui.CreateCheckbox(parent, "Включить пузыри чата", -78, function() return db.enabled end, function(v) db.enabled = v end)
  ui.CreateCheckbox(parent, "Скрывать в подземельях и сценариях", -112, function() return db.hideInInstances end, function(v) db.hideInInstances = v end)
  ui.CreateCheckbox(parent, "Скрывать в рейдах", -146, function() return db.hideInRaids end, function(v) db.hideInRaids = v end)
  ui.CreateCheckbox(parent, "Показывать значок в меню аддонов", -180, function() return db.showMinimapIcon end, function(v) db.showMinimapIcon = v; ui.SetMinimapButtonShown(v) end)
  ui.CreateCheckbox(parent, "Режим отладки", -214, function() return db.debug end, function(v) db.debug = v end)
  ui.CreateStepper(parent, "Масштаб окна настроек", -248, ui.Percent, 0.05, 0.75, 1.5, ui.GetOptionsScale, ui.SetOptionsScale)
  ui.CreateActionButton(parent, "Импортировать настройки nBubble повторно", -292, function()
    if type(_G.nBubbleDB) == "table" then
      addon.ChatBubbles.Migration.Import(nBubbleDB, db, true)
      ui.SetMinimapButtonShown(db.showMinimapIcon)
      ui.RefreshOptions()
    else
      ui.Print("nBubbleDB недоступен: включите nBubble на один запуск для импорта")
    end
  end)
  local info = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  info:SetPoint("TOPLEFT", 4, -332)
  info:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
  info:SetJustifyH("LEFT")
  info:SetText("После первого импорта отключите внешний nBubble и выполните /reload. Пока nBubble загружен, самостоятельный runtime остаётся пассивным.")
end

local function BuildAppearance(parent, db, ui)
  ui.CreateStepper(parent, "Масштаб пузыря", -78, ui.Percent, 0.05, 0.5, 1.5, function() return db.scale end, function(v) db.scale = v end)
  ui.CreateStepper(parent, "Внутренний отступ", -112, function(v) return math.floor(v) .. " px" end, 1, 0, 30, function() return db.padding end, function(v) db.padding = v end)
  ui.CreateCheckbox(parent, "Показывать фон", -146, function() return db.showBackground end, function(v) db.showBackground = v end)
  ui.CreateColorControl(parent, "Цвет и прозрачность фона", -180, function() return db.backgroundColor end, function(v) db.backgroundColor = v end)
  ui.CreateCheckbox(parent, "Показывать рамку", -214, function() return db.showBorder end, function(v) db.showBorder = v end)
  ui.CreateColorControl(parent, "Цвет и прозрачность рамки", -248, function() return db.borderColor end, function(v) db.borderColor = v end)
  ui.CreateStepper(parent, "Толщина рамки", -282, function(v) return math.floor(v) .. " px" end, 1, 1, 20, function() return db.borderSize end, function(v) db.borderSize = v end)
  ui.CreateCheckbox(parent, "Показывать хвост", -316, function() return db.showTail end, function(v) db.showTail = v end)
end

local function BuildText(parent, db, ui)
  ui.CreateCheckbox(parent, "Анимация печатания текста", -78, function() return db.textRevealEnabled end, function(v) db.textRevealEnabled = v end)
  ui.CreateStepper(parent, "Скорость печати", -112, function(v) return math.floor(v) .. " симв/с" end, 1, 5, 60, function() return db.revealSpeed end, function(v) db.revealSpeed = v end)
  ui.CreateStepper(parent, "Максимальная длительность", -146, function(v) return string.format("%.1f с", v) end, 0.1, 0.5, 8, function() return db.revealMaxDuration end, function(v) db.revealMaxDuration = v end)
  ui.CreateChoiceStepper(parent, "Шрифт сообщения", -180, Options.GetFontChoices, function() return db.messageFont end, function(v) db.messageFont = v end)
  ui.CreateStepper(parent, "Размер сообщения", -214, function(v) return math.floor(v) .. " px" end, 1, 6, 32, function() return db.messageFontSize end, function(v) db.messageFontSize = v end)
  ui.CreateCheckbox(parent, "Центрировать текст", -248, function() return db.textCentered end, function(v) db.textCentered = v end)
  ui.CreateCheckbox(parent, "Тень текста", -282, function() return db.fontShadow end, function(v) db.fontShadow = v end)
  ui.CreateChoiceStepper(parent, "Обводка", -316, function() return { "NONE", "NORMAL", "THICK" } end, function() return db.fontOutline end, function(v) db.fontOutline = v end)
end

local function BuildSender(parent, db, ui)
  ui.CreateCheckbox(parent, "Показывать имя отправителя", -78, function() return db.showSender end, function(v) db.showSender = v end)
  ui.CreateCheckbox(parent, "Цвет имени по классу", -112, function() return db.useClassColors end, function(v) db.useClassColors = v end)
  ui.CreateColorControl(parent, "Цвет игрока", -146, function() return db.playerColor end, function(v) db.playerColor = v end)
  ui.CreateColorControl(parent, "Цвет NPC", -180, function() return db.npcColor end, function(v) db.npcColor = v end)
  ui.CreateChoiceStepper(parent, "Шрифт имени", -214, Options.GetFontChoices, function() return db.senderFont end, function(v) db.senderFont = v end)
  ui.CreateStepper(parent, "Размер имени", -248, function(v) return math.floor(v) .. " px" end, 1, 6, 32, function() return db.senderFontSize end, function(v) db.senderFontSize = v end)
  ui.CreateStepper(parent, "Смещение имени X", -282, function(v) return math.floor(v) .. " px" end, 1, -50, 50, function() return db.senderOffsetX end, function(v) db.senderOffsetX = v end)
  ui.CreateStepper(parent, "Смещение имени Y", -316, function(v) return math.floor(v) .. " px" end, 1, -50, 10, function() return db.senderOffsetY end, function(v) db.senderOffsetY = v end)
  ui.CreateCheckbox(parent, "Показывать иконку", -350, function() return db.showIcon end, function(v) db.showIcon = v end)
  ui.CreateCheckbox(parent, "Показывать квестовый знак у NPC", -384, function() return db.showQuestIcon end, function(v) db.showQuestIcon = v end)
  ui.CreateChoiceStepper(parent, "Режим иконки", -418, function() return iconModes end, function() return db.iconMode end, function(v) db.iconMode = v end, function(v) return iconModeLabels[v] or v end)
  ui.CreateStepper(parent, "Размер иконки", -452, function(v) return math.floor(v) .. " px" end, 1, 8, 32, function() return db.iconSize end, function(v) db.iconSize = v end)
end

local function BuildPreview(parent, db)
  local preview = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  preview:SetBackdrop({ bgFile = "Interface\\FrameGeneral\\UI-Background-Rock", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 11, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
  preview:SetBackdropColor(0.14, 0.08, 0.04, 0.96)
  preview:SetBackdropBorderColor(0.52, 0.35, 0.17, 1)
  preview:SetPoint("TOPLEFT", 4, -34)
  preview:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -34)
  preview:SetHeight(190)
  local caption = preview:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  caption:SetPoint("TOPLEFT", 14, -10)
  caption:SetTextColor(0.82, 0.67, 0.43, 1)
  caption:SetText("ПРЕДПРОСМОТР")
  local bubbleFrame = CreateFrame("Frame", nil, preview)
  bubbleFrame:SetPoint("TOPLEFT", 26, -34)
  bubbleFrame:SetPoint("TOPRIGHT", preview, "TOPRIGHT", -26, -34)
  bubbleFrame:SetHeight(126)
  local layout = bubbleFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  layout:SetPoint("TOPLEFT", 16, -24)
  layout:SetPoint("BOTTOMRIGHT", bubbleFrame, "BOTTOMRIGHT", -16, 18)
  layout:SetText("Привет! Это крупный предпросмотр самостоятельного пузыря Combat Fader с анимацией печати.")
  local state = { reveal = {} }
  addon.ChatBubbles.Style.Ensure(state, preview, bubbleFrame, layout)
  addon.ChatBubbles.Style.Apply(state, db, bubbleFrame, layout)
  addon.ChatBubbles.Style.ApplySender(state, db, { name = "Пример игрока", class = "WARRIOR", isNpc = false })
  addon.ChatBubbles.Reveal.Start(state.reveal, layout:GetText(), GetTime())
  layout:SetAlpha(0)
  preview:SetScript("OnUpdate", function()
    local text = layout:GetText()
    if db.textRevealEnabled then
      text = addon.ChatBubbles.Reveal.GetText(state.reveal, GetTime(), db.revealSpeed, db.revealMaxDuration)
      if state.reveal.complete then addon.ChatBubbles.Reveal.Start(state.reveal, layout:GetText(), GetTime() + 0.6) end
    end
    addon.ChatBubbles.Style.Apply(state, db, bubbleFrame, layout)
    addon.ChatBubbles.Style.SetText(state, text)
  end)
end

function Options.Build(parent, db, ui)
  if type(db.iconMode) == "string" and db.iconMode:find("^jiberish_") then db.iconMode = "rondo" end
  db.optionsTab = math.max(1, math.min(4, db.optionsTab or 1))
  CreateSearch(parent, db, ui)
  BuildPreview(parent, db)
  ui.CreateSectionTabs(parent, tabs, -232, db.optionsTab, function(index)
    db.optionsTab = index
    ui.RefreshModuleOptions()
  end)
  local settings = CreateFrame("Frame", nil, parent)
  settings.refreshers = parent.refreshers
  settings:SetPoint("TOPLEFT", 0, -232)
  settings:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -232)
  settings:SetHeight(488)
  if db.optionsTab == 1 then BuildGeneral(settings, db, ui)
  elseif db.optionsTab == 2 then BuildAppearance(settings, db, ui)
  elseif db.optionsTab == 3 then BuildText(settings, db, ui)
  else BuildSender(settings, db, ui) end
end
