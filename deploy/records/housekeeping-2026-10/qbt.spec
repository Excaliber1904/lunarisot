# The split of memory quest-bot-testing by topic (the records housekeeping chat, 2026-10-16, D117)
part safe quest-bot-testing-bot-safety.md | Quest bot testing: keep the bots alive and put them back | Quest bot testing, part: the bots' safety. Never near monsters; snapshots before and after (bot_snapshot, bot_restore); what tests change without saying so (KV, weapon proficiency, the bank, outfits, stamina, titles, squares) and how to put it back; deaths and relogs (split from quest-bot-testing, 2026-10-16)
sub safe/rules | The rules: the bots, and never near monsters
sub safe/snap | Snapshots: bot_snapshot and bot_restore
sub safe/drift | What a test changes, and how to put it back
sub safe/money | Money, items and outfits
sub safe/death | Deaths, relogs and tests in two halves
part run quest-bot-testing-runners-and-servers.md | Quest bot testing: runners, servers and their traps | Quest bot testing, part: runners and servers. run.ps1, quest-regression.ps1 and the suites, server 2 and the login servers (the sync traps, the lease), PowerShell and process traps, timers and fallbacks, old-code runs and shared files, shared records and git (split from quest-bot-testing, 2026-10-16)
sub run/run | run.ps1, the quest regression and the suites
sub run/srv2 | Server 2 and the login servers
sub run/ps | PowerShell, scripts and process traps
sub run/timing | Timers, fallbacks and the order of steps
sub run/old | Shared files, overrides and old-code runs
sub run/git | Shared records, facts and git
part fake quest-bot-testing-fakes-and-handlers.md | Quest bot testing: visits, handlers, fakes and fights without a fight | Quest bot testing, part: the test techniques. One-tick visits and moving the bot, t.capture and handlers, wrappers and fakes (always put back), kills, deaths and bosses without a real fight, map items and map events from Lua (split from quest-bot-testing, 2026-10-16)
sub fake/visit | One-tick visits and moving the bot
sub fake/capture | t.capture and handlers
sub fake/wrap | Wrappers, stand-ins and fakes
sub fake/kills | Kills, deaths and bosses without a real fight
sub fake/map | Map items, map events and what a test makes
part npc quest-bot-testing-npcs-and-clients.md | Quest bot testing: NPC talks, walkthroughs and real clients | Quest bot testing, part: NPC talks and real clients. n3_lib and dialogue checks, whole-quest walkthroughs (qw_lib, bring mode), GOD's real client (@say, @use), real game clients on cue (pr_client.php) and throwaway testers (split from quest-bot-testing, 2026-10-16)
sub npc/n3 | n3_lib and the NPC talks
sub npc/qw | Whole-quest walkthroughs
sub npc/god | GOD's real client
sub npc/clients | Real game clients on cue and throwaway testers
part idx _index-extract-qbt.md | (for the index) | (scratch)
sub idx/idx | The old file's headings and index lines

label 11 -
label 14 (2026-10-02, An Ancient Feud)
label 37 (2026-10-02, follow-up chat)
label 70 -
label 71 (2026-10-04, game content chat)
label 112 -
label 113 (2026-10-04 afternoon, game content chat)
label 135 -
label 136 (2026-10-04 evening, game content chat)
label 157 (2026-10-05)
label 163 (2026-10-05, client launch chat + game content chat)
label 172 (2026-10-05, Q0 chat)
label 188 (2026-10-05, Q0 chat)
label 207 (2026-10-05, P0-E)
label 219 (2026-10-05, P0-E)
label 244 (2026-10-05, P0-E2)
label 255 (2026-10-05, C3 Almanac build)
label 273 (2026-10-06, P0-B, quest lane 2)
label 284 (2026-10-07, C4 Phase Regalia)
label 303 (2026-10-07, quest lane 1, P0-C1)
label 315 (2026-10-07, onHealthChange chat)
label 328 (2026-10-07, C4b Phase Regalia step 4)
label 343 -
label 345 (2026-10-07, quest lane 2, P0-C2)
label 364 -
label 394 -
label 436 -
label 438 (2026-10-14, quest lane 1, P0-G2 parts F-H)
label 447 (2026-10-14, quest lane 2, P0-F GD3/GD4)
label 459 -
label 482 -
label 484 (2026-10-14/15, engine chat M)
label 502 -
label 503 (2026-10-15, engine chat M's part D)
label 519 -
label 520 (2026-10-15, playtest chat A)
label 535 (2026-10-16, R1)
label 549 -

# An Ancient Feud (2026-10-02)
11 safe/rules
14 fake/visit
16 npc/n3
18 fake/capture
20 fake/kills
23 npc/god
25 npc/n3
28 fake/wrap
30 safe/snap
31 fake/kills
34 npc/qw
37 fake/kills
44 safe/death
48 npc/god
51 safe/money | -
57 safe/drift
63 safe/snap
# the game content chat (2026-10-04)
70 idx/idx
71 fake/wrap
75 fake/kills
90 safe/money
92 npc/n3
94 npc/n3
96 fake/map
99 safe/drift
103 run/ps
105 run/git
108 run/run
112 idx/idx
113 fake/kills
117 fake/wrap
119 fake/map
121 run/ps
125 npc/n3
128 run/old
129 safe/drift
131 npc/qw
135 idx/idx
136 npc/n3
139 run/ps
141 run/ps
144 run/ps
147 run/git
152 run/run
# 2026-10-05
157.1-5 fake/wrap
157.6 npc/n3
163 run/srv2
172.1-7 run/srv2
172.8-9 safe/snap
188.1-2 run/run
188.3 npc/qw
195 fake/capture
200 npc/n3
202 run/ps
207.1-2 run/ps
207.3-7 fake/visit
207.8 fake/capture
219 npc/qw
224 fake/wrap
226 safe/drift
230 safe/money
233 fake/kills
235 fake/map
238 run/git
244.1 fake/wrap
244.2 npc/god
244.3 fake/kills
244.4-5 run/ps
255.1-3 fake/kills
255.4 npc/clients
255.5 run/old
255.6-8 run/git
# 2026-10-06, 2026-10-07
273.1 safe/snap
273.2 safe/drift
273.3 fake/visit
273.4-5 npc/qw
273.6 run/run
284.1 fake/wrap
284.2 fake/visit
284.3 fake/capture
284.4 safe/money
284.5 safe/snap
284.6 run/run
284.7-8 fake/kills
284.9 fake/capture
284.10 fake/wrap
284.11 safe/rules
303.1-4 safe/money
303.5 fake/wrap
303.6 npc/qw
303.7 safe/money
315 fake/kills
328.1-3 npc/clients
328.4 safe/snap
328.5 fake/wrap
343 idx/idx
345 fake/visit
350 fake/kills
352 safe/drift
356 fake/wrap
358 run/old
362 npc/qw
364.1 safe/drift
364.2 fake/wrap | (P0-G, 2026-10-07)
364.3 run/srv2 | (P0-G, 2026-10-07)
370.1 run/run | -
370.2-3 run/old | (P0-G, 2026-10-08)
370.4 safe/snap | (P0-G, 2026-10-08)
370.5 safe/drift | (P0-G, 2026-10-08)
378.1 run/run | -
378.2 run/old | (the reward wall chat, 2026-10-08)
378.3 safe/drift | (the reward wall chat, 2026-10-08)
378.4 safe/snap | (the reward wall chat, 2026-10-08)
378.5 safe/drift | (the reward wall chat, 2026-10-08)
378.6-7 run/ps | (the reward wall chat, 2026-10-08)
378.8-9 safe/death | (the reward wall chat, 2026-10-08)
378.10 run/srv2 | (the reward wall chat, 2026-10-08)
378.11-12 safe/drift | (the reward wall chat, 2026-10-08)
# 2026-10-08 to 2026-10-14
394.1-3 safe/rules
394.4 safe/drift | (2026-10-08, quest lane 2, P0-F)
394.5 run/old | (2026-10-08, quest lane 2, P0-F)
394.6-7 run/timing | (2026-10-08, quest lane 2, P0-F)
405.1 fake/map | -
405.2 fake/visit | (2026-10-08, quest lane 1, P0-G2 part C)
405.3 run/old | (2026-10-08, quest lane 1, P0-G2 part C)
405.4-5 fake/wrap | (2026-10-08, quest lane 1, P0-G2 part C)
417.1 fake/capture | -
417.2-3 safe/drift | (2026-10-08, quest lane 2, P0-F Wanted)
417.4 safe/drift | (2026-10-08, quest lane 2, P0-F Wanted)
427.1 fake/visit | -
427.2 run/timing | (2026-10-14, quest lane 2, K14)
427.3-4 safe/drift | (2026-10-14, quest lane 2, K14)
436 idx/idx
438.1 safe/money
438.2 fake/kills
438.3 safe/drift
438.4-5 run/old
447.1-2 fake/kills
447.3 npc/qw
447.4 fake/map
459.1-3 npc/clients | -
459.4 run/timing | (2026-10-14, playtest chat C)
459.5 run/srv2 | (2026-10-14, playtest chat C)
459.6 fake/map | (2026-10-14, playtest chat C)
459.7 fake/visit | -
459.8 safe/drift | (2026-10-14, quest lane 1, P0-H1)
459.9 safe/money | (2026-10-14, quest lane 1, P0-H1)
459.10 run/run | (2026-10-14, quest lane 1, P0-H1)
459.11 run/old | (2026-10-14, quest lane 1, P0-H1)
459.12 safe/money | (2026-10-14, quest lane 1, P0-H1)
# engine chat M, playtest chat A, R1
482 idx/idx
484 npc/clients
487 npc/clients
489 run/ps
492 run/ps
493 run/srv2
496 npc/clients
501 run/run
502 idx/idx
503 fake/visit
506 run/run
507 run/run
509 fake/map
511 run/run
519 idx/idx
520 run/srv2
524 run/ps
526 safe/drift
529 safe/snap
533 npc/qw
535 safe/snap
543 safe/snap
549 idx/idx
551 idx/idx
