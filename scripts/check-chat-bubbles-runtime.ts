const runtime = await Deno.readTextFile("CoolinatorCombatFader/Modules/ChatBubbles/Runtime.lua");
const style = await Deno.readTextFile("CoolinatorCombatFader/Modules/ChatBubbles/Style.lua");
const sender = await Deno.readTextFile("CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua");

function requireText(source: string, fragment: string, message: string): void {
  if (!source.includes(fragment)) throw new Error(message);
}

function rejectText(source: string, fragment: string, message: string): void {
  if (source.includes(fragment)) throw new Error(message);
}

requireText(runtime, "C_ChatBubbles.GetAllChatBubbles", "runtime не читает Blizzard chat bubbles");
requireText(runtime, "Runtime.ResetContainer", "нет очистки повторно используемого container");
requireText(runtime, "Runtime.ResetAll", "выключение модуля не восстанавливает Blizzard bubbles");
requireText(runtime, "Runtime.TakeNext", "нет fallback для redacted bubble text");
requireText(runtime, "pcall(Runtime.ProcessContainer", "ошибка одного bubble не изолирована");
requireText(style, "CHATBUBBLE-TAIL", "нет штатного хвоста");
requireText(style, "bubbleFrame.Tail", "хвост не использует штатное позиционирование Blizzard");
requireText(style, "CombatFaderChatBubbleOverlay", "нет единственного overlay-владельца текста");
requireText(style, "Sender.GetClassIconTexture", "иконки классов не используют RondoMedia");
requireText(style, "Sender.QUEST_TEXTURE", "квестовый знак не использует отдельную штатную текстуру");
requireText(style, "if senderInfo.isQuest then border = profileColors.none end", "у квестового маркера осталась лишняя рамка");
requireText(sender, "Interface\\\\GossipFrame\\\\AvailableQuestIcon", "нет корректной квестовой иконки NPC");
requireText(sender, "UnitIsPlayer", "тип NPC не уточняется по найденному unit");
requireText(sender, "RondoMedia\\\\media\\\\Class_icons\\\\class_colored border\\\\32x32", "нет пути к RondoMedia class icons");
rejectText(runtime + style + sender, "Interface\\AddOns\\nBubble", "production-код зависит от файлов nBubble");
rejectText(runtime + style + sender, "nBubbleDB", "runtime пишет в SavedVariables nBubble");

console.log("native chat bubble runtime checks passed");
