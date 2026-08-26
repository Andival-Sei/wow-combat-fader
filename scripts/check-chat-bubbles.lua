local registeredModule
SlashCmdList = {}
unpack = unpack or table.unpack
local addon = {
  ChatBubbles = {},
  RegisterModule = function(module) registeredModule = module end,
}

local function Load(path)
  local chunk = assert(loadfile(path))
  chunk("CoolinatorCombatFader", addon)
end

Load("CoolinatorCombatFader/Modules/ChatBubbles/Reveal.lua")
Load("CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua")
Load("CoolinatorCombatFader/Modules/ChatBubbles/Migration.lua")
Load("CoolinatorCombatFader/Modules/ChatBubbles/Style.lua")
Load("CoolinatorCombatFader/Modules/ChatBubbles/Runtime.lua")

local Reveal = assert(addon.ChatBubbles.Reveal, "Reveal не зарегистрирован")
local chars = Reveal.SplitUtf8("Привет")
assert(#chars == 6, "UTF-8 символы считаются неверно")
assert(Reveal.GetCount(100, 0, 22, 2.2) == 1, "первый символ не показывается сразу")
assert(Reveal.GetCount(100, 1.1, 22, 2.2) == 50, "ускоренный reveal идёт неравномерно")
assert(Reveal.GetCount(100, 2.2, 22, 2.2) == 100, "длинный reveal не завершается вовремя")
assert(Reveal.GetCount(4, 0.1, 20, 2.2) == 2, "короткий reveal игнорирует заданную скорость")

local Sender = assert(addon.ChatBubbles.Sender, "Sender не зарегистрирован")
local iconModes = {
  "rondo",
  "jiberish_fabled", "jiberish_fabledcore", "jiberish_fableddimension",
  "jiberish_fabledmyth", "jiberish_fabledintothevoid", "jiberish_fabledpixels",
  "jiberish_fabledpixelsv2", "jiberish_fabledrealm", "jiberish_fabledrealmv2",
  "class", "role", "faction", "none",
}
for _, mode in ipairs(iconModes) do
  local profile = Sender.GetIconProfile(mode)
  assert(type(profile) == "table" and profile.id == mode, "нет icon profile: " .. mode)
end
assert(Sender.GetIconProfile("unknown").id == "class", "неверный fallback icon mode")
assert(Sender.ResolveFallback("Андиваль-Ревущий фьорд", "Player-1-1").name == "Андиваль", "realm не удалён из имени")
assert(Sender.ResolveFallback(nil, "Creature-0-0-0-0-1-0").isNpc == true, "NPC GUID не распознан")
UnitName = function(unit) if unit == "target" then return "Ханам-матра-Сарест" end end
UnitGUID = function() return nil end
UnitIsPlayer = function(unit) return unit ~= "target" end
UnitClass = function() return nil, nil end
UnitGroupRolesAssigned = function() return "NONE" end
UnitFactionGroup = function() return nil end
assert(Sender.Resolve("Ханам-матра-Сарест", nil).isNpc == true, "NPC без доступного GUID ошибочно распознан как игрок")
assert(Sender.ShouldShowIcon({ isNpc = true }, "class", true) == false, "NPC без квеста получил class atlas")
assert(Sender.ShouldShowIcon({ isNpc = true, isQuest = true }, "class", true, true) == true, "квестовая иконка NPC скрыта")
assert(Sender.ShouldShowIcon({ isNpc = true, isQuest = true, class = "WARRIOR" }, "class", true, false) == false, "NPC получил классовую иконку при выключенном quest marker")
assert(Sender.GetClassIconTexture("WARRIOR", true):find("RondoMedia", 1, true), "класс не использует RondoMedia")
assert(Sender.GetClassIconTexture("WARRIOR", false) == nil, "RondoMedia используется при отключённой зависимости")
assert(Sender.ShouldShowIcon({ role = nil }, "role", true) == false, "неизвестная роль показывает чужую иконку")
assert(Sender.ShouldShowIcon({ faction = "Horde" }, "faction", true) == true, "известная фракция не показана")

local Migration = assert(addon.ChatBubbles.Migration, "Migration не зарегистрирован")
local source = {
  enabled = true, showSender = true, debug = true, hideInInstances = true, hideInRaids = false,
  scale = 1.1, fontFace = "Interface\\AddOns\\nBubble\\fonts\\Oswald.ttf", fontSize = 14,
  senderFontFace = "Fonts\\ARIALN.TTF", senderFontSize = 15,
  senderOffsetX = 7, senderOffsetY = -9, showClassIcon = true,
  iconMode = "jiberish_fabledmyth", classIconSize = 21,
  hideBorder = false, hideBackground = false, paddingSize = 12,
  fontShadow = true, fontOutline = "THICK", textCentered = true,
  textRevealEnabled = true, textRevealSpeed = 33, useClassColors = false,
  senderColor = { 0.2, 0.3, 0.4 }, npcSenderColor = { 1, 0.8, 0 },
  showMinimapIcon = false, bg = { color = { 0.1, 0.2, 0.3, 0.7 } },
  bd = { size = 4, color = { 0.6, 0.5, 0.4, 0.9 } },
}
local target = {}
local imported = Migration.Import(source, target, false)
assert(imported == true and target.importVersion == Migration.VERSION, "импорт не отмечен")
assert(target.scale == 1.1 and target.padding == 12 and target.borderSize == 4, "геометрия не импортирована")
assert(target.messageFont == "Friz Quadrata TT" and target.senderFont == "Arial Narrow", "несовместимые пути шрифтов не мигрированы")
assert(target.revealSpeed == 33 and target.revealMaxDuration == 2.2, "reveal не импортирован")
assert(target.iconMode == "rondo" and target.iconSize == 21, "иконки не переведены на RondoMedia")
assert(target.backgroundColor[4] == 0.7 and target.borderColor[4] == 0.9, "RGBA не импортирован")
assert(target.showMinimapIcon == false and target.debug == true, "общие настройки не импортированы")
target.scale = 0.6
assert(Migration.Import(source, target, false) == false and target.scale == 0.6, "повторный импорт перезаписал настройки")
assert(Migration.Import(source, target, true) == true and target.scale == 1.1, "принудительный импорт не работает")
for _, key in ipairs(Migration.SourceKeys) do
  assert(source[key] ~= nil, "паритетный ключ отсутствует в тесте: " .. key)
end

local Style = assert(addon.ChatBubbles.Style, "Style не зарегистрирован")
local backdrop = Style.GetBackdropSpec(12)
assert(backdrop.bgFile == "Interface\\Tooltips\\UI-Tooltip-Background", "фон не Blizzlike")
assert(backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border" and backdrop.edgeSize == 12, "рамка не Blizzlike")
assert(Style.GetTailTexture() == "Interface\\Tooltips\\CHATBUBBLE-TAIL", "используется нештатный хвост")
assert(Style.ShouldHideForInstance({ hideInInstances = true }, true, "party", false) == true, "подземелье не скрывается")
assert(Style.ShouldHideForInstance({ hideInInstances = true }, true, "scenario", true) == false, "delve ошибочно скрывается")
assert(Style.ShouldHideForInstance({ hideInRaids = true }, true, "raid", false) == true, "рейд не скрывается")

local Runtime = assert(addon.ChatBubbles.Runtime, "Runtime не зарегистрирован")
Runtime.ClearQueue()
assert(Runtime.Enqueue("CHAT_MSG_SAY", "Привет", "Андиваль", "Player-1-1", 10) == true, "сообщение не попало в очередь")
local match = Runtime.MatchMessage("Привет", 10.2)
assert(match and match.sender == "Андиваль", "пузырь не сопоставлен с очередью")
Runtime.Enqueue("CHAT_MSG_SAY", "Одинаково", "Первый", "Player-1-1", 11)
Runtime.Enqueue("CHAT_MSG_SAY", "Одинаково", "Второй", "Player-1-2", 11.1)
assert(Runtime.MatchMessage("Одинаково", 11.2).sender == "Первый", "одинаковые сообщения сопоставлены не по очереди")
assert(Runtime.MatchMessage("Одинаково", 11.3).sender == "Второй", "второе одинаковое сообщение потеряно")
Runtime.Enqueue("CHAT_MSG_SAY", "Старое", "NPC", "Creature-1", 1)
Runtime.ExpireQueue(4)
assert(Runtime.MatchMessage("Старое", 4) == nil, "просроченная запись осталась в очереди")
Runtime.Enqueue("CHAT_MSG_SAY", "Секретный fallback", "NPC", "Creature-2", 5)
assert(Runtime.TakeNext(5.1).message == "Секретный fallback", "redacted bubble не получает сообщение из очереди")
local state = Runtime.GetState({})
state.message = "test"
Runtime.ResetState(state)
assert(state.message == nil and state.reveal.message == nil, "состояние container не очищено")

Load("CoolinatorCombatFader/Modules/ChatBubbles/Options.lua")
Load("CoolinatorCombatFader/Modules/ChatBubbles.lua")
assert(registeredModule and registeredModule.id == "chatbubbles", "самостоятельный модуль не зарегистрирован")
assert(registeredModule.requiredAddon == nil, "модуль всё ещё зависит от nBubble")
assert(registeredModule.events.CHAT_MSG_SAY and registeredModule.events.CHAT_MSG_MONSTER_SAY, "chat events не зарегистрированы")
assert(registeredModule.defaults.showTail == true and registeredModule.defaults.textRevealEnabled == true, "Blizzlike/reveal defaults потеряны")
assert(type(registeredModule.BuildOptions) == "function", "полные настройки не подключены")

local function Texture(texture)
  local t = { texture = texture, alpha = 1, shown = true, width = 20, height = 20 }
  function t:GetObjectType() return "Texture" end
  function t:SetTexture(value) self.texture = value end
  function t:GetTexture() return self.texture end
  function t:SetAlpha(value) self.alpha = value end
  function t:GetAlpha() return self.alpha end
  function t:SetSize(w, h) self.width, self.height = w, h end
  function t:GetWidth() return self.width end
  function t:GetHeight() return self.height end
  function t:SetPoint() end
  function t:ClearAllPoints() end
  function t:SetAllPoints() end
  function t:SetColorTexture() end
  function t:SetVertexColor() end
  function t:SetTexCoord() end
  function t:SetAtlas(value) self.atlas = value end
  function t:AddMaskTexture(value) self.mask = value end
  function t:RemoveMaskTexture(value) if self.mask == value then self.mask = nil end end
  function t:SetShown(value) self.shown = value end
  function t:Show() self.shown = true end
  function t:Hide() self.shown = false end
  function t:IsShown() return self.shown end
  return t
end

local function FontString(parent, text)
  local f = { parent = parent, text = text or "", alpha = 1, shown = true }
  function f:GetObjectType() return "FontString" end
  function f:GetParent() return self.parent end
  function f:GetText() return self.text end
  function f:SetText(value) self.text = value end
  function f:SetAlpha(value) self.alpha = value end
  function f:GetAlpha() return self.alpha end
  function f:SetPoint() end
  function f:ClearAllPoints() end
  function f:SetWidth() end
  function f:SetWordWrap() end
  function f:SetNonSpaceWrap() end
  function f:SetMaxLines() end
  function f:SetFont() end
  function f:SetJustifyH() end
  function f:SetShadowColor() end
  function f:SetShadowOffset() end
  function f:SetTextColor(...) self.textColor = { ... } end
  function f:GetStringWidth() return #self.text * 7 end
  function f:SetShown(value) self.shown = value end
  function f:Show() self.shown = true end
  function f:Hide() self.shown = false end
  return f
end

local function Frame()
  local f = { regions = {}, children = {}, scale = 1, shown = true, level = 2 }
  function f:GetObjectType() return "Frame" end
  function f:GetRegions() return unpack(self.regions) end
  function f:GetChildren() return unpack(self.children) end
  function f:CreateFontString() local v = FontString(self); self.regions[#self.regions + 1] = v; return v end
  function f:CreateTexture() local v = Texture(); self.regions[#self.regions + 1] = v; return v end
  function f:CreateMaskTexture() local v = Texture(); self.regions[#self.regions + 1] = v; return v end
  function f:GetFrameLevel() return self.level end
  function f:SetFrameLevel(value) self.level = value end
  function f:SetScale(value) self.scale = value end
  function f:GetScale() return self.scale end
  function f:SetSize() end
  function f:SetWidth() end
  function f:SetPoint() end
  function f:ClearAllPoints() end
  function f:SetBackdrop() end
  function f:SetBackdropColor() end
  function f:SetBackdropBorderColor(...) self.borderColor = { ... } end
  function f:SetShown(value) self.shown = value end
  function f:Show() self.shown = true end
  function f:Hide() self.shown = false end
  function f:IsShown() return self.shown end
  function f:HookScript(event, callback) self[event] = callback end
  return f
end

_G.CreateFrame = function() return Frame() end
local container = Frame()
local bubbleFrame = Frame()
local center = Texture("native-center")
local nativeTail = Texture("native-tail")
local nativeString = FontString(bubbleFrame, "Проверка пузыря")
bubbleFrame.Center, bubbleFrame.Tail, bubbleFrame.String = center, nativeTail, nativeString
bubbleFrame.regions = { center, nativeTail, nativeString }
container.children = { bubbleFrame }
Runtime.ClearQueue()
Runtime.Enqueue("CHAT_MSG_SAY", "Проверка пузыря", "Андиваль", "Player-1-1", 20)
assert(Runtime.ProcessContainer(container, registeredModule.defaults, 20) == true, "runtime не обработал модель пузыря")
local liveState = Runtime.GetState(container)
assert(liveState.overlay.text == "П", "первый символ не появился сразу")
assert(nativeString.alpha == 0, "Blizzard-текст не скрыт после готовности overlay")
assert(nativeTail.texture == "Interface\\Tooltips\\CHATBUBBLE-TAIL", "штатный Tail не применён")
CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 } }
Style.ApplySender(liveState, registeredModule.defaults, { name = "Воин", class = "WARRIOR" })
assert(liveState.icon.texture == "Interface\\WorldStateFrame\\Icons-Classes", "без RondoMedia не включился Blizzard-fallback")
Style.ApplySender(liveState, registeredModule.defaults, { name = "Квест", isNpc = true, isQuest = true })
assert(liveState.icon.mask == nil and liveState.iconFrame.borderColor[4] == 0, "квестовая иконка получила рамку или маску")
assert(liveState.icon.texture == Sender.QUEST_TEXTURE, "NPC получил не квестовую текстуру")
assert(liveState.senderText.textColor[1] == registeredModule.defaults.npcColor[1] and liveState.senderText.textColor[2] == registeredModule.defaults.npcColor[2], "NPC не использует собственный цвет имени")
Runtime.ProcessContainer(container, registeredModule.defaults, 22.2)
assert(liveState.overlay.text == "Проверка пузыря", "полный текст не завершён к лимиту")
Runtime.ResetContainer(container)
assert(nativeString.alpha == 1 and nativeTail.texture == "native-tail", "Blizzard-регионы не восстановлены")

print("native chat bubble checks passed")
