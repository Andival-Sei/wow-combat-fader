const source = await Deno.readTextFile("CoolinatorCombatFader/CoolinatorCombatFader.lua");

function requireText(fragment: string, message: string): void {
  if (!source.includes(fragment)) throw new Error(message);
}

function rejectText(fragment: string, message: string): void {
  if (source.includes(fragment)) throw new Error(message);
}

requireText("local moduleListFrame", "отсутствует левая панель модулей");
requireText("RenderModuleList = function", "отсутствует рендер списка модулей");
requireText("optionsFrame:SetSize(700, 540)", "окно не переведено на новый размер");
requireText("CreateModernButton(moduleListFrame", "список модулей не создаёт современные кнопки");
requireText("minus:SetPoint(\"TOPRIGHT\", parent, \"TOPRIGHT\"", "stepper не адаптирован к ширине панели");
requireText("moduleScrollFrame:EnableMouseWheel(true)", "правая панель не получила современную прокрутку");
requireText("function addon.CreateChoiceStepper", "отсутствует общий выбор из списка");
requireText("function addon.CreateColorControl", "отсутствует цветовой контрол");
requireText("function addon.CreateSectionTabs", "отсутствуют внутренние вкладки модуля");
requireText("function addon.CreateActionButton", "отсутствует action-кнопка");
requireText("function addon.OpenModuleSettings", "нельзя открыть страницу модуля программно");
requireText("function addon.RefreshModuleOptions", "внутренние вкладки не могут перестроить правую панель");
requireText("function addon.SetMinimapButtonShown", "нет управления общей кнопкой миникарты");
requireText('addon.iconTexture = "Interface\\\\Icons\\\\INV_Misc_Note_01"', "значок аддона не заменён на надёжную штатную текстуру");
rejectText('CreateFrame("Button", "CombatFaderMinimapButton"', "осталась отдельная кнопка прямо на миникарте");
requireText("CombatFader_OnAddonCompartmentClick", "нет обработчика штатной кнопки в общей панели аддонов");
requireText("Settings.RegisterCanvasLayoutCategory", "аддон не зарегистрирован в настройках модификаций");
requireText("Settings.RegisterAddOnCategory", "категория аддона не добавлена в настройки модификаций");
requireText("local UI_TEXTURES =", "нет текстурированного визуального языка настроек");
requireText("UI-Background-Rock", "фон настроек остался плоским ElvUI-подобным");
requireText("UI-Tooltip-Border", "нет тёплой Blizzard-рамки в стиле Plumber");
requireText("CreateTexturedPanel", "панели настроек не используют фактурные карточки");
rejectText("0.18, 0.78, 0.68", "в палитре остался бирюзовый ElvUI-акцент");
rejectText("BasicFrameTemplateWithInset", "окно настроек осталось на устаревшем Blizzard-шаблоне");
rejectText("UICheckButtonTemplate", "настройки всё ещё используют устаревшие чекбоксы");
requireText("local UI_COLORS =", "нет единой современной палитры настроек");
requireText("CreateModernButton", "кнопки настроек не переведены на современный стиль");
requireText("CreateToggle", "переключатели настроек не переведены на современный стиль");
requireText("function addon.SetOptionsScale", "нет масштаба окна настроек");
requireText("optionsFrame:SetResizable(true)", "окно настроек нельзя изменить по размеру");
requireText("optionsWidth", "размер окна не сохраняется");
requireText("for event in pairs(module.events or {})", "события модулей не регистрируются динамически");
requireText('activeModule = "chatbubbles"', "после удаления Coolinator выбрана неверная стартовая страница");
requireText('if db.activeModule == "coolinator" then', "нет миграции с удалённой страницы Coolinator");
requireText('SLASH_COMBATFADER4 = "/combatfader"', "нет понятной slash-команды /combatfader");
rejectText("local previousModule", "в окне осталась кнопка предыдущего модуля");
rejectText("local nextModule", "в окне осталась кнопка следующего модуля");

console.log("settings layout checks passed");
