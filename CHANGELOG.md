# Changelog

## Unreleased
- New icon: a gold map pin with an anvil inside (`Media/Icon.tga`, drawn by `tools/art/make_icon.py`), used for the addon list, compartment, minimap button and world-map search button. The map search footer shows key hints only while typing, and closing the map closes the search.
- Search finds the closest vendor selling a profession tool (Blacksmith Hammer, Mining Pick, Skinning Knife, Flint and Tinder), by item name or any word of it. Tool vendors are search-only, never map pins.
- World-map search restyled as a Spotlight-style bar (large borderless field, highlighted row, Up/Down/Tab to move, Enter to go). The map button can be dragged anywhere and remembers its spot.
- Quick menu and panel list only needs that have a reachable place; unknown or closed-off ones are left out.
- Map pins: size and opacity settings; "Pins: on/off" and "Mine/All" quick buttons in the panel and the world-map search.
- World-map search: an anvil search button in a chosen corner of the world map opens a spotlight search over the map (can be switched off).
- Settings page under Settings → AddOns → Waystation, `/ws options`, and "Options…" in the quick menu.
- Panel on right-click and `/ws panel` (search + quick buttons); "Find…" opens it with the search box focused. World-map pins with per-need toggles (`/ws pins`). AzNav handoff for other continents.
- M2: quick menu grouped by profession (stations, trainer, supplies vendor), `/ws <station>`, `/ws find`, `/ws clear`, `/ws debug nearest <station>`, TomTom → native map pin → chat waypoint chain, minimap button when LibDBIcon is present, addon compartment entry.
- M1: station, trainer and supplies-vendor data for the old world from CMaNGOS classic-db, cross-checked with pfQuest, with Forever 1.60.1 recipe requirements from DB2; sites named by town, faction from nearby NPCs.
- M0 scaffold: TOC for Forever (16001), namespace, events, SavedVariables schema 1 with migration, API self-check, addon compartment entry.
