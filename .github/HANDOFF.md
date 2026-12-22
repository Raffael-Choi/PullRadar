# PullRadar 1.2.0 development handoff

The work on `dev/1.2.0` is unreleased. The base is `v1.1.0` (`63924e8`).
Use this branch for local testing. A branch push runs tests. Pushing a
version tag triggers packaging and publication to GitHub and CurseForge
(project 1859958). Keep release credentials in GitHub Actions.

## Start on another machine

Use Git with SHA-256 repository support and Python 3.13. In PowerShell,
from the repository root, run

```powershell
git branch --show-current
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r tests/requirements.txt
.\.venv\Scripts\python.exe -I -B tests/run.py --seeds
```

The tests use LuaJIT through Lupa with a simulated WoW API. The seed
sweep runs five suites 25 times each. See the README for gameplay
details and the changelog for the accumulated changes since 1.1.0.

For WoW Forever (interface 16001), use a separate installed copy under
`_forever_/Interface/AddOns/PullRadar`. Include all files loaded by
`PullRadar.toc`, the libraries and media. Set the version to
`1.2.0-dev` only in the installed copy. Keep `@project-version@` in Git.
Open `/pr`, check the display with `/pr debug` and use `/pr chain` only
to toggle the group count.

## Where the prediction comes from

- `Main.lua` updates visible units. `Range.lua` and `Tracker.lua` estimate
  the player's distance to each unit. A full bar means the estimated
  pull radius has been reached. There is no extra safety margin.
- `Data.lua` validates saved data. `Learning.lua` fits the active radius
  profile. Outdoor data lives at the root and dungeon data under
  `PullRadarDB.dungeon`. `Transfer.lua` handles sharing learned samples.
- `Links.lua` and `Patrol.lua` handle outdoor neighbors, companions and
  moving groups. `Dungeon.lua` infers likely groups from partial observations,
  including range history, movement and previous pulls in the same area.
  A plain +N predicts N additional enemies. A gold chain indicates repeated
  evidence for a composition. Equal ranks and levels can hide substitutions.
  The game does not confirm a permanent link.
- `Log.lua` records bounded local observations. Save a private copy of
  `_forever_/WTF/Account/<account>/SavedVariables/PullRadar.lua` after
  logging out or reloading. The full file includes settings and history
  beyond the scope of `/pr export`. Keep raw files and traces out of Git.

## Next field check

The latest changes need fresh in-game validation. Check Blackrock Spire
for compact packs with hidden speeds, slow waves, stationary pairs first
seen at different times and ambiguous groups of four in neighboring rows.
Check Scholomance pairs and Stratholme bystanders for regressions.
Review `ObserveClose` and `GuardQuartet` in `Dungeon.lua` alongside
`tests/test_dungeon.lua` before changing thresholds.

1. Save a baseline before the run. Use new dungeon log entries with
   `res == "multiple"` and inspect their `members`. Keep in-combat adds
   separate. Check the original prediction before replaying data against
   a profile that already learned from the run.
2. Compare `shownCount` on each member to `grp - 1`. Record missing,
   incorrect and correct predictions separately. Check gold-chain cases
   (`packSource == "static"`) separately from plain counts.
3. Check identity too. Each `approach` frame begins with seconds and
   player speed, followed by space-separated plates. Each plate records
   ID, level/rank, distance, speed, count, reason, group ID and optional
   age. A dash means unavailable. Match the last pre-pull group IDs to
   the actual `members[].traceID` set within that observation. Mark
   missing or truncated evidence as unknown. A matching count alone can
   hide a swapped neighbor.
4. Reduce reproducible failures to anonymous test cases and rerun the
   seed sweep. Check fresh runs again before deciding to release.
