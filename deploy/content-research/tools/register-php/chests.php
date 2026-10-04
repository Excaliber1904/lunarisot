<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/H2-work/';
$j = json_decode(file_get_contents($R.'mapcheck.json'), true);
$c2000 = 0; $c2001=0; $byName = [];
foreach ($j['map_items'] as $m) {
  if ($m['aid'] == 2000) { $c2000++; $byName[$m['name']] = ($byName[$m['name']] ?? 0) + 1; }
  if ($m['aid'] == 2001) $c2001++;
}
echo "aid 2000 map chests: $c2000; aid 2001: $c2001\n";
arsort($byName); print_r(array_slice($byName,0,10));
// status of map items by map
$st = [];
foreach ($j['map_items'] as $m) { $st[$m['map']][$m['status']] = ($st[$m['map']][$m['status']] ?? 0) + 1; }
print_r($st['main'] ?? []);
