# CLAUDE.md — Waystation

Display-only WoW: Forever addon (interface 16001). Read `CONTEXT.md` first, then `PLAN.md` for design and `DECISIONS.md` for reasons. `ENVIRONMENT.md` has facts about the dev machine.

## Owner preferences (apply to all code)
- Modular: one responsibility per file, at most ~200 lines (toc_lint enforces 200 for `src/**` and `Locale/**`; `*.generated.lua` is exempt).
- Self-documenting names. No comments that restate code.
- Lua 5.1 with strict LuaLS `---@` annotations. No `any`, with one exception: the vararg of `ns.log(fmt, ...)`.
- One shared namespace table (`local addonName, ns = ...`). Each module publishes one named table on it.
- No globals except `WaystationDB`, `SLASH_WAYSTATION1/2`, `SlashCmdList.WAYSTATION` and `Waystation_OnCompartmentClick` (luacheck enforces).
- Pragmatic. No features nobody asked for.
- Never put the owner's WoW account, realm or character names in repo files. Discover WTF paths with wildcards.

## Layering (PLAN §4)
- `src/Domain/**`: pure Lua, no Blizzard globals (luacheck per-path config). Tested with busted.
- `src/Compat/**`: the only code that calls game-state APIs (`C_Map`, `C_SuperTrack`, professions, unit, addon queries). Wrap with `pcall` only at adapter boundaries.
- `src/Services/**` wires Compat to Domain. `src/Navigation/**` and `src/UI/**` depend on Services and Domain, never the reverse.
- UI may use only the widget/menu globals in `tools/api-allowlist.txt [ui-widgets]`.
- Optional addons (TomTom, AzNav, map hosts) are reached only through adapters.
- Never call protected functions, never mutate Blizzard frames or mixins, no `OnUpdate` polling.

## Third-party code
- Trailsmith: clean-room. Never read or copy its code.
- TomTom, AzNav: All Rights Reserved. Call their public surface at runtime; copy nothing.
- Bundled libraries are limited to permissive ones (LibStub, CallbackHandler, HereBeDragons). LibDataBroker/LibDBIcon are used only if another addon loads them (ADR-19).

## Commands
- Local checks (WSL): `sh scripts/check.sh` after a one-time `sh scripts/setup-wsl-tools.sh`.
- Libraries for local dev: `sh scripts/fetch-libs.sh`. Link into the game: `powershell -ExecutionPolicy Bypass -File scripts\dev-link.ps1`.
- After changing `tools/api-allowlist.txt`: `python3 -I tools/gen_required_api.py`, and regenerate `.luacheckrc` with `python3 -I tools/gen_read_globals.py <BIR clone> --sha <sha>` (clone `Ketho/BlizzardInterfaceResources` branch `forever` outside the repo).
- Python tools always run as `python3 -I`.
