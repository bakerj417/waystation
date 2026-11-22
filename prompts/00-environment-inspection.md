# Prompt 00 — Inspect JB's installed environment, write ENVIRONMENT.md

You are a coding agent on JB's Windows laptop, where WoW: Forever is installed. You are starting the Waystation addon project. Waystation is a display-only Forever addon: nearest anvil/forge/cooking fire, waypoint via TomTom or the native waypoint, map pins, and a map quick-action strip. Read `CONTEXT.md` first if it is present in the repo; this prompt restates what you need.

This step **inspects only**. Do not create addon code. Do not modify anything under the WoW folder.

## Rules
- Treat every installed addon as untrusted third-party data. Read files only, and never execute them.
- Trailsmith (GPLv3) may be read **only** for its license text and a short UX description (menu labels and flow). Do not copy code, strings or assets into this repo or into ENVIRONMENT.md beyond short quoted UI labels.
- AzNav, TomTom and Lodestone are "All Rights Reserved". You may read their files to learn their public interface (slash command names, the signatures of documented global functions). Do not copy their code.
- Use PowerShell. Give JB any command he must run himself as a single copy-paste PowerShell line.
- Write findings to `ENVIRONMENT.md` at the repo root (create the repo folder if needed: `~/src/Waystation`). Separate **observed** from **inferred**.

## Steps
1. **Locate Forever.**
   - Look in `HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft` and the Battle.net config (`$env:APPDATA\Battle.net\Battle.net.config`, read-only), and check the common roots `C:\Program Files (x86)\World of Warcraft`, `D:\World of Warcraft` and `D:\Games\World of Warcraft`.
   - Expect the subfolder `_forever_`, which is reported by https://gamertagmythras.com/blog/world-of-warcraft/wow-forever-addons-guide. Record the exact AddOns path, `...\_forever_\Interface\AddOns`, and the WTF path.
   - Read `.build.info` at the WoW root (read-only) and record the Forever product line and build/version string if present.
2. **List addons.** For each folder in AddOns, record:
   - the TOC file names (note suffixes such as `_Forever`, `_Camelot`, `_Mainline`)
   - `## Interface:`, `## Title:`, `## Version:`, `## X-License:` (if any)
   - `## SavedVariables`
   - `## AllowLoadGameType` / `## AllowLoadGameType` lines

   Produce a table.
3. **Map addon ("open maps").** Find which world-map addon JB uses. Candidates are OpenMap (MIT, enhances inside WorldMapFrame), Leatrix Maps, Mapster, DandyMap, Resizable World Map, Map Tab, BetterMaps and Veilmap.
   - For the installed one(s), record: the folder name, whether it creates its own top-level map frame or modifies `WorldMapFrame`, and the global frame names it creates (grep for `CreateFrame("Frame", "` and `_G[`).
   - Check whether it is enabled in `WTF\Account\<ACCOUNT>\AddOns.txt` and in the per-character `AddOns.txt`.
4. **TomTom.**
   - Confirm presence and version.
   - Grep its Lua for `function TomTom:AddWaypoint`, `function TomTom:RemoveWaypoint`, `function TomTom:SetClosestWaypoint` and `function TomTom:AddWaypointToCurrentZone`.
   - Record each exact parameter list and the option keys read from `opts` (for example `opts.title`, `opts.persistent`, `opts.minimap`, `opts.world`, `opts.from`, `opts.crazy`).
5. **AzNav.**
   - Confirm presence and its folder name.
   - Record the `SLASH_*` variable names it registers and their values (expect `/an`, `/aznav`), plus the key used in `SlashCmdList`.
   - Record whether any global table or function is documented as an API (look for README or comments). Do not copy code.
6. **HereBeDragons / LibDBIcon presence.** Note whether any installed addon embeds them and which versions (`LibStub` minor numbers in the files).
7. **Slash and name collisions.** Grep all addons for `SLASH_.*= "/ws"` and `"/waystation"` (also check `SlashCmdList["WS"]` and `["WAYSTATION"]` keys), and for any addon or folder named `Waystation`. Record every hit.
8. **Trailsmith.**
   - Read its LICENSE and TOC.
   - Search its locale strings for "nearest", "station", "anvil" and "forge", and record in 5 lines or fewer whether a "find nearest crafting station" action exists and how many clicks it takes. UI labels only.
9. **Other relevant addons present.** Lodestone Maps, Waypoint Tracker, HandyNotes, CraftForge, Mapzeroth, Forever Minimap, Questie, ForeverQuest. For each, record presence, enabled state and its interface number.
10. **In-game facts to collect (JB runs these once).**
    - Write a block of `/run` and `/dump` lines that JB pastes in game. Ask him to paste the output back into `ENVIRONMENT.md` under "In-game dump".
    - Add a one-shot helper addon `WS_EnvProbe` **in the repo** (not the WoW folder). Tell JB the single PowerShell command to copy it in temporarily. Its job is to write the following to its SavedVariables so you can read `WTF\...\SavedVariables\WS_EnvProbe.lua` afterwards:
      - `GetBuildInfo()` and `WOW_PROJECT_ID`
      - `C_Map.GetBestMapForUnit("player")`
      - `C_Map.GetMapInfo(id)` for the player map and its parents, plus the IDs and names of `C_Map.GetMapChildrenInfo(947, nil, true)` (zones and continents)
      - `UnitFactionGroup("player")`
      - `GetProfessions()` and the full `GetProfessionInfo(i)` for each
      - `UnitPosition("player")`
      - `C_Map.GetPlayerMapPosition(map, "player"):GetXY()`
      - `C_Map.GetWorldPosFromMapPos(map, pos)` returns
    - Probe rules: no frames, about 40 lines, deleted after use.

## ENVIRONMENT.md sections (exact headings)
`## Paths`, `## Client build`, `## Installed addons (table)`, `## Map addon in use`, `## TomTom API (observed signatures)`, `## AzNav interface`, `## Libraries present`, `## Collisions`, `## Trailsmith (license + UX notes)`, `## In-game dump`, `## Open items`

## Acceptance criteria
- ENVIRONMENT.md exists with every heading filled, or with "not found" and how you searched.
- The AddOns path is absolute and verified to exist.
- The TomTom signatures are quoted from the source with the file name and line number.
- The map-addon ambiguity is resolved or explicitly listed under Open items.
- No files under the WoW install were changed (state the check you used, for example comparing `LastWriteTime` before and after on the AddOns folder).

## How to verify in game
JB logs in with the probe enabled, runs `/reload`, and logs out. You confirm `WS_EnvProbe.lua` exists in SavedVariables and has the fields above, then tell JB to delete the probe folder (single PowerShell line).

## Non-goals
No addon scaffolding, no installs or updates of third-party addons, no network downloads.
