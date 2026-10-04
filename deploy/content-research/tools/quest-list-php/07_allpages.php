<?php
require __DIR__ . '/lib.php';
// All main-namespace titles that contain a slash (subpages) — we list everything and filter locally.
$out = [];
$cont = null;
$n = 0;
do {
    $p = ['action' => 'query', 'list' => 'allpages', 'aplimit' => 500, 'apnamespace' => 0, 'apfilterredir' => 'nonredirects'];
    if ($cont) $p['apcontinue'] = $cont;
    $j = api_get($p);
    foreach ($j['query']['allpages'] as $m) $out[] = $m['title'];
    $cont = $j['continue']['apcontinue'] ?? null;
    $n++;
} while ($cont);
file_put_contents(WORK . '/allpages_ns0.json', json_encode($out, JSON_UNESCAPED_UNICODE));
echo "$n calls, " . count($out) . " titles\n";
$sub = array_values(array_filter($out, fn($x) => strpos($x, '/') !== false));
file_put_contents(WORK . '/subpages_ns0.json', json_encode($sub, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
echo count($sub) . " subpages\n";
