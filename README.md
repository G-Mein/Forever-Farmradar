# Forever Farmradar (WoW Forever 1.60.1 / Interface 16001)

FarmHud-style live minimap HUD for WoW Forever featuring smooth terrain fade, master transparency, dot scaling, resolution-independent dragging, live resizing, and a dedicated radar overlay.

- **Repository:** https://github.com/G-Mein/Forever-Farmradar
- **CurseForge:** https://www.curseforge.com/wow/addons/forever-farmradar (Project ID: 1832258)

## Installation
Install via the CurseForge App, or copy the `ForeverFarmradar` folder into `<WoW>\_forever_\Interface\AddOns\ForeverFarmradar`.

## Key Features
- **Live Minimap HUD:** Seamlessly repositions the Blizzard minimap as a radar centered around your character or freely anywhere up to all screen edges (including Ultrawide/4K), and restores the original minimap cleanly when toggled off.
- **Size & Live Resize:** Radar diameter from 160 to 900 px via Settings, `/ffr size`, or directly using the bottom-right drag handle while unlocked.
- **Background, Transparency & Dots:** Master radar opacity (`hudAlpha` 15..100%), smooth minimap terrain fade 0..100% (yellow live tracking dots remain visible), contrast disc (0..85%), dot scale (1.0..2.4x), range rings (1..3), rotating compass (N/E/S/W), and center crosshair.
- **Overlay Filters:** Quest items and active quest objectives (Questie + Blizzard fallback), Skinning layer (automatically active only when Skinning is learned: corpse timer after loot/death with auto-clear on skinning + learned spots), active minimap services (Repair, Mailbox, Bank, Auction House, Flight Master, Innkeeper, Trainer, Vendor), and optional QuestieDB Herb/Ore spawns including auto-learning and cooldown dimming.
- **Controls:** Stationary minimap button (Left-click: toggle HUD, Right-click: Settings, Middle-click: move/resize, Drag: reposition), Addon Compartment, keybinds (`Bindings.xml`), control bar, and native Blizzard Settings under `Forever Farmradar`.
- **Languages (5 Locales):** English (`enUS`/`enGB`, default), German (`deDE`), Spanish (`esES`/`esMX`), French (`frFR`), and Russian (`ruRU`), including localized compass cardinals, settings, tooltips, chat output, and TOC notes.

## Slash Commands (`/ffr`, `/foreverfarmradar`)
- `/ffr` -> Toggle HUD on/off
- `/ffr config` -> Open settings
- `/ffr bg [0..100]` -> Toggle background fade or set percentage
- `/ffr alpha <15-100>` -> Set master radar opacity / transparency
- `/ffr scale <1.0-2.4>` -> Set dot scale
- `/ffr size <160-900>` -> Set HUD diameter in pixels
- `/ffr move` -> Unlock/lock HUD for dragging and live resize
- `/ffr center` -> Center HUD around the character
- `/ffr status` -> Print current status, opacity, profession detection, and tracking in chat
- `/ffr reset` -> Reset settings to defaults
