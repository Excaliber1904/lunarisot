<?php
// H3 master quest register builder (research only; reads scratchpad + repo read-only)
error_reporting(E_ALL);
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/';
$W = $R.'H3-work/';
$h1 = json_decode(file_get_contents($R.'H1-quests.json'), true);
$h2 = json_decode(file_get_contents($R.'H2-coverage.json'), true);
$folders = json_decode(file_get_contents($W.'folders.json'), true);

// ---------- curation ----------
$cur = [];
foreach (['curation-1.txt','curation-2.txt','curation-3.txt'] as $cf) {
  foreach (file($W.$cf) as $ln) {
    $ln = rtrim($ln, "\r\n");
    if ($ln === '' || $ln[0] === '#') continue;
    $parts = explode(' || ', $ln, 2);
    if (count($parts) < 2) { fwrite(STDERR, "BAD LINE: $ln\n"); continue; }
    $title = trim($parts[0]);
    $f = [];
    foreach (explode(' | ', $parts[1]) as $kv) {
      $p = strpos($kv, '=');
      if ($p === false) { fwrite(STDERR, "BAD KV in $title: $kv\n"); continue; }
      $f[trim(substr($kv, 0, $p))] = trim(substr($kv, $p+1));
    }
    if (isset($cur[$title])) fwrite(STDERR, "DUP: $title\n");
    $cur[$title] = $f;
  }
}

// batch remap (splits)
$batchRemap = [
  'No Rest for the Wicked Quest'=>'P2-H1', 'Fiend Slayer Outfits Quest'=>'P2-H1',
  'Between the Lines Quest'=>'P2-H2', 'Illuminator Outfits Quest'=>'P2-H2',
  'Too Hot to Handle Quest'=>'P2-I1', 'War Against the Hive Quest'=>'P2-I2', 'Insectoid Outfits Quest'=>'P2-I2',
  'The Cradle of Monsters Quest'=>'P2-J1', 'Podzilla Quest'=>'P2-J2', 'Rootwalker Outfits Quest'=>'P2-J2', 'Within the Tides Quest'=>'P2-J3',
  '25 Years of Tibia Quest'=>'P3-C1', 'Formal Dress Outfits Quest'=>'P3-C1', 'Bloody Tusks Quest'=>'P3-C2', 'Mystery of the Valley Quest'=>'P3-C3', 'Opticording Sphere Quest'=>'P3-C4',
];
$splits = [
  'P0-A1' => ['Bear Room Quest','Captain Iglues Treasure Quest','Citizen Outfits Quest on Rook','Combat Knife Quest','Doublet Quest','Dragon Corpse Quest','Druid Outfits Quest on Rook','Goblin Temple Quest','Katana Quest','Minotaur Hell Quest','Pick Quest','Present Quest','Rapier Quest','Short Sword Quest','Small Health Potion Quest','Studded Legs Quest','Studded Shield Quest','The Rookie Guard Quest'],
  'P0-A2' => ['Dawnport Quest','Tutorial'],
  'P0-C1' => ['The Djinn War - Efreet Faction','The Djinn War - Marid Faction','The Blessed Stake Quest','The Mermaid Marina Quest','The Sweaty Cyclops Quest'],
  'P0-C2' => ['The Travelling Trader Quest','The Postman Missions Quest','Killing in the Name of... Quest'],
  'P0-J1' => ['Soul War Quest','Revenant Outfits Quest'], 'P0-J2' => ['Feaster of Souls Quest','Poltergeist Outfits Quest'],
  'P0-L1' => ['The Secret Library Quest'], 'P0-L2' => ['Cults of Tibia Quest'],
  'P1-A1' => ['The Annihilator Quest','Demon Helmet Quest','The Demon Oak Quest','Demon Outfits Quest'],
  'P1-A2' => ['The Pits of Inferno Quest','The Inquisition Quest','Vampire Hunter Quest'],
  'P1-B1' => ['The New Frontier Quest','Tomes of Knowledge Quest','Unnatural Selection Quest','An Uneasy Alliance Quest','Warmaster Outfits Quest','Children of the Revolution Quest'],
  'P1-B2' => ['Wrath of the Emperor Quest','The Spirit Will Get You Quest','Wayfarer Outfits Quest'],
  'P1-F1' => ['The Thieves Guild Quest','Secret Service Quest','The White Raven Monastery Quest','Spike Tasks Quest'],
  'P1-F2' => ["Dreamer's Challenge Quest",'Elemental Spheres Quest','What a Foolish Quest'],
  'P1-F3' => ['The Ape City Quest','Liquid Black Quest','The Queen of the Banshees Quest'],
  'P1-F4' => ['The Hidden City of Beregar Quest','The Paradox Tower Quest','The First Dragon Quest','The Desert Dungeon Quest'],
  'P1-G1' => ['Oramond Quest','Rathleton Quest','Glooth Engineer Outfits Quest'],
  'P1-G2' => ['Dark Trails Quest','Hero of Rathleton Quest','Twenty Miles Beneath the Sea Quest'],
  'P2-B1' => ["A Father's Burden Quest",'Hot Cuisine Quest','Sea of Light Quest','The Gravedigger of Drefia Quest'],
  'P2-B2' => ["Rottin Wood and the Married Men Quest","Sam's Old Backpack Quest",'The Great Dragon Hunt Quest','The Lost Brother Quest','The Outlaw Camp Quest','The Tainted Souls Quest','Krailos Quest'],
  'P2-B3' => ['Kissing a Pig Quest','Loose Ends Quest','The Repenters Quest','The Scatterbrained Sorcerer Quest'],
  'P2-C2' => ['Machinery of War Quest','Nomads Land Quest','Research and Development Quest','Treasure Hunt Quest','Steal From Thieves Quest'],
  'P2-G1' => ['The Order of the Lion Quest'],
  'P2-G2' => ['Adventures of Galthen Quest','Ancient Aucar Outfits Quest','Royal Bounacean Advisor Outfits Quest'],
];
foreach ($splits as $bid => $ts) foreach ($ts as $tt) $batchRemap[$tt] = $bid;
$batchDefault = ['P0-A'=>'P0-A1', 'P0-C'=>'P0-C1', 'P0-J'=>'P0-J1', 'P0-L'=>'P0-L1', 'P1-A'=>'P1-A1', 'P1-B'=>'P1-B1', 'P1-F'=>'P1-F1', 'P1-G'=>'P1-G1', 'P2-B'=>'P2-B2', 'P2-C'=>'P2-C1', 'P2-G'=>'P2-G2'];
$batchHoursOverride = ['P2-K' => [10, 'batch estimate assumes one automated chest.lua audit plus visits'], 'P0-E' => [10, 'batch estimate includes the Quest Log lint and the 4 monster types done for other rows']];

// ---------- H2 units ----------
$units = [];
foreach ($h2['quests'] as $u) $units[$u['label']] = $u;
foreach ($h2['small_storage_only_quests'] as $u) $units[$u['label']] = $u;
$unitUsed = [];

// ---------- our NPCs ----------
$npcFiles = []; $spawn = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator('C:/Users/svega/TibiaOT/server/data-otservbr-global/npc', FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) if ($f->isFile() && str_ends_with($f->getFilename(), '.lua')) {
  $t = file_get_contents($f->getPathname(), false, null, 0, 800);
  if (preg_match('/local internalNpcName\s*=\s*"([^"]+)"/', $t, $m)) $npcFiles[strtolower($m[1])] = 1;
  $npcFiles[strtolower(basename($f->getFilename(), '.lua'))] = 1;
}
foreach (glob('C:/Users/svega/TibiaOT/server/data-otservbr-global/world/*npc*.xml') as $x) {
  preg_match_all('/name="([^"]+)"/', file_get_contents($x), $m);
  foreach ($m[1] as $n) $spawn[strtolower($n)] = 1;
}
$crystalNpc = [];
foreach (['C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-4.1.7/crystalserver-4.1.7/data-global/npc','C:/Users/svega/TibiaOT/reference/crystalserver/crystalserver-main/crystalserver-main/data-global/npc'] as $d) {
  $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($d, FilesystemIterator::SKIP_DOTS));
  foreach ($it as $f) if ($f->isFile() && str_ends_with($f->getFilename(), '.lua')) {
    $crystalNpc[strtolower(basename($f->getFilename(), '.lua'))] = 1;
    $t = file_get_contents($f->getPathname(), false, null, 0, 800);
    if (preg_match('/local internalNpcName\s*=\s*"([^"]+)"/', $t, $m)) $crystalNpc[strtolower($m[1])] = 1;
  }
}
function npcKey($n) { $n = preg_replace('/\s*\(.*?\)\s*/', '', $n); return [strtolower(trim($n)), strtolower(str_replace([' ', "'"], ['_', ''], trim($n)))]; }

// ---------- helpers ----------
function slug($t) { $s = strtolower($t); $s = str_replace(["'", '...'], ['', ''], $s); $s = preg_replace('/[^a-z0-9]+/', '-', $s); return trim($s, '-'); }
function ver($v) { if (preg_match('/^(\d+)\.(\d+)/', $v, $m)) return $m[1].'.'.$m[2]; return $v === '' ? '?' : $v; }
$effH = ['S'=>1, 'M'=>4, 'L'=>10, 'XL'=>20];
function clean($s) { $s = preg_replace('/(Image|File):[^;,]*?\.gif/i', '', $s); $s = preg_replace('/link=[^ ]+ /', '', $s); $s = preg_replace('/\s+/', ' ', $s); return trim($s, " ;,"); }
function fl($k, $name) { global $folders; return isset($folders[$k][$name]) ? $folders[$k][$name] : null; }

$catalogMissions = []; // tibia tales etc not needed beyond curation

$rows = []; $ids = []; $warn = [];
foreach ($h1['quests'] as $i => $q) {
  $t = $q['title'];
  $c = $cur[$t] ?? null;
  if (!$c) { $warn[] = "no curation: $t"; $c = []; }
  $id = slug(preg_replace('/ Quest$/', '', $t));
  if (isset($ids[$id])) $id .= '-'.$i;
  $ids[$id] = 1;
  // units
  $uText = $c['u'] ?? '-';
  $unitLabels = []; $ourFolders = []; $ourQL = [];
  foreach (preg_split('/;\s*/', $uText) as $part) {
    $lbl = trim(preg_replace('/\s*\(.*$/', '', $part));
    if (isset($units[$lbl])) {
      $unitLabels[] = $lbl; $unitUsed[$lbl] = 1;
      foreach ($units[$lbl]['folders'] as $fo) $ourFolders[$fo] = 1;
      foreach ($units[$lbl]['quest_log'] as $l) $ourQL[] = $l['name'].' ('.$l['missions'].' missions)';
    }
  }
  // quest log
  if (isset($c['ql'])) $ql = $c['ql'];
  elseif (($q['has_quest_log'] ?? '') !== 'yes') $ql = $ourQL ? 'n/a in real Tibia (ours has: '.implode('; ', $ourQL).')' : 'n/a (real Tibia has none)';
  else $ql = $ourQL ? 'yes: '.implode('; ', $ourQL) : 'no';
  // crystal comparison
  $cfList = isset($c['cf']) ? array_map('trim', preg_split('/;\s*|,\s*/', $c['cf'])) : array_keys($ourFolders);
  $oursF = 0; $oursL = 0; $c4F = 0; $c4L = 0; $cmF = 0; $cmL = 0; $cfound = [];
  $ourFolderNames = array_keys($ourFolders);
  foreach (array_unique(array_merge($cfList, $ourFolderNames)) as $fo) {
    if ($fo === '') continue;
    if ($x = fl('ours', $fo)) { if (in_array($fo, $ourFolderNames) || in_array($fo, $cfList)) { $oursF += $x['files']; $oursL += $x['lines']; } }
    if ($x = fl('c417', $fo)) { $c4F += $x['files']; $c4L += $x['lines']; $cfound['4.1.7'][] = $fo; }
    if ($x = fl('cmain', $fo)) { $cmF += $x['files']; $cmL += $x['lines']; $cfound['main'][] = $fo; }
  }
  $crystal = '';
  if ($cfound) {
    $parts = [];
    if (isset($cfound['4.1.7'])) $parts[] = '4.1.7 '.implode('+', $cfound['4.1.7'])." ($c4F f/$c4L l)";
    if (isset($cfound['main'])) $parts[] = 'main '.implode('+', $cfound['main'])." ($cmF f/$cmL l)";
    $crystal = implode('; ', $parts).'; ours '.($oursF ? "$oursF f/$oursL l" : 'none');
  } else $crystal = 'no Crystal folder';
  $cmax = max($c4L, $cmL);
  $crystalLarger = $cmax > 0 && ($oursL == 0 || $cmax > $oursL * 1.25 + 50);
  // key npcs
  $missingFile = []; $notSpawned = []; $inCrystal = [];
  foreach ($q['key_npcs'] as $n) {
    [$k1, $k2] = npcKey($n);
    $has = isset($npcFiles[$k1]) || isset($npcFiles[$k2]);
    if (!$has) { $missingFile[] = $n; if (isset($crystalNpc[$k1]) || isset($crystalNpc[$k2])) $inCrystal[] = $n; }
    elseif (!isset($spawn[$k1])) $notSpawned[] = $n;
  }
  $npcCheck = [];
  if ($missingFile) $npcCheck[] = 'no file: '.implode(', ', $missingFile).($inCrystal ? ' (Crystal has: '.implode(', ', $inCrystal).')' : '');
  if ($notSpawned) $npcCheck[] = 'file but no static spawn (may be Lua-placed): '.implode(', ', $notSpawned);
  // rewards
  $rw = $c['rw'] ?? clean($q['rewards']);
  if (strlen($rw) > 220) $rw = substr($rw, 0, 217).'...';
  $tags = array_values(array_intersect($q['tags'], ['outfit-reward','addon-reward','mount','access','imbuement','boss']));
  // category
  $cat = $c['cat'] ?? $q['type'];
  $catMap = ['world quest / seasonal event'=>'seasonal'];
  $cat = $catMap[$cat] ?? $cat;
  $runs = '';
  if (in_array($cat, ['seasonal','world change','mini world change'])) {
    $st0 = $c['st'] ?? '';
    $runs = $st0 === 'LIKELY OK' ? 'yes (script present)' : ($st0 === 'PARTIAL' ? 'partly (scripts present, verify)' : 'no');
    if ($cat === 'seasonal') $runs = 'no (not in events.json)';
  }
  $eff = $c['e'] ?? '?';
  $batch = $batchRemap[$t] ?? ($c['b'] ?? '-');
  $batch = $batchDefault[$batch] ?? $batch;
  $hours = $effH[$eff] ?? 0;
  $deferredHours = 0;
  if (str_starts_with($c['a'] ?? '', 'DEFER') || ($c['st'] ?? '') === 'OUT-OF-SCOPE') { $deferredHours = $hours; $hours = 0; }
  if ($batch === 'P2-K' || $batch === 'P1-C' && ($c['mc'] ?? '') === 'low') $hours = ($eff === 'S') ? 0.3 : $hours; // chest sweep rows
  if (str_contains($c['u'] ?? '', 'chest.lua') && ($c['a'] ?? '') === 'VERIFY' && $eff === 'S') $hours = 0.3;
  if (str_contains($c['u'] ?? '', 'map chest') && ($c['a'] ?? '') === 'VERIFY' && $eff === 'S') $hours = 0.3;
  $rows[] = [
    'n' => $i + 1,
    'id' => $id,
    'title' => $t,
    'category' => $cat,
    'type' => $q['type'],
    'version' => ver($q['implemented']),
    'implemented_date' => $q['implemented_date'],
    'level_required' => $q['level_required'],
    'level_recommended' => $q['level_recommended'],
    'region' => $q['location'],
    'real_quest_log' => ($q['has_quest_log'] === 'yes' ? 'yes'.($q['quest_log_entry'] && $q['quest_log_entry'] !== $t ? ' ('.$q['quest_log_entry'].')' : '') : 'no'),
    'impact_rank' => $q['top40_rank'] ?? null,
    'impact_note' => $q['top40_reason'] ?? $q['player_impact'],
    'our_units' => $uText,
    'our_units_matched_h2' => $unitLabels,
    'h2_guess' => implode('; ', array_map(fn($l) => $l.': '.($units[$l]['guess'] ?? 'small storage-only unit'), $unitLabels)),
    'match_confidence' => $c['mc'] ?? 'n/a',
    'our_quest_log' => $ql,
    'status' => $c['st'] ?? 'UNDECIDED',
    'evidence' => $c['ev'] ?? '',
    'blockers' => $c['bl'] ?? '',
    'key_npc_check' => implode('; ', $npcCheck),
    'crystal' => $crystal,
    'crystal_larger' => $crystalLarger,
    'external_refs' => $c['x'] ?? '',
    'rewards_at_stake' => $rw,
    'reward_tags' => $tags,
    'access_grants' => $q['access_grants'],
    'tier' => $c['t'] ?? '?',
    'next_action' => $c['a'] ?? '?',
    'effort' => $eff,
    'effort_hours_guess' => $hours,
    'effort_hours_if_built_later' => $deferredHours,
    'batch' => $batch,
    'parallel_chat' => $c['p'] ?? '',
    'runs_on_our_server' => $runs,
    'notes' => $c['n'] ?? '',
    'wiki_url' => $q['wiki_url'],
  ];
}
foreach ($cur as $t => $_) { $found = false; foreach ($h1['quests'] as $q) if ($q['title'] === $t) { $found = true; break; } if (!$found) $warn[] = "curation title not in H1: $t"; }

// ---------- batches ----------
$batchDefs = [
 'P0-A1' => ['Rookgaard start', 'Bot runs of every Rookgaard quest and chest; fix Bear Room lever uid 1056 and Goblin Temple uids 14049/14050 (Lua map fixes, or confirm another handler); Rookie Guard gaps (Asralius scene, Seymour placeholder line, mission 1 empty state). Run after or together with the parallel Isle of Destiny build (Rookgaard NPC lines and the Rookie Guard log point to it).', 'no RME (Lua map fixes)', 'Rookgaard NPC files, chest.lua Rookgaard groups, scripts/actions/rookgaard, catalog 042'],
 'P0-A2' => ['Dawnport start', 'Whole-island bot run of the Dawnport Quest (8 missions, vocation trial, Inigo path already fixed), Inigo level-10+ line; decide on the Menesto offline tutorial (spot 32076,31846,13 has no tile).', 'Menesto: needs a map tile (z13) or an owner decision to skip', 'dawnport/*, movements/others/dawnport_*, catalog 041'],
 'P0-B' => ['Monk path: The Way of the Monk + Blue Valley', 'Walk all 10 shrines on OUR map (Canary #4057: 3 unreachable), use the 15.11 shrine 6 place; diff Crystal 4.1.7 the_way_of_the_monk (blue valley teleports, dawnport shrines); check the 33% of Blue Valley that is missing and the floor-6 part.', 'mapaudit first; RME or a map import if Blue Valley pieces a monk needs are missing', 'the_way_of_the_monk/shrines.lua, scripts/blue_valley, Blue Valley NPCs'],
 'P0-C1' => ['Djinn factions + Friends and Traders', 'End-to-end bot runs of both Djinn factions (trade unlock, Factions log empty states) and the three Friends and Traders missions (Sweaty Cyclops forging trade, Mermaid Marina, Blessed Stake).', 'no', 'Djinn NPCs, catalogs 007/008/019/020'],
 'P0-C2' => ['Rashid, Postman, Paw and Fur', 'End-to-end bot runs: The Travelling Trader (Rashid weekday placement), The Postman Missions (Hall of Fame classic, cheaper boats), KitN boss rooms (3 flame positions on no tile; Canary #2730 Snapper count).', 'no', 'Rashid, Postman NPCs, Grizzly Adams, catalogs 011/024/027'],
 'P0-D' => ['Travel and access gates II (Explorer Society, Shattered Isles, Barbarian Test)', 'End-to-end bot runs of The Explorer Society (teleports, Calassa), The Shattered Isles (17 missions, reputation nil values; Nargor floor-6 gap), Barbarian Test.', 'Nargor floor-6 piece missing (check what players need)', 'catalogs 022/025/028; Liberty Bay/Svargrond NPCs'],
 'P0-E' => ['Known-bug sweep', 'Missing monster types (Spark of Destruction2 - HoD, Slime Summon - Ancient Tombs, Lizard Dragon Priest2 - WotE, Death Reaper - Dark Trails); Quest Log lint over all 54 catalogs (the 22 nil values: Bigfoot, Explorer Society, Shattered Isles, Postman, Factions, Dream Courts, White Raven, Spirithunters, OAQ, Lion\'s Rock, To Appease the Mighty, Grave Danger...); In Service of Yalahar 4th chest uid 30091 + demon teleports 4244/4245; Elemental Spheres aid 9029; Koshei bag aid 40532; Cults placeholders (Q1-024). Static checks first, then targeted bot checks.', 'ISoY 4th chest position needs real coordinates (TibiaMaps) - Lua map fix', 'monster/*, scripts/spells/monster/*, lib/core/quests/catalog/*'],
 'P0-F' => ['Kilmaresh repair + Grave Danger', 'Saideh\'s part (The Revenge of the Ogres), the 16 dead aids/uids (find real positions), Crowned Tree gift, Empress audience, Aspiring Oracle/Wanted/A Shark in Need check, Quest Log, Citizen of Issavi outfit; then Grave Danger verify (King Zelos team check, dead aids 36568/36569/14561, QL states). Crystal 4.1.7 kilmaresh as a lead.', 'dead hooks need map positions (Lua map fixes; RME only if tiles are missing)', 'kilmaresh_quest/*, grave_danger_quest/*, Storage.Quest.U12_20.*, Issavi NPCs'],
 'P0-G' => ['Roshamuul repair (MAP-003)', '36 ruined stairs destinations (TibiaMaps coordinates), resonance chamber positions, Upper Roshamuul floor-6 gap; then Roshamuul Quest + Dream Warden outfit verify.', 'yes: destinations + possibly the floor-6 piece (RME/map import or Lua teleports)', 'roshamuul_quest/*, movements/roshamuul, actions/roshamuul'],
 'P0-H1' => ['Gnome chain verify (Bigfoot\'s Burden + Dangerous Depths)', 'GM-boosted bot runs: Bigfoot\'s Burden recruitment + warzones 1-3 (nil QL states, crystal ids 35443), Dangerous Depths warzones 4-6, Makeshift Warrior outfit.', 'no', 'bigfoot_burden/*, dangerous_depth/*, gnome NPCs, Storage U9_60/U11_50'],
 'P0-H2' => ['Forgotten Knowledge + Heart of Destruction verify', 'Fix HoD (Spark of Destruction2, from P0-E) then GM-boosted runs of both chains; FK Q1-016 bosstiary credit. Note: imbuements are not quest-gated on our server.', 'no', 'forgotten_knowledge/*, heart_of_destruction/*'],
 'P0-J1' => ['Soul War', 'GM-boosted run of the Goshnar chain (taints, Ebb and Flow, megalomania), Quest Log, entrance gate decision (today level 250 only), Revenant outfit; compare Crystal #612/#875/#265/#131/#497 per mechanic.', 'no', 'soul_war/*, lib/quests/soul_war.lua'],
 'P0-J2' => ['Feaster of Souls', 'GM-boosted run of the 4 bosses, Brain Head spawn (Crystal #389, Canary #3479), Quest Log, entrance gate decision, Poltergeist outfit.', 'no', 'feaster_of_souls/*'],
 'P0-K' => ['Ferumbras\' Ascension', 'Check 7 boss teleport aids 24830-24836 + Shulgrax lever 34301 (dead on the map), Quest Log, GM run; Rift Warrior outfit.', 'dead aids: confirm obsolete or place by Lua', 'ferumbras_ascension/*'],
 'P0-L1' => ['The Secret Library', 'Forcefield to the Furious Scorpion (Canary #3259 / Crystal #318), Lokathmor/Ghulosh decision (Q3-021), ~30 unscripted objects (uids 1073-1100, portal aids 64020-64027), dead aids 4951/4901, Quest Log questlines (#3478), Oberon phases.', 'no', 'the_secret_library_quest/*'],
 'P0-L2' => ['Cults of Tibia', 'Misguided amulet pre-charge + client crash + kill counter + boss wall (Canary #3605, critical), Barkless/Leiden (#2066), Zarcorix rule (Q1-030), Quest Log placeholders (Q1-024), Fleshslicer spawn; read Crystal #787.', 'no', 'cults_of_tibia/*, catalog 038'],
 'P0-M' => ['Feyrist: Threatened Dreams + The Dream Courts', 'Dream Courts verify (+Crystal #749, Canary PR #4127 teleport test); Threatened Dreams side missions (Tooth Fairy, Grumpy Stone; Crystal #744/#595); Dream Warrior outfit. Sweet Dreams/Candia (13.40) stays P2 (no NPC files).', 'no', 'threatened_dreams/*, the_dream_courts_quest/*, Feyrist NPCs'],
 'P0-N' => ['Primal Ordeal + Rotten Blood levers verify', 'Primal Ordeal levers, hazard, Gnominer, QL; Rotten Blood boss levers (4 unscripted levers aid 54502-54505); Fire-Fighter outfit. Building the full Rotten Blood quest is P2-E.', 'no', 'primal_ordeal_quest/*, the_primal_ordeal/*, rotten_blood_quest/*'],
 'P1-A1' => ['Demon chain (Hall of Fame classics I)', 'Bot runs: The Annihilator, Demon Helmet, The Demon Oak, Demon Outfits (Avar Tar); Hall of Fame last-step triggers; The Ultimate Challenges log entries for Annihilator/Demon Oak.', 'no', 'the_annihilator, demon_oak, demon_helmet; Avar Tar, Oldrak'],
 'P1-A2' => ['Pits of Inferno + Inquisition (Hall of Fame classics II)', 'Bot runs: The Pits of Inferno (Bazir maze PR #4109), The Inquisition (no monk prize: Canary #4091 - real Tibia gives Monks a reward; needs a 10th chest), Vampire Hunter (+ its Inquisition log mission); Hall of Fame triggers.', 'no', 'the_pits_of_inferno_quest, the_inquisition_quest; Henricus, Storkus, the guards'],
 'P1-B1' => ['Zao opener (Hall of Fame classics III)', 'The New Frontier (Wyrdin fix: Canary #3447 / Crystal #645), Tomes of Knowledge, Unnatural Selection, An Uneasy Alliance (+QL), Children of the Revolution, Warmaster outfit.', 'no', 'the_new_frontier, children_of_the_revolution, unnatural_selection, an_uneasy_alliance; Farmine/Zao NPCs'],
 'P1-B2' => ['Wrath of the Emperor + The Spirit Will Get You', 'WotE fix (Chizzoron summon type, mission 1 lights; Crystal #952) and run; BUILD The Spirit Will Get You; Wayfarer addons.', 'A Sleeping Dragon spot (33242,31213,10) has no tile - check', 'wrath_of_the_emperor/*, Zao NPCs'],
 'P1-C' => ['Svargrond (Ice Islands, arena, minis)', 'Barbarian Arena (3 modes, Hall of Fame Warlord), The Ice Islands (Hjaern shard sale, jug Canary #3770), Norseman, Hunt for the Sea Serpent (bait sale), Formorgar Mines Hoist, Svargrond-area chest minis (Berserk/Mastermind/Waterskin/Lion Trophy/Frost Dragon/Formorgar/Skeleton/Inukaya/Sinatuki/Fishing Box).', 'no', 'svargrond_arena, the_ice_islands_quest, formogar_mine_hoist; Hjaern, Captain Haba, Halvar'],
 'P1-D' => ['Classic NPC addon quests I (Thais/Carlin/Venore NPCs)', 'Bot flows for Citizen, Hunter, Knight, Mage, Summoner, Warrior, Barbarian, Beggar, Nobleman, Wizard addons; OAQ log values (headgear value 11).', 'no', 'Outfit and Addon Quests catalog 012; NPCs Hanna, Lubo, Elane, Gregor, Morgan, Sam, Lynda, Myra, Zoltan, Trisha, Cornelia, Ajax, Bron, Hugo, Simon, Irmana, Lugri'],
 'P1-E' => ['Classic and later NPC outfits II', 'Druid, Oriental, Pirate, Shaman (QL value 2), Assassin, Afflicted, Elementalist (FIX: no grant found), Brotherhood, Nightmare, Crystal Warlord, Soil Guardian, Cave Explorer, Festive, Battle Mage, Falconer, Golden, Royal Costume.', 'no', 'catalog 012, storages U7_8.* / U9_1 / U11_x; NPCs Ceiron, Chondur, Hairycles, Duncan, Habdel, Gnomally, Gnommander, Dedoras, Walter Jaeger, Percybald'],
 'P1-F1' => ['Classic guild quests', 'The Thieves Guild (Crystal #617, beware #954), Secret Service, The White Raven Monastery (Isle of the Kings), Spike Tasks.', 'no', 'the_thieves_guild_quest, thieves_guild, secret_service, spike_tasks'],
 'P1-F2' => ['Edron/Thais classics', 'Dreamer\'s Challenge (+ which log: "Factions"), Elemental Spheres (+QL), What a Foolish Quest.', 'no', 'dreamers_challenge_quest, elemental_spheres, what_a_foolish_quest'],
 'P1-F3' => ['Tiquanda/Darama classics', 'The Ape City (Crystal #602), Liquid Black (+QL), The Queen of the Banshees.', 'no', 'the_ape_city, liquid_black, the_queen_of_the_banshees'],
 'P1-F4' => ['Kazordoon-area classics', 'The Hidden City of Beregar (cracks Canary #3534, mine objects), The Paradox Tower (reward exclusivity), The First Dragon (gems/plants aids), BUILD Desert Dungeon (Adrenius\' questions).', 'no', 'the_hidden_city_of_beregar, the_paradox_tower, the_first_dragon, desert_dungeon_quest'],
 'P1-G1' => ['Oramond + Rathleton', 'Oramond Quest (Dr Merlay letters, Emily, Henry; 35 aids + 7 uids registered but not on the map), Rathleton ranks/magistrate, Glooth Engineer outfit.', 'Oramond dead ids: real positions needed', 'oramond/*, movements/oramond/*; Oramond NPCs'],
 'P1-G2' => ['Dark Trails, Hero of Rathleton, Twenty Miles', 'Dark Trails (Death Reaper type, Jondrin necrometer sale, QL), Hero of Rathleton (QL, Glooth Glider blueprint), BUILD Twenty Miles Beneath the Sea (Mr Brandon\'s ring, Guardian "assist", Seacrest access).', 'Seacrest Grounds presence to check', 'dark_trails/*, hero_of_rathleton/*'],
 'P1-H' => ['Vengoth: Blood Brothers port', 'Port Crystal #642/#652 (all missions, Arthei, Armenius), check Vengoth castle objects on OUR map first, spawn A Fading Memory/Garzon/A Wandering Soul; Yalaharian outfits.', 'Vengoth castle map check (Crystal #642 needed a map update)', 'new blood_brothers folder, catalog 046, Yalahar/Vengoth NPCs'],
 'P1-I' => ['A Pirate\'s Tail bosses port', 'Port Tentugly/Ratmiral mechanics from Crystal 4.1.7 a_pirates_tail_quest + Canary PR #4135 (fix its phase-1 reward bug first); Krakoloss mount + familiar rewards; Rascoohan outfit. Rascacoon village NPCs stay P2.', 'no', 'a_pirates_tail/*'],
 'P1-J' => ['Pilgrimage of Ashes', 'BUILD the blessing-discount Tibia Tales mission (early-game utility).', 'no', 'catalog 031 (Tibia Tales numbering), blessing NPCs'],
 'P2-A' => ['Yalahar missing quests', 'PORT Shadows of Yalahar (Crystal main #906) and The Isle of Evil (Crystal #919; Lua timer instead of C++ #915), BUILD Top of the City (Jimmy).', 'Isle of Evil area presence to check', 'new folders; Milos/Boveas/Dreadeye/Scutty/Telas/Rapanaio/Jimmy NPCs'],
 'P2-B1' => ['Mid-size mainland quests verify', 'A Father\'s Burden, Hot Cuisine, Sea of Light, The Gravedigger of Drefia (+QL).', 'no', 'fathers_burden, hot_cuisine, sea_of_light, the_gravedigger_of_drefia'],
 'P2-B2' => ['Small mainland quests', 'Verify Rottin Wood (+QL), Sam\'s Old Backpack, The Great Dragon Hunt, The Outlaw Camp, The Tainted Souls; FIX The Lost Brother (asura mirror aid 12441); BUILD Krailos missions (Grubokk\'s revolt) + QL.', 'no', 'separate small folders; Adventurers Guild catalog 040'],
 'P2-B3' => ['Missing classic NPC quests', 'BUILD Kissing a Pig, Loose Ends (15.11 version, not the 15.24 Oblivis change), The Repenters (Ashari), The Scatterbrained Sorcerer (A Frog, Grodrik).', 'Scatterbrained: Eclesius\' CipSoft spot has no tile', 'new folders; NPC files exist'],
 'P2-C1' => ['Tibia Tales sweep: verify + log', 'Verify every Tibia Tales member we have; add Koshei, To Blind the Enemy, Tower Defence, Troll Sabotage to the log without gaps; fix nil values.', 'no', 'catalog 031 (also edited by the Ravenous Madness build - run after it lands)'],
 'P2-C2' => ['Tibia Tales sweep: missing missions', 'BUILD Machinery of War, Nomads Land, Research and Development, Treasure Hunt; FIX Steal From Thieves (chest aid 19910 not on the map).', 'Steal From Thieves chest position', 'catalog 031, new small scripts'],
 'P2-E' => ['Rotten Blood full quest', 'PORT from Crystal 4.1.7 rotten_blood_quest (main uses 15.2x ids), Pale Worm (Canary #3875), A Bloodshade/Altar NPCs, Quest Log, Decaying Defender; Bakragore\'s Final Taint stays out (D38/D55).', 'no', 'rotten_blood_quest/*'],
 'P2-F' => ['20 Years a Cook', 'BUILD with NPCs The Draccoon, Cheaty, Secretive Rascoohan (no source anywhere), Nimmersatt\'s Breeding Ground entry, Draccoon Herald outfit; reopen the Moon Hunt. 2-3 chats.', 'entry room 33259,31421,15 unreachable; Boss Lairs z15', 'new folder; Venore/Kazordoon NPCs'],
 'P2-G1' => ['Bounac pack I: The Order of the Lion', 'Import the Bounac village NPCs (Crystal 4.1.7 has 13 of them; Lesh the Seer only in main; John the Carpenter nowhere) and PORT the_order_of_lion_quest (12 files) + Quest Log.', 'Bounac village presence on our map to check (mapaudit BOX)', 'the_order_of_lion, new Bounac NPC files'],
 'P2-G2' => ['Bounac pack II: Adventures of Galthen', 'BUILD Galthen and the Lost Queen + City of Gold, Ancient Aucar and Royal Bounacean Advisor outfits; Yselda, Ahau\'s Dead Chamberlain, Captive Forest Fury have no source. XL, 2 chats.', 'Iksupan east strip exists; Boss Lairs z15 partial', 'adventures_of_galthen/*'],
 'P2-H1' => ['No Rest for the Wicked', 'PORT Crystal 4.1.7 no_rest_for_the_wicked (8 files), Azzilon NPCs (Ortelio, The Forgemaster from Crystal), gate decision, Fiend Slayer outfit.', 'city-underground NPC spots (Alberto, Emilio, Fabiana, Agostina, Lorenzo) have no tiles', 'no_rest_for_the_wicked/*'],
 'P2-H2' => ['Between the Lines', 'Book World map/teleports, NPCs, quest, Illuminator outfit. XL.', 'yes: Book World spot missing tile', 'new folder'],
 'P2-I1' => ['Too Hot to Handle', 'Kazordoon crypts z15 (missing on our map), GNOPS NPCs, quest, Eldritch Caskets. XL.', 'yes: Grotto of the Lost / Dwelling of the Forgotten z15', 'too_hot_to_handle_quest/*'],
 'P2-I2' => ['War Against the Hive + Insectoid outfits', 'BUILD Orockle\'s Hive tasks and the Insectoid outfit; Hive Born world change is P3.', 'no', 'new folder; Orockle'],
 'P2-J1' => ['The Cradle of Monsters (rest)', 'Missions 2+, apparatus puzzle, Ingol NPCs (no source anywhere), Lower Ingol access, Mutated Abomination mount. XL.', 'Deeper Ingol presence to check', 'cradle_of_monsters/*'],
 'P2-J2' => ['Podzilla', 'NPCs (no source), quest, Rootwalker outfit. XL.', 'Podzilla area presence to check', 'new folder'],
 'P2-J3' => ['Within the Tides (Marapur)', 'All 11 Marapur NPCs (no source), quest, gate decision, Giant Beaver mount. XL.', 'Marapur underground (Temple of the Moon Goddess) probably missing', 'marapur/*'],
 'P2-K' => ['Classic chest sweep', 'One automated audit of startup/tables/chest.lua (item at itemPos, uid/aid set at startup, reward once) plus bot visits of the map chests the table does not cover; ~80 classic chest quests.', 'no', 'startup/tables/chest.lua, quest_system1/2'],
 'P3-A' => ['World changes and mini world changes', 'Decide which to run; verify the four that run (Fury Gates, Nightmare Isles, Oriental Trader, Their Master\'s Voice) and Mage\'s Tower/Horse Station/Mummy\'s Curse; fix Deeplings (Q1-020).', 'Dark Void (Devovorga) missing', 'scripts/world_changes/*'],
 'P3-B' => ['Obscure minis', 'Asura Palace, Cartography 101, Hunting for Tokens, Treasure Island.', 'no', '-'],
 'P3-C1' => ['25 Years of Tibia', 'Temporal Tides map, MUD, Lord Retro, Formal Dress. XL.', 'yes', '-'],
 'P3-C2' => ['Bloody Tusks', 'Norcferatu Fortress + Dungeons map import, NPCs, Gloom Maw mount. XL.', 'yes', '-'],
 'P3-C3' => ['Mystery of the Valley', 'Three pieces, Lai NPC. L.', 'no', '-'],
 'P3-C4' => ['Opticording Sphere / The Cube', 'The Cube z14 map, walls of testimony. XL.', 'yes', '-'],
];
$batchRows = [];
foreach ($rows as $r) $batchRows[$r['batch']][] = $r;
$batches = [];
$tierOrder = ['P0'=>0,'P1'=>1,'P2'=>2,'P3'=>3];
foreach ($batchDefs as $bid => $d) {
  $rs = $batchRows[$bid] ?? [];
  $h = 0; $titles = []; $carried = [];
  foreach ($rs as $r) {
    $h += $r['effort_hours_guess'];
    $titles[] = $r['title'];
    $bt = substr($bid, 0, 2);
    if (isset($tierOrder[$r['tier']]) && $tierOrder[$r['tier']] > $tierOrder[$bt]) $carried[] = $r['title'].' ('.$r['tier'].')';
  }
  $hNote = '';
  if (isset($batchHoursOverride[$bid])) { $hNote = 'row sum '.round($h,1).' h; '.$batchHoursOverride[$bid][1]; $h = $batchHoursOverride[$bid][0]; }
  $batches[] = ['id'=>$bid, 'tier'=>substr($bid,0,2), 'title'=>$d[0], 'scope'=>$d[1], 'map'=>$d[2], 'shared_files'=>$d[3], 'quests'=>$titles, 'carried_lower_tier'=>$carried, 'hours_guess_sum'=>round($h,1), 'hours_note'=>$hNote];
}
foreach ($batchRows as $bid => $rs) if (!isset($batchDefs[$bid]) && !in_array($bid, ['-','PAR'])) $warn[] = "undefined batch $bid (".count($rs)." rows)";

// ---------- output ----------
$meta = [
  'generated' => '2026-10-04',
  'scope' => 'one row per canonical quest from H1 (358 quests <= client 15.11), matched to H2 coverage units',
  'sources' => ['H1-quests.json','H2-coverage.json + H2-work/*','H4-sources.md','G-mapspace.md + G-work/dat-areas-npcs.txt','F-balance.md s7','Crystal Server 4.1.7 + main reference copies','server/data-otservbr-global (read-only)'],
  'status_legend' => ['VERIFIED'=>'has an end-to-end bot test (whole quest)','LIKELY OK'=>'H2 complete* (or named implementation) with no red flag; NOT playtested','PARTIAL'=>'parts missing or an open red flag','BROKEN'=>'an open progression blocker','STUB'=>'only fragments (boss levers) of a larger quest','MISSING'=>'no trace in our datapack','OUT-OF-SCOPE'=>'seasonal/world event not running, removed, or needs a system we lack (reason in notes)'],
  'tier_legend' => ['P0'=>'before the beta (Sat 14 Nov 2026)','P1'=>'before the launch (Sat 12 Dec 2026)','P2'=>'first months after launch','P3'=>'later/optional'],
  'effort_legend' => 'guess: S <2 h (1 h; 0.3 h for a chest-sweep row), M 2-6 h (4 h), L 6-15 h (10 h), XL >15 h (20 h)',
  'warnings' => $warn,
];
$unmatched = array_values(array_diff(array_keys($units), array_keys($unitUsed)));
$meta['h2_units_not_matched'] = $unmatched;
file_put_contents($R.'H3-register.json', json_encode(['meta'=>$meta, 'quests'=>$rows, 'batches'=>$batches], JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE));

// CSV
$fh = fopen($R.'H3-register.csv', 'w');
fwrite($fh, "\xEF\xBB\xBF");
$cols = ['n','id','title','category','type','version','level_required','level_recommended','region','real_quest_log','impact_rank','impact_note','our_units','h2_guess','match_confidence','our_quest_log','status','evidence','blockers','key_npc_check','crystal','crystal_larger','external_refs','rewards_at_stake','reward_tags','tier','next_action','effort','effort_hours_guess','batch','parallel_chat','runs_on_our_server','notes','wiki_url'];
fputcsv($fh, $cols);
foreach ($rows as $r) {
  $line = [];
  foreach ($cols as $c) { $v = $r[$c]; if (is_array($v)) $v = implode('; ', $v); if (is_bool($v)) $v = $v ? 'yes' : 'no'; $line[] = $v; }
  fputcsv($fh, $line);
}
fclose($fh);
file_put_contents($W.'warnings.txt', implode("\n", $warn)."\nUNMATCHED H2 UNITS: ".implode(', ', $unmatched)."\n");
echo count($rows)." rows; ".count($warn)." warnings\n";
echo implode("\n", $warn)."\n";
echo "Unmatched H2 units: ".implode(', ', $unmatched)."\n";
