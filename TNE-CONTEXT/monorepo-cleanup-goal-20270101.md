# Monorepo cleanup: SMART goal and plan (2027-01-01)

Status: proposed. Numbers are read-only measurements taken 2027-01-01.

## SMART goal

**Specific.** Get the `src` monorepo and its `bin` and `lib` submodules to a
clean, explainable state: every worktree, branch, stash, open PR and dirty
submodule is either owned and live, or gone. Nothing unowned, nothing
unexplained. Size is out of scope here; it is covered by task #100 (src-archive
repo).

**Measurable.** Baseline on 2027-01-01, and the target on the due date.

| Measure                                            | Baseline    | Target                                                                                |
| -------------------------------------------------- | ----------- | ------------------------------------------------------------------------------------- |
| src worktrees                                      | 10          | 3 live (`bump-bin`, `envrc-tne-data-unlock`, `gh-auth-user`) plus any owner-confirmed |
| src stashes                                        | 6 autostash | 0                                                                                     |
| src dirty entries at the root                      | 18          | 0                                                                                     |
| src remote branches                                | 63          | 15 or fewer, each with an open PR or owner                                            |
| src local branches                                 | 15          | 5 or fewer                                                                            |
| src open PRs                                       | 5           | 0 untriaged (each merged, closed or has a named owner)                                |
| bin worktrees                                      | 17          | 5 or fewer                                                                            |
| bin local branches                                 | 23          | 8 or fewer                                                                            |
| bin open PRs                                       | 2           | 0 untriaged                                                                           |
| lib worktrees                                      | 5           | live ones only                                                                        |
| Submodules with uncommitted work by no known owner | 6           | 0                                                                                     |
| Repeated lines in src decisionLog and progress     | about 200   | 0                                                                                     |

**Achievable.** Most items are read-only checks or small PRs. Three need other
people: the owners of the 5 unknown umb worktrees, the owners of the dirty
submodules (`compass-apps`, `sys`, `mktg`, `app`, `res`, `user`), and the
user's approval for the unattended `-f` run.

**Relevant.** The monorepo is the fleet's front door. Clutter hides live work,
causes lost text (the salvage of 2026-12-31 recovered about 2,300 lines) and
makes every hygiene tool noisy.

**Time-bound.** Due today, 2027-01-01 (the user changed the date from 2027-01-31). Phases that wait on other sessions are marked
"blocked on owner" in the report, not skipped. Automation planning starts
when the measures are met.

## Plan

Rules for every phase: worktree and PR for every change; never `--admin`; do
not touch other people's or other agents' work; read before removing; each
merge needs the user's explicit approval; a question goes to the user as a
y/n with a recommendation and pros and cons.

| Phase                   | Work                                                                                                                                             | Task      | Output                                  |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ | --------- | --------------------------------------- |
| 0 Baseline              | Save the measures above as one script `git-hygiene.sh report` so each phase re-measures the same way                                             | #31       | Report file, re-run at each checkpoint  |
| 1 Pointers              | Merge src PR #288 (bump five submodule pointers)                                                                                                 | #122      | 5 fewer dirty entries                   |
| 2 Worktrees and stashes | Ask owners of the 5 unknown umb worktrees; review 6 autostash stashes (list only, drop only if shown to be covered by main)                      | #121      | Worktrees 10 to 3, stashes 6 to 0       |
| 3 Dirty submodules      | For `res`, `user` (smallest), then `mktg`, `sys`, `app`, `compass-apps`: find the owner and the covering branch or PR; ask the owner; never edit | #122      | Each dirty submodule explained or clean |
| 4 Branches              | Dry run of `git-hygiene.sh`, review the list with the user, then the first `-f` run on remotes (needs explicit approval)                         | #70, #73  | Remote branches 63 to 15 or fewer       |
| 5 Open PRs              | Triage src and bin open PRs: merge, close or name an owner (bin PR #30 failing check, bin PR #29)                                                | #24       | Open PRs triaged                        |
| 6 Docs tidy             | Remove repeated lines in src decisionLog and progress; remove `devPrompts.md`; move `TNE-CONTEXT-moved-from-bin-20261222/`                       | #123, #98 | Clean context files                     |
| 7 Close                 | Re-run the baseline report; record in `progress.md`; delete the tasks                                                                            | #28       | Goal met or gap list                    |

Size and archiving stay in task #100 (proposal only, no repo created or files
moved without approval).

## Automation plan (after the measures are met)

Do not build a new skill for each step. The fleet already has the parts:
`w-cai85-prune-stale-worktrees`, `w-cto-dev81-pipeline-hygiene`,
`p-cto-dev22-repo-doctor` and `p-cto-dev103-cleanup`, plus bin's
`git-hygiene.sh`. Per r-cto-dev212 (merge by parameter) extend these, one
mechanism per concern.

1. Script first in bin: `git-hygiene.sh report|dry-run|-f` owns every measure
   in the table (tasks #31, #32, #68, #93, #99). Lib gets the shared git
   helpers (task #43).
2. Plugin doctor: extend `p-cto-dev22-repo-doctor` with a `MONOREPO=yes`
   parameter that runs the report, compares it with the targets, and lists
   what is outside them. Read-only.
3. Plugin watchdog: extend `w-cto-dev81-pipeline-hygiene` (and
   `w-cai85-prune-stale-worktrees`) to run the report on a schedule and open a
   task when a measure leaves its target. It never deletes; deleting stays a
   user-approved `-f`.
4. Owner tracking: one line in each worktree and branch name or a small
   registry, so the next cleanup does not need to ask who owns what.
5. Entry point: `p-cto-dev103-cleanup` calls the doctor and the script; a new
   SessionStart line shows only the measures that are out of target.
6. Ship as a tne-plugins draft PR through the plugin edit pipeline, design
   first, then one PR per step.

## Open questions for the user

1. Due date: decided, today (2027-01-01); targets accepted.
2. The 5 unknown umb worktrees: decided, find the owners, message them to save and close their own (sent 2027-01-01).
3. The first unattended `-f` run on remotes (phase 4), after the dry run.
