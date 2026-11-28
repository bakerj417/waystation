# Releasing Waystation

## One-time setup (owner)
1. **Check the name is free:** search CurseForge, Wago and WoWInterface for "Waystation".
2. **CurseForge project:** https://authors.curseforge.com â†’ Create project. Use the settings and text in `docs/listing/curseforge.md`. Upload `docs/listing/icon-400.png` as the project avatar and the screenshots.
3. **CurseForge API token:** https://authors.curseforge.com/#/settings/api-tokens â†’ create a token.
4. **GitHub secrets:** repo â†’ Settings â†’ Environments â†’ New environment `release` â†’ add secret `CF_API_TOKEN` (and `WAGO_API_TOKEN` if you set up Wago).
5. **Project ID in the TOC:** add `## X-Curse-Project-ID: <id>` (and `## X-Wago-ID: <id>`) to `Waystation.toc`. The packager uploads only to sites whose ID is present.
6. **Workflow permissions:** repo â†’ Settings â†’ Actions â†’ General â†’ Workflow permissions â†’ "Read and write".
7. **Make the repo public** (after the history check) so players can file issues.
8. *(Optional)* **Wago:** https://addons.wago.io â†’ create project, then API key at https://addons.wago.io/account/apikeys.

## Every release
1. Move the `Unreleased` heading in `CHANGELOG.md` to the version and date.
2. Dry run: Actions â†’ Release â†’ Run workflow. Download the `Waystation-package` artifact and check the zip has `Waystation/Waystation.toc`, `Libs/`, `Media/Icon.tga`, and no `tests/`, `tools/`, `data/` or `docs/`.
3. Tag and push: `git tag v1.0.0 && git push origin v1.0.0`. The Release workflow runs every check, then uploads to CurseForge, Wago and GitHub Releases.
4. Tags with `beta` or `alpha` in them (`v1.1.0-beta1`) go to those channels instead of release.
5. Install from the CurseForge app, `/reload`, `/ws check`, and try "Nearest Anvil".

## Notes
- The packager maps Interface 16001 to Forever 1.60.1. If CurseForge does not list that version yet, it uses the closest one and prints a warning.
- WoWInterface has no Forever category, so it is not used.
