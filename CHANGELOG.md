# Changelog

## Unreleased

- `install-claude-dev-permissions.sh` and `config/claude-dev-permissions.json`: at install tier `max`,
  `install-ai.sh` appends narrow dev allow rules (worktree add, branch pushes, draft PRs) to
  `~/.claude/settings.json` through the tne plugin's append mode. Never `main`, force or `--admin`.

### Changed

- `remove-music-duplicates.js` skips a row whose keeper is no longer usable (for example it became a subscription
  track) and goes on, instead of stopping the whole run. The row is logged as `skipped`, and a skip does not use up
  the `-l` limit. A delete that does not take effect still stops the run at once.
- Removed `TNE-CONTEXT/devPrompts.md`. claude-mem and the Claude Code transcripts record prompts, and a git-tracked prompt log could leak personal data. Task #98 tracks the rest of the fleet.
- `billboard-mp3-grouping.py` cleans the title before the lookup: guest text ("Feat. X", "(feat X)"), an "Artist - "
  prefix and a (CDQ) tag are dropped, and `$` reads as `s`. When "title artist" finds nothing it searches the title
  alone. An album with "party", "summer" or "dance" in its name is no longer taken for a compilation (_Sorry for
  Party Rocking_, _Cruel Summer_). The matching rules stamp moves to 5, so misses are tried again. A plain edition now wins over a deluxe or anniversary one.
- `billboard-mp3-grouping.py` gives a song that has no album the name of its iTunes single or EP ("Gangnam Style -
  Single") instead of leaving it unknown. `playlists.singles` (yes or no) sets it and `-S` overrides it per run. A real
  album still wins, and a compilation or karaoke release is never used.
- `remove-music-duplicates` treats "Song - Single" and "Song - EP" as the same album as "Song", so a single and the
  album copy of one song group together. `album_suffix` in the rules table sets the pattern. A different record such
  as "Song Live" is still its own album. It widens what counts as a duplicate, so run the report before any `-f`.
- `billboard-mp3-grouping.py` stamps its lookup cache with the matching rules. A cache from older rules keeps its
  hits and drops its "no album" results, so a better match is not hidden by an old miss.
- `billboard-mp3-grouping.py` lookup matches the lead artist of "X & Y", "X Featuring Y" and "X, Y" (iTunes lists
  only the lead) and retries once with title and artist swapped. A failed lookup is still not cached.
- A chart album is "Billboard" then a round number (up to 3 digits ending in 0 or 5, so 40, 100, 125 or 200) set by
  `playlists.chart_number`, a regex. It replaces `playlists.chart_sizes`. "Billboard Top 40", "Billboard 123" and
  "Billboard 1985" are not charts. Narrow it with `-z "40|100"`.
- Docs: the entries that show "Continuous" in the Time column are not all unloaded. The Apple Music
  ones are downloaded `.movpkg` streams and are never deleted.

### Added

- Docs: `TNE-CONTEXT/task-records-20261230.md` records every task with its state and PR; `plans/2026-12-30-session-records.md` explains why saves go through a worktree.
- `install-claude-dev-permissions.sh` and `config/claude-dev-permissions.json`: at install tier `max`,
  `install-ai.sh` appends narrow dev allow rules (worktree add, branch pushes, draft PRs) to
  `~/.claude/settings.json` through the tne plugin's append mode. Never `main`, force or `--admin`.

- `playlists.chart_number` is now the one setting for which albums are charts, in both billboard scripts. It replaces
  `playlists.album_re`, and `year_name` takes `{size}` so a Billboard 40 year never merges into the Billboard 100 one.
- `billboard-mp3-grouping.py` takes the chart number regex from `playlists.chart_number` (flag `-z`),
  so "Billboard 40 ..." folders are tagged as well as "Billboard 100 ...". `-a` still takes a full regex.
- `billboard-mp3-grouping.py` also reads and writes M4A files (the `\xa9grp` and `\xa9alb` atoms), with the
  same backup, check, rollback and `-R` restore. FLAC and AIFF are not handled: none are on the share.
- `apple-music-album-judge.sh` decides whether two album names are the same record: the script
  settles the clear cases and a model (`ai_ask_json`, subscription login) the ambiguous ones, with a
  cache and "different" on any doubt. `album-judge-eval.tsv` holds 20 fixture pairs that run against
  the live model on demand (`-e`).
- `apple-music-billboard-playlists.sh` also counts a track as a chart snapshot when its Grouping tag
  matches `album_re` ("Billboard Hot 100 2023" on a track of the album "SOS"). The track keeps its real
  album and is its own original, and the playlist and year come out as for a snapshot album.
  `playlists.grouping_tag: false` turns it off. ADR `plans/2026-12-28-billboard-grouping-tag.md`.
- `billboard-mp3-grouping.py` writes the chart name of Billboard MP3s into Grouping and recovers the real
  album (library rows, then the iTunes Search API), keeping the ID3v1 tag byte for byte. Dry run by
  default, backs up the old tags, re-runnable. `-m` has Music re-read changed files
  (`apple-music-refresh-tracks.js`) so already-imported tracks need no re-import. A file in a chart
  folder that already has its real album only gets Grouping, from the folder name. The Grouping text is
  config (`playlists.grouping`, default `{folder}`) and `-g` overrides it.
  A file that cannot be read is reported `UNREADABLE` and the run goes on.
- `apple-music-billboard-playlists.sh` makes one composite playlist per year ("Billboard 100 2015"
  from every album dated 2015) with each song once, instead of one per weekly snapshot. The grouping,
  the name and the year pattern are config in `remove-music-duplicates.yaml` under `playlists:`
  (`group_by: year|album`).
- `apple-music-billboard-playlists.sh -c skip|prefix|replace`: what to do when a playlist of the
  same name exists. The default stays skip, now with a warning that says whether it is smart or
  plain and how many tracks it has; `prefix` makes `prefix + name`; `replace` deletes that
  playlist and remakes it. The default and the prefix are in `remove-music-duplicates.yaml`
  under `playlists:`.
- `apple-music-billboard-playlists.sh`: turn Billboard chart-snapshot albums into playlists, one per
  snapshot. Every entry points at one atomic track per song: the original (same name and
  artist, on another album, not protected, playable, using the rules in
  `remove-music-duplicates.yaml`), else the best snapshot copy. Dry run by default (CSV rows
  ORIGINAL, ATOMIC or SHARED); `-f` backs up the library and makes at most `-l` new playlists,
  checks each is complete, and never deletes a track or changes an existing playlist. Bats
  tests in `tests/apple-music-billboard-playlists.bats`.
- `remove-music-duplicates.sh`: remove duplicate Apple Music tracks, keeping Matched
  AAC over Uploaded MP3 over other MP3. The keep order is the table in
  `remove-music-duplicates.yaml`, which also lists the unlocked file types. Dry run
  by default; `-f` backs up the library and deletes at most `-l` tracks, checking the
  keeper around each delete. `-a ARTIST`, `-b ALBUM`, `-s` spot check and `-o` CSV
  report. Bats tests in `tests/remove-music-duplicates.bats`. A matched AAC always beats
  an MP3 (Apple supplies it at 256 kbps); other AAC counts as an MP3 at bit rate / 0.7;
  a purchased AAC with a local `.m4a` is treated like an MP3, a cloud-only or `.m4p` one is left alone; video, Apple-owned, HLS and blank-kind tracks are protected; owned lossless files rank first; a kind no rule
  matches is UNMATCHED (skipped, you are asked what to do); `-k` lists kinds and cloud statuses. A "no longer available" entry is deleted when another copy of the song plays on the same album; see `plans/2026-12-28-music-dedupe-delisted.md`. An unresolved entry (no kind or length) with an identical playable normal track and no file of its own is deleted; the rest are left alone and reported as WARN rows (`delete_if_identical` in the table); see `plans/2026-12-27-music-dedupe-unresolved-entries.md`. After `-f` the script rescans the library, confirms every keeper is present and no duplicates beyond the limit remain, and exits 1 if not (`-V` skips the check). ADRs in `plans/`.
- `install.sh -T min|default|max` and the `INSTALL_TIER` variable choose the install
  size, using the shared helpers in `lib-install.sh`. The browser, messaging and
  pomodoro installs now need `default` or higher. Bats tests in
  `tests/install-sh-tier.bats`. Rule `r-cto-dev216-install-tiers`.
- `bump-submodule-pointers.sh`: find submodules whose `origin/main` is ahead of the
  pointer an umbrella repo records, walk the chain depth first, and open one PR
  that bumps them. Dry run by default; `-y` applies; never merges. Bats tests in
  `tests/bump-submodule-pointers.bats`. Docs in `docs/bump-submodule-pointers.md`
  (task #149, precedent tne-ai/src#248).
- `pin-tool-versions-ci.sh`: pin lint tools so CI runs the releases developers run
  locally (apt gave shellcheck 0.9.0 vs 0.11+ on laptops, which failed SC2015 on
  PR #295). Writes shellcheck, bats and markdownlint-cli to `.tool-versions` and
  replaces their apt/npm installs with a `jdx/mise-action` step pinned by commit SHA
  (`r-cto-dev189` Law VIII). Dry run by default. Bats tests in
  `tests/pin-tool-versions-ci.bats`. Docs in `docs/pin-tool-versions-ci.md`.
- `remove-homebrew-ci.sh`: take Homebrew out of GitHub Actions workflows
  (`r-cai-arch184-no-homebrew-in-gha`) using a pinned, sha256-verified hadolint
  download. Dry run by default. Bats tests in `tests/remove-homebrew-ci.bats`.
  Docs in `docs/remove-homebrew-ci.md`.
- `migrate-python-pin.sh`: move a repo to the Python 3.13-only standard
  (`.tool-versions`, `python-version-file`, no matrix, no `lfs: true`,
  pre-commit `python3.13`). Dry run by default. Bats tests in
  `tests/migrate-python-pin.bats` (PR #292). Docs in `docs/migrate-python-pin.md`.
