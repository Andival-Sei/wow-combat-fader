const toc = await Deno.readTextFile("CoolinatorCombatFader/CoolinatorCombatFader.toc");

if (!toc.includes("## Interface: 120100, 120007")) throw new Error("TOC не поддерживает WoW Retail 12.1");
if (!toc.includes("## OptionalDeps: RondoMedia")) throw new Error("RondoMedia не подключён как необязательный источник иконок");
if (toc.includes("Modules/Coolinator.lua") || toc.includes("OptionalDeps: Coolinator")) throw new Error("TOC всё ещё загружает устаревшую интеграцию Coolinator");
if (toc.includes("nBubble") || toc.includes("Modules/NBubble.lua")) throw new Error("TOC всё ещё зависит от nBubble");

const orderedFiles = [
  "Modules/ChatBubbles/Reveal.lua", "Modules/ChatBubbles/Sender.lua",
  "Modules/ChatBubbles/Migration.lua", "Modules/ChatBubbles/Style.lua",
  "Modules/ChatBubbles/Runtime.lua", "Modules/ChatBubbles/Options.lua",
  "Modules/ChatBubbles.lua",
];
let previous = -1;
for (const file of orderedFiles) {
  const index = toc.indexOf(file);
  if (index <= previous) throw new Error(`неверный порядок TOC: ${file}`);
  previous = index;
}
if (!toc.includes("## Version: 3.2.0")) throw new Error("версия Combat Fader не обновлена до 3.2.0");
if (!toc.includes("## AddonCompartmentFunc: CombatFader_OnAddonCompartmentClick")) throw new Error("нет штатной кнопки в общей панели аддонов");
if (!toc.includes("## AddonCompartmentFuncOnEnter: CombatFader_OnAddonCompartmentEnter")) throw new Error("нет tooltip штатной кнопки");

console.log("native chat bubble TOC checks passed");
