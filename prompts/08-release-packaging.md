# Prompt 08 — Release packaging (v1.0.0 to CurseForge, Wago, GitHub)

## Context (self-contained)
- Waystation is a Forever addon. The TOC has `## Interface: 16001`. It is licensed GPL-3.0-or-later. Libraries come in as `.pkgmeta` externals (LibStub, CallbackHandler-1.0, HereBeDragons, LibDataBroker-1.1, LibDBIcon-1.0).
- Packaging uses **BigWigsMods/packager v2**. Verified from `release.sh` at commit 01e8631 (2026-11-04):
  - Interface `16xxx` maps to game type `forever`, which uploads to CurseForge `gameVersionTypeID` **88568**.
  - The version string is derived as `M.mm.pp`, so `16001` gives `1.60.1`.
  - If CurseForge does not list that version, it falls back to the highest lower Forever version, or the highest overall, and prints `WARNING: No CurseForge game version match`. If there are no Forever versions or the versions API fails, it prints "Skipping upload to CurseForge" and returns 1.
  - CF versions endpoint: `https://wow.curseforge.com/api/game/wow/versions` (header `x-api-token`). Upload: `/api/projects/<id>/upload-file`.
  - Wago: `https://addons.wago.io/api/data/game` `.patches.<type>`, with the same fallback.
  - WoWInterface has no Forever type, so the packager skips it. Do not configure WoWI.
  - Env tokens: `CF_API_TOKEN`, `WAGO_API_TOKEN`, `GH_API_TOKEN`. The deprecated aliases `CF_API_KEY` and `GITHUB_OAUTH` are still read. In Actions, pass `GITHUB_OAUTH: ${{ secrets.GITHUB_TOKEN }}` or `GH_API_TOKEN: ${{ secrets.GITHUB_TOKEN }}`.
  - TOC IDs: `## X-Curse-Project-ID:`, `## X-Wago-ID:`.

## JB's one-time manual steps (print them as a checklist, and verify each by API call where possible)
1. Create the CurseForge project at https://authors.curseforge.com: name Waystation, slug `waystation` (search CurseForge, WoWInterface and Wago by hand first; if the name or slug is taken, stop and ask JB for another name before continuing), Game Flavor Forever, category Map & Minimap, license GPL-3.0. Copy the project ID into the TOC `X-Curse-Project-ID`.
2. Create a CF API token at https://authors.curseforge.com/#/settings/api-tokens and save it as the GitHub secret `CF_API_TOKEN` (repo › Settings › Secrets and variables › Actions, inside environment `release`).
3. (Optional) Create the Wago project and a token at https://addons.wago.io/account/apikeys. Save it as `WAGO_API_TOKEN` and put the ID in `X-Wago-ID`.
4. Repo › Settings › Actions › General: Workflow permissions "Read and write".
5. Verify with `curl -s -H "x-api-token: $CF_API_TOKEN" https://wow.curseforge.com/api/game/wow/versions | jq '[.[]|select(.gameVersionTypeID==88568)]|map(.name)'`. It must list `1.60.1`. Run this in a GitHub Actions `workflow_dispatch` job so the token never touches JB's shell history.

## Files
```
.github/workflows/release.yml   on: push tags 'v*' and workflow_dispatch(dry_run) ; jobs: gates (reuse ci.yml via workflow_call) → package (BigWigsMods/packager@v2, env tokens from environment "release") ; dry_run → args "-d"
.pkgmeta                        (final) package-as, externals, ignore, manual-changelog: CHANGELOG.md
CHANGELOG.md                    Keep a Changelog format; v1.0.0 entry
README.md                       features, slash commands, attribution summary, data sources, license
.github/ISSUE_TEMPLATE/regression.yml  fields: addon version, Forever build, `/ws check` output; applies label `regression`
src/UI/SlashCommands.lua        add /ws report → shows prefilled issue URL in ExportDialog (https://github.com/<owner>/Waystation/issues/new?template=regression.yml&title=...&body=<urlencoded health>)
```

## Versioning
- SemVer tags `vMAJOR.MINOR.PATCH`. This is verified in `release.sh` lines 848-864: a tag containing "alpha" becomes an alpha file, a tag containing "beta" becomes a beta file, any other tag becomes a release, and untagged commits become alpha. So `-betaN` tags land on the CF beta channel.
- The first public release is `v1.0.0`. Human feature releases bump the minor version. Automation bumps the patch version only (prompt 09).

## Acceptance criteria
- `workflow_dispatch` with `dry_run=true` produces a zip artifact. The zip contains `Waystation/Waystation.toc` with the substituted version and `Libs/*`, and contains no tests, tools, data or automation.
- The packager log shows `forever` and `1.60.1`, with no WARNING lines.
- Tag `v1.0.0` publishes to CF (Forever, 1.60.1), Wago (if configured) and GitHub Releases. The CF file page shows Game Version 1.60.1 under the Forever flavor.
- The CurseForge app on JB's laptop installs it, and it loads in game with the health line OK.

## How to verify in game
Uninstall the dev junction (`scripts/dev-unlink.ps1`, one line), install from the CurseForge app, and run `/reload`, `/ws check`, then one "Nearest Anvil".

## Non-goals
Automation, scheduled jobs, WoWInterface.
