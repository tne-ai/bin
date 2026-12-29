# iMessage integration options (p-cko1 -> p-cko5, standard, 2026-12-26)

Local check: BlueBubbles not installed on this Mac (no app, cask, process, port 1234).
Caveat: official docs.bluebubbles.app not retrieved; SIP claim for BlueBubbles only from imessage-rs README (third-party reimplementation).

| Option                             | Needs signed-in Mac                  | Send/recv                                                                          | Notes                                                               |
| ---------------------------------- | ------------------------------------ | ---------------------------------------------------------------------------------- | ------------------------------------------------------------------- |
| BlueBubbles Server                 | Yes, always on                       | REST + webhooks; tapback/typing need Private API (injected by server since v1.8.0) | password-auth REST; SIP possibly off for Private API (unconfirmed)  |
| AppleScript Messages.app           | Yes                                  | send only; Automation permission                                                   | no private APIs                                                     |
| chat.db read                       | Yes                                  | read only; Full Disk Access; WAL lag                                               | pair with AppleScript send                                          |
| imsg CLIs (openclaw/steipete imsg) | Yes (macOS 14+)                      | read/watch/send, JSON-RPC for agents                                               | Tahoe blocks direct IMCore; normal send ok; imsg-plus adds tapbacks |
| gnufood/imsg (Bluetooth MAP)       | No Mac, paired iPhone                | read/send                                                                          | status unconfirmed                                                  |
| Apple Messages for Business        | No                                   | two-way, iOS only                                                                  | Apple registration + approved provider; not for bulk                |
| Twilio SMS/RCS                     | No                                   | SMS/RCS, not iMessage                                                              | RCS needs verified sender; AMB on Twilio is private beta            |
| mautrix-imessage / Beeper          | Yes (Mac, SIP-off mode unmaintained) | bridge to Matrix                                                                   | self-host with bbctl                                                |

Sources: hermes-agent.nousresearch.com/docs/user-guide/messaging/bluebubbles ; github.com/BlueBubblesApp/bluebubbles-server/releases/tag/v1.8.0 ;
docs.rs/crate/imessage-rs/0.1.0/source/README.md ; github.com/openclaw/imsg ; github.com/steipete/imsg ; github.com/eiiot/imsg-plus ;
docs.mau.fi/bridges/go/imessage/ ; twilio.com/en-us/messaging/channels/apple-messages-for-business ; twilio.com/en-us/blog/insights/rcs-vs-imessage ;
fatbobman.com/en/posts/deep-dive-into-imessage/

## How the imsg CLI works (openclaw/imsg, MIT, Swift, macOS 14+)

Install: `brew install steipete/tap/imsg`. Signed builds on GitHub Releases. Linux build is read-only on a copied chat.db.

- Receive: opens `~/Library/Messages/chat.db` read-only (needs Full Disk Access for the terminal/parent process).
  `imsg watch` follows db + WAL filesystem events, polls as fallback. Each new message emitted once; edits and
  unsends are separate events (`type: edited|unsent`). Resume with `--since-rowid` (exclusive). Cursors are per
  chat.db generation. Bounded queue of 256 per stream.
- Send: `imsg send` uses Messages.app AppleScript in a bounded `/usr/bin/osascript` child (killable). Needs
  Automation > Messages. `--to` takes E.164, iMessage email or contact name (Contacts permission). Reuses an
  existing direct-chat GUID when found. A send error has an uncertain outcome and is never retried. SMS needs
  Text Message Forwarding; cannot pick one of several numbers on one Apple ID.
- Agent API: `imsg rpc` is JSON-RPC 2.0 over stdio, no port/daemon. Fail-closed: unknown keys and wrong types
  rejected. `-32001` = may have completed or in flight, `-32004` = mutation lane blocked, `-32002` = db
  unavailable (retryable); error `data` carries `retry_safe`.
- Advanced (read receipts, typing, rich sends, edits, polls) uses an injected helper and needs SIP disabled; may be
  blocked on current macOS. Basic read/watch/send/react do not.
- Forks: eiiot/imsg-plus (tapbacks, typing), digimata/imsg (read-only, GPL-3.0), gnufood/imsg (Bluetooth MAP, no Mac).
  Sources: github.com/openclaw/imsg README and docs/{rpc,send,watch}.md (read 2026-12-26).

## Fleet fit

`s-msg-imessage` port today: default `bluebubbles`; `msg.send` order [bluebubbles, applescript]; `msg.read`
[bluebubbles] only (applescript cannot read). BlueBubbles is not installed on this Mac, so today read has no
working adapter here. An `imsg` adapter gives read, watch and send with no server and no password.
