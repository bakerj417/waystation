# Prompt 02 — M1a: Station data pipeline (ETL), then generated Lua

## Context (self-contained)
- Waystation is a Forever addon (interface 16001) that finds the nearest craft station (anvil, forge, and any other spell-focus object recipes need) and, later, NPC services (trainers, vendors).
- Station types are data-driven: a string `focusId` resolved through `data/curated/kinds.json`. This prompt emits `src/Data/Kinds.generated.lua`; prompt 03 reads it.
- Station data is stored in **instance world coordinates** `(instanceId, wx, wy)`. Here `wx, wy` = server `position_x, position_y` = the `C_Map` world vector `(x, y)`. HereBeDragons world `(x, y)` = `(wy, wx)`.
- uiMapIDs are never stored as truth.
- The planning step proved feasibility with `tools/extract_pfquest_stations.py`, which produced `data/sample-stations.json`. Both are in the plan folder; copy them into the repo under `tools/etl/` and `data/`. Results from that check:
  - (The sample comes from pfQuest only, which is now the cross-check source.) 342 anvil/forge spawns in pfQuest (253 anvil, 89 forge) across 40 areas, which is 308 unique world points.
  - 18 objects have no coordinates. None carry a faction flag.
  - 20 duplicates come from overlapping maps (same spawn, two areas). 82 are co-located distinct objects.
  - 31 spawns are in battlegrounds. Rural zones show suspiciously high counts.
- Owner preferences: modular Python (one job per file, about 200 lines), self-documenting names, type hints, pytest.

## Safety rules for downloads (mandatory)
- Every clone or download goes into **its own new, empty directory** outside the repo, for example `~/ws-sources/pfquest/`, `~/ws-sources/classic-db/`, `~/ws-sources/wago/`.
- Never run any script from those directories. Our scripts live in `tools/etl/` and receive paths as arguments.
- Run Python as `python3 -I` (or `py -3 -I` on Windows).
- Record the commit SHA or download date of each source in `data/sources.lock.json`.

## Pipeline
```
extract_wago.py          SpellFocusObject.csv → focus_ids.json {id: name};  SkillLineAbility+Spell focus → requirements.json (focus IDs used by recipes)
extract_cmangos.py       classic-db gameobject_template type 8 (+ data0) and gameobject spawns, filtered to those focus IDs → raw_cmangos.json   (PRIMARY)
extract_pfquest.py       pfQuest db → raw_pfquest.json      (cross-check only)
check_positions.py       FIRST STEP: CMaNGOS vs pfQuest position comparison → data/validation/position_check.json
extract_npc_services.py  classic-db creature_template (trainer/vendor flags) + creature spawns → raw_services.json
normalize.py             join → normalized/stations.json and normalized/services.json (dedupe by world point, drop non-world instances, keep instances as access:"instance", confidence)
build_sites.py           curated/sites.json circles → assign siteId/faction/access; report unassigned
generate_lua.py          → src/Data/Kinds.generated.lua, Stations.generated.lua, Services.generated.lua, Sites.generated.lua, Requirements.generated.lua
```

### Details
0. **Order of work.** Do `check_positions.py` first, before building anything on CMaNGOS data. Compare CMaNGOS `gameobject` spawn positions with pfQuest's inverse-transformed positions for the same entries (match by entry, nearest pair, report the distance distribution and outliers over 10 yd). If CMaNGOS disagrees badly, stop and report to JB instead of continuing.
1. **extract_pfquest.py** (cross-check): generalize the sample script.
   - Read `data/curated/kinds.json` (`{id, spellFocusObjectId, label, icon, aliases, relevantSkillLines}`; `icon` is a game texture path, no shipped art) for the names to look up. Cooking is not a routed kind: emit no cooking fire stations; the addon shows a Basic Campfire hint only.
   - Keep the inverse transform: `wy = yMin + (100 - px)·(yMax - yMin)/100`, `wx = xMin + (100 - py)·(xMax - xMin)/100`, using `WorldMapArea_vanilla` from `toolbox/client-data.sql`.
2. **extract_cmangos.py** (primary): `cmangos/classic-db` (GPL-3.0).
   - Stream-parse the `gameobject_template` and `gameobject` INSERTs from the Full_DB SQL (find the file; it may be zipped). Keep every `type == 8` template whose `data0` is a focus ID that `requirements.json` says recipes use, and take all its `gameobject` spawns (`map, position_x, position_y`).
   - `type == 8` is SPELL_FOCUS, and `data0` is the SpellFocusObject id. Confirm both meanings from the CMaNGOS source or wiki and cite them in `tools/etl/README.md`.
3. **extract_wago.py**: wago.tools DB2 export for the **Forever build** in `ENVIRONMENT.md`.
   - Find the real CSV export URL format on the site first. Do not guess; if unreachable, ask JB to download it in a browser and pass the file path.
   - Tables: `SpellFocusObject` (id to name: expect Anvil, Forge, Cooking Fire) and the recipe-to-focus link (`SkillLineAbility` plus the spell's `RequiresSpellFocus`, from `SpellCastingRequirements` or the equivalent table in this build).
   - Output `requirements.json` as `{skillLineId: [focusId,...]}` for 164, 186, 202, 185, 129 and any other skill line that requires a focus. This resolves PLAN Q7 (does Engineering need an anvil or forge in Forever?).
4. **normalize.py**:
   - Start from the CMaNGOS spawns. `confidence = verified-focus` when type/data0 matches the kind and pfQuest has a spawn within 10 yd; CMaNGOS-only is `verified-focus` too but flagged `single-source`; pfQuest-only (name match, no CMaNGOS spawn) is `name-only`.
   - Drop battlegrounds and unknown maps. **Keep** dungeon and raid stations (for example Blackrock Depths forges) with `access: "instance"`; their `siteId` points at the dungeon entrance (curated in `sites.json`) so the waypoint leads there. List dropped area names.
   - Dedupe identical world points (within 1 yd, same kind).
   - Emit stable ids `pfq:go<entry>:<i>`.
5. **build_sites.py**: `data/curated/sites.json`, with entries like:
   ```json
   {"id":"stormwind-dwarven-district","name":"Stormwind - Dwarven District","instanceId":0,"wx":-8423,"wy":620,"radius":60,"faction":"A","access":"friendly-town"}
   ```
   - Add one entry per dungeon entrance used by instance stations, with `access:"instance"`.
   - Seed it with the six capitals and these neutral towns: Booty Bay, Gadgetzan, Ratchet, Everlook, Cenarion Hold, Light's Hope Chapel, Thorium Point and Nethergarde Keep (A). Seed the first-pass faction towns that appear in the data: Goldshire, Kharanos, Thelsamar, Menethil, Southshore, Tarren Mill, Crossroads, Camp Taurajo, Brill, Sepulcher, Razor Hill, Bloodhoof and so on.
   - Derive each centroid from the stations in that town, not from memory.
   - Report unassigned stations by zone, which become the curation backlog. Mark clusters that are clearly mob camps (no town) as `hostile-camp` only with evidence: the CMaNGOS `creature` table shows hostile spawns within 30 yd, or JB confirms in game.
6. **extract_npc_services.py**: CMaNGOS `creature_template` (npcflag trainer and vendor bits), `creature` spawns and trainer/vendor tables. Emit `{serviceType, subtype, npcEntry, name, instanceId, wx, wy}`; subtype for trainers is the skill line. For vendors, subtype is every skill line for which the vendor sells at least 3 distinct reagents used by that skill line's recipes (reagents from wago `SpellReagents` joined to `SkillLineAbility`); emit one record per skill line. Report per skill line how many trainers and supplies vendors were found per faction, and fail the step if any of 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393 has zero trainers. `normalize.py` runs these through the same dedupe, site and faction assignment. Data model only (PLAN §6.7); no runtime UI in this prompt.
7. **generate_lua.py**: compact arrays per PLAN §6.2, kinds emitted first as `Kinds.generated.lua` (rows from `kinds.json` limited to focus IDs recipes use, unknown focuses excluded), deterministic ordering, with a header `-- generated by tools/etl; do not edit`. Size target is 60 KB or less across all files.

## Tests (pytest, `tools/etl/tests/`)
- The inverse transform round-trips pfQuest's forward formula within 0.05 %.
- Dedupe is idempotent. Site assignment respects radius and nearest centroid. Generation is byte-stable (golden file).
- `check_positions.py` flags a synthetic 50 yd mismatch. Kinds.generated.lua only contains recipe-used focus IDs. Instance stations survive normalization with `access:"instance"` and an entrance siteId.
- Parsing never executes input. Add a test that a `objects.lua` containing `os.execute` text parses as data.

## In-game validation (PLAN Q1, required)
JB stands at the Stormwind Dwarven District anvil, an Ironforge Great Forge anvil, and an Orgrimmar or Undercity anvil and runs:
```
/run local y,x,_,i=UnitPosition("player") print(i, y, x)
```
The values printed are (instance, first return, second return).
- Record them in `data/validation/q1.json` with the station id he stood at.
- Pass when the first return matches `wx` and the second matches `wy` within 5 yd. If they come out swapped, fix the convention in one place (`Coords.lua`) and in this document.
- SkillLine IDs 186, 202, 129, 356, 185 are already confirmed in game (ENVIRONMENT.md › In-game dump); no extra check needed.

## Acceptance criteria
- `make data` (or `tools/etl/run.ps1`) regenerates everything from `sources.lock.json` inputs.
- `data/validation/position_check.json` exists and shows CMaNGOS agreeing with pfQuest (or JB has been told about the gap).
- At least 90 % of remaining capital-city stations are `verified-focus`.
- The unassigned report exists. Battleground spawns are excluded; instance stations are kept as `access:"instance"` with entrance sites. `services.json` exists with trainers and vendors. q1.json passes.
- `ATTRIBUTION.md` is updated with source SHAs and licenses.

## Non-goals
New Forever zones (no upstream data; that is M5 learning). Runtime code beyond the generated data files. Services UI.
