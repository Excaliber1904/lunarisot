# Prompt for the Duelling Arenas chat

Written 2026-10-01 at the end of chat 5 for the owner to paste into a new chat (owner: "we will leave duelling arenas
for a separate chat"). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat has one job: make the **Duelling Arenas**
work in full, as real Tibia had them. Work like the previous chats: read `deploy/LAUNCH-PLAN.md` first (row "Duelling
Arenas working in full", decisions D2 and D13, the Blocked table), then `deploy/PATCHES.md`. At every 🛑 ask me with
AskUserQuestion, recommended option first, in plain words. One commit per change, every change tested with bots,
quality over speed. Show me the design before you build.

**What we have.** The four arena supervisors already have their full CipSoft dialogue (N3): Brutus (Ankrahmun),
Shadowpunch (Edron), Brom (Kazordoon) and Roughington (Rathleton); nothing happens yet when a player asks for a fight.
Victor stands at the real Thais arena spot (32255,32216,8) but is scripted as a potion seller (check TibiaWiki: the
fifth arena's supervisor). Brutus' farewell ends in a stray `}}` (`brutus.lua`, fix it). OTServBR also ships its own
lever arena in Thais (`scripts/actions/arena_pvp/arena_2x2.lua`, `arena_10x10.lua`), which is not real Tibia.

**What real Tibia did** (TibiaWiki "Duelling Arena", the supervisors' /Transcripts, Updates/10.90; arenas from
December 2015, disabled March 2022, removed February 2023; premium only): Last Man Standing (the initiator sets the fee
and the number of players) and Team Deathmatch (team sizes, the initiator names the members; 2 players = a duel);
players gather in an anteroom and the fight is cancelled if not everyone arrives; the stake leaves the bank when the
fight starts; the winner or every member of the winning team (dead ones too, rounded down) shares the pot; when time
runs out the stakes are lost; a cooldown after a fight; every kill is justified, no death penalty, no frag; spectators
watch through a glass roof. Exact time limits and the fee cap were never published: decide them with me.

**The key fact from the research (2026-10-01).** On our Optional PvP world the engine allows player attacks only when
both players stand on PvP-zone tiles (`server/src` combat.cpp ~439-449); kills there are justified with no loss and no
skull (player.cpp `onKilledPlayer`, creature.cpp ~519). The PvP-zone flag comes only from the map file (`iomap.cpp`
~166-172): Lua cannot set tile flags and the Zone API has no PvP setting. A scan found 7,643 PvP-zone tiles (the Thais
block 32239-32271 / 32166-32196 on floors 9, 11, 12, 13, and an unused area 30872-30960 / 32513-32597 floor 8) and
**none within 25 squares of the four supervisors**. So the real arenas need either my exception to our "no .otbm edits"
rule for a flags-only change, or a small engine change that lets Lua mark the arena squares as PvP zones (C++ is
allowed where truly necessary since 2026-10-04, D65). 🛑: explain both plainly, how each is done safely (the map: a
backup and a check that nothing else changed; the engine: one small diff, a test and the soak test), and the other
alternatives, e.g. using existing PvP-zone rooms. On the Lua side `data/events/scripts/creature.lua`
refuses PvP while secure mode is on and hits on party members: both need an arena exception; a death hook must move a
loser out at full health.

**Competitors for ideas** (own design, never copy): RubinOT's Prestige Arena (ranked 1v1 queue from the temples, gold
fee, season rewards, the loser's round restarts at full health, spectators through an orb; wiki.rubinot.com/en/
prestige-arena), Gunzodus' guild "Private War" arenas (5v5 and up, 30 or 60 minutes), Aurera's `!arenawar`.

Deliverables:
1. Check the map around each supervisor (rooms, anterooms, roofs; `tools/mapaudit` BOX/NEAR modes) and what
   Canary/OTServBR already has (zones, scripts, storages).
2. A design (fight setup through the NPC dialogue that exists, modes, team sizes, anteroom and start checks, time
   limits, bank stakes and payouts, cooldowns, spectators, logs for GMs, what happens on logout/disconnect/server save),
   with the map question as a 🛑 first.
3. Build it with bot tests (several test bots fighting, stakes paid out exactly, no loss on death, nothing outside the
   arena changes), the GM handbook (`deploy/GM-HANDBOOK.md`) and the website/`!serverinfo` texts.
4. Tracker rows, PATCHES rows, memory, and a short plain summary (done, tested, blocked, my decisions still waiting).

Hard rules (as always): engine C++ only where truly necessary, the safe way (D65: one small diff made with
`make-fix.ps1`, a PATCHES row, a test and the soak test; protocol 15.11 and the Standard Client unchanged); no 15.13+
packets; no .otbm edits unless I approve the exception above. Datapack
changes in both `server/` and `deploy/server-overrides/` (`tools\copy-to-overrides.ps1`) with a PATCHES.md row; config
values only via `deploy/config-settings.lua` + `deploy\apply-config.ps1`. 🛑 before downloading anything. Use the test
accounts in `setup/` (never print passwords); bot tests one per `run.ps1` call; never pipe or redirect `run.ps1`
(Start-Process with output files); pick our canary.exe by path. Commit with `git commit -F` and a BOM-less UTF-8
message file, staging only your own files. In-game texts: headings, blank lines, at most 30 letters a line, plain words.
Anything not fixed on the spot goes into the tracker as a finding.
