<?php
$m = json_decode(file_get_contents(__DIR__ . '/updates_map.json'), true);
foreach ($m as $v => $x) {
    if ($x['primarytype'] !== 'Patch' || preg_match('/^15\.1[0-2]/', $v))
        echo "$v\t{$x['date']}\t{$x['name']}\t{$x['primarytype']}\t" . implode(', ', $x['changelist_quests']) . "\n";
}
