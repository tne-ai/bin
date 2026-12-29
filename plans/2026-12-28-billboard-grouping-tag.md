# Billboard charts from the Grouping tag

Date: 2026-12-28. Status: accepted.

## Context

`apple-music-billboard-playlists.sh` found a chart snapshot only by its album name ("Billboard 100
2015-04-03"). Songs imported from a chart already carry their real album (Espresso on "Short n'
Sweet"), so they never matched. The library already marks such tracks in the Grouping tag ("Billboard
Hot 100 2023" on a track of "SOS"), and smart playlists built on that tag were the only way to list them.

## Decision

A track is a chart snapshot when its album matches `playlists.album_re` or its Grouping matches it. A
track found through Grouping has a real album, so it joins the originals and is its own atomic track.
The year, the playlist name and the collision handling are unchanged. `playlists.grouping_tag` (default
true) switches it off.

## Alternatives

- Rewrite the album to the chart name. Rejected: the real album is lost.
- Use Comments. Rejected: people keep notes there, and Grouping is the field for this.
- A smart playlist on Grouping. Rejected: it is not a plain playlist and it does not share atomic
  tracks with the others.

## Consequences

- The tag lives in the file (ID3v2 `TIT1`, or `©grp` in an M4A), so the files stay the source of truth.
- Music does not reliably notice tag edits to a file it already holds; re-import the fixed file.
- A tagged track points at itself in the CSV (`snapshot_id` equals `atomic_id`). Any later step that
  deletes snapshot copies must never delete a row whose two ids are equal.
