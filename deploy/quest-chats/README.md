# Quest and Content Chats: the Board

Written 2026-10-04 by the quest research chat. This folder holds **one ready prompt per chat** for the quests and custom
content plan (`deploy/QUESTS-AND-CONTENT-PLAN.md`): the order to run them in, which ones can run side by side and which
must run alone, the effort to pick, and how many fit in a day. The quest-by-quest truth lives in
`deploy/quests/QUEST-REGISTER.md`; progress lives in `deploy/LAUNCH-PLAN.md` ("Quests and custom content").

**How to start a chat:** open the prompt file, copy the text block under "To start the chat, paste this" into a new
chat, pick the model and effort its header names, and stay for its first questions (a few minutes). Each chat marks its
row below as done when it finishes.

Effort rule (owner, 2026-10-04): **extra** for plan-driven work (the design or the batch is already written), **max**
for open research, creative design, map work with unknowns, or C++ decisions. Switching up mid-chat for one risky step
is fine.

---

## 1. The Full Picture

### Chats already running or planned elsewhere in the project

| Chat | Prompt | State (2026-10-04) | Uses the local server | What it means for this board |
|---|---|---|---|---|
| Client launch chat | `deploy/CLIENT-LAUNCH-CHAT-PROMPT.md` | Busy (updater, options, installer, logins, game key) | Yes (suites) | Owns `run.ps1`, `setup/`, the client; Q0 agrees the second test server with it |
| Game content chat | `deploy/GAME-CONTENT-CHAT-PROMPT.md` | Ravenous Madness built (not yet committed), then Isle of Destiny, Goblin Merchant, Venore Daily Tasks, The Curse Spreads, the playtest guide | Yes (bot tests) | Its five quests are in no batch; P0-A1 waits for its Isle of Destiny build; P2-C1/C2 wait for Ravenous Madness |
| VPS deploy chat | `deploy/VPS-DEPLOY-CHAT-PROMPT.md` | Planned for the week of 18-24 Oct | Little (bundles) | Must carry `world/custom/` and new client assets (Q0 and R1 tell it) |
| Duelling Arenas chat | `deploy/ARENA-CHAT-PROMPT.md` | Waiting (needed a map exception) | Yes | D-QC3 gives it a path (PvP squares in a small custom map file) |
| Engine chat (D42 resting areas, D45, status-port record) | not written yet | Later | Yes (engine build) | Our title diff (D-QC10) can ride along |
| Website and marketing chats | as needed | - | No | W1 coordinates with them |

### This board's chats

| # | Chat | Prompt | Track | Effort | Uses the server | Est. work |
|---|---|---|---|---|---|---|
| Q0 | Quest foundation: quest-audit tool, quest test runner, second test server, map editor + custom-map switch, the "works as in the real game" wording | [Q0-FOUNDATION.md](Q0-FOUNDATION.md) | both | extra (max for the second server) | some | 10-14 h |
| C1 | Design "The Almanac of the Dark Orders" | [C1-ALMANAC-DESIGN.md](C1-ALMANAC-DESIGN.md) | B | max | no (desk) | 6-10 h |
| C2 | Map the Almanac's crypt (first custom map file) + screenshots | [C2-ALMANAC-MAP.md](C2-ALMANAC-MAP.md) | B | max | little | 8-12 h |
| C3 | Build and test the Almanac | [C3-ALMANAC-BUILD.md](C3-ALMANAC-BUILD.md) | B | extra | heavy | 25-35 h |
| S1 | The boss sprite pipeline (D-QC27) and Antirra Grayhound's look, research first (real bosses, other servers, the client's formats, the tools) | [S1-BOSS-SPRITES.md](S1-BOSS-SPRITES.md) | B | max | little | 12-20 h |
| S1b | Antirra Grayhound's sprite: S1's phase 3 in a new chat (PixelLab), from the drafts to her card | [S1B-ANTIRRA-SPRITE.md](S1B-ANTIRRA-SPRITE.md) | B | extra | little | 6-10 h |
| S1d | Antirra Grayhound's sprite to CipSoft's quality: a measured study of real bosses, routes tried on one frame (drawn in the projection instead of sheared, a pixel-art clean-up, PixelLab's tools, hand finishing), the enhanced frames, two art reviews (the owner, 2026-10-07: her outline looks more pixelated than the game's own sprites) | [S1D-ANTIRRA-QUALITY.md](S1D-ANTIRRA-QUALITY.md) | B | max | little (her install with S1c) | 8-14 h |
| S1c | Antirra Grayhound into the game: the owner's review of her sprite, both clients offline with the final set, then S1b's prepared step 3 and the Standard Client login check (the install went to S1d: D-S1.14; the check to S1e) | [S1C-ANTIRRA-INTO-GAME.md](S1C-ANTIRRA-INTO-GAME.md) | B | extra (max for the login check) | heavy | 3-5 h |
| S1e | The Standard Client login check (D-S1.3: an outdated Standard Client is told to download the new one; the Lunaris Client is never refused): the owner's one-minute login capture first, then the check in the login server (the Critical class); after S1d's install, S1's finish: the staged boss shot, W1's handover, S1's closing records (not to start since 2026-10-14: D102, D104) | [S1E-STANDARD-CLIENT-CHECK.md](S1E-STANDARD-CLIENT-CHECK.md) | B | max (extra for part B) | little (the login server on 8088; server 1 in part B) | 4-7 h |
| C4 | Build and test the Phase Regalia: 26 moon pieces (helmet, armor and legs per vocation, and every vocation's weapon types), their perks, and the drop, Antirra's rarest reward (plan `deploy/quests/phase-regalia.md`, approved, D84) | [C4-PHASE-REGALIA.md](C4-PHASE-REGALIA.md) | B | extra | medium | 20-30 h |
| S2 | The Phase Regalia's 26 animated pictures in both clients and the server's item data (placeholders first, for C4; armor before weapons) | [S2-PHASE-REGALIA-ART.md](S2-PHASE-REGALIA-ART.md) | B | max | little | 30-40 h |
| C5 | The Almanac on real Tibia creatures and a real boss for the launch (D100: seldom-used real monsters and boss, loot fit for its levels; the owner picks from a shortlist with pictures); the Phase Regalia stays paused (D93). **Not started: the owner's D102 (2026-10-14) scratched the Almanac** | [C5-ALMANAC-REAL-CREATURES.md](C5-ALMANAC-REAL-CREATURES.md) | B | extra | medium | 14-22 h |
| Lanes | The two quest lanes: one reusable kickoff per lane, each chat takes its lane's next batch | [LANES.md](LANES.md) | A | per batch | heavy | (the batches) |
| P0-* | 18 real-quest batches before the beta | [batches/](batches/) | A | extra or max (per batch) | heavy | 184 h total |
| P1-* | 16 real-quest batches before the launch | [batches/](batches/) | A | extra or max | heavy | 209 h total |
| M1 | Missing real areas (Norcferatu, Book World from Crystal's map) + 13 unspawned creature types | [M1-REAL-AREAS.md](M1-REAL-AREAS.md) | A | max | medium | 12-18 h |
| P0-E2 | Finish what P0-E left: deep research (Omruc's treasure-room exit, Dipthrah's levers and doors, the instruments, In Service of Yalahar's unsourced lines and Mr. West's rule), findings (26)-(31) where their batch has not started, and the engine bugs (titles at login, removeReward, the clock, the level 8/9 quirk) | [P0-E2-OPEN-FINDINGS.md](P0-E2-OPEN-FINDINGS.md) | A | max | heavy (both servers for the engine install) | 14-22 h |
| N1 | Two conversation traps in the NPC library (a refused greeting still starts the talk; a keyword's yes/no question stays open past the quest's own question), for the 49 upstream NPCs P0-C1 found, and a stray Yaman | [N1-NPC-TALK-FIXES.md](N1-NPC-TALK-FIXES.md) | A | extra | heavy (the full N3 regression) | 6-10 h |
| X1 | Two hunt extensions (150-400) | [X1-HUNT-EXTENSIONS.md](X1-HUNT-EXTENSIONS.md) | B | max | medium | 12-20 h |
| W1 | Website: LunarisOT Exclusive + Real Tibia Quests pages (stage A teaser, stage B full) | [W1-WEBSITE-PAGES.md](W1-WEBSITE-PAGES.md) | both | extra | no (website) | 3-4 h + 6-8 h |
| R1 | Beta readiness (regression, audit, Cyclopedia map export, testers' guide); again before the freeze | [R1-BETA-READINESS.md](R1-BETA-READINESS.md) | both | extra | heavy, **alone** | 6-10 h |
| T1 | Daily quest triage during the beta | [T1-BETA-TRIAGE.md](T1-BETA-TRIAGE.md) | both | extra | little | 1-3 h a day |
| P2-*, P3-* | 24 batches after the launch (drafts) | [batches/](batches/) | A | per batch | heavy | 405 h total |

Shared rules for every quest chat: [BATCH-RULES.md](BATCH-RULES.md).

---

## 2. Recommended Order

Each wave starts when the one before it has done what the next needs. Chats in the same wave run **side by side** unless
marked **alone**.

| Wave | When (target) | Chats | Why this order |
|---|---|---|---|
| 0 | Now | **Owner:** the D-QC decisions (plan section 13), or let each chat ask its own | The chats need the map rule (D-QC3), the editor download (D-QC4), the story (D-QC9), the wording (D-QC16) |
| 1 | Mon 5 - Wed 7 Oct | **Q0** and **C1**, side by side (beside the game content and client launch chats) | Q0 builds what every other chat needs; C1 is desk work and takes the longest to approve |
| 2 | Thu 8 Oct | **P0-E alone** among the quest chats (the bug sweep touches every Quest Log catalog); **C2** beside it (desk) | P0-E fixes the creatures and Quest Log states the later batches would trip on |
| 3 | Fri 9 - Mon 12 Oct | **Two quest lanes:** P0-A2, P0-C1, P0-D, P0-G (lane 1) and P0-B, P0-C2, P0-F (lane 2), started from [LANES.md](LANES.md)'s two kickoffs; **C3** starts when C2 is done; **S1** (the boss sprites) beside C3 | The P0 critical path: new players, the Monk path, djinns, travel, Kilmaresh, Roshamuul |
| 4 | Tue 13 - Sat 17 Oct | Two lanes: P0-A1 (after the Isle of Destiny build), P0-H1, P0-H2, P0-J1, P0-J2, P0-K, P0-L1, P0-L2, P0-M, P0-N; **C3** continues; **M1** beside them; **C4** (the Phase Regalia, its plan approved 2026-10-06) beside C3; **S2** once S1's phase 2 is done | The P0 endgame verifies; the moon set's perks, drop and tests need no art (stand-in ids), its items wait for S2's placeholders |
| 5 | 18 Oct - 1 Nov | Two lanes: P1-A1, P1-A2, P1-B1, P1-C, then P1-B2, P1-D, P1-E, P1-F1; **X1**; **W1 stage A** by Sat 31 Oct; the VPS deploy chat that week | Hall of Fame classics first, then the addon quests; the teaser for the announcement on Tue 3 Nov |
| 6 | 2 - 8 Nov | Two lanes: P1-F2, P1-F3, P1-F4, P1-G1, P1-G2; buffer for anything that slipped | Mid-level classics |
| 7 | Mon 9 - Fri 13 Nov | **R1 alone** (Mon-Wed), then P1-H, P1-I, P1-J; **W1 stage B** by Fri 13 | Beta readiness; the full pages |
| Beta | 14 - 30 Nov | **T1** every day; what is left of P0 and P1; tuning the Almanac and the extensions from tester data | Testers find what bots can't |
| Pre-launch | 30 Nov - 10 Dec | **R1 again** (30 Nov - 3 Dec); fixes only after the stress test opens (4 Dec); freeze Thu 10 Dec | |
| After launch | Dec onwards | P1 leftovers, then P2 and P3 batches weekly; one exclusive piece a month ("The Silent Totem" in January: its prompts get written then) | Plan section 5.4 |

**This calendar is the best case** (two quest lanes every day from 9 Oct, each finishing about one batch a day). When
something slips, the buffer week (2-8 Nov) and the beta absorb it; what must never slip is the P0 critical path (waves
2-3) and the Almanac's testing. If time runs short, drop in this order: X1's second extension, X1's first, M1's map
cuts, then P1 batches (plan section 10).

---

## 3. Side by Side or Alone

- **Alone** (the only quest chat at that time; desk chats may run beside it): **P0-E** (touches every Quest Log catalog,
  monster and spell files) and **R1** (full regression, restarts, the Cyclopedia export that rebuilds client assets).
- **One chat, not split** (its steps build on each other; a long one may continue in a second session with the same
  prompt): Q0, C1, C2, C3, M1, X1, W1 (per stage), R1.
- **Never at the same time** (same files): P1-D and P1-E (Outfit and Addon Quests catalog 012); P1-G1 and P1-G2
  (Oramond/Rathleton files); P2-C1 and P2-C2 (Tibia Tales catalog 031) and the game content chat while Ravenous
  Madness is uncommitted; P0-A1 and the game content chat's Isle of Destiny build; two chats on the same NPC, storage
  block or city N3 spec. Each batch prompt names its shared files.
- **In sequence** (one needs the other): Q0 before every Track A batch, C2, M1, X1; C1 approved before C2; C2 before C3;
  P0-E before P0-H2, P1-B2, P1-F3, P1-G2; P1-B1 before P1-B2; P1-G1 before P1-G2; P2-G1 before P2-G2; P0-H1 before
  P2-I1; the Phase Regalia (plan approved 2026-10-06): S1's phase 2 before S2, S2's placeholder objects before C4's
  items (its step 4); C3's step 8 is committed (e8bd0e8c), so C4's drop hook in `reward_chest.lua` can go in now.
- **Free to pair** (different files): any two batches in the same wave above, any batch with C1/C2/W1, M1 with
  batches that don't touch `items.xml` or `otservbr-monster.xml` that day.
- **The server limit:** one Canary and one Bot Tester on this PC. Until the second test server exists (Q0 step 5), at
  most **two** chats that run bot tests at the same time, counting the game content chat and the client launch chat.
  Desk chats (C1, most of C2, W1, research) don't count.

---

## 4. How Many Chats a Day

| Situation | Chats at once | Example day |
|---|---|---|
| Now (one test server; the game content and client launch chats still busy) | **+2** | Q0 + C1 (C1 needs no server) |
| After Q0 with the second test server, once the game content chat is done | **3-4** | Quest lane 1 (server 1) + quest lane 2 (server 2) + C2 or C3 + one desk chat (W1, M1's map part) |
| Without a second test server | **3** | One quest lane + C3 sharing the server + one desk chat |
| During the beta | **3** | T1 + one or two quest lanes |

- **One quest batch is about one chat-day** (its 5-15 h estimate is work time, tests included; the biggest run long or
  continue in a second session). Two quest lanes finish about two batches a day: the P0 critical path (9 batches) in
  about 5 days, the endgame verifies (9) in about 5, P1 (16) in about 8.
- **The other limit is you:** each new chat asks a few questions at the start and some ask again at the end (🛑). Start
  chats 20-30 minutes apart, in the morning; answer "go with your recommendations" where you agree, which covers a
  whole round.
- **Restarts:** chats announce Canary restarts to each other (ListAgents); avoid 06:00-06:10 (the daily save).

---

## 5. The Real-Quest Batches

Every batch prompt holds its quests with their evidence, gaps, outside sources (Crystal Server, Canary issues), rewards,
the order inside the batch, its shared files and its decisions. Work order across batches: section 2. Status: the
register's batch table (`deploy/quests/QUEST-REGISTER.md`).

| Batch | Tier | Title | Quests | Hours (guess) | Effort |
|---|---|---|---:|---:|---|
| [P0-E](batches/P0-E.md) | P0 | Known-bug sweep (**first, alone**) | 2 | 10 | extra |
| [P0-A2](batches/P0-A2.md) | P0 | Dawnport start | 2 | 8 | extra |
| [P0-B](batches/P0-B.md) | P0 | Monk path: The Way of the Monk + Blue Valley | 1 | 4 | max |
| [P0-C1](batches/P0-C1.md) | P0 | Djinn factions + Friends and Traders | 5 | 11 | extra |
| [P0-C2](batches/P0-C2.md) | P0 | Rashid, Postman, Paw and Fur | 3 | 12 | extra |
| [P0-D](batches/P0-D.md) | P0 | Travel and access gates II (Explorer Society, Shattered Isles, Barbarian Test) | 3 | 9 | extra |
| [P0-F](batches/P0-F.md) | P0 | Kilmaresh repair + Grave Danger | 4 | 16 | max |
| [P0-G](batches/P0-G.md) | P0 | Roshamuul repair (MAP-003) | 2 | 5 | max |
| [P0-A1](batches/P0-A1.md) | P0 | Rookgaard start (after the Isle of Destiny build) | 18 | 13.3 | extra |
| [P0-H1](batches/P0-H1.md) | P0 | Gnome chain verify (Bigfoot's Burden + Dangerous Depths) | 3 | 9 | extra |
| [P0-H2](batches/P0-H2.md) | P0 | Forgotten Knowledge + Heart of Destruction verify | 2 | 14 | extra |
| [P0-J1](batches/P0-J1.md) | P0 | Soul War | 2 | 11 | extra |
| [P0-J2](batches/P0-J2.md) | P0 | Feaster of Souls | 2 | 11 | extra |
| [P0-K](batches/P0-K.md) | P0 | Ferumbras' Ascension | 2 | 11 | extra |
| [P0-L1](batches/P0-L1.md) | P0 | The Secret Library | 1 | 10 | max |
| [P0-L2](batches/P0-L2.md) | P0 | Cults of Tibia | 1 | 10 | max |
| [P0-M](batches/P0-M.md) | P0 | Feyrist: Threatened Dreams + The Dream Courts | 3 | 15 | extra |
| [P0-N](batches/P0-N.md) | P0 | Primal Ordeal + Rotten Blood levers verify | 2 | 5 | extra |
| [P1-A1](batches/P1-A1.md) | P1 | Demon chain (Hall of Fame classics I) | 4 | 10 | extra |
| [P1-A2](batches/P1-A2.md) | P1 | Pits of Inferno + Inquisition (Hall of Fame classics II) | 3 | 15 | extra |
| [P1-B1](batches/P1-B1.md) | P1 | Zao opener (Hall of Fame classics III) | 6 | 18 | extra |
| [P1-C](batches/P1-C.md) | P1 | Svargrond (Ice Islands, arena, minis) | 15 | 14.7 | extra |
| [P1-B2](batches/P1-B2.md) | P1 | Wrath of the Emperor + The Spirit Will Get You | 3 | 15 | max |
| [P1-D](batches/P1-D.md) | P1 | Classic NPC addon quests I (Thais/Carlin/Venore NPCs) | 10 | 10 | extra |
| [P1-E](batches/P1-E.md) | P1 | Classic and later NPC outfits II (after P1-D) | 17 | 17 | extra |
| [P1-F1](batches/P1-F1.md) | P1 | Classic guild quests | 4 | 10 | extra |
| [P1-F2](batches/P1-F2.md) | P1 | Edron/Thais classics | 3 | 12 | extra |
| [P1-F3](batches/P1-F3.md) | P1 | Tiquanda/Darama classics | 3 | 12 | extra |
| [P1-F4](batches/P1-F4.md) | P1 | Kazordoon-area classics | 4 | 16 | extra |
| [P1-G1](batches/P1-G1.md) | P1 | Oramond + Rathleton | 3 | 15 | extra |
| [P1-G2](batches/P1-G2.md) | P1 | Dark Trails, Hero of Rathleton, Twenty Miles (after P1-G1) | 3 | 18 | max |
| [P1-H](batches/P1-H.md) | P1 | Vengoth: Blood Brothers port | 2 | 11 | max |
| [P1-I](batches/P1-I.md) | P1 | A Pirate's Tail bosses port | 2 | 11 | max |
| [P1-J](batches/P1-J.md) | P1 | Pilgrimage of Ashes | 1 | 4 | extra |

After the launch (drafts; the live register wins): [P2-A](batches/P2-A.md) Yalahar missing quests ·
[P2-B1](batches/P2-B1.md) · [P2-B2](batches/P2-B2.md) · [P2-B3](batches/P2-B3.md) missing classic NPC quests ·
[P2-C1](batches/P2-C1.md) / [P2-C2](batches/P2-C2.md) Tibia Tales · [P2-E](batches/P2-E.md) Rotten Blood ·
[P2-F](batches/P2-F.md) 20 Years a Cook · [P2-G1](batches/P2-G1.md) / [P2-G2](batches/P2-G2.md) Bounac ·
[P2-H1](batches/P2-H1.md) No Rest for the Wicked · [P2-H2](batches/P2-H2.md) Between the Lines ·
[P2-I1](batches/P2-I1.md) Too Hot to Handle · [P2-I2](batches/P2-I2.md) War Against the Hive ·
[P2-J1](batches/P2-J1.md) Cradle of Monsters · [P2-J2](batches/P2-J2.md) Podzilla · [P2-J3](batches/P2-J3.md) Within
the Tides · [P2-K](batches/P2-K.md) classic chest sweep · [P3-A](batches/P3-A.md) world changes ·
[P3-B](batches/P3-B.md) · [P3-C1](batches/P3-C1.md) 25 Years of Tibia · [P3-C2](batches/P3-C2.md) Bloody Tusks ·
[P3-C3](batches/P3-C3.md) · [P3-C4](batches/P3-C4.md) The Cube. Full list with hours: [batches/_index.md](batches/_index.md).

The batch prompts are generated from the research register by
`deploy/content-research/tools/register-php/make_batch_prompts.php` (re-run it only if the register's JSON is rebuilt;
the live register file is what chats update).

---

## 6. Servers

Two local test servers since 2026-10-05 (Q0 chat, owner D-QC25). Both run the same build and the same datapack (the
working tree); each has its own database, Bot Testers, logs and login server, so two quest chats can run bot tests at
the same time.

| | Server 1 (the main one) | Server 2 (the second test server) |
|---|---|---|
| Folder | `server\` | `server2\` (not in git; made by `deploy\tests\server2\setup-server2.ps1`) |
| Ports | game 7172, login/status 7171; login server 8088 (gRPC 9090) | game 7272, login/status 7271; its own login server 8188 (gRPC 9190) |
| Database | `canary` (everything) | `lunaris_test2`: a copy for test characters only (no owner account, no payments, sessions or store history) |
| Logs | `logs\canary-*.log` | `logs\server2\canary-*.log`, `server2\login-server\logs\` |
| Started by | the owner's START-SERVER.bat; `run.ps1` when it is down | `run.ps1 -Server 2` when it is down (login server and Canary); stopped with `setup-server2.ps1 -Stop` (STOP-SERVER.bat stops it first) |
| Who uses it | **quest lane 1**, C3 and every other chat (client launch, website, engine, VIP, NPC, game content), the website, both clients and their suites | **quest lane 2** |

**Lanes (section 2):** lane 1 (wave 3: P0-A2, P0-C1, P0-D, P0-G; later waves: the first batch of each pair) uses server 1;
lane 2 (wave 3: P0-B, P0-C2, P0-F; later: the second of each pair) uses server 2. A batch prompt that names no lane takes
the server its lane's chat is not using, after a word to the other quest chat. Only one `run.ps1` at a time **per
server**; restarts are announced to the chats on **that** server.

**How to use server 2** (every command without these switches still targets server 1, as before):
- tests: `powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 90 af1_start`;
  the regression: `deploy\tests\quest-regression.ps1 -Server 2 [-Only ...]`; the Bot Tester snapshot:
  `tools\php\php.exe deploy\tests\bot_snapshot.php --server=2 save|compare <file>`;
- `run.ps1 -Server 2` starts its login server and Canary when they are down, and before starting Canary it syncs the
  build (`server\canary.exe`), the game key (`server2\key.pem` is a hard link to `server\key.pem`), the settings
  (`server2\config.lua` = `server\config.lua` with its ports, database, loopback only, no webhooks or metrics, no Lua API
  docs) and `data\`'s root files;
- `setup-server2.ps1` sets up or repairs the folder; `-Database` rebuilds `lunaris_test2` from `canary` (its Bot
  Testers then start from server 1's state); `-Stop` stops it (Canary saved).

**What server 2 cannot test:** the website and payments (they read `canary`), the clients through the main login server
(the Standard and Lunaris Client suites: wheel, forge, Helper, feasibility), and the tests that write result files
(`p2_store`, `p4_helper_data`, `p4_wheel_data`, `d3_livestream`): those stay on server 1.

**Shared, so mind the other chat:** the datapack is the working tree for both: a half-finished edit by one chat shows up
in the other server's startup log after its next restart (check edited Lua with
`tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe -bl <file>` before restarting). The tests
folder, MariaDB and the PC's memory (server 2 needs about 1.5 GB while it runs) are shared too; `server2\data\logs` and
`server2\data\reports` (GM command logs, player reports) are its own. The 06:00 server save shuts both down.

**The quest tools** (Q0): `tools\php\php.exe tools\quest-audit\quest-audit.php` must say "0 new problems" before a quest
commit and before every beta build (README in `tools/quest-audit/`; a batch that fixes problems removes their lines with
`--write-baseline`); `deploy\tests\quest-regression.ps1` runs every quest walkthrough (a new quest test: its header line
`run.ps1 ...` and one line in its `$Quests` table).

**Numbers for new content** (Q0, plan 6.3): Quest Log catalog modules 059 and up (Track A 059-099, Track B 100-124),
mission ids `59000 + (NNN - 59) x 100 + n` (n = 1-99; the client takes mission ids as 16-bit numbers, so the first rule,
NNN x 1000 + n, would overflow from module 066; 058 is Ravenous Madness'). LunarisOT's own storages: `Storage.LunarisOT`,
keys 80000-84999, the next free 100 per quest or system, listed in `storages.lua` (the Almanac: 80000-80099); state that
is not a Quest Log value goes in the KV store (`player:kv():scoped("lunaris-<quest>")`).

**Truth sheets** (BATCH-RULES "How to work on one quest", step 1): copy `deploy/quests/truth/TEMPLATE.md` to
`deploy/quests/truth/<quest-slug>.md`; the worked example is `captain-iglues-treasure.md` with its test `ciq_full`.

**Map work** (D-QC3, D-QC4): `toggleMapCustom` is on. New areas go in `world/custom/lunaris-*.otbm` (our own) or
`real-*.otbm` (pieces of the real map), in `server/` and `deploy/server-overrides/` (both in git), each with all four
files its header names (spawns, NPCs, houses, zones); a custom tile replaces the main map's whole tile, houses do not
work there, and the main map is never edited. The editor: `scripts\map-editor.ps1 -Map <file>` (`-MainMap` opens a
read-only copy of the main map, about 6 GB of memory; `-At x,y,z` centres the view). After a map change: quest-audit
(it runs `tools/mapaudit`) and the custom-map check (`deploy/tests/custom-map/make-test-map.php`, `q0_custom_map`).

**From C1 for C2 and C3** (2026-10-05; the design `deploy/quests/almanac-of-the-dark-orders.md`, a9296121, approved by
the owner):

- **C2:** one custom map at site G11 (design 7.3): the vestibule, the catacombs and the upper gate hall on z11; three
  copies of the wing grid of 3.8 (the FULL-WANING door at (10,9)), the lower gate hall, one shared inner hall and
  **one** binding circle on z12 (BossLever keys its room by the boss's name). The moon phase statue is one picture over
  two floors (base 43496 at wing square (3,3) on z12, top 43495 on z11): keep z11 empty over each FULL chamber and
  about 10 squares around it. Reliefs, slits, seals, gate stones, the lectern and the wall mirrors must be objects
  with the client's "unmove" flag. Nothing changes on the main map: the Drefia seal is the four existing altar basins
  south of the star study; Suhayla's telescope (33223,32396,5) and every aid on real objects come from C3's startup
  script.
- **C3:** the raceless-boss cooldown key in `data/libs/functions/player.lua` (design 10.4) is **done** (2026-10-05,
  test `bs1_raceless_cooldown`): BossLever's own 20 h cooldown works for Antirra as it is. Quest items are used by carrying or wearing them, never "use with" (no multi-use flag);
  move and rotate guards keep every Almanac object in place. Achievements 4001-4003 are `secret = true` (the Standard
  Client shows custom ids only then). The Wyrm Hills' night werehyaenas come from a four-square day/night spawner
  (10.7), never `respawnType`. Record the aids 41100-41131 (block 41100-41149) in `startup/README.md`.

**From C2 for C3 and W1** (2026-10-05; the map fb5b973d; everything in `deploy/quests/almanac-map-notes.md`):

- **C3:** the map is built and loads with 0 warnings (`al0_map` 30/30): read the notes' sections 4-7 (rooms, the 112
  aid items with their squares, arrival and BossLever squares, light, 60 spawn squares) before writing a script. Two
  new aids: 41132 (the circle's way out) and 41133 (a wing's way back), so record **41100-41133**. Every way in and
  out is a "magic field" 21463 with a step-in script, not a teleport. Zones by Lua (`zone:addArea`), not the zones
  file. The moon's road shows the whole path (D-AL31, owner). Fill `lunaris-hall-of-phases-monster.xml` with the
  editor (diff it after saving: bug #126) or by hand, both copies. The tour script (`deploy/maps/hall-of-phases/tour/`)
  takes pictures again in a few minutes. Findings: the tracker row "Findings (C2 Almanac map chat)". The beta
  (D-AL32): the catacombs open to all testers, the gate, the Door of Phases and the lever only for invited testers (a
  GM-set flag, off at the launch). Take the staged pictures of D80 once the creatures and the boss exist.
- **W1:** the pictures and their sources are in `deploy/marketing/screens/almanac/` (the owner approved the moon's
  road, the inner hall and the binding circle). **How every new area is presented (D80, owner: "Adopt the plan"):**
  `deploy/marketing/PRESENTING-NEW-AREAS.md` (the picture rule, creature cards, Hard Facts, three teasers, tiered
  hints; sources in `deploy/marketing/research/NEW-AREAS-PRESENTATION.txt`).

**From C3 for W1, S1, C4 and every later quest chat** (2026-10-06; the quest built and tested, last 5c1ab393):

- **Everyone:** run the quest regression's Almanac row (`quest-regression.ps1 -Only al`, 25 tests) after touching
  Darashia's NPCs (Domizian, Suhayla, Shalmar, Kazzan), the Lion Sanctum (Heliodor, the altar), Drefia, the Wyrm
  Hills, Moon Hunts, the Hall of Fame or the reward chest. The playtest guide is `deploy/ALMANAC-PLAYTEST.md`.
- **W1:** the staged pictures (D80) and their sources are in `deploy/marketing/screens/almanac/` with
  `SOURCES.txt`; the needs are the tracker row "Findings (C3 Almanac build chat)" (1), (2). The owner's pick
  (D-AL34): the road GIF, the hunt and Suhayla first; the staged unsolved road is the hero picture (C2's full-road
  pictures only after the spoiler date).
- **S1:** Antirra Grayhound and her echo wear the lich (look 99) as a TEMPORARY stand-in:
  `monster/quests/almanac/antirra_grayhound.lua` (both types, one file) and `antirras_echo.lua`; her Bosstiary
  race is 10001.
- **C4:** the Phase Regalia's drop goes into `Almanac.onBossReward` (`lib/quests/almanac_fight.lua`), which the
  reward chest already calls with the chest's loot factor; run `al7c_reward_rule` and `al_full` after it.
**From C4 for W1, S2 and every later chat** (2026-10-07; steps 1-3 built and tested, last 441f9327; what differs from
the plan: `deploy/quests/phase-regalia.md` 13.1 "As built"):

- **Everyone:** run the quest regression's row "pr" (`quest-regression.ps1 -Only pr`, 11 tests, about 6 minutes, Bot
  Tester 1) after touching the reward chest, `logout.lua`, the Look callbacks, `potions.lua`, the diamond, burst or
  poison arrow, Suhayla, the Hall of Fame or the combat events. The drop has its own hook in `reward_chest.lua` after
  the Almanac's, not inside `Almanac.onBossReward` (C3's note above): its roll is by the player's share, not the loot
  factor.
- **W1, the item cards:** names, numbers and perks from `deploy/content-research/phase-regalia-research.md` 5.1 and
  the library's `PhaseRegalia.PERKS` (`server/data/libs/systems/phase_regalia.lua`: the one place the numbers live;
  the perk texts are in `deploy/content-research/phase-regalia/regalia-items.php`); "found in Antirra Grayhound's
  reward chest"; never a drop rate (D80). Say plainly (the owner, R9): a Market sale, a forge fusion or the Supply
  Stash starts a piece fresh; its finder stays in the ledger (the stash: "to confirm" with the owner).
- **W1, the ledger page:** the table `lunaris_regalia_ledger` (one row per piece found: `found_at`, `player_id`,
  `player_name`, `piece`, `set_name`, `item_id`, `number`, `team_size`, `full_moon`, `share_pct`, `chance_bp`,
  `fights_before`, `beta`). Totals that add up (memory data-pages-must-add-up); hide `beta = 1` after the launch,
  staff and test accounts (the Hall of Fame's rule); never show `chance_bp` or `share_pct` as a promise.
- **W1, the Discord post** (the owner, R10): a "regalia" feed in `website/plugins/lunaris-discord` like the Hall of
  Fame feed, one post per new row of `lunaris_regalia_ledger` (not beta, no staff or test accounts), with the game's
  words: "Moonlight gathers on the binding circle: Name has found a zenith plate." (our line; the owner confirms it).
- **W1, the Hall of Fame:** six subjects (`regalia:first-piece`, `regalia:attuned-<set>`, kind "hunt", titles in
  `lunaris_hof_subjects`); `HallOfFame::verb` reads them as "complete Phase Regalia: ...": give them their own verbs
  ("find the first piece of the Phase Regalia", "wear the whole zenith regalia").
- **S2:** hand C4 the 26 ids (C4 then writes the `items.xml` entries with `regalia-items.php`: step 4). Attunement
  gives light 3 in the set's colour (`PhaseRegalia.SETS`), so light 2 on the armors is recommended (the Soul pieces
  use 2-3). Keep each object's Market row (the pieces sell on the Market, R3): no "noMarket" (S1's
  `deploy/BOSS-SPRITES.md` section 7).
- **The quests' chats:** six OTServBR health-change handlers (Soul War, Cults of Tibia, `shared_life.lua`) test
  `primaryDamage > 0` for damage, which Canary hands over negative: the tracker's row "Findings (C4 Phase Regalia
  chat)" (12) lists them, to check with a real hit.
- **From C4b (2026-10-07; step 4, aec9537e):** the 26 items are on S2's ids (both copies of `items.xml`, written by `regalia-items.php --write`). Nothing drops until a gamemaster turns a set's round on after the owner approves its pictures (R11: `/regalia round <set> <armor|weapons> on`), and the client check before that (`/regalia clientcheck on`, only once S1's outdated-client check is live and S2 has put the server's Market rows back: R12). After touching the pieces, the Market, the forge or the Supply Stash, run the regression's row "pr" (12 tests) and `pr9_trade.ps1` / `pr12_bow_shot.ps1` (real game clients through `deploy/tests/pr_client.php`; `-NoMarket` once the server's Market rows are out). W1: the meridian claws now have an elemental bond (physical); everything else for the cards and the ledger page is as above.

---

## 7. Status

| # | Status | Date / commit |
|---|---|---|
| Q0 | done | 2026-10-05: 9e98ff7a, 04a2b156, db13cfd5, 7bb56bca, 5ae4f6ef, efbada58, ee7e53cf, 62366da3 |
| C1 | done | 2026-10-05: a9296121 (the design, approved by the owner) |
| C2 | done | 2026-10-05: fb5b973d (the map, its tools and tests), the records and pictures after it |
| C3 | done | 2026-10-05/06: 7a434848, 879b5a4d, b6ea95eb, d43db88a, 58836c84, 04b656e8, 8547cae6, e8bd0e8c, dbddddc7, 5c1ab393 (the quest built and tested in 10 steps; findings: the tracker row "Findings (C3 Almanac build chat)") |
| S1 | phases 1-2 done (2026-10-07: the research 19c27522; the pipeline `tools/boss-sprites` 41b5e48a with `deploy/BOSS-SPRITES.md`); phase 3, Antirra's sprite, in S1b ([S1B-ANTIRRA-SPRITE.md](S1B-ANTIRRA-SPRITE.md), started 2026-10-07) | 2026-10-07: 19c27522, 41b5e48a, 9ed5f8e0, cec11bbe |
| S1b | steps 1-2 done for the owner's OK (2026-10-07 overnight: her sprite, Moon's Mark and card; two art reviews; D-S1.9 to D-S1.13 to confirm); step 3 prepared, not applied ([S1B-STEP3.md](S1B-STEP3.md)): it waits for the owner at the PC | 2026-10-07: ee3f0de8, 7c6161cd, 84e1bd89 |
| S1c | done (2026-10-07): the owner's review (D-S1.9 to D-S1.13 confirmed; D-S1.14: the install waits for S1d's frames, and S1d's phase 3 does it); both clients checked offline with the final set; the Standard Client login check handed to S1e ([S1C-ANTIRRA-INTO-GAME.md](S1C-ANTIRRA-INTO-GAME.md); notes added to [S1B-STEP3.md](S1B-STEP3.md)) | 2026-10-07: 595d1fb3, 8e216b67 and the S1e prompt's commit |
| S1d | paused: phases 1-2 done (2026-10-07: the quality check and the clean lean, lesson L42; the route "Slant + hand", D-S1.15; held sources and an install that removes nothing unasked, with S2; her enhanced frames approved as they are, D-S1.16, lesson L53); phase 3, her install, paused by the owner (D-S1.17: her files saved, nothing of her in the game until the owner says) (prompt written 2026-10-07 by S1b at the owner's request: her quality; it agrees everything with S1c first) | 2026-10-07: 77b8b625, 2ea1e8fb, 220a0111, 09185fd8, 4bab5132, 57d8ceac |
| S1e | ~~todo: prompt written 2026-10-07 by S1c at the owner's request (the login check first, S1's finish after S1d's install)~~ not to start (the owner, 2026-10-14: D102 and D104 leave it without a task; the note at the top of its prompt) | |
| C4 | doing: steps 1-4 done (2026-10-07: the numbers, the perks and the drop by C4; the 26 items and the art rounds' switches by C4b); nothing drops before the owner approves a set's art (R11) and the client check (R12); step 5's website parts are W1's, step 6's part 2 waits for the owner. **Paused (the owner, 2026-10-07, D93):** every switch stays off, none of the 26 is in the game at release, W1's pages for it wait | 2026-10-07: bc1f10fe, 441f9327, 7eacf74d, aec9537e (tracker row "Findings (C4 Phase Regalia chat)") |
| S2 | paused by the owner (2026-10-07, D93, the custom items: nothing deleted, none at release): steps 1-5 done for the 15 armor pieces (the owner approved all five sets; installed d265999f, the website's GIFs 01268f46, kept and not published), the weapons' round not run (their 11 sketches kept, 3ae644fa) | 2026-10-07: 69a11015, 2dfbd9b1, ce98ebe7, 2d1456b8, 4832f92d, b03c0d2a, d265999f, 01268f46 |
| M1 | todo | |
| X1 | todo | |
| W1 stage A | todo | |
| W1 stage B | todo | |
| R1 (beta) | todo | |
| R1 (freeze) | todo | |
| T1 | from Sat 14 Nov | |
| Batches | see the register's batch table | |
