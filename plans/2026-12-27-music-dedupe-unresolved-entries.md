# ADR: Unresolved Music entries are deleted when a normal copy exists, and warned about when not

Status: accepted 2026-12-27, built 2026-12-28 (`delete_if_identical` on the `unresolved` rule).

## Context

Music holds entries with no kind, no duration and no bit rate. The Time column shows
"Continuous" for them, and most have no name, artist or album in the scripting data either.

Correction 2026-12-28: this describes two different kinds of entry. 108 of the blank-kind entries
are Apple Music catalog songs (cloud status `subscription`) that are already downloaded as a
`.movpkg` stream package (about 29 MB each, with `boot.xml`, `root.xml` and a `Data` folder). The
scripting interface reports no kind or length for a stream, which is why the Time column shows
"Continuous". They are not "not loaded", have no other copy, and the dry run of 2026-12-28 marks
none of them DELETE. The rest (about 150) are old `matched` and `uploaded` entries, the ones this
ADR deletes when an identical normal track exists. Music's scripting interface rejects `download`
(Message not understood); only the Download button in the app downloads.
`remove-music-duplicates.yaml` protects them (rule `unresolved`, `kind: "^$"`) because the
script cannot rank what it cannot read, so they stay in the library as duplicates.

A read-only scan of the 35,253-track library on 2026-12-27 found 151 blank-kind entries
(131 matched, 20 uploaded):

- 140 have a normal track with the same name, artist and album: real duplicates.
- 2 have a copy only on a different album ("good 4 u", "Lover"): possibly another release.
- 9 have no name, artist or album and no copy anywhere: nothing to compare with.

## Evidence

No Apple documentation describes these entries. Apple Community threads describe the same
symptoms: the Time column showing "Continuous" for Matched songs with no information, and
deleted items returning as blank or "undefined" entries after a sync. One reply suggests
leftover cached library data and an iCloud Music Library off and rebuild. These are forum
reports, not Apple guidance, so the cause is likely but not proven. Searches cached
2026-12-27 (query cache, `p-cko7-search`):

- <https://origin-discussions2-us-dr-prz.apple.com/thread/254731663>
- <https://discussions.apple.com/thread/255183402>
- <https://discussions.apple.com/thread/256236956>
- <https://discussions-cn-prz.apple.com/thread/256188958>

## Decision

1. An unresolved entry with an identical normal track (same normalised name, artist and
   album) is a duplicate. It ranks last, can never be the keeper, and is deleted like a
   ghost entry.
2. An unresolved entry with no identical normal track is never deleted. The script prints a
   warning that names it (id, cloud status, and name and album if known) and counts it in
   the summary.
3. A copy on a different album does not count as identical, so it gets the warning.
4. The rule and its reason live in the YAML and the script header, not only here
   (r-cto-dev123-config-over-code).

## Consequences

- The 140 same-album entries would be deleted. The 11 others stay and are reported each run.
- The identical track must be playable (not greyed out, enabled) and the entry must have no
  file of its own, or it is warned about instead of deleted. An entry with no name is warned about.
- Deleting an entry whose details Music has not loaded is the risk. The existing keeper
  checks apply: the keeper must be in the library before and after each delete, and a
  backup comes first.
- Needs a test, a dry run, and a spot check of a few entries in Music before the first `-f`.
