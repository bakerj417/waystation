# Prompt 04 — M2: Player context, waypoint service, minimap button and quick menu

## Context (self-contained)
- Waystation is a display-only Forever addon (interface 16001). The Domain modules exist from prompt 03: `Kinds`, `Coords`, `Sites`, `StationIndex`, `ProfessionRules`, `FactionPolicy`, `Nearest`, `Search`.
- Data is in instance world coordinates: `wx, wy` = `C_Map` world vector `(x, y)`, and HBD world = `(wy, wx)`.
- `ENVIRONMENT.md` has the **observed TomTom signatures** and AzNav's slash registration. Use them; do not guess.
- APIs verified present in Forever (`Blizzard_APIDocumentationGenerated`, forever branch):
  - `C_Map.GetMapPosFromWorldPos(continentID, vec2, overrideUiMapID?) -> uiMapID, vec2`
  - `C_Map.CanSetUserWaypointOnMap`, `C_Map.SetUserWaypoint(UiMapPoint) -> bool`, `C_Map.ClearUserWaypoint`
  - `UiMapPoint.CreateFromCoordinates(mapID, x, y)`
  - `C_SuperTrack.SetSuperTrackedUserWaypoint(bool)`
  - `UnitPosition`, `UnitFactionGroup`, `GetProfessions`, `GetProfessionInfo`
  - `MenuUtil.CreateContextMenu`, `CreateVector2D`, `C_AddOns.IsAddOnLoaded`
- Rules:
  - Only `src/Compat/*` may call game-state APIs.
  - UI may use widget/menu globals listed in `tools/api-allowlist.txt` `[ui-widgets]`.
  - Files of about 200 lines or fewer. LuaLS strict annotations.
- Never call `C_Map.OpenWorldMap` (it has `HasRestrictions`). Open the map only out of combat via `ToggleWorldMap()`, and only when the user asked.

## Files
```
src/Compat/Api.lua                (extend) playerWorldPosition() via HBD:GetPlayerWorldPosition() with UnitPosition fallback; worldToMap(instanceId, wx, wy) ; canSetUserWaypoint(uiMapID) ; setUserWaypoint(uiMapID, x, y) ; clearUserWaypoint() ; superTrackUserWaypoint() ; playerFaction() ; inCombat()
src/Compat/Professions.lua        skillLines() -> integer[] (from GetProfessions + GetProfessionInfo 7th return)
src/Services/PlayerContext.lua    snapshot() -> WSContext? (2 s cache, invalidated on ZONE_CHANGED*, SKILL_LINES_CHANGED, PLAYER_ENTERING_WORLD)
src/Navigation/WaypointService.lua goTo(site, opts) -> {strategy, ok, message} ; clear()
src/Navigation/TomTomAdapter.lua  isAvailable() ; setWaypoint(target) ; clear()   (keeps last uid, removes before adding)
src/Navigation/NativeWaypointAdapter.lua isAvailable(target) ; setWaypoint(target) ; clear()
src/Navigation/ChatAdapter.lua    setWaypoint(target) prints "Anvil — Stormwind City 56.9, 15.8"
src/UI/MinimapButton.lua          LDB launcher "Waystation" + LibDBIcon register(WaystationDB.profile.minimap) + Waystation_OnCompartmentClick
src/UI/QuickMenu.lua              build(owner) using MenuUtil.CreateContextMenu; rows per PLAN §8.1
src/UI/SlashCommands.lua          (extend) /ws (alias /waystation), /ws <kind alias>, /ws find <text>, /ws pins …(stub until M3). Register `SLASH_WAYSTATION1 = "/ws"`, `SLASH_WAYSTATION2 = "/waystation"`. Reserved subcommand words: find, pins, mark, export, check, debug, report.
```

### WaypointService strategy chain
1. Resolve `target = {uiMapID, x01, y01, title}` from the site's world coordinates via `Compat.Api.worldToMap`.
2. Choose the strategy from `profile.waypoint.strategy`: `auto` means TomTom if available, then native, then chat. A forced strategy falls back down the chain if it fails.
3. Wrap each adapter call in `pcall`. On error, log it and move to the next adapter.
4. Return `{strategy="tomtom"|"native"|"chat", ok, message}`. The caller prints `message` once (for example "Anvil — Dwarven District, 85 yd (TomTom)").

Cross-instance results (`sameInstance=false`) are passed through untouched here. The AzNav handoff arrives in M4. Until then, set the waypoint and print "On another continent — travel to <hub>".

### Quick menu (MenuUtil)
- Rows are built from `ProfessionRules.needsFor`, grouped under one header per profession: `Nearest <label> — <site>, <n> yd`, where label is the station kind ("Forge") or the service ("Engineering Trainer", "Engineering Supplies"). No kind, profession or service is hardcoded in the menu. Dim the row with the reason when `Nearest` returns nothing.
- `Find…`: an EditBox popup of 160 px anchored to the button. Enter runs `Search.query` and shows the top 5 as a second menu.
- `All stations ▸`: a submenu per kind listing the 10 nearest sites.
- `Clear waypoint`.
- `Pins ▸` submenu: one checkbox per registry kind plus `Only relevant` (disabled until M3).
- Mouse: left-click opens the menu, right-click opens Settings (a stub until M5), shift-click runs `/ws check`.

## Tests
- busted tests for WaypointService with fake adapters: chain order, pcall fallback, and forced strategy fallback.
- PlayerContext with a fake Compat: cache and invalidation.

## Acceptance criteria
- Two clicks in Stormwind produce a TomTom arrow to the Dwarven District anvil.
- With TomTom disabled, the native waypoint pin plus the super-track arrow appears instead.
- A Horde alt in Orgrimmar gets an Orgrimmar forge or anvil, never an Alliance one.
- A character without relevant professions sees only `All stations ▸`, `Find…` and `Clear`.
- No Lua errors. No taint lines in `Logs\taint.log` after `/console taintLog 1`, opening the menu in and out of combat, and `/reload`.

## How to verify in game
1. `/reload`, then hover the minimap button. The tooltip shows professions and health.
2. Left-click, then "Nearest Anvil". Expect an arrow and a chat line. Walk there: you arrive within 5 yd.
3. `/run C_AddOns.DisableAddOn("TomTom")` then `/reload`. Repeat and expect the native pin.
4. Re-enable TomTom. Enter combat with a training dummy and click "Nearest Forge". The waypoint is set, nothing is blocked, and the map does not open in combat.
5. `/ws find booty`. Expect Booty Bay sites listed with distances.

## Non-goals
Map pins, map strip, AzNav, learning, settings panel.
