# DECISIONS (ADR log)

Format: decision, the reasons for it, and the alternatives that were rejected. All entries are dated 2026-11-21 unless noted.

## ADR-01 Plain Lua + LuaLS annotations, not TypeScriptToLua
**Decision.** Write Lua 5.1 with `---@class`/`---@param` annotations from Ketho's vscode-wow-api (MIT). CI runs `lua-language-server --check` with strict diagnostics, plus luacheck and busted.

**Why.**
- The addon is small (about 25 files, under 3k LOC), so TSTL's build step and its runtime helpers (`lualib_bundle`) cost more than they save.
- In-game error stack traces point at generated Lua. WoW has no source maps.
- The Tier-2 auto-fix (ADR-13) and the static API check work best on the exact source that ships.
- Forever-specific TS declarations do not exist. The Lua annotations come from the Mainline docs that Forever shares.
- JB's TS strictness preference is honoured through LuaLS strict type checking, and his file-size and modularity rules apply unchanged.

**Rejected.**
- TSTL + `@wartoshika/wow-declarations`: outdated for 12.x/Forever, and an extra transpile step in every loop.
- Untyped Lua: loses the safety net JB expects.

## ADR-02 Clean-room relative to Trailsmith
**Decision.** No code, strings or assets from Trailsmith. Its UX may be described from observation.

**Why.**
- Trailsmith is GPLv3. Copying is legally possible, because our addon is GPL-3.0-or-later.
- But nothing in it is needed. The valuable part (station data) comes from permissive upstreams.
- Clean-room keeps the provenance simple.

**Rejected.** Forking Trailsmith's finder: it is tied to a large toolkit, and its "nearest station" feature is not even confirmed on its listing.

## ADR-03 Store stations in instance world coordinates
**Decision.** Records hold `(instanceId, wx, wy)` in yards. uiMapIDs and zone percentages are derived at runtime through HBD or `C_Map.GetMapPosFromWorldPos`.

**Why.**
- Forever's uiMapIDs are unverified, and its city maps were redrawn (Stormwind "substantively changed").
- World positions survive map-art changes. HBD's Forever constants equal the Classic ones.
- Nearest-distance math is native in world space.

**Rejected.**
- Storing Classic uiMapID + percent (as pfQuest and Lodestone's "Classic 1.60" tables do): brittle against map redraws.
- Shipping per-flavor ID translation tables.

## ADR-04 Embed HereBeDragons-2.0 for positions and pins
**Decision.** Use HBD for player world position and coordinate transforms, and HBD-Pins for world-map icons.

**Why.**
- It explicitly supports Forever and is BSD.
- TomTom, HandyNotes and GatherMate all use it, so far-zoom minimaps (Forever Minimap) understand HBD pins.
- It manages its own map data provider, which avoids our own taint surface.

**Rejected.**
- A hand-rolled `MapCanvasDataProviderMixin`: viable, but more code to own.
- A HandyNotes plugin only: it adds a hard dependency JB may not have.

## ADR-05 Waypoint strategy chain: TomTom, then native, then chat
**Decision.** Use TomTom if loaded. Otherwise use `C_Map.SetUserWaypoint` + `C_SuperTrack.SetSuperTrackedUserWaypoint(true)`. Otherwise print the coordinates. The user can force a strategy.

**Why.** The owner asked for this. Both APIs are verified in Forever, and the native path needs no dependency.

**Rejected.**
- Emitting `/way` text: fragile, and it collides with Waypoint Tracker's handling.
- Our own arrow: duplicates TomTom.

## ADR-06 AzNav integration through its slash command only
**Decision.** For cross-continent targets, invoke AzNav's `/an to <city>` handler if AzNav is loaded. Otherwise print the command.

**Why.** AzNav's only documented interface is its slash commands. It is All Rights Reserved, so we neither copy nor bundle it. Routing is not our job.

**Rejected.**
- Reading AzNav internals (undocumented, and breaks on update).
- Building our own transit router.

## ADR-07 Minimap entry via LibDBIcon + AddonCompartment
**Decision.** Use an LDB launcher shown with LibDBIcon, and register `AddonCompartmentFunc` in the TOC.

**Why.**
- LibDBIcon buttons are what collectors (Forever Minimap's tray, MinimapButtonButton, HidingBar) gather.
- The compartment exists in Forever's own minimap code, so users who hide icons still have a path.

**Rejected.** A custom minimap button: reinvents drag and position handling, and collectors may miss it.

## ADR-08 Map strip on WorldMapFrame with a host-adapter seam
**Decision.**
- The default host anchors our own frame inside `WorldMapFrame`'s canvas container.
- Adapters cover OpenMap, Leatrix Maps and Mapster (all of which live inside or modify WorldMapFrame), plus a detached fallback for unknown replacement frames.

**Why.**
- JB's "open maps" is ambiguous. OpenMap (MIT, Forever build) is the strongest candidate, and it explicitly lives inside the default map.
- Never touching Blizzard anchors keeps us taint-free.

**Rejected.** Hooking each replacement's internals: high maintenance.

## ADR-09 Profession relevance: defaults, then ETL, then runtime learning
**Decision.** Start from conservative defaults (BS: anvil+forge, Mining: forge, Cooking: fire, First Aid: none, Engineering: none until proven). Refine from DB2 recipe focus requirements at build time and from `C_TradeSkillUI.GetRecipeRequirements` in game.

**Why.** It is correct for Forever's new recipes without hand-maintaining recipe lists.

**Rejected.** Hard-coded recipe tables, which go stale.

## ADR-10 Faction by curated site circles, not by zone
**Decision.** Use `data/curated/sites.json` with named circles carrying faction and access type. ETL assigns stations to them. Unassigned stations are `unknown` and treated as contested.

**Why.** pfQuest objects carry no faction (0/342 in the sample), and zone-level faction is wrong for neutral towns inside contested zones (Booty Bay).

**Rejected.** Zone faction tables only.

## ADR-11 License GPL-3.0-or-later
**Decision.** ForgeFinder is licensed GPL-3.0-or-later.

**Why.** It is compatible with every data source in the lineage (pfQuest MIT, CMaNGOS classic-db GPL-3.0, VMaNGOS GPL-2.0 if "or later") and with embedded BSD/permissive libraries. It does not constrain JB, who distributes for free.

**Rejected.** MIT: cleaner for reuse, but murkier given the GPL data lineage.

## ADR-12 Single TOC with `## Interface: 16001`
**Decision.** Ship one `ForgeFinder.toc`. Add `_Camelot.toc` only if a future Mainline build is supported.

**Why.** The packager maps 16xxx to Forever automatically. The wiki confirms the suffix options. One file is the fewest moving parts.

**Rejected.**
- `_Forever.toc`: the packager's suffix detection lists `Camelot`, not `Forever`.
- Multi-flavor from day one: no need.

## ADR-13 Auto-maintenance on GitHub Actions, tiered, beta-first for code changes
**Decision.** A daily scheduled workflow (with manual dispatch) detects changes from the `forever` branches of Gethe/wow-ui-source and Ketho/BlizzardInterfaceResources.
- Tier 1 (interface bump) publishes a release.
- Tier 2 (API change fixable in Compat) is patched by Claude Code headless, gated, and published as beta. It auto-promotes after 72 h without a `regression` issue.
- Tier 3 opens an issue and notifies, with no publish.
- Kill switch (`FF_AUTOMATION` variable, `automation/PAUSE`), a rate limit of 2 per 7 days, and automatic rollback by republishing the last good tag with a higher version.

**Why.**
- No machine to keep awake, built-in secrets and release hosting, and the detection sources are verified and on GitHub.
- Beta-first gives an unattended safety window, and JB (on the Beta channel) is the canary.

**Rejected.**
- NAS cron: secrets on disk, image upkeep, VPN egress, silent failure.
- Laptop: sleeps.
- Auto-release of AI patches straight to the release channel: CI cannot run the game.
- Detection via TACT version servers (Forever product code unverified) or wago.tools (unverified from here).

## ADR-14 Packager runs inside the watch job
**Decision.** The watch job runs `BigWigsMods/packager@v2` itself after tagging, instead of relying on a tag-triggered `release.yml`.

**Why.** Pushes made with `GITHUB_TOKEN` do not trigger other workflows. This avoids storing a PAT just to chain workflows.

**Rejected.** A PAT or GitHub App token for chaining: one more secret to rotate.

## ADR-15 Notifications via ntfy + GitHub records
**Decision.** Send a one-line ntfy push (Title/Tags/Priority/Click headers). The GitHub release or issue is the durable log.

**Why.** It is the phone push JB will actually see, one curl with no SDK, and self-hostable on the NAS later.

**Rejected.**
- Email (noisy, needs SMTP secrets).
- Discord webhook (fine alternative, kept as an option in `notify.sh`).
- Plain GitHub notifications (easily buried).

## ADR-16 Learning mode records spell-focus proximity, not object scans
**Decision.**
- Record the player's position when a recipe's `SpellFocus` requirement reports `met == true`.
- Provide `/forge mark <kind>` for manual marks.
- Tooltip-based detection is a stretch goal only.

**Why.**
- Forever obfuscates object GUIDs, and no API enumerates world objects.
- "Requirement met" is a precise, legitimate signal that the player is at a usable station.

**Rejected.**
- Tooltip scraping as the primary signal (a hovered object can be far away).
- Combat-log or GUID tricks (blocked).

## ADR-17 Exclude battlegrounds, instances and hostile camps by default
**Decision.** ETL drops non-world instances (Alterac Valley, Arathi Basin in the sample). It tags hostile camps through curation and hides `name-only` confidence stations unless the user opts in.

**Why.** The sample shows 31 battleground spawns and suspicious clusters in rural zones.

**Rejected.** Showing everything and letting the user sort it out.

**Amended 2026-11-30.** Hostile camps are no longer hidden. A forge or anvil in the open world is still a real, usable station even when hostile creatures stand near it (owner reported the Tanaris forge near Wavestrider Beach, about 65, 33, was missing). They now follow the "contested" setting and carry the contested warning. Instances and battlegrounds stay excluded; `name-only` stations stay opt-in.

## ADR-18 Profession needs: stations, trainers and supplies vendors for every profession
**Decision.** For each of the character's skill lines, `ProfessionRules.needsFor` returns a list of needs. A need is a station kind (`anvil`, `forge`, ...) from recipe spell-focus data (ADR-09), `trainer:<skillLine>` from CMaNGOS trainer data, or `vendor:<skillLine>` for supplies vendors. A vendor counts as a supplies vendor for a skill line when it sells reagents used by that profession's recipes (threshold set in ETL, for example at least 3 distinct reagents). Nearest, the quick menu, map pins and search handle stations and services through the same code path. Services UI ships with stations in M2/M3, not later.

**Why.** JB (2026-11-25): "it should work on any professions, so for leatherworker I should be able to find closest tanner or whatever they need." Classic Leatherworking, Tailoring and Enchanting have no crafting station, so a station-only addon is useless for them; their real errands are the trainer and the supplies vendor.

**Rejected.** A hand-written profession → vendor table (goes stale on Forever patches); deferring services UI until after stations (leaves most professions with an empty menu).

## ADR-19 Bundle only clearly licensed libraries; LibDataBroker/LibDBIcon at runtime
**Decision.** The package bundles LibStub (public domain), CallbackHandler-1.0 (BSD) and HereBeDragons-2.0 (BSD). LibDataBroker-1.1 and LibDBIcon-1.0 are not bundled. The minimap button registers through `LibStub("LibDBIcon-1.0", true)` only when another addon has loaded both. The TOC `AddonCompartmentFunc` entry always works without any library.

**Why.** LibDataBroker-1.1 has no license file in its repository, and its WowAce page says "All Rights Reserved", so bundling it in a GPL-3.0-or-later package is not clean. LibDBIcon requires LibDataBroker. On JB's machine 13 installed addons already load both (ENVIRONMENT.md › Libraries), so the button still appears in practice.

**Rejected.** Bundling LDB anyway (licence risk); writing our own minimap button (more code for a duplicate of what the compartment already gives).

## ADR-20 Plugin seams (proposed, not yet built)
**Decision (proposed).** The core stays the simple finder: the minimap quick menu and the right-click panel with search and quick buttons. Extras (world-map pins, world-map search, learning mode) are written so they can later ship as separate `Waystation_<Name>` addons that declare `## Dependencies: Waystation`. They would talk to the core through one public global table `Waystation` (`API_VERSION`, `RegisterPlugin`, read-only queries, menu/panel/settings/slash registries, events). Each plugin would keep its own SavedVariables. Plugins would live in this repo under `plugins/`. Full research: `docs/PLUGINS.md`.

**Why.** JB (2026-11-26): "build it in a way where you can expand upon it by downloading small plugins ... We don't have to split it up now but we can later." A plugin addon can't see the private `ns`, so it needs a public surface. A dependency-based load order needs no core knowledge of plugin names.

**Open.** Adding the `Waystation` global needs the owner's OK (CLAUDE.md allows four globals today). Until the split, pins and map-search code stay in `src/UI/` and the new modules (`PinToggles`, `MapSearchButton`, `MapSearchOverlay`) are kept self-contained so they can move as a group.

**Rejected.** A LibStub library (solves multiple embedded copies, which can't happen here). `AllowAddOnTableAccess` (exposes all of `ns`, so every internal rename breaks plugins). A message-only bus (poor for queries). LoadOnDemand modules (the core would need to know plugin names).

## ADR-21 Pin look, pin quick buttons and the world-map search
**Decision.** Pin size (8–32 px, default 14) and opacity (20–100 %, default 100 %) are profile settings. Two quick buttons, "Pins: on/off" and "Mine/All", sit in the panel footer and in the world-map search. A small anvil-and-magnifier button sits in a configurable corner of the world map and opens a spotlight-style search over the map; Enter goes to the first match. Everything is on the game's Settings → AddOns → Waystation page (6 controls), plus `/ws options`. The map button can be switched off.

**Why.** JB (2026-11-26): the map pins felt like "too much". They asked for size and opacity, quick on/off and mine/all buttons, and a world-map search in a chosen corner.

**Rejected.** A custom settings window (the Blizzard Settings API is verified on Forever and keeps us out of layout code). Map jumping on a result (not asked for; the waypoint already shows the way).

## ADR-22 Vendor reagents are search-only needs in the core
**Decision.** Every recipe reagent that some vendor sells (92 items in Forever 1.60.1) becomes a need `reagent:<itemId>`, built by the same ETL path as tools: `wago.reagentItems` → `services.json` → `Reagents.generated.lua`. They show only in search (Find…, panel, map search), never as map pins or quick-menu rows. Adds 72 sites and about 125 KB of services data.

**Why.** JB (2026-11-27): cooking Jungle Stew in Darkshire, needed Shiny Red Apples and Refreshing Spring Water, and the map search could not tell where to buy them.

**Rejected for now.** Shipping it as the first plugin (ADR-20). It rides on the core's search, sites and waypoint code with no UI of its own, so as a plugin it would need the whole public API, a second package and a second CurseForge project before 1.0 is out. The world-map pins and map search, which have their own UI and settings, are the better first plugins when the split happens.

## 2026-11-22: Name chosen
Joseph picked **Waystation** (/ws, folder Waystation). Replaces working name ForgeFinder. Scope: any profession.

## 2026-11-22: Waystation design decisions (after Opus design pass)
- **Data source:** CMaNGOS first (gameobject type 8 spell-focus objects + spawns, joined to recipe focus IDs from wago); pfQuest is the cross-check. Needs a CMaNGOS-vs-pfQuest position check before relying on it.
- **Station types are data-driven:** focusId -> data/curated/kinds.json -> generated Kinds.generated.lua. Settings: pins = {byKind = {}, onlyRelevant = true}.
- **Dungeon stations included** (e.g. BRD forges), tagged access:"instance" and pointed at the dungeon entrance.
- **Cooking:** Basic Campfire hint only, no routing to far fires.
- **Scope:** stations AND NPC services (trainers, vendors) now. Needs an NPC source in the data pipeline (new work vs. the Opus advice of reserving a field only).
- Slash: /ws main, /waystation alias; reserve subcommand words (find, pins, mark, export, check, debug, report).
