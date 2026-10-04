<?php
require __DIR__ . '/lib.php';
$tree = json_decode(file_get_contents(WORK . '/cats.json'), true);
$emb = json_decode(file_get_contents(WORK . '/embedded_infobox_quest.json'), true);
$titles = $tree['Category:Quest Overview Pages']['pages'];
foreach ($emb as $e) if (strpos($e, '/') === false) $titles[] = $e;
// other quest-ish category members that are not spoilers
foreach ($tree as $cat => $info) foreach ($info['pages'] as $p) if (strpos($p, '/') === false && strpos($p, 'User:') !== 0) $titles[] = $p;
$titles = array_values(array_unique($titles));
echo count($titles) . " candidate titles\n";
$t = page_texts($titles, $red, $miss);
@mkdir(WORK . '/questpages');
foreach ($t as $title => $c) file_put_contents(WORK . '/questpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $title) . '.txt', $c);
file_put_contents(WORK . '/quest_candidates.json', json_encode(['titles' => $titles, 'redirects' => $red, 'missing' => $miss], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
echo count($t) . " fetched; redirects " . count($red) . "; missing " . count($miss) . "\n";
// site stats
$j = api_get(['action' => 'query', 'meta' => 'siteinfo', 'siprop' => 'statistics']);
print_r($j['query']['statistics']);
