<?php
// Generates the H3 report (markdown text) from H3-register.json
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/';
$j = json_decode(file_get_contents($R.'H3-register.json'), true);
$rows = $j['quests']; $batches = $j['batches'];
$out = $argv[1] ?? ($R.'H3-register.txt');
$statuses = ['VERIFIED','LIKELY OK','PARTIAL','BROKEN','STUB','MISSING','OUT-OF-SCOPE'];
$tiers = ['P0','P1','P2','P3'];
$cnt = []; $tc = []; $x = []; $cat = []; $catSt = [];
foreach ($rows as $r) {
  $cnt[$r['status']] = ($cnt[$r['status']] ?? 0) + 1;
  $tc[$r['tier']] = ($tc[$r['tier']] ?? 0) + 1;
  $x[$r['status']][$r['tier']] = ($x[$r['status']][$r['tier']] ?? 0) + 1;
  $cat[$r['category']] = ($cat[$r['category']] ?? 0) + 1;
  $catSt[$r['category']][$r['status']] = ($catSt[$r['category']][$r['status']] ?? 0) + 1;
}
$lowAssumed = 0; $namedChest = 0; $lo = 0;
foreach ($rows as $r) if ($r['status'] === 'LIKELY OK') { $lo++; if ($r['match_confidence'] === 'low') $lowAssumed++; if (str_contains($r['our_units'], 'chest.lua')) $namedChest++; }
$realLog = 0; $ourLogYes = 0; $ourLogPartial = 0;
foreach ($rows as $r) if (str_starts_with($r['real_quest_log'], 'yes')) { $realLog++; if (preg_match('/^yes/i', $r['our_quest_log'])) $ourLogYes++; elseif (preg_match('/^partial/i', $r['our_quest_log'])) $ourLogPartial++; }
$th = []; $tq = [];
foreach ($batches as $b) { $th[$b['tier']] = ($th[$b['tier']] ?? 0) + $b['hours_guess_sum']; $tq[$b['tier']] = ($tq[$b['tier']] ?? 0) + 1; }
$par = array_filter($rows, fn($r) => $r['batch'] === 'PAR');
$deferH = 0; foreach ($rows as $r) $deferH += $r['effort_hours_if_built_later'];
function cell($s) { return str_replace(["|", "\n"], ['/', ' '], $s); }
function short($s, $n = 150) { $s = cell($s); return strlen($s) > $n ? substr($s, 0, $n - 3).'...' : $s; }

$md = [];
$md[] = '# H3 - Master quest register (LunarisOT, client 15.11)';
$md[] = '';
$md[] = 'Research only, 2026-10-04. Nothing under `C:\\Users\\svega\\TibiaOT` was changed (no edits, no git, no server restart, no DB writes).';
$md[] = 'This report was written as `H3-register.txt` instead of `.md`: subagents may not write report `.md` files (same rule that stopped H2). The content is Markdown.';
$md[] = '';
$md[] = '**Files** (in `scratchpad\\research\\`):';
$md[] = '- `H3-register.json` - the register: `quests[]` (358 rows), `batches[]` (59 batches), `meta` (legends, unmatched H2 units).';
$md[] = '- `H3-register.csv` - the same rows, one per line (UTF-8 with BOM, opens in Excel).';
$md[] = '- `H3-register.txt` - this report.';
$md[] = '- `H3-work\\` - inputs and tools: `curation-1/2/3.txt` (the hand decisions, one line per quest - edit these and re-run), `build.php` (merges H1 + H2 + Crystal + NPC checks + curation), `report.php` (this text), `folders.json` (files/lines per quest folder: ours, Crystal 4.1.7, Crystal main), `storages.txt` (storage namespaces in all three), `npccheck.json`, `kwscan.txt` (name scan of our datapack), `crystal_ql.json`.';
$md[] = '- Re-run: `tools\\php\\php.exe -d memory_limit=1G H3-work\\build.php` then `tools\\php\\php.exe H3-work\\report.php`.';
$md[] = '';
$md[] = '## 1. Headline';
$md[] = '';
$md[] = sprintf('- **358 canonical quests** (every H1 quest <= 15.11). Status: **%d LIKELY OK, %d PARTIAL, %d BROKEN, %d STUB, %d MISSING, %d OUT-OF-SCOPE, %d VERIFIED**.', $cnt['LIKELY OK'] ?? 0, $cnt['PARTIAL'] ?? 0, $cnt['BROKEN'] ?? 0, $cnt['STUB'] ?? 0, $cnt['MISSING'] ?? 0, $cnt['OUT-OF-SCOPE'] ?? 0, $cnt['VERIFIED'] ?? 0);
$md[] = '- **No canonical quest is VERIFIED as a whole.** The only whole-quest bot runs are An Ancient Feud (af8_full, one part of the Grimvale Quest) and Ravenous Madness (rm7_full, uncommitted, parallel chat). "LIKELY OK" means "no red flag found in a static scan", not "works".';
$md[] = sprintf('- Of the %d LIKELY OK rows, %d rest on a named `startup/tables/chest.lua` group and %d (match confidence "low") on the assumption that a classic chest exists on the map (handled by `quest_system1.lua`, aid 2000) because nothing in our scripts names them. One automated chest audit (batch P2-K) would settle most of these.', $lo, $namedChest, $lowAssumed);
$md[] = sprintf('- Quest Log: real Tibia shows %d of these quests in the quest log; ours shows %d fully and %d in part (H2: 54 catalog entries).', $realLog, $ourLogYes, $ourLogPartial);
$md[] = sprintf('- Tiers (proposed): **P0 %d quests, P1 %d, P2 %d, P3 %d.** Work estimate (a guess, sum of batch estimates): **P0 ~%d h in %d batches, P1 ~%d h in %d batches, P2 ~%d h in %d batches, P3 ~%d h in %d batches**; another ~%d h is deferred/out of scope (seasonal events, unrun world changes) and not counted.', $tc['P0'] ?? 0, $tc['P1'] ?? 0, $tc['P2'] ?? 0, $tc['P3'] ?? 0, round($th['P0']), $tq['P0'], round($th['P1']), $tq['P1'], round($th['P2']), $tq['P2'], round($th['P3']), $tq['P3'], round($deferH));
$md[] = '- **P0 is heavy (~180 h before Sat 14 Nov).** The critical path is the new-player path, the monk path, the economy/travel gates and the known bugs (batches P0-A1..P0-G, ~110 h). The endgame verifies (P0-H1..P0-N, ~75 h) can run during the beta with GM-boosted testers (D-L9) if time runs short.';
$md[] = '- Five quests belong to the parallel game content chat and are **not** in any batch: Ravenous Madness (being built), Child of Destiny / Isle of Destiny route, Goblin Merchant, Venore Daily Tasks, The Curse Spreads (Grimvale) (designed).';
$md[] = '- Big structural findings: (1) imbuements are **not** quest-gated on our server (`toggleImbuementShrineStorage = false` in config.lua), so Forgotten Knowledge / Heart of Destruction / Dangerous Depths / Dream Courts gate only their bosses and areas here; (2) 12 locked quest outfits and 18 quest/seasonal/arena mounts have no grant (F-balance s7), almost all because their quests are missing; (3) several 2020-2025 endgame areas are open without their quests (Marapur, Azzilon, Rotten Blood, Galthen bosses by lever), which makes the missing quests less urgent but changes real-Tibia gating (owner decision pending in LP L315(5)).';
$md[] = '';
$md[] = '## 2. Method and matching rules';
$md[] = '';
$md[] = '1. **Canonical list:** H1-quests.json `quests[]` (358, TibiaWiki, <= 15.11). Post-15.11 (10) and deprecated (4) quests are excluded, as in H1. One row per canonical quest; the id is a stable slug of the title without " Quest".';
$md[] = '2. **Our side:** H2-coverage.json (119 quest units + 57 storage-only units) plus a direct read of the datapack: `startup/tables/chest.lua` group comments (129 groups), `lib/core/storages.lua` namespaces (217), the 54 Quest Log catalogs, NPC files and static spawns, `scripts/world_changes`, `events.json`, and a name scan of all Lua/XML/JSON (`kwscan.txt`).';
$md[] = '3. **Matching (by hand, recorded per row in `match_confidence`):** exact = our folder or Quest Log entry names the quest; high = a storage namespace, a named chest.lua group or a Tibia Tales/OAQ/Friends-and-Traders mission names it; medium = the quest is implied by an NPC that grants its reward, or one of our units covers it as a part; low = assumed (classic map chest; flow not traced). Many-to-many is allowed: e.g. the Djinn unit "Factions" covers both faction quests; "Outfit and Addon Quests" covers ~19 addon quests; "Tibia Tales" covers 17 members; Barbarian Test sits inside The Ice Islands log as in real Tibia.';
$md[] = '4. **Status rules:** VERIFIED = a whole-quest end-to-end bot test exists and passes; LIKELY OK = H2 `complete*` (or a named implementation) with no open red flag - a missing Quest Log entry alone does not demote it (it shows in the Quest Log column and the action says +QL); PARTIAL = a documented gap or an unresolved red flag (dead aid/uid that may block, missing side missions); BROKEN = a documented progression blocker (missing monster type in a finale, a reward that cannot be granted, a chest that is not on the map); STUB = only boss levers of a larger quest; MISSING = no trace (empty storage table counts as no trace); OUT-OF-SCOPE = seasonal/world event not running on LunarisOT, or needs a system we lack (reason in the row).';
$md[] = '5. **Evidence** cites H2 (static checks), AR (deploy/AUDIT-REPORT.md finding ids), LP (deploy/LAUNCH-PLAN.md lines/rows), P (PATCHES rows), tests (deploy/tests file names), F-balance s7 (outfit/mount grants) and G-mapspace (missing areas, NPC positions).';
$md[] = '6. **Crystal comparison:** for every quest the folders on both sides are compared at Crystal 4.1.7 (protocol 15.11, item ids match ours) and main (15.25). `crystal_larger` = Crystal has more than 1.25x our lines + 50 (or we have nothing). Crystal\'s map and Lua API differ from ours: a lead, not proof. Crystal PR numbers come from H4 section 7; Canary issue numbers from H4 section 1.';
$md[] = '7. **Key NPC check:** H1\'s key NPCs of each quest against our NPC files and static spawns (`*-npc.xml`), plus Crystal\'s NPC folders; "file but no static spawn" can be a Lua-placed NPC (Rashid, Dead Bureaucrats), so it is a hint only.';
$md[] = '8. **Effort** is a guess: S <2 h (counted 1 h; 0.3 h for a chest-sweep row), M 2-6 h (4 h), L 6-15 h (10 h), XL >15 h (20 h, usually 2-3 chats). Batch hours are row sums, except P2-K and P0-E (stated).';
$md[] = '';
$md[] = '## 3. Totals';
$md[] = '';
$md[] = '### Status x tier';
$md[] = '';
$md[] = '| Status | P0 | P1 | P2 | P3 | Total |';
$md[] = '|---|---:|---:|---:|---:|---:|';
foreach ($statuses as $s) { $line = "| $s |"; $tot = 0; foreach ($tiers as $t) { $v = $x[$s][$t] ?? 0; $tot += $v; $line .= " $v |"; } $md[] = $line." **$tot** |"; }
$line = '| **Total** |'; foreach ($tiers as $t) $line .= ' **'.($tc[$t] ?? 0).'** |'; $md[] = $line.' **358** |';
$md[] = '';
$md[] = '### By H1 category';
$md[] = '';
$md[] = '| Category | Total | LIKELY OK | PARTIAL | BROKEN | STUB | MISSING | OUT-OF-SCOPE |';
$md[] = '|---|---:|---:|---:|---:|---:|---:|---:|';
foreach ($cat as $c => $n) { $s = $catSt[$c]; $md[] = "| $c | $n | ".($s['LIKELY OK'] ?? 0).' | '.($s['PARTIAL'] ?? 0).' | '.($s['BROKEN'] ?? 0).' | '.($s['STUB'] ?? 0).' | '.($s['MISSING'] ?? 0).' | '.($s['OUT-OF-SCOPE'] ?? 0).' |'; }
$md[] = '';
$md[] = '## 4. Tier rules (proposed)';
$md[] = '';
$md[] = '- **P0 - before the beta (Sat 14 Nov):** (a) everything a new character meets in the first days: Rookgaard, Dawnport, the Isle of Destiny route (parallel chat), the Monk start (The Way of the Monk + Blue Valley); (b) quests that gate core systems for most players: both Djinn factions (main NPC loot sink), Rashid (Travelling Trader), Friends and Traders (Sweaty Cyclops forging), Paw and Fur tasks, Postman (boat fares), Explorer Society (teleport network), Shattered Isles (Liberty Bay archipelago), Barbarian Test (Svargrond); (c) BROKEN/STUB items in popular quests (Kilmaresh, Heart of Destruction finale, In Service of Yalahar 4th chest, Roshamuul stairs, Cults of Tibia); (d) endgame chains that already exist (FK, HoD, Bigfoot/DD, Dream Courts, Soul War, Feaster, Grave Danger, Ferumbras, Secret Library, Primal, Rotten Blood levers): VERIFY/FIX only, because with our rates (x80 at 9-50 down to x15 at 201-300, `data/stages.lua`) the first characters reach 250 within days to weeks of the launch and beta testers can be raised by a GM (D-L9). Building missing endgame quests is P2.';
$md[] = '- **P1 - before the launch (Sat 12 Dec):** the ten Hall of Fame classic quests (D25: Annihilator, Demon Oak, Pits of Inferno, Inquisition, In Service of Yalahar, Wrath of the Emperor, Children of the Revolution, New Frontier, Grand Postman, Svargrond Arena Warlord) - a broken last step would show on the Hall of Fame; the classic NPC outfit/addon quests (top-40 #40); mid-level access quests (Ape City, Beregar, Liquid Black, Ice Islands, White Raven, Oramond chain, Zao chain, Feyrist, Blood Brothers); cheap high-value ports (A Pirate\'s Tail bosses, Blood Brothers).';
$md[] = '- **P2 - first months:** missing classic quests (Shadows of Yalahar, Isle of Evil, Scatterbrained, Kissing a Pig, Loose Ends, Repenters, Tibia Tales members), the missing 2020-2025 quests whose areas/bosses are already open (Rotten Blood full, 20 Years a Cook, Bounac, NRftW, Between the Lines, THtH, Cradle, Podzilla, Within the Tides), and the classic chest sweep.';
$md[] = '- **P3 - later/optional:** world changes and mini world changes, obscure minis, quests that need large map imports (25 Years, Bloody Tusks, The Cube), seasonal events (OUT-OF-SCOPE until the owner schedules them).';
$md[] = '- A row can ride along in an earlier batch when it touches the same files (marked "carried" in the batch list); its own tier is unchanged.';
$md[] = '';
$printList = function($tier) use ($rows) {
  $o = [];
  $o[] = '| # | Quest | Status | Blocker / gap | Next action | Effort | Batch |';
  $o[] = '|---:|---|---|---|---|---|---|';
  $k = 0;
  foreach ($rows as $r) if ($r['tier'] === $tier) {
    $k++;
    $bl = ($r['blockers'] !== '' && $r['blockers'] !== '-') ? $r['blockers'] : ($r['status'] === 'LIKELY OK' && $r['key_npc_check'] === '' ? 'none known (static scan only)' : preg_replace('/^H2 (partial|complete\*)[;:]?\s*/', '', $r['evidence']));
    if ($r['status'] === 'LIKELY OK' && ($r['blockers'] === '' || $r['blockers'] === '-') && $r['key_npc_check'] !== '') $bl = $r['key_npc_check'];
    if ($r['status'] === 'LIKELY OK' && ($r['blockers'] === '' || $r['blockers'] === '-') && str_contains($r['next_action'], 'FIX')) $bl = preg_replace('/^H2 complete\*[;:]?\s*/', '', $r['evidence']);
    if ($r['parallel_chat']) $bl = 'PARALLEL CHAT: '.$r['parallel_chat'].'. '.$bl;
    $o[] = "| $k | ".cell($r['title']).($r['impact_rank'] ? ' (top-40 #'.$r['impact_rank'].')' : '').' | '.$r['status'].' | '.short($bl, 170).' | '.cell($r['next_action']).' | '.$r['effort'].' | '.$r['batch'].' |';
  }
  return $o;
};
$md[] = '## 5. P0 list (before the beta, Sat 14 Nov) - '.($tc['P0'] ?? 0).' quests';
$md[] = '';
array_push($md, ...$printList('P0'));
$md[] = '';
$md[] = '## 6. P1 list (before the launch, Sat 12 Dec) - '.($tc['P1'] ?? 0).' quests';
$md[] = '';
array_push($md, ...$printList('P1'));
$md[] = '';
$md[] = 'P2 ('.($tc['P2'] ?? 0).') and P3 ('.($tc['P3'] ?? 0).') rows are in the JSON/CSV (filter `tier`).';
$md[] = '';
$md[] = '## 7. Batch plan';
$md[] = '';
$md[] = 'One batch = one chat (5-15 h; XL quests need 2-3 chats and say so). Ordered by tier, then by the order below. Quests that share NPC files, storage blocks, catalogs or monster files are kept together. Hours are guesses.';
$md[] = '';
$md[] = '**Rules for every batch** (from H4 s8 and our records): TibiaWiki spoiler + transcripts first (15.11 revision where a quest changed later); port Crystal code only after checking item ids, positions, aids/uids and Lua APIs against OUR map and Canary v3.6.1; in-game text in our style; `tools/storage-check.php` = 0; a PATCHES row per change; anything not fixed goes into LAUNCH-PLAN.md; a Bot Tester 1 run per quest (whole-quest where possible, so rows can become VERIFIED). Map gaps are fixed from Lua at startup unless the owner allows RME (the D65 bar applies to C++).';
$md[] = '';
foreach ($tiers as $t) {
  $md[] = "### $t batches (~".round($th[$t] ?? 0).' h)';
  $md[] = '';
  $md[] = '| Batch | Title | Quests | Hours | Map / RME | Scope and order notes |';
  $md[] = '|---|---|---|---:|---|---|';
  foreach ($batches as $b) if ($b['tier'] === $t) {
    $q = implode(', ', array_map(fn($s) => preg_replace('/ Quest$/', '', $s), $b['quests']));
    if (strlen($q) > 400) $q = substr($q, 0, 397).'...';
    $notes = $b['scope'];
    if ($b['carried_lower_tier']) $notes .= ' Carried lower-tier rows: '.implode(', ', $b['carried_lower_tier']).'.';
    if ($b['hours_note']) $notes .= ' ('.$b['hours_note'].')';
    $notes .= ' Shared files: '.$b['shared_files'].'.';
    $md[] = '| '.$b['id'].' | '.cell($b['title']).' | '.cell($q).' ('.count($b['quests']).') | '.$b['hours_guess_sum'].' | '.cell($b['map']).' | '.cell($notes).' |';
  }
  $md[] = '';
}
$md[] = '### Order and dependencies';
$md[] = '';
$md[] = '- **Parallel chat first:** the game content chat builds Ravenous Madness (now), then the Isle of Destiny route, Goblin Merchant, Venore Daily Tasks and The Curse Spreads. Do not touch `lib/core/quests/catalog/031_tibia_tales.lua`, `startup/tables/door_quest.lua`, `Storage.Quest.U9_80.*`, the Venore/Thais N3 files or Grimvale files until those land. That moves **P2-C1/C2 (Tibia Tales)** after Ravenous Madness, and **P0-A1 (Rookgaard)** together with or after the Isle of Destiny build (the Rookie Guard log and Rookgaard NPCs point to it).';
$md[] = '- **P0-E (bug sweep) before P0-H2 and P1-B2/P1-G2/P1-F3**: it fixes the monster types those batches need (Spark of Destruction2, Lizard Dragon Priest2, Death Reaper, Slime Summon) and the Quest Log nil values every verify would trip on.';
$md[] = '- **P0-F (Kilmaresh) before Grave Danger verify** (same batch) - Grave Danger uses Kilmaresh floors and Storage U12_20.';
$md[] = '- **P0-M (Feyrist):** Threatened Dreams before Dream Courts (Feyrist access).';
$md[] = '- **P1-A1 / P1-A2:** Demon Outfits needs Annihilator + Demon Helmet + Demon Oak (all in P1-A1); The Pits of Inferno is a prerequisite of The Inquisition (both in P1-A2). The two batches are independent of each other.';
$md[] = '- **P1-B1 before P1-B2:** New Frontier and Children of the Revolution gate Wrath of the Emperor.';
$md[] = '- **P2-G1 before P2-G2:** Galthen needs The Order of the Lion and the Bounac NPCs.';
$md[] = '- **P0-H1 before P2-I1:** Too Hot to Handle needs Bigfoot\'s Burden.';
$md[] = '- **P2-J3 (Marapur) before any Primal Ordeal part that needs Within the Tides.**';
$md[] = '- **Map work (RME or a map import, owner exception) is needed for:** P0-B (if Blue Valley parts a monk needs are missing), P0-G (Roshamuul floor-6 piece / stairs), P2-H2 (Book World), P2-I1 (Kazordoon crypts z15), P2-F (Nimmersatt entry), P3-C1 (Temporal Tides), P3-C2 (Norcferatu), P3-C4 (The Cube). Lua map fixes (items, aids, teleports at startup) are enough for P0-A1, P0-E, P0-F, P0-K, P1-G1, P2-C2.';
$md[] = '';
// map/npc section
$md[] = '## 8. Quests that need missing map areas or NPC villages';
$md[] = '';
$md[] = '| Area (G-mapspace / map.dat) | What is missing | Quests blocked |';
$md[] = '|---|---|---|';
$areas = [
 ['Blue Valley (Quirefang, area 507)', '67% of floor-7 land present, floor-6 part missing', 'The Way of the Monk (P0) - check whether shrines/teleports a monk needs are in the missing part'],
 ['Upper Roshamuul floor 6 (33568-33655,32264-32327)', 'floor-6 piece missing; 36 ruined stairs without destinations (MAP-003)', 'Roshamuul Quest (P0), Dream Warden outfit'],
 ['Nargor floor 6 (31896-31935,32800-32903)', 'floor-6 piece missing', 'The Shattered Isles (P0) - check impact'],
 ['Norcferatu Fortress + Dungeons (Zao, area 511)', '7% present; dungeons z10-15 missing; Anaztassja Moroia', 'Bloody Tusks (P3)'],
 ['Temple of Light (Thais region, area 293)', '0% present; NPC Lucius', 'unclear (The Lightbearer world quest names Lucius) - needs a human check'],
 ['Temporal Tides (33328,30986,15)', 'underground spot missing; NPC MUD', '25 Years of Tibia + Formal Dress (P3)'],
 ['Grotto of the Lost / Dwelling of the Forgotten (z15)', 'underground missing; GNOPS NPCs', 'Too Hot to Handle (P2)'],
 ['The Cube (33824-33938,32496-32525,z14)', 'underground missing', 'Opticording Sphere / Mysterious Ornate Chest (P3)'],
 ['Book World (32541,32519,8)', 'NPC spot without tile; Book World NPCs', 'Between the Lines + Illuminator (P2)'],
 ['The Dark Void (32888,31534,10)', 'missing tile; Dread Guardian', 'Devovorga\'s Essence (P3), Rise of Devovorga (out of scope)'],
 ['Boss Lairs (z15, 64% present)', 'Yselda, Cheaty, Rascalio, wounded Atui, Gnomish Operatives', 'Adventures of Galthen, 20 Years a Cook, Podzilla, Primal Ordeal'],
 ['Nimmersatt\'s Breeding Ground entry (33259,31421,15)', 'unreachable; trashcan 44563 unscripted (LP L315(2))', '20 Years a Cook (P2), Moon Hunt closed'],
 ['Zao A Sleeping Dragon (33242,31213,10)', 'CipSoft NPC spot without tile (our NPC may stand elsewhere)', 'Wrath of the Emperor / The Spirit Will Get You (P1) - check'],
 ['Thais underground: Eclesius (32291,32294,10), Lorenzo, Ghost Captain', 'NPC spots without tiles', 'The Scatterbrained Sorcerer (P2); Lorenzo/Ghost Captain unknown'],
 ['City undergrounds: Alberto (Kazordoon z12), Emilio (Edron Castle z9), Fabiana (Rathleton z9), Agostina (Ankrahmun z10)', 'NPC spots without tiles', 'probably No Rest for the Wicked / Azzilon events (P2) - unconfirmed'],
 ['Dawnport: Menesto (32076,31846,13)', 'spot without tile; NPC not placed', 'Tutorial (P0, owner decision)'],
 ['Oskayaat (Tiquanda)', 'crack "too narrow" (MAP-015, map edit); 5 NPCs without files', 'Grimvale Quest - Paradise Lost part (not covered by any batch; see section 11)'],
];
foreach ($areas as $a) $md[] = '| '.$a[0].' | '.$a[1].' | '.$a[2].' |';
$md[] = '';
$md[] = '| NPC village / pack (no NPC files) | Count | Source available | Quests blocked |';
$md[] = '|---|---:|---|---|';
$packs = [
 ['Bounac (Vandura)', '21-24', 'Crystal 4.1.7 has 13 (Innkeeper Alphonse, Bounac Guard, Dal, Evrard(+the Miller), Fitzmaurice, Fral, Jehan, Kesar the Younger, Kesar\'s Valet, Onfroi, Wes); Lesh the Seer in main; John the Carpenter nowhere', 'The Order of the Lion, Adventures of Galthen, Royal Bounacean Advisor'],
 ['Marapur (Silvertides, Moonfall)', '11', 'none', 'Within the Tides (+ part of Primal Ordeal)'],
 ['Rascacoon + Kilmaresh coast', '10', 'none', 'A Pirate\'s Tail (village part), Rascoohan, Kilmaresh (Taya)'],
 ['Candia + Chocolate Mines + Dessert Dungeons (Feyrist)', '14', 'none', 'Threatened Dreams - Sweet Dreams (13.40)'],
 ['Dream Labyrinth (Feyrist)', '13', 'none', 'unclear - probably Threatened Dreams/Dream Courts extensions (needs a human check)'],
 ['Book World (Edron)', '8', 'Quill (4.1.7), Omniphant (main)', 'Between the Lines'],
 ['Azzilon events (Edron)', '7-8', 'Ortelio, The Forgemaster (4.1.7)', 'No Rest for the Wicked, Fiend Slayer'],
 ['Ingol / Deeper Ingol (Roshamuul)', '9', 'none', 'The Cradle of Monsters'],
 ['Podzilla Maw / Stalk (Oramond)', '4-5', 'none', 'Podzilla, Rootwalker'],
 ['Kazordoon crypts (Antrum, Grotto, Dwelling, THtH)', '8', 'none', 'Too Hot to Handle'],
 ['Vengoth Mountain Caves + Norcferatu', '6', 'Anaztassja Moroia, an orchish ancestor spirit (4.1.7)', 'Bloody Tusks'],
 ['Oskayaat', '5', 'none', 'Grimvale Quest - Paradise Lost'],
 ['20 Years a Cook cast', '3', 'none (The Draccoon, Cheaty, Secretive Rascoohan)', '20 Years a Cook, Draccoon Herald'],
];
foreach ($packs as $p) $md[] = '| '.implode(' | ', $p).' |';
$md[] = '';
$md[] = 'Unspawned NPC files with a quest role (cheap to place): A Fading Memory (Blood Brothers), A Frog + Grodrik (Scatterbrained Sorcerer), Jimmy (Top of the City), Gnominer (Primal Ordeal), Salbra/The Destiny Seer/Willow (Isle of Destiny, parallel chat), Menesto (Tutorial).';
$md[] = '';
// seasonal / world changes
$md[] = '## 9. Seasonal events and world changes';
$md[] = '';
$md[] = 'Our event calendar (`deploy/EVENT-CALENDAR.md`, `data/json/eventscheduler/events.json`) runs only rate weekends, Holiday Double XP, the Full Moon and Feroxa. No seasonal world quest runs. `scripts/world_changes/` runs Fury Gates, Nightmare Isles, Oriental Trader, Their Master\'s Voice, the Grimvale respawn event and NPCs by day time.';
$md[] = '';
$md[] = '| Quest | Category | Status | Runs on our server | Note |';
$md[] = '|---|---|---|---|---|';
foreach ($rows as $r) if (in_array($r['category'], ['seasonal','world change','mini world change'])) $md[] = '| '.cell($r['title']).' | '.$r['category'].' | '.$r['status'].' | '.$r['runs_on_our_server'].' | '.short($r['notes'] ?: $r['evidence'], 120).' |';
$md[] = '';
$md[] = 'Opportunity: **Winterlight Solstice** - the island map (`world/annual_events/winterlight_solstice/island.otbm`) and the Percht monsters are in the datapack, but nothing loads them. Real Tibia runs it from mid-December (our launch month); it would give the six Percht sleigh mounts and the Percht Raider outfit, which have no source today. Owner decision.';
$md[] = '';
// crystal summary
$md[] = '## 10. Crystal Server comparison (lead, not proof)';
$md[] = '';
$md[] = 'Where Crystal is clearly larger (likely more complete), by quest:';
$md[] = '';
$md[] = '| Quest | Crystal | Ours | Use |';
$md[] = '|---|---|---|---|';
$cl = [
 ['A Pirate\'s Tail', '4.1.7 a_pirates_tail_quest 23 files / 1,934 lines (tentacles, Tentugly phases, Ratmiral, rum barrel)', '7 / 160', 'P1-I port (+ Canary PR #4135 after fixing its reward bug)'],
 ['Blood Brothers', '4.1.7 blood_brothers_quest 10 / 602 (PR #642/#652)', 'none (NPCs + log only)', 'P1-H port; check Vengoth castle objects first'],
 ['The Order of the Lion', '4.1.7 the_order_of_lion_quest 12 / 469 + Bounac NPCs', '5 / 231, no NPCs', 'P2-G1'],
 ['No Rest for the Wicked', '4.1.7 no_rest_for_the_wicked 8 / 260 (Doomforge teleport, minibosses, rewards)', '1 / 27 (lever)', 'P2-H1'],
 ['Rotten Blood', '4.1.7 12 / 802; main 26 / 2,159 (main may use 15.2x ids)', '9 / 358 (levers)', 'P2-E: prefer 4.1.7'],
 ['Shadows of Yalahar', 'main shadows_of_yalahar_quest 9 / 667 (PR #906)', 'none', 'P2-A'],
 ['The Isle of Evil', 'main the_isle_of_evil_quest 6 / 242 (PR #919; mission 4 needs C++ #915)', 'none', 'P2-A, Lua timer instead of #915'],
 ['Threatened Dreams', '4.1.7 16 / 749 (+ swan feather cloak) vs main 17 / 773', '12 / 658', 'P0-M diff (Crystal #744/#595)'],
 ['The Way of the Monk', '4.1.7 4 / 177 (blue valley teleports, dawnport shrines)', '3 / 150', 'P0-B diff'],
 ['Forgotten Knowledge', '4.1.7 44 / 2,303', '43 / 1,937', 'P0-H2 diff'],
];
foreach ($cl as $c) $md[] = '| '.implode(' | ', $c).' |';
$md[] = '';
$md[] = 'Not better or basics only: 25 Years of Tibia (Lord Retro basics), Between the Lines (Book World teleporter only), A Piece of Cake (needs map work), candia_bosses (Sugar Daddy lever only). **Ours is larger** than Crystal for Grave Danger (25/1,735 vs 19/856), Grimvale (14/885 vs 10/519, our An Ancient Feud), Feaster of Souls (14/621 vs 11/534) and, slightly, Hero of Rathleton, Cradle of Monsters (Vasko), Primal Ordeal and the Spike tasks. Most other folders are near-identical copies (same Canary/OTServBR origin), so Crystal\'s value there lies in individual PRs (H4 s7), not folder size. Crystal has no folder at all for 20 Years a Cook, Too Hot to Handle, Within the Tides (beyond marapur basics), Podzilla, Cradle (beyond mission 1), Bloody Tusks (log/storages only in 4.1.7), Kissing a Pig, Loose Ends, Repenters, Scatterbrained, the missing Tibia Tales, world changes and seasonal quests (except A Piece of Cake in main).';
$md[] = '';
// undecided
$md[] = '## 11. Things the register could not decide (need a human or a deep audit)';
$md[] = '';
$und = [
 'Whether every LIKELY OK row really works: 230 rows rest on static scans; 80+ classic chests are assumed to be map chests. Needs the P2-K chest audit and per-quest bot runs.',
 'Imbuement gating: real Tibia gates powerful imbuements behind FK/HoD/DD/Dream Courts; ours has `toggleImbuementShrineStorage = false` (all imbuements open). Keep (easier) or switch on (real)? If switched on, note a Canary bug: `imbuements.cpp:407` passes `getStorage() == -1` into `getStorageValue(...)` instead of comparing the result, so the check would not work as written.',
 'Real-Tibia entrance gates for areas that are open today (Feaster of Souls and Soul War check only level 250; Azzilon, Marapur, Falcon Bastion have no gate; LP L315(5) "decide in N4/N5").',
 'Dragon Slayer outfit: a real 13.21 quest reward, but STORE-AUDIT reserved it as a tournament/founder exclusive. Owner decision.',
 'Measuring Tibia (Discoverer outfit, 22 achievements) needs a map-exploration tracking system we lack - build one or leave it out.',
 'Menesto offline tutorial (Dawnport): build (needs a z13 tile) or keep Dawnport without it.',
 'Which seasonal world quests to run (Winterlight in December is ready on the map side; the others need NPCs and event code).',
 'Which world changes to run beyond the five that do (most are missing; Deeplings is broken).',
 'Our "Factions" quest log holds the Djinn greeting missions, while TibiaWiki lists "Factions" as the Dreamer\'s Challenge log. Check which is right for 15.11 before touching catalog 007.',
 'Paradox Tower reward exclusivity: chest.lua uses four separate reward storages (F-balance s9(2)); real Tibia allows two of four (H1). Verify on the map/teleports.',
 'Dead ids that may be obsolete rather than broken: Ferumbras boss teleports 24830-24836 + Shulgrax lever 34301, Koshei bag 40532, Oramond 35 aids + 7 uids, Beregar mine objects 50109-50199, First Dragon gems/plants 24891-24896, Kazordoon ore wagons 50245-50254. Needs a map look per id.',
 'Area/NPC attribution not confirmed: Temple of Light (0% on our map; which quest?), Dream Labyrinth NPCs, the city-underground NPCs Alberto/Emilio/Fabiana/Agostina/Lorenzo (probably Azzilon/NRftW), Oskayaat NPCs, Mystic Jaguar / Pegasus / Shellodon / Blazebringer / Phant mounts (which quest grants each in 15.11).',
 'Grimvale Quest - Paradise Lost (13.20: Oskayaat doors, training statues) is not designed by any chat and is not in a batch (it needs the Oskayaat map piece first, MAP-015). Add a batch once the map question is settled.',
 'Horse Station world change: horse rental seems always available (no trigger) - intended or not?',
 'Bakragore\'s Final Taint / promotion scrolls stay out by owner decision D38/D55 (not a canonical row; part of Rotten Blood).',
 'Krailos Quest scope: we only have the depot access movement; the real quest\'s missions (Grubokk\'s revolt and others) need a wiki pass before estimating.',
 'Rathleton Quest: the magistrate/voting flow was not traced (storage table empty) - may be partly in NPC dialogue.',
 'Treasure Island Quest and Hunting for Tokens: the wiki gives no clear reward/flow; check before building.',
];
foreach ($und as $u) $md[] = '- '.$u;
$md[] = '';
$md[] = '## 12. Side findings (for LAUNCH-PLAN.md, owner rule "track unfixed findings")';
$md[] = '';
$side = [
 'Canary imbuement storage check bug (`src/creatures/players/imbuements/imbuements.cpp:407`, inactive while the toggle is off).',
 'Rookgaard: Bear Room lever uid 1056 and Goblin Temple uids 14049/14050 are registered but on no map item (H2 dead_uid) - first-days content.',
 'Missing monster types used by quest finales/summons: Spark of Destruction2 (HoD), Slime Summon (Thalas), Lizard Dragon Priest2 (Chizzoron), Death Reaper (Shargon).',
 'Outfits with no grant whose quest code exists in part: Elementalist (storages + Broken Servant Sentry), Citizen of Issavi (Kilmaresh).',
 'Steal From Thieves chest aid 19910 is on no map item.',
 'The player changelog claims "every quest works" (H2) - contradicted by this register; adjust the wording before the launch.',
 'AUDIT-REPORT open quest items (MAP-003, Q2-027, Q1-030, Q1-020) are still not in LAUNCH-PLAN (H2) - this register lists them in P0-G, P0-E, P0-L2 and P3-A.',
];
foreach ($side as $s) $md[] = '- '.$s;
$md[] = '';
$md[] = '## 13. H2 units not matched to a canonical quest';
$md[] = '';
$md[] = implode(', ', $j['meta']['h2_units_not_matched']).'. (The Beginning = deprecated 8.2 tutorial; Moon Hunts = ours; soulpit = The Soul Pit system, not an H1 quest; edron_rope/extension_mota = helper scripts; Shards of Ancient Winters = a chest group without a TibiaWiki quest page in H1; The Mutated Pumpkin = Halloween creature.)';
$md[] = '';
$md[] = '## 14. Column guide (JSON/CSV)';
$md[] = '';
$md[] = '`n, id, title, category, type, version, level_required, level_recommended, region, real_quest_log, impact_rank, impact_note, our_units, h2_guess, match_confidence, our_quest_log, status, evidence, blockers, key_npc_check, crystal, crystal_larger, external_refs, rewards_at_stake, reward_tags, tier, next_action, effort, effort_hours_guess, batch, parallel_chat, runs_on_our_server, notes, wiki_url` (JSON also: `our_units_matched_h2`, `access_grants`, `implemented_date`, `effort_hours_if_built_later`). Next actions: VERIFY (bot run), FIX, PORT (from Crystal/Canary), BUILD, MAP, NPC, QL (Quest Log), DEFER.';
file_put_contents($out, implode("\n", $md)."\n");
echo "wrote $out (".strlen(implode("\n", $md))." bytes)\n";
