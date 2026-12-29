# Architecture

How the larger scripts in `bin` are put together. The script list is in
[README.md](README.md).

## remove-music-duplicates.sh

Removes duplicate tracks from Apple Music on macOS. Policy is data
(r-cto-dev123), the wrapper is thin, and the Music.app work is one JXA file.

| Piece                          | Role                                                                                                                                                                                              |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `remove-music-duplicates.sh`   | Flags (`-h -d -v -n -f -V -l -o -r -s`), checks (macOS, `yq`, numbers), library backup before `-f`, exit 1 when the JS reports `VERIFY FAILED`, sends the CSV to stdout and the summary to stderr |
| `remove-music-duplicates.yaml` | The rules table: which kind and cloud status ranks first, what is protected, tie-breaks, duration tolerance                                                                                       |
| `remove-music-duplicates.js`   | JXA run by `osascript`: reads Music in bulk, groups duplicates, applies the table, writes the CSV, prints the spot check, deletes in `apply` mode                                                 |
| `lib/lib-mac.sh`               | `mac_jxa` (run a JXA file) and `mac_music_backup` (copy the library bundle)                                                                                                                       |

```text
yaml --yq--> rules.json --+
                          v
Music.app --JXA--> tracks --> group (name+artist+album, length) --> rank by table
                                                                       |
                         CSV (stdout / -o) <--- KEEP / DELETE rows <---+
                         spot check (stderr) <-- random groups
                         Music.delete(...)   <-- DELETE rows, -f only, at most -l
                         verify()            <-- rescan: keepers present, no groups beyond the limit (-V skips)
```

### Decisions

- **Dry run is the default.** `-f` is the only path that deletes. It backs the
  library up first and stops if the backup fails.
- **A keeper must be safe to rely on.** The table's `keeper` block accepts a file
  on disk or, with `require_local_file: false`, a copy held in the cloud (cloud
  status matching `cloud_copy`, default Matched or Uploaded). A file on disk is kept only
  if its extension is on `unlocked_extensions` (`.m4a` yes, `.m4p` no). Music.app has no "protected" property, so
  protection is read from the file extension and the kind text. Tracks that fail
  are marked LEAVE and never deleted, and a group with no safe keeper deletes
  nothing. A cloud-only keeper cannot be inspected for protection, so only its
  kind and cloud status are checked.
- **Goal.** mirror Apple's own match rules and leave no duplicates. Apple matches a song by audio fingerprint and serves its own 256 kbps AAC, but it never deletes or replaces your local file (Apple Music User Guide, cached 2026-12-27), so a matched song stays in the library twice until something removes the extra. This script removes it, keeping the copy Apple would deliver.
- **Local-only AAC and ghost.** A local-only AAC is an AAC on this Mac whose cloud status is `unknown`: Apple has neither matched nor uploaded it, so no cloud copy exists (Music may show "Waiting"). It ranks last, so it is deleted whenever a matched, uploaded or owned copy exists, and left alone when it is the only copy. A ghost is a dead entry: no file on disk and no cloud copy. It can never be kept and is deleted whenever its group has a keeper.
- **No longer available.** Apple retired the catalog entry, so the track is greyed out. The `delisted` rule (`delete_if_covered`) deletes it when another copy of the song plays (unlocked file, or `keeper.dead_cover_cloud`) on the same album, a leading "The" ignored. Another album only: WARN row. No copy: GONE row. Both kept. See `plans/2026-12-28-music-dedupe-delisted.md`.
- **Unresolved entries.** An entry with no kind, length or bit rate (Time column "Continuous") cannot be ranked, so it is never grouped or kept. The `unresolved` rule has `delete_if_identical: true`: if a playable normal track has the same name, artist and album, and the entry has no file of its own, the entry is deleted like a ghost; if not, it is left alone and reported as a WARN row. A read-only scan on 2026-12-27 found 151 such entries: 140 with an identical track, 2 with a copy only on another album, 9 with no name at all. No Apple documentation covers them; forum evidence is in `plans/2026-12-27-music-dedupe-unresolved-entries.md`.
- **Deletes are recoverable.** Apply mode moves each file to the Trash itself, then
  removes the library entry, so Music shows no prompt. It writes a
  `-deleted.csv` log of id, path and title beside the report.
- **Every delete is validated.** Per track, apply mode confirms the keeper is still in
  the library, deletes, then confirms the entry is gone and the keeper remains. It
  stops at the first failure. The log records the keeper's id, kind and cloud status.
- **Quality is data.** The `quality` block holds `aac_efficiency` (0.7: an AAC at b kbps
  counts as an MP3 at b / 0.7) and `matched_cloud` (a matched AAC always wins, because Apple
  supplies it at 256 kbps from its own master). See
  `plans/2026-12-27-music-dedupe-quality-and-rules.md`.
- **No silent catch-all.** A track no rule matches is UNMATCHED: skipped, then the script asks
  whether to protect it or give it a rank and writes the answer to the table. `-k` prints every kind and cloud status with its rule.
- **The table decides the keeper.** The JS has no rule about AAC or MP3. A
  first-match rule list sets `rank` or `protect`; `tiebreak` orders ties.
  Anything no rule matches is UNMATCHED and never deleted, so a gap in the table
  never deletes.
  Actions in the CSV are KEEP, DELETE and LEAVE.
- **YAML in, JSON to JXA.** JXA has no YAML parser, so the wrapper converts with
  `yq -o=json`.
- **Spot check.** Each run prints `-s` random groups, KEEP first, so a human can
  look them up in Music before using `-f`.
- **Deletes go through Music.app,** not Finder, so the library stays consistent.
  Whether Music moves the audio file to the Trash is untested: try `-f -l 2` first.
- **Evidence for ranking AAC 256 kbps with MP3 320 kbps** is informal; the links
  are in the script header.

### Tests

`tests/remove-music-duplicates.bats` stubs `osascript` for the wrapper and runs
the JS `selftest` mode (no Music.app needed) for ranking, protection, the
table-driven keeper and the spot check. The delete path needs a live library and
is not covered. Run `bats tests/remove-music-duplicates.bats`; set `LIB_DIR` if
`lib` is not at `../lib`.
