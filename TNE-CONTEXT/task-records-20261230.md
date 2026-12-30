# Task records, 2026-12-30

Source: session TaskList, claude-mem observations (#6602 to #6791), git history of bin and tne-plugins. Status is as of this save.

## In progress

| #   | Task                                                        | Record                                                                                                                                                                                |
| --- | ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 97  | Guard redesign: one config, one engine, one caller identity | Design note tne-plugins draft #6731, rule edit draft #6733 (Section V, no ratchet). Waits for the user: which config copy wins, rename to `cai-guards.yaml`. PRs 2 to 4 not approved. |

## Pending, with state

| #                                                                                                      | Task                                                                  | State                                                                                    |
| ------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| 4, 91                                                                                                  | Update bin TNE-CONTEXT                                                | Done by this save (branch `docs/save-context-20261230`).                                 |
| 5                                                                                                      | HIGH: finish `fleet_oo_demo2.py`                                      | Fails ruff and vulture. Copy in worktree `umb-20261229-1bb24b67` and the backup tarball. |
| 13                                                                                                     | Dev allow rules in bin                                                | Built: bin draft #38 (needs tne-plugins #6745). Close when #38 merges.                   |
| 49                                                                                                     | "Where a permission lives" in r-cto-dev205                            | Pushed in tne-plugins draft #6744 (tip `9e630fd910`). Close when merged.                 |
| 50                                                                                                     | lib `.claude/settings.local.json` rules                               | Not started; blocks #43.                                                                 |
| 51                                                                                                     | Classifier vs lib worktree git                                        | Not started.                                                                             |
| 65, 66                                                                                                 | HIGH: object-class registry; slot 0 constructor rules                 | Not started.                                                                             |
| 67                                                                                                     | Scaffold `p-cio-photo` and `p-cio-photo-darktable`                    | Deferred.                                                                                |
| 89                                                                                                     | Push and PR `r-cio-install96-imsg-host-service`                       | Local commit `2534b79005` on `edit/imsg-host-service-20261226`, not pushed.              |
| 90, 95                                                                                                 | Gitleaks merge-scan flaw (blocks #6664); Phase 4b CHANGELOG placement | Open.                                                                                    |
| 10 to 12, 14, 24, 25, 28 to 38, 40, 43, 52, 53, 58 to 61, 63, 64, 68 to 76, 79 to 83, 85 to 88, 92, 93 | See the previous records and the task list; no change this session.   |                                                                                          |

## Completed this session (kept for the record)

| Task                                 | Result                                                                                                   |
| ------------------------------------ | -------------------------------------------------------------------------------------------------------- |
| Layered permissions design           | Rule `r-cto-dev205` (draft #6744); ADR `plans/2026-12-29-layered-permissions.md` in tne-plugins (#6745). |
| Append mode in `cai-settings-ensure` | tne-plugins draft #6745: 18 pytest, 6 bats, docs, ADR, CHANGELOG.                                        |
| Dev permission rules at tier max     | bin draft #38: 9 rules, installer, 6 bats, README, ARCHITECTURE, CHANGELOG.                              |
| OpenClaw off by default              | bin draft #39: `-o` flag, Kimi auth, 4 bats.                                                             |
| `rich-nbin` review                   | Nothing unique left; retire after #39 merges (needs approval, tag `backup/rich-nbin-20261229`).          |
| Merges                               | bin #5 #6 #17 #22 #24; tne-plugins #6662 #6720 #6725 #6728. Closed #6661 #6663.                          |

## Open PRs (all draft, none ready or merged)

tne-plugins #6731 #6733 #6743 #6744 #6745; bin #30 #38 #39. Merge chain: #6745, then #38, then #39, then #6744. Each needs separate approval.

## Review queue

#6664 (blocked by gitleaks hook on staged fix-usp merge), then #6665, #6668, #6678, #6680, #6667, #6689, #6692.

## Owed cleanup

tne-plugins worktrees `fix-dangling`, `fix-fixture`, `rename-atomic-pr`; remote and local `rich-nbin` after #39.
