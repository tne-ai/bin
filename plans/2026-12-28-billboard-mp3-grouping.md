# ADR: Billboard MP3 Grouping and album recovery

Date: 2026-12-28. Status: accepted.

## Context

A Billboard chart snapshot MP3 has Album "Billboard 100 2012", so the album the song came from is
lost, and a playlist built on Album cannot tell a chart from a real album. The chart name belongs in
Grouping, and Album should hold the real album. The files live on a network share; Music imports a
copy of each file into its own media folder.

## Decisions

1. **One re-runnable Python script, no bash wrapper.** It is a `uv run --script` file with its
   dependencies in the header (`mutagen`, `pyyaml`). The folder comes from `MUSIC_ROOT`, the share to
   mount from `MUSIC_SHARE`. A finished file is reported `DONE`, so repeating the run is safe.
2. **`mutagen` writes the tags.** `exiftool` cannot write MP3, and `kid3-cli` ships only inside an
   app cask. Choosing a tool follows r-cto-dev177: tags are a settled area, so the supported library.
3. **Grouping is the `GRP1` frame.** That is what Music writes and reads. `TIT1` is never touched:
   in these rips it holds a ripper stamp. Some players read only `TIT1`; that is accepted.
4. **The ID3v1 tag is kept byte for byte.** `mutagen` rewrites it from the ID3v2 values or deletes it.
   The script reads the last 128 bytes, saves with `v1=0`, and appends them back. A test compares them.
5. **The ID3v2 version stays** (2.3 or 2.4) and text is Latin-1 when it fits, else UTF-16 or UTF-8,
   so old players and `exiftool` read it.
6. **Real album source order:** the library `ORIGINAL` rows, then the iTunes Search API (earliest
   album that is not a single, EP or compilation; a plain edition beats a deluxe one), else
   `UNKNOWN` and the Album is left alone. Every guess is in the CSV for review. Only title and artist
   leave the machine, one call every 3 seconds, cached.
7. **Safety:** dry run by default, `-l` caps a run, old ID3v2 and ID3v1 blocks are saved first, each
   write is read back and rolled back on mismatch, `-R` restores. Nothing is deleted.
8. **Music is refreshed, not re-imported.** Tested on a throwaway track: a tag written to the library
   copy from outside Music did not show until `Music.refresh(track)`, which then updated it. So
   `-m` backs up the library with `mac_music_backup` and refreshes, and already-imported tracks stay
   put. `Music.download` is not available in the scripting interface, so it is not used.
9. **No `lib` code.** One script uses the tool, so it stays in the script until a second caller needs it.
10. **The Grouping text is config, and a real-album file still gets it.** On 2026-12-29 the files of
    "Billboard 100 2023" held a real album and no Grouping (the 84 tags in Music were set inside
    Music only), so the chart-album rule skipped them. Now a file in a folder that matches the chart
    regex gets Grouping even when its Album is real. The text comes from `playlists.grouping` in
    `remove-music-duplicates.yaml` (`{folder}`), so one spelling covers every chart, and `-g` sets it
    for one run (r-cto-dev123 config over code). An existing Grouping that differs is replaced.
