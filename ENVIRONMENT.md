# ENVIRONMENT — JB's laptop (written by prompt 00, 2026-11-25)

Every fact is tagged **[observed]** (read directly from a file or registry) or **[inferred]** (a conclusion from observed facts). Installed third-party addons were read as data only and never executed. No code from them is reproduced here.

## Paths
| Item | Value | Tag |
|---|---|---|
| WoW root | `C:\Program Files (x86)\World of Warcraft` | [observed] exists. Contains `_classic_`, `_forever_`, `_retail_` |
| Forever client folder | `C:\Program Files (x86)\World of Warcraft\_forever_` | [observed] exists, `.flavor.info` = `wowf` |
| **AddOns path** | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns` | [observed] exists (verified with `Test-Path`), 98 addon folders |
| WTF path | `C:\Program Files (x86)\World of Warcraft\_forever_\WTF` | [observed] |
| Account folder | `...\_forever_\WTF\Account\<ACCOUNT>` | [observed] one account folder (name redacted). Code must never hard-code it; tools discover it by listing `WTF\Account\*` |
| Account SavedVariables | `...\_forever_\WTF\Account\<ACCOUNT>\SavedVariables` | [observed]. The probe's file would be `WS_EnvProbe.lua` here |
| Realm folder | `...\WTF\Account\<ACCOUNT>\<REALM>` | [observed] one realm folder (redacted) |
| Character folders | `<REALM>\<CHARACTER>`, two of them (redacted), each with `AddOns.txt` | [observed] |
| Account-level `AddOns.txt` | not present | [observed] |
| AddOns folder ACL | `BUILTIN\Users: FullControl` | [observed] so copying a folder in needs no elevation [inferred] |

How searched: registry key `HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft` **does not exist** (only `...\Battle.net` exists). `$env:APPDATA\Battle.net\Battle.net.config` has `"DefaultInstallPath": "C:/Program Files (x86)"` and product entries `wow`, `wow_classic`, `wowf`. `C:\Program Files (x86)\World of Warcraft` exists. `D:\World of Warcraft` and `D:\Games\World of Warcraft` do not.

## Client build
- [observed] `.build.info` at the WoW root has two active rows: `Product=wow`, `Version=12.1.5.70961` and **`Product=wowf`, `Version=1.60.1.71139`**, branch `us`, tags `Windows x86_64 US enUS`.
- [observed] `_forever_\.flavor.info`: `wowf`. `.build.info` and `Wow.exe` were last written 2026-11-25 16:04 (patched today).
- [inferred] The installed build 71139 is newer than the `forever` branch build recorded in CONTEXT.md (`1.60.1.71037`). The interface number is still `16001` (every Forever TOC installed uses it).
- [observed] The Forever game-type token in TOC load directives is **`camelot`** (for example WhatsTraining and DialogueUI use `[AllowLoadGameType camelot]`; DBM-Party-Forever uses `## ExcludeLoadGameType: standard, classic`).
- [observed] In game: `GetBuildInfo()` = `1.60.1`, `71139`, `Nov 24 2026`, `16001`; `WOW_PROJECT_ID = WOW_PROJECT_CAMELOT = 18`. See **In-game dump**.

## Installed addons (table)
[observed] from each TOC. "C1" and "C2" = the two characters on this machine (names redacted); E = enabled, D = disabled, — = not listed in that character's `AddOns.txt`. Families are collapsed where the sub-addons share the same header values.

| Folder | TOC file(s) | Interface | Title | Version | X-License | SavedVariables / PerCharacter | Load-type lines | C1 | C2 |
|---|---|---|---|---|---|---|---|---|---|
| !BugGrabber | !BugGrabber.toc | 11508…16001…120107 | BugGrabber | v12.1.1 | All Rights Reserved | BugGrabberDB | — | E | E |
| Attune | Attune.toc | 16001, 120100, 120105, 120107 | Attune | 16001-44 | — | Attune_DB / AttuneLastViewed, TreeExpandStatus | — | E | E |
| Auctionator | Auctionator.toc | 120100, 120105, 16001, 50504, 38000, 20506, 11508, 11509 | Auctionator | 351 | — | AUCTIONATOR_* (8) / AUCTIONATOR_CHARACTER_CONFIG | 19 inline file-level `[AllowLoadGameType …]` | E | E |
| AuctionDB | AuctionDB.toc | 16001, 120105 | Auction House DataBase (AHDB) | v2.8.1 | — | AuctionDBForeverSaved | — | E | — |
| Baganator | Baganator.toc | 120100, 120105, 16001, 50504, 38001, 20506, 11509 | Baganator | 868 | — | BAGANATOR_CONFIG, BAGANATOR_DATA / BAGANATOR_CURRENT_PROFILE | `## ExcludeLoadGameType: wowhack` | E | E |
| BetterFishing | BetterFishing.toc | 11509, 16001, 20506, 38002, 50504, 120100, 120105 | Better Fishing | 66 | — | BetterFishingDB | — | E | — |
| BugSack | BugSack.toc | 11508…16001…120107 | BugSack | v12.1.9 | All Rights Reserved (fork on GitHub allowed) | BugSackDB, BugSackLDBIconDB | 2 inline | E | E |
| DBM-Core / DBM-GUI / DBM-StatusBarTimers / DBM-VPVEM | one `.toc` each | 11509, 16001, 20506, 30405, 38002, 40402, 50504, 120105, 120107 | DBM Core / Options GUI / Status Bar Timers / Voicepack VEM | 12.1.24 (VPVEM a8e9f0e) | — | DBM_AllSavedOptions, DBM_MinimapIcon, … / DBM_UsedProfile, … | inline only | E | E |
| DBM-Party-Forever | DBM-Party-Forever.toc | 16001 | Dungeons (Forever) | r273 | — | DBMPartyForever_AllSavedVars / …_SavedStats | `## ExcludeLoadGameType: standard, classic` | E | E |
| DBM-Party-Vanilla | DBM-Party-Vanilla.toc | 11509, 16001, … 120107 | Dungeons (Vanilla) | — | — | DBMPartyVanilla_* | inline only | E | E |
| DBM-* (Brawlers, Challenges, Delves-*, Lairs-*, Midnight, Party-BC/BfA/Cata/DF/Legion/Midnight/MoP/SL/WW/WoD/WotLK, Raids-Midnight, WorldEvents) — 19 folders | one `.toc` each | retail and/or other Classic lines, **no 16001** | DBM mods | r273 / 12.1.24 | — | DBM<Module>_AllSavedVars / _SavedStats | `## AllowLoadGameType: standard` (or `mists, standard`, etc.) | — | — |
| Decursive | Decursive.toc | 16001 | Decursive -Ace3- | 2.9.0-RC4 | GNU GPL V3 | DecursiveDB | — | E | D |
| DialogueUI | DialogueUI.toc | 120107, 120105, 50504, 20506, 11509, 16001 | Dialogue UI | 1.0.7 c | — | DialogueUI_DB, DialogueUI_Saves | `## X-GameType: Camelot [AllowLoadGameType camelot]` etc. | E | E |
| EasyFind + 11 `EasyFind_*` modules | one `.toc` each | 50504, 11509, 16001, 20506, 120105, 120100, 120007, 120001, 120000 | EasyFind [module] | 5.5.0 | — | EasyFindDB / EasyFindCharDB (core only) | 26 inline in core | E (core + 10 modules) | — |
| FontMagic | FontMagic.toc | 66 values incl. 16001 | FontMagic | 4.4.10 | — | FontMagicDB / FontMagicPCDB | — | E | E |
| ForeverDungeonJournal | ForeverDungeonJournal.toc | 16001 | DungeonJournal | 2.1.3 | — | ForeverDungeonJournalDB / …CharacterDB | — | E | E |
| ForeverLevelingBiS | ForeverLevelingBiS.toc | 16001 | Forever Leveling BiS | v1.4.5 | All Rights Reserved | ForeverLevelingBiSDB / ForeverLevelingBiSChar | — | — | — |
| GearQuestForever + 11 `GearQuestForever_*` modules | one `.toc` each | 16001 | GearQuest Forever [module] | 1.3.3 | — | GearQuestForeverDB / GearQuestForeverCharDB (core only) | — | E (core + 10) | E core + HUNTER; 8 class modules D |
| GnomeLevelUp | GnomeLevelUp.toc | 16001, 120007, 120105, 120100 | GnomeLevelUp | 1.6.6a | — | GnomeLevelUpDB, …ProfilesDB, …HistoryDB / …CharacterDB | — | D | D |
| LayerSwap | LayerSwap.toc | 11509, 16001, 20506 | LayerSwap | 1.14.45 | — | LayerSwapDB | — | — | — |
| **Leatrix_Maps** | Leatrix_Maps.toc | 16001 | Leatrix Maps | 1.60.36 | — | LeaMapsDB | — | **E** | **E** |
| Leatrix_Plus | Leatrix_Plus.toc | 16001 | Leatrix Plus | 1.60.37 | — | LeaPlusDB | — | E | E |
| NodeSight | NodeSight.toc | 16001 | NodeSight | 3.2.3 | — | NodeSightDB / NodeSightCharDB | — | E | E |
| **OpenMap** | OpenMap.toc | 16001 | OpenMap | v0.8.13 | MIT (code); map art is Blizzard's | OpenMapDB / OpenMapCharDB | — | **E** | **E** |
| **Questie** | Questie.toc (00000 stub), **Questie_Forever.toc**, Questie_Mists.toc, Questie_TBC.toc, Questie_Vanilla.toc, Questie_Wrath.toc | Forever TOC: 16001 | Questie v12.12.0 | 12.12.0 | — | QuestieConfig, QuestieProfilerEnabled / QuestieConfigCharacter | — | E | E |
| QuestieDB | QuestieDB_Forever.toc | 16001 | QuestieDB | 1.1.4 | — | — | — | E | E |
| QuestieTrace | QuestieTrace-Classic.toc, QuestieTrace-Forever.toc | Forever: 16001 | QuestieTrace | 1.13.2 | — | QuestieTrace, QuestieTraceDumps / QuestieTraceCharacter | — | E | E |
| Spoken | Spoken.toc, Spoken_TBC.toc, Spoken_Vanilla.toc | 16001 / 20506 / 11509 | Spoken | 3.12.0 | — | SpokenSettings | — | E | E |
| Spoken_* and Spoken*Audio (13 folders) | one or more `.toc` | include 16001 | Spoken modules | 2.1.2–3.12.0 | MIT code / CC BY-SA 4.0 text on some | various Spoken*Settings | — | E | E |
| Syndicator | Syndicator.toc | 120100, 120105, 16001, 50504, 38001, 20506, 11509 | Syndicator | 293 | — | SYNDICATOR_CONFIG, SYNDICATOR_DATA, SYNDICATOR_SUMMARIES | `## ExcludeLoadGameType: wowhack` | E | E |
| TalentsForeverBook | TalentsForeverBook.toc | 16001 | Talents Forever | 0.38.31.20261122 | — | TalentsForeverBookDB | — | E | E |
| **TomTom** | TomTom.toc | 120105, 120007, 120100, 11509, 16001, 20506, 38002, 40402, 50504 | TomTom | **v4.4.1-release** | `## License: All Rights Reserved` | TomTomDB, TomTomWaypointsM | — | **E** | **E** |
| **Trailsmith** | Trailsmith.toc | 16001, 11508, 11509 | TrailSmith | 1.6.14 | GPL-3.0 (with additional terms, see NOTICE.txt) | GatherTrailDB, ForagerOreDB | — | **D** | — |
| WhatsTraining | WhatsTraining.toc | 20506, 16001, 11509 | What's Training? | 11.4.9 | — | WT_* (camelot variant includes `WT_WaypointProvider`) | SavedVariables/OptionalDeps lines carry `[AllowLoadGameType camelot][ExcludeLoadGameType classic]` | E | E |
| WhisperMessenger | WhisperMessenger.toc, `_Camelot`, `_Cata`, `_Mainline`, `_Mists`, `_TBC`, `_Vanilla`, `_Wrath` | `_Camelot`: 16001 | Whisper Messenger | v2.1.9 | — | WhisperMessengerDB / WhisperMessengerCharacterDB | — | E | E |

**Other relevant addons (step 9)**, searched by folder name and in both `AddOns.txt` files:
| Addon | Present | Enabled | Interface |
|---|---|---|---|
| Lodestone Maps | no | — | — |
| Waypoint Tracker | no | — | — |
| HandyNotes | no | — | — |
| CraftForge | no | — | — |
| Mapzeroth | no | — | — |
| Forever Minimap | no | — | — |
| ForeverQuest | no | — | — |
| Questie | **yes** (v12.12.0, `Questie_Forever.toc`) | E / E | 16001 |
| Also relevant: WhatsTraining (has a `WT_WaypointProvider` setting, OptionalDeps TomTom), NodeSight (gathering nodes), EasyFind (search UI) | yes | E / E (EasyFind: C1 only) | 16001 |

Observed TOC suffixes in use: `_Forever` (Questie, QuestieDB), `-Forever` (QuestieTrace, hyphen), `_Camelot` (WhisperMessenger), `_Mainline`, plus the Classic flavours. No installed TOC uses a `## AllowLoad:` header.

## Map addon in use
- [observed] **Two** world-map addons are installed and **both enabled** on both characters: **OpenMap v0.8.13** and **Leatrix_Maps 1.60.36**. None of Mapster, DandyMap, Resizable World Map, Map Tab, BetterMaps or Veilmap is installed.
- **OpenMap** (MIT, so its source may be read freely):
  - [observed] It works **inside `WorldMapFrame`**: `Map\WorldMap.lua:1444` takes `_G.WorldMapFrame` as its host map and `:1445` its `ScrollContainer`. Out of combat it draws its stitched art on Blizzard's canvas. In combat it moves its art and icons onto its own view frame parented to the ScrollContainer (`Map\OwnView.lua` header comment) and re-hosts **HereBeDragons icons** from other addons on that view at their world point.
  - [observed] Named global frames it creates: `OpenMapBench`, `OpenMapDungeonView`, `OpenMapDungeonChooser`, `OpenMapMinimapButton` (on `Minimap`), `OpenMapNews`, `OpenMapNoteEditor`, `OpenMapNotesExport`, `OpenMapMenu` (on the map), `OpenMapPinsCode`, `OpenMapPinEditor`, `OpenMapPins` (on the map), `OpenMapReport`. No top-level replacement map frame.
  - [observed] Public global API `OpenMapAPI` (`API.lua`, `major = 1, version = 4`), documented as read-only plus "add your own": `IsStitched`, `WorldFromMap`, `MapFromWorld`, `CanvasFromWorldPos`, `ArtTopLevel`, `MapAt`, `CursorPosition`, `GetView`, `ShowWorld`, `RegisterMenuToggle(owner, spec)`, `RegisterDungeonSection`, `RegisterTownsfolkProvider(owner, provider)`; CallbackHandler events `OpenMap_StitchedChanged`, `OpenMap_ViewChanged`, `OpenMap_DungeonMapShown`, `OpenMap_DungeonMapHidden`.
  - [observed] Slash `/openmap`, `/omap` (`Init.lua:106`). TOC registers `AddonCompartmentFunc: OpenMap_OnAddonCompartmentClick`. `OptionalDeps` lists Leatrix_Maps, Mapster, Magnify and others.
- **Leatrix_Maps**: [observed] modifies `WorldMapFrame` directly (203 references in its Lua), creates only tooltips by name (`LeaMapsDungeonTooltip`, `LeaMapsPOITooltip`, `LeaMapsDiscoveryTooltip`) plus an embedded LibDBIcon. No top-level map frame.
- [inferred] For Waystation the host is `WorldMapFrame` in every case. Pins through HereBeDragons-Pins survive OpenMap's stitched and combat views. The quick-action strip should parent to `WorldMapFrame` (or its ScrollContainer's parent), and `OpenMapAPI.RegisterMenuToggle` is a possible clean integration point.
- Open: whether JB actually uses OpenMap's stitched view and Leatrix_Maps together (CONTEXT says OpenMap asks users to disable Leatrix Maps). See **Open items**.

## TomTom API (observed signatures)
[observed] TomTom **v4.4.1-release** (`TomTom.toc`, "All Rights Reserved"), one TOC for all flavours including 16001. Only signatures and option names are recorded below; no code is copied.

| Method | File:line | Signature |
|---|---|---|
| AddWaypoint | `core\waypoints.lua:415` | `function TomTom:AddWaypoint(m, x, y, opts)` — `m` uiMapID, `x, y` in 0–1 (comment at `:451` "already 0-1 instead of 0-100"). Returns the `uid` table; returns the existing uid if a waypoint with the same map/x/y/title exists (`:434–438`) |
| RemoveWaypoint | `core\waypoints.lua:317` | `function TomTom:RemoveWaypoint(uid)` — no-op on nil, errors if `uid` is not a table |
| SetClosestWaypoint | `core\waypoints.lua:555` | `function TomTom:SetClosestWaypoint(verbose)` — sets the arrow to `GetClosestWaypoint()`; searches the current zone, or the continent if the user option `arrow.closestusecontinent` is on |
| AddWaypointToCurrentZone | `core\waypoints.lua:339` | `function TomTom:AddWaypointToCurrentZone(x, y, desc)` — **x, y in 0–100** (divides by 100), sets `title = desc` |
| Related | `:96` `ClearWaypoint(uid)`, `:151` `ClearAllWaypoints()`, `:481` `IsValidWaypoint(waypoint)`, `:503` `WaypointExists(m, x, y, desc)`, `:512` `SetCustomWaypoint(m, x, y, opts)` (forces `persistent = false`), `:517` `GetClosestWaypoint()`; `modules\crazy_arrow\crazy_arrow.lua:275` `SetCrazyArrow(uid, dist, title)` | |

`opts` keys read by `AddWaypoint` / `DefaultCallbacks` (`waypoints.lua:381–474`):
- `title` (also part of the dedupe key), `persistent` (default: profile `persistence.savewaypoints`), `minimap` (default `true`), `world` (default `true`), `crazy` (default: profile `arrow.autoqueue`), `cleardistance`, `arrivaldistance` (defaults from profile), `callbacks` (default `TomTom:DefaultCallbacks(opts)`), `from` (falls back to `source`, then `"?"`), `silent` (suppresses the chat announcement). Every other key in `opts` is copied onto the uid.

Callbacks (`core\callbacks.lua:7–25`, documented as public): `TomTom.RegisterCallback(owner, event, fn)` / `TomTom.UnregisterCallback(owner, event)` with events `WaypointAdded(uid)`, `WaypointRemoved(uid)`, `WaypointsReloaded()`, `ArrowTargetChanged(uid)`, `ArrowThemeChanged(themeKey)`, `ArrowVisibilityChanged(shown)`, `ArrowSettingsApplied(shown)`.

Slash commands: `/tomtom`, `/way` `/tway` `/tomtomway`, `/cway` `/closestway`, `/wayb` `/wayback`, `/ttpaste` `/tomtompaste` `/ttp`. TomTom ships a `README.md`.

[inferred] Waystation's adapter should call `AddWaypoint(uiMapID, x01, y01, {title=…, from="Waystation", persistent=false, crazy=true, silent=true})`, keep the returned uid, and `RemoveWaypoint(uid)` before setting the next one. `SetClosestWaypoint` is not needed.

## AzNav interface
- [observed] **Not installed.** No AddOns folder matching `az` / `AzNav`, no `AzNav` line in either character's `AddOns.txt`, no AzNav SavedVariables file.
- Consequently no `SLASH_*` names, `SlashCmdList` key or documented API could be read. CONTEXT.md's `/an to <destination>` (from CurseForge) stays unverified locally.
- [inferred] The AzNav adapter must detect it at runtime (`C_AddOns.IsAddOnLoaded`, and `SlashCmdList` / `hash_SlashCmdList["/AN"]`), and it will be inactive on JB's machine for now.

## Libraries present
[observed] Versions from the `MINOR` values in the files.

| Library | Embedded by (minor) |
|---|---|
| HereBeDragons-2.0 | **TomTom (35)** — upstream LibStub copy. Questie also carries a copy, but its header says it is "a Questie module instead of a LibStub library … Other addons should embed upstream HereBeDragons", so it is **not** registered in LibStub |
| HereBeDragons-Pins-2.0 | **TomTom (17)**; Questie's is again a private module |
| HereBeDragons-Migrate | TomTom (2) |
| LibDBIcon-1.0 | 57: BugSack, DBM-Core, Decursive, NodeSight, WhatsTraining · 56: Attune, GnomeLevelUp, LayerSwap, Leatrix_Maps, Leatrix_Plus, Questie · 55: TomTom · 45: Spoken |
| LibDataBroker-1.1 | 4 in every copy (Attune, BugSack, DBM-Core, Decursive, GnomeLevelUp, LayerSwap, Leatrix_Maps, Leatrix_Plus, NodeSight, Questie, Spoken, TomTom, WhatsTraining) |
| CallbackHandler-1.0 | 8 in every copy (OpenMap, TomTom, Questie and most of the above) |
| LibStub | present in many addons |

[inferred] At runtime the highest LibDBIcon (57) wins. Without TomTom there would be no LibStub HereBeDragons on this machine, so Waystation must embed its own HBD as planned and not rely on TomTom's.

## Collisions
How searched: regex over every `.lua` under AddOns for `SLASH_\w+ = "/ws"`, `"/waystation"`, `'/ws'`, `"/ws <args>"`, `SlashCmdList["WS"]`, `SlashCmdList["WAYSTATION"]`, `SlashCmdList.WS`, `SlashCmdList.WAYSTATION` (case-insensitive); folder names matching `waystation`; and the word `Waystation`.
- [observed] **No** `/ws` or `/waystation` slash registration and no `WS` / `WAYSTATION` `SlashCmdList` key.
- [observed] **No** folder named `Waystation`.
- [observed] The word "Waystation" occurs only as game text: Questie zone names (`lookupZonesCorrections.lua:80` "Death's Watch Waystation", `:1023` "The Burlap Waystation") and quest text in Spoken data files. Not a code collision, but name search should not confuse these zone names with the addon.
- The probe uses `/wsprobe` and `SlashCmdList.WSENVPROBE`; neither collides.

## Trailsmith (license + UX notes)
- [observed] License: `LICENSE` is the GNU GPL v3 full text. `NOTICE.txt` says: Copyright (C) 2026 **cleytoncl3** (the TOC `## Author:` is also cleytoncl3; CONTEXT.md says "alpinotv"). GPL v3 with section 7 additional terms: keep the copyright line and NOTICE and credit "Based on Trailsmith by cleytoncl3"; mark modified versions; no right to the names "Trailsmith", "GatherTrail", "GatherTrailData", "MVAT". It also states the author does **not** consent to use of its code, data or docs to train or evaluate AI models or to build datasets. Bundled data: GatherMate2_Data (GPL-2.0+) and RecipeData generated from wago.tools and cmangos classic-db (GPL-3.0).
- [observed] TOC: Interface `16001, 11508, 11509`, v1.6.14, SavedVariables `GatherTrailDB, ForagerOreDB`. Disabled for C1, not listed for C2.
- UX (labels only):
  - [observed] A nearest-station action **exists**: button label "Find nearest %s" (e.g. "Find nearest Anvil"), result "Nearest %s: %s (%.1f, %.1f). The mark disappears when you arrive.", fallback "No known crafting station here" and "Its place is not known yet: craft once next to one and TrailSmith remembers it." Station names include "Anvil", "Forge", "Master Forge", "Cooking fire".
  - [inferred] The button is drawn on a recipe row/detail in its profession planner (`row.go2`, `d.station`), so it takes about 2–3 clicks (open the planner, pick a recipe, click "Find nearest …"). It is recipe-driven, not a one-click "nearest anvil" from the minimap, and it learns station positions from crafting.

## In-game dump
**Status: done 2026-11-25 17:06** with the probe (`tools\WS_EnvProbe\`, 49 lines, no frames, read-only). Captured with `/wsprobe` on one Alliance character standing in northern Stranglethorn Vale (not at an anvil). `ok = true`, no Lua errors. Character name redacted. The `/dump` lines were not needed.

**Build and project** [observed]
- `GetBuildInfo()` = `"1.60.1", "71139", "Nov 24 2026", 16001` (plus two empty strings).
- `WOW_PROJECT_ID = 18`, `WOW_PROJECT_CAMELOT = 18`.
- `UnitFactionGroup("player")` = `"Alliance", "Alliance"`.

**Position and coordinate axes** [observed]
| Call | Result |
|---|---|
| `C_Map.GetBestMapForUnit("player")` | `1434` (Stranglethorn Vale) |
| Map chain (`GetMapInfo` → parent) | 1434 Stranglethorn Vale (type 3) → 1415 Eastern Kingdoms (type 2) → 947 Azeroth (type 1) → 0 |
| `C_Map.GetPlayerMapPosition(1434, "player"):GetXY()` | `0.36146, 0.18561` |
| `UnitPosition("player")` | `-11958.400, -85.700, 0, 0` (y-first naming in Blizzard docs; 4th = instanceID 0) |
| `C_Map.GetWorldPosFromMapPos(1434, pos)` | continent `0`, vector `(-11958.367, -85.726)` |

- [observed] `UnitPosition` values 1 and 2 equal the `GetWorldPosFromMapPos` vector `(x, y)` in the same order, to within 0.04 yd. Continent ID 0 equals instance ID 0.
- [inferred] This confirms CONTEXT.md's convention `wx, wy` = C_Map world vector `(x, y)` = `UnitPosition` values 1, 2. A large negative first value in Stranglethorn (south of Elwynn) matches server `position_x` running north-positive, so `wx = position_x` holds. The final check against one spawn row from the station data is left to prompt 02.

**uiMapIDs** [observed] from `C_Map.GetMapChildrenInfo(947, nil, true)`. They are **the same as Classic Era**: 1414 Kalimdor, 1415 Eastern Kingdoms, 1453 Stormwind City, 1455 Ironforge, 1454 Orgrimmar, 1456 Thunder Bluff, 1457 Darnassus, 1458 Undercity, 1426 Dun Morogh, 1429 Elwynn Forest, 1411–1452 the Classic zones, battlegrounds 1459 Alterac Valley, 1460 Warsong Gulch, 1461 Arathi Basin.
New Forever maps not in Classic Era:
| uiMapID | Name | mapType | Parent |
|---|---|---|---|
| 2482 | Mount Hyjal | 3 (zone) | 1414 Kalimdor |
| 2524 | Darkspear Islands | 6 (orphan) | 1414 Kalimdor |
| 2652 | Shen'dralas | 3 | 1414 Kalimdor |
| 2548 | Riverglades | 3 | 1415 Eastern Kingdoms |
| 2521 | Zephras Isle | 3 | **947 Azeroth** (not under a continent) |

[inferred] The world-coordinate storage still stands, but the uiMapID "risk" in CONTEXT.md is gone for Classic zones. The five new maps need instance IDs from data (Zephras Isle may be its own instance).

**Professions** [observed] `GetProfessions()` returned 7 values: `7, 8, 5, 9, 6, nil, nil`, matching CONTEXT.md's order prof1, prof2, firstAid, fishing, cooking (the two trailing nils are unused slots). `GetProfessionInfo` fields: name, texture, rank, maxRank, numSpells, spellOffset, skillLine, rankModifier, specializationIndex, specializationOffset, skillLineName.
| Index | Name | Rank / max | skillLine | numSpells | specializationIndex |
|---|---|---|---|---|---|
| 7 | Mining | 186 / 225 | 186 | 2 | -1 |
| 8 | Engineering | 228 / 300 | 202 | 2 | 0 |
| 5 | First Aid | 215 / 225 | 129 | 1 | -1 |
| 9 | Fishing | 23 / 75 | 356 | 2 | -1 |
| 6 | Cooking | 199 / 225 | 185 | 1 | -1 |

- [observed] This character has **Mining + Engineering** (plus First Aid, Fishing, Cooking). JB confirmed these are his professions; CONTEXT.md previously said Blacksmithing and has been corrected. Whether any Engineering recipe needs a station (anvil/forge) is still unverified (PLAN Q7); Classic Engineering mostly needs tools (Arclight Spanner, Blacksmith Hammer), which are not stations.
- [inferred] Professions come back as Classic skill-line IDs (186, 202, 129, 356, 185), so the "any profession" data model can key on `skillLine`. Waystation must accept `nil` entries in the `GetProfessions()` returns.

Probe removal: the addon folder `...\Interface\AddOns\WS_EnvProbe` is deleted after this step. The client rewrites `WTF\Account\<ACCOUNT>\SavedVariables\WS_EnvProbe.lua` once on logout; it is harmless and can be deleted after the game is closed.

## Open items
1. **Map addons:** OpenMap and Leatrix_Maps are both enabled. Confirm which one JB actually uses for the world map, whether OpenMap's stitched mode is on (`OpenMapAPI.IsStitched()`), and whether the two conflict. Waystation design targets `WorldMapFrame` + HBD-Pins either way.
2. **AzNav not installed.** The cross-continent hand-off (DECISIONS #6) cannot be verified here. Keep the adapter optional; re-run step 5 if JB installs it.
3. **Professions:** resolved. JB is Engineering + Mining; Waystation must serve any profession with whatever it needs (station, trainer or supplies vendor), see DECISIONS ADR-18. Still to do in prompt 02: check the axis convention against one known anvil spawn.
4. TomTom installed version is **v4.4.1**, not the v4.3.13 in CONTEXT.md. Signatures recorded above are from 4.4.1.
5. Installed client build is **1.60.1.71139**, newer than the `forever` UI-source snapshot (71037) in CONTEXT.md. Check whether the UI source branch has caught up before relying on API diffs.
6. Trailsmith author is **cleytoncl3** per its NOTICE/TOC, not "alpinotv"; its NOTICE also carries an AI-training non-consent statement. Update CONTEXT.md.
7. Questie's HereBeDragons is private (not in LibStub), so TomTom is the only LibStub HBD provider today. Waystation must embed its own.
8. Account, realm and character names are redacted here on purpose. Nothing in Waystation may depend on them; anything that needs a WTF path discovers it with a wildcard.
9. Camping Anvil / Master Forge item IDs and whether they satisfy "Requires Anvil" (PLAN Q6) need an in-game test; not covered by this step.

## WoW folder unchanged (check used)
Before any read, every file and folder under `_forever_\Interface\AddOns` and `_forever_\WTF` was snapshotted (full path, length, `LastWriteTimeUtc` ticks; 36,542 entries). After the inspection the same snapshot was taken and compared with `Compare-Object`: **0 differences**. The probe was written only to the repo (`tools\WS_EnvProbe`). Afterwards, with JB's approval, the probe folder was copied into AddOns for the in-game step and then deleted again. The only lasting change is the probe's own SavedVariables file.
