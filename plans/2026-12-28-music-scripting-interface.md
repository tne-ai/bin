# How the scripts talk to Apple Music: JXA through osascript

Status: accepted 2026-12-28. Found while running the Billboard script live for the first time.

## Problem

The Music scripts must read the local library, make playlists and delete tracks. We need one way to do
that, and a record of what Music does and does not accept, because the first live run failed on a call
that every test had passed.

## Decision

1. Drive Music through its scripting interface (Apple events) with **JXA**, JavaScript for Automation,
   run by `osascript -l JavaScript`. JXA is part of macOS (the Open Scripting Architecture, since OS X
   10.10), so there is nothing to install.
2. Keep the Music calls in one JXA file per script, with the rules in YAML (r-cto-dev123), the shell wrapper
   thin, and the logic covered by a JXA `selftest`.
3. Try any new Music call on a throwaway object first, delete it, and pin the working call in a test.

## Alternatives

| Way in                                                 | Why not (now)                                                                                                            |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------ |
| AppleScript                                            | Same interface and the most online examples, but verbose and slow in big loops. Fine to copy a call from.                |
| Swift or Objective-C (ScriptingBridge)                 | Typed and fast, but needs compiling and a build step for a script folder.                                                |
| Python (`py-applescript`; `appscript` is unmaintained) | Good for logic, tests and the LLM calls, but one more dependency. The fallback below.                                    |
| Shortcuts app                                          | Too coarse for 35,000-track logic.                                                                                       |
| Library XML export or the `.musiclibrary` package      | Read-only and the format is undocumented.                                                                                |
| MusicKit and the Apple Music API                       | Streaming catalog and cloud library only: no local files, no local playlists, no deleting a duplicate. Separate sign-up. |

## Findings from live runs

- `Music.userPlaylists.push(Music.UserPlaylist({...}))` fails with `Can't convert types` (-1700). Use
  `Music.make({new: 'playlist', withProperties: {name}})`. The stubbed bats tests could not see this.
- `lib.tracks.byId(x)` takes the track's `id()`, not `databaseID()` (`Can't get object`).
  `Music.duplicate(track, {to: playlist})` adds a track to a playlist.
- bats stubs `osascript`, so tests prove the wrapper and the selftest proves the logic; neither calls Music.
- Read properties in bulk: one read for all tracks is much faster than one call per track.
- Run with `</dev/null`.

## Consequences

- No install step, and one language for the logic and the Music calls.
- JXA has few examples and differs from plain JavaScript, so a wrong guess shows up only on a live run. The
  throwaway-object rule is how we keep that cheap.
- If this keeps costing time, move the rules, the album matching and the LLM calls to Python (tested with
  pytest, `ai_ask` for the model) and keep a thin JXA or AppleScript layer for the Music calls only.
  That is a separate decision.
