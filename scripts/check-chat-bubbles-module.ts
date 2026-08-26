const source = await Deno.readTextFile("CoolinatorCombatFader/Modules/ChatBubbles.lua");
const options = await Deno.readTextFile("CoolinatorCombatFader/Modules/ChatBubbles/Options.lua");
if (!options.includes("ui.RefreshModuleOptions()")) throw new Error("вкладки не перестраивают настройки");

if (!source.includes('id = "chatbubbles"') || source.includes("requiredAddon")) throw new Error("модуль не самостоятельный");
if (!source.includes("Runtime.Enqueue") || !source.includes("Runtime.ProcessAll")) throw new Error("runtime не подключён");
if (!source.includes('SLASH_NBUBBLE1 = "/nbubble"')) throw new Error("/nbubble не сохранён");

for (const tab of ["Основное", "Внешний вид", "Текст", "Отправитель"]) {
  if (!options.includes(tab)) throw new Error(`нет вкладки ${tab}`);
}
if (!options.includes('local tabs = { "Основное", "Внешний вид", "Текст", "Отправитель" }')) throw new Error("предпросмотр всё ещё выделен в отдельную вкладку");
if (!options.includes("BuildPreview(parent, db)")) throw new Error("предпросмотр не встроен в общую страницу настроек");
if (!options.includes("preview:SetHeight(190)")) throw new Error("предпросмотр остался слишком маленьким");
if (!options.includes("local settings = CreateFrame(\"Frame\", nil, parent)")) throw new Error("настройки не отделены от постоянного предпросмотра");
if (!options.includes("settings.refreshers = parent.refreshers")) throw new Error("встроенная панель настроек не подключена к обновлению контролов");
if (!options.includes("iconModeLabels")) throw new Error("режимы иконок показываются техническими идентификаторами");

const parityLabels = [
  "Включить пузыри чата", "Скрывать в подземельях и сценариях", "Скрывать в рейдах",
  "Показывать значок в меню аддонов", "Режим отладки", "Масштаб окна настроек",
  "Импортировать настройки nBubble повторно", "Масштаб пузыря", "Внутренний отступ",
  "Показывать фон", "Цвет и прозрачность фона", "Показывать рамку",
  "Цвет и прозрачность рамки", "Толщина рамки", "Показывать хвост",
  "Анимация печатания текста", "Скорость печати", "Максимальная длительность",
  "Шрифт сообщения", "Размер сообщения", "Центрировать текст", "Тень текста", "Обводка",
  "Показывать имя отправителя", "Цвет имени по классу", "Цвет игрока", "Цвет NPC",
  "Шрифт имени", "Размер имени", "Смещение имени X", "Смещение имени Y",
  "Показывать иконку", "Показывать квестовый знак у NPC", "Режим иконки", "Размер иконки",
];

for (const label of parityLabels) {
  if (!options.includes(label)) throw new Error(`нет настройки ${label}`);
}

console.log(`native chat bubble module checks passed (${parityLabels.length} settings)`);
