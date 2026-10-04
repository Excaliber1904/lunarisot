<?php
ini_set('memory_limit', '2G');
$scan = json_decode(file_get_contents(__DIR__ . '/scan.json'), true);
$nsFiles = []; // ns => area => count files
$folderNs = [];
foreach ($scan['files'] as $path => $info) {
    $area = 'other';
    if (preg_match('#^data-otservbr-global/scripts/quests/([^/]+)/#', $path, $m)) { $area = 'quest:' . $m[1]; }
    elseif (str_starts_with($path, 'data-otservbr-global/npc/')) $area = 'npc';
    elseif (str_starts_with($path, 'data-otservbr-global/scripts/')) $area = 'dp-scripts';
    elseif (str_starts_with($path, 'data/scripts/')) $area = 'core-scripts';
    elseif (str_starts_with($path, 'data-otservbr-global/lib/')) $area = 'dp-lib';
    elseif (str_starts_with($path, 'data-otservbr-global/startup/')) $area = 'startup';
    elseif (str_starts_with($path, 'data-otservbr-global/monster/')) $area = 'monster';
    else $area = 'core-lib';
    foreach ($info['ns'] as $ns => $c) {
        $nsFiles[$ns][$area] = ($nsFiles[$ns][$area] ?? 0) + 1;
        if (str_starts_with($area, 'quest:')) $folderNs[substr($area, 6)][$ns] = ($folderNs[substr($area, 6)][$ns] ?? 0) + 1;
    }
}
ksort($folderNs);
foreach ($folderNs as $f => $nss) {
    arsort($nss);
    $parts = [];
    foreach (array_slice($nss, 0, 6, true) as $ns => $c) $parts[] = preg_replace('/^Storage\.Quest\./', 'SQ.', $ns) . "=$c";
    echo str_pad($f, 34) . implode('  ', $parts) . "\n";
}
echo "\n=== namespaces (non-quest-folder refs) ===\n";
ksort($nsFiles);
foreach ($nsFiles as $ns => $areas) {
    $q = 0; $parts = [];
    foreach ($areas as $a => $c) { if (str_starts_with($a, 'quest:')) $q += $c; else $parts[] = "$a=$c"; }
    echo str_pad($ns, 60) . "questfolders=$q " . implode(' ', $parts) . "\n";
}
