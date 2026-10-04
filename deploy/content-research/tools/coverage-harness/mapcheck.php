<?php
// Stage B: script-registered ids vs map ids (main map + runtime maps + startup tables), and map items without handlers.
ini_set('memory_limit', '2G');
$W = __DIR__;
$S = 'C:/Users/svega/TibiaOT/server';

function tsv($f) {
    $rows = [];
    $h = null;
    foreach (file($f, FILE_IGNORE_NEW_LINES) as $l) {
        if ($l === '') continue;
        $c = explode("\t", $l);
        if ($h === null) { $h = $c; continue; }
        $rows[] = array_combine($h, array_pad($c, count($h), ''));
    }
    return $rows;
}
$names = [];
$x = file_get_contents("$S/data/items/items.xml");
if (preg_match_all('/<item\s+(?:id="(\d+)"|fromid="(\d+)"\s+toid="(\d+)")[^>]*?name="([^"]*)"/', $x, $m, PREG_SET_ORDER)) {
    foreach ($m as $e) {
        if ($e[1] !== '') $names[(int)$e[1]] = $e[4];
        else for ($i = (int)$e[2]; $i <= (int)$e[3] && $i - (int)$e[2] < 200; $i++) $names[$i] = $e[4];
    }
}
$scan = json_decode(file_get_contents("$W/scan.json"), true);

$mapRows = [];
$mapAid = []; $mapUid = [];
foreach (tsv("$W/mapout/all-map-ids.tsv") as $r) {
    if ($r['map'] === 'custom') continue; // custom map is disabled on our server
    $r['aid'] = (int)$r['aid']; $r['uid'] = (int)$r['uid']; $r['item'] = (int)$r['item'];
    $mapRows[] = $r;
    if ($r['aid']) $mapAid[$r['aid']][] = $r;
    if ($r['uid']) $mapUid[$r['uid']][] = $r;
}
$stAid = []; $stUid = [];
foreach (tsv("$W/startup-tables.tsv") as $r) {
    $e = ['table' => $r['table'], 'item' => $r['itemId'], 'pos' => $r['positions']];
    if (str_ends_with($r['table'], 'Unique')) $stUid[(int)$r['id']][] = $e;
    elseif (str_ends_with($r['table'], 'Action')) $stAid[(int)$r['id']][] = $e;
}
$dyn = [];
foreach ($scan['files'] as $p => $info) foreach ($info['dyn_aids'] as $n) $dyn[$n][] = $p;

$regAid = []; $regUid = []; $regItem = []; $regPos = []; $rangeUid = []; $rangeFiles = [];
foreach (tsv("$W/registrations.tsv") as $r) {
    if (!in_array($r['kind'], ['action', 'moveevent', 'bosslever'])) continue;
    $uids = array_filter(explode(',', $r['uids']), 'is_numeric');
    $isRange = count($uids) > 500;
    if ($isRange) $rangeFiles[$r['file']] = count($uids);
    foreach (array_filter(explode(',', $r['aids']), 'is_numeric') as $a) $regAid[(int)$a][] = $r['file'];
    foreach ($uids as $a) { if ($isRange) $rangeUid[(int)$a][] = $r['file']; else $regUid[(int)$a][] = $r['file']; }
    foreach (array_filter(explode(',', $r['ids']), 'is_numeric') as $a) $regItem[(int)$a][] = $r['file'];
    foreach (array_filter(explode(';', $r['positions'])) as $a) $regPos[$a][] = $r['file'];
}
$allText = '';
foreach ($scan['files'] as $p => $info) $allText .= "\n" . @file_get_contents("$S/$p");
function mentionedIn($n) {
    global $allText;
    return preg_match('/(?<![\d.])' . $n . '(?!\d)/', $allText) ? true : false;
}

$out = ['dead_aid' => [], 'dead_uid' => [], 'map_items' => [], 'range_files' => $rangeFiles];
foreach ($regAid as $a => $files) {
    if (isset($mapAid[$a]) || isset($stAid[$a])) continue;
    $out['dead_aid'][] = ['aid' => $a, 'files' => array_values(array_unique($files)), 'dynamic' => isset($dyn[$a]) ? array_values(array_unique($dyn[$a])) : []];
}
foreach ($regUid as $u => $files) {
    if (isset($mapUid[$u]) || isset($stUid[$u])) continue;
    $out['dead_uid'][] = ['uid' => $u, 'files' => array_values(array_unique($files)), 'dynamic' => isset($dyn[$u]) ? array_values(array_unique($dyn[$u])) : []];
}
// per map item classification
$counts = [];
foreach ($mapRows as $r) {
    $aidH = $r['aid'] && (isset($regAid[$r['aid']]) || isset($stAid[$r['aid']]));
    $uidH = $r['uid'] && (isset($regUid[$r['uid']]) || isset($stUid[$r['uid']]));
    $uidRangeNoEntry = $r['uid'] && !$uidH && isset($rangeUid[$r['uid']]);
    $itemH = isset($regItem[$r['item']]);
    $posH = isset($regPos['P' . $r['pos']]);
    $doorish = preg_match('/door|gate|grate|portcullis/i', $names[$r['item']] ?? '');
    if ($aidH || $uidH || $posH) $st = 'handled';
    elseif ($uidRangeNoEntry) $st = 'generic-range-no-table-entry';
    elseif ($itemH) $st = 'item-script-only';
    else $st = 'unhandled';
    // level doors (aid 1001-1999) / key doors / quest doors are handled by door scripts by item id
    $counts[$st] = ($counts[$st] ?? 0) + 1;
    if ($st !== 'handled') {
        $out['map_items'][] = ['status' => $st, 'aid' => $r['aid'], 'uid' => $r['uid'], 'item' => $r['item'], 'name' => $names[$r['item']] ?? '?', 'pos' => $r['pos'], 'map' => $r['map'],
            'doorish' => (bool)$doorish, 'item_scripts' => $itemH ? array_slice(array_values(array_unique($regItem[$r['item']])), 0, 3) : [],
            'range_files' => $uidRangeNoEntry ? array_values(array_unique($rangeUid[$r['uid']])) : [],
            'aid_mentioned' => $r['aid'] ? mentionedIn($r['aid']) : null, 'uid_mentioned' => $r['uid'] ? mentionedIn($r['uid']) : null];
    }
}
$out['stats'] = [
    'map_items_with_ids' => count($mapRows), 'map_aids' => count($mapAid), 'map_uids' => count($mapUid), 'startup_aids' => count($stAid), 'startup_uids' => count($stUid),
    'reg_aids' => count($regAid), 'reg_uids_specific' => count($regUid), 'reg_item_ids' => count($regItem), 'reg_positions' => count($regPos),
    'dead_aid' => count($out['dead_aid']), 'dead_aid_not_dynamic' => count(array_filter($out['dead_aid'], fn($e) => !$e['dynamic'])),
    'dead_uid' => count($out['dead_uid']), 'dead_uid_not_dynamic' => count(array_filter($out['dead_uid'], fn($e) => !$e['dynamic'])),
    'map_item_status' => $counts,
];
file_put_contents("$W/reg-positions.txt", implode(';', array_map(fn($p) => substr($p, 1), array_filter(array_keys($regPos), fn($p) => $p[0] === 'P'))));
file_put_contents("$W/regpos-files.json", json_encode($regPos, JSON_UNESCAPED_SLASHES));
file_put_contents("$W/mapcheck.json", json_encode($out, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
print_r($out['stats']);
