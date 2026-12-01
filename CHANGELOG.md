# Changelog

All notable changes to Waystation. Versions follow [Semantic Versioning](https://semver.org).

## [1.0.2] - 2026-11-30

### Fixed
- Forges and anvils in open-world camps near hostile creatures (for example the Tanaris forge and anvil near Wavestrider Beach, about 65, 33) never showed up. They are now listed and pinned with the "contested or not confirmed safe" warning. Turn them off with the "contested" setting. Battleground and dungeon stations stay hidden.

## [1.0.1] - 2026-11-29

### Changed
- Search results page, advanced mode: a wider box for your line with "Start from parts" beside it, and the guide laid out as a tidy two-column cheat sheet (parts, styles, colours, tips) instead of wrapped text. The Advanced checkbox now sits beside the "Line parts" heading.

## [1.0.0] - 2026-11-28
First public release for WoW: Forever 1.60.1.

### Find the nearest
- Quick menu on the minimap button: the closest station, trainer and supplies vendor for each of your professions, one click for a waypoint. Only reachable places are listed.
- Search panel on right-click (`/ws panel`): type a station, profession, role, town or tool name and pick from the closest matches.
- Profession tools: find the closest vendor selling a Blacksmith Hammer, Mining Pick, Skinning Knife or Flint and Tinder.
- Vendor reagents: search any of the 92 recipe reagents vendors sell (Shiny Red Apple, Refreshing Spring Water, Mild Spices, Coarse Thread, ...) to find the closest vendor with it.
- Prices: tools and reagents show what the vendor charges, right after the distance ("397 yd · 18c · Blacksmith Hammer (Neal Allen) — Menethil Harbor"). Items sold in bundles say so ("25c for 5").
- `/ws <station>` sets a waypoint to the nearest one; `/ws find <text>` searches from chat.
- Faction aware: hostile towns are skipped, neutral towns count for both factions, and when nothing is on your continent you are pointed to the nearest city that has one.

### Map
- World map pins for your professions' stations, trainers and vendors, with size and opacity settings and quick "Pins: on/off" and "Mine/All" buttons.
- World map search: a Spotlight-style search over the map, opened from a small button you can drag anywhere.

### Waypoints
- TomTom arrow when TomTom is installed, otherwise the built-in map waypoint, otherwise a chat link. A setting picks the built-in map pin even when TomTom is installed.

### Everything else
- Settings page (Settings → AddOns → Waystation, `/ws options`); every feature can be turned off.
- Result lines lead with the distance (gold), then price, name, vendor and zone. A "Search results" settings page (under Waystation in Settings → AddOns) has a live preview of the search panel and map search, lets you show, hide, reorder and colour each part of the line, pick a style for names ("Neal Allen", "Neal A.", "Neal") and places (zone only, or zone and spot), and sets the font and text size. Its Advanced mode lets you type the line yourself, such as `{name} ({vendor}) - {distance}`, with [brackets] around text that should drop out when a part is empty, `{vendor:initial:grey}` for a style and colour on one part, and `{red}…{/}` to colour any text.
- `/ws report` gives a link to a prefilled bug report; `/ws check` runs a health check.
- `/ws help`: four short help pages (getting started, searching, commands, mouse and buttons). Middle-click hides the minimap button; `/ws minimap` brings it back.
- Minimap button when LibDBIcon is loaded by another addon, plus an addon compartment entry.
- Data for every profession from the CMaNGOS classic database, checked against pfQuest and the Forever 1.60.1 recipe data.
