# Waystation — Implementation Plan

Waystation is a display-only WoW: Forever addon. It finds the nearest anvil, forge or other crafting station (or trainer or vendor), sets a waypoint, and shows station pins on the world map. The plan also covers an unattended pipeline that keeps the addon current across Forever patches.

Status: plan v1, 2026-11-21. Everything marked **Verified** was checked against a primary source or the actual Forever source tree. Anything marked **Inference** or **Unverified** is listed under Open Questions and is checked by a prompt.

---

## 1. Goals and non-goals

### Goals
1. Get from "where is the anvil?" to an arrow on screen in at most two clicks (minimap button, then "Nearest Anvil") or one command (`/ws anvil`).
2. Offer only what the character's professions need. Station types are data-driven: a string `focusId` resolved through `data/curated/kinds.json`, so any profession's station can be added without code. Every profession also gets its trainer and supplies vendor, so a profession with no station (Leatherworking, Tailoring, Enchanting) still has useful rows. Cooking gets a Basic Campfire hint only. NPC services (trainers, vendors) share the same data model and the same Nearest/menu/pins code (§6.7, ADR-18).
3. Show world-map pins for station sites, togglable per category, plus a small quick-action strip on the map.
4. Search by name (`/ws find anvil`, or the search box in the strip).
5. Be faction-aware. Never route a character into a hostile city by default, and flag contested sites.
6. Integrate rather than rebuild. TomTom draws the arrow when present, AzNav handles cross-continent travel when present, and the native Blizzard waypoint is the fallback.
7. Keep the footprint tiny: no OnUpdate polling, under 250 KB memory, zero taint, no protected calls.
8. Maintain itself. A daily automation detects Forever patches, classifies the impact, applies safe fixes, publishes, and notifies JB without asking him anything.

### Non-goals
- No crafting automation, no auto-interaction, and no auto-flying. The addon never calls protected functions.
- No profession leveling guide, recipe database, shopping list or gathering routes. Trailsmith and CraftForge cover those.
- No routing engine of its own. AzNav does routing.
- No full map-replacement support. Only adapters for frames that exist.
- No locating other players' camp stations, because the client exposes no API that enumerates world objects.
- No localization beyond enUS in v1. The locale seam exists.

---

## 2. Verified platform facts

| # | Fact | Status | Source |
|---|---|---|---|
| P1 | Interface `16001`. TOC suffix `_Forever` or `_Camelot`. Mainline family. Multi-value `## Interface:` allowed | Verified | https://warcraft.wiki.gg/wiki/TOC_format |
| P2 | Forever 1.60.1 shares Mainline UI architecture and "the vast majority of APIs available in 12.1.5". Classic Era builds do not load | Verified (secondary) | https://gamertagmythras.com/blog/world-of-warcraft/wow-forever-addons-guide , https://kami-labs.fr/en/addons-wow-forever/ |
| P3 | Midnight "secrets" and addon-disarmament changes are active in Forever, quoted as a statement from Blizzard's UI team. The combat log is closed to addons. Object GUIDs are obfuscated | Verified (secondary quote; primary blue post not located) | same; Blizzard Midnight article https://news.blizzard.com/en-us/article/24246290/combat-philosophy-and-addon-disarmament-in-midnight ; Kotaku quote via https://www.gamesradar.com/games/world-of-warcraft/world-of-warcraft-forever-takes-page-out-of-retails-book-as-blizzard-confirms-access-to-add-ons-will-be-restricted-in-the-throwback-mmo/ |
| P4 | API changes page compares 12.1.5 (69952) with 1.60.1 (70205), with diffs at `Gethe/wow-ui-source/compare/12.1.5..forever` | Verified | https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes |
| P5 | `Gethe/wow-ui-source@forever` `version.txt` = `1.60.1.71037` (2026-11-20). `Ketho/BlizzardInterfaceResources@forever` = 1.60.1 (70938) | Verified | git clone |
| P6 | C_Map (`GetBestMapForUnit`, `GetPlayerMapPosition`, `GetWorldPosFromMapPos`, `GetMapPosFromWorldPos`, `GetMapInfo`, `CanSetUserWaypointOnMap`, `SetUserWaypoint`, `ClearUserWaypoint`, `HasUserWaypoint`), C_SuperTrack (`SetSuperTrackedUserWaypoint`, `IsSuperTrackingUserWaypoint`), `UnitPosition`, `UnitFactionGroup`, `GetProfessions`, `GetProfessionInfo`, `C_SkillInfo.GetSkillLineInfo`, `C_TradeSkillUI.GetRecipeRequirements`, `C_AddOns.IsAddOnLoaded`, `C_Timer.After`, `InCombatLockdown`, `MenuUtil.*`, `CreateVector2D` all exist in Forever | Verified | `Blizzard_APIDocumentationGenerated/*` and `Resources/GlobalAPI.lua` on the `forever` branches |
| P7 | None of the C_Map functions above, nor `UnitPosition` or `UnitFactionGroup`, are flagged `SecretReturns`. `C_Map.OpenWorldMap` is the only one with `HasRestrictions = true` | Verified | `MapDocumentation.lua`, `UnitDocumentation.lua` (forever) |
| P8 | `GetProfessions()` returns `prof1, prof2, firstAid, fishing, cooking` and is used by Forever's own ProfessionsBook. `GetProfessionInfo(i)` returns the skillLine as its 7th value | Verified | `Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua` |
| P9 | `C_TradeSkillUI.GetRecipeRequirements(recipeID)` returns `{name, met, type}` with `type ∈ {SpellFocus, Totem, Area}` | Verified (API exists; in-game behaviour unverified) | `TradeSkillUIDocumentation.lua`, `TradeSkillUITypesDocumentation.lua` |
| P10 | The map canvas invokes data providers through `secureexecuterange` and keeps handler registries via `MapCanvasSecureUtil`, so addon providers are expected and isolated | Verified | `Blizzard_MapCanvas/Blizzard_MapCanvas.lua` (forever) |
| P11 | `AddonCompartmentFrame` exists in Forever's minimap (`Blizzard_Minimap/Camelot`) | Verified | wow-ui-source forever |
| P12 | Tooltip data type `Object` (= 4) exists | Verified (enum only) | `TooltipInfoSharedDocumentation.lua` |
| P13 | HereBeDragons-2.0 supports Forever and uses the Classic world-map constants for continents 0 and 1. BSD license | Verified | Nevcairiel/HereBeDragons @90a7b2d |
| P14 | TomTom ships a Forever file (v4.3.13, 2026-10-24) | Verified | https://www.curseforge.com/wow/addons/tomtom |
| P15 | AzNav slash commands: `/an`, `/an to <destination>`, `/an settings`, `/an unlock`, `/an reset`. No public API documented | Verified | https://www.curseforge.com/wow/addons/aznav |
| P16 | Packager supports Forever (`16???` maps to `forever`, CurseForge type 88568, version string derived as `M.mm.pp` from the interface) and falls back to the next-highest known CF version with a WARNING | Verified | BigWigsMods/packager `release.sh` @01e8631 |
| P17 | Forever's Stormwind map "substantively changed". The other capital maps were redrawn but are not marked as changed | Verified | https://warcraft.wiki.gg/wiki/Forever_map_comparison |
| P18 | New Forever zones: Mount Hyjal, Riverglades, Shen'dralas, Zephras Isle, Darkspear Islands (PvP). Also Dalaran in Alterac Mountains and expanded original zones | Verified | https://warcraft.wiki.gg/wiki/Patch_1.60.1 , map comparison |
| P19 | Camping: Anvil (BS 140), Master Forge (BS 300, "usable for recipes that require it"), Molten Foundry (Mining 300, Smelt Heavy Thorium), Iron Oven (Cooking 300), Anarchist's Workbench (Eng 300). All need a campfire nearby and share a 1-hour cooldown | Verified (wiki pages flagged possibly out of date) | warcraft.wiki.gg Blueprint pages; https://www.wow-professions.com/forever/camping-guide |
| P20 | `Settings.RegisterVerticalLayoutCategory`/`RegisterAddOnCategory`, `TooltipDataProcessor` (TooltipDataHandler.lua), `ToggleWorldMap`, `CreateFramePool`, `C_Item.GetItemCount`, `issecretvalue`, `UpdateAddOnMemoryUsage`, and events `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_CLOSE`, `SKILL_LINES_CHANGED`, `ZONE_CHANGED_NEW_AREA` exist | Verified | wow-ui-source and BIR `forever` |

### API notes the code relies on
```lua
-- Map/world (P6)
C_Map.GetBestMapForUnit("player") -> uiMapID?
C_Map.GetPlayerMapPosition(uiMapID, "player") -> Vector2DMixin?
C_Map.GetWorldPosFromMapPos(uiMapID, vec2) -> continentID, worldVec2        -- MayReturnNothing
C_Map.GetMapPosFromWorldPos(continentID, worldVec2, overrideUiMapID?) -> uiMapID, vec2
UiMapPoint.CreateFromCoordinates(uiMapID, x01, y01[, z])
C_Map.CanSetUserWaypointOnMap(uiMapID) -> bool
C_Map.SetUserWaypoint(point) -> wasSet
C_SuperTrack.SetSuperTrackedUserWaypoint(true)
-- HereBeDragons-2.0 (P13): world coordinates are (x, y) = (UnitPosition 2nd, UnitPosition 1st)
HBD:GetPlayerWorldPosition() -> x, y, instanceID
HBD:GetZoneCoordinatesFromWorldInstance(x, y, instanceID, uiMapID, allowOOB) -> x01, y01
HBDPins:AddWorldMapIconWorld(ref, frame, instanceID, x, y, showFlag, frameLevel)
HBDPins:RemoveAllWorldMapIcons(ref)
-- Professions (P8)
GetProfessions() -> prof1, prof2, firstAid, fishing, cooking   -- indices or nil
GetProfessionInfo(index) -> name, texture, rank, maxRank, numSpells, spellOffset, skillLine, ...
```
Axis convention (inferred from pfQuest's extractor and HBD source, verified in game by prompt 02). Stored `wx, wy` = server `position_x, position_y` = `C_Map` world vector `(x, y)`. HBD world `(x, y)` = `(wy, wx)`. `src/Domain/Coords.lua` is the only place that swaps.

---

## 3. Open questions (ranked by threat to the plan)

| # | Question | Why it matters | How it is resolved |
|---|---|---|---|
| Q1 | Do Forever's world coordinates for old-world stations match Classic/VMaNGOS positions, especially in the redesigned Stormwind and the "expanded original zones"? | All pfQuest-derived data rests on this | Prompt 02: stand at 3 known anvils (Stormwind, Ironforge, Orgrimmar or Undercity) and compare `UnitPosition` with `data/sample-stations.json` to within 5 yd. Learning mode (M5) corrects the rest |
| Q2 | How many of pfQuest's "Anvil"/"Forge" objects are real spell-focus objects in safe locations? The counts in Dun Morogh (40), Loch Modan (20) and Hillsbrad (20) look inflated | False "nearest" results erode trust | ETL takes CMaNGOS classic-db `gameobject_template` (`type = 8`, `data0` = focus id) plus `gameobject` spawns as the primary source, filtered to focus IDs used by recipes, cross-checks positions against pfQuest, and adds a curated `sites.json` with town and hostile-camp flags. Spot-check in game |
| Q3 | Does Forever reuse Classic Era uiMapIDs (1453 Stormwind, 1411 Durotar, 947 world)? HBD walks from 947 on Forever, which suggests yes | Only matters for fallbacks, logging and the HandyNotes plugin | Prompt 00 dumps `C_Map.GetMapInfo` for the capitals. The design stores world coordinates, so no data depends on this |
| Q4 | TomTom API signatures on the Forever build | Waypoint adapter | Prompt 00 greps the installed TomTom source for `function TomTom:AddWaypoint`, `RemoveWaypoint` and `SetClosestWaypoint`, and records the signatures in ENVIRONMENT.md |
| Q5 | Which "open maps" addon JB uses | Strip adapter | Prompt 00 lists installed map addons. OpenMap is the likely one, and it lives inside WorldMapFrame |
| Q6 | Does the camping Anvil satisfy "Requires Anvil", and what is the placed item's ID and spell? | Whether to offer a "Use your camp anvil" hint | Prompt 06: with a placed camp anvil, check `GetRecipeRequirements(...).met` |
| Q7 | Which recipes per profession require which spell focus in Forever (Engineering? Forever's new recipes?) | Profession→station mapping | ETL reads wago.tools DB2 (`SkillLineAbility`, `SpellReagents` or `Spell` focus field, `SpellFocusObject`) for the Forever build. Runtime learning via `GetRecipeRequirements` overrides it. Defaults are in §6.3 |
| Q8 | Station coordinates in the new zones (Hyjal, Riverglades, Shen'dralas, Zephras Isle, Darkspear Islands) and Forever Dalaran | Coverage | No upstream source exists. Fill from learning mode plus `/ws mark`, and ship learned points JB exports |
| Q9 | Is a scheduled workflow in a public repo kept alive by a monthly bot commit? | The automation silently stops after 60 days | Prompt 09 adds a heartbeat and a "schedule health" check. If it fails, move the repo to private (the docs state the rule only for public repos) |
| Q10 | Does Forever have a TACT product code for Blizzard version servers? | Optional earlier detection | Not needed. The verified detection uses the wow-ui-source and BIR `forever` branches. A TACT probe is a later optimisation |
| Q11 | Does Trailsmith actually have a "nearest crafting station" button? | UX reference only | Prompt 00 reads Trailsmith's UI strings locally. It has no impact on design |
| Q12 | CurseForge project-name and slug availability for "Waystation" | Release | JB checks while creating the CF project (one-time setup) |

---

## 4. Architecture

```mermaid
flowchart LR
  subgraph Build["Build time (tools/, Python)"]
    CMG[CMaNGOS classic-db\ngameobject_template type 8 + spawns\nNPC trainers, vendors] --> ETL[extract → normalize → sites/faction → generate]
    PFQ[pfQuest db\nMIT, cross-check] --> ETL
    WAGO[wago.tools DB2\nSpellFocusObject, SkillLineAbility] --> ETL
    LEARN[exported learned points] --> ETL
    ETL --> GEN[src/Data/*.generated.lua]
  end

  subgraph Runtime["In game (Lua)"]
    COMPAT[Compat/*\nall Blizzard game APIs]
    CTX[Services/PlayerContext\nposition, faction, professions]
    IDX[Domain/StationIndex]
    RULES[Domain/ProfessionRules]
    FAC[Domain/FactionPolicy]
    NEAR[Domain/Nearest + Router]
    SEARCH[Domain/Search]
    NAV[Navigation/WaypointService]
    TT[TomTomAdapter]
    NAT[NativeWaypointAdapter]
    AZ[AzNavAdapter]
    MM[UI/MinimapButton + QuickMenu]
    PINS[UI/MapPins via HBD-Pins]
    STRIP[UI/MapStrip]
    HOSTS[UI/MapHosts adapters]
    LRN[Services/Learning]
    SV[(WaystationDB)]
    CHK[Compat/SelfCheck]
  end

  GEN --> IDX
  COMPAT --> CTX
  CTX --> NEAR
  IDX --> NEAR
  RULES --> NEAR
  FAC --> NEAR
  IDX --> SEARCH
  NEAR --> NAV
  SEARCH --> NAV
  NAV --> TT & NAT & AZ
  MM --> NEAR
  STRIP --> NEAR & SEARCH
  STRIP --> HOSTS
  PINS --> IDX
  LRN --> SV
  SV --> IDX
  CHK --> SV
```

Layering rules:
- **Domain** is pure Lua with no Blizzard globals, so busted can test it.
- **Compat** is the only layer that calls game-state APIs. Everything else receives values from it.
- **Services** wire Compat to Domain.
- **Navigation** and **UI** depend on Services and Domain, never the other way.
- Optional addons (TomTom, AzNav, map hosts) are reached only through adapters.

### Namespace and module pattern
```lua
local addonName, ns = ...            -- every file
ns.Geometry = ns.Geometry or {}      -- one module table per file, named API
```
`Core/Modules.lua` provides `ns.onLogin(fn)` and `ns.events` (a CallbackHandler-based bus). Tests load files with `loadfile(path)("Waystation", fakeNs)`.

---

## 5. Modules and file tree

Each file has one job and stays at or under about 200 lines.

```
Waystation/
  Waystation.toc                      ## Interface: 16001, SavedVariables: WaystationDB, AddonCompartmentFunc
  embeds.xml                           libs load order
  Libs/                                (packager externals; not committed)
  src/
    Core/Namespace.lua                 ns, version, constants, logger (debug toggle)
    Core/Events.lua                    frame-based event dispatch + internal callback bus
    Core/SavedVariables.lua            defaults, schema version, migrations
    Compat/Api.lua                     thin wrappers: map, waypoint, supertrack, unit, addons, timer
    Compat/Professions.lua             GetProfessions/GetProfessionInfo → {skillLine, rank}
    Compat/TradeSkill.lua              GetRecipeRequirements wrapper (learning only)
    Compat/SelfCheck.lua               login health probe → one chat line + WaystationDB.health
    Domain/Kinds.lua                   kind registry: focusId → label, icon texture, aliases (reads Kinds.generated.lua)
    Domain/Coords.lua                  axis convention, world↔HBD swap, distance
    Domain/StationIndex.lua            load generated + learned, by kind/instance, sites
    Domain/Sites.lua                   clustering (15 yd) and site labels
    Domain/ProfessionRules.lua         skillLine → kinds (+learned overrides)
    Domain/FactionPolicy.lua           A/H/N/hostile/contested filtering
    Domain/Nearest.lua                 nearest same-instance, cross-instance fallback decision
    Domain/Search.lua                  token/alias search, ranking
    Data/Kinds.generated.lua           kind registry from data/curated/kinds.json (ETL output, prompt 02 emits, prompt 03 reads)
    Data/Stations.generated.lua        compact arrays (ETL output)
    Data/Services.generated.lua        NPC services: trainers, vendors (ETL output)
    Data/Sites.generated.lua           town/faction circles (ETL output from curated JSON)
    Data/Requirements.generated.lua    skillLine → focus ids (ETL output)
    Services/PlayerContext.lua         snapshot: instance, wx, wy, uiMapID, faction, skillLines
    Services/Learning.lua              requirement-met capture, /ws mark, merge, export
    Navigation/WaypointService.lua     strategy chain + "go to site" orchestration
    Navigation/TomTomAdapter.lua
    Navigation/NativeWaypointAdapter.lua
    Navigation/AzNavAdapter.lua
    UI/MinimapButton.lua               LDB launcher + LibDBIcon + compartment
    UI/QuickMenu.lua                   MenuUtil context menu built from rules
    UI/MapPins.lua                     HBD-Pins world-map icons, per-kind toggles (kinds from the registry)
    UI/PinFrame.lua                    pin button template, tooltip
    UI/MapStrip.lua                    strip frame, buttons, search box
    UI/MapHosts.lua                    host adapter registry + detection
    UI/MapHostBlizzard.lua             default WorldMapFrame host (also OpenMap/Leatrix/Mapster)
    UI/MapHostDetached.lua             floating fallback for unknown replacement maps
    UI/Settings.lua                    Settings panel (few checkboxes) + About/attribution
    UI/SlashCommands.lua               /ws parser → services
    Locale/enUS.lua
  media/icons/                         fallback glyphs only; kind icons come from game textures (`icon` in kinds.json)
  tests/
    helpers/fake_ns.lua
    geometry_spec.lua nearest_spec.lua search_spec.lua faction_spec.lua
    rules_spec.lua sites_spec.lua waypoint_service_spec.lua learning_merge_spec.lua
  tools/
    etl/extract_cmangos.py  extract_pfquest.py  extract_wago.py  extract_npc_services.py
    etl/check_positions.py  (CMaNGOS vs pfQuest position cross-check)
    etl/normalize.py  build_sites.py  generate_lua.py
    etl/tests/test_*.py
    api_check.py            static: every Blizzard symbol used ⊆ GlobalAPI(forever) ∪ allowlist
    toc_lint.py             interface matches target, every listed file exists, no stray files
    api-allowlist.txt
  data/
    curated/sites.json      towns, faction, hostile camps (hand-maintained)
    curated/kinds.json
    normalized/stations.json
    learned/*.json          exports from JB's SavedVariables
  automation/               M6 (see §13)
  .github/workflows/ci.yml release.yml forever-watch.yml regression-rollback.yml
  .pkgmeta .luacheckrc .luarc.json .busted ATTRIBUTION.md LICENSE CHANGELOG.md CLAUDE.md
```

| Module | Responsibility | Public API (named) |
|---|---|---|
| Kinds | Registry of station kinds, built from `Kinds.generated.lua` | `Kinds.all()`, `Kinds.get(focusId)`, `Kinds.matchAlias(text)` |
| Coords | Axis handling and distance | `Coords.distance(a, b)`, `Coords.toHbd(wx, wy)`, `Coords.fromHbd(x, y)` |
| StationIndex | In-memory index | `StationIndex.load(generated, learned)`, `byKind(kind, instanceId)`, `site(id)`, `allSites()` |
| Sites | Clustering | `Sites.cluster(stations, radius)` |
| ProfessionRules | Relevance | `ProfessionRules.needsFor(skillLines, learnedReqs)` returns needs: station focusIds plus `trainer:<skillLine>` / `vendor:<skillLine>` (ADR-18) |
| FactionPolicy | Filtering | `FactionPolicy.allows(site, playerFaction, prefs)` and `FactionPolicy.warning(site, playerFaction)` |
| Nearest | Selection | `Nearest.find(ctx, kind, index, policy)` returns `{site, distance, sameInstance}` or `{site, crossInstance=true, hub}` |
| Search | Name search | `Search.query(text, index, ctx)` returns ranked sites |
| PlayerContext | Snapshot | `PlayerContext.snapshot()` returns `{instanceId, wx, wy, uiMapID, faction, skillLines}` or nil |
| WaypointService | Navigation | `WaypointService.goTo(site, opts)` returns `{strategy, ok, message}`; `WaypointService.clear()` |
| Adapters | Optional integrations | `isAvailable()`, `setWaypoint(target)`, `clear()` (AzNav: `routeTo(name)`) |
| MapHosts | Map host abstraction | `MapHosts.active()` returns host `{id, detect, parent, anchor, onShow, onHide}` |
| Learning | Observations | `Learning.onRequirements(reqs, ctx)`, `Learning.mark(kind)`, `Learning.export()` |
| SelfCheck | Health | `SelfCheck.run()` returns `{ok, failures[]}` |

---

## 6. Data model

### 6.1 Normalized station record (`data/normalized/stations.json`)
```json
{
  "id": "pfq:go173065",
  "focusId": "anvil",
  "instanceId": 1,
  "wx": 2057.8, "wy": -4798.5,
  "areaId": 1637,
  "zoneName": "Orgrimmar",
  "siteId": "orgrimmar-valley-of-honor",
  "faction": "H",
  "access": "friendly-town",
  "confidence": "verified-focus",
  "sources": [{"dataset": "pfQuest", "ref": "go173065", "license": "MIT"},
              {"dataset": "cmangos-classic-db", "ref": "gameobject_template 173065 type=8 data0=1", "license": "GPL-3.0"}],
  "validFrom": "1.60.1"
}
```
- `focusId` is a string, resolved through `data/curated/kinds.json` (`{id, spellFocusObjectId, label, icon, aliases, relevantSkillLines}`) and emitted as `Kinds.generated.lua`. It is not a closed enum: `anvil`, `forge`, `cookingFire`, `fermenter`, `moonwell` and so on are just rows. Only focus IDs used by recipes in wago's tables are emitted. Unknown focuses seen by learning are kept, not dropped.
- `access: "instance"` stations (for example the Blackrock Depths forges) are kept, and their `siteId` points at the dungeon entrance so the waypoint leads there.
- `faction` is `A | H | N | null` (null means unknown and is treated as contested).
- `access` is `friendly-town | neutral-town | contested-outpost | hostile-city | hostile-camp | instance | unknown`.
- `confidence` is `verified-focus | name-only | learned | manual`.

### 6.2 Generated Lua (compact, read-only)
```lua
-- Data/Kinds.generated.lua
local _, ns = ...
ns.Generated = ns.Generated or {}
ns.Generated.kinds = {  -- id, label, icon texture, aliases
  { "anvil", "Anvil", "Interface\\Icons\\Trade_BlackSmithing", { "anvil", "smith" } },
}
-- Data/Stations.generated.lua
local _, ns = ...
ns.Generated = ns.Generated or {}
ns.Generated.stations = {   -- kindIndex (into ns.Generated.kinds), instanceId, wx, wy, siteIndex
  { 1, 1, 2057.8, -4798.5, 12 },
}
ns.Generated.sites = {      -- name, faction, access, areaId
  [12] = { "Orgrimmar - Valley of Honor", "H", "friendly-town", 1637 },
}
ns.Generated.meta = { build = "1.60.1.71037", generated = "2026-11-21", sources = "pfQuest@104f356; classic-db@<sha>" }
```
About 300 stations at 5 numbers each comes to under 30 KB in memory.

### 6.3 Profession → needs (defaults, overridden by ETL then learning)
`ProfessionRules.needsFor(skillLines, ...)` returns station kinds plus `trainer:<skillLine>` and `vendor:<skillLine>` for every profession the character has (ADR-18). Station kinds below are only defaults; ETL `requirements.json` and runtime learning replace them. Trainer and vendor needs come from `services.json` and exist for every skill line that has data.
| SkillLine | Profession | Default station kinds | Services | Confidence (stations) |
|---|---|---|---|---|
| 164 | Blacksmithing | anvil (385 recipes), masterForge (65), blackAnvil (22), radiantForge (8), icebellowAnvil (6) | trainer, supplies vendor | Verified, Forever DB2 1.60.1.71139 |
| 186 | Mining | forge (13), blackForge (1), moltenFoundry (1) | trainer | Verified |
| 202 | Engineering | anvil (141), anarchistsWorkbench (19), forge (1), blackAnvil (1) | trainer, supplies vendor | Verified (resolves Q7) |
| 165 | Leatherworking | sewingMachine (91), tanningRack (48), crusadersTanningRack (16) | trainer, supplies vendor | Verified. Forever-only stations: no Classic spawn data, filled by learning |
| 197 | Tailoring | spinningWheel (74), loom (43), crusadersLoom (8), moonwell (1) | trainer, supplies vendor | Verified. Same note |
| 171 | Alchemy | alchemyLab (14), fermenter (5) | trainer, supplies vendor | Verified |
| 333 | Enchanting | arcaneForge (10), blackForge (4) | trainer, supplies vendor | Verified |
| 185 | Cooking | ironOven (19); Cooking Fire not routed, Basic Campfire hint only (§6.4) | trainer, supplies vendor | Verified |
| 129 | First Aid | none | trainer, supplies vendor | Verified |
| 182, 393, 356 | Herbalism, Skinning, Fishing | none | trainer (Herbalism also a few vendors) | Verified |

The skillLine IDs are the long-standing Classic values; the probe confirmed 186, 202, 129, 356, 185 in game (ENVIRONMENT.md). A skill line the table does not list still gets its trainer and vendor rows if `services.json` has them.


### 6.4 Camping and blueprints
- Forever camp stations are placed by players and are temporary, and the client does not let addons enumerate them, so Waystation cannot pin them.
- If Q6 confirms the camp Anvil or Master Forge satisfies requirements: when the character owns the placed item (`C_Item.GetItemCount(itemID) > 0`, with the item ID recorded in ENVIRONMENT.md), the quick menu shows a disabled hint line, "You carry a camp Anvil — place it at a campfire". It is shown only when the nearest station is more than 300 yd away.
- Molten Foundry is the only camp item that unlocks a recipe the world cannot (Smelt Heavy Thorium). The Mining hint mentions it when the player knows that recipe.

- Cooking: Basic Campfire can be placed anywhere, so Waystation shows a hint line only and never routes to a far fire.

### 6.5 SavedVariables (`WaystationDB`, account-wide)
```lua
WaystationDB = {
  schema = 1,
  profile = {
    minimap = { hide = false, minimapPos = 220 },      -- LibDBIcon table
    pins = { byKind = {}, onlyRelevant = true },        -- byKind[focusId] = boolean; absent = default for the kind
    strip = { enabled = true, host = "auto" },          -- "auto" | host id | "detached"
    waypoint = { strategy = "auto" },                   -- auto | tomtom | native
    faction = { includeNeutral = true, includeContested = true, includeHostile = false },
    aznavHandoff = true,
    learning = true,
  },
  learned = {
    ["anvil:0:-8420:616"] = { kind = "anvil", instanceId = 0, wx = -8420.4, wy = 616.2,
      method = "requirement-met" | "manual", seen = 3, first = 1763700000, last = 1763800000,
      build = "1.60.1.71037", note = nil },
  },
  learnedRequirements = { [164] = { anvil = true, forge = true } },
  health = { build = "1.60.1.71037", interface = 16001, at = 1763800000, ok = true, failures = {} },
}
```
Learned keys are rounded to 1 yd. Merging uses the 15 yd site radius.

### 6.7 NPC services (trainers, vendors)
- Same pipeline, a second source: `extract_npc_services.py` reads CMaNGOS `creature_template` (npcflag trainer/vendor bits), `creature` spawns and trainer/vendor tables, and emits `data/normalized/services.json` records `{id, serviceType, npcEntry, name, subtype (for example a skill line or vendor class), instanceId, wx, wy, siteId, faction, access, confidence}`.
- Generated as `Data/Services.generated.lua`. Services reuse sites, faction policy, Nearest and Search; `serviceType` and `subtype` are strings resolved through the registry like station kinds.
- Data model and pipeline are in M1. Services are consumed by Nearest and shown in the quick menu (M2), on the map as pins (M3) and in search, alongside stations (ADR-18).
- Supplies vendors: ETL tags a vendor with `subtype = <skillLine>` when it sells at least 3 distinct reagents used by that skill line's recipes (reagents from wago `SpellReagents` joined to `SkillLineAbility`). A vendor can carry several skill lines. Trainers use the trainer's skill line from CMaNGOS trainer tables.

---

## 7. Core algorithms

### 7.1 Nearest (same instance)
```
ctx  = PlayerContext.snapshot()                   -- nil in instances/when UnitPosition is nil → message
cands = StationIndex.byKind(kind, ctx.instanceId)
cands = filter(cands, FactionPolicy.allows(site, ctx.faction, prefs))
best  = argmin over sites of Coords.distance(ctx, site.centroid)    -- O(n), n ≤ ~150 per instance
```
- Distance is straight-line yards. A known limitation is vertical cities (Undercity, Thunder Bluff) and mountains, so the menu shows the distance and the site name and lets JB judge.
- Ties within 10 yd go to the `friendly-town` site.
- Results are cached for 2 seconds so the menu and tooltip share one computation. There is no polling.

### 7.2 Cross-instance fallback
If nothing matches on the player's instance (for example a Horde Mount Hyjal visitor with no learned stations, or a new-zone instance):
1. Choose the target hub: the player's faction capital on the nearest continent that has a matching site. Order: home-continent capital (Orgrimmar/Undercity or Stormwind/Ironforge), then any friendly town, then neutral.
2. If AzNav is loaded and `aznavHandoff` is on, call `/an to <hub city name>` (AzNavAdapter), print "Routing via AzNav to Orgrimmar; anvil waypoint will be set on arrival", and register a one-shot `ZONE_CHANGED_NEW_AREA` listener that sets the station waypoint once the player is on the target instance.
3. Otherwise set the station waypoint anyway (TomTom shows a "different continent" state, and the native waypoint pins it on the map) and print the hub name plus the advice "Take the boat or zeppelin".

### 7.3 Profession relevance
`needsFor(skillLines)` is the union of default rules, ETL requirements and `learnedRequirements`, plus the trainer and supplies vendor of each profession, minus the needs the user disabled. If the character has no relevant professions, the menu still shows "All stations…", a submenu covering every kind.

### 7.4 Faction policy
| access \ player | same faction | other faction |
|---|---|---|
| friendly-town (A or H) | allow | exclude (hostile city or town) unless `includeHostile` |
| neutral-town (Booty Bay, Gadgetzan, Ratchet, Everlook, Cenarion Hold, ...) | allow | allow |
| contested-outpost or unknown | allow + warning "contested" | allow + warning |
| hostile-camp (mobs) | exclude | exclude |
| instance or battleground | exclude | exclude |

Faction is assigned per site through curated circles in `sites.json` (Booty Bay sits inside contested Stranglethorn, so assigning by zone is wrong). The ETL assigns each station to a circle. Unassigned stations default to `unknown`. The ETL prints a report of unassigned stations to curate.

### 7.5 Search
- Tokenize the lowercased query, then match against kind aliases from the registry (`kinds.json`, for example `anvil`, `smith`, `forge`, `smelt`) and site names/zones. Service names (trainer, vendor) match the same way.
- Score: kind match 3, site/zone prefix 2, substring 1. Rank by score, then distance.
- Return the top 8, shown in the strip dropdown or the chat list for `/ws find`.

### 7.6 Learning (M5)
- **Requirement capture**: on `TRADE_SKILL_SHOW` and `TRADE_SKILL_LIST_UPDATE` (event names verified in prompt 06), for up to 5 cached recipe IDs per kind, if a `SpellFocus` requirement whose enUS name matches a registry kind has `met == true`, record the player's position as a `requirement-met` observation. This means the player is within spell-focus range, which is good enough for a site.
- **Unknown focuses**: a `SpellFocus` requirement name that matches no registry kind is kept as a learned kind (`focusId` = normalized enUS name) and exported, not dropped.
- **Manual mark**: `/ws mark anvil` records the current position.
- **Merge**: an observation within 15 yd of a generated site increments `seen` and does not create a new station. Otherwise it becomes a learned station.
- **Export**: `/ws export` shows a copyable JSON line in an EditBox, which goes into `data/learned/` for the next ETL run.

---

## 8. UI specifications

### 8.1 Minimap button and quick menu
- LibDataBroker launcher `Waystation`, shown through LibDBIcon. Forever Minimap and button collectors pick up LibDBIcon buttons. The TOC `AddonCompartmentFunc` adds the same entry to Blizzard's addon compartment.
- Left-click opens `MenuUtil.CreateContextMenu(owner, generator)`:
  - `Nearest Anvil — Dwarven District, 85 yd` (rows are built from the kind registry, one per relevant kind; text dimmed with the reason if none is available)
  - `Nearest Forge — ...`
  - divider
  - `Find…` opens a 160 px search popup anchored to the button
  - `All stations ▸` submenu per kind
  - `Clear waypoint`
  - divider
  - `Pins ▸` submenu: one checkbox per registry kind (`Anvil`, `Forge`, ...), plus `Only relevant`
- Right-click opens the Settings panel. Shift-click runs the self-check.
- Tooltip: addon name, relevant professions, and the last health line.

### 8.2 World-map pins
- HBD-Pins `AddWorldMapIconWorld(ref, frame, instanceId, x, y, HBD_PINS_WORLDMAP_SHOW_CONTINENT)`. One 14 px icon per site, using the kind's game texture (`icon` in the registry, no shipped art). A count badge shows when a site has multiple pinned types.
- Pins are refreshed only on toggles or data change, not per frame. HBD handles map changes.
- Tooltip: site name, kinds, faction, access warning, source and confidence. Click sets a waypoint. Shift-click hands off to AzNav for that site.
- `onlyRelevant` (default on) shows only kinds relevant to the current character.

### 8.3 Map quick-action strip
- A 22 px high bar with icon buttons for relevant kinds only ("nearest"), capped at 5 with an overflow `…` button that opens the rest as a menu, a search box (collapsed to a magnifier) and a pins toggle.
- Default host (Blizzard, OpenMap, Leatrix Maps, Mapster): parent `WorldMapFrame`, anchored `TOPRIGHT` of `WorldMapFrame:GetCanvasContainer()` with an inset of (−8, −8). Any host can override the offset.
- Detection: `C_AddOns.IsAddOnLoaded(name)` for `OpenMap`, `Leatrix_Maps`, `Mapster`, and whatever prompt 00 finds. Unknown replacement frames use the detached host, a small draggable strip shown while the configured frame is shown, with the frame name set in Settings ("Attach to frame: ___").
- The strip never re-anchors or resizes Blizzard frames.

### 8.4 Settings (minimal)
- Settings panel: show minimap button, show map strip, pins per kind, only relevant pins, include contested, include hostile, waypoint strategy (auto/TomTom/native), AzNav handoff, learning on/off, and About (version, build, attribution).

### 8.5 Slash commands
```
/ws                 open quick menu at cursor
/ws <kind>          waypoint to nearest (any registry alias, e.g. anvil, forge)
/ws find <text>     search, print top results with clickable entries
/ws pins [kind] on|off
/ws mark <kind>     record current position (learning)
/ws export          show learned points as JSON
/ws check           run self-check
/ws debug           toggle debug log
/ws report          prefilled regression issue URL
/ws panel           toggle the search and quick-button panel
```
`/waystation` is registered as an alias; `/ff` is dropped. Subcommand words are reserved (`find`, `pins`, `mark`, `export`, `check`, `debug`, `report`, `panel`), so a kind alias may never equal one of them (the Kinds loader rejects it). Prompt 00 checks `/ws` and `/waystation` for collisions.

---

## 9. Integration seams

| Seam | Contract | Notes |
|---|---|---|
| TomTom | `isAvailable()`: `C_AddOns.IsAddOnLoaded("TomTom") and TomTom and TomTom.AddWaypoint`. `setWaypoint{uiMapID, x01, y01, title}` calls `TomTom:AddWaypoint(uiMapID, x01, y01, {title=..., persistent=false, minimap=true, world=true, from="Waystation"})` and keeps the uid so the next call removes it first | Signature confirmed from the installed source (Q4). Never use `/way` text |
| Native | `C_Map.CanSetUserWaypointOnMap(uiMapID)`, then `SetUserWaypoint(UiMapPoint.CreateFromCoordinates(...))`, then `C_SuperTrack.SetSuperTrackedUserWaypoint(true)` | `uiMapID` comes from `C_Map.GetMapPosFromWorldPos(instanceId, CreateVector2D(wx, wy))` |
| Chat fallback | Print `zone x.x, y.y` | When neither works (instances) |
| AzNav | `isAvailable()`: `C_AddOns.IsAddOnLoaded("AzNav")` (folder name confirmed by prompt 00). `routeTo(name)` goes through `SlashCmdList` lookup of the handler registered for `/an`, called with `"to " .. name` | Calling another addon's slash handler from our own (non-secure) code is ordinary Lua and not protected. If the handler cannot be found, print `/an to <name>` for JB to paste. AzNav is All Rights Reserved, so nothing is copied |
| HandyNotes (optional, post-v1) | A HandyNotes plugin exposing the same sites | Not in v1, because HBD pins already cover it |
| Map hosts | `{id, detect(), parent(), anchor(strip), hookShow(cb), hookHide(cb)}` | `HookScript("OnShow")` on the host frame only |

---

## 10. Error handling and degradation

| Condition | Behaviour |
|---|---|
| `UnitPosition` nil (instance, restricted) | Menu rows say "Position unavailable here". Pins still work. Waypoint uses chat fallback |
| No relevant professions | Show "All stations ▸" only |
| No station on instance | Cross-instance fallback (§7.2) |
| TomTom missing or erroring (pcall) | Native waypoint |
| Native cannot set on map | Chat fallback |
| AzNav missing | Print hub plus travel hint |
| HBD missing (should not happen, it is embedded) | Pins disabled, nearest uses `C_Map` fallback math, self-check fails loudly |
| Map host not detected | Default host. Unknown frame goes to the detached strip |
| In combat | Everything works except opening the world map. We never call `C_Map.OpenWorldMap` (it has `HasRestrictions`) and use `ToggleWorldMap()` only out of combat |
| Generated data missing a kind | Row hidden. Debug log entry |
| API missing after a patch | Compat wrappers return nil and mark `health.failures`. Features degrade individually. The login line says "Waystation: 1 check failed (C_SuperTrack) — using TomTom only" |

Every Compat call is wrapped in `pcall` only at the adapter boundary. Domain code never pcalls.

---

## 11. Performance and taint

- No `OnUpdate`. Work happens on clicks, on `PLAYER_LOGIN`, `SKILL_LINES_CHANGED`/`TRADE_SKILL_*`, and on map host show/hide.
- Data loads once into arrays. Nearest is O(n) per click. Memory budget is 250 KB, checked with `UpdateAddOnMemoryUsage` in self-check debug.
- Taint: no secure templates, no `hooksecurefunc` on protected paths, no writing to Blizzard tables or mixins, no `SetPoint` on Blizzard frames. Our frames are parented to `WorldMapFrame` (allowed and common). Data providers are isolated by Blizzard (P10), and HBD-Pins manages its own provider. The menu goes through `MenuUtil`. Nothing runs from secure handlers.
- Secret values: no combat data is read. All APIs used are not `SecretReturns` (P7). The self-check asserts `issecretvalue` (if present in GlobalAPI) is false for position values.

---

## 12. Test strategy

1. **Unit (busted, CI)**: Coords (axis swap, distance), Sites (clustering, idempotence), Nearest (same instance, ties, empty to cross-instance), FactionPolicy (matrix), ProfessionRules, Search ranking, WaypointService strategy chain with fake adapters, Learning merge. Target 90%+ line coverage of `src/Domain` (luacov).
2. **ETL (pytest, CI)**: coordinate inversion against pfQuest's own formula, dedupe, site assignment, deterministic generation (golden file).
3. **Static (CI)**: `luacheck` (std lua51, read_globals generated from BIR `forever` GlobalAPI + FrameXML + allowlist), `lua-language-server --check` with `.luarc.json` strict diagnostics, `tools/api_check.py`, `tools/toc_lint.py`, `release.sh -d -z` (package without upload).
4. **In-game QA checklist** (each milestone prompt has its own; the full one runs before every manual release):
   - Loads with no errors (`/console scriptErrors 1`), and the login health line says OK.
   - Stormwind: `/ws anvil` points to the Dwarven District within 5 yd of the real anvil. Repeat for forge.
   - Orgrimmar (Horde alt): same. Confirm no Alliance station is offered from Org.
   - Booty Bay is offered to both factions.
   - TomTom installed shows the arrow. TomTom disabled shows the native pin and super-track.
   - Different continent: AzNav handoff prints and routes (if installed).
   - Map pins toggle per kind. Zoom continent to zone shows pins in the right place.
   - Strip appears on the map, and works with OpenMap enabled and disabled.
   - Enter combat with the map open, click the strip: no "action blocked" and no taint messages (`/console taintLog 1`, then inspect `Logs/taint.log`).
   - `/ws mark anvil` then `/ws export` produces JSON.
   - Memory stays under 250 KB after 10 minutes.

---

## 13. Auto-maintenance (M6)

### 13.1 Where it runs (decision: GitHub Actions)
| Option | Pros | Cons |
|---|---|---|
| **GitHub Actions schedule** (chosen) | No machine to keep awake. Standard hosted runners are free for public repos; a private repo draws on the account's included minutes (a ~2-minute daily job is small, but check the plan's quota). Secrets store, `gh` CLI, release hosting and packager action are built in. Claude Code action is first-party | Schedules can be delayed under load and run only on the default branch. Public repos lose schedules after 60 days of inactivity (GitHub docs: https://docs.github.com/en/actions/writing-workflows/choosing-when-your-workflow-runs/events-that-trigger-workflows#schedule). Runners are ephemeral (state must live in the repo) |
| Ugreen NAS cron (Docker/Portainer) | Always on. JB already runs containers | Secrets on disk, image upkeep, VPN container networking (Gluetun) complicates egress, no free notification or release hosting, failure of the NAS equals silent failure |
| Laptop | Has the game | Sleeps, which means missed runs. It is the machine JB wants to stop babysitting |

Mitigation for the 60-day rule: on the 1st of each month the watch job commits `automation/heartbeat.json` (`{lastRun, lastBuild}`). Whether a bot commit counts as "activity" is unverified (Q9). The watch job also fails loudly if `gh api repos/:o/:r/actions/workflows/forever-watch.yml` reports `state != active` when run from the CI workflow on any push. The fallback is to make the repo private, which is legal because the GPL source ships inside every zip.

### 13.2 Detection (all verified to exist)
1. `git ls-remote https://github.com/Gethe/wow-ui-source refs/heads/forever` gives a SHA. `raw.githubusercontent.com/Gethe/wow-ui-source/forever/version.txt` gives `1.60.1.71037`.
2. `git ls-remote https://github.com/Ketho/BlizzardInterfaceResources refs/heads/forever` gives a SHA plus `Resources/GlobalAPI.lua`, `Mixins.lua`, `Events.lua`, `FrameXML.lua`.
3. Interface number = `major*10000 + minor*100 + patch` from version.txt (`1.60.1` gives `16001`). This is the exact inverse of the packager's formula (P16). On the first real patch, cross-check the result by reading the interface number of an updated Blizzard-maintained addon or of HereBeDragons' TOC before trusting it. Until then a mismatch is Tier 3.
4. CurseForge known Forever versions: `GET https://wow.curseforge.com/api/game/wow/versions` with header `x-api-token`, filtered on `gameVersionTypeID == 88568` (packager source). It reports whether CF already knows the new version.
5. State lives in `automation/state.json`: `{uiSourceSha, birSha, version, build, interface, lastPublish[], betaPending}`.

Not used: Blizzard TACT version endpoints (Forever product code unverified, Q10), wago.tools (not reachable for verification here), and blue-post RSS (not machine-parsable for API impact).

### 13.3 Classification
| Tier | Trigger | Action |
|---|---|---|
| 0 | New build, same interface, API check clean, no watched-file diff | Update `state.json`. No publish. Notify only weekly in a digest (default off) |
| 1 | Interface number changed. API check clean. No watched-file diff | Bump `## Interface:` and run gates. Publish patch release `vX.Y.Z+1` to CF (release), Wago and GitHub. Notify |
| 2 | API check finds a used symbol missing or changed (signature diff in `Blizzard_APIDocumentationGenerated` for a function we use, or `SecretReturns` newly added) | Run the Claude Code fix job (§13.4). If gates pass and constraints hold, publish as **beta** `vX.Y.Z+1-beta1`. Auto-promote to release after 72 h if no `regression` issue was opened. Notify both events |
| 3 | Watched Blizzard frame files changed (`Blizzard_WorldMap/**`, `Blizzard_MapCanvas/**`, `Blizzard_Minimap/Camelot/**`, `Blizzard_ProfessionsBook/Camelot/**`), Claude fix failed or exceeded constraints, gates red, or anything unclassifiable | No publish. Open a `needs-human` issue with the diff summary, logs and the proposed patch branch. Notify |

How the static API check works (`tools/api_check.py`):
- Scan `src/**/*.lua` for `C_%w+%.%w+`, bare global calls and the frame globals we touch.
- Subtract locals and our namespace, and fail on anything not in BIR `GlobalAPI.lua ∪ FrameXML.lua ∪ Mixins.lua ∪ Frames.lua ∪ api-allowlist.txt` for the new build.
- Then diff `Blizzard_APIDocumentationGenerated` between the stored `uiSourceSha` and the new SHA (`git diff old..new -- <dir>`) and report changes in `Arguments`, `Returns`, `SecretReturns` or `HasRestrictions` for each used function.
- The warcraft.wiki.gg `Patch_X/API_changes` pages are used as human-readable links in issues, not as a machine input.

### 13.4 Tier 2 unattended fix with Claude Code (headless)
- Step `anthropics/claude-code-action@v1` in automation mode, `prompt` from `automation/prompts/tier2-fix.md` with the API-check report attached as a file.
- `claude_args: --max-turns 25 --model <pinned> --allowedTools "Read,Edit,Bash(busted *),Bash(luacheck *),Bash(python3 -I tools/api_check.py *)"`.
- Credentials: `ANTHROPIC_API_KEY` repository secret (or `CLAUDE_CODE_OAUTH_TOKEN`). Official docs: https://code.claude.com/docs/en/github-actions , https://code.claude.com/docs/en/headless
- Sandboxing:
  - Ephemeral GitHub-hosted runner, job `permissions: contents: read`.
  - The Claude step never sees publishing secrets. CF, Wago and ntfy secrets are injected only into later steps.
  - The prompt treats the Blizzard diff as data.
  - A post-step gate rejects the patch if `git diff --name-only` touches anything outside `src/Compat/**`, `Waystation.toc` or `tests/**`, or if more than 80 lines changed.
  - The workflow (not Claude) commits to a branch `auto/tier2-<build>`, opens a PR for the record, and merges via `gh pr merge --squash` only after the gates pass.
- Budget: `--max-turns`, job `timeout-minutes: 20`, at most one Tier-2 run per build.

### 13.5 Safety rails (zero interaction)
- **Gates (all required to publish)**: busted, pytest (if tools changed), luacheck, LuaLS check, `api_check.py` against the new build, `toc_lint.py`, and a packager dry run `release.sh -d`.
- **Semver**: automated changes bump the patch version only. Tier-2 publishes as `-betaN` first.
- **Kill switch**: repo variable `WS_AUTOMATION` = `on | dry-run | off` (default `dry-run` until JB flips it once). The file `automation/PAUSE` also halts the job.
- **Rate limit**: at most 2 automated publishes per rolling 7 days (count from `state.json.lastPublish`). Anything over the limit becomes Tier 3.
- **Rollback**: workflow `regression-rollback.yml` triggers on an issue labeled `regression` (JB's in-game report template applies it) or on `workflow_dispatch`. It checks out the last tag in `state.json.lastKnownGood`, bumps the patch above the bad version (`v1.4.6` bad becomes `v1.4.7` with v1.4.5's content), publishes and notifies. It never deletes files on CurseForge.
- **Honest limit**: CI cannot run the game, so in-game behaviour is unverifiable by the pipeline. Mitigations:
  1. The API surface is tiny and wrapped in Compat, so a break degrades one feature.
  2. `SelfCheck` runs on every login. It prints one line (`Waystation 1.4.6 OK on 1.60.2.71500` or the failures) and stores `WaystationDB.health`.
  3. Opt-in report: `/ws report` builds a prefilled GitHub-issue URL (template `regression.yml`) containing the health record, which JB opens from a copyable box. Nothing is sent automatically, since addons cannot make web requests.
  4. Beta-first for Tier 2. JB sets his CurseForge app channel for Waystation to Beta so he is the canary.

### 13.6 Publishing mechanics
- `.pkgmeta` declares `package-as: Waystation`, externals (LibStub, CallbackHandler, HereBeDragons, LibDataBroker-1.1, LibDBIcon-1.0), and `ignore` (tests, tools, data, automation, .github).
- TOC: `## Interface: 16001`, `## X-Curse-Project-ID: <id>`, `## X-Wago-ID: <id>`.
- Release: tag `vX.Y.Z` (or `-betaN`) and run `BigWigsMods/packager@v2` in the same job with env `CF_API_TOKEN`, `WAGO_API_TOKEN`, `GITHUB_OAUTH: ${{ secrets.GITHUB_TOKEN }}` (or `GH_API_TOKEN`).
  - Tag pushes made with `GITHUB_TOKEN` do not trigger other workflows (documented on the Claude Code Actions page), so the watch job runs the packager itself and does not rely on `release.yml`.
- Game-version selection: the packager derives `1.60.1` from 16001 and looks it up in CF's versions under type 88568. If CF lacks a new version (for example `1.60.2` on patch day) it uploads under the highest known Forever version with a WARNING, and the watch job captures the warning in the notification. If CF has no Forever versions or the API fails, the upload is skipped with exit 1, which becomes Tier 3. Wago uses `addons.wago.io/api/data/game` `.patches.forever` with the same fallback.
- Secrets: `CF_API_TOKEN`, `WAGO_API_TOKEN`, `ANTHROPIC_API_KEY`, `NTFY_TOPIC` (+ optional `NTFY_TOKEN`). They are environment-scoped to a `release` GitHub Environment, never echoed, and the Claude step has no access to them.

### 13.7 Notification
ntfy push to JB's phone, plus the GitHub issue or release as the durable record. The topic is a secret random string. It can later be self-hosted on the NAS.
```bash
curl -H "Title: Waystation 1.4.6 published" -H "Tags: hammer" -H "Priority: default" \
     -H "Click: https://github.com/<owner>/Waystation/releases/tag/v1.4.6" \
     -d "Tier 1: Interface 16001→16002 (1.60.2.71500). Gates green. CF/Wago/GitHub." \
     "https://ntfy.sh/${NTFY_TOPIC}"
```
Header names are from https://docs.ntfy.sh/publish/ . Failures use `Priority: high` and `Tags: warning`.

### 13.8 One-time manual setup (JB)
1. Create the GitHub repo `Waystation` (public). Add a `release` environment.
2. Create the CurseForge project (category Map & Minimap, flavor Forever, license GPL-3.0) at https://authors.curseforge.com and note the project ID. Create an API token at https://authors.curseforge.com/#/settings/api-tokens and save it as the `CF_API_TOKEN` secret.
3. (Optional) Create the Wago Addons project, generate a token at https://addons.wago.io/account/apikeys, and save it as `WAGO_API_TOKEN`.
4. Get a Claude API key from https://platform.claude.com, or run `claude setup-token`, and save it as `ANTHROPIC_API_KEY` or `CLAUDE_CODE_OAUTH_TOKEN`.
5. Install the ntfy app, subscribe to a random topic name, and save that name as the `NTFY_TOPIC` secret.
6. Settings → Actions → General: allow Actions, and set Workflow permissions to "Read and write" (needed for the bot commit, tag and release).
7. Set the repo variable `WS_AUTOMATION=dry-run`. After the first green dry run, set it to `on`.
8. In the CurseForge app, set Waystation's release channel to Beta on JB's own machine.

### 13.9 Files
```
automation/state.json  heartbeat.json  PAUSE(optional)
automation/detect.py        → writes detection.json {changed, version, build, interface, shas}
automation/classify.py      → tier + reasons (uses tools/api_check.py, git diff of watched paths)
automation/bump_interface.py
automation/publish_guard.py → kill switch, rate limit, beta promotion due?
automation/notify.sh
automation/prompts/tier2-fix.md
.github/workflows/forever-watch.yml   (cron "17 6 * * *", workflow_dispatch: dry_run, simulate_version)
.github/workflows/regression-rollback.yml
.github/ISSUE_TEMPLATE/regression.yml
```

---

## 14. Licensing and attribution

| Item | License | What it allows / requires | Our use |
|---|---|---|---|
| Trailsmith (cleytoncl3) | GPL-3.0 + section-7 terms (NOTICE.txt) | Copying is permitted only if our addon is GPL-compatible and we preserve notices. No source repo is linked, but the shipped Lua is source | **Clean-room anyway.** UX inspiration only, with no code, strings or assets copied. Reason: there is nothing we need from it, and its "nearest station" feature is itself unverified (Q11) |
| pfQuest (Shagu) | MIT | Reuse with copyright and permission notice | Data extraction at build time. Notice in ATTRIBUTION.md |
| VMaNGOS (pfQuest's vanilla source) | GPL-2.0 | Derived data is arguably GPL-covered (factual coordinates are weakly copyrightable, but caution is cheap) | Our GPL-3.0-or-later licence covers it if VMaNGOS is "or later". Prompt 01 records the exact VMaNGOS wording. If it is GPL-2.0-only, the data is credited and treated as factual. Open item for JB |
| CMaNGOS classic-db | GPL-3.0 (LICENSE.md) | Same | Primary source: type-8 gameobject templates and spawns, plus NPC services. Credited |
| HereBeDragons | BSD (TOC `X-License`) | Embed with notice | Embedded via externals |
| LibStub (public domain), CallbackHandler (BSD) | Permissive | Embed | Embedded |
| LibDataBroker-1.1 (no license; WowAce: All Rights Reserved), LibDBIcon-1.0 (BSD, needs LDB) | — | — | Not bundled. Used at runtime if another addon loads them (ADR-19) |
| TomTom, AzNav, Lodestone | All Rights Reserved | Call their public surface at runtime only | Runtime adapters only, nothing bundled or copied |
| OpenMap, Waypoint Tracker, CraftForge | MIT | Could reuse with notice | Not reused. UX reference only |
| wago.tools DB2 exports | Blizzard game data | Common practice for addon data. No redistribution of raw tables | Derived facts only (spell-focus IDs, recipe requirements) |
| Our icons | Own work, CC0 | — | Shipped |

Waystation itself is GPL-3.0-or-later. `ATTRIBUTION.md` lists every source with URL, licence and commit. The Settings "About" panel shows a two-line summary.

---

## 15. Risk register

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Forever moved stations (Stormwind redesign) | Medium | High | Q1 in-game check, learning mode, per-site confidence shown in tooltip |
| Station positions wrong or objects unusable | Medium | Medium | CMaNGOS type-8 templates and spawns are the primary source, filtered to recipe focus IDs; pfQuest is the cross-check; hostile-camp curation; `confidence` filter (`name-only` hidden by default) |
| New zones have no data | Certain | Medium | Learning, `/ws mark`, export into ETL |
| Patch breaks an API | Medium | Medium | Compat layer, self-check, auto-maintenance tiers |
| Taint from map integration | Low | High | HBD pins, no Blizzard frame mutation, taint-log QA |
| TomTom API differs on Forever | Low | Low | Adapter, pcall, native fallback |
| AzNav slash handler not reachable | Medium | Low | Print the command for paste |
| CF does not know the new game version | High on patch day | Low | Packager fallback plus warning in notification |
| Scheduled workflow silently disabled | Medium | High | Heartbeat commit, health check on push, private-repo fallback |
| Claude Tier-2 patch is wrong but passes gates | Low | Medium | Path and size limits, beta-first, 72 h promotion window, auto-rollback |
| Name collision on CF or with another `/ws` or `/waystation` | Low | Low | Checked in prompt 00 and setup |
| Licence ambiguity on GPL-2.0-only data | Low | Low | GPL-3.0-or-later, attribution, factual-data stance documented |

---

## 16. Milestones

| M | Deliverable | Prompt | Exit criteria |
|---|---|---|---|
| — | Environment inspection | `00-environment-inspection.md` | ENVIRONMENT.md complete |
| M0 | Scaffold: repo, TOC 16001, libs, CI lint and tests, hello-world loads in Forever | `01-m0-scaffold.md` | `/ws` prints version and the health line in game. CI green |
| M1 | ETL plus data, Domain modules (Coords, Sites, Index, Rules, Faction, Nearest, Search) with tests | `02-m1-data-pipeline.md`, `03-m1-core-logic.md` | Generated data for the old world. 90% Domain coverage. In-game coordinate check (Q1) passes for 3 capitals |
| M2 | Minimap button, quick menu, WaypointService + TomTom/native/chat adapters, slash commands | `04-m2-minimap-and-waypoints.md` | Two-click anvil arrow in Stormwind and Orgrimmar, with and without TomTom |
| M3 | Map pins and per-kind filters | `05-m3-map-pins.md` | Pins correct at zone and continent level. Toggles persist |
| M4 | Map strip, host adapters, search UI, AzNav handoff | `06-m4-map-strip-and-adapters.md` | Works on default map and OpenMap. Detached fallback works. AzNav handoff on cross-continent |
| M5 | Learning mode, camping hints, settings, polish, self-check, attribution | `07-m5-learning-and-polish.md` | Learned points merge and export. QA checklist green |
| R | First release packaging | `08-release-packaging.md` | v1.0.0 on CurseForge (Forever), Wago, GitHub |
| M6 | Auto-maintenance | `09-m6-auto-maintenance.md` | Dry run green end-to-end on a simulated version. Kill switch, rate limit and rollback verified |

---

## 17. Prior art: keep and cut (UX only)

| Addon | Keep | Cut |
|---|---|---|
| Trailsmith | One action that opens the map and sets the arrow (as described in JB's brief) | Burying it under a large toolkit menu |
| Where's My Trainer `/wmt go` | One verb that just goes | — |
| Waypoint Tracker | "Nearest X" as first-class buttons. Defers `/way` to TomTom when present (good citizenship) | Treasure hunts, sharing, big search DB |
| Lodestone Maps | Profession-aware filter (`/lode known`). Category list beside the map with counts. Defers categories to other addons | Separate panel (we use a compact strip) |
| HandyNotes | Per-category toggles, pin tooltips | Plugin system (not needed in v1) |
| CraftForge | Same upstream data lineage (pfQuest, CMaNGOS, wago.tools, credited) confirms the approach | Recipe and route features |

---

## 18. Language and tooling (summary; see DECISIONS.md ADR-01)
- Plain Lua 5.1 with LuaLS annotations (Ketho `vscode-wow-api`, MIT) for type checking. Run `lua-language-server --check` in CI as the "strict mode".
- Lint: `luacheck` (std lua51, generated read_globals). Tests: `busted` + `luacov`. ETL: Python 3.12 + pytest, always run as `python3 -I`.
- Packaging: BigWigs packager v2 via GitHub Actions. Local `.release/release.sh -d` for dry runs.
- Dev loop: symlink (Windows `mklink /D` from an elevated shell, or a junction `mklink /J`) `<Forever>\Interface\AddOns\Waystation` to the repo, then `/reload` in game. Prompt 01 has the exact command with the path from ENVIRONMENT.md.
