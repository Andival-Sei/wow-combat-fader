# nBubble Blizzlike Style Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Разрешить свободную смену шрифтов nBubble и добавить настраиваемый Blizzlike-фон пузырей на штатных текстурах WoW.

**Architecture:** Модуль выполняет однократную миграцию несовместимых шрифтов и больше не меняет пользовательский выбор. Для каждого распознанного nBubble-контейнера он лениво создаёт `BackdropTemplate`, привязанный к тексту, и синхронизирует его с игровыми пузырями и preview.

**Tech Stack:** Lua 5.1, WoW Retail API, Fengari, Deno, PowerShell.

---

### Task 1: Однократная миграция шрифта

**Files:**
- Modify: `scripts/check-nbubble.lua`
- Modify: `CoolinatorCombatFader/Modules/NBubble.lua`

- [x] **Step 1: Добавить падающий регрессионный тест**

Проверить три сценария: несовместимый `TrashHand.ttf` заменяется один раз, пользовательский `custom-font` сохраняется, повторный `Apply` не меняет выбранный после миграции шрифт.

- [x] **Step 2: Запустить тест и подтвердить RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: FAIL на сохранении `custom-font`.

- [x] **Step 3: Реализовать миграцию**

Заменить `fixFonts` на `fontMigrationComplete`. Мигрировать только пути `Interface\\AddOns\\nBubble\\fonts\\Oswald.ttf` и `Interface\\AddOns\\nBubble\\fonts\\TrashHand.ttf`; после этого не вызывать `SetFont` у видимых пузырей.

- [x] **Step 4: Запустить тест и подтвердить GREEN**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

### Task 2: Blizzlike-backdrop

**Files:**
- Modify: `scripts/check-nbubble.lua`
- Modify: `CoolinatorCombatFader/Modules/NBubble.lua`

- [x] **Step 1: Добавить падающие тесты конфигурации и восстановления**

Проверить defaults `blizzlikeEnabled`, `backgroundAlpha`, `borderAlpha`, `borderSize`; проверить сохранение исходных `hideBackground`/`hideBorder` при включении и восстановление при отключении.

- [x] **Step 2: Запустить тест и подтвердить RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: FAIL из-за отсутствующих полей пресета.

- [x] **Step 3: Реализовать управление состоянием nBubbleDB**

При включении сохранить исходные флаги в `originalHideBackground` и `originalHideBorder`, затем установить оба в `true`. При отключении восстановить значения и очистить признак активного управления.

- [x] **Step 4: Реализовать backdrop активных пузырей**

Создавать дочерний `BackdropTemplate` с `UI-Tooltip-Background` и `UI-Tooltip-Border`, привязывать к `frame.text` с padding, задавать opacity и edgeSize, скрывать плоские `bg`/`bd*` nBubble. Обрабатывать `nBubbleSkinned` и `nBubbleIsConfigPreview`.

- [x] **Step 5: Запустить тесты**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`
Expected: `nBubble checks passed`.

### Task 3: Настройки, документация и установка

**Files:**
- Modify: `CoolinatorCombatFader/Modules/NBubble.lua`
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.toc`
- Modify: `README.md`

- [x] **Step 1: Обновить настройки модуля**

Удалить постоянный toggle шрифта. Добавить toggle Blizzlike и stepper для прозрачности фона, прозрачности рамки и толщины рамки.

- [x] **Step 2: Обновить версию и README**

Установить версию `2.3.0`, описать однократную миграцию шрифта и Blizzlike-пресет.

- [x] **Step 3: Выполнить полную проверку**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-nbubble.lua`

Run: `deno run --allow-read scripts/check-nbubble-toc.ts`

Run: `pnpm --package=fengari-node-cli dlx fengari -e "assert(loadfile('CoolinatorCombatFader/Modules/NBubble.lua'))"`

Run: `git diff --check`

Expected: все команды завершаются с кодом 0.

- [x] **Step 4: Установить и сверить копию**

Скопировать `CoolinatorCombatFader` в `C:\Games\World of Warcraft\_retail_\Interface\AddOns\CoolinatorCombatFader` и подтвердить совпадение файлов по SHA-256.
