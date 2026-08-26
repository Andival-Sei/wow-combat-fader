# Settings Sidebar, Bubble Tail, and Font Override Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Перестроить настройки Combat Fader в двухпанельное окно и расширить nBubble-модуль штатным хвостом пузыря и управляемым override шрифтов.

**Architecture:** Ядро сохраняет существующий контракт модулей, но заменяет стрелки постоянным списком кнопок слева. nBubble-модуль восстанавливает регион Tail после очистки nBubble и использует LibSharedMedia для циклического выбора и применения двух шрифтов.

**Tech Stack:** Lua 5.1, WoW Retail API, LibSharedMedia-3.0, Fengari, Deno, PowerShell.

---

### Task 1: Двухпанельное окно настроек

**Files:**
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.lua`
- Create: `scripts/check-settings-layout.ts`

- [x] **Step 1: Добавить падающую структурную проверку**

Проверить наличие `moduleListFrame`, функции `RenderModuleList`, кнопок модулей и размеры окна 700 × 540; проверить отсутствие `previousModule` и `nextModule`.

- [x] **Step 2: Запустить RED**

Run: `deno run --allow-read scripts/check-settings-layout.ts`
Expected: FAIL из-за старого окна со стрелками.

- [x] **Step 3: Реализовать двухпанельную компоновку**

Создать слева inset шириной 180, справа заголовок/описание/`moduleContainer`, снизу статус и кнопки. `RenderModuleList` пересоздаёт кнопки доступных модулей и меняет `db.activeModule` по клику.

- [x] **Step 4: Сделать общие контролы адаптивными**

В `CreateStepper` привязать кнопки `-`/`+` к правому краю parent; текст checkbox ограничить доступной шириной.

- [x] **Step 5: Запустить GREEN**

Run: `deno run --allow-read scripts/check-settings-layout.ts`
Expected: `settings layout checks passed`.

### Task 2: Штатный Tail nBubble

**Files:**
- Modify: `CoolinatorCombatFader/Modules/NBubble.lua`
- Modify: `scripts/check-nbubble.lua`

- [x] **Step 1: Добавить падающий тест политики Tail**

Проверить, что `ShouldShowTail` возвращает true только при включённых модуле, Blizzlike и `showTail`, а `GetTailTexture` возвращает `Interface\\Tooltips\\CHATBUBBLE-TAIL`.

- [x] **Step 2: Запустить RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: FAIL из-за отсутствия Tail API.

- [x] **Step 3: Реализовать игровой и preview Tail**

Для игровых пузырей восстанавливать `workFrame.Tail` после прохода nBubble, не меняя исходные anchors. Для preview создать texture 28 × 28 под backdrop. При отключении скрывать только созданный модулем preview Tail и очищать игровую Tail-текстуру.

- [x] **Step 4: Запустить GREEN**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

### Task 3: Font override через LibSharedMedia

**Files:**
- Modify: `CoolinatorCombatFader/Modules/NBubble.lua`
- Modify: `scripts/check-nbubble.lua`

- [x] **Step 1: Добавить падающие тесты выбора**

Проверить сортировку font names, циклический переход назад/вперёд, отсутствие записи при выключенном override и запись path/size при включённом.

- [x] **Step 2: Запустить RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: FAIL из-за отсутствия font override API.

- [x] **Step 3: Реализовать получение и применение шрифтов**

Получать список через `LibStub("LibSharedMedia-3.0"):List("font")`, сортировать, хранить выбранные имена и разрешать пути через `Fetch`. При override записывать `nBubbleDB.fontFace`, `senderFontFace`, `fontSize`, `senderFontSize` и обновлять видимые FontString.

- [x] **Step 4: Добавить UI выбора**

Добавить `CreateChoiceStepper` в общий UI API и использовать его для шрифта сообщения и имени; размеры менять обычными stepper.

- [x] **Step 5: Запустить GREEN**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

### Task 4: Документация, версия и установка

**Files:**
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.toc`
- Modify: `README.md`
- Modify: `scripts/check-nbubble-toc.ts`

- [x] **Step 1: Обновить версию до 2.4.0 и README**

Описать sidebar, Tail и включаемый font override.

- [x] **Step 2: Выполнить проверки**

Run: `deno run --allow-read scripts/check-settings-layout.ts`

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`

Run: `deno run --allow-read scripts/check-nbubble-toc.ts`

Run: `pnpm --package=fengari-node-cli dlx fengari -e "assert(loadfile('CoolinatorCombatFader/CoolinatorCombatFader.lua')); assert(loadfile('CoolinatorCombatFader/Modules/NBubble.lua'))"`

Run: `git diff --check`

Expected: все команды завершаются с кодом 0.

- [x] **Step 3: Установить и сверить копию**

Скопировать `CoolinatorCombatFader` в retail AddOns и сравнить каждый файл по SHA-256.
