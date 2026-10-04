<?php
$j = json_decode(file_get_contents($argv[1]), true);
$a = []; $tests = 0;
foreach ($j['quests'] as $q) if (!$q['quest_log_present'] && $q['script_files_in_folder'] >= 3) $a[] = $q['name'] . ' (' . $q['script_files_in_folder'] . ')';
echo count($a) . ": " . implode('; ', $a) . "\n";
$g = [];
foreach ($j['quests'] as $q) $g[$q['guess']][] = $q['name'];
foreach ($g as $k => $v) if ($k !== 'complete*') echo "$k (" . count($v) . "): " . implode('; ', $v) . "\n";
$m = 0; foreach ($j['quests'] as $q) $m += $q['tibiaot_markers_in_scripts'] > 0 ? 1 : 0; echo "units with TibiaOT markers in scripts: $m\n";
