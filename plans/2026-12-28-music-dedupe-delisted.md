# Music dedupe: entries Apple no longer lists

Status: accepted and built 2026-12-28 (`delete_if_covered` on the `delisted` rule).

## Problem

651 tracks have the cloud status "no longer available". Apple retired the catalog entry the library
points at, so the track is greyed out and plays nothing. The album is often still on sale: U2's
"The Joshua Tree" was matched as "Joshua Tree" and the user's copy now plays from another entry.
These were protected by the `apple-owned` rule, so they stayed.

A scan on 2026-12-28 found: 567 with no other copy anywhere (for example the John Wick soundtracks),
84 with another copy of the song (9 on the same album, 10 on an album that differs only by a leading
"The", 65 on another album).

## Decision

1. A new `delisted` rule (before `apple-owned`) marks the entry `delete_if_covered`.
2. It is deleted when another copy of the same song plays and is on the same album, a leading "The"
   ignored. A copy plays when it has an unlocked file on disk, or a cloud status in
   `keeper.dead_cover_cloud` (matched, uploaded, purchased, subscription). A greyed-out copy, a dead
   copy and an unresolved entry do not count. A subscription copy counts because the dead entry plays
   nothing, so it only has to be replaced by something that plays now.
3. A copy only on another album is a WARN row that names it. The album may be a different release, so
   the script does not choose.
4. No other copy is a GONE row. Nothing is deleted: the track is already unplayable, but its title is
   the only record of what the user owned.
5. An entry with a file of its own is never deleted.

## Alternatives

- Delete all 651: loses 567 titles the user may want to re-add. Rejected; the GONE rows are the list.
- Match any album: wrong when a live or remastered release is a different recording. Rejected.
- Delete the GONE entries behind an opt-in `-u`: not built; it needs its own decision.

## Result

Live dry run on 2026-12-28: 642 entries reach the rule (9 are video, protected): 14 DELETE, 64 WARN,
564 GONE. Nothing deleted.
