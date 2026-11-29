# Waystation

**Find the nearest anvil, forge, trainer or supplies vendor for your professions, in WoW: Forever.**

Click the minimap button and Waystation lists the closest place for each thing your professions need, then points you there with a waypoint (or a TomTom arrow if you use TomTom). It works for every profession, Alliance and Horde.

## Features
- **Quick menu (left-click the minimap button):** the nearest station, trainer and supplies vendor for each of your professions, one click to set a waypoint. Only places you can actually reach are listed.
- **Search panel (right-click):** type anything — "anvil", "leatherworking trainer", "org forge", "blacksmith hammer" — and get the closest matches with distances.
- **Profession tools:** search for a Blacksmith Hammer, Mining Pick, Skinning Knife or Flint and Tinder to find the closest vendor that sells one.
- **Vendor reagents:** need Shiny Red Apples or Refreshing Spring Water for a recipe? Search the reagent and Waystation finds the closest vendor that sells it (every reagent a vendor sells, for every profession).
- **World map pins:** stations, trainers and vendors for your professions on the world map. Change their size and opacity, show only yours or all of them, or turn them off with one click.
- **World map search:** a small search button on the world map opens a Spotlight-style search; drag the button anywhere so it never covers anything.
- **Faction aware:** never sends you into a hostile town; neutral towns like Booty Bay and Gadgetzan count for both factions. If nothing is on your continent, it points you to the nearest city that has one.
- **Your results, your way:** choose which parts each result line shows (distance, price, name, vendor, place), their order, style and colour, the font and the text size, with a live preview on the settings page. Or turn on **Advanced** and write the line yourself, e.g. `{name:gold} — {vendor:initial} [{price}] {distance}`.
- **Settings page:** Settings → AddOns → Waystation, or `/ws options`. Every feature can be switched off.

Waystation only shows information and sets waypoints. It never automates gameplay.

## Commands
| Command | What it does |
|---|---|
| `/ws` | Open the quick menu |
| `/ws panel` | Open the search panel |
| `/ws find <text>` | Search, e.g. `/ws find tanning rack` |
| `/ws anvil` (or any station name) | Set a waypoint to the nearest one |
| `/ws pins on` / `off` | Show or hide map pins |
| `/ws options` | Open the settings page |
| `/ws clear` | Clear the waypoint |
| `/ws minimap` | Show the minimap button again (middle-click it to hide) |
| `/ws help` | Easy help pages: getting started, searching, commands, mouse and buttons |
| `/ws check` | Run the health check |
| `/ws report` | Get a link to report a problem, with your versions already filled in |

`/waystation` works the same as `/ws`.

## Works with
- **TomTom** (optional): uses the TomTom arrow when it is installed. Prefer the game's own map pin? Pick "Built-in map pin" under Settings → AddOns → Waystation → Waypoint.
- **Minimap button addons**: shows a minimap button when LibDBIcon is loaded by another addon; otherwise use the addon compartment (the button under the minimap clock) or `/ws`.

## Reporting problems
Type `/ws report` in game, copy the link and open it in your browser — it opens a bug report with the version details filled in. For a wrong or missing anvil, trainer or vendor, use the "Wrong or missing station" form on the [issues page](https://github.com/bakerj417/waystation/issues/new/choose).

## Where the data comes from
Station, trainer and vendor locations come from the open-source CMaNGOS classic database, cross-checked with pfQuest; which stations each recipe needs comes from the WoW: Forever game data. See `ATTRIBUTION.md`.

## Development
See `CLAUDE.md` for conventions and commands, `PLAN.md` for the design, and `docs/RELEASING.md` for releases.

## Support
Waystation is free. If it saves you a run around Ironforge, you can [buy me a soda on Ko-fi](https://ko-fi.com/bakersoftware).

## License
GPL-3.0-or-later. See `LICENSE` and `ATTRIBUTION.md`.
