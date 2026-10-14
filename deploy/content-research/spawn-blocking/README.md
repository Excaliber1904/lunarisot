# Spawn blocking: TibiaWiki's data (a snapshot, read 2026-10-14)

The research behind the respawn list (playtest chat C, part C3, owner D106: "Real Tibia's blocking"). Read through
TibiaWiki's MediaWiki API (`tibia.fandom.com/api.php`, free); nothing here is edited by hand.
`tools/spawn-blocking/make.php` reads both files and writes
`data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua`.

- `tibiawiki-spawn-types.csv`: of TibiaWiki's 2,845 creature pages, the 1,712 whose infobox gives a spawn type
  (`spawntype`: Regular, Unblockable, Raid, Event, Triggered, Unique, or several) or marks a boss (`isboss`). Each row
  keeps the page's revision id and time, so a later read can be compared.
- `tibiawiki-updates-10.70-non-blockable.txt`: the 109 creatures in "Updates/10.70", section "Non-Blockable
  Creatures" (revision 1208893): "The following monsters can no longer have their spawn blocked".

The rule they feed (TibiaWiki "Spawn", revision 742540): creatures respawn only when players are at least 7 squares
away or 2 squares off screen; "Respawn": a player's presence blocks a respawn, except for creatures that cannot be
blocked. The client shows 15 x 11 squares around the player (7 to each side across, 5 up and down), so 2 squares off
that screen is 9 squares across or 7 up or down: a respawn waits while a player is within 8 squares across and 6 up
or down on its floor. That distance is in the engine (`deploy/canary/fixes/l02-respawn-waits-for-players.diff`).

Creatures the release holds (`deploy/release/release-list.json`, "held"; today the Hall of Phases' four, D100) are
left out of the list until the hold is lifted; then make the list again (`make.php --check` fails until you do).

To refresh: read the same fields again, write the files the same way, run `make.php`, and compare its counts (its
output and the list's header) before you commit.
