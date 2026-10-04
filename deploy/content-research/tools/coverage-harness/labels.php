<?php
$u = json_decode(file_get_contents($argv[1]), true);
$a = []; $b = 0;
foreach ($u as $x) { if ($x['folders'] || $x['quest_log']) $a[] = $x['label'] . '{' . implode('+', $x['folders']) . '}'; else $b++; }
echo count($a) . " main units, $b small units\n" . implode(' | ', $a) . "\n";
