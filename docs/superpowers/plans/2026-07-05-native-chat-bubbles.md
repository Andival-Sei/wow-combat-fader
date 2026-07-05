# Native Chat Bubbles Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the nBubble compatibility layer with a standalone Combat Fader chat-bubble module that preserves every nBubble capability and includes the verified Cyrillic, Blizzlike, tail, and reveal improvements.

**Architecture:** Focused Lua components share `addon.ChatBubbles`; pure policy and migration functions expose test APIs, while Runtime is the sole owner of bubble overlays and Reveal is the sole owner of animated text. The existing Combat Fader shell provides SavedVariables, module navigation, minimap access, Addon Compartment access, and common controls.

**Tech Stack:** World of Warcraft Retail Lua 5.1 API, `C_ChatBubbles`, Blizzard frames/atlases/textures, optional LibSharedMedia-3.0, Fengari tests, Deno source/TOC checks, PowerShell installation verification.

---

### Task 1: Core module event and settings infrastructure

**Files:**
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.lua`
- Test: `scripts/check-settings-layout.ts`

- [ ] **Step 1: Write failing checks for dynamic module events and page navigation**

Add assertions that the core registers every key in `module.events`, exposes `addon.OpenModuleSettings(moduleId)`, supports hiding the shared minimap button, and provides `CreateColorControl`, `CreateSectionTabs`, and `CreateActionButton`.

- [ ] **Step 2: Run the layout check and confirm RED**

Run: `deno run --allow-read scripts/check-settings-layout.ts`
Expected: FAIL naming the first missing API.

- [ ] **Step 3: Implement the shared APIs**

Register module events after all module files load:

```lua
for _, module in ipairs(addon.orderedModules) do
  for event in pairs(module.events or {}) do
    frame:RegisterEvent(event)
  end
end
```

Expose `OpenModuleSettings`, `SetMinimapButtonShown`, color/action/tab factories, and make the Addon Compartment callback open the active module through the same navigation path.

- [ ] **Step 4: Run the layout check and confirm GREEN**

Run: `deno run --allow-read scripts/check-settings-layout.ts`
Expected: `settings layout checks passed`.

- [ ] **Step 5: Commit infrastructure**

```powershell
git add -- CoolinatorCombatFader/CoolinatorCombatFader.lua scripts/check-settings-layout.ts
git commit -m "feat: расширить инфраструктуру настроек модулей"
```

### Task 2: Pure reveal, zone, icon-profile, and migration policies

**Files:**
- Create: `CoolinatorCombatFader/Modules/ChatBubbles/Reveal.lua`
- Create: `CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua`
- Create: `CoolinatorCombatFader/Modules/ChatBubbles/Migration.lua`
- Create: `scripts/check-chat-bubbles.lua`

- [ ] **Step 1: Write failing pure Lua tests**

Test UTF-8 splitting, `Reveal.GetCount(charCount, elapsed, cps, maxDuration)`, world/party/scenario/delve/raid policy, all thirteen icon-mode identifiers, secret-safe sender fallback, complete `nBubbleDB` mapping, clamping, and one-time import semantics.

Required reveal assertions:

```lua
assert(#Reveal.SplitUtf8("Привет") == 6)
assert(Reveal.GetCount(100, 0, 22, 2.2) == 1)
assert(Reveal.GetCount(100, 2.2, 22, 2.2) == 100)
```

Required migration assertion: every source key in the parity list maps to a destination key, including `bg.color`, `bd.color`, `iconMode`, offsets, fonts, zone flags, debug, and minimap visibility.

- [ ] **Step 2: Run the pure tests and confirm RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua`
Expected: FAIL because `addon.ChatBubbles.Reveal` is absent.

- [ ] **Step 3: Implement pure components**

Expose these stable APIs:

```lua
Reveal.SplitUtf8(text)
Reveal.GetCount(charCount, elapsed, cps, maxDuration)
Reveal.Reset(state)
Sender.GetIconProfile(mode)
Sender.ResolveFallback(sender, guid)
Migration.Import(sourceDB, targetDB, force)
Migration.SourceKeys
```

Use the thirteen identifiers `jiberish_fabled`, `jiberish_fabledcore`, `jiberish_fableddimension`, `jiberish_fabledmyth`, `jiberish_fabledintothevoid`, `jiberish_fabledpixels`, `jiberish_fabledpixelsv2`, `jiberish_fabledrealm`, `jiberish_fabledrealmv2`, `class`, `role`, `faction`, and `none`; the first nine map to original Blizzard-resource treatments rather than copied media.

- [ ] **Step 4: Run the pure tests and confirm GREEN**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua`
Expected: `native chat bubble checks passed`.

- [ ] **Step 5: Commit pure components**

```powershell
git add -- CoolinatorCombatFader/Modules/ChatBubbles/Reveal.lua CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua CoolinatorCombatFader/Modules/ChatBubbles/Migration.lua scripts/check-chat-bubbles.lua
git commit -m "feat: добавить политики самостоятельных пузырей"
```

### Task 3: Runtime queue and bubble lifecycle

**Files:**
- Create: `CoolinatorCombatFader/Modules/ChatBubbles/Runtime.lua`
- Test: `scripts/check-chat-bubbles.lua`
- Test: `scripts/check-chat-bubbles-runtime.ts`

- [ ] **Step 1: Add failing lifecycle checks**

Test queue insertion/expiry, exact and normalized message matching, repeated identical messages, first scan plus delayed fallback scans, one state per container, OnHide cleanup, and `IsExternalNBubbleLoaded()` conflict suppression.

- [ ] **Step 2: Run runtime checks and confirm RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua`
Expected: FAIL because Runtime APIs are absent.

- [ ] **Step 3: Implement Runtime as sole overlay owner**

Expose:

```lua
Runtime.Enqueue(event, message, sender, guid, now)
Runtime.ExpireQueue(now)
Runtime.MatchMessage(blizzardText, now)
Runtime.ProcessAll(moduleDB)
Runtime.ResetContainer(container)
Runtime.IsExternalNBubbleLoaded()
```

Use `C_ChatBubbles.GetAllChatBubbles(false)`, preserve the Blizzard FontString as geometry, create one custom overlay per bubble frame, never compare or index secret values, and isolate each container update with `pcall`.

- [ ] **Step 4: Verify lifecycle and source guards**

Run:

```powershell
pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua
deno run --allow-read scripts/check-chat-bubbles-runtime.ts
```

Expected: both checks pass; runtime source contains no `Interface\\AddOns\\nBubble` path.

- [ ] **Step 5: Commit runtime**

```powershell
git add -- CoolinatorCombatFader/Modules/ChatBubbles/Runtime.lua scripts/check-chat-bubbles.lua scripts/check-chat-bubbles-runtime.ts
git commit -m "feat: добавить runtime пузырей чата"
```

### Task 4: Blizzlike style, sender chrome, tail, and icon profiles

**Files:**
- Create: `CoolinatorCombatFader/Modules/ChatBubbles/Style.lua`
- Modify: `CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua`
- Test: `scripts/check-chat-bubbles.lua`

- [ ] **Step 1: Add failing style parity checks**

Cover background/border show flags, RGBA, edge size, padding, scale, font/size/align/shadow/outline, sender font/colors/offset, quest icon, class/role/faction/none, nine visual profiles, and a tail bridge that removes the bottom border beneath `CHATBUBBLE-TAIL`.

- [ ] **Step 2: Run tests and confirm RED**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua`
Expected: FAIL because Style APIs are absent.

- [ ] **Step 3: Implement style application**

Use `BackdropTemplate`, `Interface\\Tooltips\\UI-Tooltip-Background`, `Interface\\Tooltips\\UI-Tooltip-Border`, `Interface\\Tooltips\\CHATBUBBLE-TAIL`, Blizzard class/role/faction textures and masks, and `crosshair_campaignquest_96` for quest NPCs. Style updates must be idempotent and reuse regions.

- [ ] **Step 4: Run tests and confirm GREEN**

Run: `pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua`
Expected: all style parity assertions pass.

- [ ] **Step 5: Commit styling**

```powershell
git add -- CoolinatorCombatFader/Modules/ChatBubbles/Style.lua CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua scripts/check-chat-bubbles.lua
git commit -m "feat: добавить оформление и отправителей пузырей"
```

### Task 5: Module orchestration and SavedVariables migration

**Files:**
- Create: `CoolinatorCombatFader/Modules/ChatBubbles.lua`
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.toc`
- Delete: `CoolinatorCombatFader/Modules/NBubble.lua`
- Modify: `scripts/check-nbubble-toc.ts`
- Test: `scripts/check-chat-bubbles.lua`

- [ ] **Step 1: Write failing module integration checks**

Require module id `chatbubbles`, all chat events, independent defaults, one-time import, `/nbubble` compatibility hooks, conflict status when external nBubble is loaded, and TOC ordering of component files before `ChatBubbles.lua`.

- [ ] **Step 2: Run checks and confirm RED**

Run:

```powershell
pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua
deno run --allow-read scripts/check-nbubble-toc.ts
```

Expected: module/TOC checks fail before integration.

- [ ] **Step 3: Implement module orchestration**

Register all chat events in `module.events`, import `nBubbleDB` once, route events to Runtime, update reveals from `module:Update`, expose debug slash behavior, and keep runtime passive while `C_AddOns.IsAddOnLoaded("nBubble")` is true.

- [ ] **Step 4: Run checks and confirm GREEN**

Run both commands from Step 2; expected outputs are pass messages.

- [ ] **Step 5: Commit integration**

```powershell
git add -- CoolinatorCombatFader/Modules/ChatBubbles.lua CoolinatorCombatFader/Modules/NBubble.lua CoolinatorCombatFader/CoolinatorCombatFader.toc scripts/check-nbubble-toc.ts scripts/check-chat-bubbles.lua
git commit -m "feat: заменить интеграцию nBubble самостоятельным модулем"
```

### Task 6: Full settings, preview, search, and compatibility entry points

**Files:**
- Create: `CoolinatorCombatFader/Modules/ChatBubbles/Options.lua`
- Modify: `CoolinatorCombatFader/Modules/ChatBubbles.lua`
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.lua`
- Test: `scripts/check-settings-layout.ts`
- Test: `scripts/check-chat-bubbles-runtime.ts`

- [ ] **Step 1: Add failing controls and parity-matrix checks**

Assert five internal tabs and a control for every row in the spec parity table, including RGBA controls, tail, reveal max duration, player/NPC colors, all icon modes, preview loop, debug, import-again action, shared minimap visibility, `/nbubble`, and Addon Compartment navigation.

- [ ] **Step 2: Run UI checks and confirm RED**

Run:

```powershell
deno run --allow-read scripts/check-settings-layout.ts
deno run --allow-read scripts/check-chat-bubbles-runtime.ts
```

Expected: FAIL naming missing tabs/controls.

- [ ] **Step 3: Build settings and preview**

Implement `Options.Build(parent, moduleDB, ui)`, a preview using the same Style and Reveal paths as runtime, searchable Russian labels, Blizzlike import confirmation, and live application for non-reload settings.

- [ ] **Step 4: Run UI checks and confirm GREEN**

Run both commands from Step 2; expected: pass messages.

- [ ] **Step 5: Commit settings**

```powershell
git add -- CoolinatorCombatFader/Modules/ChatBubbles/Options.lua CoolinatorCombatFader/Modules/ChatBubbles.lua CoolinatorCombatFader/CoolinatorCombatFader.lua scripts/check-settings-layout.ts scripts/check-chat-bubbles-runtime.ts
git commit -m "feat: добавить полные настройки пузырей чата"
```

### Task 7: Remove compatibility artifacts, document, verify, and install

**Files:**
- Modify: `README.md`
- Modify: `CoolinatorCombatFader/CoolinatorCombatFader.toc`
- Delete: `scripts/check-nbubble-core-patch.ts`
- Modify: `scripts/check-nbubble-runtime.ts`

- [ ] **Step 1: Replace old documentation and tests**

Document standalone operation, the first-run import sequence, manual disabling of external nBubble, full settings groups, and the fact that no nBubble source patch is needed. Replace legacy tests with guards against `nBubbleDB` writes outside Migration and against `OptionalDeps: nBubble`.

- [ ] **Step 2: Run the full verification suite**

Run:

```powershell
deno run --allow-read scripts/check-settings-layout.ts
deno run --allow-read scripts/check-chat-bubbles-runtime.ts
pnpm --package=fengari-node-cli dlx fengari scripts/check-chat-bubbles.lua
deno run --allow-read scripts/check-nbubble-toc.ts
pnpm --package=fengari-node-cli dlx fengari -e "assert(loadfile('CoolinatorCombatFader/CoolinatorCombatFader.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles/Reveal.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles/Sender.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles/Style.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles/Runtime.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles/Migration.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles/Options.lua')); assert(loadfile('CoolinatorCombatFader/Modules/ChatBubbles.lua'))"
git diff --check
```

Expected: every command exits 0.

- [ ] **Step 3: Install and hash-verify**

Copy `CoolinatorCombatFader/*` to `C:\Games\World of Warcraft\_retail_\Interface\AddOns\CoolinatorCombatFader`, compare SHA-256 for every source file, and verify the installed TOC version and absence of `Modules/NBubble.lua`.

- [ ] **Step 4: Preserve external nBubble for first import**

Do not delete or disable nBubble programmatically. Report that the user should `/reload`, confirm `Настройки импортированы`, then disable nBubble manually and `/reload` again for live validation.

- [ ] **Step 5: Commit final documentation**

```powershell
git add -- README.md CoolinatorCombatFader/CoolinatorCombatFader.toc scripts
git commit -m "docs: описать самостоятельные пузыри чата"
```
