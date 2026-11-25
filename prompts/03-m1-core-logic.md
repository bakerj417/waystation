# Prompt 03 — M1b: Domain logic (pure Lua) with busted tests

## Context (self-contained)
- Waystation is a Forever addon (interface 16001).
- Generated data exists in `src/Data/*.generated.lua` (prompt 02):
  - `ns.Generated.kinds = {{id, label, icon, aliases}, ...}` (Kinds.generated.lua)
  - `ns.Generated.stations = {{kindIndex, instanceId, wx, wy, siteIndex}, ...}`
  - `ns.Generated.sites[i] = {name, faction, access, areaId}`
  - `ns.Generated.requirements[skillLine] = {focusId,...}`
  - `ns.Generated.services` (Services.generated.lua): trainers and supplies vendors, `subtype` = skill line. Consumed by StationIndex, Nearest and Search like stations (ADR-18)
- Coordinates are instance world yards: `wx, wy` = `C_Map` world vector `(x, y)`, and HBD world = `(wy, wx)`.
- **Domain modules must not reference any Blizzard global.** luacheck enforces this with a per-path config for `src/Domain`. Each file gets `local _, ns = ...` and publishes one table.
- Owner preferences: files of about 200 lines or fewer, LuaLS strict annotations, no `any`, self-documenting names, no redundant comments.

## Files
```
src/Domain/Kinds.lua           Kinds.all(), Kinds.get(focusId), Kinds.matchAlias(text) ; reads ns.Generated.kinds (Kinds.generated.lua, emitted by prompt 02 from data/curated/kinds.json); rejects an alias that equals a reserved subcommand word (find, pins, mark, export, check, debug, report)
src/Domain/Coords.lua          Coords.distance(ax, ay, bx, by), Coords.toHbd(wx, wy) -> x, y ; Coords.fromHbd(x, y) -> wx, wy
src/Domain/Sites.lua           Sites.cluster(stations, radiusYards) -> sites with centroid, kinds set
src/Domain/StationIndex.lua    StationIndex.load(generated, learned) ; byKind(kind, instanceId) ; site(id) ; allSites()
src/Domain/ProfessionRules.lua ProfessionRules.needsFor(skillLines, requirements, learnedRequirements, disabledNeeds) -> WSNeed[] ; a need is a station kind or `trainer:<skillLine>` / `vendor:<skillLine>`, ordered stations first, then trainer, then vendor, per profession
src/Domain/FactionPolicy.lua   FactionPolicy.allows(site, playerFaction, prefs) ; FactionPolicy.warning(site, playerFaction)
src/Domain/Nearest.lua         Nearest.find(ctx, kind, index, prefs) -> NearestResult
src/Domain/Search.lua          Search.query(text, index, ctx, limit) -> SearchHit[]
tests/*_spec.lua (one per module) + tests/helpers/fake_ns.lua (loads a file with loadfile(path)("Waystation", ns))
```

### Types
```lua
---@alias WSKind string  -- focusId resolved through Kinds; an open set, not an enum
---@alias WSFaction "A"|"H"|"N"
---@alias WSAccess "friendly-town"|"neutral-town"|"contested-outpost"|"hostile-city"|"hostile-camp"|"instance"|"unknown"
---@class WSSite { id:string, name:string, instanceId:integer, wx:number, wy:number, kinds:table<WSKind,boolean>, faction:WSFaction?, access:WSAccess, confidence:string }
---@class WSContext { instanceId:integer, wx:number, wy:number, faction:"Alliance"|"Horde", skillLines:integer[] }
---@class WSNearestResult { site:WSSite?, distance:number?, sameInstance:boolean, hubName:string?, reason:string? }
---@class WSPrefs { includeNeutral:boolean, includeContested:boolean, includeHostile:boolean, includeNameOnly:boolean }
```

### Algorithms (PLAN §7)
- **Nearest**:
  - Filter by kind, instance and `FactionPolicy.allows`, then take the argmin of straight-line distance.
  - Within a 10 yd tie, prefer `friendly-town`.
  - If there is no candidate on the instance, return `sameInstance=false` with a `hubName`: the player faction's capital (Alliance: Stormwind on 0, Ironforge as alternative; Horde: Orgrimmar on 1, Undercity on 0) on the other continent that has a site of this kind, using the nearest allowed site there.
- **FactionPolicy matrix**:
  - Same-faction town is allowed. Opposite-faction town is allowed only with `includeHostile`.
  - Neutral town is allowed.
  - Contested or unknown is allowed if `includeContested`, with a warning.
  - Hostile-camp and instance are never allowed.
  - `name-only` confidence is allowed only with `includeNameOnly`.
- **Search**: alias or kind match scores 3, name or zone prefix 2, substring 1. Ties break by distance (when `ctx` is given). Default `limit` is 8.
- **Sites.cluster**: greedy single-linkage within 15 yd, deterministic order (by wx, then wy).

## Tests (busted, required cases)
- Coords: `toHbd(fromHbd(x, y))` is identity, and the distance of a 3-4-5 triangle is 5.
- Nearest: a Stormwind player picks the Dwarven District anvil over the Elwynn one. A Horde player in Stormwind gets nothing (no hostile) and is then sent to the hub Orgrimmar. Booty Bay is allowed for both. Battleground stations are never returned. The tie rule holds.
- ProfessionRules: BS gives {anvil, forge, trainer:164, vendor:164}; Mining gives {forge, trainer:186, vendor:186}; Leatherworking gives {trainer:165, vendor:165} and no station; First Aid gives {trainer:129}; a learned override adds a kind; a skill line with services but no table entry still gets its trainer/vendor needs.
- Kinds: an alias equal to a reserved subcommand word is rejected; an unknown focusId returns nil from `Kinds.get`.
- Search: `"anv"` ranks anvils first, `"org forge"` finds Orgrimmar forges, and empty input returns {}.
- Use a tiny fixture dataset in `tests/fixtures/stations.lua`, not the generated file, so tests are stable. Add one smoke test that loads the real generated file and asserts at least 200 stations.
- Coverage: luacov at 90 % or more for `src/Domain`, enforced in CI.

## Acceptance criteria
- `busted` is green, coverage is met, and luacheck shows zero Blizzard globals in `src/Domain`.
- `lua-language-server --check` is clean. Every public function is annotated.

## How to verify in game
Not required for this step. Add a debug command `/ws debug nearest anvil` (wired temporarily in SlashCommands through a stub context from `UnitPosition`) that prints the result, and run it once in Stormwind.

## Non-goals
UI, waypoints, Learning, ETL changes.
