# Repo hygiene script — design (task #27, 2026-12-23)

## Goal

One command that keeps the whole repo tree (src + every submodule) clean: submodules current, dependabot merged by
policy, pre-commit hooks updated, baseline (lib) propagated. Deterministic, idempotent, dry-run first, runs unattended.

## What already exists in bin (reuse, do not rewrite — r-cto-dev174)

| Need                                                   | Existing                                              | Gap                                                            |
| ------------------------------------------------------ | ----------------------------------------------------- | -------------------------------------------------------------- |
| Submodule pull / default branch                        | `git-submodule.sh pull [-S] [-R]`                     | none                                                           |
| Submodule fix (stale, detached HEAD)                   | `git-submodule.sh fix`                                | none                                                           |
| Pointer bump in parent                                 | `bump-submodule-pointers.sh`, `git-submodule.sh push` | opens no PR (commits directly; AGENTS.md forbids main commits) |
| Baseline propagation (Makefile, workflows, pre-commit) | `git-submodule.sh install` -> `make install-repo`     | none                                                           |
| Hook standardization                                   | `git-submodule.sh hooks`                              | standardizes, does not _update_ revs                           |
| Dependabot merge                                       | none in bin (workflow only queues auto-merge)         | **new**                                                        |
| pre-commit autoupdate                                  | none (bot PRs #38/#39 were the only source)           | **new**                                                        |

## Proposed shape

`bin/repo-hygiene.sh [-n] [-v] [-d] [-f] [-r "repo ..."] [steps...]` — thin orchestrator, no logic of its own beyond ordering.
Steps (each also callable alone), in order:

1. `submodules` -> `git-submodule.sh pull -R` then `fix`
2. `precommit` -> per repo, in a worktree: `pre-commit autoupdate --freeze`, `pre-commit run -a`; if diff, open one PR
   (`chore(deps): pre-commit autoupdate`) — never push to main
3. `dependabot` -> `dependabot-merge.sh` (new, below)
4. `baseline` -> `git-submodule.sh install` (lib baseline) in a worktree; PR if diff
5. `pointers` -> bump parent submodule pointers, via PR (fix `bump-submodule-pointers.sh` to PR, not commit)

`dependabot-merge.sh [-n] -r repo...`: list open PRs by dependabot[bot]; skip semver-major (fetch-metadata / title parse),
skip failing required checks; serially `gh pr update-branch` then `gh pr merge --auto --squash`; never `--admin`, no bypass
vars, no force-push; report-and-continue on a blocked PR (r-cto-dev187).

## Rules

- Dry-run is the default; `-f` to act. Every mutation goes through a worktree + PR (AGENTS.md, r-cto-dev-pr-required).
- Serial per repo (strict up-to-date branch protection makes parallel merges race).
- Exit non-zero with a one-line summary per repo; log to `$XDG_STATE_HOME`.
- Idempotent: second run with nothing to do prints "clean".
- Schedule: launchd/cron weekly (+ on demand). The skill becomes a one-line pointer or is deleted.
- Public repo: no emails/vault names; repo list from env (`HYGIENE_REPOS`) or `.gitmodules`.
- Tests: bats with stubbed `gh` and `git` in `tests/`; `make test` CI-safe.

## Open questions

1. Scope of repos: all `.gitmodules` entries, or only org-owned (tne-ai/richtong), skipping upstream forks?
2. Pointer bumps: auto-merge the PR, or leave for review?
3. Should pre-commit autoupdate use `--freeze` (SHA pin, matches r-cto-dev189 Law VIII) or tags?
