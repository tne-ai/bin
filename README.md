# Infrastructure Binary Utility commands

[English](README.md) | [日本語](README-JP.md) | [中文](README-ZH.md) | [Español](README-ES.md) | [हिन्दी](README-HI.md)

This repository contains a collection of convenience scripts for installing and
managing development environments.

## Overview

These scripts are primarily designed for macOS and Linux (Ubuntu) and assist in
setting up various tools, applications, and system configurations. They are
intended to be experimental and are actively developed.

## Documentation

Session task records are in `TNE-CONTEXT/task-records-*.md`; see `ARCHITECTURE.md` (Session records).

For detailed information on every script, including its purpose, usage, and
parameters, please refer to the comprehensive guide:

**[>> Script and Tool Documentation (PROMPT.md)](PROMPT.md)**

## Installation

`bin/` is a **developer environment** — it sits downstream of `tne-plugins`,
which owns the runtime platform. Install the platform first.

### Step 1 — Platform (no prior toolchain needed)

```bash
# Install Claude Code (pick one)
brew install --cask claude
# or: npm install -g @anthropic-ai/claude-code

# Install the TNE plugin
claude plugin install tne@tne-plugins

# Inside Claude Code — bootstrap runtime deps then AI stack:
/tne:p-cio-install0-bootstrap    # brew, bash 5, git, mise, direnv
/tne:p-cio-llm0-install          # litellm, cliproxyapi, LaunchAgent
```

### Step 2 — Developer environment (this repo)

Once tne-plugins is installed, `pre-install.sh` automates both steps above plus
clones the src monorepo. Or run `install.sh` directly if you already have the checkout:

```bash
bash pre-install.sh    # Homebrew + claude + plugin install + bootstrap (bare Mac)
bash install.sh        # 1Password, chezmoi dotfiles, zsh, git tools, SSH config
```

`install.sh` is **dev-only** — it assumes tne-plugins is already installed and
`p-cio-install0-bootstrap` has run. It adds tooling the platform itself does not need.

### Install tiers

`install.sh` and `user-install.sh` take one flag, `-T min|default|max`, modelled on
rustup profiles. The `INSTALL_TIER` environment variable does the same, and the flag
wins. There are no short aliases.

| Tier      | In `install.sh`                                                                   |
| --------- | --------------------------------------------------------------------------------- |
| `min`     | The core install. Skips Chrome, Brave, messaging apps and pomodoro                |
| `default` | `min` plus Chrome, Brave, Signal, WeChat, WhatsApp, messaging and pomodoro        |
| `max`     | `default` plus the optional extras in `user-install.sh`. May break if one is gone |

```bash
bash install.sh -T min        # smallest working set
INSTALL_TIER=max bash install.sh
```

A bad value is rejected before anything installs. `install.sh` passes the tier on to
`user-install.sh` through the environment. `-m` still means macOS system update here.
The helpers (`install_tier_set`, `install_tier_at_least`) live in `lib/lib-install.sh`.
The design and the `max` risk are in `lib/plans/2026-12-26-install-tiers.md`, under the
rule `r-cto-dev216-install-tiers`.

At tier `max`, `install-ai.sh` also runs `install-claude-dev-permissions.sh`. It appends the dev
layer of Claude Code permission rules in `config/claude-dev-permissions.json` (branch pushes
and draft PRs, never `main`, force or `--admin`) to `~/.claude/settings.json`. It uses append
mode in the tne plugin's `cai-settings-ensure.py` (tne-plugins PR 6745), so your own rules
stay. Layers are described in `r-cto-dev205-claude-permissions`. Use `-n` for a dry run.

### What lives where

| Layer         | Location           | Contains                                             |
| ------------- | ------------------ | ---------------------------------------------------- |
| Platform      | `tne-plugins`      | Runtime deps, AI stack, LaunchAgent, service scripts |
| Developer env | `bin/` (this repo) | 1Password, chezmoi, zsh, git tools, install scripts  |
| Libraries     | `lib/`             | Shared bash/make libraries used by bin/ scripts      |

See `r-cio-install90-dep-layers` in tne-plugins for the full governing rule.

### Finding a specific installer

```bash
grep -i "docker" install-*.sh
```

## Environment Management

- **Version Management:** `asdf` is used to manage tool versions (Node, Python,
  etc.) via `.tool-versions` files.
- **Directory-level Environments:** `direnv` is recommended for managing
  environment variables on a per-directory basis using `.envrc` files. This is
  ideal for loading secrets from 1Password or activating Python virtual
  environments.

## Package Customization

Install scripts use the `+=` append operator for package arrays (`PACKAGE`,
`PYTHON_PACKAGE`, `NODE_PACKAGE`, etc.). This means you can inject additional
packages by setting the array before running a script:

```bash
# Install markdown tools plus an extra brew package
PACKAGE=(my-extra-tool) ./install-markdown.sh

# Add extra Python packages alongside the script defaults
PYTHON_PACKAGE=(my-py-tool) ./install-markdown.sh
```

The script's own packages are appended to whatever you provide, so both your
extras and the script defaults get installed in a single run.

## Known installation quirks

### uv and macOS TCC privacy prompts

`uv` is installed via `brew install uv` (system-wide, available to all users and LaunchAgents).

**The TCC prompt problem:** `brew install uv` places the binary at a versioned Cellar path
(e.g. `/opt/homebrew/Cellar/uv/0.11.23/bin/uv`). macOS TCC keys privacy grants to the
**exact resolved binary path**. Every `brew upgrade uv` creates a new Cellar directory —
TCC sees a new, unpermissioned binary and re-prompts with _"uv would like to access data
from other apps"_ at login from LaunchAgents.

**The fix — `uv-tcc-grant.sh`:** grants TCC to both the stable Homebrew keg symlink
(`/opt/homebrew/bin/uv`, which never changes on upgrade) and the current resolved Cellar
path (covers macOS versions that resolve symlinks when checking TCC). A `WatchPath` launchd
agent (`ai.tne.uv-tcc-grant`) watches `/opt/homebrew/Cellar/uv` and re-runs the grant
automatically after every `brew upgrade uv`, so the new Cellar path is always covered.

Run once after installation, or any time the prompts reappear:

```bash
bash bin/uv-tcc-grant.sh
```

Requires Terminal to have **Full Disk Access** in System Settings → Privacy & Security
(needed once to write the TCC database).

### 1Password shell completions — `[[ -o interactive ]]` guard is required

`OMZP::1password` (the oh-my-zsh 1Password plugin) unconditionally runs
`op completion zsh >| _op &|` (background, disowned) on every load — even when
the completion file already exists. If the 1Password daemon is locked or slow,
that background job hangs indefinitely in `SN` (sleeping, low-priority) state
and is never reaped. Over a long dev session where many non-interactive login
shells are spawned (Claude Code Bash tool, direnv hooks, launchd services), hundreds
of stuck `op completion zsh` processes accumulate.

`install-1password.sh` writes this guard to `~/.zshrc`:

```zsh
[[ -o interactive ]] && zinit snippet OMZP::1password
```

This ensures the plugin only loads in true interactive shells (iTerm tabs, VS Code
terminals) where the user has already unlocked 1Password. Non-interactive login
shells (`zsh -lc`, `bash -lc`) skip it entirely.

**`install-zsh.sh` does not write this block** — it is owned exclusively by
`install-1password.sh` so the rationale and the code live together.

If stuck processes accumulate, kill them with:

```bash
pkill -f 'op completion zsh'
```

## Required environment variables

No personal emails, org domains or 1Password vault names live in this repo. Set them
once in your `.envrc` (for example `~/ws/git/src/.envrc`):

| Variable                                          | Used by                                                      | Meaning                                                        |
| ------------------------------------------------- | ------------------------------------------------------------ | -------------------------------------------------------------- |
| `OP_VAULT_DEVOPS`                                 | `install-ai.sh`, `start-litellm.sh`                          | 1Password vault for dev and API secrets                        |
| `INSTALL_TIER`                                    | `install.sh`, `user-install.sh`                              | install size: `min`, `default` or `max` (default `default`)    |
| `OP_VAULT_PRIVATE`                                | `install.sh`, `login-container-registry.sh`                  | personal vault (default `Private`)                             |
| `OP_VAULT_FINANCE`                                | `install-ai-data.sh`                                         | vault holding the data git-crypt key                           |
| `OP_VAULT_TNE`                                    | `azure-1password-setup.sh`                                   | vault holding Azure credentials                                |
| `OP_ACCOUNT`                                      | `install-ai-data.sh`                                         | 1Password account                                              |
| `OP_API_ACCOUNT_EMAIL`, `OP_EXTRA_ACCOUNT_EMAILS` | `install-1password.sh`                                       | accounts to register                                           |
| `CLAUDE_TOKEN_ACCOUNTS`, `CLAUDE_TOKEN_ACCOUNT`   | `install-ai-auth.sh`, `start-litellm.sh`                     | Claude token account list and the one `start-litellm.sh` reads |
| `CLAUDE_ACTIONS_REPOS`, `CLAUDE_ACTIONS_ACCOUNT`  | `install-ai-auth.sh`                                         | repos and account for `-p claude-actions` (Actions secret)     |
| `EMAIL`, `PASSWORD`, `MAIL_TO`                    | `install-ssmtp.sh`, `install-mail.sh`                        | mail account, app password (from 1Password), test recipient    |
| `GIT_EMAIL`, `ORG_DOMAIN`                         | `install-git-tools.sh`, `secrets-keygen.sh`, `system-run.sh` | git identity and key domain                                    |
| `DEAD_LETTER_OFFICE`, `ARCHIVIST`                 | `delete-google-user.sh`                                      | Google Workspace hand-off accounts                             |

The `public-hygiene` pre-commit hook (`check-public-hygiene.sh`) blocks any literal
`op://<vault>/` reference. To also block your own domains, set `PUBLIC_GUARD_PATTERN`
in `.envrc` to a regex such as `@corp\.example`.

## Secrets Management

It is strongly recommended to avoid storing secrets "at rest." Use 1Password
(`install-1password.sh`). The older Veracrypt and `stow` framework is
deprecated and off by default; it is kept only as opt-in legacy. See [`install-secrets.sh`](./install-secrets.sh) and the
documentation in [`PROMPT.md`](./PROMPT.md) for more details.

### `add-user.sh`

Adds a new user to the local machine, configuring their UID, groups, password,
and SSH keys.

### `apple-music-album-judge.sh`

Decides whether two album names are the same record, for the dedupe of delisted tracks. A
"Rumours" and a "Rumours (Deluxe Edition)" are the same; "Rumours Live" and "Tusk" are not. The
script decides the clear cases itself (same after case, punctuation and a leading "The"; no word
in common means different) and asks a model only about the rest, through `ai_ask_json` from
`lib-ai.sh` on the subscription login. Any doubt, error or unreadable answer counts as
"different", so the dedupe keeps the entry. Answers are cached in `~/.cache/apple-music-album-judge.json`.
`-i REPORT` judges the delisted rows of a dedupe report and writes a CSV; `-e album-judge-eval.tsv`
checks the judge against fixture pairs with expected verdicts and exits 1 on a miss; `-n` asks no
model. It changes nothing in Music. The prompt and model are in `remove-music-duplicates.yaml`
under `album_judge:`.

### `apple-music-billboard-playlists.sh`

Goal: one atomic track per song, so a Billboard chart snapshot is a playlist and not a copy of the music. Each snapshot album ("Billboard 100 2012-01-28") is one week of a chart, so a song repeats once per week. This makes one playlist per snapshot, and every entry points at one atomic track per song: the original (same name and artist on a non-snapshot album, not protected, playable, using the rules in `remove-music-duplicates.yaml`), otherwise the best snapshot copy. Dry run by default: the CSV (stdout or `-o file`) lists each entry as ORIGINAL, ATOMIC or SHARED. `-f` backs up the library, then makes at most `-l` new playlists (default 5) and checks that each holds every entry; a failed check exits 1. It never deletes a track and never changes a playlist that already exists, so a rerun continues where the last stopped. `-a` sets the album regex that marks a snapshot. Needs macOS and `yq`.

Snapshots are grouped by the year in the album name: "Billboard 100 2015-04-03" and every other 2015 album make one composite "Billboard 100 2015", with each song in it once; a "Billboard 40" album makes its own "Billboard 40 2015" (`year_name` holds `{size}`). `playlists.group_by: album` in `remove-music-duplicates.yaml` goes back to one playlist per album, and `year_name` and `year_re` set the name and the year pattern. Tags cut long album names and lose the date ("Billboard Hot 100 Singles Char"), so an album with no year in its name takes its tracks' year tag (`year_from_tag`). `album_re` (default `^billboard.*100`) says which albums are snapshots.

A track can also join a chart through its Grouping tag instead of its album, so it keeps its real album: Grouping `Billboard Hot 100 2023` on a track of the album "SOS" puts it in "Billboard 100 2023", and that track is then its own original. The same chart pattern, built from `playlists.chart_number` (any round number by default), is matched against Grouping, the year comes from it the same way, and `playlists.grouping_tag: false` turns it off. Grouping is the ID3v2 `TIT1` frame ("Content group description") in an MP3 and the `©grp` atom in an M4A; ID3v1 and APE have no such field, and Kid3 shows it only on the Tag 2 panel once the frame exists (Add frame, Content group description). The script reads Grouping from the Music library, and Music does not reliably pick up tag edits made to a file already imported: fix the file, then re-import it.

When a playlist of the same name already exists (for example a smart playlist), the default is to leave it alone and warn, saying whether it is smart or plain and how many tracks it holds. `-c prefix` makes a new playlist named with the prefix instead, and `-c replace` deletes the existing playlist and makes it again. The default mode and the prefix are in `remove-music-duplicates.yaml` under `playlists:` (`on_collision: skip`, `prefix: "Atomic "`).

### `billboard-mp3-grouping.py`

Goal: keep the chart name and the real album of a Billboard MP3 in separate tags, so a chart snapshot
file ("Billboard 100 2012") no longer hides the album the song came from. It puts the chart name in
Grouping (ID3v2 `GRP1`, the frame Music and iTunes read) and writes the real album into Album. The real
album comes from the `ORIGINAL` rows of the `apple-music-billboard-playlists.sh` CSV (`-L`), then from
the public iTunes Search API (only title and artist are sent; `-N` turns that off), else the file is
reported `UNKNOWN` and keeps its Album. The title is cleaned first (guest text, an "Artist - " prefix and a (CDQ) tag dropped), and a miss is retried on the title alone. When the song has no album, only a single or EP, the single's name is used ("Gangnam Style - Single"; `playlists.singles`, `-S yes|no`). A file in a chart folder whose Album is already the real one
(source `FOLDER`) only gets its Grouping. The Grouping text is the setting `playlists.grouping` in
`remove-music-duplicates.yaml` (default `{folder}`, the folder name) and `-g TEXT` overrides it for one
run; `{folder}` and `{album}` are filled in. Results are cached in `~/.cache/billboard-mp3-grouping.json`.

It is one `uv run --script` file that you can run again and again: a finished file is reported `DONE`.
It scans `$MUSIC_ROOT` (default `~/Music`; the umbrella repo's `.envrc` sets it for the NAS, so no machine path lives in `bin`) or the folder you pass and mounts `$MUSIC_SHARE` when that folder is missing. Use the folder's exact spelling, `/Volumes/Personal/Personal/music/mp3/Billboard` (capital B): the
share ignores case only some of the time (see `ARCHITECTURE.md`).
The default is a dry run that prints a CSV (`file,title,artist,album,grouping_new,album_new,source,status`).
`-f` writes, at most `-l` files per run (default 20), after saving each file's old ID3v2 and ID3v1 blocks
under `-b` (default a new `~/Music/billboard-tag-backup-*` folder); a file that fails its read-back check
is rolled back. `-R DIR` puts a backup folder back. Point it at Music's own media folder to fix the copies
Music holds, and add `-m`: it backs up the library, then has Music re-read the changed files
(`apple-music-refresh-tracks.js`), since Music does not notice tag edits made outside it. No file or
library entry is ever deleted.

The ID3v1 tag is kept byte for byte (older players read only it), `TIT1` is never touched (these rips
store a ripper stamp there), and the existing ID3v2 version (2.3 or 2.4) is kept. See
`plans/2026-12-28-billboard-mp3-grouping.md`.

### `change-string.sh`

A utility to perform a global search and replace for a string in one or more
files.

### `change-user.sh`

Changes the UID and GID of a user to match the values specified in a user file.

### `claude-clean.sh`

Cleans up orphaned Claude Code processes (leaked node, bash, and zombie
processes). Without flags, only kills orphans and zombies. Use `-f` to force
kill all Claude-related processes, `-n` for a dry run, and `-9` for SIGKILL.

### `cleanup-brew.sh`

A script for cleaning up Homebrew packages on macOS.

### `compass-arena-all-models.sh`

Round-trips every model `litellm` currently reports via the `compass.sh`-started
proxy and classifies each as pass/skip/fail, writing a JSON summary
(`--base-url`, `--output`, `--min-pass-rate` flags; defaults to
`http://127.0.0.1:4000`, stdout, and an 80% pass-rate threshold). Skips models
matched against `arena-exclusions.yaml` (e.g. image-only or local-inference
models that don't speak the chat-completions contract) and classifies a 401/429
or a "no credentials configured" response body as a skip rather than a fail, so
one missing provider key doesn't sink the whole run. Requires
`LITELLM_MASTER_KEY` in the environment — run via
`op run --env-file ~/.config/tne/op-secrets.env -- compass-arena-all-models.sh`
against a `compass.sh`-started proxy that was itself started under `op run` (see
`compass.sh` below — a litellm process already running without secrets will not
be restarted or re-injected, and every model behind it reports "no credentials
configured"). Used by `tests/compass.bats` (e2e-full tier) and standalone.

As of 2026-10-24, against the full configured model list (81 entries): 44 pass,
20 skip (local/image/omni models with no credentials or an unsupported
contract), 17 fail — 72% pass rate, just under the 80% default threshold.
Remaining failures are per-provider, not systemic: four OpenRouter `or-*`
models and three `nemotron-*` models return 401 (stale/rotated OpenRouter key),
four OpenAI `gpt-5.4*`/`gpt-5.3-codex-spark`/`routellm` entries return 400
(request-shape or model-ID mismatch), four `gpt-6-*` entries and
`gemini-robotics-er-1.6-preview` return 404 (deprecated/renamed upstream model
IDs), and `gemini-nano-banana-2.1` returns 500. None of these point to a
`compass.sh`/litellm infrastructure problem — each is an individual
provider-key or model-catalog drift issue to track separately.

### `compass.sh`

Switchable-backend launcher and harness entrypoint (meta-harness) that owns
`litellm` and the general model-backend infra (mlflow, postgres, redis,
cliproxyapi, routellm, lms-server) so Claude Code and other harnesses can
switch between model backends via a single local litellm proxy. Flags are
`-H harness` (which CLI binary to exec, default `claude`) and `-P provider`
(which model/provider to route to via the proxy); everything after the flags,
or after a literal `--`, is passed verbatim to the resolved harness binary.
`--status` prints a port-by-port health table and exits; `--stop` kills
compass-owned sidecars (postgres/redis are left running).
With no flags/args, starts/verifies the stack and exits (service-only mode,
e.g. a LaunchAgent).

Requires every provider key in its validation list
(`LITELLM_MASTER_KEY`, `MOONSHOT_API_KEY`, `MINIMAX_API_KEY`,
`MINIMAX_PLAN_KEY`, `Z_AI_PLAN_KEY`, `ALIBABA_PLAN_KEY`, `DEEPSEEK_API_KEY`,
`OPENROUTER_API_KEY`, `GEMINI_API_KEY`, `SAMBANOVA_API_KEY`,
`CLIPROXYAPI_KEY`, `OPENAI_API_KEY`, `LM_STUDIO_API_TOKEN`) to be set in the
environment — canonical invocation is
`op run --env-file ~/.config/tne/op-secrets.env -- compass.sh`. It only starts
litellm `if ! port_open "$LITELLM_PORT"` — if a litellm process is already
listening on that port (e.g. from a previous, differently-sourced invocation)
`compass.sh` leaves it running as-is and does not re-inject secrets into it;
to pick up corrected secrets, `compass.sh --stop` then restart under `op run`.

### `conda-activate.sh`

A simple script to activate the `restart` conda environment.

### `create-agents-authorized-keys.sh`

Aggregates user public keys to grant access to agent accounts.

### `create-prebuild-private.sh`

(Linux) Creates an encrypted directory for pre-build secrets.

### `create-private-prebuild.sh`

(macOS) Creates an encrypted disk image for pre-build scripts.

### `delete-google-user.sh`

Deletes a Google Workspace user and archives their data.

### `disk-info.sh`

Displays detailed information about connected storage devices.

### `disk-wipe.sh`

Securely wipes a disk. **Use with extreme caution.**

### `docker-list-tags.sh`

Lists all tags for a Docker image on a public registry.

### `docker-machine-create.sh`

Creates a Docker Swarm on a series of hosts.

### `dotfiles-backup.sh`

Backs up existing dotfiles before linking from a repository.

### `dotfiles-to-repo.sh`

Moves dotfiles into a `stow`-managed repository.

### `download-acml.sh`

Downloads the AMD Core Math Library (ACML).

### `exif-copy-from-raw.sh`

Restores EXIF, GPS and capture dates on darktable exports (HEIC, HEIF, AVIF, JXL) by copying them from the matching RAW file. Reports exports with no RAW or no GPS.

### `find-broken-symlinks.sh`

Finds and lists broken symbolic links.

### `fix-ssh-permissions.sh`

Corrects file permissions for SSH keys and other sensitive directories.

### `gcloud-create.sh`

Sets up a Google Cloud Platform project for Terraform.

### `gcloud-serviceaccount-create.sh`

Creates a Google Cloud service account.

### `get-ip.sh`

Gets the IP address of a host.

### `git-create-repo.sh`

Creates a GitHub repo (private by default) and turns on delete_branch_on_merge, or applies that setting to an existing repo.

### `git-ls-large.sh`

Lists large files in a git repository.

### `git-merge-repos.sh`

Merges one git repository into another.

### `git-set-default-branch.sh`

Changes the default branch of a GitHub repository.

### `git-submodule.sh`

Single entry point for all git submodule workflows: `git-submodule.sh <verb>
[flags]`. With no verb it runs `pull`. It replaces the former
`git-submodule-*.sh` family (18 files, 8 of them symlink aliases); see
[Migration](#migration-from-git-submodule-sh) for old-name → new-verb mapping.

#### Verbs

| Verb      | What it does                                                                                                  |
| --------- | ------------------------------------------------------------------------------------------------------------- |
| `pull`    | Init + update all submodules, switch to default branch, pull (`-S`: switch only, `-R`: rebase)                |
| `track`   | Set each submodule's `.gitmodules` branch to its detected default                                             |
| `push`    | Daily cycle: `fix`, `track`, `pull -R`, upstream rebase + push, commit parent                                 |
| `fix`     | Scan submodules recursively for problems and auto-fix (stale entries, missing URL, detached HEAD, autodelete) |
| `reset`   | **Destructive**: `git reset --hard` + `git clean -xfd` on parent and submodules                               |
| `install` | Install lib Makefile, workflows and pre-commit via `make` in each submodule                                   |
| `hooks`   | Standardize pre-commit hooks across org-owned submodules (`-o` org, `-f` force)                               |
| `add`     | One-time setup: fork upstream repos and add as submodules, then `track` + `pull`                              |
| `rm`      | Remove a submodule or change its origin                                                                       |

`git-submodule.sh <verb> -h` shows per-verb flags.

#### Pipeline

```text
git-submodule.sh add                (one-time setup: fork + add submodules)
  +-- track                         (configure .gitmodules tracking)
  +-- pull -S                       (switch submodules to default branch)
  +-- pull                          (init + sync + pull)

git-submodule.sh push               (daily workflow: sync + push + commit parent)
  +-- fix                           (step 0: auto-fix problems)
  +-- track                         (step 1: configure tracking)
  +-- pull -R                       (step 2: init + sync + pull --rebase)
  +-- foreach: upstream rebase+push (step 3: unique to push)
  +-- parent repo: commit + push    (step 4: update submodule refs)
```

#### Common Flags

| Flag | Description                                |
| ---- | ------------------------------------------ |
| `-h` | Show help                                  |
| `-d` | Toggle debug mode                          |
| `-v` | Toggle verbose output                      |
| `-n` | Dry run (print commands without executing) |
| `-l` | Origin remote name (default: `origin`)     |
| `-p` | Path to the repo (default: `$PWD`)         |

Not every verb accepts every flag; check `-h` for the verb.

#### Examples

```bash
git-submodule.sh                   # same as: pull
git-submodule.sh pull -R -n        # dry run a rebase sync
git-submodule.sh pull -S           # just switch every submodule to its default branch
git-submodule.sh push              # recursive: fix, track, pull -R, rebase upstream, push, commit parent
git-submodule.sh push -r "bin lib" # explicit mode: listed repos only
git-submodule.sh hooks -o extern -p /path/to/repo
git-submodule.sh add -u richtong   # fork from richtong org
```

All verbs use `git_default_branch()` from `lib-git.sh` to detect the default
branch: cached `remote/HEAD` first (no network), then `git remote set-head -a`,
then `main`.

#### Migration from `git-submodule-*.sh`

The old names, including all symlink aliases, were removed with no shims.

| Old script                                                | New command                |
| --------------------------------------------------------- | -------------------------- |
| `git-submodule-pull.sh`, `git-submodule-update.sh`        | `git-submodule.sh pull`    |
| `git-submodule-checkout-default.sh`, `-switch-default.sh` | `git-submodule.sh pull -S` |
| `git-submodule-track.sh`, `git-submodule-set-branch.sh`   | `git-submodule.sh track`   |
| `git-submodule-sync.sh`, `git-submodule-commit-push.sh`   | `git-submodule.sh push`    |
| `git-submodule-doctor.sh`, `-detect-and-fix.sh`           | `git-submodule.sh fix`     |
| `git-submodule-reset.sh`, `git-submodule-clean-all.sh`    | `git-submodule.sh reset`   |
| `git-submodule-bootstrap.sh`, `-install-lib.sh`           | `git-submodule.sh install` |
| `git-submodule-pre-commit.sh`                             | `git-submodule.sh hooks`   |
| `git-submodule-fork-init.sh`, `-upstream-install.sh`      | `git-submodule.sh add`     |
| `git-submodule-rm.sh`                                     | `git-submodule.sh rm`      |

### `github-sweep.sh`

Sweeps GitHub repos. `-o branches` deletes branches whose commits are kept by a merged or closed PR and reports stale ones; `-P 'author regex'` gives each no-PR branch by that author a PR (draft when it adds files the default branch lacks, else opened and closed as superseded); `-o prs` closes Dependabot PRs older than `-p` days and merges the rest by semver policy (`-m patch|minor`, majors never). Dry run by default, `-f` applies. No admin, bypass or force-push.

### `hashdeep-audit.sh`

Audits a directory against a hashdeep file.

### `hashdeep-create.sh`

Creates a hashdeep file for a set of files or directories.

### `install-1password.sh`

Installs 1Password and its CLI.

### `install-11template.sh`

Installs 11template.

### `install-accounts.sh`

Adds groups and users from files (Deprecated).

### `install-agent.sh`

Installs the configuration for an unattended agent.

### `install-agents.sh`

Copies ssh and prebuild scripts for each agent.

### `install-ai.sh`

Installs desktop AI tools. OpenClaw is not installed by default; pass `-o` to
install it with `install-openclaw.sh`.

### `install-android-tools.sh`

Installs Android Studio and platform tools.

### `install-android.sh`

Installs Android Studio.

### `install-ansible.sh`

Installs Ansible.

### `install-asdf.sh`

Installs asdf for managing multiple runtime versions.

### `install-auth0.sh`

Installs the Auth0 CLI.

### `install-aws.sh`

Installs the AWS CLI, CDK and s3cmd. On a Mac it also installs the AWS VPN Client cask and imports the
"TNE Dev" profile from the 1Password Document named by `VPN_OVPN_ITEM` in `src/.envrc`. In a terminal
(or with `-c`) it then connects the VPN with Brave as the default browser, restores your previous
default, runs `aws sso login` and exports the credentials. Repeat `aws sso login` every session. See
`plans/2026-12-29-aws-vpn-sso.md`.

### `install-aws-config.sh`

Configures AWS credentials and settings.

### `install-aws-local.sh`

Installs tools for local AWS development.

### `install-bash-completion.sh`

Installs bash completion.

### `install-bazel.sh`

Installs the Bazel build tool.

### `install-bcm43228.sh`

Installs the BCM43228 Wi-Fi driver.

### `install-benchmark.sh`

Installs benchmarking tools.

### `install-chezmoi.sh`

Installs chezmoi for dotfile management.

### `install-choco.ps1`

(Windows) Installs the Chocolatey package manager.

### `install-comfyui.sh`

Installs ComfyUI and its models.

### `install-conda.sh`

Installs Miniconda or Anaconda.

### `install-cssh.sh`

Installs ClusterSSH.

### `install-deluge.sh`

Installs the Deluge BitTorrent client.

### `install-dev-repos.sh`

Installs standard helper development repositories.

### `install-divvy.sh`

Installs Divvy, a window manager for macOS.

### `install-docker-alternative.sh`

Installs Docker alternatives like Podman, Lima, and Colima.

### `install-docker-for-mac.sh`

Installs Docker for Mac.

### `install-docker.sh`

Installs Docker, Docker Machine, and Docker Compose. On macOS it uses the
`docker-desktop` Homebrew cask only (no dmg fallback).

### `install-dorothy.sh`

Installs Dorothy, a dotfile manager.

### `install-dropbox.sh`

Installs Dropbox.

### `install-dwa182.sh`

Installs the D-Link DWA-182 Wi-Fi adapter driver.

### `install-ecryptfs.sh`

Installs and sets up eCryptfs.

### `install-enpass.sh`

Installs the Enpass password manager.

### `install-flocker.sh`

Installs the Flocker Docker volume manager.

### `install-fonts.sh`

Installs various fonts.

### `install-gazebo.sh`

Installs Gazebo and OpenDroneMap. ### `install-gitter.sh`

Installs the Gitter instant messaging tool.

### `install-google-cloud-sdk.sh`

Installs the Google Cloud SDK and core components (`kubectl`,
`gke-gcloud-auth-plugin`), providing CLI management of GCP resources similar to
how the AWS CLI manages AWS. Optionally installs
[GAM](https://github.com/GAM-team/GAM) (Google Workspace Admin Manager) for
managing Google Workspace users, groups, and organizational units from the
command line.

```bash
# Install Google Cloud SDK only (default)
./install-google-cloud-sdk.sh

# Also install GAM for Google Workspace administration
./install-google-cloud-sdk.sh -g
```

### `install-google-chrome.sh`

Installs Google Chrome and Chrome Remote Desktop.

### `install-google-drive.sh`

Installs Google Drive on Mac and rclone on Linux.

### `install-gpg.sh`

Installs GPG and exports secret keys.

### `install-grub.sh`

Configures GRUB to not be silent during boot.

### `install-hammerspoon.sh`

Installs Hammerspoon and various window management Spoons.

### `install-hfs.sh`

Installs tools to mount HFS+ drives on Linux.

### `install-hugin.sh`

Installs Hugin panorama stitcher and its dependencies on Mac.

### `install-iam-key-daemon.sh`

Installs a daemon to sync AWS IAM keys to a Linux machine.

### `install-intel-opencl.sh`

Installs the Intel OpenCL SRB 5 package.

### `install-intel-realsense.sh`

Installs the Intel RealSense SDK on Mac.

### `install-iterm2.sh`

Installs iTerm2, dynamic profiles, and shell integrations.

### `install-java.sh`

Installs Java SDK with support for jenv or asdf.

### `install-jenv.sh`

Installs jenv for managing Java environments.

### `install-jupyter.sh`

Installs JupyterLab and many useful extensions. ### `install-lint.sh`

Installs a suite of linters for various programming languages.

### `install-mac-wireless.sh`

A utility for managing wireless networks on macOS.

### `install-machines.sh`

(Deprecated) Installs and configures accounts for testing and deployment
machines.

### `install-menumeters.sh`

Installs MenuMeters for system monitoring on macOS.

### `install-minikube.sh`

Installs Minikube for running a local Kubernetes cluster.

### `install-ml.sh`

Pulls various Docker images for machine learning frameworks.

### `install-models.sh`

Installs and manages AI models for Ollama.

### `install-mongodb.sh`

Installs the MongoDB Community Edition.

### `install-node.sh`

Installs Node.js and related tools.

### `install-nvidia-docker.sh`

Installs nvidia-docker to enable GPU support in Docker containers.

### `install-nvidia.sh`

Installs the proprietary NVIDIA graphics drivers.

### `install-nvim.sh`

Installs Neovim and its configurations.

### `install-nvm.sh`

Installs Node Version Manager (nvm). ### `install-packages.sh`

A generic script to install packages.

### `install-pia.sh`

Installs the Private Internet Access VPN client. On macOS it uses the
`private-internet-access` Homebrew cask only (no dmg fallback).

### `install-post-macos-upgrade.sh`

A script to run after a major macOS upgrade to fix Homebrew.

### `install-qgc.sh`

Installs QGroundControl.

### `install-quicktile.sh`

Installs `quicktile`, a tiling window manager for XFCE.

### `install-rkt.sh`

Installs `rkt`, a container runtime from CoreOS.

### `install-rpi-os.sh`

Writes a Raspberry Pi OS image to an SD card.

### `install-rstudio.sh`

Installs R and RStudio.

### `install-ruby.sh`

Installs Ruby.

### `install-rust.sh`

Installs the Rust programming language.

### `install-samba.sh`

Installs and configures Samba.

### `install-scoop.ps1`

(Windows) Installs the Scoop package manager.

### `install-shiftit.sh`

Installs ShiftIt, a window manager for macOS.

### `install-sound.sh`

Installs SystemEQ, a free open-source system-wide parametric EQ (replaces SoundSource); adds BlackHole on macOS before 14.4.

### `install-sphinx.sh`

Installs Sphinx and its extensions. ### `install-ssh-keys.sh`

Installs SSH keys from an encrypted source.

### `install-ssh.ps1`

(Windows) Installs and configures OpenSSH.

### `install-ssh.sh`

Installs OpenSSH and the SSH server.

### `install-sshfs.sh`

Installs `sshfs` for mounting remote filesystems over SSH.

### `install-ssmtp.sh`

Installs and configures `ssmtp` for sending email.

### `install-stylelint.sh`

Installs `stylelint` for linting CSS and PostCSS.

### `install-sublime.sh`

Installs Sublime Text and recommended packages.

### `install-tailscale.sh`

Installs Tailscale, a zero-config VPN.

### `install-tensorflow.sh`

Installs TensorFlow.

### `install-thefuck.sh`

Installs `thefuck`, a command-line error correcting tool.

### `install-tlp.sh`

Installs TLP for laptop power management.

### `install-travis.sh`

Installs the Travis CI command-line tool.

### `install-typescript.sh`

Installs TypeScript.

### `install-ufw.sh`

Installs and configures UFW (Uncomplicated Firewall).

### `install-vagrant.sh`

Installs Vagrant and VirtualBox.

### `install-veracrypt.sh`

Installs the VeraCrypt disk encryption software. Deprecated: use 1Password
instead. Kept as opt-in legacy.

### `install-vpn.sh`

Installs NordVPN, NordLocker and NordPass (default). Proton apps are deprecated and only installed with `-p`.

### `install-vscode.sh`

Installs Visual Studio Code and a list of extensions.

### `install-yubikey.sh`

Installs the YubiKey Manager and Authenticator applications.

### `install-zfs-quotas.sh`

Configures ZFS quotas for users and datasets.

### `install-zotero.sh`

Installs the Zotero reference manager.

### `migrate-python-pin.sh`

Moves a repo to the Python 3.13-only standard (`r-cto-dev195-tool-versions`):
`.tool-versions`, `setup-python` with `python-version-file`, no Python matrix,
no `lfs: true`, and `python3.13` in `.pre-commit-config.yaml`. Dry run by
default; `-y` applies. See [docs/migrate-python-pin.md](docs/migrate-python-pin.md).

### `git-hygiene.sh`

One command for tree-wide hygiene over org-owned repos: submodule pull, git hook check, pre-commit autoupdate (`--freeze`), dependabot merge, lib baseline refresh and pointer bumps. Each change is a worktree PR; dry run by default, `-f` applies. The `hooks` step (`r-cto-dev181`) reports any repo with a `.pre-commit-config.yaml` whose `pre-commit` hook (or `commit-msg` or `pre-push`, when the config uses them) is not installed, and runs `pre-commit install` for it only under `-f`. It skips a repo that sets `core.hooksPath`.

### `remove-homebrew-ci.sh`

Takes Homebrew out of a repo's GitHub Actions workflows: drops `setup-homebrew`, replaces `brew install hadolint` with a pinned, sha256-verified release download and `brew install shellcheck` with a plain `shellcheck --version`. Dry run by default; `-y` applies. See [docs/remove-homebrew-ci.md](docs/remove-homebrew-ci.md).

### `remove-music-duplicates.sh`

Goal: mirror Apple's own match rules and leave no duplicates. Apple matches a song by audio fingerprint and serves its own 256 kbps AAC, but it never deletes or replaces your local file (Apple Music User Guide, cached 2026-12-27), so a matched song stays in the library twice until something removes the extra. This script removes it, keeping the copy Apple would deliver.

A local-only AAC is an AAC on this Mac whose cloud status is `unknown`: Apple has neither matched nor uploaded it, so no cloud copy exists (Music may show "Waiting"). It ranks last, so it is deleted whenever a matched, uploaded or owned copy exists, and left alone when it is the only copy. A ghost is a dead entry: no file on disk and no cloud copy. It can never be kept and is deleted whenever its group has a keeper.

Finds duplicate tracks in Apple Music (same name, artist and album, a trailing " - Single" or " - EP" ignored (`album_suffix`), durations within 10 s, see plans/2026-12-27-music-dedupe-tolerance.md) and keeps one per group. Which copy to keep is a table, `remove-music-duplicates.yaml`. A matched AAC always wins, as Apple delivers matched songs at 256 kbps from its own master. Other AAC and MP3 are compared by sound: an AAC at b kbps counts as an MP3 at b / 0.7, so 256 kbps AAC beats 320 kbps MP3 (see plans/2026-12-27-music-dedupe-quality-and-rules.md). A purchased AAC with a local `.m4a` is an owned, unlocked file and is treated like an MP3; a cloud-only or `.m4p` purchase is left alone. Video, Apple-owned, protected, HLS and blank-kind tracks are never touched. Owned lossless files (AIFF, WAV, Apple Lossless) rank first and beat any lossy copy. An unresolved entry (no kind or length; the Time column shows "Continuous") that has an identical playable normal track, meaning the same name, artist and album, and no file of its own, is deleted like a ghost; one with no such track (no name, a copy only on another album, only a greyed-out copy, or a file of its own) is left alone and reported as a WARN row; see plans/2026-12-27-music-dedupe-unresolved-entries.md. A "no longer available" entry is deleted when another copy of the song plays on the same album (a leading "The" ignored); a copy only on another album is a WARN row and no copy a GONE row, both kept; see plans/2026-12-28-music-dedupe-delisted.md. A kind no rule matches is UNMATCHED: skipped, then the script asks whether to protect it or give it a rank and writes the answer to the table. `-k` lists every kind and cloud status with its rule. The track kept must have a copy on disk or in the cloud (Matched or Uploaded) and must not be copy protected. Dry run by default: the CSV goes to stdout (or `-o file`), and the summary plus a random spot check of `-s` groups go to stderr. `-f` backs up the library, then deletes at most `-l` tracks per run (default 25), then rescans the library and checks that every keeper is still present and that only the groups past the limit remain; a failed check exits 1 (`-V` skips it, at the cost of a second full read, about 5 minutes on 35,000 tracks). `-a ARTIST` or `-b ALBUM` (case-insensitive, matches part of the name) limits the run to one artist or album. Needs macOS and `yq`. Rationale for AAC 256 kbps over MP3 320 kbps, with Hydrogenaudio links, is in the script header. See [ARCHITECTURE.md](ARCHITECTURE.md).

### `bump-submodule-pointers.sh`

Moves drifted submodule pointers in an umbrella repo (such as `tne-ai/src`) to each submodule's `origin/main`. Walks the chain depth first (leaf, parent, umbrella), so a change in `rich` also bumps `user` and `src`. Prints the commit log it would bump. Dry run by default; `-y` pushes one `chore/bump-submodule-pointers-*` branch from a temporary worktree and opens one PR with no AI attribution. It never merges: use `cto-dev11-merge-pr.sh`. Nested-repo PRs must merge before the umbrella PR. See [docs/bump-submodule-pointers.md](docs/bump-submodule-pointers.md).

### `pin-tool-versions-ci.sh`

Pins shellcheck, bats and markdownlint-cli in `.tool-versions` and replaces their apt/npm installs in GitHub Actions workflows with one SHA-pinned `jdx/mise-action` step, so CI and laptops run the same versions. Tools mixed with other packages are warned about and left alone; macOS workflows are skipped. Dry run by default; `-y` applies. Overlaps with `remove-homebrew-ci.sh` on the "Install hadolint and shellcheck" step: run that one first. See [docs/pin-tool-versions-ci.md](docs/pin-tool-versions-ci.md).

### `sync-model.sh`

Consolidated model-sync entry point — replaces the old `litellm-sync.sh`,
`sync-lms.sh`, `sync-lls.sh`, and `install-lmstudio-model.sh`. In one pass it:

- **Cloud sync:** queries live provider APIs (OpenAI-compatible, Anthropic-compatible,
  Gemini, and any provider in `api-keys.yaml` with `discover_all: true`),
  resolves each provider's model tiers (pattern match → LLM judge → versioned
  default), and upserts the results into `~/.config/litellm/config.yaml`.
- **Local sync:** registers already-downloaded LM Studio (`lms/*`) and
  llama-server (`lls/*`) models into the same config, with a size-ordered
  fallback chain, and (unless `-n` is passed) downloads new local model
  weights using a tiered catalog gated by `lms load --estimate-only` hardware
  fit checks.

Called automatically by `start-ai.sh` (with `-n`, so it only refreshes model
names — no downloads — on every stack start) and by `install-ai.sh` (without
`-n`, so first-time install also pulls local model weights). It's also
sourced indirectly by `install-litellm.sh`, which reads the
`model-cache.env` file `sync-model.sh` writes on every run so its own
hardcoded model-name fallbacks stay fresh.

Key flags:

- `-L` — local-only: skip cloud sync, run only the LM Studio/llama-server sync.
- `-n` — no-download: register already-downloaded local models only (weights are
  downloaded by default).
- `-l` — list mode: print available/configured models without changing config.
- `-f` — force: bypass the 7-day cloud-provider cache.
- `-0` through `-5` — include local model tiers by size (xsmall..mega); `-a`
  toggles automatic tier selection by system memory (on by default).

```bash
# Refresh cloud + local model names only, no local downloads (what start-ai.sh runs)
./sync-model.sh -n

# Local-only: sync/register LM Studio + llama-server models, download weights for
# whatever tiers fit this machine's memory
./sync-model.sh -L

# See what would be synced without changing litellm's config.yaml
./sync-model.sh -l
```

### `tne-data-unlock.sh`

Unlocks `~/ws/data` (tne-ai/data) when its git-crypt paths (`fin/`, `legal/`, `hr/`) are still encrypted. `dot_bash_profile`, `dot_zprofile` and `.envrc` call it instead of their old inline `git-crypt status` and `git-crypt unlock` blocks. It greps the encrypted directories for the git-crypt file header (any hit means locked, since those directories also hold plaintext files), so there is no `git-crypt status` (20 s or more, or a hang, on a dirty repo). `git-crypt unlock` runs under `timeout`. A key that is still an `op://` reference is skipped, errors go to `~/.cache/tne/data-unlock.log`, and after a failure the next attempt waits 600 s (`-f` overrides). Exit 0 unlocked, 1 failed, 2 skipped. `-n` only reports. The repo must have no uncommitted tracked changes, or `git-crypt unlock` refuses. Use `tne-data-unlock.sh && export _TNE_DATA_UNLOCKED=1` in a dotfile. Created by `install-ai-data.sh`.

## Claude Code GitHub Actions Integration

This repository is integrated with Claude Code, an AI assistant that can help with GitHub issues and pull requests. Claude can respond to mentions, review code, and implement changes directly in your repository.

### How to Use Claude Actions

#### 1. @claude Mentions

You can mention `@claude` in:

- Issue comments
- Pull request comments
- Issue body when creating a new issue
- Pull request review comments

Example:

```text
@claude Can you help me fix the installation script for Docker?
```

#### 2. Automatic Pull Request Reviews

Claude automatically reviews pull requests when they are opened or updated. The review focuses on:

- Code quality and best practices
- Potential bugs or security issues
- Suggestions for improvements
- Consistency with the existing codebase

#### 3. Automatic Issue Triage

When new issues are created, Claude can help triage them by:

- Analyzing the issue description
- Suggesting labels or priorities
- Providing initial responses or clarifications
- Identifying related issues or documentation

#### 4. Security Review Triggers

Claude provides enhanced security reviews for:

- Shell scripts (`.sh` files)
- Files containing secrets or credentials
- `.env` files and environment configurations
- Any files with potential security implications

#### 5. Assigning claude-code[bot] to Issues

You can assign the `claude-code[bot]` user to issues to have Claude work on them. This is useful for:

- Bug fixes
- Documentation updates
- Code refactoring
- Feature implementations

To assign Claude to an issue:

1. Open the issue
2. Click on "Assignees" in the sidebar
3. Search for and select "claude-code[bot]"

### Quick Reference Table

| Trigger                 | Action                         | Example                                  |
| ----------------------- | ------------------------------ | ---------------------------------------- |
| `@claude` in issue/PR   | Claude responds to the mention | `@claude Can you explain this function?` |
| New PR opened           | Automatic code review          | Claude reviews changes automatically     |
| New issue created       | Automatic triage               | Claude analyzes and may suggest labels   |
| Shell script modified   | Security review                | Enhanced review for `.sh` files          |
| `.env` file changed     | Security alert                 | Claude checks for exposed secrets        |
| Assign claude-code[bot] | Claude works on issue          | Assign bot to implement changes          |

### Workflow Configuration

The Claude Actions ship disabled as `.github/workflows/claude*.yml.disabled`
(`claude.yml` for @claude mentions and assignments, plus review, security and triage).
Code review runs in-session via `p-cto-dev50-code-review`. To enable one, rename it
back to `.yml`; it then uses the official `anthropics/claude-code-action` and needs a
`CLAUDE_CODE_OAUTH_TOKEN` secret in your repository settings.

## Services start only via `compass.sh`

No tne service is registered with launchd or `brew services` at login. `compass.sh`
exports `TNE_SERVICES=1` and starts mlflow, litellm, postgres, redis and friends on
demand (`brew services run`, which does not enable login auto-start). The tne-plugins
SessionStart hooks only start services when `TNE_SERVICES=1` is set.
