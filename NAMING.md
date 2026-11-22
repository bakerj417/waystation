# NAMING — replacing the working name "ForgeFinder"

Date: 2026-11-21. Status: proposal only. No plan files were renamed.

## Recommendation

**Waystation** (`/ws`, folder `Waystation`). Tagline: "Every craft station, one click away."

"Way" says navigation and the waypoint feature. "Station" is the exact domain word and is profession-neutral. It still fits trainers, vendors and the auction house later. It is easy to say, spell and type. Runner-up: **Hearthmark**, which is warmer and more fantasy, but a bit less self-explanatory.

## How the names were made

- Local model (qwen3.5:9b on the PC gateway, status checked first: reachable) ran 4 themed batches of 15: wayfinding, workshop/hearth, maps/beacons, tradesman. About 60 raw names came back. Roughly 20 percent were usable. Most were single generic words (Find, Seek, Trail) or ugly compounds (Alchsign, Lanternz). Nothing was taken as-is without curation.
- Claude curated and added its own compounds.

### Candidate pool (about 60)

Kept after curation (the ones vetted or considered):
Waystation, Waybench, Wayforge, Wayfinder, Hearthmark, Hearthward, Hearthpoint, Hearthfind, Stationer, Stationfinder, Workmark, Workfinder, Benchfinder, Benchwarden, Benchmark, Tradepost, Tradepath, Tradewise, Craftfinder, Craftwise, Craftpath, Craftmap, Craftline, Cairnwright, Cairnpoint, Journeyman, Workbench, Smithy, Guildhall, Beaconbench, Lanternwright, Toolwise, Waymark, Workhearth

Dropped for reasons (model output and mine):
Trail, Guide, Seek, Find, Lead, Trace, Mark, Sign, Quest, Hunt, Roam, Wander (generic, no identity); Alchsign, Tailorpath, Fletchloc, Leathermap, Glasslead, Stoneguide, Irontrack, Steelhint, Anvilseek, Smithmark, Forgepoint (profession-specific, defeats the purpose); Beaconx, Lanternz, Mappin, Locateit, Markedup, Signify, Beacorn (ugly or cringe); Pathfinder (trademarked tabletop RPG); Spotlight, Pinpoint, Signpost (generic, likely crowded); Artisan, Apprentice, Mender, Guild, Trade, Hearth (single generic words, many existing addons); Craftsman, Toolbelt (bland).

## Collision vetting

Method and limits (be honest about these):
- CurseForge returns HTTP 403 to scripted fetches, so I could not open project pages by slug. I used web search (which indexes CurseForge, WoWInterface and Warperia), plus the GitHub repository search API for some names. The GitHub API rate-limited me partway, so GitHub was only checked for the first 9 names.
- "CLEAR" below means: no addon or project with that exact name found in those searches, and no near-miss that would confuse users. It is NOT proof. Before committing, type the name into the CurseForge, WoWInterface and Wago search boxes by hand (about 2 minutes).
- Slash commands: I could not find a public registry. Search found no addon using `/ws`, `/hm`, `/wst`, `/hw` (`/hw` is only a tutorial example), but that is a weak check. Check in game with `/ws` before shipping, and use a long alias as a fallback.

| Name | Status | Evidence |
|---|---|---|
| Waystation | CLEAR | No addon of that name. Neighbours: Wayfinder (WoWInterface, `/wayfinder` `/wf`), WayBook, Waypoint UI. https://www.curseforge.com/wow/addons/waybook ; GitHub repo search: 0 results. Waystation Media LLC holds a book-series trademark only (https://trademark.justia.com/owners/waystation-media-llc-5116174). |
| Hearthmark | CLEAR | Search found only Hearthlink (https://www.curseforge.com/wow/addons/hearthlink). GitHub: 0 results. No trademark hit. |
| Hearthward | CLEAR | Only HearthHub, HearthCircle, Hearth (https://www.curseforge.com/wow/addons/hearthhub). GitHub: 0 results. |
| Hearthpoint | CLEAR | Only Hearthlink, HearthZone (https://warperia.com/addon-legion/hearthzone). GitHub: 0 results. |
| Stationer | CLEAR | No CurseForge hit in broad listing results. GitHub: 0 results. Weak evidence (search returned only generic category pages). |
| Workmark | CLEAR | Only raid-marker addons (wMarker, World Marker Bar), different meaning. https://www.curseforge.com/wow/addons/wmarker |
| Waybench | CLEAR | Nothing found. Neighbours: WayBook, Well Trodden. |
| Cairnwright | CLEAR | Nothing found. Neighbour: Cairn (addon library, https://www.curseforge.com/wow/addons/cairn), so mild confusion risk. |
| Wayforge | CLEAR | Nothing found. Neighbours Wayfinder Forever (https://www.curseforge.com/wow/addons/wayfinder-forever) and WayFrame. Blacksmith-flavoured again. |
| Tradepost | CLEAR (as a WoW addon) | Only TradeTracker and a Secret World mod "Advanced TradePost". Generic term, likely trademarked elsewhere. |
| Benchfinder / Workfinder | SIMILAR | Not found exactly, but CraftBench and BenchMate exist (https://www.curseforge.com/wow/addons/craftbench). |
| Craftfinder | SIMILAR | Not found exactly. Crowded: Craft Compass (https://www.curseforge.com/wow/addons/craft-compass), CraftForge, Craftable. GitHub: 0 results. |
| Craftpath | SIMILAR | CraftPath Tools (https://www.curseforge.com/wow/addons/craftpath-tools), slash `/cptools`. |
| Craftwise | TAKEN | https://www.curseforge.com/wow/addons/craftwise (Forever, updated 2026-11-07). |
| Journeyman | TAKEN | https://www.curseforge.com/wow/addons/journeyman (guide framework). |
| Wayfinder | TAKEN | WoWInterface Forever addon, uses `/wf`; also https://www.curseforge.com/wow/addons/wayfinder-forever |
| Benchmark | TAKEN | GitHub E1ila/Benchmark (WoW addon). |

Avoid the whole "Craft*" family: the Forever profession space already has Craftwise, CraftForge, Craftable, Craft Compass, CraftBench and CraftPath Tools.

## Ranked shortlist of 8

| # | Name | Pitch | Tagline (max 8 words) | Slash | Folder-safe | Status | Risk |
|---|---|---|---|---|---|---|---|
| 1 | Waystation | Find the nearest station for any profession and set a waypoint. | Every craft station, one click away. | `/ws` (alias `/waystation`) | `Waystation` | CLEAR | Near Wayfinder and WayBook; `/ws` unverified in game. |
| 2 | Hearthmark | Marks the hearths, anvils and benches where trades get done. | Mark where your trade gets done. | `/hm` (alias `/hearthmark`) | `Hearthmark` | CLEAR | "Hearth" may suggest Hearthstone; `/hm` unverified. |
| 3 | Stationer | Your guide to every crafting station and, later, trainers and vendors. | Know where every station is. | `/stn` (alias `/stationer`) | `Stationer` | CLEAR (weak evidence) | Sounds like "stationery"; evidence was thin. |
| 4 | Hearthward | Guides crafters to the nearest working station. | Lead the way to your workbench. | `/hward` (alias `/hearthward`) | `Hearthward` | CLEAR | Slightly long; sounds like a defensive spell. |
| 5 | Workmark | Pins every work station on your map. | Pin every place you work. | `/wmk` (alias `/workmark`) | `Workmark` | CLEAR | Near wMarker (raid markers); `/wm` likely clashes, so use `/wmk`. |
| 6 | Waybench | Waypoints straight to the nearest bench, anvil or fire. | Waypoints to your nearest workbench. | `/wbn` (alias `/waybench`) | `Waybench` | CLEAR | Slightly clumsy; "bench" is a little smith/carpenter flavoured. |
| 7 | Hearthpoint | A point on the map for every hearth and station. | Your crafting hearth, pinned. | `/hpt` (alias `/hearthpoint`) | `Hearthpoint` | CLEAR | `/hp` would clash with health, so avoid it. Close to Hearthlink. |
| 8 | Cairnwright | Trail-marker maker for artisans; builds routes to stations. | Trail markers for every craft. | `/cwr` (alias `/cairnwright`) | `Cairnwright` | CLEAR | Hard to spell; "Cairn" is also an addon library. |

## Notes for the decision

- Existing overlap in the same niche (not naming, but you should know): Trailsmith, HandyNotes: Profession Stations (https://wowinterface.com/downloads/info27299-HandynotesProfessionStations.html), Where Is...? (https://www.curseforge.com/wow/addons/whereis), Nestie and Closest Vendor. Whatever the name, the listing description should say what is different.
- Keep the TOC `## Title:` free to hold a friendly display name with spaces; only the folder, TOC filename and `SLASH_` ids need to be space-free.
- To lock a name: search it manually on CurseForge, WoWInterface and Wago; then check `/ws` for conflicts in game with `/run print(SlashCmdList["WS"])`. Registering the project slug on CurseForge early reserves it.
