# AGENTS.md

## Общие правила

- Всегда отвечай пользователю на русском языке.
- Основная среда разработки: Windows 11 и PowerShell.
- Не предполагай полноценное Linux/POSIX-окружение.
- Для пакетных команд используй `pnpm`, не `npm`.
- Считай доступными `rg`, `fd`, `jq`, `deno`.
- Коммиты пиши по Conventional Commits и на русском языке.

## Контекст проекта

- Проект: `Combat Fader`, модульный аддон для World of Warcraft Retail.
- Текущий модуль: `Coolinator`, плавно управляет прозрачностью root-фрейма Coolinator.
- Аддон устанавливается как папка `CoolinatorCombatFader` в `_retail_\Interface\AddOns`.
- Текущий TOC Interface: `120007`.

## Практики для WoW-аддона

- Минимизируй глобальные переменные; используй `local`.
- Не добавляй combat-автоматизацию и защищенные action-фреймы.
- Новые интеграции добавляй отдельными файлами в `CoolinatorCombatFader/Modules`.
- Общую инфраструктуру миникарты, окна настроек, SavedVariables и slash-команд держи в `CoolinatorCombatFader.lua`.
- Код должен оставаться простым для ручной установки: папка аддона копируется в `_retail_\Interface\AddOns`.
