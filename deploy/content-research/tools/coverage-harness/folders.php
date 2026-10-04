<?php
$j = json_decode(file_get_contents($argv[1]), true);
$f = [];
foreach ($j['quests'] as $q) foreach ($q['folders'] as $x) $f[] = $x;
echo implode("\n", $f);
