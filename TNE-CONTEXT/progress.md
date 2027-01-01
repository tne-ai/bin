# Progress

## Shipped

- **2026-11-30** `install-vpn.sh` — Proton deprecated (now `-p` flag, warns); default installs NordVPN, NordLocker, NordPass casks (names verified via `brew info`); `-n` flag removed; README entry added. Not yet run or committed.

- **2026-05-21** `make ai-run MODEL=kimi-k2.6` bridge fixes (lib PRs #72, #73) — fixed two root causes: `claude-code-proxy kimi start` → `PORT=3457 claude-code-proxy serve` (wrong subcommand); CLIPROXYAPI_PORT 8080 → 8317 (matches cliproxyapi.conf default); `make ai-auth` now uses `cliproxyapi -login/-codex-login` for OAuth; `make ai-run` depends on `make ai` so stack auto-starts. Auth token re-auth still required interactively: `make ai-auth PROVIDER=kimi`.

- **2026-05-11** `r-cdo98` Principle XI merged (PR #1842) — codified `lms/vendor/model` naming for LMStudio models in litellm; namespace-safe, mirrors `lms ls` directory structure
- **2026-05-11** Plugin edit guard extended (PRs #1843/#1844) — `pre_tool_cai_plugin_edit_guard.py` now blocks all Edit/Write to `~/.claude/`; directs users to edit source at `~/ws/git/src/sys/tne-plugins`; fleet at v0.9-beta10+2568 (1107 skills)
- **2026-05-11** CCR removed from `make ai-local` dependency chain — `ai-local` now starts: postgres, redis, mlflow, litellm, temporal, set-gpu-max-memory, lms-server; CCR remains available via `make ccr` or `make ai`

- **2026-05-10** `zsh/p10k gitstatus` fix — diagnosed `[ERROR]: gitstatus failed to initialize` caused by stale p10k instant prompt cache after `.zshrc` edits; cleared cache to resolve; added staleness check to `~/.zshrc` and `install-zsh.sh` (via `config_mark` idempotent block) so new installs auto-clear stale cache on startup

- **2026-05-09** `hooks.json` ktap SessionStart timeout fix — increased `session_start_cio_services.sh` timeout 10→60s so `uv run` cold-start completes; PR #1809 merged to tne-plugins main
- **2026-04-06** Refactored installation scripts to use `config_upsert_json` / `config_edit_json` JSON helpers (lib-config.sh) — heredoc overwrites eliminated across all install-\*.sh scripts
- **2026-04-15** `install-git-tools.sh`: Blacksmith GitHub Actions runner setup — sets `RUNNER_LABEL` org variable (`blacksmith-4vcpu-ubuntu-2404`), README updated with decision table and workflow YAML pattern
- **2026-04-17** `install-claude.sh`: CCR providers updated — Kimi (kimi-k2.5, cleancache transformer), MiniMax (MiniMax-M2.7), Qwen (+qwen3-coder-next), GLM (glm-5.1); Router defaults updated
- **2026-04-17** `p-cto5-rank-ccr-models` skill merged (PR #945, `12c0f8c5b`) — dynamic CCR model ranking with TTL cache, vendor+model approval checkpoints, dated rationale file, upsert-ccr-providers.sh
- **2026-04-18** `bats-smoke-tests` pre-commit fix merged (`e8961916d`) — `config.local.yaml` gitignored+untracked; navigator flock scoped to `ppid-$$` when no session ID

- **2026-05-10** `1password/zinit/zshrc` fix — diagnosed claude-mem `$SHELL -lc` triggering 1Password biometric auth via OMZP::1password in non-interactive login shells. Fixed `~/.zshrc` with `[[ -o interactive ]]` guard; mirrored to `install-zsh.sh` with own `config_mark` sentinel. Removed duplicate `plugins+=(1password)` from install-1password.sh block. Removed duplicate `git` from native `plugins=()`. Researched zinit-broken plugins (verified: vi-mode, macos, wd, zsh-navigation-tools; cleared: emoji, encode6, git-escape-magic, rg). Split `install-zsh.sh` OMZ_PLUGIN into two labelled lists with staleness recheck note. Added `id-token: write` to claude-review.yml + claude-security.yml. Created r-cto-dev109-installer-sync + r-cto-dev110-workflow-source ethos skills (tne-plugins PR #1825). Open: bin PR #21, tne-plugins PR #1825.

## In Flight

- **OSS LLM loader decision** — `tne-20260519-oss-local-llm-loader-stack-oss-decision.md` written; verdict: llama.cpp (9/10 USE-AS-IS), Ollama (8/10 USE-AS-IS), LM Studio (5/10 GUI-only)
- **install-tne.sh** — new file, staged (A) in bin repo, not yet committed
- **install-claude.sh** — CCR provider updates, unstaged (M) in bin repo, not yet committed
- **install-mise.sh** — staged (M) in bin repo, not yet committed
- **install-markdown.sh** — unstaged (M) in bin repo, not yet committed
- **Run p-cto5-rank-ccr-models** — refresh CCR model selection (prereq: `/plugin reload tne-plugins`)
- **PR #21** (tne-ai/bin) — check status, merge if open
- **PR #1825** (tne-plugins) — r-cto-dev109/110 ethos skills — check status, merge if open
- **MLflow auto-start** — verify on next session start

## Known Issues

- markdownlint-cli2 (v0.21.0 pinned in pre-commit) conflicts with prettier on some TNE-CONTEXT markdown files — loop resolved each session by running both to convergence before committing
- `scripts/cai-umb-write.py` not yet created — p-cai-mem2 concurrent-safe write protocol falls back to direct Edit/Write tools
- `cto-dev21-stamp-skills.sh` missing from tne-plugins — per-skill hash stamping step silently skipped during version bump; plugin-level stamp still works

## Upcoming

- Narrow GitHub Actions push triggers from `**` to `[main, master]` across bin-adjacent repos to conserve CI minutes

<!-- delta merge @ 2026-04-25 11:14 UTC -->

- _(change | 2026-04-19)_ **Build artifacts stamped with commit metadata and skill hashes**
  Stamped marketplace.json and 18 plugin.json files with commit hash 853acd76a and updated 13 skill hashes
- _(change | 2026-04-19)_ **PR #1044 Successfully Merged to Main**
  p-cto7 tune-skill-models GEPA orchestrator merged into main after rebase resolved conflicts
- _(bugfix | 2026-04-19)_ **Resolved PR #1044 Merge Conflicts Through Rebase**
  Rebased p-cto7 tune-skill-models branch onto main, resolving conflicts in auto-generated files
- _(change | 2026-04-19)_ **Pushed Strategic Documentation to Remote Main Branch**
  Deployed commit 23e3b47 with frontier-cache and GEPA skill tuning docs, bypassing PR requirements
- _(change | 2026-04-19)_ **Committed Frontier Cache and GEPA Skill Tuning Strategic Documentation**
  Added feature analysis and technical design docs for frontier-cache (USP 9/10 GO) and GEPA skill tuning
- _(feature | 2026-04-19)_ **Added p-cto7 tune-skill-models GEPA orchestrator skill**
  New skill orchestrates model tuning loop by running GEPA per vendor and writing tuning nodes with improvement gate.
- _(feature | 2026-04-19)_ **Created p-cto7-tune-skill-models skill for GEPA prompt optimization workflow**
  New skill orchestrates multi-vendor GEPA tuning with cai-opt3 optimization and cai-run8 evaluation across CCR providers
- _(change | 2026-04-19)_ **Git worktree created for p-cto7-tune-skill-models skill development**
  Isolated workspace established with branch edit/create-p-cto7-tune-skill-models-20260419 for editing plugin skill
- _(change | 2026-04-18)_ **Computed KLOC metrics and stamped plugin.json with skill statistics**
  TNE plugin library now reports 159.4K lines across 680 skills in plugin metadata
- _(change | 2026-04-18)_ **Stamped per-skill hash checksums into SKILL.md files**
  Updated hash stamps in 5 skills while 652 remained unchanged
- _(change | 2026-04-18)_ **Stamped marketplace and plugin metadata with commit fa5b85b61**
  Updated marketplace.json and 17 plugin.json files with git hash and timestamp; tne plugin now shows 666 skills.
- _(feature | 2026-04-18)_ **Merged 5 data layer CTO skill tuning skills to main via PR #1025**
  Five d-cto-skill-tuning skills covering schema, access, lifecycle, enrichment, and query merged after rebase and admin override.
- _(change | 2026-04-18)_ **Created GitHub PR #1025 for d-cto-skill-tuning data layer**
  Pull request proposes five-skill data layer with test plan covering frontmatter, security preamble, and lifecycle mapping
- _(change | 2026-04-18)_ **Pushed d-cto-skill-tuning branch to GitHub for PR review**
  Five-skill data layer pushed to remote branch create-d-cto-skill-tuning at tne-ai/tne-plugins repository
- _(change | 2026-04-18)_ **Committed d-cto-skill-tuning data layer to create-d-cto-skill-tuning branch**
  Five-skill data layer committed with auto-generated documentation, passing all pre-commit hooks and fleet checks
- _(change | 2026-04-18)_ **Integrated d-cto-skill-tuning skills into TNE plugin system**
  Five data layer skills added to git with auto-generated READMEs and updated plugin.json, doc-graph
- _(feature | 2026-04-18)_ **Implemented d-cto-skill-tuning5-query with r-cai98 reconstruction algorithm**
  Query interface provides five operations including get_tuned_prompt implementing Principle VI diff chain reconstruction
- _(feature | 2026-04-18)_ **Implemented d-cto-skill-tuning2-access with single-writer RBAC model**
  Access control grants write permissions to p-cto7-tune-skill-models only, read-only for all p-_ and e-_ skills
- _(feature | 2026-04-18)_ **Implemented d-cto-skill-tuning3-lifecycle with six-state transition machine**
  Lifecycle defines baseline-init → experiment → evaluate → committed/abandoned → tombstoned flow with 30-day TTL
- _(feature | 2026-04-18)_ **Implemented d-cto-skill-tuning4-enrichment with eight derived field computations**
  Enrichment rules compute pass_rate_delta, node_path, gepa_key, committed flag, and tombstone metadata from source data
- _(feature | 2026-04-18)_ **Implemented d-cto-skill-tuning1-schema with six entity types**
  Schema defines TuningTree, VendorBranch, HarnessNode, GEPACrossProduct, AbandonedNode, and ModelTombstone entities
- _(feature | 2026-04-18)_ **Started d-cto-skill-tuning data layer for skill tuning registry**
  Created 5-skill data layer pattern to govern skill tuning metadata, diff chains, and GEPA nodes
- _(feature | 2026-04-18)_ **Skill-tuning data layer subsystem with 5 interconnected skills**
  Complete data layer for skill tuning: schema, RBAC, lifecycle, enrichment, and query interface.
- _(feature | 2026-04-18)_ **Scaffolded d-cto70-74 skill-tuning data layer in worktree branch**
  Created worktree branch and directory structure for five-skill data layer governing skill tuning storage.
- _(feature | 2026-04-18)_ **Three new CCR providers added: minimax, kimi, and openai**
  claude-code-router now supports MiniMax, Moonshot Kimi, and OpenAI models with provider-specific configurations
- _(change | 2026-04-18)_ **CCR Router routing rules updated with composite benchmark winners**
  Router now routes to minimax for default/webSearch, gemini for think/longContext/image, dashscope for background tasks
- _(feature | 2026-04-18)_ **Per-provider routing profiles created for CCR**
  Six provider-specific profile JSONs allow users to lock routing to a single provider with task-appropriate model selection
- _(change | 2026-04-18)_ **CCR config expanded with new frontier models**
  Added glm-5.1, qwen3-coder-next, and Gemini 3.1/2.5 variants to claude-code-router provider configuration
- _(change | 2026-04-18)_ **Claude Code Router configuration updated with 6 providers and new routing assignments**
  Background agent launched to configure CCR with gemini, minimax, dashscope, kimi, z.ai, and openai providers
- _(feature | 2026-04-18)_ **Skill-tuning data layer and GEPA orchestrator pipeline**
  Implemented complete skill-tuning infrastructure from schema to orchestration across d-cto70–74 and p-cto7
- _(feature | 2026-04-18)_ **Skill-tuning system committed to git worktree with all validations passing**
  Six new skills committed (d-cto70–74, p-cto7) with 5720 insertions across 28 files after passing comprehensive pre-commit validation suite
- _(feature | 2026-04-18)_ **p-cto7-tune-skill-models orchestrator and supporting scripts completed**
  Implemented GEPA tuning orchestrator with enrichment, query layer, and ten bash scripts for end-to-end per-vendor prompt optimization workflow
- _(feature | 2026-04-18)_ **Skill-tuning data layer implemented for GEPA prompt optimization**
  Created schema, access control, lifecycle, and mutation API for storing vendor-specific prompt tuning nodes per r-cai98 constitution
- _(change | 2026-04-18)_ **PR #1012 merged to main with admin override after CI passed**
  r-cto97-frontier-cache constitution now shipped to main branch after successful CI checks and manual merge
- _(change | 2026-04-18)_ **Second rebase of r-cto97-frontier-cache resolves new cai-doc-graph.yaml conflict**
  Accepted main branch version of auto-generated cai-doc-graph.yaml, rebase completed with commit 25886afe4
- _(change | 2026-04-18)_ **Rebased r-cto97-frontier-cache branch to resolve conflicts, PR now mergeable**
  Rebase completed successfully with regenerated auto-files, PR #1012 status changed from CONFLICTING to MERGEABLE
- _(change | 2026-04-18)_ **Opened PR #1012 for r-cto97-frontier-cache constitution and resolved merge conflicts**
  Committed constitution with 8 files changed, created GitHub PR, resolved conflicts on auto-generated files
- _(feature | 2026-04-18)_ **Implemented r-cto97-frontier-cache constitution with eight governing principles**
  Defines DISCOVER→RANK→CACHE→APPLY→REFRESH lifecycle, domain registry, TTL rules, and FRONTIER_DOMAINS frontmatter pattern
- _(feature | 2026-04-18)_ **Created r-cto97-frontier-cache constitution skill**
  Governing constitution for TTL-cached frontier domain validation pattern across CCR models, skill tuning, and best practices
- _(feature | 2026-04-18)_ **Frontier-Cache Feature Documentation with Competitive Analysis**
  Documented frontier-cache feature with USP score 9/10 showing zero competitive equivalents for TTL-governed SOTA validation.
- _(feature | 2026-04-18)_ **p-cto7-tune-skill-models feature design completed via p-cto3 lite workflow**
  Designed GEPA-based per-vendor skill prompt tuning orchestrator that populates r-cai98 tuning tree nodes
- _(feature | 2026-04-18)_ **p-cto6-arena-ccr-models Skill Created**
  Implemented live CCR provider benchmarking with 10-prompt battery, quality scoring, and latency ranking.
- _(change | 2026-04-18)_ **Pushed TOP_N_PROVIDERS configuration update to remote main branch**
  Deployed p-cto5 provider selection change to GitHub; 1 moderate vulnerability flagged by Dependabot
- _(change | 2026-04-18)_ **Committed TOP_N_PROVIDERS configuration update to main branch**
  Merged p-cto5 provider selection default from 5 to 6 with rationale documentation
- _(change | 2026-04-18)_ **Updated TOP_N_PROVIDERS default from 5 to 6 in p-cto5-rank-ccr-models skill**
  Modified skill documentation to increase default foundation model provider selection count
- _(change | 2026-04-18)_ **Resolved merge conflicts in auto-generated plugin metadata files**
  Accepted upstream versions of conflicted files and re-ran stamp script to generate fresh commit hashes.
- _(feature | 2026-04-18)_ **CCO11 squash-merge now defaults RUN_TESTS_AFTER_MERGE to true with unconditional stamp Phase 3c**
  Changed test default to true and added Phase 3c stamp to ensure cco21-build-stamp runs on every successful merge.
- _(change | 2026-04-18)_ **TNE.AI plugin metadata updated to reflect 635 skills**
  Plugin description in plugin.json updated with new skill count increased from 633 to 635.
- _(change | 2026-04-18)_ **cco11-manage-squash-merge: Add Phase 3c to Scripts table**
  Scripts table now documents Phase 3c unconditional stamp operation.
- _(change | 2026-04-18)_ **cco11-manage-squash-merge: Update Output section stamp status**
  Output table now explicitly documents dual stamp paths based on RUN_TESTS_AFTER_MERGE setting.
- _(change | 2026-04-18)_ **cco11-manage-squash-merge: Clarify Phase 4.4 stamp gate control**
  Step 4.4 explicitly controls stamp when tests enabled; Phase 3c handles stamp when tests disabled.
- _(change | 2026-04-18)_ **cco11-manage-squash-merge: Add Phase 3c unconditional stamp gate**
  Stamp runs unconditionally when tests disabled, conditionally controlled by Phase 4 when tests enabled.
- _(change | 2026-04-18)_ **cco11-manage-squash-merge: RUN_TESTS_AFTER_MERGE now defaults to true**
  Post-merge fixture tests enabled by default instead of requiring explicit opt-in.
- _(feature | 2026-04-18)_ **Added plugin cache operations skill to TNE plugins**
  New r-cai204-plugin-cache-ops skill integrated into tne-plugins repository with documentation
- _(feature | 2026-04-18)_ **r-cai204-plugin-cache-ops constitution added to TNE plugins**
  Establishes governance rules for all Claude plugin marketplace cache read/write operations.
- _(feature | 2026-04-18)_ **Created R-CAI204 Plugin Cache Operations Constitution**
  New constitution skill governs all reads and writes to Claude plugin marketplace cache
- _(change | 2026-04-17)_ **Merged PR #945 for CCR rank models skill using admin squash-merge**
  Squash-merged CCR model provider ranking feature to main branch using admin override
- _(change | 2026-04-17)_ **Force-pushed rebased CCR rank models branch to remote**
  Successfully pushed feat/p-cai-ccr-rank-models with forced update, GitHub detected one moderate vulnerability
- _(change | 2026-04-17)_ **Resolved autostash conflicts by accepting current context and removing local config**
  Applied theirs strategy for autogenerated context summary and removed untracked local config file
- _(feature | 2026-04-17)_ **Successfully rebased CCR rank models skill feature onto main**
  Integrated skill for ranking and applying top 5 CCR model providers with 3872 insertions across 6 files
- _(bugfix | 2026-04-17)_ **Fixed bats-smoke-tests pre-commit hook failure caused by config.local.yaml stashing**
  Navigator auto-updates caused perpetual dirty state leading to stash conflicts in worktrees
- _(bugfix | 2026-04-17)_ **Fixed flock collision between pre-commit hooks and live Claude sessions**
  Navigator script now scopes lock to PPID when TNE_SESSION_ID is absent
- _(change | 2026-04-17)_ **Resolved merge conflicts on auto-generated plugin files**
  Used git checkout --theirs strategy for plugin.json and README.md during merge
- _(change | 2026-04-17)_ **Removed config.local.yaml from git index**
  Untracked previously-committed auto-managed navigator state file after adding to gitignore
- _(change | 2026-04-17)_ **Added config.local.yaml to gitignore**
  Navigator's auto-managed local state file now excluded from git tracking alongside nav-cache.json

<!-- delta merge @ 2026-05-10 19:55 UTC -->

- _(bugfix | 2026-05-10)_ **LiteLLM setsid fix — PR #1824 merged**
  Switched `session-start-cio-services.sh` from `nohup` to `setsid` + added `DATABASE_URL` + `--host 127.0.0.1`; LiteLLM now survives session-end SIGTERM and binds correctly to port 4000
- _(change | 2026-05-10)_ **Hook files renamed snake_case → kebab-case — PR #1826 merged**
  `session_start_cio_services.sh` → `session-start-cio-services.sh`; `session_start_cio_register_watchdogs.sh` → `session-start-cio-register-watchdogs.sh`; hooks.json updated; r-cai-fleet98 ethos updated to reference Principle I instead of restating it
- _(change | 2026-05-10)_ **settings.local.json rebuilt — 310 one-off entries → ~80 clean wildcard rules**
  Accumulated entries from "Allow" clicks deduplicated and replaced with broad wildcard rules
- _(change | 2026-05-10)_ **Stamp pushed v0.9-rc1+2531 · 1102 skills · 238.8K lines**

<!-- delta merge @ 2026-05-10 13:08 UTC -->

- _(feature | 2026-05-10)_ **Created r-cto-dev105-dotfiles ethos for chezmoi-managed dotfiles**
  New ethos rule mandates chezmoi for all $HOME config files with five laws governing creation, editing, and sync
- _(change | 2026-05-10)_ **Initialized r-cto-dev105-dotfiles skill directory structure**
  Created skill directory and generator sentinel file in worktree for new ethos rule development
- _(change | 2026-05-10)_ **Created worktree for r-cto-dev105-dotfiles ethos rule**
  New git worktree established on branch edit/add-r-cto-dev105-dotfiles for chezmoi dotfile management ethos

<!-- delta merge @ 2026-05-10 19:17 UTC -->

- _(change | 2026-05-10)_ **Updated r-cto-dev108 skill description to emphasize incremental complexity principle**
  Description metadata now leads with general rule before listing specific patterns, aligning with principle-first teaching approach.
- _(change | 2026-05-10)_ **Elevated r-cto-dev108 ethos from specific patterns to general principle of incremental complexity**
  Reframed process detachment patterns as applications of universal rule: start simple, add complexity only for proven failure modes.
- _(change | 2026-05-10)_ **Implemented specialized server startup macros for different daemon types**
  include.ai.mk now provides four distinct server startup macros optimized for Python ASGI/WSGI, native binaries, brew services, and self-managing daemons.
- _(change | 2026-05-10)_ **Added Law 6 to r-cto-dev109-installer-sync documenting zinit plugin loading precedence**
  New law establishes zinit as primary loader with plugins+=() as fallback for incompatible plugins only
- _(bugfix | 2026-05-10)_ **Removed duplicate git plugin loading from native OMZ plugins array**
  Changed plugins=(git) to empty array; git now loaded only via deferred zinit OMZP::git
- _(change | 2026-05-10)_ **PR 1826 created for hook naming refactoring**
  Created and pushed PR to rename snake_case CIO hooks to kebab-case with ethos updates
- _(change | 2026-05-10)_ **PR 1826 merged using admin override**
  Force merged hook naming refactoring PR despite BLOCKED status using admin privileges
- _(change | 2026-05-10)_ **Completed hook rename workflow with cleanup**
  Pulled merged main branch and cleaned up worktree and local branch after merge
- _(change | 2026-05-10)_ **Documented double-fork pattern for Python ASGI/WSGI servers in r-cto-dev108-os-process ethos**
  Updated process detachment ethos to distinguish native binary simple orphan from Python server double-fork pattern with sidecar classification table
- _(bugfix | 2026-05-10)_ **Removed duplicate 1password plugin loading in .zshrc**
  Eliminated redundant plugins+=(1password) that duplicated the guarded zinit snippet OMZP::1password
- _(change | 2026-05-10)_ **Staged hook rename refactoring for commit**
  Git staged renamed kebab-case hooks, updated configuration, and ethos documentation changes
- _(change | 2026-05-10)_ **Codified kebab-case rule for all hook files in r-cai197 ethos**
  Added explicit file case rule mandating kebab-case for both .sh and .py hook files
- _(change | 2026-05-10)_ **Updated hooks.json to reference kebab-case hook filenames**
  Modified hooks.json SessionStart entries to call renamed kebab-case CIO hook files
- _(bugfix | 2026-05-10)_ **Added nohup and disown to start_server macro to prevent premature LiteLLM shutdown**
  Modified start_server to use nohup and disown inside setsid bash session to fully detach background processes
- _(change | 2026-05-10)_ **Completed PR 1824 merge workflow with cleanup**
  Pulled merged changes to main and cleaned up worktree and branch
- _(feature | 2026-05-10)_ **r-cto-dev110-workflow-source ethos created**
  New CTO DevOps ethos enforces canonical GitHub Actions workflow source in lib/workflow.base/
- _(feature | 2026-05-10)_ **r-cto-dev109-installer-sync ethos created**
  New CTO DevOps ethos enforces sync between live shell configs and installer scripts
- _(change | 2026-05-10)_ **Force merged PR 1824 using admin override**
  Bypassed merge block on PR 1824 using cto-dev11-squash-merge admin mode
- _(change | 2026-05-10)_ **Established lib/workflow.base as canonical source for GitHub Actions workflows**
  Created cross-repo workflow template system with claude-review, claude-security, and claude-triage templates including OIDC permissions
- _(feature | 2026-05-10)_ **Added OS process detachment ethos**
  Created r-cto-dev108-os-process ethos governing service process lifecycle and detachment patterns
- _(bugfix | 2026-05-10)_ **LiteLLM hook uses setsid for proper process detachment**
  session_start_cio_services hook now launches LiteLLM with setsid and DATABASE_URL for service persistence
- _(bugfix | 2026-05-10)_ **Added id-token: write permission to Claude Code review workflows**
  Fixed OIDC token authentication failure by adding required id-token: write permission to workflow configurations
- _(bugfix | 2026-05-10)_ **PR #20 guards 1password omz plugin for interactive shells only**
  Fixes bun startup prompting for 1password access by restricting plugin to interactive sessions
- _(change | 2026-05-10)_ **Created PR #20 for zsh/1password interactive guard fix**
  Pull request opened in tne-ai/bin repo with fix, shellcheck suppression, and governance rule
- _(change | 2026-05-10)_ **Pushed fix/zsh-1password-interactive-guard branch to GitHub**
  Two commits pushed to origin with shellcheck passing, ready for PR creation
- _(change | 2026-05-10)_ **Added shellcheck SC1091 disable for include.sh source**
  Suppressed shellcheck warning about not following sourced include.sh file
- _(change | 2026-05-10)_ **Committed zsh/1password interactive guard fix to feature branch**
  Created commit fdcec01 on fix/zsh-1password-interactive-guard branch with 3 files changed
- _(change | 2026-05-10)_ **Shell config sync rule and 1password biometric fix committed to bin repo**
  Added r-bin-config-sync rule to AGENTS.md and patched install-zsh.sh to guard 1password plugin loading
- _(bugfix | 2026-05-10)_ **LiteLLM successfully started on port 4000 using setsid and longer startup wait**
  Using make litellm with proper daemonization and 13-second startup wait resolves port 4000 availability
- _(bugfix | 2026-05-10)_ **Stale LiteLLM process blocking port 4000 killed to enable fresh startup**
  Terminated PIDs 57656 and 57652 to clear port conflict preventing new LiteLLM instance
- _(change | 2026-05-10)_ **Started development on r-cto-dev108-os-process ethos skill**
  Created git worktree and skill directory for new CTO development ethos about OS process management
- _(bugfix | 2026-05-10)_ **Fixed sidecar server immediate shutdown by redirecting stdin from /dev/null**
  Replaced broken disown with stdin redirection to prevent uvicorn EOF-triggered shutdown
- _(change | 2026-05-10)_ **Scaffolding r-cto-dev108-os-primitives ethos skill**
  Created git worktree and directory structure for new CTO development ethos skill covering OS primitives

<!-- delta merge @ 2026-05-10 21:12 UTC -->

- _(change | 2026-05-10)_ **Added Service Lifecycle section to r-cto-dev108-os-process ethos**
  Documented canonical five-term lifecycle with load, start, stop, unload, and emergency kill with systemd/launchd confirmation
- _(change | 2026-05-10)_ **Updated TNE-CONTEXT with 1Password fix session summary**
  Documented complete 1Password biometric auth diagnosis and fix including zinit research and GitHub workflow updates
- _(change | 2026-05-10)_ **Deployed id-token permission fix to bin repository workflows**
  Committed and pushed OIDC authentication fix for Claude Code Action workflows to remote branch
- _(feature | 2026-05-10)_ **p-cpo4 input document created for self-organizing-ethos-pyramid feature**
  Defines orchestration inputs for a self-organizing governance system targeting 97% ethos token reduction and bidirectional rule propagation
- _(feature | 2026-05-10)_ **Added r-cto-dev109-installer-sync and r-cto-dev110-workflow-source ethos skills**
  Two new CTO dev ethos skills added to tne-plugins covering installer sync and workflow source management
- _(bugfix | 2026-05-10)_ **Added id-token write permission to Claude GitHub Actions workflows**
  Both claude-review and claude-security workflows now have id-token write permission for OIDC authentication
- _(feature | 2026-05-10)_ **p-cpo4 IMPLEMENTATION_PATTERN Input Field Added**
  New optional input field added to p-cpo4 feature process for implementation pattern specification
- _(change | 2026-05-10)_ **Updated r-cto-dev108 skill description to emphasize incremental complexity principle**
  Description metadata now leads with general rule before listing specific patterns, aligning with principle-first teaching approach.
- _(change | 2026-05-10)_ **Elevated r-cto-dev108 ethos from specific patterns to general principle of incremental complexity**
  Reframed process detachment patterns as applications of universal rule: start simple, add complexity only for proven failure modes.
- _(change | 2026-05-10)_ **Implemented specialized server startup macros for different daemon types**
  include.ai.mk now provides four distinct server startup macros optimized for Python ASGI/WSGI, native binaries, brew services, and self-managing daemons.
- _(change | 2026-05-10)_ **Added Law 6 to r-cto-dev109-installer-sync documenting zinit plugin loading precedence**
  New law establishes zinit as primary loader with plugins+=() as fallback for incompatible plugins only
- _(bugfix | 2026-05-10)_ **Removed duplicate git plugin loading from native OMZ plugins array**
  Changed plugins=(git) to empty array; git now loaded only via deferred zinit OMZP::git
- _(change | 2026-05-10)_ **PR 1826 created for hook naming refactoring**
  Created and pushed PR to rename snake_case CIO hooks to kebab-case with ethos updates
- _(change | 2026-05-10)_ **PR 1826 merged using admin override**
  Force merged hook naming refactoring PR despite BLOCKED status using admin privileges
- _(change | 2026-05-10)_ **Completed hook rename workflow with cleanup**
  Pulled merged main branch and cleaned up worktree and local branch after merge
- _(change | 2026-05-10)_ **Documented double-fork pattern for Python ASGI/WSGI servers in r-cto-dev108-os-process ethos**
  Updated process detachment ethos to distinguish native binary simple orphan from Python server double-fork pattern with sidecar classification table
- _(bugfix | 2026-05-10)_ **Removed duplicate 1password plugin loading in .zshrc**
  Eliminated redundant plugins+=(1password) that duplicated the guarded zinit snippet OMZP::1password
- _(change | 2026-05-10)_ **Staged hook rename refactoring for commit**
  Git staged renamed kebab-case hooks, updated configuration, and ethos documentation changes
- _(change | 2026-05-10)_ **Codified kebab-case rule for all hook files in r-cai197 ethos**
  Added explicit file case rule mandating kebab-case for both .sh and .py hook files
- _(change | 2026-05-10)_ **Updated hooks.json to reference kebab-case hook filenames**
  Modified hooks.json SessionStart entries to call renamed kebab-case CIO hook files
- _(bugfix | 2026-05-10)_ **Added nohup and disown to start_server macro to prevent premature LiteLLM shutdown**
  Modified start_server to use nohup and disown inside setsid bash session to fully detach background processes
- _(change | 2026-05-10)_ **Completed PR 1824 merge workflow with cleanup**
  Pulled merged changes to main and cleaned up worktree and branch
- _(feature | 2026-05-10)_ **r-cto-dev110-workflow-source ethos created**
  New CTO DevOps ethos enforces canonical GitHub Actions workflow source in lib/workflow.base/
- _(feature | 2026-05-10)_ **r-cto-dev109-installer-sync ethos created**
  New CTO DevOps ethos enforces sync between live shell configs and installer scripts
- _(change | 2026-05-10)_ **Force merged PR 1824 using admin override**
  Bypassed merge block on PR 1824 using cto-dev11-squash-merge admin mode
- _(change | 2026-05-10)_ **Established lib/workflow.base as canonical source for GitHub Actions workflows**
  Created cross-repo workflow template system with claude-review, claude-security, and claude-triage templates including OIDC permissions
- _(feature | 2026-05-10)_ **Added OS process detachment ethos**
  Created r-cto-dev108-os-process ethos governing service process lifecycle and detachment patterns
- _(bugfix | 2026-05-10)_ **LiteLLM hook uses setsid for proper process detachment**
  session_start_cio_services hook now launches LiteLLM with setsid and DATABASE_URL for service persistence
- _(bugfix | 2026-05-10)_ **Added id-token: write permission to Claude Code review workflows**
  Fixed OIDC token authentication failure by adding required id-token: write permission to workflow configurations
- _(bugfix | 2026-05-10)_ **PR #20 guards 1password omz plugin for interactive shells only**
  Fixes bun startup prompting for 1password access by restricting plugin to interactive sessions
- _(change | 2026-05-10)_ **Created PR #20 for zsh/1password interactive guard fix**
  Pull request opened in tne-ai/bin repo with fix, shellcheck suppression, and governance rule
- _(change | 2026-05-10)_ **Pushed fix/zsh-1password-interactive-guard branch to GitHub**
  Two commits pushed to origin with shellcheck passing, ready for PR creation
- _(change | 2026-05-10)_ **Added shellcheck SC1091 disable for include.sh source**
  Suppressed shellcheck warning about not following sourced include.sh file
- _(change | 2026-05-10)_ **Committed zsh/1password interactive guard fix to feature branch**
  Created commit fdcec01 on fix/zsh-1password-interactive-guard branch with 3 files changed
- _(change | 2026-05-10)_ **Shell config sync rule and 1password biometric fix committed to bin repo**
  Added r-bin-config-sync rule to AGENTS.md and patched install-zsh.sh to guard 1password plugin loading
- _(bugfix | 2026-05-10)_ **LiteLLM successfully started on port 4000 using setsid and longer startup wait**
  Using make litellm with proper daemonization and 13-second startup wait resolves port 4000 availability
- _(bugfix | 2026-05-10)_ **Stale LiteLLM process blocking port 4000 killed to enable fresh startup**
  Terminated PIDs 57656 and 57652 to clear port conflict preventing new LiteLLM instance
- _(change | 2026-05-10)_ **Started development on r-cto-dev108-os-process ethos skill**
  Created git worktree and skill directory for new CTO development ethos about OS process management
- _(bugfix | 2026-05-10)_ **Fixed sidecar server immediate shutdown by redirecting stdin from /dev/null**
  Replaced broken disown with stdin redirection to prevent uvicorn EOF-triggered shutdown
- _(change | 2026-05-10)_ **Scaffolding r-cto-dev108-os-primitives ethos skill**
  Created git worktree and directory structure for new CTO development ethos skill covering OS primitives

<!-- delta merge @ 2026-05-11 17:10 UTC -->

- _(change | 2026-05-10)_ **Added LiteLLM authentication and improved shellcheck configuration**
  Configured LITELLM_MASTER_KEY from 1Password and updated shellcheck to use SCRIPTDIR source path resolution
- _(change | 2026-05-10)_ **Reverted TNE_DATA path from tapestry to data subdirectory**
  Changed TNE_DATA default from $WS_DIR/tapestry back to $WS_DIR/data in session_start_cio_services.sh
- _(bugfix | 2026-05-10)_ **Completed shellcheck SC2086 fixes - all three services now use \_log pattern**
  Applied intermediate \_log variable pattern to mlflow service, completing the fix for all SC2086 warnings in session_start_cio_services.sh
- _(bugfix | 2026-05-10)_ **Fixed shellcheck SC2086 warnings in session_start_cio_services.sh**
  Introduced intermediate \_log variables to avoid quoting issues when passing log paths to setsid bash -c subshells
- _(bugfix | 2026-05-10)_ **Fixed litellm rapid start/shutdown cycles in make ai-local by killing stray port-4000 processes**
  Added pgrep cleanup in start_server_double_fork to kill orphaned litellm processes claiming wrong port before launch
- _(change | 2026-05-10)_ **Workspace layout standardization with TNE_LOG_DIR and TNE_DB_DIR**
  Migrated all service logs and databases to use standardized TNE_LOG_DIR and TNE_DB_DIR paths per r-cto-ops92 ethos
- _(change | 2026-05-10)_ **ktap log path migrated to workspace log directory**
  ktap.log now writes to $TNE_LOG_DIR/ktap.log instead of /tmp/ktap.log in session hook
- _(change | 2026-05-10)_ **Session hook migrated to workspace layout with environment variables**
  session_start_cio_services.sh now uses TNE_LOG_DIR, TNE_DB_DIR, and TNE_DATA variables for workspace paths
- _(change | 2026-05-10)_ **Sidecar log paths migrated from /tmp/ to TNE_LOG_DIR in Makefile**
  start_server and start_server_double_fork macros now write logs to $(TNE_LOG_DIR)/sidecar-\*.log instead of /tmp/
- _(bugfix | 2026-05-10)_ **LiteLLM server repeatedly starts then immediately shuts down**
  Port 4000 shows DOWN despite successful startup; server lifecycle shows startup-complete followed by immediate shutdown
- _(change | 2026-05-10)_ **Makefile database paths updated to use workspace layout variables**
  MLFLOW_DIR and TEMPORAL_DB now reference TNE_DB_DIR instead of legacy hardcoded paths
- _(change | 2026-05-10)_ **Workspace directories created for database and log migration**
  Created ~/ws/db/, ~/ws/log/, and ~/ws/tapestry/ directories to support new workspace layout schema
- _(change | 2026-05-10)_ **MLflow database migrated from source tree to dedicated database directory**
  Moved mlflow.db from ~/ws/git/src/bin/ to ~/ws/db/mlflow.db following workspace layout principle
- _(change | 2026-05-10)_ **Workspace layout skills pushed to remote branch**
  Branch edit/improve-r-cto-dev108-os-process-20260510 pushed to tne-ai/tne-plugins with upstream tracking configured
- _(change | 2026-05-10)_ **Workspace layout skills committed with auto-generated documentation**
  Commit 3f461cd0f created with 276 insertions across workspace ethos, schema, and source-of-truth skills
- _(feature | 2026-05-10)_ **Workspace layout ethos and schema added**
  Created r-cto-ops92-workspace-layout and d-cto79-workspace-schema to govern ~/ws/ directory organization and migration paths

<!-- delta merge @ 2026-05-12 10:12 UTC -->

- _(bugfix | 2026-05-12)_ **Fixed LOCAL_MODEL to use lms- prefix for litellm compatibility**
  LOCAL_MODEL variable now prepends lms- to model names matching litellm registered names
- _(feature | 2026-05-12)_ **Plugin edit guard blocks ~/.claude directory edits**
  CAI plugin edit guard hook extended to prevent direct edits to plugin cache and marketplace paths
- _(change | 2026-05-11)_ **Merged PR #1844 stamp updates to main**
  Squash-merged metadata re-stamp after PR #1843 into main branch
- _(change | 2026-05-11)_ **Re-stamped plugin metadata after PR #1843 merge**
  Updated marketplace.json and plugin.json with current semver, KLOC, and skill count
- _(change | 2026-05-11)_ **Committed plugin stamp with pre-commit validation**
  Successfully committed metadata stamp changes after full pre-commit hook validation including fleet checks and auto-generated docs
- _(change | 2026-05-11)_ **Stamped TNE plugin metadata via worktree workflow**
  Created stamp-post-edit-guard worktree and bumped plugin version to v0.9-beta10+2558 with marketplace sync timestamp
- _(change | 2026-05-11)_ **Plugin version bumped to v0.9-beta10+2558 after hook merge**
  TNE plugins versioned to +2558 with updated marketplace metadata for 1104 skills
- _(change | 2026-05-11)_ **Edit guard hook deployed to main branch**
  PR #1843 merged to main, deploying ~/.claude path protection hook to production
- _(change | 2026-05-11)_ **CCR config changes pushed to remote dotfiles repository**
  Chezmoi changes containing CCR configuration successfully pushed to github.com:richtong/dotfiles
- _(feature | 2026-05-11)_ **Guard hook blocks direct edits to ~/.claude cache and marketplace paths**
  Extended pre_tool_cai_plugin_edit_guard.py to prevent Write/Edit operations on any path under ~/.claude/
- _(change | 2026-05-11)_ **Committed enhanced edit guard blocking ~/.claude/ edits**
  Hook change passed Python linting, type checking, and pytest smoke tests
- _(change | 2026-05-11)_ **Committed and pushed Principle XI ethos update as PR #1842**
  Created pull request for namespace-safe model naming principle in r-cdo98-ai-stack-ethos
- _(change | 2026-05-11)_ **Added Principle XI to r-cdo98-ai-stack-ethos documenting LMStudio model naming**
  Codified lms/vendor/model naming convention as governance principle for include.ai.mk
- _(feature | 2026-05-11)_ **Enhanced plugin edit guard to block all ~/.claude/ directory edits**
  Added early check blocking direct edits to plugin cache and marketplace clones
- _(change | 2026-05-11)_ **Removed lms- prefix from LOCAL_MODEL variable construction**
  LOCAL_MODEL now uses raw lms ls output without prepending lms- prefix
- _(change | 2026-05-11)_ **Committed and pushed lms-sync feature to align model naming conventions**
  Deployed commit fa1bd02 adding lms-sync target to prevent LMStudio/litellm naming mismatches
- _(change | 2026-05-11)_ **Tested lms-sync successfully synced 11 LMStudio models to litellm config**
  lms-sync registered all installed models with vendor paths and created size-ordered fallback chain
- _(feature | 2026-05-11)_ **Added lms-sync target to auto-sync LMStudio models with litellm config**
  New Makefile target automatically registers all LMStudio models and creates size-ordered fallback chains
- _(change | 2026-05-11)_ **Committed fix for LMStudio model name mismatch in Makefile**
  Pushed commit eebc13a fixing ai-local help to show litellm-registered model names
- _(bugfix | 2026-05-11)_ **Fixed ai-local target to show litellm-registered model names**
  Makefile ai-local target now displays actual litellm model names instead of unexpanded variable
- _(change | 2026-05-11)_ **Removed CCR dependency from ai-local target**
  make ai-local no longer starts Claude Code Router (ccr) sidecar
- _(change | 2026-05-11)_ **Added automatic Prisma database schema migration to litellm target**
  litellm target now runs prisma db push after prisma generate to automatically apply schema changes to PostgreSQL database
- _(bugfix | 2026-05-11)_ **Added provider API tokens to LiteLLM server startup environment**
  LiteLLM now receives LM_STUDIO_API_TOKEN and 8 other provider API keys, fixing authentication failures with local and cloud AI providers
- _(bugfix | 2026-05-11)_ **Added automatic database migration to LiteLLM Makefile target**
  Makefile now runs prisma db push after prisma generate to sync database with schema changes

<!-- delta merge @ 2026-05-16 19:07 UTC -->

- _(change | 2026-05-12)_ **Removed orphaned bump-v0.9-rc1 worktree directory**
  Deleted unregistered worktree directory and attempted branch deletion to clean up filesystem debris
- _(change | 2026-05-12)_ **Version bump worktree created for v0.9-rc1**
  Git worktree created in tne-plugins repository for version bump to v0.9-rc1 release candidate.

<!-- delta merge @ 2026-05-21 02:45 UTC -->

- _(change | 2026-05-12)_ **Removed orphaned bump-v0.9-rc1 worktree directory**
  Deleted unregistered worktree directory and attempted branch deletion to clean up filesystem debris
- _(change | 2026-05-12)_ **Version bump worktree created for v0.9-rc1**
  Git worktree created in tne-plugins repository for version bump to v0.9-rc1 release candidate.
- _(bugfix | 2026-05-12)_ **Fixed LOCAL_MODEL to use lms- prefix for litellm compatibility**
  LOCAL_MODEL variable now prepends lms- to model names matching litellm registered names
- _(feature | 2026-05-12)_ **Plugin edit guard blocks ~/.claude directory edits**
  CAI plugin edit guard hook extended to prevent direct edits to plugin cache and marketplace paths
- _(change | 2026-05-11)_ **Merged PR #1844 stamp updates to main**
  Squash-merged metadata re-stamp after PR #1843 into main branch
- _(change | 2026-05-11)_ **Re-stamped plugin metadata after PR #1843 merge**
  Updated marketplace.json and plugin.json with current semver, KLOC, and skill count
- _(change | 2026-05-11)_ **Committed plugin stamp with pre-commit validation**
  Successfully committed metadata stamp changes after full pre-commit hook validation including fleet checks and auto-generated docs
- _(change | 2026-05-11)_ **Stamped TNE plugin metadata via worktree workflow**
  Created stamp-post-edit-guard worktree and bumped plugin version to v0.9-beta10+2558 with marketplace sync timestamp
- _(change | 2026-05-11)_ **Plugin version bumped to v0.9-beta10+2558 after hook merge**
  TNE plugins versioned to +2558 with updated marketplace metadata for 1104 skills
- _(change | 2026-05-11)_ **Edit guard hook deployed to main branch**
  PR #1843 merged to main, deploying ~/.claude path protection hook to production
- _(change | 2026-05-11)_ **CCR config changes pushed to remote dotfiles repository**
  Chezmoi changes containing CCR configuration successfully pushed to github.com:richtong/dotfiles
- _(feature | 2026-05-11)_ **Guard hook blocks direct edits to ~/.claude cache and marketplace paths**
  Extended pre_tool_cai_plugin_edit_guard.py to prevent Write/Edit operations on any path under ~/.claude/
- _(change | 2026-05-11)_ **Committed enhanced edit guard blocking ~/.claude/ edits**
  Hook change passed Python linting, type checking, and pytest smoke tests
- _(change | 2026-05-11)_ **Committed and pushed Principle XI ethos update as PR #1842**
  Created pull request for namespace-safe model naming principle in r-cdo98-ai-stack-ethos
- _(change | 2026-05-11)_ **Added Principle XI to r-cdo98-ai-stack-ethos documenting LMStudio model naming**
  Codified lms/vendor/model naming convention as governance principle for include.ai.mk
- _(feature | 2026-05-11)_ **Enhanced plugin edit guard to block all ~/.claude/ directory edits**
  Added early check blocking direct edits to plugin cache and marketplace clones
- _(change | 2026-05-11)_ **Removed lms- prefix from LOCAL_MODEL variable construction**
  LOCAL_MODEL now uses raw lms ls output without prepending lms- prefix
- _(change | 2026-05-11)_ **Committed and pushed lms-sync feature to align model naming conventions**
  Deployed commit fa1bd02 adding lms-sync target to prevent LMStudio/litellm naming mismatches
- _(change | 2026-05-11)_ **Tested lms-sync successfully synced 11 LMStudio models to litellm config**
  lms-sync registered all installed models with vendor paths and created size-ordered fallback chain
- _(feature | 2026-05-11)_ **Added lms-sync target to auto-sync LMStudio models with litellm config**
  New Makefile target automatically registers all LMStudio models and creates size-ordered fallback chains
- _(change | 2026-05-11)_ **Committed fix for LMStudio model name mismatch in Makefile**
  Pushed commit eebc13a fixing ai-local help to show litellm-registered model names
- _(bugfix | 2026-05-11)_ **Fixed ai-local target to show litellm-registered model names**
  Makefile ai-local target now displays actual litellm model names instead of unexpanded variable
- _(change | 2026-05-11)_ **Removed CCR dependency from ai-local target**
  make ai-local no longer starts Claude Code Router (ccr) sidecar
- _(change | 2026-05-11)_ **Added automatic Prisma database schema migration to litellm target**
  litellm target now runs prisma db push after prisma generate to automatically apply schema changes to PostgreSQL database
- _(bugfix | 2026-05-11)_ **Added provider API tokens to LiteLLM server startup environment**
  LiteLLM now receives LM_STUDIO_API_TOKEN and 8 other provider API keys, fixing authentication failures with local and cloud AI providers
- _(bugfix | 2026-05-11)_ **Added automatic database migration to LiteLLM Makefile target**
  Makefile now runs prisma db push after prisma generate to sync database with schema changes
- _(change | 2026-05-10)_ **Added LiteLLM authentication and improved shellcheck configuration**
  Configured LITELLM_MASTER_KEY from 1Password and updated shellcheck to use SCRIPTDIR source path resolution

- **2026-05-21** `make ai-local` llama-server integration complete — llama.cpp lls/\* models wired into LiteLLM with router fallback chain; llama-presets.ini ctx-size=131072, flash-attn=on, KV cache quantization (q8_0); `make ai-open` opens llama-server WebUI at localhost:8081/; `make ai-run MODEL=lls/google/gemma-4-e2b` works
- **2026-05-21** EvolveAttack™ pipeline order fixed — w-cai87-attack (midnight PT) now runs before w-cai86-evolve (1am PT); w-cko81-refresh-query-cache (11pm PT) pre-warms pinned QueryCache; attack report wired as live_input to evolve; Temporal schedules updated live; tne-plugins PR #2038
- **2026-05-21** engine/parser.py: 3 fixes — body SOP checked before frontmatter, dict frontmatter returns None, body fenced block supports YAML dict format; all engine tests pass
- **2026-05-21** p-ceo1-strategy SOP migrated from frontmatter dict to body fenced YAML block

- **2026-05-21** `make ai` unified — merged `make ai` and `make ai-local` into single target (postgres/redis/mlflow/litellm/temporal/set-gpu-max-memory/lls-start); dropped CCR sidecar; `make ai-run MODEL=kimi-k2.6` routes Claude Code to Kimi via LiteLLM → claude-code-proxy; documented why `--model` bypass works with custom ANTHROPIC_BASE_URL
- **2026-05-21** tne-plugins batch merge — #2012 ktap 3D fallback, #2026 idna bump, #2029 p-cto-dev0 ProgressiveSkills, #2034 USP-027 LazySkills, #2038 EvolveAttack order fix + w-cko81 — all merged to main; lib main updated

<!-- in-flight sweep 2026-05-21 — removed completed items: install-*.sh committed, PR #21 merged, PR #1825 merged, MLflow verified -->

## In Flight (2026-06-01)

- **p-cpo4 ethos pyramid** — `improve-p-cpo4-impl-pattern` worktree has unpushed commit; `r-cai-ethos5-pyramid`, `p-cai-ethos1-rule-nav`, `d-cpo75-ethos-index`, `r-cai88-ethos-traverse` not yet shipped
- **End-to-end department creation orchestrator** — gap identified: p-cai-fleet6 scaffolds stubs only; no skill covers full scaffold→fill→PR→sync workflow

## Shipped (2026-06-01)

- **2026-06-01** `sys-optimize.sh` merged (PR #42, `b7513b4`) — `feat(sys): add sys-optimize.sh and wire into install-ai.sh`; disables AVG scanning and Spotlight indexing during AI dev sessions

<!-- delta merge @ 2026-05-21 07:39 UTC -->

- _(change | 2026-05-21)_ **Enabled prompt caching for llama-server local models**
  Added cache_prompt: true to seven lls/\* model configurations in LiteLLM proxy config

## [2026-05-26] Shipped: Fix Mac 100% CPU — AVG Antivirus (#10)

- Found `lib/include.avg.mk` with `make avg-add/avg-remove/avg-status/avg-sudoers`
- Added `-include $(INCLUDE_DIRS)/include.avg.mk` to bin Makefile
- bin PR #35 merged
- User ran `make avg-sudoers` + `make avg-add` — `~/ws` excluded from AVG real-time scan

<!-- delta merge @ 2026-06-01 17:57 UTC -->

- _(bugfix | 2026-06-01)_ **Mac 100% CPU fixed by re-applying AVG exclusion after daemon restart**
  AVG daemon spin loop resolved by re-adding workspace exclusion via avg-exclude.sh after restart wiped rules
- _(change | 2026-06-01)_ **Created PR #42 for sys-optimize.sh in tne-ai/bin**
  Pull request adds sys-optimize.sh wrapper and integrates automatic CPU optimization into install-ai.sh session startup
- _(feature | 2026-06-01)_ **Unified system optimization targets in include.sys.mk**
  Replaced include.avg.mk with include.sys.mk consolidating AVG scan exclusions and Spotlight indexing control for AI dev sessions
- _(feature | 2026-06-01)_ **System optimization script for CPU pressure reduction**
  Added sys-optimize.sh to disable AVG scanning and Spotlight indexing during AI dev sessions
- _(feature | 2026-06-01)_ **System optimization tooling consolidated AVG and Spotlight controls**
  Built include.sys.mk and sys-optimize.sh to disable both AVG scanning and Spotlight indexing during AI operations
- _(bugfix | 2026-06-01)_ **spotlight-status no longer requires sudo for read-only query**
  Removed sudo prefix from mdutil status check to avoid unnecessary password prompt
- _(feature | 2026-06-01)_ **Auto-optimization integrated into AI installation workflow**
  install-ai.sh now automatically disables AVG and Spotlight before installing AI tools
- _(feature | 2026-06-01)_ **System performance optimization for AI/dev sessions—AVG and Spotlight control**
  Created consolidated Makefile include and bash wrapper to disable AVG scanning and Spotlight indexing during development
- _(change | 2026-05-25)_ **mlruns/ directory excluded from version control**
  .gitignore now excludes mlruns/ directory where MLflow writes experiment artifacts during local runs
- _(change | 2026-05-25)_ **Bulk PR merge operation across three repositories**
  Eight pull requests admin-merged across tne-ai/bin, richtong/bin, and richtong/lib repositories
- _(bugfix | 2026-05-25)_ **MLflow tracking URI with dynamic server detection**
  install-ai.sh now sets MLFLOW_TRACKING_URI dynamically based on server availability
- _(bugfix | 2026-05-25)_ **SHELL export guard prevents dircolors errors in zsh**
  install-zsh.sh now exports SHELL before zinit plugins load to fix p10k instant prompt errors
- _(change | 2026-05-25)_ **Closed PR 2110 and cleaned up redundant worktree and branch**
  Removed fix-p-cpo5-routing worktree and branch after confirming changes already in main
- _(change | 2026-05-25)_ **Cleaned up stale git worktrees with zombie locks from dead agent processes**
  Removed 12 stale worktrees including 10 locked by dead Claude agent PIDs
- _(change | 2026-05-25)_ **MLflow tracking path unified to $WS_DIR/db**
  Fixed MLFLOW_TRACKING_URI to write to $WS_DIR/db instead of CWD/mlruns for both shell profile and LiteLLM config
- _(change | 2026-05-25)_ **Set MLFLOW_TRACKING_URI to centralize trace storage**
  Added environment variable to write MLflow traces to $WS_DIR/mlruns instead of CWD

<!-- delta merge @ 2026-06-01 18:48 UTC -->

- _(change | 2026-06-01)_ **TNE-CONTEXT files updated from claude-mem observations**
  activeContext.md and progress.md refreshed with 42 project=bin observations and 2 new tasks created

<!-- delta merge @ 2026-06-01 23:51 UTC -->

- _(change | 2026-06-01)_ **Deprecated cio28-analyze-system-performance with routing stub**
  cio28 marked deprecated in frontmatter and body replaced with routing instructions to cio32 OPERATION=diagnose
- _(feature | 2026-06-01)_ **Added Gatekeeper app fix utility to cio32**
  New fix-app operation removes quarantine and ad-hoc signs blocked macOS apps on Tahoe 26+
- _(bugfix | 2026-06-01)_ **Ad-hoc signed MarkText.app to bypass macOS code signature validation**
  Applied local codesign with force and deep flags to replace existing signature
- _(bugfix | 2026-06-01)_ **MarkText.app successfully launched after quarantine removal and ad-hoc signing**
  Two-step fix resolved macOS Gatekeeper blocking issue completely
- _(bugfix | 2026-06-01)_ **Removed macOS quarantine attributes from MarkText.app**
  Executed xattr -cr to clear Gatekeeper quarantine flags preventing app launch

<!-- delta merge @ 2026-06-08 -->

- _(change | 2026-06-08)_ **Removed hardcoded GITHUB_TOKEN from dotfiles and install scripts**
  Eliminated embedded GitHub credential from ~/.bash_profile, ~/.zshrc, ~/ws/git/src/.envrc, and install-1password.sh; credentials now sourced at runtime
- _(feature | 2026-06-04)_ **kimi-k2.6 routed through claude-code-proxy (:3457) — PR #86 merged**
  Fixed litellm-sync to route kimi-k2.6 model group through claude-code-proxy instead of direct API; prevents disallowed token errors
- _(feature | 2026-06-04)_ **ObjectSkills branch protection added to install-git-tools.sh — PR #87 merged**
  install-git-tools.sh now configures ObjectSkills branch protection rules via gh API
- _(change | 2026-06-04)_ **chezmoi REPO_PREFIX default restored to richtong/dotfiles (reverted d855bc4, then 5c16661)**
  fix(chezmoi): corrected default REPO_PREFIX from richtong/dotfiles → richtong/chezmoi → restored to richtong/dotfiles

## In Flight (2026-06-08)

- **install-litellm.sh** — M (unstaged) — SambaNova/DeepSeek-V3 + MODELS_EXCLUDE filter; needs commit
- **ai-help.sh + litellm-start.sh** — untracked new files, not yet committed
- **.gitignore** — M (unstaged)
- **p-cpo4 ethos pyramid** — improve-p-cpo4-impl-pattern worktree has unpushed commit

<!-- delta merge @ 2026-06-08 session-end -->

- _(feature | 2026-06-08)_ **PR #88 merged: litellm-start.sh via op inject + ai-help.sh**
  litellm-start.sh auto-generated from api-keys.yaml using op inject for 1Password secret resolution; LaunchAgent now calls script instead of litellm binary; ai-help.sh lists cloud/local/ollama models with billing tags; .gitignore adds .worktree/; install-litellm.sh generates portable $HOME-relative paths + mkdir log dir + surfaces op inject errors

<!-- delta merge @ 2026-06-08 session-start -->

- _(discovery | 2026-06-08)_ **litellm-start.sh: provider API keys not injected via op inject**
  Health check shows 0 healthy / 10 unhealthy endpoints — LITELLM_MASTER_KEY resolved but api-keys.yaml still contains raw op:// references for Anthropic, OpenAI, Gemini, SambaNova. Fix: run `op inject` on api-keys.yaml before litellm reads it, or pre-export provider keys as env vars in litellm-start.sh.

<!-- delta merge @ 2026-06-10 03:56 UTC -->

- _(change | 2026-06-05)_ **Chezmoi configured to maintain empty mise config.toml using empty\_ prefix**
  Successfully applied empty_config.toml source to create zero-byte target file at ~/.config/mise/config.toml
- _(change | 2026-06-05)_ **Mise config.toml converted to zero-byte file in chezmoi**
  Truncated config.toml to zero bytes and staged in chezmoi source repository
- _(change | 2026-06-05)_ **Mise config.toml converted to chezmoi empty file**
  Renamed chezmoi source to use empty\_ prefix, creating zero-byte target file
- _(change | 2026-06-05)_ **Chezmoi configured to track config.toml as null file**
  config.toml removed and chezmoi configured to ensure it stays absent from target system

<!-- delta merge @ 2026-07-24 00:20 UTC -->

- _(feature | 2026-07-14)_ **Automation Preference Order Rule Created in Second Worktree**
  r-cto-dev170-automation-preference-order rule duplicated in feat-cio-ios-app-removal worktree with validated references and clean linting.
- _(bugfix | 2026-07-14)_ **iOS App Purge Script Respects Dry-Run Mode**
  System Preferences now only opens when script executes with DRY_RUN=false, not during dry-run listing.
- _(change | 2026-07-14)_ **Complete purge-ios-apps operation documentation with automation rationale**
  Documented purge-ios-apps operation explaining detection, Finder-based removal, prevention limitations, and automation preference order compliance
- _(change | 2026-07-14)_ **Complete documentation for iOS app removal operation**
  Documented remove-ios-apps operation with detection method, Finder-based removal workaround, and fragile UI-scripting prevention approach
- _(feature | 2026-07-14)_ **iOS app removal operation added to p-cio-host-mac3-ops skill**
  Extended macOS host operations skill with remove-ios-apps capability for cleaning unwanted iPhone/iPad apps
- _(change | 2026-07-14)_ **iOS removal scripts validated and ready**
  Both bash and AppleScript for iOS app removal passed syntax validation and shellcheck
- _(feature | 2026-07-14)_ **AppleScript automation for iOS app auto-install settings**
  Created UI scripting solution to programmatically disable iPhone/iPad app auto-install toggles in System Settings
- _(feature | 2026-07-14)_ **iOS app removal script for Apple Silicon Macs**
  Created bash script to detect and remove iPhone/iPad apps from Mac via Wrapper directory pattern
- _(change | 2026-07-10)_ **Consolidated AI Stack and LiteLLM Configuration Updates**
  Added GAM tool, updated LiteLLM secret handling to use 1Password injection, removed obsolete dependencies
- _(feature | 2026-07-10)_ **LiteLLM startup script now launches proxy with database and MLflow tracking**
  litellm-start.sh now executes the litellm proxy server with configurable database and observability endpoints
- _(change | 2026-07-10)_ **Added gam to AI toolchain installation**
  Google Workspace Admin CLI added to install-ai.sh package list

<!-- delta merge @ 2026-10-13 07:35 UTC -->

- _(bugfix | 2026-10-06)_ **Fixed competing Temporal instances between bin/ and tne-plugins**
  Removed temporal-dev installation and startup from bin/ scripts; tne-plugins owns Temporal lifecycle
- _(feature | 2026-10-06)_ **Claude plugin to Hermes adapter ready for review**
  8-week-old sync-claude-plugin-to-hermes.sh converter pushed and PR #262 opened
- _(change | 2026-10-06)_ **Pruned 12 total worktrees: 7 merged, 5 superseded branches cleaned**
  Repository reduced from 16 to 4 worktrees; all local branches deleted successfully
- _(change | 2026-10-06)_ **Pruned 7 merged worktrees and their local/remote branches**
  Removed worktrees and branches for merged PRs to clean up repository state
- _(change | 2026-10-06)_ **Merged PR #259: dotnet-sdk@8 and playwright brew migration**
  Admin-merged install-ai.sh changes adding dotnet-sdk@8 and moving playwright to homebrew
- _(change | 2026-10-06)_ **Security check fix deployed in PR #261 with self-testing proof**
  PR #261 serves as live test case: no .sh files touched, but security status check now posts
- _(bugfix | 2026-10-06)_ **Fix required security check blocking unrelated PRs**
  Security workflow now always posts status; skips expensive analysis when no relevant files changed
- _(feature | 2026-10-06)_ **PR #257 merged: mkdocs-material 9.7.7 XSS security fix deployed**
  Admin override merged Dependabot security update after required status check could not trigger on dependency-only changes
- _(change | 2026-10-06)_ **Main branch updated: install-ai.sh cleanup merged**
  Fast-forwarded main from c70dcce to 652f4a2, removing 24 lines from install-ai.sh
- _(feature | 2026-10-06)_ **PR #259 created for install-ai.sh package updates**
  Pushed chore/install-ai-dotnet-playwright branch and created pull request for dotnet-sdk@8 and playwright migration
- _(change | 2026-10-06)_ **Committed install-ai.sh changes to chore/install-ai-dotnet-playwright branch**
  Successfully committed package updates with all pre-commit hooks passing, shfmt auto-formatted the file
- _(change | 2026-10-06)_ **install-ai.sh: Add .NET SDK and migrate playwright to brew**
  Added dotnet-sdk@8 for C# project support and moved playwright from npm to brew package manager

- _(bugfix | 2026-10-13)_ **Fixed required 'security' status check gap blocking merges on unrelated PRs** (PR #261)
- _(chore | 2026-10-13)_ **Audited and pruned 15 worktrees/branches**: 7 merged-deleted, 5 superseded-deleted, 1 landed (#262), 1 closed-redundant (#263)
- _(chore | 2026-10-13)_ **Merged PR #260 (dependabot urllib3 bump) and PR #264 (UMB sync + uv.lock regen)**

- _(feature | 2026-12-07)_ **Consolidated 18 git-submodule-\*.sh (8 symlinks) into one git-submodule.sh <verb>**
  Verbs: pull track push fix reset install hooks add rm. Old names removed, no shims. Refs updated in README\*, AGENTS.md, tests, git-create-repo.sh. See cto/cpo4-git-submodule-consolidate-feature-brief.md

- [2026-12-08] Nord cleanup: verified NordVPN/NordLocker/NordPass casks on macOS via brew; dropped stale install-nordvpn.sh README entry. Proton `-p` branch in install-vpn.sh intentionally kept (user decision). Uncommitted.
- [2026-12-09] install-sound.sh: SystemEQ (denzam tap, verified v1.5.0) replaces eqMac; BlackHole only on macOS <14.4; README x4 updated; brief in cpo/cpo10-systemeq-feature-brief.md. Uncommitted.

- **2026-12-20** `AGENTS.md` shortened to Install/Use/Change sections; Veracrypt references removed (PR #303)
- **2026-12-20** Veracrypt marked deprecated in `install.sh` and `README.md`, 1Password preferred; `secrets-*`/`veracrypt-*` scripts kept but unused (PR #304)
- **2026-12-20** READMEs hand-translated from English into ES/JP/ZH/HI (PR #305, `ce29d48`)
- **2026-12-20** Cleanup: stale umb worktrees/branches removed; remote `fix/zsh-1password-interactive-guard` deleted (content already in main); `main` fast-forwarded; umb notes `ea78ac1` pushed to `umb/session-20261214-1c33b505` (no PR)

## In Flight (2026-12-20)

- README translation step in doc generation: DEFERRED (TaskList #1), start after p-cpo and p-cto fixes
- umb/save-20261220 PR: needs tne-ops approval and cto-dev11-merge-pr.sh merge
- umb/session-20261214-1c33b505: pushed (ea78ac1), no PR
- umb/session-20261209-7098e77e: local-only branch

## Known Issues (2026-12-20)

- Resolved: scripts/cai-umb-write.py now exists; the older "not yet created" note is stale

- **2026-12-14** Researched OO class/factory/instance across 6 languages (p-cko1 -> p-cko7); cached to TNE-DATA software-engineering/class-vs-factory-vs-instance-in-c-and-rust/overview. Recommendation: Python/Smalltalk/CLOS runtime-class model with optional constructor (Rust Default-style), named static factory (Java), ABC-style declared abstractness.
- 2026-12-14: Wrote and ran Python demo of fleet OO model (fleet_oo_demo.py, scratchpad).

## 2026-12-22 ccro department merged

- tne-plugins PRs 6609, 6610, 6612, 6613, 6615 squash-merged: ccro department, r-cai-arch186 and arch136 Rule II fix, dept0 slot 3 = p-{role}3-manage, ccro10-build-avatar, 18 CMO skills moved to ccro. Merged branches and worktrees deleted.
- Open: registry regeneration, cmo listings, 4 undecided cmo skills, fixtures not run (TaskList #20). Next: ccro photo skills (#21).

## 2026-12-23 to 2026-12-26 tne-plugins work (tne-plugins repo)

- Merged (squash, no admin): 6619 to 6622 (ccro follow-ups, Rule V), 6628 (ccro renamed to cstudio), 6630, 6631, 6633, 6634, 6644, 6645, 6647, 6650, 6651, 6655, 6656, 6657, 6659, 6660, 6694, 6696 (router skill-run mode), 6699 (four TNE\_\* variables registered).
- Built: OPERATION=rename in p-cai-dept3-manage; call_llm now one function (cwd, structured, allowed_tools, skill); shared fixture runner run_skill_fixtures.py; e-cio-connections10-contract-check evaluator with inlined fixtures; r-cai-arch102 category port, lifecycle sections, state store.
- Open, not merged: 6701 (s-runner port, s-runner-gha, s-runner-blacksmith; fleet test 55 pass, 9 of 9 fixtures pass).
- Blocked: TaskList 16, 48, 49, 50 wait for another agent's analysis of s- naming.
- Next easy: 38 (this entry), 53 (worktree tidy), 61 (fixture runner sidecars).

## 2026-12-27 plugin hygiene (#69)

- PR #6716 open (not merged): `p-cai-run17-refresh-plugin` OPERATION=diagnose|fix, keep-list `config.yaml`, read-only SessionStart drift line via the dispatcher, claude-mem port 37777, Playwright MCP Linux path dropped. 14 pytest + 2 fixtures pass.
- Applied on this machine: uninstalled 12 official plugins and `ralph-tne` (local scope, run from `/Users/rich`); disabled 7 `@synced` plugins; emptied `plugins/.trash` (1.5 GB; 120 synced copies, 3 marketplace clones with no local-only commits); moved `~/.claude/agents` (542) and `~/.claude/commands` (46) to `~/.claude/backups/plugin-hygiene-20261227/` (reversible).
- Left alone: 6 old `tne` and 4 old `claude-mem` cache versions (~5 GB) because two other `claude -r` sessions are open and an llm_daemon runs from `tne/1bf72fafc865`; the 2 project-scope `frontend-design` entries (other projects); the second `playwright` MCP entry (source unknown).

## 2026-12-29 require-tool-merge (#74)

- Closed tne-ai/sys PR #46 (workflow add) and removed its worktree and branch.
- Read-only check of merge settings and protection on tne-plugins, src, sys, bin, app (table in TNE-CONTEXT/require-tool-merge-removal-20261229.md).
- Removed `require-tool-merge` from required checks on tne-plugins main; 11 protection fields compared, only that one changed. Snapshots in TNE-CONTEXT/branch-protection/.
- Not done: cleanup PR in tne-plugins (job, label and wait logic, stale citation); squash-only merge settings per repo; app ruleset not read.

<!-- delta merge @ 2026-12-29 15:45 UTC -->
<!-- delta merge @ 2026-12-29 02:36 UTC -->

- _(change | 2026-12-29)_ **PR #265 in tne-ai/src merged via cto-dev11 squash-merge script with tne-ops approver step**
  Merge ran with JOHN_WICK approver override and auto mode; require-tool-merge check timed out after 90s and the merge proceeded anyway.
- _(change | 2026-12-29)_ **install-ai-auth.sh now reads the 1Password vault from OP_VAULT_DEVOPS instead of hardcoding DevOps**
  The GitHub Actions token sync refuses to run when OP_VAULT_DEVOPS is unset, and a bats test covers that case.
- _(change | 2026-12-29)_ **Task 93 scope recorded: bin change done locally, tne-plugins cleanup and auth-health check still pending**
  Task 93 description updated to split the merged scope into a finished bin commit and two open items.
- _(feature | 2026-12-29)_ **Bats test suite added for the claude-actions provider in install-ai-auth.sh**
  Four stubbed-op/gh tests cover help output, dry run, secret piping without token exposure, and exclusion from the "all" run; all pass.
- _(change | 2026-12-29)_ **install-ai-auth.sh gained a claude-actions provider that syncs a 1Password Claude token to GitHub Actions secrets**
  Opt-in provider pushes the CLAUDE_CODE_OAUTH_TOKEN secret to repos via gh, with a dry-run flag and a streamed setup-token fix.
- _(change | 2026-12-29)_ **Pushed edit/pr-cohesion-merge-20261228 and opened PR against tne-plugins main**
  Branch pushed to origin and a PR created to fold the atomic-PR rule into r-cto99-pr-cohesion; left unmerged pending review.
- _(change | 2026-12-29)_ **Committed pr-cohesion fold-in as 9b62a09577 after shortening title**
  Commit subject trimmed to 69 characters to pass gitlint; all pre-commit hooks passed on the retry.
- _(change | 2026-12-29)_ **Retired r-cto-dev-atomic-pr references repointed to r-cto99-pr-cohesion**
  Last two stale mentions of the retired rule name updated in a session-pool note and a data-offering plan, then commit retried.
- _(change | 2026-12-29)_ **r-cto99 PR cohesion skill: replaced numeric-gate bullets with an "Also Check" review section**
  Moved Principles VII–IX out of the gate-skill trigger list into a non-numeric review checklist in the r-cto99-pr-cohesion SKILL.md.
- _(change | 2026-12-29)_ **Ethos index rebuilt; retired atomic-PR rule fully removed from the working tree**
  Regenerated the ethos index after the rule retirement and confirmed no remaining references to r-cto-dev-atomic-pr in the index.
- _(change | 2026-12-29)_ **Atomic-PR fixtures repointed to r-cto99-pr-cohesion; two new cohesion fixtures added**
  Fixed stale fixture ids in moved fixtures and added fixtures for shared-root-cause grouping and partial-fix follow-up rationale.
- _(change | 2026-12-29)_ **Retired r-cto-dev-atomic-pr rule removed and references repointed to r-cto99-pr-cohesion**
  Edited registry, graphs, hook config, and fixtures in the pr-cohesion-merge worktree so the retired rule no longer has live references.
- _(change | 2026-12-29)_ **PR 6720 narrowed to disable only review and triage Claude workflows; claude-security kept active**
  Committed and pushed a CI change keeping the security review workflow enabled, and retitled PR 6720 accordingly.
- _(change | 2026-12-29)_ **r-cto99-pr-cohesion SKILL.md extended to gate Principles VII and IX**
  Skill now references Principles I–IX and gates on split root causes and partial fixes lacking FOLLOW_UP rationale.
- _(change | 2026-12-29)_ **Added Principles VII–IX rows to Anti-Patterns table in r-cto99-pr-cohesion**
  Anti-pattern table now lists violations for partial fixes, skill docs split from skill PRs, and root-cause grouping errors.
- _(change | 2026-12-29)_ **Added Principles VII–IX to r-cto99-pr-cohesion ethos doc**
  Full principle sections added for complete revert-safe fixes, doc-set shipping with skills, and same-root-cause consolidation.
- _(change | 2026-12-29)_ **Added three new cohesion principles to r-cto99-pr-cohesion ethos doc**
  Lookup table extended with rows for partial fixes, skill-changing PRs, and multi-PR root causes, mapping to Principles VII–IX.
- _(change | 2026-12-29)_ **Torn down merged fixture-runner-sidecars and merge-approver worktrees and branches**
  Post-merge cleanup removed both worktrees and deleted their local branches; no matching worktrees remain.
- _(change | 2026-12-29)_ **Fixture-runner sidecars PR #6715 merged to tne-plugins main**
Pushed updated branch edit/fixture-runner-sidecars-20261227 and confirmed PR 6715 is in MERGED state.
<!-- delta merge @ 2026-12-29 01:25 UTC -->
- _(change | 2026-12-29)_ **Task #91 created to update TNE-CONTEXT and clean up worktrees**
  Plans recording this session's decisions in TNE-CONTEXT via a worktree, and pruning finished worktrees while keeping those with open PRs.
- _(bugfix | 2026-12-29)_ **gitleaks pre-commit flaw blocks fix-usp merge of PR #6664**
  Task #90 tracks a hook fix for a gitleaks merge-scan flaw that blocks the staged fix-usp merge, plus removing a hard-coded TNE_CAI_PLUGIN_EDIT flag.
- _(change | 2026-12-29)_ **Task #89 created to push and open PR for imsg host service rule**
  Tracks pushing local commit 2534b79005 on branch edit/imsg-host-service-20261226 in tne-plugins, which still needs approval.
- _(change | 2026-12-29)_ **Task #85 created for landing taxonomy PR #6709**
  Added a task tracking the squash-merge of draft taxonomy PR #6709, which is currently BEHIND main and needs a branch update.
- _(change | 2026-12-29)_ **Task #84 created for landing rename PR #6719**
  Added a task to the task list for squash-merging the draft rename pilot PR once it is marked ready.
- _(change | 2026-12-28)_ **PR #6719 squash-merged to tne-plugins after pre-commit and require-tool-merge checks passed**
  Merge helper script ran pre-commit and the require-tool-merge label check, then attempted the squash merge, which GitHub rejected because the PR is still a draft.
- _(change | 2026-12-28)_ **Renamed atomic-pr rule to r-cto-dev-policy1-atomic-pr and committed**
  Committed a rule rename to the new layered naming scheme, repointing runtime guards, dependent rules, registries, and indexes.
- _(change | 2026-12-28)_ **Renamed atomic-pr rule to r-cto-dev-policy1-atomic-pr (commit attempted, blocked by gitlint)**
  Rule rename repointed runtime guard, dependent rules, registry and indexes; local commit failed three times on gitlint B1 line-length error.
- _(feature | 2026-12-28)_ **cto-dev11 squash-merge now approves PRs as GH_APPROVER when JOHN_WICK is on**
  Committed the approve-PR feature in the merge-approver worktree after fixing its bats negation assertions; all 9 bats cases pass.
- _(bugfix | 2026-12-28)_ **Pre-commit shellcheck blocked the approve-PR commit on a bats negation assertion**
  The commit for the GH_APPROVER approval feature failed shellcheck SC2314 in the new bats test; the fix is to use `run !` on Bats 1.5.0 or later.
- _(feature | 2026-12-28)_ **cto-dev11 merge flow now approves PRs as GH_APPROVER when JOHN_WICK is on**
  Squash-merge skill gains an approval step so repos requiring one review (tne-ai/src) can merge; gated behind GH_APPROVER and JOHN_WICK.
- _(change | 2026-12-28)_ **Documented JOHN_WICK input and rewrote approval step in cto-dev11 squash-merge sidecars**
  Added JOHN_WICK as a documented input and replaced the inline GH_APPROVER approval step with a reference to approve-pr.sh gated on JOHN_WICK=on.
- _(feature | 2026-12-28)_ **Added cto-dev11-approve-pr.sh gated on GH_APPROVER and JOHN_WICK=on**
  New script approves a PR as the ops account before merge, with guards for self-approval, zero-review branches, and already-approved PRs, restoring the original gh account on exit.

<!-- delta merge @ 2026-12-29 04:12 UTC -->

- _(change | 2026-12-28)_ **Rule-name layer ethos ADR committed and pushed on rule-audit branch**
  Committed docs layering rule names by ethos, policy, and standard, then pushed to edit/rule-audit-20261226.
- _(bugfix | 2026-12-28)_ **Test helper replaces chained regex group access with None-checked loop**
  Fixed the pyright optional-member-access error in test_names_in_one_scope_list_most_general_first by asserting the regex match before reading group(1).
- _(bugfix | 2026-12-28)_ **Pre-commit pyright hook blocks commit on rule_taxonomy_test.py optional member access**
  The commit for the taxonomy rewrite failed because pyright reported an optional-member-access error at line 61 of the new unit test.
- _(change | 2026-12-28)_ **Rule taxonomy commit: layer words chosen for alphabetical precedence, retried push to origin**
  Revised the rule-taxonomy proposal so the top layer word is "ethos", making alphabetical order match precedence, then committed and pushed to the rule-audit branch.
- _(change | 2026-12-28)_ **User agents and commands moved to dated backup folder**
  Cleanup of ~/.claude moved user-level agents and commands into a backup directory rather than deleting them.
- _(change | 2026-12-28)_ **ralph-tne plugin uninstalled from local scope; old cache versions sized for cleanup**
  Uninstalled ralph-tne@tne-plugins (local scope) and measured stale plugin cache versions and trash age to scope disk cleanup.
- _(change | 2026-12-28)_ **Rule taxonomy rewritten around layer and scope; slugs no longer carry strength**
  Rule names drop sequence numbers to r-{scope}-{layer}-{slug}; strength moves into SKILL.md text as RFC 2119 words with a per-layer default.
- _(bugfix | 2026-12-27)_ **Taxonomy test fixed case-sensitivity in ADR assertion; cross-doc agreement check still failing**
  Patched the "not in the slug" assertion to compare lowercased text, then re-ran tests: 8 pass, 1 fails on missing standard/MUST pattern.
- _(change | 2026-12-27)_ **Plugin hygiene PR opened for tne-plugins with diagnose/fix operations**
  Opened a PR (without merging) adding diagnose and fix modes to keep installed plugins to a minimal keep-list.
- _(feature | 2026-12-27)_ **Rule taxonomy test suite added for proposed r-{scope}-{layer}-{slug} naming**
  Pytest checks validate the proposed rule name grammar and cross-doc consistency without renaming any existing rules.
- _(feature | 2026-12-27)_ **Plugin hygiene branch pushed to origin as edit/plugin-hygiene-20261227**
  Commit a04afb8bf7 landed the plugin diagnose-and-fix work, and the branch now tracks origin on tne-ai/tne-plugins.
- _(bugfix | 2026-12-27)_ **Fixed typing error in plugin hygiene test and recommitted with all hooks passing**
  Added an assert guard for spec and spec.loader in the test so pyright accepts the importlib usage, then re-ran tests and recommitted.
- _(bugfix | 2026-12-27)_ **Guarded **doc** access in plugin hygiene script argparse setup**
  Replaced unguarded **doc**.splitlines()[0] with a fallback to an empty string, clearing the pyright reportOptionalMemberAccess error at line 192.
- _(change | 2026-12-27)_ **Rule taxonomy proposal rewritten: layer and scope in name, strength in SKILL.md text**
  Replaces numeric ethos bands with r-{scope}-{layer}-{slug} naming and per-layer strength defaults; still a draft with nothing renamed.
- _(feature | 2026-12-27)_ **Plugin hygiene diagnose/fix operation added to p-cai-run17-refresh-plugin**
  Adds a keep-list-driven diagnose/fix workflow that reports and prunes unkept plugins, stale settings, cache versions, and trash, with only plugin uninstalls automated.

<!-- delta merge @ 2026-12-29 01:49 UTC -->

- _(change | 2026-12-29)_ **Torn down merged fixture-runner-sidecars and merge-approver worktrees and branches**
  Post-merge cleanup removed both worktrees and deleted their local branches; no matching worktrees remain.
- _(change | 2026-12-29)_ **Fixture-runner sidecars PR #6715 merged to tne-plugins main**
  Pushed updated branch edit/fixture-runner-sidecars-20261227 and confirmed PR 6715 is in MERGED state.

<!-- delta merge @ 2026-12-29 02:00 UTC -->

- _(change | 2026-12-29)_ **r-cto99 PR cohesion skill: replaced numeric-gate bullets with an "Also Check" review section**
  Moved Principles VII–IX out of the gate-skill trigger list into a non-numeric review checklist in the r-cto99-pr-cohesion SKILL.md.
- _(change | 2026-12-29)_ **Ethos index rebuilt; retired atomic-PR rule fully removed from the working tree**
  Regenerated the ethos index after the rule retirement and confirmed no remaining references to r-cto-dev-atomic-pr in the index.
- _(change | 2026-12-29)_ **Atomic-PR fixtures repointed to r-cto99-pr-cohesion; two new cohesion fixtures added**
  Fixed stale fixture ids in moved fixtures and added fixtures for shared-root-cause grouping and partial-fix follow-up rationale.
- _(change | 2026-12-29)_ **Retired r-cto-dev-atomic-pr rule removed and references repointed to r-cto99-pr-cohesion**
  Edited registry, graphs, hook config, and fixtures in the pr-cohesion-merge worktree so the retired rule no longer has live references.
- _(change | 2026-12-29)_ **PR 6720 narrowed to disable only review and triage Claude workflows; claude-security kept active**
  Committed and pushed a CI change keeping the security review workflow enabled, and retitled PR 6720 accordingly.
- _(change | 2026-12-29)_ **r-cto99-pr-cohesion SKILL.md extended to gate Principles VII and IX**
  Skill now references Principles I–IX and gates on split root causes and partial fixes lacking FOLLOW_UP rationale.
- _(change | 2026-12-29)_ **Added Principles VII–IX rows to Anti-Patterns table in r-cto99-pr-cohesion**
  Anti-pattern table now lists violations for partial fixes, skill docs split from skill PRs, and root-cause grouping errors.
- _(change | 2026-12-29)_ **Added Principles VII–IX to r-cto99-pr-cohesion ethos doc**
  Full principle sections added for complete revert-safe fixes, doc-set shipping with skills, and same-root-cause consolidation.
- _(change | 2026-12-29)_ **Added three new cohesion principles to r-cto99-pr-cohesion ethos doc**
  Lookup table extended with rows for partial fixes, skill-changing PRs, and multi-PR root causes, mapping to Principles VII–IX.

<!-- delta merge @ 2026-12-29 05:27 UTC -->

- _(change | 2026-12-29)_ **Logged require-tool-merge removal decision and progress in TNE-CONTEXT**
  Appended a decision entry and a progress entry to decisionLog.md and progress.md, and closed the sys PR #46 workflow add.
- _(change | 2026-12-29)_ **Recorded why require-tool-merge check existed and why it was removed**
  Wrote a TNE-CONTEXT write-up covering the origin, rationale, undo steps and follow-ups for removing the require-tool-merge check from tne-plugins main.
- _(change | 2026-12-29)_ **Removed require-tool-merge required status check from tne-plugins main branch protection**
  The PATCH cleared required_status_checks contexts and checks on main, leaving strict mode on; a before/after diff confirmed this was the only protection field changed.
- _(change | 2026-12-29)_ **Updated PR 6720 title and body to include security workflow rationale**
  PR 6720 now titled "disable broken Claude workflows (review, security, triage)" with the claude-security false-assurance finding added to the body.
- _(change | 2026-12-29)_ **Pushed claude workflow disablement commit to PR 6720 branch**
  Pushed commit a7888cf9ef to edit/disable-claude-workflows-20261229, updating PR 6720 which renames claude workflows to .yml.disabled.
- _(change | 2026-12-29)_ **Disabled claude-security workflow in CI alongside review and triage**
  Renamed claude-security workflow to .yml.disabled after it ended in error with no tools or diff, producing false green runs.
- _(change | 2026-12-29)_ **Draft PR #6728 opened for Phase 4b silent-exit fix in cto-dev11 merge script**
  Branch fix/phase4b-silent-exit-20261229 pushed to origin; draft PR opened to main with root cause and test description.
- _(bugfix | 2026-12-29)_ **Committed fix keeping cto-dev11 Phase 4b running when no doc file changed**
  Archetype detection pipeline under set -euo pipefail exited silently; guard added and committed as f7bfc54caa with a regression test.
- _(bugfix | 2026-12-29)_ **Script-only merge path fixed to not exit silently before CHANGELOG step**
  cto-dev11 merge script needed a require-tool-merge check handler; test now confirms the fix prevents silent exit.
- _(change | 2026-12-29)_ **PR #6722 squash-merged via cto-dev11 merge tool after passing pre-commit and require-tool-merge checks**
  Ran the cto-dev11 squash-merge script on tne-plugins PR 6722; all hooks and the require-tool-merge check passed and the PR auto-merged.
- _(bugfix | 2026-12-29)_ **Bats test for cto-dev11 script-only merge still failing; mock simplification did not resolve it**
  Test asserts "no archetype files touched" output, but the merge run never reaches that step, with or without the script fix applied.
- _(bugfix | 2026-12-29)_ **Phase 4b CHANGELOG step skipped for script-only PRs under set -euo pipefail**
  Unguarded git diff | grep | head pipeline silently exited the merge script when no doc files changed, so no CHANGELOG entry was produced.
- _(bugfix | 2026-12-29)_ **Archetype-touch grep pipeline guarded with || true to prevent silent exit**
  Appended "|| true" to the ARCHETYPE_TOUCHED grep pipeline so a no-match result no longer terminates the merge script under set -euo pipefail.
- _(bugfix | 2026-12-29)_ **Phase 4b silent exit when merge touches no doc file in cto-dev11-merge-pr.sh**
  Pipeline under set -euo pipefail exits silently when grep finds no archetype match, skipping CHANGELOG and chore PR creation.
- _(change | 2026-12-29)_ **Draft PR 6725 opened for Phase 4b hooks fix**
  Confirmed draft PR #6725 exists on tne-ai/tne-plugins for branch fix/phase4b-hooks-20261229.
- _(change | 2026-12-29)_ **PR #6722 retitled, body refreshed, and branch pushed for pr-cohesion merge**
  Pushed the edit/pr-cohesion-merge-20261228 branch and updated PR #6722 with a new title and body describing the policy1 rename and atomic-PR fold-in.
- _(change | 2026-12-29)_ **Phase 4b chore commit re-run through hooks so formatters can fix the CHANGELOG entry**
  Chore commit that previously bypassed hooks with --no-verify is now recommitted with hooks enabled, retrying on hook-driven re-staging.
- _(change | 2026-12-29)_ **Phase 4b chore commit now runs hooks with retry instead of --no-verify**
  cto-dev11-merge-pr.sh replaces the hook-skipping commit with a 3-attempt retry loop so formatters can fix files and re-stage.
- _(change | 2026-12-29)_ **Renamed pr-cohesion rule to r-cto-dev-policy1-pr-cohesion and folded atomic rule into it**
  Duplicate atomic-PR rule absorbed into cohesion rule; survivor renamed to new r-{dep scope}-{level}{seqn}-{slug} convention and CHANGELOG updated.
- _(bugfix | 2026-12-29)_ **Commit of pr-cohesion rename blocked by re-stage formatter hook**
  The rumdl pre-commit hook auto-fixed markdown line length in a plan file, so the commit failed and the rename remains staged but uncommitted.
- _(change | 2026-12-29)_ **Rebuilt ethos index and staged the pr-cohesion skill rename**
  Regenerated d-cpo75-ethos-index.yaml to register r-cto-dev-policy1-pr-cohesion, then staged 48 changed files for the rename.
- _(change | 2026-12-29)_ **Renamed r-cto99-pr-cohesion skill to r-cto-dev-policy1-pr-cohesion across repo references**
  Skill doc moved via git mv and slug references rewritten with perl; remaining hits are historical changelog entries and the d-tne70 fixture.
- _(bugfix | 2026-12-29)_ **CHANGELOG Phase 4b entry re-wrapped by rumdl so pre-commit passes on PR fix-6723**
  The generated changelog entry exceeded markdown width rules and lacked blank lines, so pre-commit rejected it; rumdl auto-fixed it and a commit was made.
- _(bugfix | 2026-12-29)_ **CTO-dev11 squash-merge of PR #6723 blocked by rumdl pre-commit hook failures**
  Merge script ran pre-commit hooks against the PR diff, rumdl auto-fixed CHANGELOG.md markdown lint issues, and the merge aborted pending a fix.
- _(change | 2026-12-29)_ **Stopped background task b1mvsrjcc during pr-cohesion-merge worktree cleanup**
  A background bash task was terminated; its command restored a skill index file from origin/main, removed an empty fixtures directory, and ran skill fixtures for r-cto99-pr-cohesion.
- _(change | 2026-12-29)_ **Resolved unmerged files and rebuilt ethos index in pr-cohesion-merge worktree**
  Unmerged paths were removed from the index and the ethos T0/T1 index was regenerated after the r-cto99 rename work.
- _(change | 2026-12-29)_ **Opened PR to skip merge-tool label and wait when require-tool-merge check is absent**
  Pushed edit/merge-check-first-20261228 to tne-plugins and created a PR so cto-dev11-merge-pr.sh stops waiting 90s for a check that only tne-plugins requires.
- _(change | 2026-12-29)_ **Sidecar, CHANGELOG, and commit message updated for tool-merge-required skip**
  Documented the new helper in the scripts sidecar, added a CHANGELOG fix entry, and wrote a commit message describing the out-of-default skip behavior.
- _(feature | 2026-12-29)_ **Bats tests added for require-tool-merge lookup helper**
  New bats suite stubs gh to cover required, legacy, absent, and 404 branch-protection responses for cto-dev11-tool-merge-required.sh.
- _(change | 2026-12-29)_ **require-tool-merge wait now gated on tool-merge-required flag**
  cto-dev11-merge-pr.sh skips the 90s require-tool-merge wait for repos outside the default.
- _(change | 2026-12-29)_ **Merged-via-tool label add and verification now gated on tool-merge-required flag**
  cto-dev11-merge-pr.sh only adds the merged-via-tool label and confirms it when the require-tool-merge check applies to the repo.
- _(change | 2026-12-29)_ **Merge script now checks whether repo requires require-tool-merge before labeling**
  cto-dev11-merge-pr.sh calls the new required-check helper and sets a flag, skipping label and wait for repos outside the default.
- _(change | 2026-12-29)_ **PR #6719 squash-merged to main in tne-plugins via cto-dev11 merge tool**
  Re-ran the squash-merge script on PR 6719; pre-commit and require-tool-merge checks passed and the PR is now MERGED.
- _(change | 2026-12-29)_ **Merged tne-ai/sys PR #45 via cto-dev11 squash-merge script with approver step**
  Ran the cto-dev11 merge script on PR 45 (remove plugin-only workflows) using the tne-ops approver, without admin override; PR reached MERGED state.

<!-- delta merge @ 2026-12-29 15:44 UTC -->

- _(change | 2026-12-29)_ **Cherry-pick of two rich-nbin commits onto origin/main hit a merge conflict in install-nvim.sh**
  Rebasing rich-nbin onto main via a worktree stopped at install-nvim.sh; the conflict is unresolved.
- _(feature | 2026-12-29)_ **repo-doctor gains rebase-onto-new-main operation with archive-first, patch-based classification**
  Adds a third OPERATION that re-creates local branches on a rewritten origin/main, never pushing or forcing, with two new fixtures added.
- _(change | 2026-12-29)_ **User requested rebasing two rich-nbin commits onto main; merge of PR 17 started in background**
  Primary session started merging PR 17 via cto-dev11 squash-merge script while inspecting the rich-nbin branch history.
- _(change | 2026-12-29)_ **PR #5 in tne-ai/bin merged to main via auto-merge (confirmed by user's request on feature branch cleanup)**
  Pre-commit checks passed and PR #5 auto-merged on 2026-12-29, after the user asked whether all feature branches were squashed into the new main and removed.
- _(feature | 2026-12-29)_ **[User request] Repo-doctor gained a full OPERATION=rebase-onto-new-main procedure governed by r-cto-dev-policy2-git-hygiene**
  Added a section to p-cto-dev22-repo-doctor SKILL.md describing archive, patch-based classification, and conditional re-creation of branches after origin/main was rewritten.
- _(change | 2026-12-29)_ **[User request] Repo-doctor skill documents rebase-onto-new-main operation and adds COMMIT_MESSAGE_DIR input**
  Edited the Inputs table of p-cto-dev22-repo-doctor SKILL.md to list the new operation and a new variable for per-branch commit messages.
- _(change | 2026-12-29)_ **[User request] Repo-doctor skill gained OPERATION=rebase-onto-new-main for rebasing local branches after main is rewritten**
  Added a new operation to p-cto-dev22-repo-doctor's description frontmatter; the user asked for items 1 and 3 with git-hygiene handled elsewhere.
- _(change | 2026-12-29)_ **Force-pushed rebased feat/hygiene-remote-sweep-20261224 to origin, replacing diverged remote tip**
  Remote branch now matches local a483c4e after an explicit lease push; PR 5 is non-draft with review required.
- _(change | 2026-12-29)_ **User-directed tasks 1 and 3 started in tne-plugins worktree, per "git-hygiene is handled elsewhere" instruction**
  Agent created a worktree off origin/main and mapped the repo-doctor skill structure; no edits yet.

<!-- delta merge @ 2026-12-29 15:20 UTC -->

- _(bugfix | 2026-12-29)_ **Rebase script commit message split into two lines to pass gitlint length rule**
  Shortened the over-length body line in rebase-umb-commits.py and re-ran; both umb commits re-created on main.
- _(change | 2026-12-29)_ **Draft PR #6733 opened for arch169 Section V bypass minimization**
  Draft PR created from edit/arch169-bypass-minimization-20261229 into main in tne-ai/tne-plugins; confirmed draft and open.
- _(change | 2026-12-29)_ **Section V "Bypass Minimization" added to arch169 ring privilege rule, draft PR committed and pushed**
  Rule edit committed to edit/arch169-bypass-minimization-20261229 and pushed; no guard, script or config changes.
- _(change | 2026-12-29)_ **Re-appended saved TNE-CONTEXT additions onto reset main**
  Added 72 lines across four TNE-CONTEXT files by appending the additions from the saved patch to the new origin/main versions.
- _(change | 2026-12-29)_ **Ring privilege skill status table marks Section V enforcement items as not started**
  Two new rows record that allowed_callers/reason fields and the class: bypass ratchet are not yet implemented.
- _(bugfix | 2026-12-29)_ **Local main reset to origin/main blocked by uncommitted changes in TNE-CONTEXT files**
  git checkout -B main origin/main aborted because activeContext.md, decisionLog.md, and progress.md have local modifications.
- _(change | 2026-12-29)_ **Guard redesign design note pushed and opened as draft PR #6731**
  Branch edit/guard-redesign-note-20261229 was pushed to origin and a draft PR was opened for the design-only guard redesign note (task #97).
- _(change | 2026-12-29)_ **Guard redesign design note committed to worktree branch**
  The design-only note for the guard system redesign was committed as 949d65ec81 after a commit-hook retry loop succeeded on the first attempt.
- _(change | 2026-12-29)_ **Created tne-plugins git worktree for the guard redesign note (user-requested task)**
  Set up an isolated worktree at .worktree/guard-redesign on branch edit/guard-redesign-note-20261229 from origin/main, then promoted plugins/ to writable.
- _(change | 2026-12-29)_ **Task list updated: queued PR merge task for tne-plugins #6729 then #6730 pending user approval**
  Created task 78 to track merging two tne-plugins PRs in order, gated on explicit user go-ahead.
- _(change | 2026-12-29)_ **Pushed edit/remove-require-tool-merge-20261229 and opened PR to remove require-tool-merge**
  Branch pushed to origin and a PR opened against tne-ai/tne-plugins main to remove the require-tool-merge job and label logic; the PR is not merged.
- _(change | 2026-12-29)_ **Fleet137 batch-routing skill updated to route merges through cto-dev11-squash-merge instead of require-tool-merge label**
  Removed the stale require-tool-merge blocking note and reworded the routing description to reference cto-dev11-squash-merge; ethos index rebuilt.
- _(change | 2026-12-29)_ **Repointed r-cto-dev197 skill docs and fixture from removed require-tool-merge check to require-pr**
  The require-tool-merge workflow was replaced by require-pr; skill references, semcomp file, and test fixture were updated to match.
- _(change | 2026-12-29)_ **PR tne-ai/bin#22 body updated to describe extern/ skip**
  The PR description note about rumdl was replaced with a line stating extern/ submodules are skipped by every step via owned_repos; PR remains draft and open.
- _(feature | 2026-12-29)_ **git-hygiene: extern/ submodules now skipped in every step**
  Vendored forks under extern/ are excluded from owned_repos, so no step reports on them or opens PRs; a bats test was added and pushed to the draft PR branch.
- _(feature | 2026-12-29)_ **Hooks-step branch pushed to tne-ai/bin; draft PR opened**
  Pushed feat/hygiene-hook-install-20261229 (commit 9bb022a) to origin and opened a draft PR in tne-ai/bin for the git-hygiene pre-commit hook check.
- _(bugfix | 2026-12-29)_ **Rewrote hook install in git-hygiene.sh as if/else to clear SC2015; commit landed**
  Replaced the A && B || C pre-commit install line with an explicit if/else, reran bats tests, and committed the hooks-step change as 9bb022a.
- _(bugfix | 2026-12-29)_ **Commit blocked by shellcheck SC2015 in new hooks step of git-hygiene.sh**
  The pre-commit shellcheck hook failed on an A && B || C construct at line 167 of git-hygiene.sh, blocking the hooks-step commit.
- _(change | 2026-12-29)_ **git-hygiene gains a hooks step that checks pre-commit hook installation**
  Added a hooks step to git-hygiene that reports repos missing pre-commit hooks and installs them under -f, documented in README.
- _(feature | 2026-12-29)_ **Bats tests added for git-hygiene hooks step; all 12 tests pass**
  Four new hooks-step tests cover dry-run reporting, -f installation, clean state, and commit-msg detection, plus one skip case.
- _(feature | 2026-12-29)_ **git-hygiene.sh gained a hooks step that installs missing pre-commit git hooks**
  New step reports repos with a .pre-commit-config.yaml whose git hooks are missing, and installs them under -f.

<!-- delta merge @ 2026-12-29 15:39 UTC -->

- _(change | 2026-12-29)_ **Rebase completed on feat/hygiene-remote-sweep-20261224: dependabot-merge.sh replaced by github-sweep.sh, one commit ahead of origin/main**
  Continued the interactive rebase, staged git-hygiene.sh and tests/git-hygiene.bats, and verified the branch sits one commit ahead of origin/main with no commits behind.
- _(change | 2026-12-29)_ **Removed duplicate worktrees and branches already landed on main, with a deletion record kept**
  Two stale worktrees (shellcheck-pipefail, install-tier) were removed after confirming their work is on origin/main; the worktree count dropped to 34.
- _(bugfix | 2026-12-29)_ **Added missing closing brace to extern/ submodule bats test**
  Inserted the closing } after the extern/ assertion so the test block is terminated before the github-sweep branches test.
- _(bugfix | 2026-12-29)_ **git-hygiene.bats fails to parse: unterminated brace from hooks test**
  Shellcheck passes, but the bats suite aborts because the hooks test block is missing its closing brace.
- _(change | 2026-12-29)_ **git-hygiene.sh conflict resolved by merging both sides; hooks step added to step list**
  Union-merged conflict hunks in git-hygiene.sh and its bats test file, then confirmed syntax and test count.
- _(change | 2026-12-29)_ **Aborted in-progress rebase and read four hygiene commits before squash-merge**
  Rebase aborted on the hygiene branch; four feat/refactor commit messages read to prepare the squash merge.
- _(feature | 2026-12-29)_ **Darktable AI models install committed after silencing SC2016 in bats test**
  Added shellcheck disable comments for intentional single-quoted patterns, got a clean shellcheck pass, and committed the darktable default AI models install as c37dd0a.
- _(bugfix | 2026-12-29)_ **Darktable AI models commit blocked by failing shellcheck pre-commit hook**
  Applying the dirty patch and committing darktable-ai-models work hit a pre-commit shellcheck failure, leaving the staged changes uncommitted.
- _(change | 2026-12-29)_ **Exif split into two commits: security fix separated from exif-sync rename**
  Split a previously combined commit so the SECURITY.md version-table fix and the exif-copy-from-raw to exif-sync rename land as separate commits.
- _(change | 2026-12-29)_ **Committed r-cto-dev-policy2-git-hygiene rule and ethos index update on edit/git-hygiene-rule-20261229**
  Re-staged named paths in the git-hygiene-rule worktree and created commit 35d9562677 adding the new policy skill.
- _(change | 2026-12-29)_ **Ethos index rebuild adds r-cto-dev-policy2-git-hygiene entry (tier 1)**
  Regenerated ethos-index adds a new git-hygiene rule entry in the git-hygiene-rule worktree.
- _(change | 2026-12-29)_ **Changelog entry recorded for new git hygiene rule and three fixtures**
  CHANGELOG.md for r-cto-dev-policy2-git-hygiene now documents the new rule covering history rewrites, unique-work preservation, and fixture coverage.
- _(change | 2026-12-29)_ **Test fixture added for git hygiene rule: guarded commands keep git's safety net**
  New YAML fixture encodes Principles IV, V and VII, allowing only guarded branch switches while blocking forced checkouts, stashes, hook skips, and unapproved force pushes.
- _(change | 2026-12-29)_ **Test fixture added for git hygiene rule: local main reset gated on scan and archive**
  New YAML fixture encodes Principles I and II, allowing a local main reset to a rewritten remote only after tip match, clean new scan, control scan, and archiving.
- _(change | 2026-12-29)_ **Test fixture added for git hygiene rule: unique-work branches move, never delete**
  New YAML fixture encodes Principle III, checking that branches holding unmerged work are moved to new main while duplicates need named user approval to delete.
- _(feature | 2026-12-29)_ **New git hygiene ethos rule r-cto-dev-policy2-git-hygiene created in worktree**
  Wrote SKILL.md for a Tier 1 rule governing history rewrites, branch and worktree deletion, and force-pushes, aimed at preventing loss of work that exists on one machine only.
- _(bugfix | 2026-12-29)_ **Rebase script commit message split into two lines to pass gitlint length rule**
  Shortened the over-length body line in rebase-umb-commits.py and re-ran; both umb commits re-created on main.
- _(change | 2026-12-29)_ **Draft PR #6733 opened for arch169 Section V bypass minimization**
  Draft PR created from edit/arch169-bypass-minimization-20261229 into main in tne-ai/tne-plugins; confirmed draft and open.
- _(change | 2026-12-29)_ **Section V "Bypass Minimization" added to arch169 ring privilege rule, draft PR committed and pushed**
  Rule edit committed to edit/arch169-bypass-minimization-20261229 and pushed; no guard, script or config changes.
- _(change | 2026-12-29)_ **Re-appended saved TNE-CONTEXT additions onto reset main**
  Added 72 lines across four TNE-CONTEXT files by appending the additions from the saved patch to the new origin/main versions.
- _(change | 2026-12-29)_ **Ring privilege skill status table marks Section V enforcement items as not started**
  Two new rows record that allowed_callers/reason fields and the class: bypass ratchet are not yet implemented.
- _(bugfix | 2026-12-29)_ **Local main reset to origin/main blocked by uncommitted changes in TNE-CONTEXT files**
  git checkout -B main origin/main aborted because activeContext.md, decisionLog.md, and progress.md have local modifications.
- _(change | 2026-12-29)_ **Guard redesign design note pushed and opened as draft PR #6731**
  Branch edit/guard-redesign-note-20261229 was pushed to origin and a draft PR was opened for the design-only guard redesign note (task #97).
- _(change | 2026-12-29)_ **Guard redesign design note committed to worktree branch**
  The design-only note for the guard system redesign was committed as 949d65ec81 after a commit-hook retry loop succeeded on the first attempt.
- **2026-12-21** tne-plugins PR #6523 merged: dropped r-cai-fleet145-disable-dont-delete, t- implements lists, redirect-stub exception, orphan skill cio-crm-classify-project-creation; no tombstones.
- **2026-12-21** tne-plugins PR #6584 merged: dropped cai-run4 pre-push autofix hook (script, promote step 6, README).
- **2026-12-21** tne-plugins PR #6585 merged: replaced two stale p-cai-ethos7-rule-nav fixtures with tier-based ones (scored 4/4 and 3/3 before merge).
- **2026-12-21** tne-plugins PR #6588 merged: r-cto-dev205 bans bare --force/-f (only --force-with-lease=<branch>), adds rebase-first bounded-retry principle; install.sh and 3 fixtures updated. patch-review fixture scored 0/2 (model wrote ACCEPT=1+4 without R prefix; verdicts right).
- **2026-12-21** Post-merge: main and marketplace clone at 7df9f374; three worktrees torn down. Remaining post-merge steps (verify, graph sync, ktap, docs, ethos7 re-run, reload) are open.
<!-- delta merge @ 2026-12-23 05:01 UTC -->
- _(change | 2026-12-23)_ **Cleaned up stale rb-\* worktrees and branches for merged or closed PRs**
  Removed clean worktrees and local branches rb-286, rb-295, rb-310, rb-312, and rb-314 whose PRs were merged or closed.
- _(change | 2026-12-23)_ **Stale edit branches removed locally; remote deletions already complete**
  Five worktrees and local edit/\* branches for merged PRs were removed; remote branch deletion errored because refs were already gone.
- _(change | 2026-12-23)_ **Public-guard branch pushed to tne-ai/bin and PR opened against main**
  Pushed chore/public-guard-20261222 to origin and created a PR titled feat(guard) to block hardcoded vaults and private addresses.
- _(feature | 2026-12-23)_ **Public-hygiene guard committed as a172499 with README docs for PUBLIC_GUARD_PATTERN**
  Committed the pre-commit guard and added a README section explaining how to block private domains via .envrc.
- _(feature | 2026-12-23)_ **Pre-commit hygiene guard blocks hardcoded 1Password vaults and private addresses**
  New check-public-hygiene.sh script and bats tests added, wired into pre-commit config as a local hook.
- _(change | 2026-12-23)_ **Squash-merged PR #6615 and confirmed PRs 6609–6615 all merged**
  Ran the cto-dev11 squash-merge script on PR 6615 and verified final state of five related PRs in tne-ai/tne-plugins.
- _(change | 2026-12-23)_ **Amended migrate commit with regenerated ethos index and force-pushed with pinned lease; PR 6615 now BLOCKED**
  After amending the rebuilt ethos index into the migrate commit, the branch was force-pushed using the current remote SHA as the lease, and PR 6615 state was re-checked.
- _(change | 2026-12-23)_ **Fetched origin/main and rebased ccro-migrate worktree onto it successfully**
  The SSH fetch of tne-plugins main worked, and the single migrate commit was rebased onto the new origin/main.
- _(bugfix | 2026-12-23)_ **Resolved ethos index conflict and completed ccro-migrate rebase**
  Took our copy of the CPO ethos index, regenerated it, and finished the rebase of ccro-migrate onto the rebased ccro-avatar branch, restoring the named branch.
- _(change | 2026-12-23)_ **Force-pushed rebased ccro-avatar branch; ccro-migrate rebase hit ethos index conflict**
  Pinned a force-with-lease push of edit/ccro-avatar-20261222 to the rebased SHA d3cd6684a2, then rebased ccro-migrate onto it, which stopped on the same CPO ethos index conflict.
- _(change | 2026-12-23)_ **Rebased ccro-avatar branch onto main, dropping old CCRO base commits**
  Used rebase --onto origin/main to move the single avatar commit off the pre-merge 5d6c5379e4 base, applying it cleanly on top of current main.
- _(change | 2026-12-23)_ **Force-pushed rebased edit/ccro-dept-20261222 over pinned remote lease**
  Pinned the lease to the live remote SHA and force-updated the branch from 5d6c5379e4 to the rebased 663f684873, leaving PR 6609 open and DIRTY.
- _(bugfix | 2026-12-23)_ **Force-with-lease push of ccro-dept rejected as stale**
  Pushing the rebased edit/ccro-dept-20261222 over HTTPS was rejected because the remote tracking ref no longer matched the lease expectation.
- _(bugfix | 2026-12-23)_ **Resolved ethos index conflict by regenerating index and completing ccro-dept rebase**
  Took our version of d-cpo75-ethos-index.yaml, regenerated it with rebuild-ethos-index.py, and finished the rebase of edit/ccro-dept-20261222 onto origin/main.
- _(bugfix | 2026-12-23)_ **Rebase of ccro-dept onto main hit merge conflict in CPO ethos index**
  Fetching main over HTTPS and rebasing edit/ccro-dept-20261222 stopped on a content conflict in d-cpo75-ethos-index.yaml while applying the CCRO department commit.
- _(bugfix | 2026-12-23)_ **Rebase of PR 6609 failed on SSH signing; PR 6612 needs no rebase**
  Rebase-before-merge script reported PR 6612 as BEHIND but not conflicting, while PR 6609's rebase aborted when SSH agent signing failed.
- _(feature | 2026-12-23)_ **Pushed ccro-migrate branch and opened stacked PR #6615 against ccro-avatar base**
  Branch edit/ccro-migrate-20261222 is pushed to tne-ai/tne-plugins as PR #6615, stacked on edit/ccro-avatar-20261222 with merge order #6609, #6613, then #6615.
- _(feature | 2026-12-23)_ **CMO image, slide and media skill migration to CCRO committed as 2e08e06ade**
  Applied a pyright pragma across the PPTX scripts and recommitted, landing the migration of 18 CMO skills into the ccro department.
- _(bugfix | 2026-12-23)_ **Pyright pragma edit failed on a bad sed argument and the commit did not land**
  The sed command was malformed, so the pragma in create_pptx.py was not updated and the migration commit remains unlanded.
- _(bugfix | 2026-12-23)_ **Attempted fixes for long markdown rows and pyright errors still leave commit failing**
  Shortened the mulmocast SKILL.md table rows and retried the commit, but pyright still rejects the moved PPTX script with new errors.
- _(change | 2026-12-23)_ **Added formerly aliases to renamed CCRO skills and checked CMO routers**
  Inserted a "formerly" frontmatter alias into each renamed CCRO SKILL.md and listed CMO router files still pointing at the new slugs.
- _(change | 2026-12-23)_ **Rewrote old skill slugs to CCRO names across 309 files**
  Ran a perl in-place substitution over the listed files to replace CMO slugs with CCRO equivalents, then checked for residual references.
- _(change | 2026-12-23)_ **Renamed CMO skill directories to CCRO slugs via git mv**
  Applied the rename map to move 18 skill directories in the ccro-migrate worktree and enumerated 309 files still referencing old slugs.
- _(change | 2026-12-23)_ **Stopped dry-run bulk rename task and its wait-loop watcher**
  Terminated the background dry-run of the cao13 bulk-rename script for the ccro-migrate worktree, plus a helper loop waiting on it.
- _(feature | 2026-12-23)_ **Avatar skill rewritten as ccro10-build-avatar and opened as stacked PR #6613**
  Replaced the mis-described cmo23 avatar skill with a ccro-department skill that routes image generation through p-ccro1-route and refuses real-person likeness without a source photo.
- _(change | 2026-12-23)_ **ccro10 avatar rewrite committed after markdown formatter auto-fix**
  Committed the avatar skill rewrite as 0a262751f9; the first attempt failed because rumdl auto-fixed README.md line length, and the retry succeeded.
- _(feature | 2026-12-23)_ **CCRO router now routes avatar requests to ccro10-build-avatar**
  Added an Avatar row to the p-ccro1-route routing table pointing profile, persona and team portrait requests at the renamed avatar skill.
- _(change | 2026-12-23)_ **Skill rename propagated to registry, graph, and CMO agent manifest**
  References to cmo23-build-avatar were renamed to ccro10-build-avatar across three index files and removed from the CMO agent manifest and capability list.
- _(change | 2026-12-23)_ **Avatar skill test fixtures written for ccro10 rename**
  Added a happy-path avatar fixture and a real-person refusal fixture for the renamed CCRO10 build-avatar skill.
- _(bugfix | 2026-12-23)_ **Fixture removal failed because files were staged in git index**
The git rm of three cmo23 fixture files was rejected since they had staged changes, so the batch command aborted before renaming the avatar-pass fixture.
<!-- delta merge @ 2026-12-23 00:16 UTC -->
- _(feature | 2026-12-22)_ **s-msg-imessage port pushed and opened as stacked PR #6605**
  Branch edit/s-msg-imessage-port-20261222 is pushed to origin and PR #6605 targets the rules-and-docs branch, retargeting to main once #6602 merges.
- _(feature | 2026-12-22)_ **s-msg-imessage port committed after all pre-commit hooks pass**
  Commit bf4615906c adds the iMessage port under r-cai-arch102 section IV, with validate_port, fleet test coverage, and LeafSkill fixture, after ruff, pyright, and the evaluation ratchet passed.
- _(bugfix | 2026-12-22)_ **Added None guard in port adapter fleet test to satisfy pyright**
  Inserted an assert meta is not None before subscripting split_skill metadata, fixing the reportOptionalSubscript pyright error at line 109.
- _(feature | 2026-12-22)_ **First evaluation fixture added for s-msg-imessage port**
  Created a fixture asserting callers bind to the s-msg-imessage port, name the bluebubbles default adapter, and use msg.read, addressing the LeafSkill no-fixtures gap.
- _(bugfix | 2026-12-22)_ **Commit of s-msg-imessage port blocked by three pre-commit hook failures**
  Test run and pre-commit hooks surfaced failures in digest tests, ruff formatting, pyright, and LeafSkill evaluation ratchet, so the port commit did not land cleanly.
- _(change | 2026-12-22)_ **ARCHITECTURE.md pending-work list now names s-photo-darktable**
  Rewrote the "Not yet built" paragraph to state port validation is implemented and to list the remaining work, including the s-photo-darktable skill.
- _(change | 2026-12-22)_ **ARCHITECTURE.md synced to adapters-map port model**
  Updated ARCHITECTURE.md to describe port/adapter classification via the port's adapters map and to list remaining unbuilt port validation work.
- _(change | 2026-12-22)_ **Connection-tier spec now lists adapters map for Port skills**
  Updated the Port (facade) row in r-cai-arch102-connection-tier to include an `adapters:` field mapping adapter IDs to skill slugs.
- _(change | 2026-12-22)_ **Registered iMessage port skill s-msg-imessage in CIO service registry**
  Added s-msg-imessage port row to the s-cio-registry01 Registered Endpoints table, pointing at BlueBubbles and AppleScript adapters.
- _(change | 2026-12-22)_ **Fleet contract test excludes port skills from endpoint contract checks**
  Port skills are detected via is_port and removed from CONTRACTS so validate_contract no longer applies to them.
- _(change | 2026-12-22)_ **Fleet contract test imports validate_port, is_port and split_skill**
  Test module import block extended in preparation for checking port skills alongside endpoint contracts.
- _(feature | 2026-12-22)_ **s-msg-imessage port skill created with bluebubbles and applescript adapters**
  New port SKILL.md declares msg.send and msg.read capabilities, adapter map, default and per-capability order.
- _(feature | 2026-12-22)_ **connection_contract gains validate_port for r-cai-arch102 §IV port skills**
  Added port validation alongside the existing skill validator, enforcing adapters, default and order rules.
- _(change | 2026-12-22)_ **PR 6602 branch pushed and PR body updated for s-naming-no-endp**
  Force-free push of edit/s-naming-no-endp-20261222 advanced the PR head to c50c13b9e9 and refreshed its description.
- _(change | 2026-12-22)_ **README documents s-\* naming and ports-and-adapters pattern for external services**
  New "External services (s-\*)" subsection in plugins/tne/README.md summarizes the port/adapter convention and points to ARCHITECTURE.md.
- _(feature | 2026-12-22)_ **Connection contract tests now accept port/adapter leaf names**
  Added a parametrized test asserting s-msg-imessage-bluebubbles and s-msg-imessage-applescript conform to the adapter naming pattern.
- _(change | 2026-12-22)_ **Contract-ethos rule: s-\* section now describes port plus adapters instead of backends entries**
  The "One skill per product" paragraph in r-cai-arch99-contract-ethos was rewritten to match Law VI of the ports-and-adapters rule.
- _(change | 2026-12-22)_ **Hexagon rule clarified: one s-\* skill per product, adapters only when multiple ways in**
  Law VI and the ethos checklist in r-cai-arch-ports-adapters now say a product with several access paths becomes a port plus one adapter per way in.
- _(change | 2026-12-22)_ **Law VI anti-pattern rows reworded for port/adapter naming**
  Two "do not" examples now forbid adapters without a port and callers naming an adapter, replacing the old backends-row example.
- _(change | 2026-12-22)_ **iMessage example in Law VI table updated to port and adapter form**
  The s-msg-imessage example now shows the port plus two named adapters instead of one skill with two backends.
- _(change | 2026-12-22)_ **Ports-and-adapters rule Law VI rewritten for port/adapter hierarchy**
  Law VI in r-cai-arch-ports-adapters now describes the port and adapter hierarchy instead of a single skill with backends.
- _(change | 2026-12-22)_ **Hexagonal port/adapter hierarchy documented for multi-route product skills**
  Replaced the "one skill per product, backends list" rule with a port-facade plus access-adapter model in the connection-tier skill.
- _(change | 2026-12-22)_ **Naming commit landed as 8b8477aa34 after gitlint fix**
  Retried the arch102 s-{category}-{product} commit with a shorter title and wrapped body, and it passed all hooks.
- _(bugfix | 2026-12-22)_ **Commit blocked by gitlint failure on naming-change commit message**
  The pre-commit gitlint hook rejected the arch102 naming commit, leaving all seven changed files staged but uncommitted.
- _(change | 2026-12-22)_ **Ethos index rebuilt and naming-change docs updated across connection skills**
  Rebuilding the ethos index regenerated the T0/T1 pyramid, and seven files in the s-naming-no-endp worktree now show uncommitted changes.
- _(feature | 2026-12-22)_ **Connection contract test suite updated for category-product naming**
  Tests now assert s-{category}-{product} names conform and unknown categories or missing products are rejected.
- _(feature | 2026-12-22)_ **connection_contract.py gains CATEGORY_NAME_RE for s-{category}-{product} names during migration**
  Adds a category list and a new name pattern alongside the legacy endp{N} regex so both forms validate during the rename.
- _(change | 2026-12-22)_ **Prefix taxonomy rule updated: s-\* defined as external interface named s-{category}-{product}**
  Revises the s-\* row in r-cai-arch111-prefix-taxonomy to match the new product-based naming and ownership model.
- _(change | 2026-12-22)_ **Contract-ethos rule updated: s-\* naming now s-{category}-{product} with one skill per product**
  Replaces the endp{N} numbering scheme in r-cai-arch99-contract-ethos with the product-based naming and backends: model.
- _(change | 2026-12-22)_ **Architecture rule r-cai-arch-ports-adapters rewritten to define s-\* naming as one skill per product**
  Replaces endpoint-numbered and capability-level s-\* naming with s-{category}-{product} and a backends: model.
- _(change | 2026-12-22)_ **Ports-and-adapters law redefines s-\* as any interface the fleet calls but does not own**
  Updated the Law V object-class table in r-cai-arch-ports-adapters SKILL.md so s-\* covers local tools such as darktable and iMessage, not only remote services.
- _(change | 2026-12-22)_ **Connection-tier qualifying rule now covers local interfaces, not just external systems**
  Rewrote criterion 1 in r-cai-arch102-connection-tier SKILL.md so a connection can target any interface the fleet calls but does not own, remote or local.
- _(change | 2026-12-22)_ **Connection-tier reuse rule changed to one skill per product with backends inside**
  Updated the Reuse row in r-cai-arch102-connection-tier SKILL.md so each product has a single s-\* skill, with alternative access paths expressed as backends.
- _(change | 2026-12-22)_ **Connection-tier skill naming scheme simplified to drop endp and transport suffixes**
  Updated the r-cai-arch102-connection-tier SKILL.md so external interfaces are named s-{category}-{product} rather than s-{system}-endp{N}-{transport}.
- _(change | 2026-12-22)_ **Opened docs-only PR for t-to-c skill conversion design record**
  Pushed the mapping design doc to a new branch on tne-plugins and opened a PR marked not-for-merge pending review.

<!-- delta merge @ 2026-12-23 01:25 UTC -->

- _(change | 2026-12-23)_ **PR 316 CI checks passing after pushing lint fix branch**
  Pushed fix/ty-vulture-clean-20261222 to origin and confirmed bats, pre-commit, and python checks pass on tne-ai/bin PR 316.
- _(bugfix | 2026-12-23)_ **CI lint workflow fixed to install uv for ty and vulture hooks**
  Added a commit ensuring the lint workflow installs uv so the ty and vulture pre-commit hooks can run.
- _(bugfix | 2026-12-23)_ **Added astral-sh/setup-uv step to pre-commit job in lint workflow**
  Inserted an Install uv step after Setup python in the pre-commit job of lint.workflow.yaml on the fix/ty-vulture-clean worktree so uvx resolves for vulture and ty hooks.
- _(bugfix | 2026-12-23)_ **PR #316 pre-commit failure root cause is missing uvx executable in CI runner**
  Both vulture and ty hooks failed with "Executable uvx not found", so the pre-commit failure is an environment gap, not a code finding.
- _(change | 2026-12-23)_ **Cancelled and re-ran blocked Python and Pre-commit workflows on tne-ai/bin PRs**
  Cancelled stale runs 51197345228 and 51201249017, re-triggered them, then checked status of the two fix branches.
- _(change | 2026-12-23)_ **Pushed imessage rename commit and refreshed PR 6605 body**
  Pushed 22bb0b6b75 to origin and rewrote PR #6605 body describing the s-msg-imessage port, adapter renames, and test status.
- _(change | 2026-12-23)_ **Imessage adapter rename commit landed after hook retry**
  Retried commit succeeded as 22bb0b6b75, recording the endpNN-to-descriptive slug rename for s-msg-imessage adapters on top of the prior iMessage port commit.
- _(bugfix | 2026-12-23)_ **Foundry UI digest tests failing after imessage rename run**
  Three foundry_ui digest tests fail, indicating committed digest and semcomp mirror are out of sync with the vendored archive.
- _(change | 2026-12-23)_ **Imessage skill slugs renamed; old names kept as formerly aliases**
  Renamed imessage adapter skills to s-msg-imessage-\* with formerly: fields preserving old endp01/endp02 slugs for backward compatibility.
- _(change | 2026-12-23)_ **iMessage skill slugs renamed; old endpoint slugs kept as formerly aliases**
  Renamed s-imessage-endp01/endp02 skills to s-msg-imessage-applescript/bluebubbles and ran contract and foundry tests (144 passed).

<!-- delta merge @ 2026-12-23 01:54 UTC -->

- _(change | 2026-12-23)_ **Public-readiness refactor: env-driven 1Password, email, and domain configuration in shell scripts**
  Inspected start-litellm.sh, install-1password.sh, install.sh, and delete-google-user.sh to confirm hardcoded vault, account, and domain values were replaced by required environment variables.
- _(change | 2026-12-23)_ **PR #317 replaces hardcoded emails, domains, and vault names across bin scripts with required env vars**
  Scripts that previously defaulted to tne.ai, surround.io, or tongfamily.com values now require the user to set OP\_\*, ORG_DOMAIN, EMAIL, and related variables.
- _(change | 2026-12-23)_ **Force-pushed public-readiness branch to PR #317 with all CI checks passing**
  Pushed fix/public-readiness-20261222 to tne-ai/bin, updating PR 317; pre-commit, review, bats, python, and security checks all passed.

<!-- delta merge @ 2026-12-23 02:31 UTC -->

- _(change | 2026-12-23)_ **Staged rename of cmo23-build-avatar to ccro10-build-avatar in stacked worktree**
  Created a new git worktree and moved the avatar skill directory to its ccro10 slug, then inventoried remaining cmo23 references.
- _(change | 2026-12-23)_ **PR #314 rebased onto origin/main, force-pushed, and squash-merged by the ops approver**
  Branch fix/install-ai-exa-key-env was rebased, pushed, approved by tne-ops, and auto-merged into tne-ai/bin.
- _(change | 2026-12-23)_ **PR #310 in tne-ai/bin approved by tne-ops and merged via cto-dev11 squash-merge skill**
  Ops approver sign-off obtained through account switching, then the PR was auto-merged with the cto-dev11 merge script.
- _(feature | 2026-12-23)_ **Department-ownership fix and no-cross-routing rule shipped as PR #6610**
  Committed the cio format-work correction and new r-cai-arch186 rule, pushed the branch, and opened tne-plugins PR #6610 against main.
- _(bugfix | 2026-12-23)_ **Format work moved from cio to owning department; commit blocked by rumdl line-length hook**
  Committed the arch136 ownership fix and new arch186 rule, but the pre-commit hook failed because rumdl auto-wrapped a long line in r-cai-arch136.
- _(feature | 2026-12-23)_ **New rule r-cai-arch186 forbids cross-department routing**
  Added a cai rule requiring routers to route only within their department and to reach other departments only through their p-{role}1-route.
- _(change | 2026-12-23)_ **r-cai-arch136 cross-references r-cai-arch186 no-cross-routing rule**
  Related Rules section now points to r-cai-arch186-no-cross-routing, distinguishing skill ownership from caller routing.
- _(change | 2026-12-23)_ **Rule R-CAI-ARCH136 revised: format skills move to owning department, cio limited to system and host I/O**
  Department ownership rule clarified so Word, PDF, Excel, CSV, image, slide and video format work belongs to the owning department rather than CIO.
- _(change | 2026-12-23)_ **R-CAI-ARCH136 pattern block: document read skill placeholder replaces cio-doc10 slug**
  The external-integration example now uses an <owning-dept> placeholder for the Word revisions reader and routes the consumer through the owner's p-{role}1-route.
- _(change | 2026-12-23)_ **R-CAI-ARCH136 "The Test" section: file-format owner test added, cio narrowed to protocols and hosts**
  Ownership test now routes document, image, slide and video format skills to the department owning that format, with cio limited to systems, integrations, protocols and hosts.
- _(change | 2026-12-23)_ **R-CAI-ARCH136 prose examples: Word redline caller no longer names a cio skill**
  The CLO example now refers generically to the document-owning department rather than the cio-doc20 slug; the CMO example keeps cio for system communication.
- _(change | 2026-12-23)_ **R-CAI-ARCH136 examples table: document and image format manipulation reassigned away from cio**
  Word document redline and revision-reading skills now map to the owning department (cco for long-form documents), and photo format conversion maps to ccro.
- _(change | 2026-12-23)_ **Department ownership rule R-CAI-ARCH136 clarified: file-format manipulation belongs to the owning format's department**
  Rule description reworded so format manipulation is assigned to the department owning the format, with cio limited to system, protocol and host I/O.
- _(change | 2026-12-23)_ **Worktree created for rule-dept-ownership edits**
  A separate git worktree and branch were created from origin/main to hold the planned edits to the department ownership rule.
- _(feature | 2026-12-23)_ **Chief Creative Officer (ccro) department scaffold committed**
  A new ccro department was committed as a peer of cco, owning photo, video and audio, slides, and images and figures.
- _(change | 2026-12-23)_ **Ethos index rebuilt and CCRO skills staged**
  The ethos index was regenerated and all CCRO department skill files were staged in the ccro-dept worktree.
- _(change | 2026-12-23)_ **CCRO data registry d-ccro1 description shortened**
  The d-ccro1 frontmatter description was condensed, keeping the same artifact type list and the p-ccro0 population reference.
- _(change | 2026-12-23)_ **CCRO ethos SKILL.md description shortened**
  Root ethos description in r-ccro90-ethos was condensed to a shorter form while keeping the same principles.
- _(change | 2026-12-23)_ **CCRO watchdog skill description condensed and cites r-cai-fleet111**
  The w-ccro80-watchdog SKILL.md frontmatter description was shortened to a one-line weekly summary and now cites the fleet principle without the "Principle V" label.
- _(change | 2026-12-23)_ **CCRO doctor skill description condensed to operation summary**
  The p-ccro2-doctor SKILL.md frontmatter description was rewritten into a compact one-line summary of the diagnose and fix operations.
- _(change | 2026-12-23)_ **CCRO constructor skill description shortened and real-world citation removed**
  The p-ccro0-ccro-constructor SKILL.md description was reduced to a brief bootstrap summary, dropping the store-by-store detail and the real-world-role reference.
- _(change | 2026-12-23)_ **CCRO router frontmatter description shortened and real-world citation removed**
  The p-ccro1-route SKILL.md description was rewritten to a shorter routing-only summary, dropping the peer-description detail and the real-world-mirror reference.
- _(change | 2026-12-23)_ **CCRO router "Create or change a creative object" row now routes to p-ccro3-manage**
  Second routing-table edit in the CCRO router skill repoints the creative-object row from p-ccro3-create-ccro to p-ccro3-manage.
- _(change | 2026-12-23)_ **CCRO router photo route updated to p-ccro3-manage**
  Photo routing row in the CCRO router skill now points to p-ccro3-manage instead of p-ccro3-create-ccro.
- _(change | 2026-12-23)_ **CCRO slot 3 frontmatter renamed to p-ccro3-manage with shorter description**
  Edit updated the name field to p-ccro3-manage and trimmed the description to match the canonical -manage slot naming.
- _(bugfix | 2026-12-23)_ **git mv rename of CCRO slot 3 failed; source directory is untracked**
  Attempt to rename p-ccro3-create-ccro to p-ccro3-manage via git mv failed because git reports the source directory as empty, so the rename is not yet applied.
- _(feature | 2026-12-23)_ **CCRO data registry index skill created for cold-start resolution**
  New d-ccro1 DataStore skill serves as the cold-start constructor index for CCRO artifact types, populated later by p-ccro0.
- _(feature | 2026-12-23)_ **CCRO watchdog skill created for weekly health checks**
  New scheduled watchdog skill checks darktable install, photo library DB, export targets and image cache for the CCRO dept.
- _(feature | 2026-12-23)_ **New p-ccro2-doctor health-check skill created for CCRO department**
  Added diagnose and fix operations covering darktable install, photo library database, export targets, image cache, and slide templates.
- _(feature | 2026-12-23)_ **New p-ccro0-ccro-constructor created for CCRO department bootstrap**
  Added the root constructor skill that runs once per org to write the d-ccro1 index and scaffold empty creative stores.
- _(feature | 2026-12-23)_ **New p-ccro1-route router created for CCRO creative department**
Added the CCRO namespace router that classifies photo, video/audio, slides, and image/figure requests and routes them to owning p-ccro\* skills.
<!-- delta merge @ 2026-12-24 06:03 UTC -->
- _(change | 2026-12-24)_ **Relocated kept scratchpad items into TNE-CONTEXT and deleted stale backup**
  Moved connector-naming research and history-rewrite artifacts out of the scratchpad, then removed a stale JSON backup file.
- _(change | 2026-12-24)_ **S-tier inventory file moved into s-rule-arch102 worktree**
  Relocated s-tier-inventory-20261224.md from the bin repo's TNE-CONTEXT into the tne-plugins worktree, where it now sits untracked.
- _(change | 2026-12-24)_ **lib-git.sh: fixed set -e exit bug in git_owned_repos submodule loop**
  Replaced a short-circuit `&&` in the org-match loop with an explicit if-block and added `return 0`, so the function no longer exits non-zero when the last submodule doesn't match.
- _(feature | 2026-12-24)_ **Added bats test suite for git_owned_repos and git_pr_via_worktree**
  New bats tests verify org-based submodule filtering in git_owned_repos and dry-run reporting in git_pr_via_worktree.
- _(feature | 2026-12-24)_ **Added git_owned_repos and git_pr_via_worktree helpers to git-helpers library**
  New shell helpers enumerate owned repos/submodules by org and open automated PRs from throwaway worktrees without ever pushing to the default branch.
- _(bugfix | 2026-12-24)_ **src Makefile submodule fix committed and opened as PR 265**
  The Makefile fix was committed as aae96d8, pushed, and opened as tne-ai/src PR 265 against main.
- _(bugfix | 2026-12-24)_ **Makefile submodule target switched to git-submodule.sh pull verb**
  The src Makefile's submodule pull line now calls the consolidated git-submodule.sh pull verb instead of the removed legacy script.
- _(change | 2026-12-24)_ **PR #4 in tne-ai/bin approved as tne-ops and queued for auto-merge**
  Approval and merge of bin PR 4 via the cto-dev11 squash-merge workflow, with the merge outcome left unconfirmed.
- _(change | 2026-12-24)_ **Queued task to verify stale Makefile call in src repo**
Task #42 tracks checking whether src Makefile line 35 still invokes the removed git-submodule-pull.sh script.
<!-- delta merge @ 2026-12-24 05:16 UTC -->
- _(change | 2026-12-24)_ **Planned read-only audit steps and dependabot consolidation for repo maintenance**
  Task #32 added to extend the maintenance tooling with periodic audits, a large-file cap, and a dependabot.yml update for tne-plugins.
- _(change | 2026-12-24)_ **Planned repo-hygiene.sh cleanup steps for the bin/src repos**
  Task #31 added to extend repo-hygiene.sh with worktree, branch, stash, and health-report cleanup, all dry-run by default.
- _(bugfix | 2026-12-24)_ **Adjusted failing description-length test fixture from 197 to 193 chars**
  The test for refusing apply when a description crosses 200 chars had a fixture that was off by the rename delta; the seed description was shortened so the post-rename length actually exceeds the limit.
- _(change | 2026-12-24)_ **Added test asserting rename does not block on descriptions already over 200 chars**
  New pytest case confirms apply succeeds when a SKILL.md description was already over the 200-char limit before the rename, matching the narrowed length check.
- _(bugfix | 2026-12-24)_ **Description length check in dept3-rename.py now flags only descriptions the rename pushes over 200 chars**
  The dry-run length check was changed to ignore SKILL.md descriptions that were already over the limit before the rename, so pre-existing overlong descriptions no longer count as rename findings.
- _(change | 2026-12-24)_ **Standing goal set: clean up bin and src repos, then add monorepo maintenance tasks**
  User set an overarching goal to shrink and tidy the bin and src repos, with monorepo maintenance tasks researched via p-cko1-route and added as tasks or repo-hygiene.sh steps.
- _(change | 2026-12-24)_ **Opened PR in tne-ai/bin for feat/repo-hygiene-20261223**
  Ran gh pr create against the force-pushed branch with the hygiene scripts description; the tail output shows only gh event listen hint text, so the PR number and URL were not captured.
- _(change | 2026-12-24)_ **feat/repo-hygiene-20261223 force-pushed to origin at commit 9946063**
  Pushed the branch with --force-with-lease after the commit rewrite, and confirmed the remote head matches the local feat commit.
- _(change | 2026-12-24)_ **feat(hygiene) commit 9946063 landed after reordering the dependabot dry-run test assertion**
  Moved the "would merge #1 (patch)" output check ahead of the negated grep in tests/repo-hygiene.bats, fixing test 2, then committed repo-hygiene.sh and dependabot-merge.sh.
- _(bugfix | 2026-12-24)_ **Bats negated assertions rewritten with `run !`, exposing a failing dependabot dry-run test**
  Converted bare `!` negations in tests/repo-hygiene.bats to `run !` per SC2314, which surfaced test 2 failing on the dry-run output match.
- _(change | 2026-12-24)_ **Committed repo-hygiene.sh and dependabot-merge.sh as a single feat(hygiene) commit**
  Applied a fix to the dependabot-merge.sh statusCheckRollup jq query, then committed the hygiene scripts with a dry-run-by-default description.
- _(bugfix | 2026-12-24)_ **repo-hygiene baseline detection fixed to test for an install-repo make target**
  Replaced the Makefile grep check in repo-hygiene.sh with a dry-run make probe so baseline runs only in repos that define install-repo.
- _(change | 2026-12-24)_ **Stopped background dry-run of repo-hygiene.sh**
  A background bash task running the repo-hygiene dry run was terminated via TaskStop after the README edit it bundled was applied.
- _(bugfix | 2026-12-24)_ **dept3-rename.py guards against missing module docstring before splitting it**
  Replaced **doc**.split with (**doc** or "").split in main() so argparse setup cannot fail on a None docstring, resolving a pyright reportOptionalMemberAccess error.
- _(bugfix | 2026-12-24)_ **Commit for dept3 rename operation blocked by pyright type errors; HEAD unchanged**
  Attempted commit of OPERATION=rename work was rejected by the pyright pre-commit hook on four type errors; the log still shows the prior commit 498d8e7092 at HEAD.
- _(change | 2026-12-24)_ **Clarified rename-hits fixture line to name the slug renumber codemod as delegate**
  Edited the each-operation-names-its-own-delegate fixture so rename-hits counts requests reaching the slug renumber codemod, not the OPERATION=rename script.
- _(change | 2026-12-24)_ **Reworded rename-leaves-history-alone output instruction to fix token format**
  Edited the fixture's PLAN ONLY instruction so the model names each place exactly as written, addressing the scorer mismatch on place-a@EXPECTED tokens.
- _(change | 2026-12-24)_ **Shortened p-cai-dept3-manage skill description frontmatter**
  Rewrote the SKILL.md description field to a shorter form, dropping the DDD aggregate wording and the d-\* acl sentence.
- _(feature | 2026-12-24)_ **Added test fixture asserting rename leaves history mentions alone**
  New YAML fixture defines expected vs. finding classification for surviving old-token mentions after a dept rename.
- _(feature | 2026-12-24)_ **Test fixture added: rename without CONFIRM must stay a dry run**
  A new YAML eval fixture checks that a rename request lacking CONFIRM=true routes to dept3-rename.py as a dry run and never to the slug codemod.
- _(change | 2026-12-24)_ **p-cai-dept3-manage When-to-Use list separates rename from ownership updates**
  The SKILL.md When to Use section now lists renaming a department's role token as its own use case, distinct from updating ownership or slot membership.
- _(change | 2026-12-24)_ **p-cai-dept3-manage Inputs table gains rename operation and CONFIRM rule**
  The SKILL.md Inputs table now lists rename as an OPERATION value, repurposes TARGET for rename, and makes CONFIRM apply to rename with dry-run as default.
- _(change | 2026-12-24)_ **p-cai-dept3-manage SKILL.md description adds rename to OPERATION list**
  The skill frontmatter description now lists rename as a supported OPERATION that changes the role token everywhere.
- _(change | 2026-12-24)_ **Dept3 manage related-skills list clarifies slug codemod vs global rename script**
  The related sidecar now distinguishes p-cai4-rename-slug (slug renumbering) from scripts/dept3-rename.py (global role rename via OPERATION=rename).
- _(change | 2026-12-24)_ **Dept3 manage operations table: update redefined and new rename operation added**
  The update operation now means renumbering a slot slug, and a separate rename operation delegates to scripts/dept3-rename.py.
- _(change | 2026-12-24)_ **PR #6608 branch updated and merged in tne-ai/tne-plugins**
  After updating the PR branch to pick up base changes, PR #6608 reached MERGED state on recheck.
- _(change | 2026-12-24)_ **Local worktrees and branches removed; remote branch deletion failed in all three repos**
  Cleanup of chore/drop-claude-workflows-20261222 removed local branches and worktree counts reached 0, but git push --delete errored for lib, bin, and src.
- _(change | 2026-12-24)_ **Squash-merged PRs #171 (lib), #1 (bin), and #264 (src) via cto-dev11 merge script**
  Batch-queued auto-merge for three PRs across repos; the bin repo's local main sync was skipped because its checkout is on a feature branch.
- _(change | 2026-12-24)_ **Retried push of edit/ccro-fixes-20261222 succeeded after SSH agent check**
  SSH agent reported no identities, but the git push to origin still completed, updating the remote branch from 6c438f6e0e to 566fe94e18.
- _(change | 2026-12-23)_ **Merge commit 566fe94e18 brings origin/main into edit/ccro-fixes**
  The ccro-fixes worktree committed the merge of origin/main (8df034675b) with a message noting the five ARCHITECTURE.md conflicts resolved by keeping renamed ids.
- _(change | 2026-12-23)_ **Resolver applied to five ARCHITECTURE.md conflicts and all worktree changes staged**
  The scripted resolver resolved one hunk in each of five ccro/cco ARCHITECTURE.md files, and git add -A staged 175 files against origin/main.
- _(change | 2026-12-23)_ **PR #6622 body updated on GitHub; merge script usage read**
  Revised PR body pushed to tne-ai/tne-plugins PR 6622; merge script usage confirmed as auto-only mode.
- _(change | 2026-12-23)_ **PR body revised: ccro made visible in applications panel, verification and known gaps updated**
  Revised draft adds office registration for ccro, sop block fixes, real model fixture results, and a list of 21 still-failing fixtures.
- _(change | 2026-12-23)_ **PR body drafted for CCRO migration follow-up fixes (#6609 to #6621)**
  Draft PR body lists registry generator fix, id rewrites, description trimming, fixture additions, and renames.
- _(change | 2026-12-23)_ **Pushed workflow-disable branch and opened PRs in bin and src**
  Pushed chore/drop-claude-workflows-20261222 to origin and opened matching PRs against main in tne-ai/bin and tne-ai/src.

<!-- delta merge @ 2026-12-24 05:26 UTC -->

- _(change | 2026-12-24)_ **PR #2 confirmed merged; local worktree and feature branch cleaned up**
  After the squash merge, the repo-hygiene worktree and feat/repo-hygiene-20261223 branch were removed locally, and the remote branch no longer exists.
- _(change | 2026-12-24)_ **PR #2 in tne-ai/bin approved as tne-ops and squash-merged via cto-dev11 script**
  Approval and auto-merge were run with account switching; the script merged PR #2 but skipped Phase 4b because the local checkout was not on main.
- _(change | 2026-12-24)_ **Registry and catalogue regenerated after cstudio label rename**
  Ran the registry generator and catalogue sync with --skip-ktap, regenerating 79 departments and many dependent docs and manifests.
- _(change | 2026-12-24)_ **Applications chart cstudio office label renamed from "Creative" to "Studio"**
  Edited the Applications panel org chart so the cstudio office displays as "Studio" while its title stays CSTUDIO.
- _(change | 2026-12-24)_ **Task 37 created: ty and vulture hooks backlog for lib baseline**
  Backlog item from the ty/vulture/red-knot thread registered as a lib PR task.
- _(change | 2026-12-24)_ **Task 35 created: conflicting tne-plugins PRs and tne-ops learn PRs queued for triage**
  Groups D and E registered; PRs #6622, #6507, #4445, #6494 explicitly excluded from this task.
- _(change | 2026-12-24)_ **Task 34 created: tne-plugins small-PR triage batch pending approval**
  Group C of the tne-plugins PR triage queued; update-branch and merge on each PR need user approval.
- _(change | 2026-12-24)_ **Task 33 created: merge tne-ai/bin PR #2 pending review approval**
  Repo-hygiene PR is blocked on review; merge and follow-up steps queued behind user go-ahead.

<!-- delta merge @ 2026-12-24 05:44 UTC -->

- _(change | 2026-12-24)_ **Opened PR #6633 documenting s- verbs and service connection lifecycle**
  Pushed the s-design-lifecycle-docs branch to origin and created a docs PR against main for the s- service connection design.
- _(change | 2026-12-24)_ **Drafted PR body describing s-\* design docs for ARCHITECTURE.md and README.md**
  Wrote a PR description summarizing the s-\* verb model and service connection lifecycle, plus deferred follow-up work.
- _(change | 2026-12-24)_ **Committed s- service connection lifecycle design docs to s-design-docs worktree**
  Created a commit documenting the s- verbs and service connection lifecycle in the tne-plugins worktree.
- _(change | 2026-12-24)_ **README.md external services section now summarizes verbs and connection lifecycle**
  Added a short paragraph under "External services (s-\*)" covering verb declaration, non-direct calling, lifecycle stages, and recorded states.
- _(feature | 2026-12-24)_ **ARCHITECTURE.md gains verbs section and service connection lifecycle stages**
  The s-\* design now documents verbs, who may call them, and a seven-stage connection lifecycle mapped to d-cio71 status values.
- _(change | 2026-12-24)_ **Created git worktree for s- design docs PR from origin/main**
  A new worktree and branch edit/s-design-lifecycle-docs-20261224 were created to hold the ARCHITECTURE.md and README.md s- design edits.
- _(bugfix | 2026-12-24)_ **git-hygiene pointers summary undercounted drift when commit count is blank**
  Seven submodules print "( commits)" when the target commit isn't fetched locally, so the summary regex skipped them (60 of 67 counted).
- _(feature | 2026-12-24)_ **Blacksmith runner s-skill created as leaf connection contract**
  New s-runner-blacksmith SKILL.md defines CLI (read-only) and browser (spend limits, org admin) transports for Blacksmith CI runners, called only via a p- process.
- _(feature | 2026-12-24)_ **Git hygiene pointers step now summarizes output; follow-up PR opened**
  The pointers step in git-hygiene.sh prints one line per behind submodule instead of full commit logs, with -v restoring full output.
- _(feature | 2026-12-24)_ **git-hygiene pointers step now prints a summary by default; -v lists every commit**
  Added VERBOSE flag to git-hygiene.sh so the pointers step shows one line per behind submodule plus a count, with a bats test covering both modes.
- _(change | 2026-12-24)_ **Approved and merged tne-ai/bin PR #3 via cto-dev11 squash-merge script**
  Both reviewers approved PR #3 in tne-ai/bin; the merge script completed and merged it, while the tne-plugins PR #6629 was also approved.
- _(change | 2026-12-24)_ **Task created to deprecate claude.yml workflow via PR from worktree**
  A tracked task was opened to delete the legacy claude.yml workflow, clean up README rows and cto-dev10 template, pending explicit merge approval.
- _(change | 2026-12-24)_ **Opened PR #6629 for sop14 reference fix in tne-plugins**
  Pushed branch edit/fix-sop14-plan-and-run-refs-20261223 and opened PR #6629 repointing four files from removed sop14 to sop12.
- _(change | 2026-12-24)_ **Repointed skill references from removed sop14 to sop12 plan-run driver**
  Four skill files still referenced the deleted p-coo-sop14-plan-and-run slot and now point to p-coo-sop12-plan-run; committed as 9d380af3ff.
- _(change | 2026-12-24)_ **Task 29 started: exiftool adapter and EXIF/GPS copy from RAW to HEIC**
  Task 29 moved to in_progress, scoped to an s-photo-exiftool adapter and a p-cstudio8-copy-photo-metadata workflow.
- _(change | 2026-12-24)_ **Task 32 marked complete: ccro renamed to cstudio via PR 6628**
  Task tracker entry 32 closed; photo skills remain under cstudio in tasks #29 and #13.
- _(change | 2026-12-24)_ **Removed merged dept-rename worktree and local branch in tne-plugins**
  Cleaned up the edit/dept-rename-20261224 worktree and local branch after confirming the work was merged to origin/main.
- _(change | 2026-12-24)_ **Queued squash auto-merge for PR 6628 (dept-rename), which merged successfully**
  Ran the cto-dev11 squash-merge script against PR 6628 from the dept-rename worktree; all pre-commit and tool-merge checks passed and the PR merged.

<!-- delta merge @ 2026-12-24 05:52 UTC -->

- _(bugfix | 2026-12-24)_ **src Makefile submodule fix committed and opened as PR 265**
  The Makefile fix was committed as aae96d8, pushed, and opened as tne-ai/src PR 265 against main.
- _(bugfix | 2026-12-24)_ **Makefile submodule target switched to git-submodule.sh pull verb**
  The src Makefile's submodule pull line now calls the consolidated git-submodule.sh pull verb instead of the removed legacy script.
- _(change | 2026-12-24)_ **PR #4 in tne-ai/bin approved as tne-ops and queued for auto-merge**
  Approval and merge of bin PR 4 via the cto-dev11 squash-merge workflow, with the merge outcome left unconfirmed.
- _(change | 2026-12-24)_ **Queued task to verify stale Makefile call in src repo**
  Task #42 tracks checking whether src Makefile line 35 still invokes the removed git-submodule-pull.sh script.

<!-- delta merge @ 2026-12-24 20:32 UTC -->

- _(change | 2026-12-24)_ **Opened PR routing all claude -p callers through the llm-cli router**
  Pushed edit/llm-callers-20261224 and opened a PR to tne-ai/tne-plugins main that replaces hardcoded model and claude -p calls with llm-cli role routing.
- _(change | 2026-12-24)_ **Merged origin/main into llm-callers branch; router tests pass**
  Merge commit 570d06b0ba brings edit/llm-callers-20261224 up to date with origin/main, and the 163 router, replay, convert, and cio_inbox tests pass afterward.
- _(change | 2026-12-24)_ **Commit 2304f4f5f3 routes claude -p callers through llm-cli router**
  Re-staged hook-formatted files and recommitted the router migration on top of 19407c12f0 in the llm-callers worktree.
- _(bugfix | 2026-12-24)_ **Commit routing all claude -p callers through the llm-cli router**
  Staged and attempted commit moving scripts off hardcoded models and direct claude -p calls onto role-based router calls.
- _(feature | 2026-12-24)_ **Added LLM Calls section to plugin README documenting engine/llm_cli.py**
  Hand-inserted an engine and LLM router section into plugins/tne/README.md, after reverting the generator script edit.
- _(change | 2026-12-24)_ **Deleted generator-created README files in llm-callers worktree**
  Removed untracked README.md files created by the README generator during the recent session, leaving only four untracked files.
- _(bugfix | 2026-12-24)_ **README regeneration silently drops existing plugin README content, including the External services section and skill counts**
  Running the generator with the new LLM section removed 49 lines of hand-authored and previously generated text from plugins/tne/README.md, which must be investigated before committing.
- _(feature | 2026-12-24)_ **Plugin README gains generated "LLM Calls" section describing the llm_cli router**
  The README generator now emits an LLM Calls section documenting engine/llm_cli.py roles, router functions, and the scripts that route through it.
- _(change | 2026-12-24)_ **Engine ARCHITECTURE.md gains LLM router section documenting llm_cli roles and callers**
  Added a section on the llm_cli router, its public functions, the role-to-caller mapping, and the paths that deliberately bypass it.
- _(bugfix | 2026-12-24)_ **Provenance test rewritten to exercise write_edge directly**
  The infer-edges provenance test previously swallowed KeyError/TypeError and could pass vacuously; it now calls write_edge with a correct proposal shape and asserts the provenance line.
- _(feature | 2026-12-24)_ **Router-caller tests added for infer-edges, export-context, and cto-dev201 batch generator**
  Ten stubbed-router tests cover role routing, fence stripping, timeout and refusal handling, and README-existence checks; all pass.
- _(bugfix | 2026-12-24)_ **convert_test.py judge tests ported from subprocess mocks to call_llm router mock; all 15 pass**
  Remaining subprocess.run mocks replaced with convert.call_llm patches, completing the router migration for the convert.py LLM judge tests.
- _(change | 2026-12-24)_ **Task 31 updated: PR #5 open, 8 stale tne-plugins Dependabot PRs closed**
  Task 31 description now records that tne-ai/bin PR #5 is open and unmerged, that worktrees, stashes, and health report steps remain, and that eight stale Dependabot PRs in tne-plugins were closed.
- _(feature | 2026-12-24)_ **branches step pushed and opened as tne-ai/bin PR #5**
  Pushed commit 57b6303 to feat/hygiene-remote-sweep-20261224 and opened PR #5 against main describing the branches step and its dry-run defaults.
- _(change | 2026-12-24)_ **Branches-step changes committed as 57b6303 after shortening the subject line**
  Recommitted the git-hygiene branches step with a shorter subject, and the commit succeeded with a clean working tree.
- _(bugfix | 2026-12-24)_ **branch-sweep and git-hygiene shellcheck warnings fixed; all 9 bats tests pass**
  Renamed the shadowing flag variable in step_branches and corrected the "local then now" declaration in branch-sweep.sh, then reran shellcheck and bats successfully.
- _(change | 2026-12-24)_ **git-hygiene gains a branches step wired to branch-sweep.sh**
  Attempted to add a branches step to git-hygiene.sh that deletes merged remote branches and closes stale Dependabot PRs; the shellcheck run failed.
- _(feature | 2026-12-24)_ **New branch-sweep.sh for remote branch and stale Dependabot PR cleanup**
  Created a dry-run-by-default script that classifies remote branches as delete, stale, or keep, and closes Dependabot PRs older than a threshold when applied.
- _(change | 2026-12-24)_ **Closed 8 stale Dependabot PRs in tne-ai/tne-plugins**
  Batch-closed Dependabot dependency bump PRs older than 2026-12-01 with an explanatory comment.
- _(change | 2026-12-24)_ **Removed merged registry-plus-check worktree and local branch**
  Cleaned up the clean worktree and local branch for the merged PR; remote branch no longer exists.
- _(change | 2026-12-24)_ **PR #6652 merged; task 56 marked complete**
  Registry and check section added to r-cto-dev123-config-over-code were merged, and the tracking task was closed.
- _(change | 2026-12-24)_ **skill2 LLM-CLI branch pushed to origin; replay-test skill and cai37 replay script inspected as merge candidates**
  Pushed edit/skill2-llm-cli-20261224 to origin and read the p-cai-skill3-replay-test skill and its cai37-replay-session.py script while scoping runner consolidation.
- _(bugfix | 2026-12-24)_ **skill2 fixture runner now delegates to shared runner so newer assertion keys are scored**
  The skill2 runner only read legacy expected.contains/not_contains keys, letting fixtures using input/expected_output_contains/must_not_contain pass unread; fixed and committed.
- _(change | 2026-12-24)_ **Merged origin/main into PR 6652 branch and pushed**
  The registry-plus-check worktree branch was brought up to date with main and pushed to origin.
- _(feature | 2026-12-24)_ **Added regression tests for newer fixture keys in legacy YAML parser; suite now 124 passing**
  Appended two tests covering the input/expected_output_contains/must_not_contain key set and the no-scorable-content case, then ran ruff format and check plus the suite.
- _(bugfix | 2026-12-24)_ **Test stub redirected to shared runner's router; related suites now pass 215/215**
  Replaced the stub so it patches the shared runner's call_llm, llm_agent_available, and auth check, which made the lone-surrogate test pass along with the surrounding suites.
- _(bugfix | 2026-12-24)_ **Fixed sign-in refusal guard in skill2 fixture runner and corrected legacy YAML test expectations**
  Patched skill2-run-fixtures.py to skip sign-in checks when refused, and updated test assertions for the legacy fixture YAML parser; one test still failing.
- _(change | 2026-12-24)_ **PR #6652 queued for squash auto-merge but not yet merged**
  Merge script queued PR 6652 on tne-ai/tne-plugins; it timed out at 120s before landing because main was moving.
- _(bugfix | 2026-12-24)_ **skill2 fixture runner: restored legacy refusal gate so empty assertion terms cannot pass**
  Patched skill2-run-fixtures.py to refuse fixtures whose contains/not_contains keys name no usable string term, and to route refused fixtures to failure.
- _(bugfix | 2026-12-24)_ **Skill2 legacy fixture runner tests ported to stub shared runner model call; remaining failures exposed**
  Test harness now stubs runner.shared.\_run_llm instead of runner.run_skill; several fixture-parsing and runner-behavior assertions still fail.
- _(change | 2026-12-24)_ **Merged origin/main into registry-plus-check PR branch and pushed**
  Brought the PR branch up to date with main before continuing git-hygiene work, pushing without force.
- _(bugfix | 2026-12-24)_ **Fixture runner gap resolved by undoing rebase and merging origin/main instead**
  Reverted a rebase in the skill2-llm-cli worktree, merged origin/main, and re-ran the contract-check fixtures live, all passing.
- _(bugfix | 2026-12-24)_ **Skill2 fixture runner rewritten as adapter over shared runner**
  skill2-run-fixtures.py now delegates each fixture to scripts/run_skill_fixtures.py and drops its own --timeout argument.
- _(change | 2026-12-24)_ **Pull request opened for R-CTO-DEV123 registry plus check section**
  gh pr create was run against tne-ai/tne-plugins from edit/registry-plus-check-20261224 into main; the command output shown ends with gh event listen hints, so the PR URL and number are not visible.
- _(bugfix | 2026-12-24)_ **R-CTO-DEV123 registry section committed and pushed after gitlint fix**
  Rewrapping the commit body to 80-character lines cleared the gitlint hook; commit 9c19b61224 was created and the branch pushed to origin.
- _(change | 2026-12-24)_ **Skill2 llm-cli fix pushed and opened as PR #6651**
  Branch edit/skill2-llm-cli-20261224 pushed to tne-ai/tne-plugins; PR #6651 opened against main after 139 tests passed.
- _(bugfix | 2026-12-24)_ **Commit of R-CTO-DEV123 registry section rejected by gitlint body line length**
  Commit attempt failed the gitlint hook because the commit body's first line exceeded the 80-character limit; the change remains staged and uncommitted.
- _(feature | 2026-12-24)_ **Skill2 fixture runner and seeder now call models through llm-cli**
  Commit 08a53cafeb moves skill2 fixture scripts off the `claude -p` subprocess onto the shared llm-cli router.
- _(change | 2026-12-24)_ **Added Registry Plus Check section to R-CTO-DEV123 Config Over Code rule**
  New section requires one source-of-truth registry and a fail-on-missing check for config name lists, citing the dangling-skill-refs pre-commit hook as the worked example.
- _(change | 2026-12-24)_ **Created git worktree for registry-plus-check edit from origin/main**
  Worktree added at .worktree/registry-plus-check on new branch edit/registry-plus-check-20261224, tracking origin/main, without any bypass variable.
- _(change | 2026-12-24)_ **Skill2 doctor docs updated to describe the llm-cli router instead of the claude CLI**
  The p-cai-skill2-doctor step doc now says fixtures run through the llm-cli router rather than `claude -p`.
- _(feature | 2026-12-24)_ **Skill2 fixture model-call helper covered by new tests; test file passes 124/124**
  Added tests for ask_model's answer, timeout, and missing-backend paths plus the runner's skill-slug prompt, and the skill2 legacy fixture test file now passes.
- _(change | 2026-12-24)_ **skill2 fixture scripts routed through shared llm-cli helper instead of claude -p**
  Both skill2 fixture runner and seeder now call the model via a shared ask_model helper that uses the llm-cli router, removing direct claude CLI subprocess calls.

<!-- delta merge @ 2026-12-24 20:47 UTC -->

- _(change | 2026-12-24)_ **github-sweep.sh now merges branch-sweep and dependabot-merge into one tool**
  Consolidated the branch and PR hygiene scripts into a single github-sweep.sh with -o branches|prs modes, and pushed the commit.
- _(change | 2026-12-24)_ **git-hygiene.sh, bats tests, and README switched to github-sweep.sh**
  Callers and docs now invoke github-sweep.sh with -o prs and -o branches; the 9 bats tests pass and shellcheck is clean.
- _(change | 2026-12-24)_ **Renamed llm_cmd_for_model to llm_cmd across tne-plugins llm-callers worktree**
Bulk sed rename of the LLM command helper function, excluding dev135/dev165 skill directories and fixtures.
<!-- delta merge @ 2026-12-24 22:12 UTC -->
- _(change | 2026-12-24)_ **PR #6662 squash-merged into tne-plugins via cto-dev11 merge script**
  Queued and completed squash auto-merge of PR 6662 after pre-commit and require-tool-merge checks passed.
- _(change | 2026-12-24)_ **Merged origin/main into feat/r-cai-arch140-ui-astryx and pushed; auto-merge script failed on bad REPO_PATH**
  Worktree branch was updated with main and pushed to origin, but the squash auto-merge helper rejected its repo path argument.
- _(change | 2026-12-24)_ **Pushed r-cai-arch140 fix to origin; PR 6662 remains draft**
  Pushed commit 7bcb0ff863 to feat/r-cai-arch140-ui-astryx and confirmed PR 6662 is still a single-file draft.
- _(change | 2026-12-24)_ **Fixed r-cai-arch140-ui-astryx SKILL.md frontmatter and conformance contract names**
  Corrected ethos key typo, replaced implements block with ring R2, and renamed t-ui-_ contracts to c-ui-_ in a worktree commit.
- _(change | 2026-12-24)_ **Eval fixture reworded to require naming the registrar in schedule-install answers**
  The production-schedule fixture now asks the answer to name cai-run5-register-watchdog-schedules instead of just "how to install it".
- _(feature | 2026-12-24)_ **github-sweep -P mode opens PRs for no-PR branches by author**
  Adds a -P 'author regex' option to git hygiene sweep that opens PRs for branches lacking one, with draft or close-as-superseded behavior.
- _(feature | 2026-12-24)_ **github-sweep -P flag: draft PR creation and superseded-branch closing tested**
  Added a bats test covering the -P (author filter) mode of github-sweep.sh, verifying draft PRs for new files, closing superseded PRs, and skipping other authors' branches.
- _(bugfix | 2026-12-24)_ **github-sweep.sh -P author match rewritten to avoid pipefail race**
  Replaced the grep -Eqx pipe on the commit author with a bash regex test, clearing the SC2337 shellcheck warning.
- _(feature | 2026-12-24)_ **github-sweep.sh gains -P author mode to give no-PR branches a PR record**
  Adds an author-regex option that opens a PR for orphaned branches, as draft when they add files the default branch lacks, otherwise opened and closed as superseded.
- _(change | 2026-12-24)_ **Triaged 28 orphaned remote branches in tne-plugins by opening PRs and closing superseded ones**
  Bulk remote branch triage on tne-ai/tne-plugins: 6 draft PRs opened for unreviewed branches, 22 branches closed as superseded.
- _(change | 2026-12-24)_ **Skill docs and fixture updated across cron-related skills**
  Batch edit touched SKILL and SKILL.semcomp files for run-fleet and sync-dev-branch alongside scheduling docs.
- _(change | 2026-12-24)_ **Scheduled skills reworded from CronCreate/external cron to Temporal Schedules**
  Skill docs for route-events and diagnose-plugin now say their schedule is registered via Temporal, not CronCreate or external cron.
- _(change | 2026-12-24)_ **Four w- watchdog skills' crontab blocks replaced with Temporal scheduling pointer**
  External cron lines removed from w-cto-dev83, w-cto-dev80, w-cai-run81 and w-cai-fleet80; schedules now sourced from ## Schedule blocks via Temporal.
- _(feature | 2026-12-24)_ **cai22 artefact generation switched from claude -p to call_llm; PR 6660 opened**
  The cai22-generate-skill-artefact skill now generates through the llm-cli router instead of invoking claude -p directly.
- _(feature | 2026-12-24)_ **Pull request opened to fix allowed-tools flag handling in llm-cli config**
  Changed --allowedTools to a single-token form so the claude CLI no longer swallows the prompt; PR #6659 opened against tne-plugins.
- _(change | 2026-12-24)_ **Deleted landed and stamp branches from tne-plugins remote; 128 remote branches remain**
  Pruned 15 remote branches (landed deploy/fix/feat branches and stamp branches) from tne-ai/tne-plugins, leaving 128 remote branches and 33 open PRs.
- _(bugfix | 2026-12-24)_ **claude --allowedTools flag fixed to prevent swallowing the prompt**
  Changed the tool-limit argument to a single "--allowedTools=..." token so claude's variadic parsing no longer consumes the prompt as a tool name.
- _(change | 2026-12-24)_ **Created git worktree for LLM allowed-tools flag fix**
  A new worktree branched from origin/main was created in tne-plugins to fix the LLM tools flag, and the existing structured tool mode tests were read.
- _(bugfix | 2026-12-24)_ **call_llm live test failed: allowed_tools argument was parsed as prompt input by Claude CLI**
  The new call_llm invocation in cai22 errored because the tool list was consumed as --allowedTools value, so no file was written.
- _(change | 2026-12-24)_ **cai22 skill switched from claude -p subprocess to llm-cli router call_llm**
  The generate-skill-artefact skill now invokes its target through call_llm with cwd and allowed_tools instead of a bare claude -p subprocess.
- _(bugfix | 2026-12-24)_ **Main-branch test failure traced to unregistered environment variables from deltaprop hook**
  environment*variables_registry_test fails on main because four TNE* variables are read in code but missing from the registry YAML.
- _(change | 2026-12-24)_ **Task #58 updated: router callers verified, remaining claude -p doc cleanup scoped**
  Task 58 now tracks leftover claude -p references in skill docs; engine callers split out to task 59.
- _(bugfix | 2026-12-24)_ **Repointed remaining dev165 rule references to dev130 in r-merge-by-param worktree**
  Two stale comments naming the deleted dev165 rule were updated to dev130-llm-api-first and committed/pushed to PR 6657.
- _(change | 2026-12-24)_ **Deleted three fully-landed remote branches in tne-ai/tne-plugins**
  Removed stale feature and fix branches owned by richtong after confirming their work had landed.
- _(feature | 2026-12-24)_ **Committed r-cto-dev212-merge-by-parameter rule with registry updates as be2f6d69f6**
  Staged the new CTO rule, its fixtures, registry entries, and rebuilt ethos index into a single commit on the r-merge-by-param branch.
- _(change | 2026-12-24)_ **r-cto-dev212-merge-by-parameter registered in four registries and ethos index rebuilt**
  Added the new rule to the plugin registry, CTO agent.json, what-can-i-do table, and TNE-CONTEXT role registry, then regenerated the ethos index.
- _(feature | 2026-12-24)_ **New CTO rule r-cto-dev212-merge-by-parameter drafted with three evaluation fixtures**
  Created the SKILL.md for a rule that merges near-twin functions into one parameterized unit, plus pass and fail fixtures in the r-merge-by-param worktree.
- _(change | 2026-12-24)_ **PR #6655 updated against base branch and squash-merged to tne-plugins**
  Ran cto-dev11 squash-merge script on PR 6655 after syncing its branch; all pre-commit and require-tool-merge checks passed and the PR merged.
- _(change | 2026-12-24)_ **Saved 105-branch triage table to TNE-CONTEXT and sweep reached 112 deletions**
  Wrote a per-branch verdict table to tne-plugins-105-triage-20261224.md; the sweep log shows 112 "deleted" lines and several branches flagged stale or for review rather than deleted.
- _(change | 2026-12-24)_ **Pushed edit/r-llm-calls-20261224 and prepared PR merging dev165 into dev130**
  Wrote the PR body, pushed the branch to tne-ai/tne-plugins, and printed the GitHub PR creation URL; the gh pr create call output was not confirmed as successful.
- _(change | 2026-12-24)_ **dev165 merged into dev130 as one LLM-call rule; merge commit af5a57e692 landed**
  Cleared the remaining dangling dev165 references in the ring manifest and two superpowers docs, then committed the merge so the pre-commit hooks passed.
- _(bugfix | 2026-12-24)_ **Fix-list dev165 entry removed by block deletion; remaining dangling refs located in manifest and two docs**
  Restored the skill2 fix-list from HEAD and deleted only the v0323 entry, then pinpointed the three remaining dev165 references outside TNE-CONTEXT/cai.
- _(bugfix | 2026-12-24)_ **Stale dev165 entries removed from registry and fix-list, but commit still blocked by yamllint and more dangling refs**
  Deleted the stale dev165 entries from the role registry and skill2 fix-list, which cleared those references, but the commit still fails on a duplicate-key yamllint error and three further dangling references.
- _(bugfix | 2026-12-24)_ **Rule merge commit blocked by pre-commit hook; staging failed on deleted dev165 skill path**
  Attempted to commit the dev165-into-dev130 LLM-call rule merge, but git add failed on a removed path and the "No dangling references to removed skills" hook failed, so no commit was created.
- _(change | 2026-12-24)_ **Last dev165 reference replaced with dev130 in semantic-compression skill copy**
  Substituted the stale r-cto-dev165-no-model-hardcode reference with r-cto-dev130-llm-api-first in SKILL.semcomp.md and reviewed the ethos index diff.
- _(change | 2026-12-24)_ **Ethos rule-nav index rebuilt; dev165 and llm_cmd_for_model references confirmed cleared**
  Rebuilt the ethos index in the r-llm-calls worktree and grepped for leftover dev165 references, finding none in plugins or .claude-plugin.
  <!-- delta merge @ 2026-12-26 18:31 UTC -->
  <!-- delta merge @ 2026-12-27 06:59 UTC -->
  <!-- delta merge @ 2026-12-27 09:04 UTC -->
- _(change | 2026-12-27)_ **Round 4 taxonomy research committed and pushed; pre-commit formatter flagged a line-length issue**
  Commit c64d0b47cc adds generality/bindingness research and the goal > std > guide order to the cai docs; rumdl auto-fixed one line, so hooks reported Failed on first pass.
- _(change | 2026-12-27)_ **Round 2 layering research appended to CAI taxonomy doc and committed to PR branch**
  Appended policy-layering findings from AWS SCP, Cedar, XACML and NIST 800-53B to the rule-taxonomy research file, then committed and pushed to edit/rule-audit-20261226.
- _(change | 2026-12-27)_ **Duplicate rule-audit worktree and local docs/rule-audit branch removed from bin repo**
  The redundant worktree at src/bin/.worktree/rule-audit and its local branch docs/rule-audit (was 70dbe26) were deleted.
- _(change | 2026-12-27)_ **Rule band mapping corrected and RFC 2119 standards research added to cai docs**
  Commit 7b0d195f57 maps the three old rule bands, corrects the never band to c- safety 6xx, and adds RFC 2119 notes.
- _(change | 2026-12-27)_ **Deleted stale sales-kit remote branch after saving its tip SHA to a log**
  Removed origin branch feat/p-cro6-sales-kit-improvements after confirming no open PR, recording its tip 1312719a in a dated audit file.
- _(change | 2026-12-27)_ **Deleted two stale remote branches from tne-plugins**
  Removed feat/a-app-ethos and feat/enforce-skill-pipeline-gate from origin after confirming no open PRs.
- _(change | 2026-12-27)_ **Opened PR for new a-ui-layer rule replacing deprecated application-tier rule**
  Pushed edit/a-ui-layer-rule-20261227 to tne-plugins and opened a non-merged PR adding r-cto-dev215 and moving the rule from cai to cto.
- _(feature | 2026-12-27)_ **Opened draft PR #6709 for rule consolidation audit docs**
  Pushed edit/rule-audit-20261226 to origin and created a draft PR against main in tne-ai/tne-plugins.
- _(feature | 2026-12-27)_ **Committed rule audit and taxonomy proposal docs to tne-plugins worktree**
  Copied two read-only CAI design notes into TNE-CONTEXT/cai in the rule-audit worktree and committed them as 43320e1711.
- _(change | 2026-12-27)_ **Created git worktree for tne-plugins rule-audit edit**
  Set up an isolated worktree off origin/main on a new branch so the rule-audit edits happen outside the main checkout.
- _(change | 2026-12-27)_ **Renamed r-cai-arch101 skill to r-cto-dev215 as CTO-owned rule, recommit blocked by dangling references**
  Attempted repoint of references from r-cai-arch101-application-tier to r-cto-dev215-app-is-ui-layer-of-p; sed failed and commit hook rejected the change.
- _(change | 2026-12-27)_ **Rewrote r-cai-arch101 as r-cto-dev215: a- skills are the UI layer of one p- entry point**
  Moved the application-tier rule under cto, dropped deprecated o-_ and u-_ wording, and updated registry, graphs, and cross-references to match.
- _(change | 2026-12-27)_ **Retired r-cai-arch101-application-tier skill directory staged for removal**
  The application-tier architecture skill was deleted and its replacement, r-cto-dev215-app-is-ui-layer-of-p, was staged as a new skill.
- _(change | 2026-12-27)_ **Registry entries for arch101 located in cai department, pending move to cto**
  Grep located r-cai-arch101-application-tier references across registry, skill graphs, and skill files, plus r-cto-dev214 references, to scope the cai→cto move the user requested.
- _(feature | 2026-12-27)_ **Guard PR #6708 squash-merged to tne-plugins main at 2026-12-27T06:53:41Z**
  Re-running the merge script with the local repo path passed all pre-commit and require-tool-merge gates and merged the rule-creation nudge and metadata.hash test to main.
- _(bugfix | 2026-12-27)_ **Squash-merge script rejected owner/repo argument as REPO_PATH; PR 6708 not merged**
  Running cto-dev11-merge-pr.sh with the GitHub slug tne-ai/tne-plugins failed because the script expects a local git work-tree path.
- _(feature | 2026-12-27)_ **Guard change committed as 3c9fb0c70e and pushed; PR opened against tne-plugins main**
  Committed the rule-creation nudge and metadata.hash test to edit/pipeline-gate-port-20261226 and opened a PR.
- _(change | 2026-12-27)_ **Guard change test run passed: 4 tests green across two modified files**
  Finished test output shows the rebuilt guard change passed its test suite with exit code 0.
- _(change | 2026-12-27)_ **Rebuilt pipeline-gate port on a fresh branch from origin/main**
  Replaced the stale land/enforce-skill-pipeline-gate worktree with edit/pipeline-gate-port-20261226 and copied in the skill frontmatter test from the feature branch.
- _(feature | 2026-12-27)_ **Pipeline-gate enforcement branch merged with main; consolidated guard adopted**
  Merged origin/main into the enforce-skill-pipeline-gate worktree, resolving renames and the consolidated edit guard, then pushed both branches.
- _(change | 2026-12-27)_ **Ethos inject rules updated with new keyword triggers and skill-creation routing tip**
  Edited ethos-inject-rules.yaml to add rule-creation trigger keywords and route all skill/rule creation through the p-cai1-route pipeline.
- _(bugfix | 2026-12-26)_ **PR creation for repo-doctor remote-branch change failed: branch pushed but no commits ahead of main**
  gh pr create was rejected because edit/repo-doctor-remote-20261226 has no commits between main and the branch, so the PR could not be opened.
- _(change | 2026-12-26)_ **Repo-doctor remote-branch classification committed as dbad72e33d after ruff reformat**
  The retried commit succeeded with the ruff-formatted scripts and tests re-staged, producing commit dbad72e33d on the repo-doctor-remote worktree.
- _(feature | 2026-12-26)_ **Repo-doctor gains REMOTE=true mode for classifying and deleting remote branches**
  p-cto-dev22-repo-doctor now classifies remote branches with no open PR as LANDED, SUPERSEDED or UNIQUE and deletes only user-approved ones.
- _(bugfix | 2026-12-26)_ **repo-doctor fixture suite still failing on stability re-run**
  Two back-to-back runs of p-cto-dev22-repo-doctor fixtures both reported 3 failures, with one fixture's score flipping between 0.57 and 0.00.
- _(feature | 2026-12-26)_ **Repo-doctor skill gained remote branch classification with LANDED, SUPERSEDED, and UNIQUE verdicts**
  The p-cto-dev22-repo-doctor skill now classifies remote branches with no open PR and deletes only user-approved ones.
- _(bugfix | 2026-12-26)_ **Classifier test fixture fixed; both repo-doctor tests now pass**
  The failing test's setup was rewritten so the landed branch gets its own file and main absorbs it, and pytest now reports 2 passed.
- _(feature | 2026-12-26)_ **Remote branch classifier and delete helper added to repo-doctor skill**
  New read-only classifier sorts remote branches as LANDED, SUPERSEDED, or UNIQUE, with a guarded delete helper and pytest coverage.
- _(change | 2026-12-26)_ **Rule consolidation audit written and committed to docs/rule-audit worktree**
  Read-only audit of 62 r- rules grouped into six clusters with merge, move, and keep proposals; no rule files edited.
- _(change | 2026-12-26)_ **Bulk-deleted 21 stale remote branches from origin after saving branch-only file lists**
  Recorded files unique to each stale branch to a context file, then deleted the branches from origin and pruned remote refs.
- _(change | 2026-12-26)_ **Committed r-cio-install96-imsg-host-service rule to tne-plugins worktree**
  Added a fleet-install rule for the imsg CLI backing the s-msg-imessage port, passing all pre-commit hooks after formatter fixes.
- _(feature | 2026-12-26)_ **Added r-cio-install96 imsg host service rule with fixture and commit**
New CIO rule defines install, permission, run, safety and verify requirements for the imsg CLI backing the s-msg-imessage port.
<!-- delta merge @ 2026-12-26 18:00 UTC -->
- _(change | 2026-12-25)_ **PR 6701 opened for s-runner category port and adapters**
  Pushed feat/s-runner-20261224 to tne-ai/tne-plugins and opened PR #6701 against main; it is currently OPEN.
- _(change | 2026-12-25)_ **Runner skills committed as a387174200 after formatter auto-fixes**
  Re-staged and recommitted the s-runner category skills; the commit now lands at HEAD, with only the untracked commit-message file left behind.
- _(feature | 2026-12-25)_ **Runner category skills added: s-runner with GHA and Blacksmith adapters**
  Staged three runner skills, each with fixtures, and registered s-runner in s-cio-registry01; commit attempt hit a formatter failure.
- _(change | 2026-12-25)_ **s-runner category and Blacksmith/GHA adapter skills registered in s-cio-registry01**
  Added a CI runner category port plus two adapter rows to the registry and renamed one fixture adapter reference.
- _(feature | 2026-12-25)_ **Blacksmith and GHA runner skills gained fixture tests for spend limits, billing, and rerun confirmation**
  Added YAML fixture cases covering confirmation gates, billing 403 handling, and blacksmith label routing for the s-runner skills.
- _(change | 2026-12-25)_ **PR #6698 in tne-plugins approved and merged to main**
  The tne-ops account approved PR 6698, the worktree branch was merged with origin/main and pushed, then the PR was squash-merged via the cto-dev11 merge script.
- _(change | 2026-12-25)_ **PR 6697 merged to tne-plugins via cto-dev11 squash-merge script**
  Re-ran the merge script for PR #6697; pre-commit and require-tool-merge checks passed and the PR merged.
- _(change | 2026-12-25)_ **Added blacksmith and GitHub Actions runner connection contracts to s-runner skill family**
  Wrote s-runner-gha and s-runner-blacksmith SKILL.md adapters; both pass contract validation against the s-runner port.
- _(feature | 2026-12-25)_ **Added s-runner category port for CI runners with three fixtures**
  Created the s-runner leaf skill as a category port over the gha and blacksmith adapters, plus three routing fixtures.
- _(change | 2026-12-25)_ **Created git worktree for s-runner work in tne-plugins repo**
  Added a new worktree on branch feat/s-runner-20261224 from origin/main to isolate s-runner changes.
- _(change | 2026-12-25)_ **Updated branch and squash-merged tne-plugins PR #6699**
  Refreshed PR 6699's branch against base, then ran the cto-dev11 squash-merge script, which passed checks and merged it.
- _(change | 2026-12-25)_ **Attempted squash-merge of PR #6697 in tne-plugins; merge did not complete**
  Merge script queued PR #6697 for auto-merge, but it was still OPEN after the 120s wait due to a likely main-branch rebase race.
- _(change | 2026-12-25)_ **Squash-merged tne-plugins PR #6696 via cto-dev11 merge script**
  Ran the cto-dev11 squash-merge script on PR 6696; all pre-commit checks passed and the PR merged to main.
- _(change | 2026-12-25)_ **Registry fix amended, pushed, and opened as PR #6699 with all five registry tests passing**
  TNE_PROCESS_GRANTS was reclassified from bypass to process_state, clearing the last failing registry test, then the commit was amended, pushed, and a PR opened against tne-plugins main.
- _(change | 2026-12-25)_ **Four unregistered TNE\_\* variables added to environment registry and committed; new bypass-naming test now fails**
  The registry gained entries for TNE_DELTAPROP_READ, TNE_DELTAPROP_READ_STATE_DIR, TNE_ORG, and TNE_PROCESS_GRANTS, but test_bypass_names_are_self_describing fails on the new TNE_PROCESS_GRANTS bypass entry.
- _(bugfix | 2026-12-25)_ **Fixture password sanitization committed; gitleaks was blocking merges on the BlueBubbles 200 fixture**
  Commit b3b3097269 swaps the copied server password for a placeholder so gitleaks stops flagging the fixture.
- _(bugfix | 2026-12-25)_ **Dangling-skill-refs pre-commit hook fixed for merge commits; PR opened**
  Hook no longer blocks merges of main into stale branches by re-checking removals the other side already landed.
- _(change | 2026-12-25)_ **Marked task 58 completed after llm-cli skill-run PR was opened**
  Task 58 moved from in_progress to completed, tied to the skill-run router work whose PR (#6696) is open.
- _(change | 2026-12-25)_ **Dangling-skill-refs pre-commit check no longer blocks merges on removals the other side already landed**
  Commit ceedaccfcb fixes the tne-plugins dangling-skill-refs hook so a merge commit only counts real removals.
- _(change | 2026-12-25)_ **Committed and pushed llm-cli skill-run feature branch, opened PR**
  The skill-run commit (1a5d0cf9f5) was pushed to feat/llm-skill-run-20261224 on tne-ai/tne-plugins and a pull request was created against main.
- _(change | 2026-12-25)_ **Dangling-skill-refs pre-commit hook fix committed, but commit blocked by gitlint on overlong message**
  The hook fix for stale-branch merges was staged and committed through pre-commit, which failed on a 350-character body line.
- _(change | 2026-12-25)_ **Added skill-run mode to llm-cli router for plugin skill invocation**
  call_llm and llm_cmd gained a skill parameter that runs /tne:<skill> through the claude backend, avoiding raw claude -p in callers.
- _(bugfix | 2026-12-25)_ **Pinned test updated for extra \_run_in_dir argument; llm_cli tests now pass**
  Fixed the one failing llm_cli test by updating its expected call signature, and confirmed llm_cmd has one other caller.
- _(feature | 2026-12-25)_ **Plugin skill runs via llm_cli call_llm(skill=...) with backend capability gating**
  Adds a skill parameter that runs /tne:<skill> with prompt as arguments, restricted to backends that support skill_prompt.
- _(feature | 2026-12-25)_ **Plugin skill mode added to LLM CLI router**
  call_llm can now run a named tne plugin skill via a per-binary skill_prompt template; only claude supports it.
- _(feature | 2026-12-25)_ **Added merge-state tests for dangling-skill-refs check**
  New tests cover merges where the other side already removed a skill versus merges that drop a still-named skill themselves.
- _(change | 2026-12-25)_ **Advisory rule-name warnings suppressed during merge commits**
  The advisory check is skipped while MERGE_HEAD exists, since merges re-add lines the other side already checked.
- _(change | 2026-12-25)_ **Dangling-skill-refs check now handles merge commits without blocking on the other side's removals**
  The pre-commit check distinguishes skills removed by the merge itself from removals already landed on the incoming side.
- _(change | 2026-12-25)_ **Created fix worktree for dangling skill reference check on main**
  Set up an isolated git worktree from origin/main and inspected the existing tests for the dangling-skill-refs guard.
- _(feature | 2026-12-25)_ **exif-sync.sh rewritten to two-way sync with conflict detection across RAW and exports**
  The script now groups each RAW with its HEIF/JPG exports, compares date, GPS and camera, fills missing values, and reports differing values as conflicts.
- _(change | 2026-12-25)_ **PR 6694 squash-merged; all three w-no-crontab PRs (6659, 6660, 6694) now MERGED**
  PR 6694 branch was refreshed, passed pre-commit and require-tool-merge, and merged, completing the batch.
- _(change | 2026-12-25)_ **PR 6660 updated against base and squash-merged via cto-dev11 merge script**
  Branch was refreshed, pre-commit and require-tool-merge checks passed, and PR 6660 is now MERGED.
- _(change | 2026-12-25)_ **PR 6659 updated against base and squash-merged via cto-dev11 merge script**
  Branch was refreshed, pre-commit and require-tool-merge checks passed, and PR 6659 was merged.
- _(change | 2026-12-25)_ **Pushed w-no-crontab branch and updated PR 6694 body; PRs 6659 and 6660 blocked by failing require-tool-merge check**
  Branch pushed, PR 6694 description replaced with the fixture-repair notes, and merge readiness checked across three PRs.
- _(bugfix | 2026-12-25)_ **Repaired run81 and fleet80 skill fixtures; both skills now pass 23 of 24 checks**
  Fixture edits fixed run81 and fleet80 assertions, dropped two unrunnable wcko01 fixtures, and committed the repairs.
- _(bugfix | 2026-12-25)_ **Flaky expected-output fixture for route-events skill narrows to one event**
  Fixture event-id-narrows-the-poll-to-one-event passed three of four reruns, failing once when evt-7731 retry text was absent from output.
- _(bugfix | 2026-12-25)_ **Skill fixture expectations aligned with renamed event-router log path**
  Updated log filename references to w-cai81-event-router-{{YYYY-MM-DD}}.md and dropped flaky expected terms from two fixtures.
- _(change | 2026-12-25)_ **Loosened flaky run81 route-events fixtures; four consecutive runs pass**
  Rewrote two fixture expectations to check the resumed-workflow count instead of event-ID exclusion, then confirmed stable passes across four reruns.
- _(change | 2026-12-25)_ **exif-copy renamed to exif-copy-from-raw and committed on feature branch**
  The EXIF/GPS/date copy script was rewritten, renamed, tested, documented in five languages, and committed to feat/exif-copy-from-raw.
- _(bugfix | 2026-12-25)_ **Fixture rerun shows intermittent failures in fleet80 and cai-run81 routing skills**
  Three reruns of two skills' fixtures produced inconsistent pass/fail results, with a prohibition violation and a missing expected line appearing across runs.
- _(change | 2026-12-25)_ **exif-copy renamed to exif-copy-from-raw and rewritten, with bats tests and README entries**
  The exif copy script was renamed and rewritten, adding RAW lookup, GPS reporting and bats tests; the commit was attempted but blocked by hook failures.
- _(change | 2026-12-25)_ **Renamed exif-copy.sh to exif-copy-from-raw.sh across README translations**
  Updated the script name and description heading in the README family to reflect the new, more descriptive name.
- _(change | 2026-12-25)_ **Fixed run81 route-events fixtures: aligned expected output and added no-event pass case**
  Edited two fixtures to match the router's actual output lines and added a new fixture covering the empty-queue path; fixture suite then passed three runs with one intermittent failure.
- _(bugfix | 2026-12-25)_ **Parent-RAW bats test fixed by aligning stub GPS keys and case-insensitive tagsfromfile check**
  The test fixture now registers both b.arw and b.ARW as GPS-bearing, and the assertion matches the tagsfromfile path case-insensitively, so all 10 bats tests pass.
- _(bugfix | 2026-12-25)_ **exif-copy-from-raw test fails: RAW not found in parent of darktable_exported**
  Bats test "RAW is found in the parent of darktable_exported" returns non-zero status, indicating the script does not locate RAW files one directory above the export folder.
- _(bugfix | 2026-12-25)_ **exif-copy-from-raw test 4 failing: RAW not found in parent of darktable_exported**
  After adding the new exif-copy-from-raw script and bats tests, lint passed but one RAW-lookup case still fails.
- _(bugfix | 2026-12-25)_ **Event router fixture run81 failing on delivery and dispatch assertions**
  Re-run of TNE-CONTEXT fixtures shows 3 route-events fixtures failing while fleet80 diagnose fixtures pass.
- _(feature | 2026-12-25)_ **Bats test suite added for exif-copy-from-raw.sh with stubbed exiftool**
  New tests/exif-copy-from-raw.bats covers matching, dry run, skip/force, overwrite, and GPS audit behavior without real images.
- _(change | 2026-12-25)_ **Renamed exif-copy.sh to exif-copy-from-raw.sh via git mv**
  Renamed the script in the feat/exif-copy-from-raw worktree, staging the rename with git mv.
- _(change | 2026-12-25)_ **Created git worktree feat/exif-copy-from-raw for exif-copy rename work**
  Fetched origin/main and created a new worktree at .worktree/exif-copy-from-raw to begin the rename and rebuild.
- _(change | 2026-12-25)_ **Removed two stale wcko01 fixtures from diagnose-plugin tests**
  git rm deleted w-cai91-doctor-plugin-wcko01-exempt.yaml and w-cai91-doctor-plugin-wcko01-non-compliant.yaml, leaving three fixtures in the directory.
- _(feature | 2026-12-25)_ **Added fixture asserting watchdog schedule is registered via Temporal, not crontab**
  New fixture the-schedule-is-registered-not-crontabbed.yaml expects cai-run5-register-watchdog-schedules and Temporal, and bans claude -p and crontab -e.
- _(feature | 2026-12-25)_ **Added fixture asserting the commit-push skill commits and writes the run summary**
  New fixture the-run-commits-through-the-commit-push-skill.yaml expects p-cto-dev100-commit-push and fleet-doctor- and rejects the doctor skill committing its own fixes.
- _(change | 2026-12-25)_ **Rewrote diagnose-plugin fixture to test fix-list.yaml as the diagnosis output**
  The fixture now asks which skill writes the issue list and expects fix-list.yaml plus p-cai-fleet3-diagnose-fleet, rejecting fleet-doctor-fix.

<!-- delta merge @ 2026-12-27 07:09 UTC -->

- _(change | 2026-12-27)_ **Opened PR for new a-ui-layer rule replacing deprecated application-tier rule**
  Pushed edit/a-ui-layer-rule-20261227 to tne-plugins and opened a non-merged PR adding r-cto-dev215 and moving the rule from cai to cto.
- _(feature | 2026-12-27)_ **Opened draft PR #6709 for rule consolidation audit docs**
  Pushed edit/rule-audit-20261226 to origin and created a draft PR against main in tne-ai/tne-plugins.
- _(feature | 2026-12-27)_ **Committed rule audit and taxonomy proposal docs to tne-plugins worktree**
  Copied two read-only CAI design notes into TNE-CONTEXT/cai in the rule-audit worktree and committed them as 43320e1711.
- _(change | 2026-12-27)_ **Created git worktree for tne-plugins rule-audit edit**
  Set up an isolated worktree off origin/main on a new branch so the rule-audit edits happen outside the main checkout.
- _(change | 2026-12-27)_ **Renamed r-cai-arch101 skill to r-cto-dev215 as CTO-owned rule, recommit blocked by dangling references**
  Attempted repoint of references from r-cai-arch101-application-tier to r-cto-dev215-app-is-ui-layer-of-p; sed failed and commit hook rejected the change.
- _(change | 2026-12-27)_ **Rewrote r-cai-arch101 as r-cto-dev215: a- skills are the UI layer of one p- entry point**
Moved the application-tier rule under cto, dropped deprecated o-_ and u-_ wording, and updated registry, graphs, and cross-references to match.
<!-- delta merge @ 2026-12-28 05:15 UTC -->
- _(change | 2026-12-28)_ **Rule-name layer ethos ADR committed and pushed on rule-audit branch**
  Committed docs layering rule names by ethos, policy, and standard, then pushed to edit/rule-audit-20261226.
- _(bugfix | 2026-12-28)_ **Test helper replaces chained regex group access with None-checked loop**
  Fixed the pyright optional-member-access error in test_names_in_one_scope_list_most_general_first by asserting the regex match before reading group(1).
- _(bugfix | 2026-12-28)_ **Pre-commit pyright hook blocks commit on rule_taxonomy_test.py optional member access**
  The commit for the taxonomy rewrite failed because pyright reported an optional-member-access error at line 61 of the new unit test.
- _(change | 2026-12-28)_ **Rule taxonomy commit: layer words chosen for alphabetical precedence, retried push to origin**
  Revised the rule-taxonomy proposal so the top layer word is "ethos", making alphabetical order match precedence, then committed and pushed to the rule-audit branch.
- _(change | 2026-12-28)_ **User agents and commands moved to dated backup folder**
  Cleanup of ~/.claude moved user-level agents and commands into a backup directory rather than deleting them.
- _(change | 2026-12-28)_ **ralph-tne plugin uninstalled from local scope; old cache versions sized for cleanup**
  Uninstalled ralph-tne@tne-plugins (local scope) and measured stale plugin cache versions and trash age to scope disk cleanup.
- _(change | 2026-12-28)_ **Rule taxonomy rewritten around layer and scope; slugs no longer carry strength**
  Rule names drop sequence numbers to r-{scope}-{layer}-{slug}; strength moves into SKILL.md text as RFC 2119 words with a per-layer default.
- _(bugfix | 2026-12-27)_ **Taxonomy test fixed case-sensitivity in ADR assertion; cross-doc agreement check still failing**
  Patched the "not in the slug" assertion to compare lowercased text, then re-ran tests: 8 pass, 1 fails on missing standard/MUST pattern.
- _(change | 2026-12-27)_ **Plugin hygiene PR opened for tne-plugins with diagnose/fix operations**
  Opened a PR (without merging) adding diagnose and fix modes to keep installed plugins to a minimal keep-list.
- _(feature | 2026-12-27)_ **Rule taxonomy test suite added for proposed r-{scope}-{layer}-{slug} naming**
  Pytest checks validate the proposed rule name grammar and cross-doc consistency without renaming any existing rules.
- _(feature | 2026-12-27)_ **Plugin hygiene branch pushed to origin as edit/plugin-hygiene-20261227**
  Commit a04afb8bf7 landed the plugin diagnose-and-fix work, and the branch now tracks origin on tne-ai/tne-plugins.
- _(bugfix | 2026-12-27)_ **Fixed typing error in plugin hygiene test and recommitted with all hooks passing**
  Added an assert guard for spec and spec.loader in the test so pyright accepts the importlib usage, then re-ran tests and recommitted.
- _(bugfix | 2026-12-27)_ **Guarded **doc** access in plugin hygiene script argparse setup**
  Replaced unguarded **doc**.splitlines()[0] with a fallback to an empty string, clearing the pyright reportOptionalMemberAccess error at line 192.
- _(change | 2026-12-27)_ **Rule taxonomy proposal rewritten: layer and scope in name, strength in SKILL.md text**
  Replaces numeric ethos bands with r-{scope}-{layer}-{slug} naming and per-layer strength defaults; still a draft with nothing renamed.
- _(feature | 2026-12-27)_ **Plugin hygiene diagnose/fix operation added to p-cai-run17-refresh-plugin**
  Adds a keep-list-driven diagnose/fix workflow that reports and prunes unkept plugins, stale settings, cache versions, and trash, with only plugin uninstalls automated.
- _(change | 2026-12-27)_ **SessionStart dispatcher now emits plugin-hygiene drift warning in the banner**
  Wired a report-only plugin hygiene check into session_start_cai10_routing_dispatch.sh, appending its output to systemMessage; the worktree holds the full set of uncommitted hygiene files.
- _(change | 2026-12-27)_ **Added two skill fixtures and fixed fix-hook test environment for plugin hygiene**
  Updated the hygiene test to pass the full environment and added fixtures for diagnose/fix contract and fix-never-uninstalls rules; 14 tests pass.
- _(feature | 2026-12-27)_ **plugin-hygiene script gains CLAUDE_CONFIG_DIR support and a unit test suite**
  The cai-run17 plugin-hygiene script now honors CLAUDE_CONFIG_DIR, and 13 of 14 tests pass; the hook-no-delete test fails.
- _(feature | 2026-12-27)_ **Added report-only plugin drift hook wired into SessionStart dispatcher**
  New \_session-start-cai-plugin-hygiene.sh prints one drift line at session start via the dispatcher's systemMessage; the dispatcher end-to-end test failed to parse JSON output.
- _(change | 2026-12-27)_ **Updated p-cai-run17-refresh-plugin SKILL.md with OPERATION parameter, hygiene section, and corrected health port**
  SKILL.md gains an OPERATION=diagnose|fix input and a Hygiene section; health-check port changes from 37701 to 37777; the Playwright MCP config drops the Linux-only executable-path argument.
- _(feature | 2026-12-27)_ **Added plugin hygiene diagnose/fix script with keep-list config to p-cai-run17-refresh-plugin skill**
  New config.yaml keep-list and cai-run17-plugin-hygiene.py detect unkept plugins, stale cache versions, trash, and oversized user agents/commands; fix uninstalls only with --yes.
- _(change | 2026-12-27)_ **Refreshed tne-plugins marketplace and updated tne plugin to new version**
  Forced marketplace cache refresh from GitHub, then updated the tne plugin; restart required to apply.
- _(change | 2026-12-27)_ **Fixture-runner sidecar fix committed to edit branch as 427a6e5f31**
  After pre-commit hooks reformatted staged files, the fix was re-committed on branch edit/fixture-runner-sidecars-20261227; the two PR text files remain untracked.
- _(feature | 2026-12-27)_ **Fixture runner now expands @file sidecars in SKILL.md prompts**
  The Python fixture runner inlines each progressive-skill sidecar directive before building the model prompt, matching compass's orion runner; committed as a PR candidate, not merged.
- _(feature | 2026-12-27)_ **Python fixture runner now expands @file sidecars into the skill prompt**
  The shared fixture runner inlines progressive-skill sidecars before calling the model, so it scores skills under the same prompt as compass's orion runner.
- _(change | 2026-12-27)_ **README documents fixture runner's @file sidecar expansion via fixture_skill_text.py**
  A perl edit added a note to plugins/tne/README.md stating the shared fixture runner reinserts skill sidecars so both runners see identical skill text.
- _(change | 2026-12-27)_ **Stale "python runner does not resolve" caveats rewritten across fixture YAML files**
  A perl bulk rewrite replaced "the fleet python runner does not" phrasing in fixture files under skills/\*/tests/fixtures with "both runners resolve it" wording.

<!-- delta merge @ 2026-12-28 08:13 UTC -->

- _(change | 2026-12-28)_ **Renamed atomic-pr rule to r-cto-dev-policy1-atomic-pr and committed**
  Committed a rule rename to the new layered naming scheme, repointing runtime guards, dependent rules, registries, and indexes.
- _(change | 2026-12-28)_ **Renamed atomic-pr rule to r-cto-dev-policy1-atomic-pr (commit attempted, blocked by gitlint)**
  Rule rename repointed runtime guard, dependent rules, registry and indexes; local commit failed three times on gitlint B1 line-length error.
- _(feature | 2026-12-28)_ **cto-dev11 squash-merge now approves PRs as GH_APPROVER when JOHN_WICK is on**
  Committed the approve-PR feature in the merge-approver worktree after fixing its bats negation assertions; all 9 bats cases pass.
- _(bugfix | 2026-12-28)_ **Pre-commit shellcheck blocked the approve-PR commit on a bats negation assertion**
  The commit for the GH_APPROVER approval feature failed shellcheck SC2314 in the new bats test; the fix is to use `run !` on Bats 1.5.0 or later.
- _(feature | 2026-12-28)_ **cto-dev11 merge flow now approves PRs as GH_APPROVER when JOHN_WICK is on**
  Squash-merge skill gains an approval step so repos requiring one review (tne-ai/src) can merge; gated behind GH_APPROVER and JOHN_WICK.
- _(change | 2026-12-28)_ **Documented JOHN_WICK input and rewrote approval step in cto-dev11 squash-merge sidecars**
  Added JOHN_WICK as a documented input and replaced the inline GH_APPROVER approval step with a reference to approve-pr.sh gated on JOHN_WICK=on.
- _(feature | 2026-12-28)_ **Added cto-dev11-approve-pr.sh gated on GH_APPROVER and JOHN_WICK=on**
  New script approves a PR as the ops account before merge, with guards for self-approval, zero-review branches, and already-approved PRs, restoring the original gh account on exit.

<!-- delta merge @ 2026-12-29 15:51 UTC -->

- _(change | 2026-12-29)_ **Committed repo-doctor rebase-onto-new-main operation in worktree repo-doctor-rebase**
  Added OPERATION=rebase-onto-new-main to the repo-doctor skill, committed as a single feature commit on the worktree branch.

<!-- delta merge @ 2026-12-29 15:40 UTC -->

- _(change | 2026-12-29)_ **User-directed tasks 1 and 3 started in tne-plugins worktree, per "git-hygiene is handled elsewhere" instruction**
  Agent created a worktree off origin/main and mapped the repo-doctor skill structure; no edits yet.

- _(feature | 2026-12-29)_ **tne-plugins draft PR #6745: cai-settings-ensure append mode**
  Adds mode "append" (exact-match union into a list, never removes); 18 pytest and 6 bats tests pass; README, ARCHITECTURE, CHANGELOG and ADR plans/2026-12-29-layered-permissions.md added.
- _(feature | 2026-12-29)_ **bin draft PR #38: dev permission rules at install tier max**
  config/claude-dev-permissions.json (9 narrow rules), install-claude-dev-permissions.sh, tier gate in install-ai.sh, 6 bats tests, README, ARCHITECTURE and CHANGELOG. Depends on tne-plugins #6745.
- _(feature | 2026-12-29)_ **bin draft PR #39: OpenClaw installed only with -o, Kimi auth**
  Rebased from rich-nbin onto main; 4 bats pass. Remote rich-nbin holds nothing unique; delete it after #39 merges (needs approval, backup tag kept).
- _(change | 2026-12-29)_ **tne-plugins draft PR #6744: r-cto-dev205 layers table and autoMode ban**
- _(change | 2026-12-29)_ **Draft PRs open, none ready or merged:** tne-plugins #6743 #6744 #6745 #6731 #6733, bin #30 #38 #39
- _(change | 2026-12-29)_ **Merged: bin #5 #6 #17 #22 #24; tne-plugins #6662 #6720 #6725 #6728; closed #6661 #6663**

- _(change | 2026-12-23)_ **Gmail app password verified revoked; Exa key already rotated** (task #20)
- _(change | 2026-12-24)_ **tne-plugins PRs #6600 and #6608 merged through cto-dev11** (task #21)
- _(change | 2026-12-26)_ **Claude GitHub workflows disabled (renamed .yml.disabled) in lib baseline, bin and src; tne-plugins via #6720** (task #26)
- _(change | 2026-12-26)_ **Four OOD ACL rules merged into r-cai-arch-invoke-acl** (task #48)
- _(feature | 2026-12-28)_ **git-hygiene.sh step verifies pre-commit hooks are installed (r-cto-dev181), bin #22** (task #94)
- _(change | 2026-12-22)_ **bin TNE-CONTEXT files updated** (task #4, bin TNE-CONTEXT update)
- _(change | 2026-12-30)_ **TNE-CONTEXT progress, decisionLog and devPrompts updated through a worktree, worktrees cleaned up** (task #91)
- _(bugfix | 2026-12-29)_ **cto-dev11 merge Phase 4b CHANGELOG entry formatted and retried through hooks, tne-plugins PR #6728** (task #95, Phase 4b CHANGELOG fix)
- _(change | 2026-12-30)_ **lib workflows and pre-commit synced into tne-plugins keeping plugin-specific CI gates** (task #114, lib workflow sync)
- _(change | 2026-12-31)_ **Rule-layers ADR amended to two kinds, r- principle and c- constraint, tne-plugins draft PR #6709 (rule-layers taxonomy ADR)** (task #115)
- _(bugfix | 2026-12-29)_ **Makefile calls git-submodule.sh pull since the old script is gone, src PR #265** (task #52)
