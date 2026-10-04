<?php
// Build the canonical quest list (H1-quests.json) from cached wiki data.
require __DIR__ . '/lib.php';
$rows = json_decode(file_get_contents(WORK . '/parsed_raw.json'), true);
$pagecats = json_decode(file_get_contents(WORK . '/pagecats.json'), true);
$map = json_decode(file_get_contents(WORK . '/updates_map.json'), true);
$npcs = array_flip(json_decode(file_get_contents(WORK . '/npcs.json'), true));
$lists = json_decode(file_get_contents(WORK . '/lists.json'), true);
$bossSet = array_flip($lists['bosses']);
$mountSet = array_flip($lists['mounts']);
$huntSet = array_flip($lists['hunts']);
$qlinks = json_decode(file_get_contents(WORK . '/questlog_links.json'), true);
$inQuestLogPage = array_flip(array_values($qlinks));
$cur = file_exists(WORK . '/curation.php') ? require WORK . '/curation.php' : ['quests' => [], 'top' => []];

$access = array_flip(['A Pirate\'s Tail Quest', 'Between the Lines Quest', 'Bigfoot\'s Burden Quest', 'Blood Brothers Quest', 'Cults of Tibia Quest', 'Dangerous Depths Quest', 'Dark Trails Quest', 'Forgotten Knowledge Quest', 'Formorgar Mines Hoist Quest', 'Grimvale Quest', 'Hero of Rathleton Quest', 'In Service of Yalahar Quest', 'Killing in the Name of... Quest', 'Krailos Quest', 'Lion\'s Rock Quest', 'Liquid Black Quest', 'No Rest for the Wicked Quest', 'Rathleton Quest', 'Roshamuul Quest', 'Shadows of Yalahar Quest', 'Targuna Quest', 'The Ape City Quest', 'The Djinn War - Efreet Faction', 'The Djinn War - Marid Faction', 'The Dream Courts Quest', 'The Explorer Society Quest', 'The Hidden City of Beregar Quest', 'The Hunt for the Sea Serpent Quest', 'The Ice Islands Quest', 'The Inquisition Quest', 'The Isle of Evil Quest', 'The New Frontier Quest', 'The Order of the Lion Quest', 'The Pits of Inferno Quest', 'The Postman Missions Quest', 'The Secret Library Quest', 'The Shattered Isles Quest', 'The Thieves Guild Quest', 'The Travelling Trader Quest', 'The White Raven Monastery Quest', 'Threatened Dreams Quest', 'Tomes of Knowledge Quest', 'Twenty Miles Beneath the Sea Quest', 'Within the Tides Quest', 'Wrath of the Emperor Quest']);

function vnum($v) { // "15.11.abc" -> 15.11 ; "6.61-6.97" -> 6.61 ; "Pre-6.0" -> 5.99
    if (preg_match('/^(\d+)\.(\d+)/', $v, $m)) return (float)($m[1] . '.' . str_pad($m[2], 2, '0', STR_PAD_RIGHT));
    return null;
}
function vdate($v, $map) {
    if ($v === '') return '';
    $k = preg_replace('/\s*\(.*\)$/', '', $v);
    if (isset($map[$k])) return $map[$k]['date'];
    foreach ($map as $kk => $m) if (strpos($kk, $k . '.') === 0) return $m['date'];
    return '';
}
function era($vn, $v) {
    if ($vn === null) return 'Unknown (classic, pre-7.0 likely)';
    if ($vn < 7.0) return 'Classic (<= 6.x, 1997-2002)';
    if ($vn < 8.0) return '7.x (2002-2006)';
    if ($vn < 9.0) return '8.x (2007-2010)';
    if ($vn < 10.0) return '9.x (2011-2013)';
    if ($vn < 11.0) return '10.x (2013-2016)';
    if ($vn < 13.0) return '11.x-12.x (2016-2022)';
    if ($vn < 15.0) return '13.x-14.x (2022-2025)';
    return '15.x (2025)';
}
function firstint($s) { return preg_match('/(\d+)/', $s, $m) ? (int)$m[1] : null; }
function band($n) {
    if ($n === null) return 'unknown';
    if ($n < 50) return '0-49';
    if ($n < 100) return '50-99';
    if ($n < 200) return '100-199';
    if ($n < 300) return '200-299';
    if ($n < 600) return '300-599';
    return '600+';
}

$out = []; $post = []; $removed = []; $dropped = [];
foreach ($rows as $title => $r) {
    if ($title === 'Illuminator Outfit Quest') { $dropped[$title] = 'duplicate of Illuminator Outfits Quest'; continue; }
    $cats = $pagecats[$title] ?? $r['categories'];
    $impl = $r['implemented'];
    $implNote = '';
    if ($title === 'Newhaven Quest' && $impl === '') { $impl = '15.12.c7d92c'; $implNote = 'implemented field empty on wiki; Newhaven arrived with the Newhaven Update 15.12 (2025-10-21)'; }
    if ($title === 'Ravenous Madness Quest' && $impl === '') { $implNote = 'implemented field empty on wiki; page created 2024-09-15 and the quest has a Monk reward line (15.00+ edit) - present in 2024-2025 clients'; }
    $vn = vnum($impl);
    $date = vdate($impl, $map);
    $tr = $r['type_raw'];
    $deprecated = in_array('Deprecated', $cats) || stripos($r['status'], 'deprecat') !== false;
    $rook = in_array('Rookgaard Quests', $cats) || in_array($r['rookgaardquest'], ['yes', 'yes.']);
    $logField = trim($r['log']);
    $hasLog = ($logField !== '' && !in_array(strtolower($logField), ['no', '?']));
    $logName = $hasLog ? (strtolower($logField) === 'yes' ? $title : $logField) : '';
    if (!$hasLog && isset($inQuestLogPage[$title])) { $hasLog = true; $logName = $title . ' (per Quest Log page)'; }
    // classification
    $tags = [];
    $rewardL = strtolower($r['reward']);
    if (in_array($tr, ['outfit', 'addon']) || preg_match('/outfit quest/', $tr)) $tags[] = $tr === 'addon' ? 'addon' : 'outfit';
    if (preg_match('/\boutfits?\b/', $rewardL)) $tags[] = 'outfit-reward';
    if (preg_match('/addon/', $rewardL)) $tags[] = 'addon-reward';
    if (preg_match('/\(mount\)|\bmount\b|tame|taming|mounted|mounting/', $rewardL) || array_intersect($r['reward_links'], array_keys($mountSet))) $tags[] = 'mount';
    if (preg_match('/imbu/', $rewardL)) $tags[] = 'imbuement';
    if (preg_match('/\baccess\b|passage|permission|shortcut|enter /', $rewardL)) $tags[] = 'access';
    if (preg_match('/travel|teleport|boat|sail|carpet|dogsled|ship/', $rewardL)) $tags[] = 'travel';
    if (preg_match('/trade with|ability to buy|ability to sell|deal with|purchase/', $rewardL)) $tags[] = 'npc-trade';
    if (preg_match('/achievement/', $rewardL)) $tags[] = 'achievement';
    $bossDanger = array_values(array_filter($r['danger_links'], fn($l) => isset($bossSet[$l])));
    if (preg_match('/\bboss/', $rewardL) || count($bossDanger) >= 1) $tags[] = 'boss';
    if (in_array('Tibia Tales', $cats) || $logField === 'Tibia Tales') $tags[] = 'tibia-tales';
    if (strpos($logField, 'Adventurers Guild') !== false) $tags[] = 'adventurers-guild';
    if ($tr === 'exchange') $tags[] = 'exchange';
    if (preg_match('/daily|weekly|repeat|every time|each time/', $rewardL . ' ' . strtolower($r['legend']))) $tags[] = 'repeatable';
    if (isset($access[$title])) $tags[] = 'wiki-access-quest';
    $tags = array_values(array_unique($tags));

    if ($deprecated) $type = 'removed/deprecated';
    elseif ($tr === 'change') $type = 'world change';
    elseif ($tr === 'mwc') $type = 'mini world change';
    elseif (in_array($tr, ['event', 'task']) && $title !== 'The First Dragon Quest') $type = 'world quest / seasonal event';
    elseif ($rook) $type = 'Rookgaard/Dawnport (newbie island)';
    elseif (isset($access[$title])) $type = 'access quest';
    elseif (in_array($tr, ['outfit', 'addon'])) $type = 'outfit/addon quest';
    elseif (preg_match('/^achievements?\b/i', trim($r['reward'])) && strlen($r['reward']) < 60) $type = 'achievement-only';
    elseif ($hasLog && !in_array('tibia-tales', $tags) && !in_array('adventurers-guild', $tags) && $logField !== 'The Ultimate Challenges' && $logField !== 'Friends and Traders') $type = 'main quest';
    else $type = 'mini/side quest';
    if ($title === 'No Rest for the Wicked Quest') $type = 'access quest';

    // key NPCs: count links to NPC pages in overview + spoiler
    $txt = @file_get_contents(WORK . '/questpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $title) . '.txt') ?: '';
    $sp = @file_get_contents(WORK . '/subpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $title . '/Spoiler') . '.txt') ?: '';
    preg_match_all('/\[\[([^|\]#]+)(?:#[^|\]]*)?(?:\|[^\]]*)?\]\]/', $txt . "\n" . $sp, $m);
    $cnt = [];
    foreach ($m[1] as $l) { $l = trim(preg_replace('/[\s\x{00A0}_]+/u', ' ', $l)); $l = ucfirst($l); if ($l === '...' || $l === '') continue; if (isset($npcs[$l])) $cnt[$l] = ($cnt[$l] ?? 0) + 1; }
    arsort($cnt);
    $keyNpcs = array_slice(array_values(array_unique(array_keys($cnt))), 0, 6);
    // hunting areas / bosses linked in reward or location
    $huntLinks = array_values(array_filter(array_merge($r['reward_links'], $r['location_links']), fn($l) => isset($huntSet[$l])));
    // access clauses
    $acc = [];
    foreach (preg_split('/(?<=[.;])\s+|,\s+(?=access|ability|permission|passage|possibility|server-wide|use of|being able)/i', $r['reward']) as $cl) {
        if (preg_match('/access|passage|permission|ability to|able to|possibility to|shortcut|use of|teleport|travel|trade with|enter /i', $cl)) $acc[] = trim($cl, " ,;.");
    }
    $lvlReq = firstint($r['lvl']);
    $lvlRec = firstint($r['lvlrec']);
    $eff = $lvlRec ?? $lvlReq;
    if ($lvlReq !== null && $lvlRec !== null && $lvlReq > $lvlRec) $eff = $lvlReq;
    $c = $cur['quests'][$title] ?? [];
    $rec = [
        'title' => $title,
        'implemented' => $impl,
        'implemented_date' => $date,
        'implemented_note' => $implNote,
        'era' => era($vn, $impl),
        'premium' => $r['premium'],
        'level_required' => $r['lvl'],
        'level_note' => $r['lvlnote'],
        'level_recommended' => $r['lvlrec'],
        'level_band' => band($eff),
        'location' => mb_substr($r['location'], 0, 220),
        'type' => $c['type'] ?? $type,
        'wiki_type_field' => $tr,
        'tags' => $tags,
        'has_quest_log' => $hasLog ? 'yes' : 'no',
        'quest_log_entry' => $logName,
        'rewards' => $c['rewards'] ?? mb_substr($r['reward'], 0, 300),
        'access_grants' => $c['access'] ?? ($acc ? implode('; ', array_slice($acc, 0, 4)) : ''),
        'key_npcs' => $c['npcs'] ?? $keyNpcs,
        'bosses_in_dangers' => array_slice($bossDanger, 0, 12),
        'hunting_areas_linked' => array_values(array_unique($huntLinks)),
        'subpages' => array_values(array_merge(array_map(fn($s) => substr($s, strlen($title)), $r['subpages']))),
        'transcripts' => $r['transcripts'] === 'yes' ? 'yes' : 'no',
        'player_impact' => $c['impact'] ?? '',
        'impact_score' => 0,
        'umbrella_page' => in_array($title, ['Tibia Tales', 'Exchange Quests']),
        'post_15_11_changes' => [],
        'aka' => $r['aka'],
        'categories' => array_values(array_filter($cats, fn($x) => !preg_match('/^(Version |Pages |General Statistics|Stubs|Review)/', $x))),
        'wiki_url' => 'https://tibia.fandom.com/wiki/' . str_replace(' ', '_', $title),
    ];
    // impact score heuristic (for ordering)
    $s = 0;
    if (in_array('wiki-access-quest', $tags)) $s += 5;
    if (in_array('access', $tags)) $s += 3;
    if (in_array('imbuement', $tags)) $s += 4;
    if (in_array('mount', $tags)) $s += 2;
    if (in_array('outfit-reward', $tags) || in_array('outfit', $tags) || in_array('addon', $tags)) $s += 2;
    if (in_array('boss', $tags)) $s += 1;
    if (in_array('travel', $tags)) $s += 2;
    if (in_array('npc-trade', $tags)) $s += 2;
    if ($hasLog) $s += 1;
    if ($type === 'mini world change' || $type === 'world change' || $type === 'world quest / seasonal event') $s -= 2;
    $rec['impact_score'] = $c['score'] ?? $s;
    if ($rec['player_impact'] === '') {
        $bits = [];
        if (in_array('imbuement', $tags)) $bits[] = 'unlocks imbuements';
        if (in_array('access', $tags) || in_array('wiki-access-quest', $tags)) $bits[] = 'gates access (areas/NPCs/bosses)';
        if (in_array('travel', $tags)) $bits[] = 'travel/teleport route';
        if (in_array('npc-trade', $tags)) $bits[] = 'NPC trade unlock';
        if (in_array('mount', $tags)) $bits[] = 'mount';
        if (in_array('outfit', $tags) || in_array('addon', $tags) || in_array('outfit-reward', $tags)) $bits[] = 'outfit/addons';
        if (in_array('boss', $tags)) $bits[] = 'boss fight(s)';
        if (!$bits) $bits[] = $type === 'mini/side quest' || $type === 'Rookgaard/Dawnport (newbie island)' ? 'items/gold/exp only - low gating impact' : 'low gating impact';
        $rec['player_impact'] = implode('; ', $bits);
    }
    if ($deprecated) { $removed[$title] = $rec; continue; }
    if ($vn !== null && $vn > 15.11) { $post[$title] = $rec; continue; }
    $out[$title] = $rec;
}
ksort($out); ksort($post); ksort($removed);
// attach post-15.11 change notes (from Updates/* changelists) to in-scope quests
foreach (file(WORK . '/post_15_11_changes.txt', FILE_IGNORE_NEW_LINES) as $line) {
    $p = explode(' | ', $line, 3);
    if (count($p) < 3) continue;
    if (isset($out[$p[1]])) $out[$p[1]]['post_15_11_changes'][] = $p[0] . ': ' . $p[2];
}
if (isset($out['The Way of the Monk Quest'])) $out['The Way of the Monk Quest']['post_15_11_changes'][] = '15.24.95dcf3 (March 17, 2026): shrine 6 "Guidance" now sits on Targuna (a 15.24 island). The wiki spoiler revision of 2025-09-23 (our 15.11 era) places it on the Thais Peninsula. The other shrines were Thais, Tyrsung, Elvenbane, Empathy path, Tiquanda, Pits of Inferno, Black Serpent Dungeon, Barkless Cult Trial Zone and Kilmaresh Mountains (levels 6/20/30/40/50/70/100/110/150/275).';
// top-40 rank
foreach ($cur['top'] as $i => [$titles, $why]) foreach ($titles as $t) {
    if (isset($out[$t])) { $out[$t]['top40_rank'] = $i + 1; $out[$t]['top40_reason'] = $why; }
    else fwrite(STDERR, "top40 title not in scope: $t\n");
}
$meta = [
    'generated' => '2026-10-04',
    'source' => 'TibiaWiki (tibia.fandom.com) MediaWiki API: Category:Quest Overview Pages + pages embedding Template:Infobox Quest; Updates/* pages for version dates',
    'cutoff' => 'client 15.11 = builds 15.11.c5bf24 (2025-08-05) .. 15.11.9e5d3f (2025-10-14); first post-cutoff build 15.12.c7d92c Newhaven Update (2025-10-21)',
    'counts' => ['in_scope' => count($out), 'post_15_11' => count($post), 'removed_deprecated' => count($removed)],
    'notes' => ['premium is irrelevant for LunarisOT (all accounts premium) but kept as the wiki value', 'level_band uses recommended level (first number) or required level if higher', 'tags are heuristics from the wiki reward/danger text', 'key_npcs = NPC pages most linked from the overview + /Spoiler page (heuristic) unless curated'],
];
file_put_contents(dirname(WORK) . '/H1-quests.json', json_encode(['meta' => $meta, 'quests' => array_values($out), 'post_15_11' => array_values($post), 'removed_or_deprecated' => array_values($removed), 'dropped_duplicates' => $dropped], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
echo count($out) . " in scope, " . count($post) . " post-15.11, " . count($removed) . " removed\n";
$tc = [];
foreach ($out as $q) $tc[$q['type']] = ($tc[$q['type']] ?? 0) + 1;
print_r($tc);
