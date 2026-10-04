<?php
$s = json_decode(file_get_contents($argv[1]), true);
$m = $s['monsters'];
foreach ($s['files'] as $p => $i) foreach ($i['create_monster'] as $n) if (!isset($m[strtolower($n)])) echo "createMonster(\"$n\") <= $p\n";
