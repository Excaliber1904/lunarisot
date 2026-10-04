<?php
require __DIR__ . '/lib.php';
$t = page_texts(['Quests/Version', 'Template:Version Date', 'Template:Next Update', 'Updates/15.11', 'Updates/15.10', 'Updates/15.20', 'Updates/15.00', 'Updates/14.00', 'Template:Current Version', 'Template:Latest Version', 'Version Date', 'Template:Update'], $red, $miss);
foreach ($t as $title => $c) {
    file_put_contents(WORK . '/pages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $title) . '.txt', $c);
    echo "$title: " . strlen($c) . "\n";
}
print_r($red); print_r($miss);
// list Updates/ subpages
$out = [];
$cont = null;
do {
    $p = ['action' => 'query', 'list' => 'allpages', 'apprefix' => 'Updates/', 'aplimit' => 500, 'apnamespace' => 0];
    if ($cont) $p['apcontinue'] = $cont;
    $j = api_get($p);
    foreach ($j['query']['allpages'] as $m) $out[] = $m['title'];
    $cont = $j['continue']['apcontinue'] ?? null;
} while ($cont);
file_put_contents(WORK . '/updates_subpages.json', json_encode($out, JSON_PRETTY_PRINT));
echo count($out) . " Updates/ subpages\n";
echo implode(' | ', array_filter($out, fn($x) => preg_match('#Updates/1[3-9]#', $x))) . "\n";
