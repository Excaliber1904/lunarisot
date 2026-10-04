<?php
require __DIR__ . '/lib.php';
$tree = json_decode(file_get_contents(WORK . '/cats.json'), true);
$rows = json_decode(file_get_contents(WORK . '/parsed_raw.json'), true);
$map = json_decode(file_get_contents(WORK . '/updates_map.json'), true);
echo "Tibia Tales members:\n" . implode(' | ', $tree['Category:Tibia Tales']['pages']) . "\n\n";
echo "Rookgaard members:\n" . implode(' | ', $tree['Category:Rookgaard Quests']['pages']) . "\n\n";
// Update changelist quest links not in our rows
$all = array_flip(json_decode(file_get_contents(WORK . '/allpages_ns0.json'), true));
$miss = [];
foreach ($map as $v => $m) foreach ($m['changelist_quests'] as $q) {
    $base = preg_replace('/[#\/].*$/', '', str_replace('_', ' ', $q));
    if (!isset($rows[$base])) $miss[$base][] = $v;
}
echo "Changelist quest links not in parsed rows:\n";
foreach ($miss as $q => $vs) echo "  $q (" . implode(',', array_unique($vs)) . ")" . (isset($all[$q]) ? ' [page exists]' : ' [no page/redirect]') . "\n";
$t = page_texts(['Djinn Quest', 'Star-room Demon Quest', 'World Quests', 'Paradise Lost Quest', 'Glooth Factory Quest', 'Make Believe Quest', 'Mini World Changes', 'Kingdom of Kormarak Quest', 'Adventurers Guild (Quest)', 'Illuminator Outfit Quest', 'Ravenous Madness Quest', 'Fields of Glory', 'Gnomegate', 'Blue Valley'], $red, $mm);
foreach ($t as $k => $c) { file_put_contents(WORK . '/pages/' . preg_replace('/[\\\\\/:*?"<>|]/', '_', $k) . '.txt', $c); echo "\n===== $k\n" . substr($c, 0, 600) . "\n"; }
print_r($red); print_r($mm);
