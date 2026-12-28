# ADR: Music dedupe groups by exact title and a loose duration tolerance

Status: accepted, 2026-12-27

## Context

`remove-music-duplicates.sh` groups tracks that share a name, artist and album, then keeps
one by the order in `remove-music-duplicates.yaml`. A second test, `duration_tolerance_s`,
requires the lengths to be close. The first value, 2 seconds, was a guess with no data.

Ed Sheeran "The A Team" showed it was too tight. One AAC and one MP3 on the same album
differed by 1.2 s, and another same-album pair by 2.0 s, so the 2 s limit was either
marginal or already failing.

## Decision

1. The group key stays the exact name, artist and album. A live cut, radio edit or remaster
   normally has a different title or album, so it never joins a group.
2. The duration test is only a safety net for one title appearing twice on one album, such
   as "Intro", "Interlude", "Untitled", or classical and spoken-word tracks. Those differ by
   far more than a few seconds, so the limit is 10 s. One song encoded twice differs by
   seconds, which 10 s covers.
3. The value and its reason live in the YAML and in the script header, not only here
   (r-cto-dev123-config-over-code).

## Consequences

- Same-album copies up to 10 s apart are now duplicates and the lower-ranked copy is deleted.
- Copies of one song on different albums, such as chart compilations, are still left alone.
  Merging them needs an opt-in cross-album mode, which is not built.
- Lower the value if different takes under one title are ever merged by mistake.
