# Station data pipeline

`python3 -I tools/etl/run.py ~/ws-sources` regenerates `src/Data/*.generated.lua` from the inputs pinned in
`data/sources.lock.json`. Every source is downloaded into its own folder under the sources root, outside the
repo, and is only ever parsed as text.

| Step | Input | Output |
|---|---|---|
| `fetch_sources.py` | `sources.lock.json` | `<root>/pfquest`, `<root>/classic-db/*.sql.gz`, `<root>/wago/<build>/*.csv` |
| `extract_wago.py` | wago.tools DB2 CSV, Forever build | `data/raw/wago.json`: focus names, recipe focus requirements and reagents per skill line, faction templates, maps, area triggers, profession tools (SpellTotems + TotemCategory masks + ItemSparse/Item) |
| `extract_cmangos.py` | CMaNGOS classic-db dump (primary) | `data/raw/cmangos.json`: spell-focus spawns, trainers/vendors, NPCs near stations, dungeon triggers |
| `extract_pfquest.py` | pfQuest checkout (cross-check) | `data/raw/pfquest.json`: station-like object spawns, zone rectangles, area triggers |
| `check_positions.py` | raw CMaNGOS + pfQuest | `data/validation/position_check.json` (gate: median ≤ 5 yd, ≤ 10 % over 10 yd) |
| `extract_npc_services.py` | raw CMaNGOS + wago | `data/raw/services.json`: trainers, supplies vendors, tool vendors (fails if a profession has no trainer) |
| `normalize.py` | raw files + `curated/kinds.json` | `data/normalized/stations.json`, `services.json` |
| `build_sites.py` | normalized + `curated/sites.json` | `data/normalized/sites.json`, `data/validation/unassigned_sites.json` |
| `generate_lua.py` | normalized + wago + kinds | `src/Data/*.generated.lua` |

`data/raw/` is not committed; everything else under `data/` is.

## Facts the pipeline relies on
Verified in `cmangos/mangos-classic` at commit `28a26c3`:
- `src/game/Globals/SharedDefines.h:563` `GAMEOBJECT_TYPE_SPELL_FOCUS = 8`.
- `src/game/Entities/GameObject.h:144-148` type 8 uses `data0` as `focusId` (the SpellFocusObject ID) and `data1` as `dist`.
- `src/game/Entities/Unit.h:512,514` `UNIT_NPC_FLAG_VENDOR = 0x4`, `UNIT_NPC_FLAG_TRAINER = 0x10`.
- `src/game/Globals/SharedDefines.h:1170` `TRAINER_TYPE_TRADESKILLS = 2`.
- `src/game/Server/DBCStructure.h:401-410` FactionTemplate columns `factionGroupMask`, `friendGroupMask`, `enemyGroupMask`; mask bits 1 player, 2 Alliance, 4 Horde, 8 monster.

pfQuest coordinates are percentages of the Classic `WorldMapArea` (`toolbox/client-data.sql`). The inverse transform
is `wy = yMin + (100 - px)(yMax - yMin)/100`, `wx = xMin + (100 - py)(xMax - xMin)/100`; a unit test round-trips it.
Coordinates are instance world yards: `wx, wy` = server `position_x, position_y` = `C_Map` world vector `(x, y)`
= `UnitPosition` returns 1 and 2 (confirmed in game, ENVIRONMENT.md › In-game dump).

## Policy
- A kind is emitted only if some Forever recipe requires its spell focus (`SpellCastingRequirements`).
- Cooking Fire is not routed (Basic Campfire hint only).
- Battlegrounds are dropped. Dungeon and raid stations are kept, placed at the dungeon entrance, `access: "instance"`.
- Site faction comes from NPCs within 60 yd (3:1 majority); curated overrides in `data/curated/sites.json` need evidence.
- Supplies vendor = sells ≥ 3 distinct reagents of a profession's recipes.
- Tool = an item whose TotemCategory (same type, mask covering the required one) or item ID a profession recipe requires; only tools some vendor sells are emitted (crafted tools like Arclight Spanner have no vendor).
