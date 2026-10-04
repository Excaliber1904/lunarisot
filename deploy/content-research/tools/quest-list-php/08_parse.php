<?php
require __DIR__ . '/lib.php';
$cand = json_decode(file_get_contents(WORK . '/quest_candidates.json'), true);
$tree = json_decode(file_get_contents(WORK . '/cats.json'), true);
$all = json_decode(file_get_contents(WORK . '/allpages_ns0.json'), true);
$subs = json_decode(file_get_contents(WORK . '/subpages_ns0.json'), true);
$candSet = array_flip($cand['titles']);
// Category membership per page
$catOf = [];
foreach ($tree as $cat => $info) foreach ($info['pages'] as $p) $catOf[$p][] = str_replace('Category:', '', $cat);

$rows = [];
$noInfobox = [];
foreach ($cand['titles'] as $title) {
    $f = WORK . '/questpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $title) . '.txt';
    $c = is_file($f) ? file_get_contents($f) : '';
    $p = parse_template($c, 'Infobox[ _]Quest');
    if (!$p) { $noInfobox[] = $title; continue; }
    $name = trim(plain($p['name'] ?? ''));
    $isOverview = (strcasecmp(str_replace('_', ' ', $name), $title) == 0);
    // body after infobox (for later heuristics)
    $prefix = $title . '/';
    $sp = array_values(array_filter($subs, fn($s) => strpos($s, $prefix) === 0));
    $rows[$title] = [
        'title' => $title,
        'infobox_name' => $name,
        'is_overview' => $isOverview,
        'aka' => plain($p['aka'] ?? ''),
        'implemented' => trim(plain($p['implemented'] ?? '')),
        'premium' => strtolower(trim(plain($p['premium'] ?? ''))),
        'lvl' => plain($p['lvl'] ?? ''),
        'lvlnote' => plain($p['lvlnote'] ?? ''),
        'lvlrec' => plain($p['lvlrec'] ?? ''),
        'log' => plain($p['log'] ?? ''),
        'type_raw' => strtolower(trim(plain($p['type'] ?? ''))),
        'rookgaardquest' => strtolower(trim(plain($p['rookgaardquest'] ?? ''))),
        'transcripts' => strtolower(trim(plain($p['transcripts'] ?? ''))),
        'status' => plain($p['status'] ?? ''),
        'location' => plain($p['location'] ?? ''),
        'location_links' => links_in($p['location'] ?? ''),
        'reward' => plain($p['reward'] ?? ''),
        'reward_links' => links_in($p['reward'] ?? ''),
        'dangers' => mb_substr(plain($p['dangers'] ?? ''), 0, 600),
        'danger_links' => links_in($p['dangers'] ?? ''),
        'legend' => mb_substr(plain($p['legend'] ?? ''), 0, 400),
        'history' => mb_substr(plain($p['history'] ?? ''), 0, 300),
        'categories' => $catOf[$title] ?? [],
        'subpages' => $sp,
        'body_len' => strlen($c),
    ];
}
file_put_contents(WORK . '/parsed_raw.json', json_encode($rows, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
echo count($rows) . " with infobox; no infobox: " . implode(' | ', $noInfobox) . "\n";
echo "not overview (name mismatch): ";
foreach ($rows as $t => $r) if (!$r['is_overview']) echo "$t [{$r['infobox_name']}] | ";
echo "\n";
// quest-like titles not in candidate set
$ql = array_filter($all, fn($x) => strpos($x, '/') === false && !isset($candSet[$x]) && preg_match('/(Quest|World Change|Quests)$/', $x));
echo "\nQuest-like titles not in categories (" . count($ql) . "):\n" . implode("\n", $ql) . "\n";
// implemented values
$imp = [];
foreach ($rows as $r) $imp[$r['implemented']] = ($imp[$r['implemented']] ?? 0) + 1;
ksort($imp);
echo "\nimplemented values:\n";
foreach ($imp as $k => $v) echo "  [$k] $v\n";
$ty = [];
foreach ($rows as $r) $ty[$r['type_raw']] = ($ty[$r['type_raw']] ?? 0) + 1;
print_r($ty);
