# CHANGELOG - Forever Farmradar

## [1.1.3] - 2026-12-03
### Changed
- Alte Legacy-Slash-Befehle (`/fr3d`, `/farmradar`, `/farmradar3d`) aus Code, Lokalisierung und `README.md` entfernt; nur noch `/ffr` und `/foreverfarmradar` aktiv.

## [1.1.2] - 2026-12-03
### Changed
- Release-Sync fuer den automatischen CurseForge-Webhook-Build (`v1.1.2`, Projekt-ID `1832258`).
- `README.md` um CurseForge-Projektlink und aktuellen Release-Stand ergaenzt.
### Added
- CurseForge-Packager-Konfiguration (`.pkgmeta` mit `package-as: ForeverFarmradar` + `manual-changelog` sowie `X-Curse-Project-ID: 1832258` in `ForeverFarmradar.toc`).

## [1.1.0] - 2026-12-02
### Changed
- Vollstaendige Umbenennung auf `Forever Farmradar` (`ForeverFarmradar/`, `ForeverFarmradar.toc`, `ForeverFarmradar.lua`, `ForeverFarmradar.png`, `ForeverFarmradarDB`, Bindings, Frames, Asset-Pfade, Settings, Chat-Prefix, Tooltips) inkl. `X-Website` auf https://github.com/G-Mein/Forever-Farmradar; alte Slash-Aliase (`/fr3d`, `/farmradar`, `/farmradar3d`) bleiben zusaetzlich erhalten.
- Aufloesungsunabhaengiges Verschieben bis an alle aeusseren Bildschirmraender (dynamische Grenzen aus `UIParent:GetWidth()/GetHeight()`, erweiterte `offsetX` -2500..2500 / `offsetY` -1500..1500).
- Erweiterter Radar-Durchmesser auf 160..900 px.
### Added
- Interaktiver Live-Resize-Griff unten rechts am Entsperrt-Rahmen (1:1 Kreis, Live-Pixel-Anzeige, Combat-Guard, Settings-Sync).
- Gesamt-Radar-Transparenz / Deckkraft (`hudAlpha` 15..100%) fuer Minimap, Kontrast-Scheibe und Overlay-Elemente in Settings (`HUD & Darstellung`) und per `/ffr alpha <15-100>`.
- Neue Slash-Aliase `/ffr` und `/foreverfarmradar`.
- Vollstaendige 5-Sprachen-Lokalisierung (`Locale.lua` + TOC `Notes-*`) fuer Englisch (`enUS`/`enGB`), Deutsch (`deDE`), Spanisch (`esES`/`esMX`), Franzoesisch (`frFR`) und Russisch (`ruRU`).

## [1.0.0] - 2026-11-24
### Added
- Erstveroeffentlichung fuer WoW Forever 1.60.1.71037 (Interface 16001) als eigenstaendiges Live-Minimap-HUD im FarmHud-Stil.
- Minimap-HUD-Engine (Hud.lua) mit einmaligem Voll-Snapshot/Restore, stufenloser Hintergrund-Ausblendung (bgFade 0..100%), Dot-Skalierung (dotScale 1.0..2.4x) bei kompensierter Groesse, Click-Through, Maus-Drag + X/Y-Versatz, Instanz-Auto-Pause, Steuerleiste und Combat-Lockdown-Queue.
- Sibling-Overlay-Engine (Overlay.lua) mit HBD-genauer Welt-zu-Radar-Projektion, rotierendem N/O/S/W-Kompass, Entfernungsringen, Fadenkreuz und 80 gepoolten Pin-Frames.
- Datenquellen-Adapter (Sources.lua, Data.lua) fuer Questie/Blizzard-Questziele, berufsgesteuerte Kuerschner-Leichenmarker (GetProfessions/GetProfessionInfo + Loot/Spell-Events + gelernte Spots), C_Minimap-Tracking-Live-Sync + Dienste-Hervorhebung (Questie Townsfolk / LibQuestieDB NpcDB + Mailboxes) sowie optionale verifizierte Classic/Forever Herb-/Ore-Spawns aus LibQuestieDB inkl. Auto-Lernen und Cooldown-Fade.
- Native Blizzard Settings (Options.lua), Tastaturbelegung (Bindings.xml), Slash-Befehle (/fr3d, /farmradar), Addon Compartment, stationaerer Minimap-Button an MinimapCluster (Winkel 260) und Custom-Artwork (FarmRadar3D.png, logo.tga, disc.tga, ring.tga, circle_mask.tga, dot.tga).
