# Prompt 05 — M3: World-map pins with per-kind filters

## Context (self-contained)
- Waystation is a Forever addon (interface 16001). M2 exists: PlayerContext, WaypointService and adapters, the minimap quick menu, and `/ws`.
- Sites are in instance world coordinates: `wx, wy` = the C_Map world vector, and HBD world = `(wy, wx)`. Convert only through `Coords.toHbd`.
- HereBeDragons-2.0 is embedded. It supports Forever and is BSD-licensed. Its pins API (from the HBD source, `HereBeDragons-Pins-2.0.lua`) is:
  - `pins:AddWorldMapIconWorld(ref, icon, instanceID, x, y, showFlag, frameLevel)`
  - `pins:RemoveWorldMapIcon(ref, icon)`
  - `pins:RemoveAllWorldMapIcons(ref)`
  - `showFlag` constants are `HBD_PINS_WORLDMAP_SHOW_CONTINENT`, `_SHOW_PARENT` and `_SHOW_WORLD`. Confirm the names in the embedded file before use.
- The Blizzard map canvas isolates addon data providers (`secureexecuterange`, `MapCanvasSecureUtil`). We still never touch Blizzard frames directly.
- Owner preferences: files of about 200 lines or fewer, LuaLS strict annotations, self-documenting names.

## Files
```
src/UI/PinFrame.lua    pool of 14px Buttons (CreateFramePool), icon per kind from the registry's game texture (`SetTexture(kind.icon)`), count badge when a site has several pinned types; OnEnter tooltip; OnClick → WaypointService.goTo(site); Shift-click → AzNav handoff hook (no-op until M4)
src/UI/MapPins.lua     refresh(): RemoveAllWorldMapIcons(self) then add one pin per visible site; visibility = profile.pins.byKind[focusId] ~= false and (not profile.pins.onlyRelevant or relevant(focusId)) and FactionPolicy.allows
(no shipped icon art; icons are game textures named in kinds.json)
Services are pinned the same way (ADR-18): a need such as `trainer:202` or `vendor:165` is a key in `pins.byKind` like a station kind, `relevant(need)` comes from `ProfessionRules.needsFor`, and the Pins submenu lists services per profession. Service pins get the profession's icon with a small trainer or vendor badge.
```
- Refresh triggers: login, toggle changes (internal `WS_PINS_CHANGED`), `SKILL_LINES_CHANGED`, data reload after learning (M5). Never refresh per frame.
- Tooltip: site name, kinds, faction (colored), access warning ("Contested" or "Hostile city — hidden by default"), confidence ("verified", "name-only", "learned"), and source line (`pfQuest/CMaNGOS`, `learned`).
- Menu wiring: enable the pin checkboxes in QuickMenu. Settings shape: `pins = {byKind = {}, onlyRelevant = true}`. Add `/ws pins [kind] on|off` and `/ws pins relevant on|off`; the Pins submenu lists every registry kind.

## Acceptance criteria
- Open the map on Stormwind. Anvil and forge pins sit on the Dwarven District buildings (within one icon width). Zooming out to Eastern Kingdoms still shows them (continent flag). Switching to Kalimdor shows Kalimdor sites only.
- Toggling a kind hides it instantly and the setting survives `/reload`.
- `onlyRelevant` hides kinds irrelevant to the character's professions.
- Clicking a pin sets the waypoint through the same chain as the menu.
- Taint log is clean after opening and closing the map 10 times, including in combat.
- With OpenMap enabled (if installed, per ENVIRONMENT.md), pins still render and align.

## How to verify in game
`/reload`, open the map (M) in Stormwind, Ironforge and Orgrimmar (alt). Toggle pins via the menu. Enable OpenMap, `/reload`, and repeat. Run `/console taintLog 1`, play 5 minutes, then check `Logs\taint.log` for `Waystation`.

## Non-goals
Minimap pins (HBD supports them; decide in M5 polish), map strip, HandyNotes plugin.
