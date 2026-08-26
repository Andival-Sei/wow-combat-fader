# nBubble Cyrillic Fix Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Добавить модуль Combat Fader, исправляющий шрифты и повреждённый русский текст nBubble без изменения файлов nBubble.

**Architecture:** `Modules/NBubble.lua` регистрирует обычный модуль Combat Fader, меняет SavedVariables nBubble на стандартный кириллический шрифт WoW и консервативно восстанавливает mojibake в FontString интерфейса. Чистая логика декодирования вынесена в экспортируемую тестовую таблицу, а runtime-часть ограничена фреймами nBubble и активным окном его настроек.

**Tech Stack:** Lua 5.1 / WoW Retail API, PowerShell, pnpm.

---

## Структура файлов

- `CoolinatorCombatFader/Modules/NBubble.lua` — декодер, обход UI, настройка шрифтов и регистрация модуля.
- `CoolinatorCombatFader/CoolinatorCombatFader.toc` — необязательная зависимость и порядок загрузки модуля.
- `scripts/check-nbubble.lua` — автономные проверки чистого декодера с заглушками WoW API.
- `README.md` — описание новой интеграции и структуры.

### Task 1: Проверяемый декодер mojibake

**Files:**
- Create: `scripts/check-nbubble.lua`
- Create: `CoolinatorCombatFader/Modules/NBubble.lua`

- [x] **Step 1: Создать падающую проверку**

Проверка загружает модуль с заглушкой `addon.RegisterModule`, вызывает `module.test.RepairMojibake` и ожидает:

```lua
assert(repair("ÐÐ°ÑÑ‚Ñ€Ð¾Ð¹ÐºÐ¸") == "Настройки")
assert(repair("Настройки") == "Настройки")
assert(repair("Open Settings") == "Open Settings")
```

- [x] **Step 2: Запустить проверку до реализации**

Run: `lua scripts/check-nbubble.lua`
Expected: FAIL, потому что файл модуля или `RepairMojibake` ещё отсутствует.

- [x] **Step 3: Реализовать чистый декодер**

В `NBubble.lua` добавить обратное преобразование символов Latin-1/Windows-1252 в исходные байты, проверку маркеров `Ð`, `Ñ`, `â` и условие, что восстановленная строка содержит UTF-8-кириллицу.

- [x] **Step 4: Повторить проверку**

Run: `lua scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

### Task 2: Runtime-интеграция Combat Fader

**Files:**
- Modify: `CoolinatorCombatFader/Modules/NBubble.lua`
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.toc`

- [x] **Step 1: Добавить тесты структуры модуля**

Проверить наличие `id = "nbubble"`, трёх default-флагов и функции `BuildOptions`, а также отсутствие выполнения UI-кода в тестовом окружении.

- [x] **Step 2: Реализовать применение шрифтов**

При включённом исправлении присваивать:

```lua
nBubbleDB.fontFace = "Fonts\\FRIZQT___CYR.TTF"
nBubbleDB.senderFontFace = "Fonts\\FRIZQT___CYR.TTF"
```

Затем обновлять доступные FontString внутри `nBubbleConfigFrame`, `nBubbleInterfacePanel`, `nBubbleMinimapReloadDlg` и текущих chat bubbles.

- [x] **Step 3: Реализовать динамическое исправление UI**

Обходить регионы и дочерние фреймы рекурсивно, менять только FontString с подтверждённым mojibake. Пока `nBubbleConfigFrame` открыт, раз в 0,2 секунды сканировать его и видимые дочерние элементы `UIParent`, чтобы охватить выпадающие списки и подсказки.

- [x] **Step 4: Подключить загрузку**

Добавить `nBubble` в `OptionalDeps` и строку `Modules\\NBubble.lua` после существующих модулей.

- [x] **Step 5: Запустить проверки**

Run: `lua scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

### Task 3: Документация и итоговая проверка

**Files:**
- Modify: `README.md`

- [x] **Step 1: Обновить README**

Описать автоматическую замену обоих шрифтов nBubble, восстановление русских строк и отсутствие изменений в файлах стороннего аддона.

- [x] **Step 2: Проверить репозиторий**

Run: `git diff --check`
Expected: без ошибок.

Run: `lua scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

Run: `git diff -- CoolinatorCombatFader README.md scripts docs/superpowers/plans`
Expected: только изменения текущей задачи плюс ранее существовавшие пользовательские правки.

- [x] **Step 3: Установить актуальную сборку для ручной проверки**

Скопировать папку `CoolinatorCombatFader` в `C:\Games\World of Warcraft\_retail_\Interface\AddOns\CoolinatorCombatFader` с сохранением структуры. Не изменять `nBubble`.
