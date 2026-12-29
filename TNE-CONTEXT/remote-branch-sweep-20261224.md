# Remote branch sweep, tne-ai/bin (read-only, 2026-12-24)

Task #25 and #31. Nothing was changed. richtong/bin mirrors the same 11 branches.
No branch has a PR. "ahead" counts commits not on main; squash merges can hide
landed work, so a human checks each before any delete.

| Branch                               | Ahead | Behind | Last commit | Proposed                              |
| ------------------------------------ | ----- | ------ | ----------- | ------------------------------------- |
| gh-pages                             | 1     | 1272   | 2024-10-31  | KEEP (Pages branch) or confirm unused |
| claude/add-bash-script-testing-0Adp9 | 1     | 421    | 2026-01-05  | STALE: review then close              |
| rich-nbin                            | 2     | 417    | 2026-02-10  | STALE: review then close              |
| feat/apple-codesigning-secrets       | 5     | 295    | 2026-05-26  | STALE: review (may hold secrets work) |
| feat/tne-engine-worker-brew-20260531 | 2     | 288    | 2026-06-01  | STALE: review                         |
| fix/chezmoi-branch-prompt            | 2     | 223    | 2026-06-08  | STALE: review                         |
| feat/tne-dev-branch-state            | 4     | 108    | 2026-07-23  | STALE: review                         |
| fix/temporal-plugin-storage          | 1     | 87     | 2026-10-06  | STALE: review                         |
| fix/drop-statusline-heredoc          | 2     | 27     | 2026-12-07  | RECENT: open PR or close              |
| umb/session-20261214-1c33b505        | 1     | 18     | 2026-12-20  | UMB branch: merge TNE-CONTEXT or drop |
| umb/session-20261222-78767659        | 3     | 13     | 2026-12-22  | UMB branch: merge TNE-CONTEXT or drop |

Collaborators on tne-ai/bin: 13 accounts (rakuto, snakajima, isamu, richtong,
deonblaauw, trangtle, pmaritz16, wwongwk, Tricky-Trickster, lucasthahn,
tne-ops, chillychen625, oscaralateras, Saint88SG). Decision pending (#25).

Classes for the sweep (task #31): MERGE (ahead, clean, PR ready), CLOSE (work
already on main or zero-ahead), STALE (untouched past threshold, label only).
