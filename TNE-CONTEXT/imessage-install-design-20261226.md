# Design: standard iMessage host service (imsg) and its r- rule, 2026-12-26

## Goal

Make iMessage read, watch and send work on a fleet Mac with one standard, repeatable install, and no server,
password or SIP change. Research: imessage-integration-research-20261226.md.

## Decision (proposed, needs approval)

1. New adapter skill `s-msg-imessage-imsg` behind the existing port `s-msg-imessage` (ports/adapters: port named by
   intent, adapter by the system it adapts). Capabilities: msg.send, msg.read, msg.watch (new).
2. Port order becomes: msg.send [imsg, applescript, bluebubbles]; msg.read [imsg, bluebubbles];
   msg.watch [imsg]. `default: imsg`. BlueBubbles stays as an optional adapter (needs a server and password; only
   worth it for tapbacks/typing or a Mac we cannot sign in to locally).
3. New rule `r-cio-install96-imsg-host-service` (R2, cio). Numbering: install90-95 are taken, 96 is free.
   Why a rule and not a script: it governs how any host installs, grants and runs the service, and every
   future Mac host must follow it. Install steps live in a script it points to (r-cai-arch167, r-cio-install92).

## Install design (what the rule says)

| Step            | Rule                                                                                                                                                                                     | Source of the rule                                 |
| --------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------- |
| Install         | `brew install steipete/tap/imsg`; pin a version in `.tool-versions`/brew bundle; no download link                                                                                        | r-cio99-install-source-priority                    |
| Host            | a Mac, macOS 14+, signed in to iMessage, kept awake; one named host in the host registry                                                                                                 | r-cio-host-mac90-ethos                             |
| Permissions     | Full Disk Access (read chat.db) and Automation > Messages (send), granted to the parent process that launches imsg; Contacts optional                                                    | imsg docs/permissions                              |
| Run mode        | foreground child of the signed-in session (`imsg rpc` over stdio under the engine worker), not a no-TTY LaunchAgent; TCC grants attach to the parent process and silently fail otherwise | r-cio-install94 (same failure class)               |
| Secrets         | none. imsg has no password or token. The port holds no auth. Nothing goes in 1Password for it                                                                                            | r-cio-install95                                    |
| SIP             | stays on. The advanced IMCore helper path is forbidden; only read, watch, send, react                                                                                                    | r-cai-arch112 security tier                        |
| Send safety     | never auto-retry a send. Treat -32001 as "may have delivered" and use client dedup; retry only when `retry_safe` is true                                                                 | imsg rpc docs                                      |
| Watch state     | store the highest processed rowid per host; discard it if chat.db is replaced                                                                                                            | imsg watch docs                                    |
| Verify (doctor) | `imsg --version`; `imsg chats --limit 1 --json` (proves FDA); a dry `imsg rpc` initialize and status; Automation checked by a no-op AppleScript probe, never by sending a real message   | p-cio-host-mac2-doctor                             |
| Fail loud       | missing FDA or Automation returns a typed error naming the gate (`-32002`), never an empty list                                                                                          | s-msg-imessage: read must fail, not return nothing |

## Files to create or change in tne-plugins (one PR each concern, via p-cto-dev2-edit-and-pr PLUGIN_MODE=yes)

- NEW `plugins/tne/skills/r-cio-install96-imsg-host-service/SKILL.md` (+ fixtures for the leaf test ratchet)
- NEW `plugins/tne/skills/s-msg-imessage-imsg/SKILL.md` (adapter: endpoints = imsg rpc methods; auth none)
- EDIT `s-msg-imessage/SKILL.md` (adapters, default, order, msg.watch)
- NEW script `plugins/tne/scripts/cio-install-imsg.sh` (idempotent: brew, version check, permission probe; flags -h -d -v -n -f)
- EDIT host doctor `p-cio-host-mac2-doctor` to add the Verify row
- bin repo: add imsg to the Mac brew list in install-tne.sh / install-ai.sh (r-bin-config-sync) in a separate bin PR

## Open questions

- Which Mac is the iMessage host, and is it always on and signed in?
- Does imsg run correctly on macOS 26 (Tahoe) here? Verify on the real host before making it the default.
- Is `msg.watch` a new capability in the port schema, or modelled as a stream on msg.read?
- Rotate the old BlueBubbles fixture password if it was ever real (separate, pending your answer).
