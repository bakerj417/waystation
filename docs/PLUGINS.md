# Waystation plugin seams — research (2026-11-26)

Sources checked: `Gethe/wow-ui-source@forever` d9c22e3 (`version.txt` 1.60.1.71139), `Ketho/BlizzardInterfaceResources@forever` e230342, `BigWigsMods/packager` 01e8631 (`release.sh`). Nothing was tested in game. Trailsmith was not read.

## Client facts (verified in source unless marked)

| Fact | Where |
|---|---|
| `C_AddOns.LoadAddOn(name) -> loaded?, reason?`, `IsAddOnLoaded -> loadedOrLoading, loaded`, `IsAddOnLoadable(name, character, demandLoaded) -> loadable, reason`, `GetAddOnMetadata(name, field)`, `DoesAddOnExist`, `GetAddOnDependencies` all exist. No un-namespaced `LoadAddOn`/`IsAddOnLoaded`/`GetAddOnMetadata` globals are listed. | `Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua`; BIR `Resources/GlobalAPI.lua` l.195-223 |
| `C_AddOns.GetAddOnLocalTable(name)` returns an addon's private `ns` table if that addon sets `## AllowAddOnTableAccess: 1`. | same doc file, l.149-152; TOC field used in `Blizzard_CombatAudioAlerts.toc` |
| TOC fields in use by Blizzard's own Forever TOCs: `Dependencies`, `RequiredDep(s)`, `OptionalDep(s)`, `LoadOnDemand`, `LoadWith` (one use), `LoadFirst`, `SavedVariables`, `SavedVariablesPerCharacter`, `LoadSavedVariablesFirst`, `Category`, `IconTexture`. | tally over all `*.toc` on the branch; `LoadWith` in `Blizzard_ProfessionsTemplates.toc` |
| Addon list groups children under a parent: `Group` "is automatically set by C++ for addons with similar names and dependencies"; an override must exactly match the parent addon name. `Category` is a free-text tree label. | `Blizzard_AddOnList/AddonList.lua` l.450-456 |
| Addon compartment reads `AddonCompartmentFunc`, `...OnEnter`, `...OnLeave`, `IconTexture`/`IconAtlas` at `PLAYER_ENTERING_WORLD`, and demand-loads a `LoadOnDemand` addon on click. | `Blizzard_Minimap/Mainline/AddonCompartment.lua` l.95-140 (Camelot file only restyles) |
| `Settings.RegisterVerticalLayoutSubcategory(parentCategory, name)`, `RegisterCanvasLayoutSubcategory`, `RegisterAddOnCategory`, `RegisterAddOnSetting`, `RegisterProxySetting`, `OpenToCategory(id)` exist; they forward to `SettingsInbound`. Subcategories are unsorted unless `category:SetShouldSortAlphabetically(true)`. | `Blizzard_Settings_Shared/Blizzard_Settings.lua` l.129-200, `Blizzard_ImplementationReadme.lua` l.213-216 |
| `Blizzard_WorldMap` has no `LoadOnDemand` line, so `LoadWith: Blizzard_WorldMap` buys nothing. | `Blizzard_WorldMap/Blizzard_WorldMap_Mainline.toc` |
| `ADDON_LOADED(addOnName, containsBindings)` is a synchronous event. | `AddOnsDocumentation.lua` l.389-397 |
| UNVERIFIED (C++ behaviour, standard on other clients): dependencies load fully, including their own `ADDON_LOADED`, before the dependent addon's first file runs; `LoadWith`/`Group` honoured for third-party addons; third-party `Settings.*` calls through `SettingsInbound` are taint-free. | needs an in-game check |

## 1. How plugins find and talk to the core

**Recommend: one global table `Waystation`, created by a new `src/Api/` layer, with an integer `Waystation.API_VERSION` and `Waystation.RegisterPlugin(spec)`.**

- Plugin TOC: `## Dependencies: Waystation`, `## X-Waystation-API: 1`, `## Group: Waystation`. The dependency gives load order, so the plugin's first file can call `Waystation.RegisterPlugin{ name = addonName, api = 1, onReady = fn }`.
- `RegisterPlugin` returns `handle` or `nil, reason` (`"core-too-old"`, `"plugin-too-old"`, `"duplicate"`). The handle carries the plugin's name for error attribution and owns its registrations. `onReady(handle)` runs at core login, or immediately if the core is already logged in (covers a demand-loaded plugin).
- Versioning: `API_VERSION` bumps on every additive change; `MIN_PLUGIN_API` bumps only on a break. Accept when `MIN_PLUGIN_API <= spec.api <= API_VERSION`. Addon version strings are for display only.
- The facade is a hand-written table of functions that forward to `ns.*`. It never exposes `ns`, `ns.db`, or module tables.
- Every plugin callback is invoked through one `safecall` in `src/Api/` (this is an adapter boundary under the CLAUDE.md `pcall` rule), so a broken plugin cannot break the quick menu or panel.
- Needs an owner decision: this adds `Waystation` to the allowed-globals list in CLAUDE.md and in `tools/gen_read_globals.py` (which generates `.luacheckrc`).

Rejected:
- LibStub-registered "library" (`LibStub("Waystation-1.0")`): LibStub solves multiple embedded copies, which cannot happen for a single addon; it only adds indirection and a second version scheme.
- `AllowAddOnTableAccess` + `C_AddOns.GetAddOnLocalTable("Waystation")`: verified to exist and needs no global, but hands plugins the whole private `ns`, so every internal rename becomes a breaking change.
- Message-only bus (CallbackHandler events as the API): fine for notifications, poor for queries with return values and typed annotations.
- Plugins as `LoadOnDemand` modules loaded by the core: core would have to know plugin names; the dependency model needs no core knowledge.

## 2. Extension points to expose now

All registrations take `(id, order, ...)`; core sections use the same registries, so core and plugins share one code path.

| Surface | Signature (on `Waystation` / handle) | Maps to today |
|---|---|---|
| Queries (read-only) | `Query.context()`, `Query.nearest(need, ctx)`, `Query.list(need, ctx, limit)`, `Query.search(text, ctx, limit)`, `Query.groups(ctx)`, `Query.relevantNeeds()`, `Query.allowedSites()` (faction-filtered), `Query.hasAny(need)`, `Query.knownSkillLines()`, `Query.hbdPosition(site)` | `ns.Finder.*`, `ns.StationIndex`, `ns.FactionPolicy.allows`, `ns.Coords.toHbd` |
| Kinds | `Kinds.get`, `Kinds.all`, `Kinds.matchAlias`, `Kinds.professionName`, `Kinds.serviceNeed` | `ns.Kinds` |
| Navigation | `Navigate.go(site, need, distance, hubName)`, `Navigate.nearest(need)`, `Navigate.label(need, site)`, `Navigate.clear()`, `Navigate.handoff(site)` | `ns.UI.Navigate`, `ns.WaypointService.clear`, the AzNav shift-click in `MapPins.lua` |
| Quick-menu sections | `Menu.addSection(id, order, build(root, ctx))` | replaces `if ns.UI.PinsMenu then` in `QuickMenu.lua` |
| Panel sections | `Panel.addSection(id, order, { attach(frame, layout), render(y, ctx) -> y })`, `Panel.refresh()` | the `PanelSearch`/`PanelQuickButtons` shape, with the two `attach` signatures unified |
| Slash subcommands | `Slash.register(word, handler, usage)` | `SlashCommands.register` (already a registry) |
| Settings subpages | `Settings.addSubcategory(name) -> category, layout` | core owns the parent category and hides the parent object; no settings panel exists yet, so build it this way first time |
| Events | `On(event, owner, fn)` / `Off(event, owner)` for `READY`, `CONTEXT_CHANGED` (zone, professions, faction), `WAYPOINT_SET(site, need)`, `WAYPOINT_CLEARED`, `PREFS_CHANGED(key)`, `DATA_CHANGED` | only `WS_DB_READY`, `WS_LOGIN`, `WS_PINS_CHANGED` exist; `Panel.lua` and `MapPins.lua` each register raw `ZONE_CHANGED*`/`SKILL_LINES_CHANGED` themselves |
| Data providers | `Data.addKinds(list)`, `Data.addSites(list)`; fires `DATA_CHANGED` | `ns.Kinds.load`, `ns.StationIndex.load`; needed by a future learning plugin. Define the signature now, implement when the first consumer exists |
| Utilities | `print(fmt, ...)`, `log(fmt, ...)`, `Util.prepareDB(raw, defaults, migrations)` | `ns.print`, `ns.log`, `SavedVariables.prepare` generalised |

Sites and kinds are returned as the live tables with a documented "do not mutate" contract; copying or proxying every site is not worth the cost.

## 3. Settings and SavedVariables

**Recommend: each plugin declares its own `SavedVariables` (e.g. `WaystationPinsDB`), prepared with `Waystation.Util.prepareDB`.**

- Reasons: the core's schema, defaults and migrations stay unaware of plugins; uninstalling a plugin leaves no orphan data in `WaystationDB`; the plugin's one global is declared in its own luacheck config.
- Shared preferences (faction filters, waypoint strategy) stay in `WaystationDB` and are read only through `Query.*`; plugins react to `PREFS_CHANGED`.
- Migration of today's `WaystationDB.profile.pins`: at split time the pins plugin calls `Waystation.Legacy.claim("pins")` once, which returns the old subtable and removes it from the core DB.
- Rejected: namespaced slot `WaystationDB.plugins[name]` — one fewer global, but couples core migrations to plugin data and keeps stale settings forever.

## 4. Load order, LoadOnDemand, missing or mismatched plugins

- Plugins are normal (not `LoadOnDemand`) addons with `Dependencies: Waystation`. Pins must exist at login anyway, and the world map is not demand-loaded in Forever, so there is no trigger worth using.
- The core never names a plugin. A missing plugin is simply an empty registry: no menu section, no slash word, no settings page. No "get the plugin" prompts.
- Mismatch: `RegisterPlugin` refuses, and the core prints one chat line at login naming the plugin and which side to update. The plugin must stop initialising when it gets `nil`.
- A plugin enabled without the core never loads (dependency missing), so plugins need no guard beyond the `RegisterPlugin` result.
- Core registries must accept registration both before and after login, and re-render open UI on late registration.
- `Compat.Api` uses the first return of `C_AddOns.IsAddOnLoaded` (`loadedOrLoading`); any "is plugin ready" check should use the second (`loaded`).

## 5. Repo structure

**Recommend: one repo, core stays at the root, plugins under `plugins/Waystation_<Name>/` each with its own TOC, locale, `src/` and tests; lockstep version tags.**

- Reasons: one luacheck/LuaLS/api-allowlist/toc_lint setup, plugin types check against the real API annotations, and an API change plus its plugin updates land in one commit. Separate repos only pay off when third parties write plugins.
- Packaging: one packager run per addon, selected with `-m` (verified option) pointing at a per-plugin pkgmeta that sets `package-as: Waystation_<Name>`, ignores everything else and uses `move-folders`; `-p`/`-a` set the CurseForge and Wago IDs. `-t <subdir>` does not work because the packager requires `.git` in `topdir` (`release.sh` l.432-438). The exact pkgmeta has not been dry-run — unverified.
- Core `.pkgmeta` adds `plugins` to `ignore`.
- CI: matrix over `[core, each plugin]` for the package dry-run; `toc_lint` takes the TOC path already, so run it per TOC; the load test loads the core TOC then each plugin TOC with a separate fake `ns`.
- `scripts/dev-link.ps1` links each plugin folder into `Interface\AddOns`.

## 6. Migration list

Core (stays): `Core/*`, `Compat/*`, `Domain/*` except `PinRules.lua`, `Services/*`, `Navigation/*`, `UI/StatusLine`, `Navigate`, `QuickMenu`, `Panel`, `PanelRow`, `PanelSearch`, `PanelQuickButtons`, `MinimapButton`, `Compartment`, `SlashCommands`, `Locale/enUS.lua`, `enUS_Travel.lua`.

Becomes `Waystation_Pins`: `UI/MapPins.lua`, `PinFrame.lua`, `PinTooltip.lua`, `PinsMenu.lua`, `PinsCommand.lua`, `Domain/PinRules.lua`, `Locale/enUS_Pins.lua`, `tests/pins_spec.lua`, plus the HereBeDragons-Pins embed.

Future plugins, built in the plugin shape from day one: world-map strip / spotlight search (PLAN §8.3, not yet written), learning mode and export (M5).

Changes to make now:
1. Add `src/Api/` (facade, plugin registry, `safecall`) publishing `ns.Api`; assign `Waystation = ns.Api` in one file.
2. Turn the quick menu and panel into section registries; register the core's own sections through them; delete the `ns.UI.PinsMenu` check in `QuickMenu.lua`.
3. Add the missing events: `PlayerContext` fires `CONTEXT_CHANGED`; `WaypointService`/`Navigate` fire `WAYPOINT_SET`/`WAYPOINT_CLEARED`; preference writes fire `PREFS_CHANGED`. `Panel` and pins subscribe to these instead of raw game events.
4. Move the pins files to `src/Extras/Pins/` and rewrite them to use only `ns.Api` (no `ns.db`, `ns.Finder`, `ns.StationIndex`, `ns.FactionPolicy`, `ns.Coords`, `ns.AzNavAdapter`, `ns.UI.SlashCommands`). Add a check in `scripts/check.sh` that fails on any other `ns.` access under `src/Extras/**`.
5. Give pins its settings through a store handle (backed by `WaystationDB.profile.pins` for now) and move the `pins` and `strip` defaults out of the central `SavedVariables.defaults()`.
6. Build the settings panel (M5) with core as parent category and every page added through `Settings.addSubcategory`.
7. At split time the work is then: move `src/Extras/Pins` to `plugins/Waystation_Pins/`, replace `ns.Api` with `Waystation`, add the TOC and pkgmeta, switch the store to `WaystationPinsDB` with `Legacy.claim("pins")`.

## Note: working tree changed during this research

I edited nothing in the repo, but uncommitted changes appeared while I worked (someone else is editing): a new `src/UI/PinToggles.lua`, new `pins.size`/`pins.alpha` and a `mapSearch` block in `SavedVariables.defaults()`, and edits to `MapPins`, `PinFrame`, `PinRules`, `Navigate`, `Panel`, `PanelSearch`. They fit the plan above:
- `PinToggles.lua` (pin buttons inside the core panel, calling `ns.UI.MapPins` directly) belongs to the pins plugin and should be attached through `Panel.addSection`, not a direct call from `Panel.lua`.
- The `mapSearch` settings belong to the future world-map search plugin, not the core defaults table.
