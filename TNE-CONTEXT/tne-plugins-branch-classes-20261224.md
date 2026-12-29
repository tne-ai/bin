# tne-plugins remote branch classification (2026-12-24)

271 remote branches after the 39 merged deletions. Read-only. Full dry-run output: tne-plugins-branch-classes-20261224.log

| Class                                  | Count | Action                                                               |
| -------------------------------------- | ----- | -------------------------------------------------------------------- |
| Open PR                                | 34    | keep (PR triage, tasks #24 #34 #35)                                  |
| Closed unmerged PR, tip equals PR head | 125   | deletable: commits stay at refs/pull/N/head (verified on 12 samples) |
| No PR, last commit over 90 days        | 105   | report only: only copy of the work                                   |
| Commits after PR closed                | 4     | REVIEW by hand                                                       |
| No PR, recent                          | 3     | keep                                                                 |

Closed-unmerged by author: Rich Tong 56, github-actions[bot] 34, Phil Roberts 16, Lucas Hahn 7, oscaralateras 5, dependabot 5.
No-PR-old by author: oscaralateras 36, Rich Tong 33, Phil Roberts 10, Lucas Hahn 9, Compass AI 8, Richtong 6.
Why they pile up: squash merges and closed PRs leave branches; only merged-PR branches were auto-deleted.
