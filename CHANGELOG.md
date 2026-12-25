# Changelog

## 0.4.3 — Minimap button fix

- Fixed the empty, unresponsive minimap button by replacing the deprecated portrait helper with a texture and mask. Mouse handlers are initialized before styling.

## 0.4.2 — Minimap button

- Added a round minimap button that opens settings and saves its position when dragged around the rim.

## 0.4.1 — Player-facing diagnostics

- Replaced the internal test list with a status panel for loot, sound, equipment comparison, auction prices, group sharing, and saved settings.
- Kept card previews in Test notifications and sound previews in Sounds.

## 0.4.0 — Automatic equipment comparison

- Replaced the manual weight editor and percentages with direct changes in item stats and weapon DPS for comparable equipment slots.
- Loot cards show a short summary. Hover over the item icon for the full comparison, including either equipped ring or trinket where applicable.

## 0.3.2 — Sound rotation

- Rotated the default sound assignments for poor, common and uncommon equipment.

## 0.3.1 — Vendor sell price

- Show the game's vendor sell price per item on loot cards, alongside the auction price for BoE equipment.

## 0.3.0 — Diagnostics and card refinement

- Added a Diagnostics tab with local checks, sample coverage, and current-version client observations.
- Displayed real talent branches under each class with parent and branch selection. Migrated obsolete class-wide specialization IDs.
- Added optional item GearScore alongside the separate stat-weight comparison percentage.
- Updated Auction Price and kept its source and age in the tooltip.
- Consolidated the card test into one action and refreshed built-in sounds for the six equipment quality settings.

## 0.2.0 — Expanded gear evaluation preview

- Recorded live boss loot history and fixed projectile/ammunition exclusion.
- Automatic card preview with no redundant button.
- Multi-class/spec filters and BoE bypass, optional Auctionator cached prices with age.
- Sourced WoWSims Forever profiles, manual editing and safe personal equipment comparison.
- Conditional upgrade and price rows, localized tooltips, prepared but empty verified drop-rate dataset.
- Version status command and LootProbe item metadata inspection.
- Four mock suites passed; new game-client paths still require confirmation.

## 0.1.1 — Release candidate

- Adjustable notification width, height, icon size, opacity, spacing and direction, with live preview.
- Individual built-in sound selection for each quality, distinct default sounds and preview.
- Bounded diagnostic log for boss events, confirmed loot, synchronization and sound results.
- Improved settings migration and source GUID resolution.
- MIT license approved by the project owner.

Pending final in-game verification of the updated presentation and delivery.

## 0.1.0 — MVP preview

- Confirmed target client build 1.60.1.71619, Interface 16001.
- Boss equipment discovery from documented encounter-specific and source-based APIs.
- Quantity-aware reconciliation of loot observations and versioned group messages.
- Native quality-colored notification cards, tooltips, timer, movement, scale and sound settings.
- Local history, search, filters and ruRU/enUS localization.
- Diagnostic and mock tests for the core, synchronization and UI.

Pending in-game validation of the production addon and license selection.
