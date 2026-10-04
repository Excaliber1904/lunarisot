<?php
require __DIR__ . '/lib.php';
// Walk Category:Quests tree (depth 2) and record members per category.
$seen = [];
$queue = [['Category:Quests', 0]];
$tree = [];
while ($queue) {
    [$cat, $d] = array_shift($queue);
    if (isset($seen[$cat])) continue;
    $seen[$cat] = true;
    $mem = category_members($cat);
    $pages = []; $subs = [];
    foreach ($mem as $m) {
        if ($m['ns'] == 14) $subs[] = $m['title']; else $pages[] = $m['title'];
    }
    $tree[$cat] = ['depth' => $d, 'pages' => $pages, 'subcats' => $subs];
    echo str_repeat('  ', $d) . "$cat: " . count($pages) . " pages, " . count($subs) . " subcats\n";
    if ($d < 3) foreach ($subs as $s) $queue[] = [$s, $d + 1];
}
file_put_contents(WORK . '/cats.json', json_encode($tree, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
