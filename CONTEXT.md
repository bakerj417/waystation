# CONTEXT — Waystation (WoW Forever addon)

Read this first. It is the compact brief for the coding agent on JB's laptop. `PLAN.md` has the full design, `DECISIONS.md` has the reasoning, `ENVIRONMENT.md` (written by prompt 00) has facts about JB's machine.

## The problem
JB plays WoW: Forever (Blizzard's Classic+ client, launched 2026-11-04, patch 1.60.1, level cap 60). He has Engineering and Mining (plus First Aid, Cooking, Fishing) and keeps losing time finding the nearest forge, trainer or supplies vendor in town. Waystation must work for **any profession**: for each of the character's professions it offers whatever that profession needs nearby — a crafting station (anvil, forge, ...), the profession trainer, or a supplies vendor. A Leatherworker gets the nearest Leatherworking trainer and supplies vendor even though Leatherworking has no station. Waystation is a small display-only addon. It has a minimap button with a quick-action popup ("Nearest Anvil", "Nearest Forge", and so on), world-map pins per station category, a small quick-action strip on the world map, and name search. It sets a TomTom waypoint, or falls back to Blizzard's native user waypoint plus super-tracking. It never automates gameplay.

## Owner preferences (apply to all code)
- Modular. One responsibility per file, files around 200 lines at most, self-documenting names, no comments that restate code.
- Lua 5.1 with LuaLS `---@` annotations treated as strict types (no `any`). One shared addon namespace table. Modules publish a small named API on the namespace. No globals except the SavedVariables table and the slash command registration.
- Pragmatic and direct. Do not add features nobody asked for.

## Decisions already made (see DECISIONS.md)
0. Name: **Waystation** (`/ws`, alias `/waystation`, folder `Waystation`), scope any profession. Station types are data-driven; instance stations stay in the data tagged `access:"instance"` and point at the dungeon entrance; cooking gets a Basic Campfire hint only.
1. Plain Lua with LuaLS annotations, not TypeScriptToLua.
2. Clean-room relative to Trailsmith. Read it for UX inspiration only and never copy its code.
3. Station data is stored as **instance world coordinates** (yards), not zone percentages and not uiMapIDs. Map positions are resolved at runtime through HereBeDragons-2.0, with `C_Map.GetMapPosFromWorldPos` as a fallback. This avoids the problem of mapping Classic IDs to Forever IDs.
4. Libraries: LibStub, CallbackHandler-1.0, HereBeDragons-2.0 (+Pins), pulled in through `.pkgmeta` externals. LibDataBroker-1.1 and LibDBIcon-1.0 are used only when another addon loads them, never bundled (ADR-19: LDB has no license). The addon also registers through the TOC `AddonCompartmentFunc` (the Forever minimap has an addon compartment).
5. Waypoint strategy chain: TomTom, then native (`C_Map.SetUserWaypoint` + `C_SuperTrack.SetSuperTrackedUserWaypoint(true)`), then a chat print of the coordinates.
6. Cross-continent destinations are handed to AzNav through its slash command `/an to <destination>`, if it is installed. AzNav has no documented API and is "All Rights Reserved", so we only invoke its slash command and never bundle or copy it.
7. License: GPL-3.0-or-later for the whole addon. This is compatible with the upstream data lineage: pfQuest is MIT, VMaNGOS is GPL-2.0, CMaNGOS classic-db is GPL-3.0.
8. Packaging uses the BigWigsMods packager v2. The TOC uses `## Interface: 16001`. The packager maps 16xxx to the CurseForge "forever" game-version type (id 88568).
9. Automation runs on GitHub Actions on a schedule. Detection comes from the `forever` branches of Gethe/wow-ui-source and Ketho/BlizzardInterfaceResources (both verified). Auto-publish happens only when every gate is green.
10. **Profession needs, not just stations** (ADR-18). Every profession maps to a list of needs: station kinds (from recipe spell-focus data), `trainer:<skillLine>` and `vendor:<skillLine>` (supplies vendors, derived from which NPCs sell that profession's reagents). Nearest, the quick menu, pins and search treat stations and services the same way. No profession is hardcoded.

## Verified platform facts (with source)
| Fact | Source |
|---|---|
| Forever interface number is `16001`. TOC suffixes are `_Forever` and `_Camelot` ("Camelot" is the game type; Forever is an alias). It belongs to the Mainline family. | https://warcraft.wiki.gg/wiki/TOC_format |
| Multi-interface syntax: `## Interface: 120105, 16001, ...` | same |
| Forever runs on the modern (Midnight/12.x) UI architecture, and Classic Era addons do not load | https://kami-labs.fr/en/addons-wow-forever/ , https://gamertagmythras.com/blog/world-of-warcraft/wow-forever-addons-guide (secondary sources) |
| The API diff base is "12.1.5 (69952) → 1.60.1 (70205)". Diffs are at `Gethe/wow-ui-source/compare/12.1.5..forever` | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes |
| Current Forever UI source: `Gethe/wow-ui-source` branch `forever`, `version.txt` = `1.60.1.71037` (commit 734f065, 2026-11-20) | git clone, verified |
| Present in Forever's generated API docs: `C_Map.GetBestMapForUnit`, `GetPlayerMapPosition(uiMapID, unit) -> Vector2D?`, `GetWorldPosFromMapPos(uiMapID, vec2) -> continentID, vec2`, `GetMapPosFromWorldPos(continentID, vec2, overrideUiMapID?) -> uiMapID, vec2`, `GetMapInfo`, `CanSetUserWaypointOnMap`, `SetUserWaypoint(UiMapPoint) -> bool`, `ClearUserWaypoint`, `HasUserWaypoint`; `C_SuperTrack.SetSuperTrackedUserWaypoint`, `IsSuperTrackingUserWaypoint`; `C_TradeSkillUI.GetRecipeRequirements(recipeID) -> {name, met, type=SpellFocus/Totem/Area}`; `UnitPosition`, `UnitFactionGroup` | `Blizzard_APIDocumentationGenerated/*.lua` on the `forever` branch |
| No C_Map function and neither `UnitPosition` nor `UnitFactionGroup` carries `SecretReturns`. They only carry `SecretArguments = "AllowedWhenUntainted"`, which is irrelevant because we never pass secret values | same |
| `GetProfessions()` returns `prof1, prof2, firstAid, fishing, cooking` and is used by Forever's own `Blizzard_ProfessionsBook/Camelot`. `GetProfessionInfo(index)` returns `name, texture, rank, maxRank, numSpells, spellOffset, skillLine, ...`; `C_SkillInfo.GetSkillLineInfo` exists | same |
| `UiMapPoint.CreateFromCoordinates(mapID, x, y, z)` exists (`Blizzard_ObjectAPI/Mainline/UiMapPoint.lua`) | same |
| The map canvas runs addon data providers through `secureexecuterange`, which isolates them (taint containment by design). `MapCanvasDataProviderMixin`, `MapCanvasPinMixin` and `WorldMapFrame` exist | `Blizzard_MapCanvas.lua`, Ketho/BlizzardInterfaceResources `forever` (1.60.1 70938) |
| `AddonCompartmentFrame` exists in Forever (`Blizzard_Minimap/Camelot/AddonCompartment.lua`) | wow-ui-source `forever` |
| HereBeDragons-2.0 supports Forever (`WOW_PROJECT_ID == WOW_PROJECT_CAMELOT`, TOC lists 16001, commit "Update World Map Data and zone walking for Forever"). Its Forever world-map constants equal the Classic ones. BSD license | github.com/Nevcairiel/HereBeDragons @90a7b2d |
| TomTom has a "WoW Forever" file (v4.3.13 on CurseForge 2026-10-24; JB has v4.4.1 installed, signatures in ENVIRONMENT.md). All Rights Reserved | https://www.curseforge.com/wow/addons/tomtom |
| AzNav: Forever only. `/an to <destination>`, `/an`, `/an settings`, `/an unlock`, `/an reset`. Can drive the TomTom or Blizzard arrow. No public API documented. All Rights Reserved | https://www.curseforge.com/wow/addons/aznav |
| OpenMap (MIT, by jigrobbulus) **enhances inside the default WorldMapFrame**. It ships a Forever build v0.7.5-beta-forever and asks users to disable Leatrix Maps, Mapster and Magnify | https://www.curseforge.com/wow/addons/openmap |
| Trailsmith: GPL-3.0 with section-7 additional terms, by cleytoncl3 (NOTICE.txt), Forever 1.60.1. It has a recipe-driven "Find nearest %s" station button (ENVIRONMENT.md) | installed copy, ENVIRONMENT.md |
| Camping: Blueprint: Anvil (BS 140, Gilnid drop, item 273086) places an Anvil with "all the benefits of a Sharpening Wheel". The page does not say whether it satisfies "Requires Anvil". Blueprint: Master Forge (BS 300, item 273113) is "usable for recipes that require it". Both need a campfire nearby and share a 1-hour camping cooldown | https://warcraft.wiki.gg/wiki/Blueprint:_Anvil , https://warcraft.wiki.gg/wiki/Blueprint:_Master_Forge |
| Other camp stations: Molten Foundry (Mining 300, "needed for Smelt Heavy Thorium"), Iron Oven (Cooking 300), Anarchist's Workbench (Engineering 300) and more | https://www.wow-professions.com/forever/camping-guide |
| Packager: game type `forever` maps to CurseForge `gameVersionTypeID` 88568. Interface `16001` maps to version "1.60.1". If CurseForge does not know the version yet, the packager falls back to the next-highest known Forever version and prints a WARNING. Tokens: `CF_API_TOKEN`, `WAGO_API_TOKEN`, `GH_API_TOKEN` (old `CF_API_KEY`/`GITHUB_OAUTH` still accepted) | BigWigsMods/packager `release.sh` @01e8631 (2026-11-04) |
| GitHub scheduled workflows: interval of at least 5 minutes, run only from the default branch, can be delayed under load, and in public repos are disabled after 60 days without activity | https://docs.github.com/en/actions/writing-workflows/choosing-when-your-workflow-runs/events-that-trigger-workflows#schedule |

## Not verified (must be checked in game, see PLAN.md › Open Questions)
- Whether Forever's uiMapIDs equal Classic Era's (1453 Stormwind, etc.). The design does not depend on this.
- Whether the world-coordinate axis convention holds in game: our `wx,wy` = server `position_x, position_y` = `C_Map` world vector `(x, y)`, and HBD world = `(wy, wx)`. Check with `/dump UnitPosition("player")` at a known anvil.
- TomTom API signatures. The widely used `TomTom:AddWaypoint(uiMapID, x01, y01, {title=, persistent=, minimap=, world=, from=})`, `TomTom:RemoveWaypoint(uid)` and `TomTom:SetClosestWaypoint()` must be read from the installed TomTom source.
- Whether the camping Anvil satisfies "Requires Anvil" recipes. Test it with `C_TradeSkillUI.GetRecipeRequirements`.
- Which "open maps" addon JB has installed (OpenMap is the most likely).
- Whether Forever moved any Stormwind stations, since its city map was "substantively changed" (https://warcraft.wiki.gg/wiki/Forever_map_comparison).

## Data lineage and attribution
- pfQuest (shagu/pfQuest, MIT, © 2017-2021 Eric Mauser). Vanilla objects come from VMaNGOS (GPL-2.0) through pfQuest's extractor, and coordinates are percentages of the Classic `WorldMapArea`.
- CMaNGOS classic-db (GPL-3.0) is the **primary** source: gameobject type 8 (spell focus) templates plus `gameobject` spawns, filtered to focus IDs used by recipes (wago), and NPC trainers/vendors. pfQuest is the cross-check, and the first ETL step compares CMaNGOS and pfQuest positions.
- wago.tools DB2 tables (`SpellFocusObject`, `AreaTable`, `UiMap`). wago.tools could not be fetched here (robots disallowed); the laptop agent fetches them.
- Learned-in-game records, which are JB's own observations.
- Attribution goes in `ATTRIBUTION.md`, which is shipped in the package, and in the settings "About" text.

## Feasibility result (data/sample-stations.json)
pfQuest has 342 anvil/forge spawns (253 anvil, 89 forge) in 40 areas. They collapse to 308 unique world points. 18 objects have no coordinates. None carry a faction flag. 20 pairs are the same spawn emitted once per overlapping map (for example Teldrassil + Darnassus), so dedupe on world coordinates. 82 pairs are distinct objects at the same spot (adjacent anvils), so cluster them into "sites". Battleground maps (Alterac Valley 26, Arathi Basin 5) must be excluded. The high anvil counts in Dun Morogh (40), Loch Modan (20), Hillsbrad (20) and the Hinterlands (19) suggest decorative or hostile-camp objects. Classification needs gameobject type-8 verification plus a "town/safe" site list.

## Glossary
- **Station kind** (`focusId`): a string such as `anvil` or `forge`, resolved through `data/curated/kinds.json` and the generated `Kinds.generated.lua`. It corresponds to a SpellFocusObject requirement on recipes. It is an open set, not an enum.
- **Service**: an NPC trainer or vendor, stored with the same site/faction/access model as stations.
- **Site**: a cluster of stations within 15 yd. It gets one pin and one waypoint target.
- **World coords**: instance-relative yards `(instanceId, wx, wy)`. Instance 0 = Eastern Kingdoms, 1 = Kalimdor. New Forever zones may use new instance IDs.
- **uiMapID**: Blizzard UI map ID. It is resolved at runtime and never stored as the source of truth.
- **Adapter**: a small module that hides one optional third-party dependency (TomTom, AzNav, map host).
- **Compat layer**: `src/Compat/*.lua`, the only files allowed to call Blizzard game-state APIs (`C_Map`, `C_SuperTrack`, professions, unit, addon queries). UI files may use only the widget and menu globals listed in `tools/api-allowlist.txt`. This bounds the damage an API break can do, and CI enforces it.
- **Tier 1/2/3**: classes of automated patch-update change (see PLAN.md › Auto-maintenance).
