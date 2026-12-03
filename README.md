# Forever Farmradar (WoW Forever 1.60.1 / Interface 16001)

Live-Minimap-HUD im FarmHud-Stil fuer WoW Forever mit stufenloser Terrain-Ausblendung, Gesamt-Transparenz, Dot-Vergroesserung, aufloesungsunabhaengigem Verschieben, Live-Resize und eigenem Radar-Overlay.

Repository: https://github.com/G-Mein/Forever-Farmradar
CurseForge: https://www.curseforge.com/wow/addons/forever-farmradar (Project ID: 1832258)

## Installation
Ueber die CurseForge-App installieren oder Ordner `ForeverFarmradar` nach `<WoW>\_forever_\Interface\AddOns\ForeverFarmradar` kopieren.

## Hauptfunktionen
- Live-Minimap-HUD: Verschiebt Blizzard-Minimap nahtlos als Radar um den Charakter oder frei bis an alle Bildschirmraender (inkl. Ultrawide/4K) und stellt beim Ausschalten die originale Minimap exakt wieder her.
- Groesse & Live-Resize: Radar-Durchmesser 160..900 px ueber Settings, `/ffr size` oder direkt per Drag-Griff unten rechts im Entsperrt-Modus.
- Hintergrund, Transparenz & Dots: Gesamt-Deckkraft des Radars (`hudAlpha` 15..100%), Minimap-Terrain stufenlos 0..100% ausblendbar (gelbe Live-Dots bleiben sichtbar), Kontrast-Scheibe (0..85%), Dot-Scale (1.0..2.4x), Entfernungsringe (1..3), rotierender Kompass (N/O/S/W) und Fadenkreuz.
- Overlay-Filter: Quest-Items und aktive Quest-Ziele (Questie + Blizzard-Fallback), Kuerschnerei-Layer (automatisch nur aktiv bei erlerntem Beruf: Leichen-Timer nach Loot/Tod mit Auto-Clear nach Kuerschnern + gelernte Spots), aktive Minimap-Dienste (Reparatur, Briefkasten, Bank, Auktionshaus, Flugmeister, Gastwirt, Lehrer, Haendler) und optionale QuestieDB Herb-/Ore-Spawns inkl. Auto-Lernen und Cooldown-Abdunklung.
- Bedienung: Stationaerer Minimap-Button (Linksklick HUD, Rechtsklick Settings, Mittelklick Verschieben/Resize, Drag zum Positionieren), Addon Compartment, Keybinds (Bindings.xml), Steuerleiste und native Blizzard Settings unter `Forever Farmradar`.
- Sprachen (5 Locales): Englisch (`enUS`/`enGB`, Standard), Deutsch (`deDE`), Spanisch (`esES`/`esMX`), Franzoesisch (`frFR`) und Russisch (`ruRU`) inkl. lokalisierter Kompass-Himmelsrichtungen, Settings, Tooltips, Chat-Ausgaben und TOC-Notes.

## Slash-Befehle (/ffr, /foreverfarmradar, /fr3d, /farmradar, /farmradar3d)
- `/ffr` -> HUD ein-/ausschalten
- `/ffr config` -> Einstellungen oeffnen
- `/ffr bg [0..100]` -> Hintergrund umschalten oder Prozent setzen
- `/ffr alpha <15-100>` -> Gesamt-Deckkraft / Transparenz des Radars setzen
- `/ffr scale <1.0-2.4>` -> Dot-Scale setzen
- `/ffr size <160-900>` -> HUD-Durchmesser in Pixeln setzen
- `/ffr move` -> HUD zum Verschieben & Live-Resize entsperren/sperren
- `/ffr center` -> HUD mittig um Charakter zentrieren
- `/ffr status` -> Status, Deckkraft, Berufserkennung und Tracking im Chat ausgeben
- `/ffr reset` -> Einstellungen auf Standardwerte zuruecksetzen
