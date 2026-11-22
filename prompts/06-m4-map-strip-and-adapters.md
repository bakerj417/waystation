# Prompt 06 — M4: Map quick-action strip, map-host adapters, search UI, AzNav handoff

## Context (self-contained)
- Waystation is a Forever addon (interface 16001). M3 exists: pins, menu, waypoint chain.
- JB uses a world-map addon he calls "open maps". `ENVIRONMENT.md › Map addon in use` records which one is installed.
  - OpenMap (MIT) is the main candidate. It "lives inside the normal world map", so it is not a replacement frame, and it asks users to disable Leatrix Maps, Mapster and Magnify.
  - Leatrix Maps and Mapster modify `WorldMapFrame`.
  - Others (DandyMap, Resizable World Map, ...) may create their own frames.
- AzNav (All Rights Reserved) documents only slash commands: `/an to <destination>`, `/an`, `/an settings`, `/an unlock`, `/an reset`. `ENVIRONMENT.md › AzNav interface` holds the observed `SLASH_*` names and `SlashCmdList` key.
- Rules:
  - Never re-anchor or resize Blizzard or third-party frames. Our strip is our own frame.
  - `HookScript("OnShow"/"OnHide")` on the host frame is the only hook allowed.
  - Files of about 200 lines or fewer. LuaLS strict annotations.

## Files
```
src/UI/MapHosts.lua          registry: register(host), active() picks first host whose detect() is true by priority, honoring profile.strip.host
src/UI/MapHostBlizzard.lua   hosts: "blizzard" (default), "openmap", "leatrix", "mapster" — all parent WorldMapFrame, anchor TOPRIGHT of WorldMapFrame:GetCanvasContainer() with per-host offsets (tune offsets after looking at each addon in game; record in code as named constants)
src/UI/MapHostDetached.lua   "detached": movable strip shown while a configured frame (profile.strip.frameName) is shown; position saved
src/UI/MapStrip.lua          22px bar: one icon button per relevant kind only (icon from the registry; click = nearest + waypoint), capped at 5 buttons with an overflow `…` button opening the remainder as a menu, search box (collapsed magnifier → EditBox), pins toggle; tooltip on each
src/UI/SearchResults.lua     dropdown list under the search box (max 8 rows) using MenuUtil or a simple pooled button list
src/Navigation/AzNavAdapter.lua isAvailable() ; routeTo(name) → invoke SlashCmdList[<observed key>]("to " .. name); returns false if missing → caller prints "/an to <name>"
src/Navigation/WaypointService.lua (extend) cross-instance: if AzNav available and profile.aznavHandoff → routeTo(hubName) and register one-shot ZONE_CHANGED_NEW_AREA that re-runs Nearest and sets the station waypoint once on target instance
```

### Host adapter contract
```lua
---@class WSMapHost
---@field id string
---@field priority integer
---@field detect fun(): boolean
---@field parent fun(): Frame
---@field anchor fun(strip: Frame)
---@field hookVisibility fun(onShow: fun(), onHide: fun())
```

## Acceptance criteria
- With the default map, the strip appears top-right inside the map canvas without overlapping Blizzard's tracking buttons. It hides with the map.
- With OpenMap enabled, the strip is still visible, does not overlap OpenMap controls, and works. The same holds for Leatrix Maps or Mapster if JB has them.
- With `profile.strip.host = "detached"` and a frame name set, the strip floats, is draggable, and its position persists.
- Search: typing `anv` lists anvils by distance. Enter sets a waypoint to the first.
- Cross-continent (an Alliance character standing on Kalimdor somewhere with no allowed forge on that continent, or forced with `/ws debug crossinstance forge`): with AzNav installed, AzNav opens a route to Stormwind or Ironforge, and on arrival the forge waypoint is set automatically. Without AzNav, a chat line gives the hub and the `/an to` text.
- No taint and no errors in or out of combat.

## How to verify in game
Enable one map addon at a time from the in-game AddOns list and `/reload` between them. Travel test: with the debug flag forcing cross-instance, run "Nearest Forge" from the strip, follow AzNav, and confirm the station waypoint appears on arrival.

## Non-goals
Rewriting map addons, HandyNotes plugin, own routing.
