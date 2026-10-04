<?php
$R = 'C:/Users/svega/AppData/Local/Temp/claude/C--Users-svega-TibiaOT/e2fb42fe-7ca5-4649-8011-2b18921a59ab/scratchpad/research/';
$j = json_decode(file_get_contents($R.'H3-register.json'), true);
$st = []; $tier = []; $x = [];
foreach ($j['quests'] as $r) { $st[$r['status']] = ($st[$r['status']] ?? 0) + 1; $tier[$r['tier']] = ($tier[$r['tier']] ?? 0) + 1; $x[$r['status']][$r['tier']] = ($x[$r['status']][$r['tier']] ?? 0) + 1; }
print_r($st); print_r($tier); print_r($x);
$th = [];
foreach ($j['batches'] as $b) { printf("%-6s %5.1fh %2d  %s%s\n", $b['id'], $b['hours_guess_sum'], count($b['quests']), $b['title'], $b['carried_lower_tier'] ? '  [carried: '.implode(', ', $b['carried_lower_tier']).']' : ''); $th[$b['tier']] = ($th[$b['tier']] ?? 0) + $b['hours_guess_sum']; }
print_r($th);
$cl = 0; foreach ($j['quests'] as $r) if ($r['crystal_larger']) { $cl++; echo "CRYSTAL LARGER: {$r['title']} :: {$r['crystal']}\n"; }
echo "crystal larger: $cl\n";
// rows with tier P0 but batch other tier
foreach ($j['quests'] as $r) { $bt = substr($r['batch'],0,2); if ($r['batch'] !== '-' && $r['batch'] !== 'PAR' && $bt !== $r['tier']) echo "tier/batch mismatch: {$r['title']} tier {$r['tier']} batch {$r['batch']}\n"; }
