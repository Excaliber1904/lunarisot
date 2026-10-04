<?php
$q = json_decode(file_get_contents(__DIR__ . '/questlog.json'), true);
$tot = ['quests' => 0, 'missions' => 0, 'nil' => 0, 'nodesc' => 0, 'emptyStates' => 0, 'missingStates' => 0];
foreach ($q as $quest) {
    $tot['quests']++;
    if (isset($quest['error'])) { echo "ERROR {$quest['module']}: {$quest['error']}\n"; continue; }
    $ms = $quest['missions'] ?? [];
    $nil = 0; $nodesc = 0; $emptyS = 0; $miss = 0; $ns = [];
    foreach ($ms as $m) {
        $tot['missions']++;
        if (!empty($m['storageNil'])) { $nil++; $ns[] = "NIL:" . $m['name']; }
        $hasStates = isset($m['statesCount']) && $m['statesCount'] > 0;
        $hasDesc = isset($m['descriptionType']) && empty($m['descriptionEmpty']);
        if (!$hasStates && !$hasDesc) { $nodesc++; $ns[] = "NODESC:" . $m['name']; }
        if (!empty($m['statesEmpty'])) { $emptyS += $m['statesEmpty']; $ns[] = "EMPTYSTATES({$m['statesEmpty']}):" . $m['name']; }
        if (!empty($m['statesMissingInRange']) && !$hasDesc) { $miss += count($m['statesMissingInRange']); $ns[] = "MISSINGSTATES(" . implode(',', array_slice($m['statesMissingInRange'], 0, 8)) . (count($m['statesMissingInRange']) > 8 ? '..' : '') . "):" . $m['name']; }
    }
    $tot['nil'] += $nil; $tot['nodesc'] += $nodesc; $tot['emptyStates'] += $emptyS; $tot['missingStates'] += $miss;
    printf("%-36s start=%s(%s) missions=%d nil=%d nodesc=%d emptyStates=%d missingStates=%d\n", $quest['name'], $quest['startStorageId'] ?? 'NIL', $quest['startStoragePath'] ?? '-', count($ms), $nil, $nodesc, $emptyS, $miss);
    foreach ($ns as $n) echo "      $n\n";
}
print_r($tot);
