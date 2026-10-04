<?php
require __DIR__ . '/lib.php';
$subs = json_decode(file_get_contents(WORK . '/updates_subpages.json'), true);
$t = page_texts($subs, $red, $miss);
$map = [];
foreach ($t as $title => $c) {
    $p = parse_template($c, 'Infobox[ _]Update');
    if (!$p) continue;
    $ver = substr($title, strlen('Updates/'));
    $map[$ver] = [
        'implemented' => $p['implemented'] ?? $ver,
        'date' => plain($p['date'] ?? ''),
        'name' => plain($p['name'] ?? ''),
        'primarytype' => $p['primarytype'] ?? '',
        'secondarytype' => $p['secondarytype'] ?? '',
        'previous' => $p['previous'] ?? '',
        'next' => $p['next'] ?? '',
        'summary' => mb_substr(plain($p['summary'] ?? ''), 0, 400),
        'changelist_quests' => (function ($cl) {
            preg_match_all('/\[\[([^\]|]*(?:Quest|World Change)[^\]|]*)(?:\|[^\]]*)?\]\]/', $cl, $m);
            return array_values(array_unique($m[1]));
        })($p['changelist'] ?? ''),
    ];
}
// sort by date
uasort($map, function ($a, $b) { return strtotime($a['date'] ?: '1990-01-01') <=> strtotime($b['date'] ?: '1990-01-01'); });
file_put_contents(WORK . '/updates_map.json', json_encode($map, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
echo count($map) . " update infoboxes\n";
foreach ($map as $v => $m) if (preg_match('/^1[45]\./', $v)) echo "$v\t{$m['date']}\t{$m['name']}\t{$m['primarytype']}\t" . implode(', ', $m['changelist_quests']) . "\n";

