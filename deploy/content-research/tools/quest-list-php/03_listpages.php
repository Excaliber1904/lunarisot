<?php
require __DIR__ . '/lib.php';
$t = page_texts(['Quests', 'Access Quests', 'Template:Infobox Quest', 'Template:Infobox Quest/doc', 'Tibia Tales', 'Friends and Traders', 'The Ultimate Challenges', 'World Changes', 'Mini World Changes', 'Updates', 'Exchange Quests'], $red, $miss);
@mkdir(WORK . '/pages');
foreach ($t as $title => $c) {
    file_put_contents(WORK . '/pages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $title) . '.txt', $c);
    echo "$title: " . strlen($c) . "\n";
}
print_r($red); print_r($miss);
// categories containing "quest"
$cats = [];
$cont = null;
do {
    $p = ['action' => 'query', 'list' => 'search', 'srsearch' => 'quest', 'srnamespace' => 14, 'srlimit' => 500, 'srwhat' => 'title'];
    if ($cont) $p['sroffset'] = $cont;
    $j = api_get($p);
    if (isset($j['error'])) { print_r($j['error']); break; }
    foreach ($j['query']['search'] as $s) $cats[] = $s['title'];
    $cont = $j['continue']['sroffset'] ?? null;
} while ($cont && $cont < 2000);
echo "Categories with quest in title (search): " . count($cats) . "\n" . implode("\n", $cats) . "\n";
