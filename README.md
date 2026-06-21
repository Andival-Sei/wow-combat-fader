# Combat Fader

Модульный аддон для World of Warcraft Retail, который плавно управляет прозрачностью UI-фреймов по состоянию боя, наведению, выбранной цели и типу зоны.

Сейчас включен модуль для [Coolinator](https://www.curseforge.com/wow/addons/coolinator).

## Возможности

- Кнопка у миникарты для открытия настроек.
- Плавное появление и скрытие.
- Отдельная прозрачность в бою и вне боя.
- Показ при наведении.
- Показ при выбранной вражеской цели с отдельной прозрачностью.
- Отдельная прозрачность для подземелий, рейдов, PvP и сценариев.
- Модульная структура для будущих интеграций.

## Установка

1. Скопируйте папку `CoolinatorCombatFader` в:

   ```text
   World of Warcraft\_retail_\Interface\AddOns
   ```

2. Убедитесь, что `Coolinator` установлен, если нужен модуль Coolinator.
3. Включите `Combat Fader` в списке аддонов.
4. Выполните `/reload`.

## Команды

- `/cfader` - открыть настройки.
- `/ccf` - открыть настройки.
- `/coolifader` - открыть настройки.
- `/ccf on` - включить активный модуль.
- `/ccf off` - выключить активный модуль.
- `/ccf reset` - сбросить настройки активного модуля.

## Структура

```text
CoolinatorCombatFader/
  CoolinatorCombatFader.toc
  CoolinatorCombatFader.lua
  Modules/
    Coolinator.lua
```

`CoolinatorCombatFader.lua` содержит ядро: SavedVariables, окно настроек, кнопку миникарты, slash-команды и диспетчер модулей.

`Modules/Coolinator.lua` содержит интеграцию с Coolinator.
