# Monorepo maintenance research (p-cko1 -> p-cko7, topic, standard depth)

Date: 2026-12-23. Cache check missed (exit 3), so three live searches ran.
Evidence level: sources cover git maintenance, submodules, worktree prune and GitHub security settings. Nothing found for pre-commit autoupdate or audit cadence; those cadences below are my own judgment, marked (judgment).

## Sourced findings

- `git maintenance` default enables only `gc`. `git maintenance register` sets the incremental strategy: commit-graph and prefetch hourly, gc off. `gc` repacks everything and is costly on big repos; do not enable gc and loose-objects together. Prefetch writes `refs/prefetch/` and leaves branches alone.
  https://git-scm.com/docs/git-maintenance
- Submodule pointers do not move on their own after merge, rebase or checkout; pin to commits or tags and bump deliberately. In CI, recursive init plus explicit branch checkout; the recorded commit must exist on the remote.
  https://devblogs.microsoft.com/ise/git-submodules-and-dependencies/
  https://www.oreilly.com/library/view/version-control-with/9781449345037/ch17.html
- `git worktree prune` removes stale admin files and has a dry-run. `git maintenance` without gc does not prune stale worktrees.
  https://gitlab.com/gitlab-org/git/-/issues/536
- GitHub: Dependabot alerts and version updates (dependabot.yml), secret scanning with push protection, CODEOWNERS, branch protection with required checks. Rotate leaked credentials; rewriting history does not un-leak.
  https://docs.github.com/en/code-security/getting-started/quickstart-for-securing-your-repository
  https://learn.microsoft.com/en-us/training/modules/maintain-secure-repository-github/2-how-to-maintain-secure-repository
  https://github.blog/security/6-security-settings-every-GitHub-maintainer-should-enable-this-week/

## Task list (cadence, scriptable?)

| #   | Task                                                                                                 | Cadence                        | Scriptable                                      |
| --- | ---------------------------------------------------------------------------------------------------- | ------------------------------ | ----------------------------------------------- |
| 1   | git maintenance register (commit-graph, prefetch, incremental-repack) in umbrella and each submodule | once, verify monthly           | yes                                             |
| 2   | Size audit: .git size, largest blobs, tracked files over 1 MB, untracked build junk                  | monthly (judgment)             | yes (git count-objects, git rev-list --objects) |
| 3   | Stale worktrees: git worktree prune plus list worktrees with merged or gone branches                 | weekly (judgment)              | yes, dry-run first                              |
| 4   | Stale branches: local and remote branches merged or older than 30 days                               | weekly (judgment)              | yes, dry-run first                              |
| 5   | Stash audit: list entries older than 14 days, never auto-drop                                        | weekly (judgment)              | list only                                       |
| 6   | Submodule pointer drift: bump or report                                                              | daily or on merge              | yes (bump-submodule-pointers.sh)                |
| 7   | pre-commit autoupdate --freeze                                                                       | monthly                        | yes (repo-hygiene.sh precommit)                 |
| 8   | Dependabot merge by policy, group updates weekly                                                     | weekly                         | yes (dependabot-merge.sh)                       |
| 9   | Tool versions (.tool-versions, mise, brew bundle) drift                                              | monthly                        | partly                                          |
| 10  | Secrets scan of full history (gitleaks) plus confirm push protection on                              | each push, full scan quarterly | yes                                             |
| 11  | CI audit: slow, flaky and skipped required checks; workflow permissions                              | monthly                        | partly                                          |
| 12  | Branch protection and CODEOWNERS audit per repo (gh api)                                             | quarterly                      | yes, read-only                                  |
| 13  | License and SBOM check                                                                               | quarterly                      | partly                                          |
| 14  | Dead code, dead links, README script-list drift, stale TNE-CONTEXT                                   | monthly                        | partly                                          |
| 15  | Large-file policy: reject new blobs over a size cap via pre-commit                                   | once                           | yes                                             |
| 16  | Repo health report: one dashboard of the above, run by repo-hygiene.sh                               | weekly                         | yes                                             |
