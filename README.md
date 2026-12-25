# Forever Loot Alert

**WoW Forever 1.60.1 (Interface 16001)** · [Download 0.4.3](https://github.com/Spiller1861/ForeverLootAlert/releases/tag/v0.4.3) · [Русский](README.ru.md)

Forever Loot Alert displays actual equipment drops from dungeon and raid bosses using World of Warcraft APIs. Each notification includes the item icon, localized name, quality, boss, standard tooltip and a shrinking timer.

- Multiple movable, dismissible notifications with configurable width, height, icon size, opacity, spacing, scale and stack direction.
- Built-in WoW sounds per quality, with selection and preview.
- Equipment filtering and a configurable minimum notification quality.
- Local loot history grouped by encounter, with search, quality and name filters, and a 100-encounter limit.
- Optional group synchronization using addon messages and verified local encounter context.
- English and Russian UI.
- Class and talent branch filters, always-visible confirmed BoE equipment, optional cached Auctionator prices with source and age in the tooltip.
- Vendor sell price per item on equipment cards when the client supplies a positive price.
- Item quality and level, optional GearScore, and automatic comparison of listed stats and weapon DPS against equipped items. Hover the item icon for the full comparison.
- Diagnostics with player-facing status and troubleshooting for loot, sound, comparison, auction prices, group sharing, and saved settings.

## Installation

Extract `ForeverLootAlert-0.4.3.zip` from the release into `World of Warcraft/_forever_/Interface/AddOns/`. The folder `ForeverLootAlert` must directly contain `ForeverLootAlert.toc`. Enable the addon in the character selection screen and restart the game.

Click the round bag icon on the minimap rim to open settings. Drag it around the rim to reposition it.

| Command | Action |
|---|---|
| `/floot` | Settings |
| `/floot test` | Sample alerts |
| `/floot history` | Loot history |
| `/floot debug` | Diagnostic messages |
| `/floot reset` | Reset settings |
| `/floot status` | Version and diagnostic record count |

## Loot visibility

The client provides real item links through group loot rolls and the local loot window. Early rolls alone do not identify their source. When encounter-level loot history is available, the addon can display confirmed drops before opening a corpse. If the client provides only local loot slots, another group member using the addon can share a confirmed boss source. If neither source is available, the item cannot be reliably attributed to a boss.

Version 0.4.3 passed the local Lua test suites, including Russian and English interface checks. See the [in-game checklist](docs/TEST_CHECKLIST.md) for client verification.

The addon retains up to 250 recent diagnostic records locally in SavedVariables. Test notifications do not enter loot history.

Licensed under [MIT](LICENSE).
