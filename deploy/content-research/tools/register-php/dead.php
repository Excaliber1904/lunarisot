<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/H2-work/';
$j = json_decode(file_get_contents($R.'mapcheck.json'), true);
$by = [];
foreach ($j['dead_aid'] as $d) { if ($d['dynamic']) continue; foreach ($d['files'] as $f) $by[$f][] = 'aid '.$d['aid']; }
foreach ($j['dead_uid'] as $d) { if ($d['dynamic']) continue; foreach ($d['files'] as $f) $by[$f][] = 'uid '.$d['uid']; }
ksort($by);
foreach ($by as $f=>$l) echo str_replace('data-otservbr-global/','',$f).": ".implode(', ', $l)."\n";
// unhandled near quest summary counts
$e = json_decode(file_get_contents($R.'extra.json'), true);
echo "\n== unhandled near quest (counts)\n";
foreach ($e['unhandled_near_quest'] as $k=>$v) echo "$k: ".count($v)."\n";
echo "\n== npc unplaced\n";
foreach ($e['npc_unplaced'] as $n) echo $n['name']." (kw ".$n['quest_kw'].", refs ".$n['storage_refs'].") ".implode(',', $n['ns'])."\n";
