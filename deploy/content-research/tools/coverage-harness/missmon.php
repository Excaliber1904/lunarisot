<?php
$s = json_decode(file_get_contents($argv[1]), true);
$m = $s['monsters'];
$miss = [];
foreach ($s['files'] as $p => $i) {
  foreach (array_merge($i['create_monster'], $i['boss_names']) as $n) if (!isset($m[strtolower($n)])) $miss[$n][] = $p;
}
$regs = array_map(fn($l) => explode("\t", $l), file($argv[2], FILE_IGNORE_NEW_LINES));
foreach ($regs as $r) if (($r[1] ?? '') === 'bosslever') { $n = $r[2]; if (!isset($m[strtolower($n)])) $miss["LEVER:$n"][] = $r[0]; foreach (array_filter(explode(',', $r[8] ?? '')) as $mm) if (!isset($m[strtolower($mm)])) $miss["LEVERMON:$mm"][] = $r[0]; }
foreach ($miss as $n => $f) echo "$n  <=  " . implode(', ', array_unique($f)) . "\n";
