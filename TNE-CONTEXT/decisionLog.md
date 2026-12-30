# Decision Log

## [2026-04-06] — Use config_upsert_json/config_edit_json helpers in all install scripts

**Decision**: Replace heredoc JSON overwrites with `config_upsert_json` (add-if-absent) and `config_edit_json` (merge-edit) from lib-config.sh
**Context**: Install scripts were overwriting user-edited config files on re-run
**Rationale**: Idempotent upsert pattern preserves user customisations; keyed by `.name` or path
**Alternatives rejected**: Heredoc overwrite (destructive), jq inline (verbose, not reusable)
**Implications**: All future install-\*.sh additions must use these helpers, never raw jq overwrites

## [2026-04-15] — Blacksmith as default CI runner for private repos

**Decision**: Set `RUNNER_LABEL=blacksmith-4vcpu-ubuntu-2404` at org level; use conditional `runs-on` pattern in workflows
**Context**: GitHub-hosted runners for private repos consume paid minutes; Blacksmith offers 3000 free min/month at 2x speed
**Rationale**: Cost + speed win for private repos; public repos continue using free `ubuntu-latest`
**Alternatives rejected**: Universal Blacksmith (would cost for public repos), manual per-repo override (not maintainable)
**Implications**: New workflows should use the 3-way conditional runs-on pattern; `install-git-tools.sh` sets org variable

## [2026-04-17] (retrospective) — p-cai-ccr-rank-models reassigned to p-cto5 namespace

**Decision**: Renamed skill from `p-cai-ccr-rank-models` (no number, wrong namespace) to `p-cto5-rank-ccr-models`
**Context**: Skill was hand-written outside p-cai1 pipeline, bypassing naming validation; CCR model ranking is a CTO/infrastructure decision, not a plugin-editing concern
**Rationale**: r-cai96 requires a number (N1 mandatory fail without one); `p-cto` is the correct domain for technical stack decisions
**Alternatives rejected**: `p-cai` namespace (wrong domain), no rename (would fail all evaluators)
**Implications**: CTO-domain skills (ccr, infra, stack decisions) use `p-cto` prefix; next available is `p-cto6`

## [2026-04-18] — config.local.yaml moved to .gitignore

**Decision**: Add `config.local.yaml` to `.gitignore` and untrack from git in tne-plugins
**Context**: Navigator auto-updates this file every session (intro_count, last_session), making it perpetually dirty; pre-commit was stashing it before running bats, causing exit 2 failures after 19+ stash accumulations
**Rationale**: Local session state should never be git-tracked; `.nav-cache.json` was already gitignored, `config.local.yaml` should follow the same pattern
**Alternatives rejected**: Committing the file on each session (noise in history), adding pre-commit exception (masks root cause)
**Implications**: Any new auto-managed local state files (session caches, last-seen markers) must be added to .gitignore before first commit

## [2026-05-10] — setsid over nohup for session-persistent sidecars

**Decision**: Use `setsid bash -c "cmd </dev/null >>log 2>&1" &>/dev/null &` for LiteLLM in session hook, not `nohup`
**Context**: Claude Code sends SIGTERM to child processes when a bash tool call exits; LiteLLM was dying on every tool call. `nohup` only protects against SIGHUP (terminal disconnect), not SIGTERM from parent process group
**Rationale**: `setsid` creates a new process session detached from the parent's process group — survives both session-end and tool-call exit
**Alternatives rejected**: `nohup` (wrong signal), `disown` (only disowns from shell job table, still in same process group)
**Implications**: All session-persistent sidecars in hooks should use `setsid`, not `nohup`

## [2026-05-10] — Hook .sh files use kebab-case, not snake_case

**Decision**: All hook files (`.sh` and `.py`) use kebab-case filenames — enforced by r-cai-fleet98 Principle I
**Context**: Two hook files were named with underscores (`session_start_cio_services.sh`) violating the hook naming formula
**Rationale**: The Principle I formula (`<event>-<cxo>-<description>.<ext>`) is all-kebab; `.py` hook files are not importable modules so snake_case is never required
**Alternatives rejected**: snake_case for `.sh` (violates Principle I), snake_case for `.py` hooks (they're hooks not modules)
**Implications**: Any new hook file must use hyphens throughout regardless of extension; r-cai-fleet98 Principle I is the enforcement gate

<!-- delta merge @ 2026-04-25 11:14 UTC -->

- _(decision | 2026-04-18)_ **CCR Arena Profiles Feature Design**
  Designed p-cto6-arena-ccr-models skill and p-cto5 improvements to add live testing and profile switching.
- _(decision | 2026-04-17)_ **Resolved rebase conflicts by accepting main branch versions**
  Used checkout --theirs strategy to accept upstream changes for documentation and plugin config files

<!-- delta merge @ 2026-05-10 21:12 UTC -->

- _(decision | 2026-05-10)_ **Multi-tier evaluation framework with philosophical grounding**
  Defined four conceptual levels (ethics, ethos, prothesis, praxis) with tailored evaluation pyramids and council tiers
- _(decision | 2026-05-10)_ **Canonical service lifecycle terminology aligned with systemd and launchd standards**
  Service lifecycle now uses standard Unix terms: load, start, stop, unload with kill as emergency-only last resort
- _(decision | 2026-05-10)_ **Ethos Pyramid Feature Specification Documented**
  Comprehensive design for self-organizing, bidirectionally-propagating governance system captured for p-cpo4 implementation
- _(decision | 2026-05-10)_ **Ethos Pyramid Reorganization and Dynamic Evaluation System**
  Design for bidirectional ethos propagation, eval pyramid for ethics/ethos, and self-organizing watchdog integration

<!-- delta merge @ 2026-05-10 21:25 UTC -->

- _(decision | 2026-05-10)_ **Four-tier knowledge hierarchy architecture defined**
  Data organized across in-memory cache, file-based storage, knowledge graphs/databases, and knowledge tapestry with increasing generality.

<!-- delta merge @ 2026-05-11 17:10 UTC -->

- _(decision | 2026-05-10)_ **Canonical LiteLLM launcher to fix port 4000 race condition**
  Created architectural plan for shared start-litellm.sh script to eliminate duplicate launch logic

<!-- delta merge @ 2026-05-12 10:12 UTC -->

- _(decision | 2026-05-11)_ **Decided lms/vendor/model naming convention for LMStudio models in litellm**
  Established namespace-safe naming scheme using directory hierarchy to prevent cloud model collisions
- _(decision | 2026-05-11)_ **LiteLLM stop hook intentionally removed to make it persistent across sessions**
  stop-cai-litellm.sh removed from dispatcher because killing litellm on session close broke shared proxy for concurrent sessions

<!-- delta merge @ 2026-05-21 02:45 UTC -->

- _(decision | 2026-05-11)_ **Decided lms/vendor/model naming convention for LMStudio models in litellm**
  Established namespace-safe naming scheme using directory hierarchy to prevent cloud model collisions
- _(decision | 2026-05-11)_ **LiteLLM stop hook intentionally removed to make it persistent across sessions**
  stop-cai-litellm.sh removed from dispatcher because killing litellm on session close broke shared proxy for concurrent sessions
- _(decision | 2026-05-10)_ **Canonical LiteLLM launcher to fix port 4000 race condition**
  Created architectural plan for shared start-litellm.sh script to eliminate duplicate launch logic

## [2026-05-21] — cliproxyapi default port is 8317 not 8080

**Decision**: Set CLIPROXYAPI_PORT=8317 in include.ai.mk
**Context**: ai-warn-bridges checked :8080 but cliproxyapi binds :8317 per /opt/homebrew/etc/cliproxyapi.conf
**Rationale**: Port must match the config file default; checking wrong port caused false "bridge down" on every make ai run
**Alternatives rejected**: Changing cliproxyapi.conf to 8080 — would break existing running instances
**Implications**: Any litellm config referencing cliproxyapi must use port 8317

## [2026-05-21] — claude-code-proxy kimi bridge start command

**Decision**: Use `PORT=$(KIMI_CLAUDE_PROXY_PORT) claude-code-proxy serve` not `claude-code-proxy kimi start`
**Context**: `kimi start` is not a valid subcommand — displays help and exits without binding a port
**Rationale**: `serve` is the only run command; port injected via PORT env var
**Alternatives rejected**: --port flag — not supported by claude-code-proxy serve
**Implications**: Any script starting the kimi bridge must use `PORT=3457 claude-code-proxy serve`

## [2026-05-21] — make ai-run depends on make ai

**Decision**: Added `ai-run: ai` as a Make dependency
**Context**: Users had to run make ai separately before make ai-run; easy to forget
**Rationale**: make is idempotent for already-running services; safe to call ai every time
**Alternatives rejected**: Checking port health inline in ai-run — less clean than make dependency graph
**Implications**: make ai-run is now the single entry point; make ai-auth still manual (interactive OAuth)

<!-- delta merge @ 2026-06-01 17:57 UTC -->

- _(decision | 2026-06-01)_ **cio-host Sub-Department Created for Compass Host Machine Management**
  OS-agnostic department established to manage local machine running Compass, separate from general p-cio cloud/IT functions.
- _(decision | 2026-06-01)_ **Created cio-host sub-department for OS-agnostic Compass host machine management**
  New sub-department separates local machine administration from general IT/cloud operations
- _(decision | 2026-06-01)_ **Spotlight indexing enabled by default, disabled only on demand for heavy workloads**
  AVG exclusion handles primary CPU drain; Spotlight only disabled explicitly for batch training or large builds

<!-- delta merge @ 2026-06-01 23:51 UTC -->

- _(decision | 2026-06-01)_ **CIO host machine skills consolidation planned**
  Planning to merge multiple CIO skills affecting host machine into single parameterized skill with fix script

## [2026-06-08] — Remove hardcoded GITHUB_TOKEN from shell configs and install scripts

**Decision**: Remove embedded GITHUB_TOKEN from ~/.bash_profile, ~/.zshrc, ~/ws/git/src/.envrc, and install-1password.sh
**Context**: Token was hardcoded in shell initialization files and version-controlled install scripts — a credential leak risk
**Rationale**: Credentials must be sourced from runtime resolution (1Password op://, gh auth, or env injection) not embedded in plaintext config files
**Alternatives rejected**: Keeping token in .envrc with restricted git (env file still visible; .envrc often committed)
**Implications**: Any credential needed at runtime must use `op run`, `gh auth token`, or explicit env injection — never hardcoded in shell profiles or install scripts

<!-- delta merge @ 2026-07-24 00:20 UTC -->

- _(decision | 2026-07-14)_ **Automation Preference Order Rule**
  Established r-cto-dev170 rule prioritizing CLI over API over MDM over UI-scripting for host automation.
- _(decision | 2026-07-13)_ **p-cio skill creation approach decided**
  Confirmed that new skill should be created as p-cio skill in tne-plugins using p-cai tool

## [2026-10-13] — Make 'security' required check always post

**Decision**: Removed the `paths:` filter on claude-security.yml's pull_request trigger; job always runs and internally gates the expensive Claude Security Analysis step behind a file-detection check.
**Context**: The required 'security' branch-protection check never posted for PRs not touching .sh/secret/credential/.env/install-1password files, permanently blocking merge without --admin (forced override on PR #257).
**Rationale**: Required checks must be postable on every PR; gating the expensive work internally preserves the cost-saving intent of the original paths filter without breaking branch protection.
**Alternatives rejected**: Removing 'security' from required checks (weakens protection); keeping paths filter and always admin-merging (tech debt, violates r-cai-fleet120-no-tech-debt).
**Implications**: Any future required check in this repo must avoid paths:/paths-ignore: filters on its trigger; gate expensive work inside the job instead.

- _(change | 2026-11-30)_ **Replace Proton with Nord suite in `install-vpn.sh`**
  **Rationale**: User directive to standardize on NordVPN/NordLocker/NordPass. Nord is now the default; Proton kept behind `-p` with a deprecation warning rather than deleted.
  **Alternatives rejected**: Deleting Proton code outright (loses easy rollback).
  **Implications**: `-n` flag removed; callers passing `-n` get "no flag". NordLocker has no Linux client; `nordpass` snap on Linux unverified.

## [2026-12-07] — Consolidate git-submodule-\*.sh into one verb-dispatch script

**Decision**: Replace 18 `git-submodule-*.sh` files (8 symlink aliases) with `git-submodule.sh <verb>`; remove old names with no shims.
**Context**: Overlapping scripts and aliases made it unclear which does a full submodule update; boilerplate duplicated across files.
**Rationale**: One entry point, one flag convention, one place to fix bugs; aliases were pure duplication.
**Alternatives rejected**: Keep aliases as shims (user wants them gone); keep 10 separate scripts (still ambiguous); merge `reset` into `fix` (destructive vs non-destructive).
**Implications**: External callers of old names break (parent `Makefile` line 35 needs `git-submodule.sh pull -v`).

## [2026-12-09] — install-sound.sh: SystemEQ (denzam tap) replaces eqMac

**Decision**: Install SystemEQ from tap `denzam/systemeq`; add BlackHole 2ch only when macOS < 14.4.
**Context**: User wants free OSS EQ; said BlackHole unnecessary on macOS 26+.
**Rationale**: Upstream README verified via GitHub: native Process Tap on 14.4+, BlackHole required on 13-14.3.
**Alternatives rejected**: Keep eqMac (user directive); gate at 26 (would needlessly install a driver on 14.4-25).
**Implications**: Third-party tap needs `brew trust` (Homebrew 6); CISO tap review pending. See cpo/cpo10-systemeq-feature-brief.md

## [2026-12-20] — Hand-translate READMEs; keep Veracrypt scripts unused

**Decision**: Hand-translate README to ES/JP/ZH/HI from English `README.md` for now; keep `secrets-*` and `veracrypt-*` scripts but do not use them; drop the zsh-branch `AGENTS.md` rule.
**Context**: Veracrypt deprecated in favor of 1Password; READMEs needed translations; the short `AGENTS.md` replaced the long `r-bin-workflow-source` rule.
**Rationale**: Hand translation avoids depending on a doc-gen translator until p-cpo/p-cto are fixed; keeping scripts avoids breaking existing users.
**Alternatives rejected**: nord-rosetta/automated translation (not needed now); deleting the scripts (user wants them kept).
**Implications**: Doc-gen README translation step deferred until p-cpo and p-cto are fixed.

## [2026-12-14] — Constructors/factories optional per department

**Decision**: Slot 0 (constructor) is optional; slots 1-3 mandatory. Model fleet on Python/Smalltalk/CLOS runtime classes; do not adopt C++ mandatory constructors.
**Context**: p-photo-darktable design; user noted constructors only matter when something sits below the class.
**Rationale**: Fleet creates classes at runtime; Rust treats constructors as optional capability; Java named static factories suit slot 0; ABC refuses instantiation of abstract classes.
**Alternatives rejected**: C++ mandatory/virtual-style constructors.
**Implications**: Update r-cai-fleet111 and p-cai-dept0 (CONSTRUCTOR=auto|true|false); doctor refuses to run abstract p-photo.

## 2026-12-22 Decision: department router is optional

- r-cai-arch186 Rule III: p-{role}1-route is for end users and discovery; callers that know an id call it directly. Routers still list only their own skills. Rationale: user direction; avoids a detour through routers.
- New peer department ccro (Chief Creative Officer) beside cco and cmo; cco not renamed.

## 2026-12-24 Decision: one model-call function, power opted into at the call site

- call_llm(role, prompt, timeout=None, \*, cwd=None, structured=False, allowed_tools=None, skill=None). No cwd means a stateless question; cwd means a task with tools; structured, allowed_tools and skill need cwd. Merged call_llm and call_llm_agent (PRs 6655 to 6657, 6696). Never claude -p; use the llm-cli router.

## 2026-12-25 Decision: runner is a category port with no default

- s-runner lists seven capabilities; adapters s-runner-gha and s-runner-blacksmith each implement a subset. No default or order: the workflow's runs-on picks the product. Write verbs (rerun-failed, set-spend-limit) carry confirm: true. Naming of s- skills now under separate analysis; PR 6701 may be renamed.

## 2026-12-22 Decision: ccro renamed cstudio

- Avoids the cco acronym clash with Chief Content Officer. Merged as PR 6628.

## 2026-12-27 plugin hygiene: report-only except uninstall

Decision: `fix` runs only `claude plugin uninstall`; cache versions, trash, enabledPlugins, agents and commands are report-only. Why: cache is read-only for hand edits (r-cai-arch95), other live sessions may use old versions, and there is no CLI prune. Alternative rejected: a script that deletes cache dirs itself. Keep-list: tne, claude-mem, frontend-design, pyright-lsp, typescript-lsp. Hookify rejected in favour of EthosInject.

## 2026-12-29 Decision: drop require-tool-merge as a required check on tne-plugins

- Removed it from required status checks on tne-ai/tne-plugins main (user-approved, that setting only). Why: it was a label check that anyone can satisfy; the stamp it protected moved into the PR (#4477, #4479); graph and KTAP state is local and gitignored, so a web merge does not change it. Added by PR #2644 (richtong, 2026-06-08). Rejected: copying the workflow to src/sys/bin/app (sys PR #46 closed). Before and after protection JSON and the full write-up are in TNE-CONTEXT/require-tool-merge-removal-20261229.md and TNE-CONTEXT/branch-protection/.

<!-- delta merge @ 2026-12-29 15:45 UTC -->
<!-- delta merge @ 2026-12-29 02:36 UTC -->

- _(decision | 2026-12-29)_ **Rule-cluster PRs gated on taxonomy approval; no merges or renames until then**
  Task #88 plans one PR per rule cluster citing the design, and explicitly supersedes the scope of tasks #81 and #83.

<!-- delta merge @ 2026-12-29 15:44 UTC -->
<!-- delta merge @ 2026-12-29 01:25 UTC -->

- _(decision | 2026-12-29)_ **Rule-cluster PRs gated on taxonomy approval; no merges or renames until then**
  Task #88 plans one PR per rule cluster citing the design, and explicitly supersedes the scope of tasks #81 and #83.
- _(decision | 2026-12-28)_ **Plugin hygiene: report-only except uninstall, with recorded keep-list**
  Decided that the plugin-hygiene fix step only runs claude plugin uninstall; other cleanup stays report-only.
- _(decision | 2026-12-27)_ **ADR records why strength stays out of rule slugs**
  The rule-layers ADR now explicitly rejects putting MUST/SHOULD/MAY in the slug, citing mixed strengths and rename cost.

<!-- delta merge @ 2026-12-29 05:27 UTC -->

- _(decision | 2026-12-29)_ **Planned rollout of require-tool-merge check across all tne-ai repos**
  Task created to make the require-tool-merge check the default on every tne-ai repository, with per-repo protection changes gated on approval.
- _(decision | 2026-12-29)_ **Planned fix for cto-dev11-merge-pr.sh Phase 4b to remove --no-verify and hard-coded bypass vars**
  Phase 4b committed the chore PR with --no-verify and forced bypass env vars, leaving an unformatted CHANGELOG entry that fails the merge gate.

<!-- delta merge @ 2026-12-29 15:20 UTC -->

- _(decision | 2026-12-29)_ **Bypass Minimization policy added to ring privilege skill (user-directed, guard-system-redesign)**
  New section V of r-cai-arch169 caps bypasses to pipeline identity or a single human JOHN_WICK switch, freezing the bypass count.
- _(decision | 2026-12-29)_ **Stale plugin cache cleanup queued as task 84; deletion gated on live sessions closing and user confirmation**
  Plugin cache holds 41 stale folders (~5 GB); reload commands run after merges, and deletion waits for user confirmation per r-cai-arch95 read-only rule.
- _(decision | 2026-12-29)_ **Squash-only merge proposal for src, sys, bin, app queued as task 83, pending per-repo approval**
  All four repos currently allow squash, merge, and rebase; task 83 proposes squash-only and requires explicit approval per repo.
- _(decision | 2026-12-29)_ **ARCHITECTURE.semcomp.md fate left open; task 82 asks user to choose remove or regenerate**
  cto-dev11 semcomp still summarizes an old git-log table while pre-commit says semcomp sidecars are being retired; decision queued as task 82.
- _(decision | 2026-12-29)_ **Removed require-tool-merge job and merged-via-tool label logic in commit f873a08b72**
  Commit drops the require-tool-merge check from merge-policy and related tooling because it was removed from required status checks on main on 2026-12-29.

<!-- delta merge @ 2026-12-29 15:39 UTC -->

- _(decision | 2026-12-29)_ **Planned OPERATION=rebase-onto-new-main for repo doctor, per user request for item 3**
  A task was created to add a post-history-rewrite recovery operation to p-cto-dev22-repo-doctor, delivered as a PR that is not to be merged.
- _(decision | 2026-12-29)_ **Pushed git-hygiene-rule branch and opened PR to tne-ai/tne-plugins without merging**
  Branch edit/git-hygiene-rule-20261229 pushed to origin and PR opened against main, awaiting a go-ahead to merge.
- _(decision | 2026-12-29)_ **[user request] Ratchet removed from arch169 Section V; allowed_callers rule added as Not started**
  The observed session dropped the ratchet proposal because the pipelines lose their variables, so a ratchet would do nothing.
- _(decision | 2026-12-29)_ **Initial design plan accepted: git hygiene rule added as sibling to PR cohesion policy**
  Plan doc records the decision to add r-cto-dev-policy2-git-hygiene after the bin history rewrite exposed unique work on old-history branches and worktrees.
- _(decision | 2026-12-29)_ **Architecture doc records design decisions for git hygiene rule after bin history rewrite**
  ARCHITECTURE.md for r-cto-dev-policy2-git-hygiene explains why the rule moves unique work, guards checkout with git's own refusal, and requires named approval for duplicate deletion.
- _(decision | 2026-12-29)_ **Git hygiene policy r-cto-dev-policy2 created: seven principles for history rewrites and cleanup**
  New rule file defines how local main resets, branch deletions, and worktree removals must preserve unique work, as the user requested.
- _(decision | 2026-12-29)_ **Bypass Minimization policy added to ring privilege skill (user-directed, guard-system-redesign)**
  New section V of r-cai-arch169 caps bypasses to pipeline identity or a single human JOHN_WICK switch, freezing the bypass count.

## [2026-12-21] — Rebase first, force only with a named lease, retry the race

**Decision**: PR branches are updated by `git rebase origin/main` (no merge commit) and pushed with `--force-with-lease=<branch>`; bare `--force`/`-f` is never used. A branch that goes BEHIND while checks run is a normal race with other agents: rebase and push again, up to five times, then stop and report.
**Context**: #6584/#6585/#6588 went BEHIND repeatedly while CI ran because other agents merge to main constantly.
**Rationale**: Keeps PR history linear; the lease cannot clobber unseen pushes; bounded retries stop a loop from hiding a real conflict.
**Alternatives rejected**: Merge origin/main into the branch (adds merge commits); a new r- rule (duplicates r-cto-dev205); banning force-with-lease outright (rebase cannot be pushed without it).
**Implications**: r-cto-dev205 holds the rule. Allow rules still cover feat/_ not edit/_; r-cto-dev205 should become a liveInput-driven rule that learns from classifier denials (tasks #10, #13). Force-push approval covers rebase pushes to the named PR branch only.

<!-- delta merge @ 2026-12-23 05:01 UTC -->

- _(decision | 2026-12-23)_ **CMO routers redirected from renamed CCRO slugs to the CCRO router**
Rewrote routing rows in three CMO router skills to point at p-ccro1-route, and recorded that the CCRO router defers media, slides and image families until a later move.
<!-- delta merge @ 2026-12-23 00:16 UTC -->
- _(decision | 2026-12-22)_ **Port-vs-adapter classification now driven by port's adapters map**
  Replaced name-shape/lookup rule in the connection-tier spec: a skill is an adapter only if a port lists it in its adapters map.
- _(decision | 2026-12-22)_ **Port example in connection-tier spec binds adapters by id-to-slug map**
  Rewrote the s-msg-imessage port example so adapter IDs map explicitly to skill slugs, with default and per-capability order referencing those IDs.
- _(decision | 2026-12-22)_ **arch102 connection tier reframed as ports and adapters, replacing the backends list**
  Committed docs amendment: s- ports hold capabilities and default, per-access adapters hold auth, callers name the port.
- _(decision | 2026-12-22)_ **ARCHITECTURE.md documents s-\* port-and-adapter hexagon for external services**
  New "External Services — Ports and Adapters" section defines s-{category}-{product} naming, one-way-in vs hexagon layouts, and tier roles.
- _(decision | 2026-12-22)_ **Naming change pushed and opened as PR #6602**
  The s-{category}-{product} naming rule and one-skill-per-product model were pushed to origin and opened as an OPEN pull request against main in tne-ai/tne-plugins.
- _(decision | 2026-12-22)_ **Naming moved to s-{category}-{product} with one skill per product**
  Committed the arch102 naming change: new skills use s-{category}-{product}, endp{N} is retired, and legacy names stay valid until renamed.
- _(decision | 2026-12-22)_ **Law VI rewritten: s-\* skills named s-{category}-{product}, one skill per product**
  Replaced the bounded-system naming law in r-cai-arch-ports-adapters SKILL.md with the category-product scheme and a backends: model for multiple access paths.
- _(decision | 2026-12-22)_ **Connection skill naming moves to s-{category}-{product} with one skill per product**
  Replaced the endpoint-numbered naming section in r-cai-arch102-connection-tier SKILL.md with a category-product scheme and a backends: model for multiple access paths.
- _(decision | 2026-12-22)_ **Retire endpNN naming; one s- adapter per product with backends**
  Redesign of the s- connector naming: drop endp{N} and transport suffixes, consolidate iMessage into one skill with backend fallback.

<!-- delta merge @ 2026-12-23 01:25 UTC -->

- _(decision | 2026-12-23)_ **PR 316 perf, test coverage, and naming review delegated to async subagent**
  Launched a background agent to check PR 316 for missing bats tests, stale README/PROMPT.md entries, slow pre-commit hooks, and naming consistency.
- _(decision | 2026-12-23)_ **PR 316 security review delegated to async subagent**
  Launched a background agent to audit PR 316 for supply-chain pinning of uvx tools, command injection, secrets, and workflow permissions.
- _(decision | 2026-12-23)_ **PR 316 correctness review delegated to async subagent**
  Launched a background general-purpose agent to check PR 316 for references to deleted files, hook config breakage, and check-ai-ui.py logic errors.
- _(decision | 2026-12-23)_ **Real-world check of proposed cco-photo department verdict: FAIL, score 6**
  Verification of a proposed Chief Content Officer photo department found the reporting-line rule failed, with recommendations to waive it or re-home the department.

<!-- delta merge @ 2026-12-23 01:54 UTC -->

- _(decision | 2026-12-23)_ **PR #317 removes hardcoded personal and org values in favor of environment variables**
  The PR moves emails, domains, and 1Password vault names out of tracked scripts and into the user's .envrc, with bats guards to prevent regressions.

<!-- delta merge @ 2026-12-23 02:31 UTC -->

- _(decision | 2026-12-23)_ **PR 6609 opened for ccro department scaffold**
  Pull request #6609 was created against main to add the ccro department, deferring CMO skill moves and cross-routing fixes to separate PRs.
- _(decision | 2026-12-23)_ **CCRO root ethos rule established as department founding law**
Root ethos skill defines five principles for the Chief Creative Officer dept: read-only originals, reproducible exports, one house per asset type, in-department routing, and peer status.
<!-- delta merge @ 2026-12-24 06:03 UTC -->
- _(decision | 2026-12-24)_ **Task 46 now blocked by task 45 in the task list**
  The e-cio-connections10-contract-check evaluator build is sequenced after the r-cai-arch102 rule and checker PR.
- _(decision | 2026-12-24)_ **Task 48 now blocked by task 47 in the task list**
  The p- runner management skill and script build is sequenced after the runner s- skills build, completing a dependency chain from task 45 through 47 to 48.
- _(decision | 2026-12-24)_ **Task 47 now blocked by task 45 in the task list**
  The runner s- skills build is sequenced after the r-cai-arch102 rule and checker PR, which lands the runner category they depend on.
- _(decision | 2026-12-24)_ **Planned p- runner management skill and script, owner pending**
  Task 48 queued for a p- skill that detects spend-limit or pause blocks, reports usage, and proposes runner-label changes, with cto-dev ownership awaiting confirmation.
- _(decision | 2026-12-24)_ **Planned e-cio-connections10-contract-check evaluator for s- skills**
  Task 46 queued to build a GATE-style evaluator that checks s- skill contracts, lifecycle sections, and live probes.
- _(decision | 2026-12-24)_ **Planned r-cai-arch102 rule and checker revision as a separate PR**
  Task 45 queued to add a runner category, category-level s-runner port, lifecycle sections, and state store to the s- connection rule and checker.
- _(decision | 2026-12-24)_ **Planned update to s- skill design docs in PR 6633**
Task 44 created to let s- skills own a product-state store and link e- evaluators to it, replacing the "owns no data" wording.
<!-- delta merge @ 2026-12-24 05:16 UTC -->
- _(decision | 2026-12-24)_ **Task #30 created: git maintenance registration as a repo-hygiene.sh step**
  A task was opened to register git maintenance with the incremental strategy for src and its submodules, delivered as a new maintenance step in repo-hygiene.sh with dry-run first and a bats test.
- _(decision | 2026-12-24)_ **Task #29 created for src size audit; history rewrites gated on user approval**
  A size-audit task was opened under the cleanup goal (task #28), setting the per-module analysis plan and requiring user approval before any history rewrite.
- _(decision | 2026-12-24)_ **Monorepo maintenance research written to TNE-CONTEXT as a 16-task list**
  Consolidated sourced findings and a cadence-tagged maintenance task list saved to TNE-CONTEXT/monorepo-maintenance-research-20261223.md for the cleanup goal (task #28).
- _(decision | 2026-12-24)_ **Dept3 rename gets dry-run-first safety gates and explicit abort conditions**
  The safety-gates sidecar now requires a dry run and CONFIRM=true before the rename script applies changes, with defined abort and preservation rules.
- _(decision | 2026-12-24)_ **Task 33: add global OPERATION=rename to p-cai-dept3-manage**
  Planned a one-pass global department prefix rename, since the existing rename tool only renames skill slugs to canonical numbers.
- _(decision | 2026-12-24)_ **ccro department to be renamed cstudio, gated on PR #6622 merging first**
  Task 32 records the user decision to rename the ccro prefix to cstudio as one PR, with photo skill builds to follow.
- _(decision | 2026-12-23)_ **Scripted resolution plan for ARCHITECTURE.md conflicts: keep HEAD rows, rewrite u-\_ to u-\***
  A scratchpad script was written to resolve the five ccro/cco ARCHITECTURE.md git-log conflicts by keeping the HEAD side and applying main's u-\* rewrite, refusing any hunk that does not match.

<!-- delta merge @ 2026-12-24 05:26 UTC -->

- _(decision | 2026-12-24)_ **Rename PR planned to squash-merge with no admin override or AI attribution**
  Task 36 covers opening one PR for the ccro to cstudio rename, waiting for CI, squash-merging via cto-dev11-squash-merge, then removing the worktree.
- _(decision | 2026-12-24)_ **Real-world check task added for cstudio department name**
  Task 35 requires running e-cai-dept-real-world-check on cstudio, since it is not a standard CXO acronym and may be flagged.
- _(decision | 2026-12-24)_ **Follow-up task created for cstudio rename chart, registry, and catalogue regeneration**
  A new task (#34) tracks post-rename work to set the applications-chart office key, regenerate registry and catalogue, and check the contract suite.

<!-- delta merge @ 2026-12-24 05:44 UTC -->

- _(decision | 2026-12-24)_ **Task created for s-runner-blacksmith connector and p- management skill**
  A tracked task was opened to build a Blacksmith CI runner service connector and a skill to manage it, delivered as one PR pending merge approval.

<!-- delta merge @ 2026-12-24 05:52 UTC -->

- _(decision | 2026-12-24)_ **Planned refactor of git-submodule.sh verbs**
  Task #45 plans deduplicating the 2172-line git-submodule.sh by merging track into pull and reusing lib-git.sh, depending on the lib PR.
- _(decision | 2026-12-24)_ **Planned rename and refactor of git-hygiene scripts**
  Task #44 plans sourcing lib-git.sh, renaming two hygiene scripts with git-hygiene- prefixes, and fixing blank commit counts in the pointers step.
- _(decision | 2026-12-24)_ **Planned lib PR to centralize shared git helpers**
  Task #43 plans moving owned_repos, pr_via_worktree, and common option parsing into lib/lib-git.sh, with the lib PR landing before dependent bin PRs.
- _(decision | 2026-12-24)_ **Task created for s-runner-blacksmith connector and p- management skill**
  A tracked task was opened to build a Blacksmith CI runner service connector and a skill to manage it, delivered as one PR pending merge approval.

<!-- delta merge @ 2026-12-24 20:32 UTC -->

- _(decision | 2026-12-24)_ **Created worktree to add remote sweep to git-hygiene**
  Branched feat/hygiene-remote-sweep-20261224 from origin/main in a new bin worktree to automate PR cleanup inside git-hygiene.sh.
- _(decision | 2026-12-24)_ **Open tne-plugins PR triage written as read-only plan, nothing closed**
  Categorized 46 open PRs into active, dependabot close candidates, richtong decisions and others, pending per-PR checks.
- _(decision | 2026-12-24)_ **Remote branch sweep report written for tne-ai/bin, no branches changed**
  Created a read-only sweep document proposing KEEP, STALE, RECENT and UMB dispositions for each remote branch, pending human review.
- _(decision | 2026-12-24)_ **Task #31 scoped to add remote-branch sweep to git-hygiene.sh**
Git-hygiene task 31 now covers repo-hygiene steps plus a read-only-by-default remote-branch classification sweep.
<!-- delta merge @ 2026-12-24 22:12 UTC -->
- _(decision | 2026-12-24)_ **Production schedule for dev83 watchdog is registered, not crontabbed**
The dev83 sync-dev-branch fixture was renamed and rewritten so the expected answer names the registrar and bans crontab and claude -p.
<!-- delta merge @ 2026-12-26 18:31 UTC -->
- _(decision | 2026-12-26)_ **Research note relocated into a dedicated docs worktree instead of main checkout**
Per user direction to avoid writing to ./bin directly, the iMessage research note was moved into a new docs/imessage-research worktree branched from origin/main.
<!-- delta merge @ 2026-12-27 06:59 UTC -->
- _(decision | 2026-12-27)_ **arch101 rule rewritten from o-_ tool-tier to a-_ application-tier with one-door binding**
  Primary session replaced the o-_ qualifying-criteria rule with an a-_ rule binding each application to exactly one p-\* entry point, and replaced its fixtures with three new PASS/FAIL cases.
- _(decision | 2026-12-26)_ **Research note relocated into a dedicated docs worktree instead of main checkout**
  Per user direction to avoid writing to ./bin directly, the iMessage research note was moved into a new docs/imessage-research worktree branched from origin/main.

<!-- delta merge @ 2026-12-27 07:09 UTC -->

- _(decision | 2026-12-27)_ **Application-tier rule rewritten under CTO as r-cto-dev215; PR to open without merge**
The r-cai-arch101 application-tier rule was moved to a CTO-owned r-cto-dev215 rule, with a PR to be opened but not merged pending approval.
<!-- delta merge @ 2026-12-27 09:04 UTC -->
- _(decision | 2026-12-27)_ **Rule taxonomy layer order changed to goal > std > guide, matching NIST SP 800-12**
  User-confirmed order updates the proposal file; the earlier goal > guide > std contradiction is marked resolved.
- _(decision | 2026-12-27)_ **Rule taxonomy: generality and bindingness proposed as two independent axes**
  Round 4 research appended to the rule-taxonomy file, placing goal, std, guide, and c- constraint on generality and bindingness axes, with lex specialis still unchecked.
- _(decision | 2026-12-27)_ **Proposal revised: four rule-kind schemes use the same digits, and "never" maps to c- safety (6xx) not 8xx**
  The draft proposal was edited to correct the old-band mapping after reading the actual rule files, and to document the conflicting numbering schemes.
- _(decision | 2026-12-27)_ **Draft proposal replaces ethos number bands with four-layer rule naming: goal, guide, std, c-**
  A DRAFT proposal (not yet approved, nothing renamed) moves rule kind from numeric bands into spelled-out prefix layers checked by different mechanisms.
- _(decision | 2026-12-27)_ **Application-tier rule rewritten under CTO as r-cto-dev215; PR to open without merge**
  The r-cai-arch101 application-tier rule was moved to a CTO-owned r-cto-dev215 rule, with a PR to be opened but not merged pending approval.
- _(decision | 2026-12-27)_ **arch101 rule rewritten from o-_ tool-tier to a-_ application-tier with one-door binding**
Primary session replaced the o-_ qualifying-criteria rule with an a-_ rule binding each application to exactly one p-\* entry point, and replaced its fixtures with three new PASS/FAIL cases.
<!-- delta merge @ 2026-12-28 05:15 UTC -->
- _(decision | 2026-12-28)_ **Plugin hygiene: report-only except uninstall, with recorded keep-list**
  Decided that the plugin-hygiene fix step only runs claude plugin uninstall; other cleanup stays report-only.
- _(decision | 2026-12-27)_ **ADR records why strength stays out of rule slugs**
  The rule-layers ADR now explicitly rejects putting MUST/SHOULD/MAY in the slug, citing mixed strengths and rename cost.
- _(decision | 2026-12-27)_ **Skill naming standard adopted: seven ordered verbs replace numeric bands**
  Owner adopted ordered-verb skill naming on 2026-12-23, revised 2026-12-24; enforcement and renames not yet done.

- _(decision | 2026-12-29)_ **Claude permissions are layered: base in plugin defaults, dev in bin, personal never overwritten**
  Tools only append (union into permissions.allow), never remove or change. Dev rules stay narrow: no main, no bare force, no --admin. Rejected: dev rules in the plugin, per-repo .claude/settings.json, autoMode. ADR plans/2026-12-29-layered-permissions.md in tne-plugins (PR #6745).
- _(decision | 2026-12-29)_ **Append mode matches rules exactly, not fuzzily**
  Rules are permissions; fuzzy matching could silently change what is allowed. Cost: near-duplicates such as Bash(uv:_) and Bash(uv _) coexist; normalising is a later reviewed change.
- _(decision | 2026-12-29)_ **autoMode is not used; r-cto-dev205 rule 8 forbids it**
- _(decision | 2026-12-29)_ **OpenClaw is off by default in install-ai.sh; enable with -o**
- _(decision | 2026-12-29)_ **Retire the rich-nbin tracking branch once #39 merges**
  It served the single-person era; its two commits are covered by #39 or already on main.
- _(decision | 2026-12-29)_ **Guard redesign: one config, one engine, one caller identity; no ratchet; config named cai-guards.yaml (recommended, awaiting user)**
- _(decision | 2026-12-29)_ **Session-start worktree mandate lives in r-cai-ethos16 and a SessionStart hook, not CLAUDE.md**
- _(decision | 2026-12-29)_ **install-claude.sh is folded into install-ai.sh; settings arrive via plugin defaults at SessionStart**
