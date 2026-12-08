# CHANGELOG - Forever Farmradar

## [1.1.5] - 2026-12-08
### Fixed
- Fixed EnhanceQoL Button Bag compatibility: parented `ForeverFarmradarMinimapButton` to `Minimap`, removed fixed frame strata/level locks, and guarded position/drag updates when managed by a button bag.
- Preserved the EnhanceQoL Button Bag launcher (and own minimap button when not bagged) in place while the Farmradar HUD is active instead of hiding it with minimap chrome.

## [1.1.4] - 2026-12-03
### Changed
- Translated `README.md` and `CHANGELOG.md` to English as the primary documentation language.

## [1.1.3] - 2026-12-03
### Changed
- Removed legacy slash commands (`/fr3d`, `/farmradar`, `/farmradar3d`) from code, localization, and `README.md`; only `/ffr` and `/foreverfarmradar` remain active.

## [1.1.2] - 2026-12-03
### Changed
- Release sync for automatic CurseForge webhook build (`v1.1.2`, Project ID `1832258`).
- Updated `README.md` with CurseForge project link and current release status.
### Added
- CurseForge packager configuration (`.pkgmeta` with `package-as: ForeverFarmradar` + `manual-changelog`, and `X-Curse-Project-ID: 1832258` in `ForeverFarmradar.toc`).

## [1.1.0] - 2026-12-02
### Changed
- Full rename to `Forever Farmradar` (`ForeverFarmradar/`, `ForeverFarmradar.toc`, `ForeverFarmradar.lua`, `ForeverFarmradar.png`, `ForeverFarmradarDB`, bindings, frames, asset paths, settings, chat prefix, tooltips) including `X-Website` pointing to https://github.com/G-Mein/Forever-Farmradar.
- Resolution-independent dragging all the way to outer screen edges (dynamic bounds from `UIParent:GetWidth()/GetHeight()`, expanded `offsetX` -2500..2500 / `offsetY` -1500..1500).
- Expanded radar diameter range to 160..900 px.
### Added
- Interactive live-resize handle on the bottom-right corner of the unlocked frame (1:1 circle, live pixel readout, combat guard, settings sync).
- Master radar transparency / opacity (`hudAlpha` 15..100%) for minimap, contrast disc, and overlay elements in Settings (`HUD & Appearance`) and via `/ffr alpha <15-100>`.
- New slash aliases `/ffr` and `/foreverfarmradar`.
- Full 5-language localization (`Locale.lua` + TOC `Notes-*`) for English (`enUS`/`enGB`), German (`deDE`), Spanish (`esES`/`esMX`), French (`frFR`), and Russian (`ruRU`).

## [1.0.0] - 2026-11-24
### Added
- Initial release for WoW Forever 1.60.1.71037 (Interface 16001) as a standalone FarmHud-style live minimap HUD.
- Minimap HUD engine (`Hud.lua`) with one-time full snapshot/restore, smooth background fade (`bgFade` 0..100%), dot scaling (`dotScale` 1.0..2.4x) with size compensation, click-through, mouse drag + X/Y offset, instance auto-pause, control bar, and combat-lockdown queue.
- Sibling overlay engine (`Overlay.lua`) with HBD-accurate world-to-radar projection, rotating N/E/S/W compass, range rings, crosshair, and 80 pooled pin frames.
- Data source adapters (`Sources.lua`, `Data.lua`) for Questie/Blizzard quest objectives, profession-aware Skinning corpse markers (`GetProfessions`/`GetProfessionInfo` + loot/spell events + learned spots), live `C_Minimap` tracking sync + service highlighting (Questie Townsfolk / LibQuestieDB NpcDB + Mailboxes), and optional verified Classic/Forever Herb/Ore spawns from LibQuestieDB with auto-learning and cooldown fade.
- Native Blizzard Settings (`Options.lua`), keybindings (`Bindings.xml`), slash commands, Addon Compartment, stationary minimap button on `MinimapCluster` (angle 260), and custom artwork (`logo.tga`, `disc.tga`, `ring.tga`, `circle_mask.tga`, `dot.tga`).
