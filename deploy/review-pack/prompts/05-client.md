# Area 05: The Lunaris Client: updates, crash reports and helpers

**Why now:** the first signed release ships when the server goes live, and players install it on their own PCs. A
hole in the update channel means malware on every player's PC.

## What is in this zip

Our modules for the Lunaris Client (OTClient 4.1 "Redemption"): `client_launch` (self-update from a signed feed,
What's New, Repair Files, the launch screen), `client_reports` and `game_lunaris_report` (problem and crash reports),
`client_lunaris_screen`, and `game_lunaris_helpers` (the built-in Helper: auto-heal, haste, and targeting that is
only allowed while the player is at the keyboard, our decision D43). Also the Lua fixes we apply to stock OTClient
modules (`deploy/ltc/fixes/`), our C++ diffs (`deploy/ltc/cxx/`) with wide context (`wide-context/`), the release and
signing-key scripts, the installer (Inno Setup), the website's download plugin, the release feed
(`setup/releases.json`), the login server's report endpoint, our change list (`tracker/PATCHES-client.md`) and plans.

## Reading order

1. `tracker/PATCHES-client.md`
2. `deploy/ltc/client/lunaris_boot.lua`, `modules/client_launch/feed.lua`, `launch.lua`, `repair.lua`, `keys.lua`
3. `deploy/ltc/release-update.ps1`, `new-update-key.ps1`, `backup-update-keys.ps1`, `UPDATE-KEYS.md`
4. `deploy/ltc/cxx/*.diff` and `wide-context/client-cxx.diff`
5. `modules/client_reports/`, `game_lunaris_report/`, `deploy/login-server-overrides/src/api/client_report*.go`
6. `modules/game_lunaris_helpers/`
7. `deploy/ltc/installer/`, `website/plugins/lunaris-client/`, then the rest

## Part A: hunt for

- The update chain: is the signature checked before anything is written or run? Downgrade and rollback attacks,
  feed tampering, mixing up the test and stable keys, path traversal in update file names, half-finished downloads,
  and what happens if the update server itself is hacked.
- Code from the server: can text or data the server sends (news, store, NPC dialogue, HTML widgets) run Lua or
  inject UI in the client?
- Crash and problem reports: what personal data leaves the PC, and upload abuse.
- The Helper: ways to turn it into a bot (getting around the at-the-keyboard check in `presence.lua`), or an unfair
  edge over Standard Client players.
- The C++ diffs: buffer sizes and caps (`c3`), TLS trust (`c2`), DPAPI (`c4`), crash-handler safety (`c6`).
- The installer: install location rights, uninstall leftovers, running as admin when it does not need to.

## Part B: improvements we would like your view on

- Quality-of-life features players love in the best Open Tibia clients, which we can add in Lua.
- Performance (FPS, memory, load times) and smaller, faster updates (delta updates).
- A smoother first start: install, update, log in, play.

## Out of scope here

The game login protocol (zip 04), the Wheel of Destiny and Forge windows (already reviewed).
