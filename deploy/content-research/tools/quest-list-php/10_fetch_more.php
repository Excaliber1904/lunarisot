<?php
require __DIR__ . '/lib.php';
$rows = json_decode(file_get_contents(WORK . '/parsed_raw.json'), true);
// 1) spoiler pages + all quest subpages
$want = [];
foreach ($rows as $t => $r) foreach ($r['subpages'] as $s) $want[] = $s;
echo count($want) . " quest subpages to fetch\n";
$suffix = [];
foreach ($want as $s) { $suf = substr($s, strpos($s, '/') + 1); $suffix[preg_replace('/\d+/', '#', $suf)] = ($suffix[preg_replace('/\d+/', '#', $suf)] ?? 0) + 1; }
arsort($suffix);
foreach (array_slice($suffix, 0, 40, true) as $k => $v) echo "  /$k: $v\n";
$t = page_texts($want, $red, $miss);
@mkdir(WORK . '/subpages');
foreach ($t as $k => $c) file_put_contents(WORK . '/subpages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $k) . '.txt', $c);
echo count($t) . " subpages fetched\n";
// 2) NPC list
$npcs = [];
foreach (category_members('Category:NPCs', 'page') as $m) $npcs[] = $m['title'];
file_put_contents(WORK . '/npcs.json', json_encode($npcs, JSON_UNESCAPED_UNICODE));
echo count($npcs) . " NPCs\n";
// 3) Quest Log page, Bosses list, Hunting places category
$t2 = page_texts(['Quest Log', 'Quest Tracker', 'Bosses', 'Hunting Places', 'Achievements'], $r2, $m2);
foreach ($t2 as $k => $c) file_put_contents(WORK . '/pages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $k) . '.txt', $c);
echo implode(', ', array_keys($t2)) . "\n";
// 4) Mounts and outfits categories for reward tagging
$mounts = []; foreach (category_members('Category:Mounts', 'page') as $m) $mounts[] = $m['title'];
$outfits = []; foreach (category_members('Category:Outfits', 'page') as $m) $outfits[] = $m['title'];
$bosses = []; foreach (category_members('Category:Bosses', 'page') as $m) $bosses[] = $m['title'];
$hunts = []; foreach (category_members('Category:Hunting Places', 'page') as $m) $hunts[] = $m['title'];
file_put_contents(WORK . '/lists.json', json_encode(compact('mounts', 'outfits', 'bosses', 'hunts'), JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE));
echo count($mounts) . " mounts, " . count($outfits) . " outfits, " . count($bosses) . " bosses, " . count($hunts) . " hunts\n";
