<?php
$f = dirname($argv[1]) . '/H2-coverage.json';
$j = json_decode(file_get_contents($f), true);
$j['method'] = [
 'quest_log' => 'LuaJIT loads lib/core/quests/catalog (54 modules) + storages.lua; flags nil storages, empty states, values start..end without state (quests.lua:1153 prints "nil")',
 'registrations' => 'LuaJIT recording harness over all libs, startup tables and 2,335 revscripts (stubbed Action/MoveEvent/CreatureEvent/GlobalEvent/TalkAction/BossLever; writes blocked): 2,633 registrations',
 'static_scan' => 'PHP over 5,246 Lua files: storage namespaces, createMonster/createNpc literals, setActionId literals, TibiaOT markers; 1,043 NPC files; 1,661 monster types recorded by executing monster files',
 'grouping' => 'union of quest folder (115) + Quest Log entry (54, linked via start storage and main mission namespace) + owned storage namespace',
 'map' => 'tools/mapaudit copied+extended in scratchpad (mapaudit-h2.exe): aid/uid items of main + 30 runtime maps (custom map disabled on our server), teleports; cross-checked with registrations + startup tables; NEAR for registered positions',
 'logs' => '339 logs/canary-*.log scanned for warnings/errors/Lua errors',
 'records' => 'helper agents: LAUNCH-PLAN, PATCHES, AUDIT-REPORT (+audit-work verified files), deploy/quests, tests -> H2-work/docs/*.md; upstream inventory -> H2-work/upstream/upstream-quests.md',
];
$j['top_problems'] = [
 'Kilmaresh: Saideh part not implemented (AR Q2-006/MAP-016 part); 16 dead hooks (aids 57531-57542, uids 57528/57530/57543/57544); Crowned Tree/Empress not built; no Quest Log',
 'Deeplings world change: AR Q1-020 not fixed; uids 28574-28576 on no map item',
 'Heart of Destruction: createMonster("Spark of Destruction2") - type does not exist (actions_final_lever.lua:30,223-226) [new]',
 'In Service of Yalahar: AR Q2-027 not fixed (uid 30091 chest missing); uids 4244/4245 dead [new, verify]',
 'Quest Log: only 54 quests; 32 sizeable folders without entry; 22 reachable-looking mission values print "nil"',
 'Boss-access-only stubs: Rotten Blood, Adventures of Galthen, No Rest for the Wicked, Too Hot to Handle, Marapur; near-stub Feaster of Souls, A Pirate\'s Tail, Primal Ordeal',
 'Soul War: no gates (level 250 only), no Quest Log; 71 unhandled aid-26002 tiles [verify]',
 'Secret Library: AR Q3-021 open (Lokathmor/Ghulosh), Oberon phases N4; ~30 unhandled objects (uids 1073-1100, aids 64020-64027) [verify]',
 'Cults of Tibia: AR Q1-030 open (uncertain), Q1-024 placeholders open',
 'Roshamuul: AR MAP-003 not fixed (36 ruined stairs without destination)',
 'Missing quests (docs): The Curse Spreads, Isle of Destiny route, Goblin Merchant, Venore Daily Tasks (designed); 20 Years a Cook, Shadows of Yalahar, Twenty Miles Beneath the Sea, Bakragore\'s Final Taint, Scatterbrained Sorcerer, Top of the City, Glooth Bandits, Repenter tasks, Within the Tides; Cradle of Monsters mission 1 only; 2020-2025 area packs (144 NPCs without file)',
 'Other missing monster types: Lizard Dragon Priest2 (Chizzoron, WotE), Slime Summon (Thalas), Death Reaper (Shargon, at 176,386,7), the pale count2, Omrafir2, Glooth Anemone2, Mindmasher summon, Killer Rabbit Summon, Chest Guard, necromantic energy, slippery northern pike',
];
$j['audit_tool_checks'] = [
 'Quest Log lint (nil storages, placeholders, values without state, unreachable endValue, storages never written)',
 'Quest Log coverage vs quest folders/namespaces and the canonical 15.11 list',
 'Recording harness: dead hooks, unhandled map ids, generic-range uids without table entry, aid/uid script-map mismatches',
 'Positions: registered positions, teleport destinations, boss/exit coordinates on walkable tiles; 0,0,0 teleports need a handler',
 'Creature names: every createMonster/BossLever/spawn/summon name resolves to a registered type (execute monster files)',
 'NPCs: every file spawned (XML or script spawner), every spawn has a file, no out-of-world spawns, mission keywords tied to read-back storages',
 'Storages: read-only / write-only / unused blocks (beyond storage-check)',
 'Event wiring: registerEvent names defined, case, duplicates (first wins)',
 'Known pitfalls: transform drops aid, and/or MsgContains precedence, os.time()+ms, -1 counters, undefined globals (luacheck)',
 'Startup log gate: fail on loadLuaMap*, duplicate registration, Duplicate unique id, Lua errors',
 'Per-quest end-to-end bot runs (af8_full pattern) for priority quests',
];
$j['note'] = 'H2-coverage.md could not be written: the harness blocks report .md files from subagents; the full narrative report was returned in the agent hand-back. Per-quest markdown table: H2-work/table.md (+ table-small.md).';
file_put_contents($f, json_encode($j, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
echo filesize($f) . "\n";
