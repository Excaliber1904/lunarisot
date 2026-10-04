<?php
require __DIR__ . '/lib.php';
$tree = json_decode(file_get_contents(WORK . '/cats.json'), true);
print_r($tree['Category:Quests']['pages']);
foreach (['Category:Friends and Traders', 'Category:The New Frontier Quest', 'Category:The Ultimate Challenges', 'Category:Partially Premium Quests'] as $c) { echo "$c: "; echo implode(' | ', $tree[$c]['pages']), "\n"; }
// Pages embedding the quest infobox
$out = [];
foreach (['Template:Infobox Quest', 'Template:Infobox_Quest'] as $tpl) {
    $cont = null;
    do {
        $p = ['action' => 'query', 'list' => 'embeddedin', 'eititle' => $tpl, 'eilimit' => 500, 'einamespace' => 0];
        if ($cont) $p['eicontinue'] = $cont;
        $j = api_get($p);
        if (isset($j['error'])) { print_r($j['error']); break; }
        foreach ($j['query']['embeddedin'] as $m) $out[$m['title']] = true;
        $cont = $j['continue']['eicontinue'] ?? null;
    } while ($cont);
    echo "$tpl: " . count($out) . "\n";
}
file_put_contents(WORK . '/embedded_infobox_quest.json', json_encode(array_keys($out), JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
// Union of overview pages
$ov = $tree['Category:Quest Overview Pages']['pages'];
$emb = array_keys($out);
echo "overview: " . count($ov) . " embedded: " . count($emb) . "\n";
echo "in overview not embedded: " . implode(' | ', array_diff($ov, $emb)) . "\n";
echo "embedded not in overview: " . implode(' | ', array_diff($emb, $ov)) . "\n";
