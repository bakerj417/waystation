# Attribution

Waystation is licensed GPL-3.0-or-later. It bundles or derives data from the projects below.

## Bundled libraries
| Library | Source | License |
|---|---|---|
| LibStub | https://www.wowace.com/projects/libstub (svn tags/1.0) | Public Domain ("LibStub is hereby placed in the Public Domain", file header) |
| CallbackHandler-1.0 | https://www.wowace.com/projects/callbackhandler | BSD (WowAce project page) |
| HereBeDragons-2.0 (+ Pins) | https://github.com/Nevcairiel/HereBeDragons, tag 2.18-release | BSD (`## X-License: BSD` in its TOC) |

## Libraries used at runtime only, not bundled
| Library | Why not bundled |
|---|---|
| LibDataBroker-1.1 | No license file in https://github.com/tekkub/libdatabroker-1-1; the WowAce page says "All Rights Reserved". Used only if another addon loads it (DECISIONS ADR-19). |
| LibDBIcon-1.0 | Ace3-style BSD (WowAce page), but it requires LibDataBroker, so it is used the same way. |

## Data sources (build time)
| Source | License | Use |
|---|---|---|
| CMaNGOS classic-db, https://github.com/cmangos/classic-db | GPL-3.0 (GitHub license metadata) | Primary source: spell-focus game objects and spawns, NPC trainers and vendors |
| pfQuest, https://github.com/shagu/pfQuest — Copyright (c) 2017-2021 Eric Mauser (Shagu) | MIT | Position cross-check |
| VMaNGOS (pfQuest's vanilla object source), https://github.com/vmangos/core | GPL-2.0; source headers say "either version 2 of the License, or (at your option) any later version" | Indirect, through pfQuest |
| wago.tools DB2 exports | Blizzard game data | Derived facts only (spell-focus IDs, recipe reagents and requirements) |

Commits used for each generated data file are recorded in `src/Data/*.generated.lua` (`ns.Generated.meta`).

## Not used
TomTom and AzNav are "All Rights Reserved"; Waystation calls their public interfaces at runtime and copies nothing. Trailsmith (GPL-3.0 with additional terms) was not used; Waystation is a clean-room design.
