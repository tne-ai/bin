# ADR: Music dedupe compares copies by Apple's own rules, and an unknown kind is an error

Status: accepted, 2026-12-27

## Context

`remove-music-duplicates.sh` first kept AAC 256 kbps over MP3 up to 320 kbps with a fixed
floor (`min_bitrate`, `max_bitrate`) on each rule. The floor ignored lower bit rates, and a
catch-all rule silently kept every kind no rule named. Two runs showed the cost: a 256 kbps
matched AAC was deleted against a 384 kbps MP3, and 457 tracks fell into the catch-all.

## Decision

1. **A matched AAC always beats an MP3.** Apple's Music guide says matched songs come at
   iTunes Plus quality (256 kbps DRM-free AAC), from Apple's own master, and matching is by
   audio fingerprint, not by the bit rate of your file. Apple never replaces your local
   file, and uploaded MP3 and AAC keep their original bit rate. Following Apple, the rule is
   `quality.matched_cloud` in the YAML.
2. **Uploaded and other AAC are compared by sound.** AAC needs about 30% fewer bits than MP3, so an
   AAC at b kbps counts as an MP3 at b / `aac_efficiency` (0.7). 256 kbps AAC (366) beats
   320 kbps MP3 and loses to 384 kbps; 192 kbps AAC (274) beats 256 kbps MP3 and loses to
   320 kbps. Rank only orders copies of the same codec.
3. **A purchased AAC is an owned file like any other.** `purchased-aac` ranks with the other AACs. A local `.m4a` is unlocked, so it may be kept or deleted exactly like an `.mp3`. A cloud-only or `.m4p` purchase cannot be kept, so it is left alone, never deleted.
4. **Every kind reaches a rule or an error.** Protect rules carry a `why`: video, Apple-owned
   cloud status, purchased, protected and HLS kinds, lossless, and a blank kind (Music has
   not loaded its file details). The catch-all is gone. A track no rule matches is
   `UNMATCHED`, is skipped and never touched, and the script asks whether to protect it or give it a rank, then writes that rule to the table. It does not exit.
5. `-k` lists every kind and cloud status with the rule that handles it, so a new kind
   shows up as a row to classify.

## Evidence

Apple Music User Guide, "matched and uploaded songs"
(<https://support.apple.com/guide/music/musa3dd5209/mac>); Apple Community threads
(<https://discussions.apple.com/thread/3639876>,
<https://discussions-cn-prz.apple.com/thread/251116383>); MacRumors, "a clear explanation of
iTunes Match" (<https://www.macrumors.com/2011/11/14/a-clear-explanation-of-itunes-match/>).
Cached in the CKO query cache. Only the 256 kbps matched quality is in Apple's own text;
the upload behaviour and the 96 kbps match floor are community reports.

## Consequences

- Fewer deletes of cloud copies that Apple already holds at 256 kbps.
- A better local file (384 kbps MP3) no longer beats a matched AAC. If that ordering is
  unwanted, set `matched_cloud` to an empty value to fall back to the 0.7 comparison.
- A new Music kind is skipped and the script asks what to do with it, so the run is never blocked.
