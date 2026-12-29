# require-tool-merge: why it existed, why it was removed (2026-12-29)

## Outcome

- `require-tool-merge` was removed from the required status checks on `tne-ai/tne-plugins` `main`
  (user-approved for that repo and that setting only).
- Nothing else in the protection changed. All 11 protection fields were compared before and after;
  only `required_status_checks` differed (`contexts: [require-tool-merge]` became `[]`).
- Still to do: a cleanup PR in `tne-plugins` (not opened, not merged). See "Follow-ups".

## Saved settings (the way back)

- Before: `TNE-CONTEXT/branch-protection/tne-plugins-main-protection-before-20261229.json`
- After: `TNE-CONTEXT/branch-protection/tne-plugins-main-protection-after-20261229.json`
- Undo: set required status checks on `main` back to `strict: true`, `contexts: ["require-tool-merge"]`
  (the check was bound to app id 15368, GitHub Actions).
- Order if the job is ever re-added: the workflow job must exist before protection requires it, or every
  PR waits forever for a check that never reports (r-cto-dev197).

## Who added it, and why

- Added by PR #2644, "feat(ci): require-tool-merge: block GitHub UI merge button", 2026-06-08.
- Author: `richtong` (Rich Tong). Merged by `richtong` the same day. 2 reviews. The PR body carries a
  "Generated with Claude Code" footer, so it was written with AI help under that login.
- Stated reason: a merge through the GitHub web page skips `cto-dev11-squash-merge`, which would then skip
  - the plugin stamp, so bare commit hashes could land in `plugin.json`;
  - graph sync, leaving stale KTAP edges;
  - the marketplace clone fast-forward.
- Mechanism: the check fails unless the PR has the `merged-via-tool` label, which the merge tool adds.
  Anyone with write access can add that label by hand, so it is a courtesy gate, not a security control.
- Later history in `merge-policy.workflow.yaml`: PR #3212 (2026-06-22) merged the require-pr and
  require-tool-merge jobs into one file. PRs #4477 and #4479 (2026-08-20) moved the stamp into the PR.

## Why it is no longer needed

- The stamp moved into the PR itself (#4477, #4479). The tool now states that nothing is committed to `main`
  after the merge, and the "Stamp changed skills" pre-commit hook does the stamping before the merge.
- Graph sync and KTAP write gitignored files and the data store under `~/ws/data`. That state is local and
  per machine. A GitHub Actions runner is thrown away, so a workflow could never keep it. A web-page merge
  does not change anyone's local state either way.
- Docs that must be committed are generated before the merge, at commit time, by pre-commit.
- The marketplace is refreshed by `p-cai-run17-refresh-plugin` plus `/reload-plugins` and `/reload-skills`.
- Cost of keeping it: the merge tool waited up to 90 seconds on it, and a name drift between config,
  workflow and protection blocks every merge (r-cto-dev197).
- The workflow header cites r-cto-dev93-code "Principle XXVIII". That principle is now "No Mixed Languages
  in One File", so the citation is stale.

## What was tried and dropped on the way

- PR #6724 (merged, squash `0e252005f6`) made the merge script check whether the repo requires the check
  and skip the label and the 90-second wait when it does not. This stays useful.
- `tne-ai/sys` PR #46 added a `require-tool-merge` workflow to `sys`. Closed unmerged, branch and worktree
  removed. Reason: the check is a courtesy gate, not a permission, and copying it to every repo enforced a
  process that `src`, `sys`, `bin` and `app` may not have.
- Task #74 (roll the check out to every tne-ai repo) is superseded by this finding.

## Repo merge settings found (read-only check, 2026-12-29)

| Repo         | squash | merge commit | rebase | Reviews | Admins bound | Required checks               |
| ------------ | ------ | ------------ | ------ | ------- | ------------ | ----------------------------- |
| tne-plugins  | yes    | yes          | yes    | 0       | yes          | none (was require-tool-merge) |
| src          | yes    | yes          | yes    | 1       | no           | none                          |
| sys          | yes    | yes          | yes    | 1       | yes          | none                          |
| bin (public) | yes    | yes          | yes    | 1       | no           | none                          |
| app          | yes    | yes          | yes    | 1       | yes          | none (1 ruleset, not read)    |

No repo is limited to squash merges, although the rules say squash only. That is a settings change, not a
workflow, and needs per-repo approval.

## Follow-ups (none started without approval)

1. Cleanup PR in `tne-plugins`: remove the `require-tool-merge` job from `merge-policy.workflow.yaml`
   (keep `require-pr`), drop the label and wait logic from `cto-dev11-merge-pr.sh` and its sidecar docs,
   fix the stale citation. Open only, do not merge.
2. Decide per repo whether to set squash-only merges on `src`, `sys`, `bin`, `app` (permissions only).
3. Read the `app` ruleset.
4. Replace task #74 with the squash-only settings task if approved.
