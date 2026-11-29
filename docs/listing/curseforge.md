# Store listing (CurseForge and Wago)

Copy-paste text for the project pages. Keep it in sync with `README.md` when features change.

## Project settings
- **Name:** Waystation
- **Slug:** waystation
- **Game flavor:** WoW: Forever (1.60.1)
- **Primary category:** Map & Minimap
- **Other categories:** Professions, Quests & Leveling (if offered: Tradeskill)
- **License:** GNU General Public License version 3 (GPLv3)
- **Source:** https://github.com/bakerj417/waystation
- **Issues:** https://github.com/bakerj417/waystation/issues
- **Donation:** https://ko-fi.com/bakersoftware (CurseForge's donation setting only if it offers Ko-fi or a custom link; never a personal PayPal)

## Summary (one line)
Find the nearest anvil, forge, trainer or supplies vendor for your professions — one click to a waypoint.

## Description
```markdown
# Waystation

**Where's the nearest anvil?** Waystation knows. Click the minimap button and it lists the closest place for everything your professions need — stations, trainers and supplies vendors — and sets a waypoint with one click.

Works for **every profession**, **Alliance and Horde**.

## Features
- **Quick menu** (left-click the minimap button): the nearest station, trainer and supplies vendor for each of your professions. Only places you can actually reach are listed.
- **Search** (right-click): type anything — *anvil*, *leatherworking trainer*, *org forge*, *blacksmith hammer* — and get the closest matches with distances.
- **Profession tools**: find the closest vendor selling a Blacksmith Hammer, Mining Pick, Skinning Knife or Flint and Tinder.
- **Vendor reagents**: out of Shiny Red Apples or Refreshing Spring Water? Search it and get the closest vendor that sells it — every vendor-sold reagent for every profession.
- **World map pins** for your professions, with size and opacity settings and one-click "on/off" and "mine/all" buttons.
- **World map search**: a clean Spotlight-style search over the map. Drag its button anywhere.
- **Faction aware**: never sends you into a hostile town; Booty Bay, Gadgetzan and other neutral towns count for both sides. Nothing on your continent? It points you to the nearest city that has one.
- **TomTom** arrow when TomTom is installed; otherwise (or if you prefer) the game's built-in map pin.
- **Your results, your way**: choose which parts each result line shows (distance, price, name, vendor, place), their order, style and colour, the font and the text size, with a live preview. Or turn on **Advanced** and write the line yourself, e.g. `{name:gold} — {vendor:initial} [{price}] {distance}`.
- **Every feature can be switched off** (Settings → AddOns → Waystation, or `/ws options`).

## Commands
- `/ws` — quick menu
- `/ws panel` — search panel
- `/ws find <text>` — search from chat
- `/ws anvil` (or any station name) — waypoint to the nearest one
- `/ws pins on|off` — map pins
- `/ws options` — settings
- `/ws clear` — clear the waypoint
- `/ws report` — report a problem (opens a prefilled bug report)

## Found a wrong or missing anvil, trainer or vendor?
Type `/ws report` in game, or open an issue on [GitHub](https://github.com/bakerj417/waystation/issues/new/choose). Location fixes ship quickly.

Waystation only shows information and sets waypoints — it never automates gameplay.

*Data from the open-source CMaNGOS classic database and pfQuest, checked against WoW: Forever's own recipe data. Open source under GPLv3.*

See what's new in the [changelog](https://github.com/bakerj417/waystation/blob/master/CHANGELOG.md).

Enjoying Waystation? You can [buy me a soda on Ko-fi](https://ko-fi.com/bakersoftware). Thank you!
```

## Screenshots (in this order)
Ready to upload from `docs/listing/screenshots/` (cropped so no character names show).

| # | File | Caption |
|---|---|---|
| 1 | 01-nearest-menu.jpg | Nearest stations, trainers and vendors for every profession you have, closest first. One click sets a waypoint. |
| 2 | 06-map-results.jpg | Search right on the world map: type a few letters and pick a result. |
| 3 | 04-panel-search.jpg | Search stations, trainers, vendors, towns, tools and recipe reagents. |
| 4 | 03-panel.jpg | The search panel: your professions at a glance, with buttons to turn pins on or off. |
| 5 | 05-map-search.jpg | The map search button opens a search box on the map. Click the button again to close it. |
| 6 | 02-button-tooltip.jpg | The minimap button: click for nearest places, right-click to search, middle-click to hide. |
| 7 | 07-settings.jpg | Pick TomTom or the built-in waypoint, and set how results and map pins look. |
| 8 | 08-results-parts.jpg | Customize search results: show, hide and reorder each part, and pick its style and colour. |
| 9 | 09-results-advanced.jpg | Advanced mode: write the result line yourself with {tokens}, styles and colours. |

Still worth adding later: a close-up of the waypoint arrow at an anvil.
