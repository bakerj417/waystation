# tools

- `etl/` — station, service and site data pipeline (see `etl/README.md`). Entry point: `python3 -I tools/etl/run.py ~/ws-sources`.
- `toc_lint.py` — TOC and file-size lint (CI).
- `gen_read_globals.py` — regenerates `.luacheckrc` from BlizzardInterfaceResources (forever branch).
- `gen_required_api.py` — regenerates `src/Compat/RequiredApi.generated.lua` from `api-allowlist.txt`.
- `api-allowlist.txt` — the Blizzard API surface Waystation may use.
- `WS_EnvProbe/` — one-shot read-only probe addon used by prompt 00.

`data/sample-stations.json` is the planning-stage pfQuest feasibility sample; it is superseded by `data/normalized/`.
