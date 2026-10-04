<?php
// Extra checks: zero-destination teleports, NPC placement, unhandled map items attributed to nearby quest scripts.
ini_set('memory_limit', '3G');
$W = __DIR__;
$S = 'C:/Users/svega/TibiaOT/server';
function tsv($f) {
    $rows = []; $h = null;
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
$mapcheck = json_decode(file_get_contents("$W/mapcheck.json"), true);

// ids at positions
$idsAt = [];
foreach (tsv("$W/mapout/all-map-ids.tsv") as $r) if ($r['map'] === 'main') $idsAt[$r['pos']][] = $r;
$stAt = [];
foreach (tsv("$W/startup-tables.tsv") as $r) foreach (array_filter(explode(';', $r['positions'])) as $p) $stAt[$p][] = $r['table'] . ':' . $r['id'];
$regAid = []; $regUid = []; $regPos = []; $regItemStep = [];
foreach (tsv("$W/registrations.tsv") as $r) {
    if (!in_array($r['kind'], ['action', 'moveevent', 'bosslever'])) continue;
    foreach (array_filter(explode(',', $r['aids']), 'is_numeric') as $a) $regAid[(int)$a] = $r['file'];
    foreach (array_filter(explode(',', $r['uids']), 'is_numeric') as $a) $regUid[(int)$a] = $r['file'];
    foreach (array_filter(explode(';', $r['positions'])) as $p) $regPos[ltrim($p, 'P')] = $r['file'];
    if ($r['kind'] === 'moveevent') foreach (array_filter(explode(',', $r['ids']), 'is_numeric') as $a) $regItemStep[(int)$a] = $r['file'];
}
// 1) zero-destination teleports
$zero = ['handled' => 0, 'unhandled' => 0];
$zeroUn = [];
foreach (tsv("$W/mapout/main-teleports.tsv") as $t) {
    if ($t['dst'] !== '0,0,0') continue;
    $src = $t['src']; $item = (int)$t['item'];
    $h = false;
    foreach ($idsAt[$src] ?? [] as $r) if (((int)$r['aid'] && isset($regAid[(int)$r['aid']])) || ((int)$r['uid'] && isset($regUid[(int)$r['uid']])) || isset($stAt[$src])) $h = true;
    if (isset($stAt[$src]) || isset($regPos[$src]) || isset($regItemStep[$item])) $h = true;
    if ($h) { $zero['handled']++; continue; }
    $zero['unhandled']++;
    $zeroUn[] = ['item' => $item, 'name' => $names[$item] ?? '?', 'src' => $src];
}
// group unhandled zero teleports by item name and coarse region
$byName = [];
foreach ($zeroUn as $z) $byName[$z['name'] . ' (' . $z['item'] . ')'] = ($byName[$z['name'] . ' (' . $z['item'] . ')'] ?? 0) + 1;
arsort($byName);

// 2) quest positions index (Lua literals in quest folders / quest libs / npc files)
$qpos = [];
foreach ($scan['files'] as $p => $info) {
    if (!preg_match('#^data-otservbr-global/(scripts/quests/([^/]+)/|lib/quests/([^/.]+))#', $p, $m)) continue;
    $tag = $m[2] ?: ('lib:' . $m[3]);
    $src = @file_get_contents("$S/$p");
    if (preg_match_all('/(?:Position\s*\(\s*(\d{4,5})\s*,\s*(\d{4,5})\s*,\s*(\d{1,2})\s*\)|x\s*=\s*(\d{4,5})\s*,\s*y\s*=\s*(\d{4,5})\s*,\s*z\s*=\s*(\d{1,2}))/', $src, $mm, PREG_SET_ORDER)) {
        foreach ($mm as $e) {
            $x = (int)($e[1] ?: $e[4]); $y = (int)($e[2] ?: $e[5]); $z = (int)($e[3] ?: $e[6]);
            $qpos[$z][] = [$x, $y, $tag];
        }
    }
}
function nearestQuest($pos) {
    global $qpos;
    [$x, $y, $z] = array_map('intval', explode(',', $pos));
    $best = null; $bd = 1e9;
    foreach ($qpos[$z] ?? [] as $q) {
        $d = max(abs($q[0] - $x), abs($q[1] - $y));
        if ($d < $bd) { $bd = $d; $best = $q[2]; }
    }
    return $bd <= 25 ? [$best, $bd] : [null, $bd];
}
$unhandled = array_filter($mapcheck['map_items'], fn($i) => $i['status'] === 'unhandled' || $i['status'] === 'generic-range-no-table-entry');
$attrib = [];
$noQuest = [];
foreach ($unhandled as $i) {
    [$q, $d] = nearestQuest($i['pos']);
    $label = sprintf("%s aid=%d uid=%d %s @%s", $i['name'], $i['aid'], $i['uid'], $i['status'] === 'unhandled' ? '' : '[range-no-entry]', $i['pos']);
    if ($q) $attrib[$q][] = $label . " (d=$d)" . ($i['aid_mentioned'] || $i['uid_mentioned'] ? ' [number appears in Lua]' : '');
    else $noQuest[] = $label . ($i['aid_mentioned'] || $i['uid_mentioned'] ? ' [number appears in Lua]' : '');
}
ksort($attrib);

// 3) NPC placement
$placed = $scan['placed_npcs'];
$spawnedByScript = [];
foreach ($scan['files'] as $p => $info) {
    foreach ($info['create_npc'] as $n) $spawnedByScript[strtolower($n)] = $p;
    $src = @file_get_contents("$S/$p");
    if ($src && str_contains($src, 'createNpc')) {
        if (preg_match_all('/\bname\s*=\s*"([^"]+)"/', $src, $mm)) foreach ($mm[1] as $n) $spawnedByScript[strtolower($n)] = $p;
    }
}
$npcFiles = [];
$unplaced = [];
foreach ($scan['npcs'] as $n) {
    $nm = $n['type'] ?? $n['internal'] ?? null;
    if (!$nm) continue;
    $keys = array_filter([strtolower($nm), strtolower($n['shown'] ?? ''), strtolower($n['internal'] ?? '')]);
    foreach ($keys as $k) $npcFiles[$k] = $n['file'];
    $isPlaced = false;
    foreach ($keys as $k) if (isset($placed[$k]) || isset($spawnedByScript[$k])) $isPlaced = true;
    if (!$isPlaced) $unplaced[] = ['name' => $n['shown'] ?? $nm, 'file' => basename($n['file']), 'quest_kw' => $n['kw_mission'] + $n['kw_quest'], 'storage_refs' => $n['storage_refs'], 'ns' => array_keys($n['ns'])];
}
$placedNoFile = [];
foreach ($placed as $k => $where) if (!isset($npcFiles[$k])) $placedNoFile[] = $k . ' (' . implode(',', array_unique($where)) . ')';

$out = ['zero_teleports' => $zero, 'zero_unhandled_by_item' => $byName, 'unhandled_near_quest' => $attrib, 'unhandled_not_near_quest' => $noQuest,
    'npc_unplaced' => $unplaced, 'npc_placed_without_file' => $placedNoFile];
file_put_contents("$W/extra.json", json_encode($out, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
echo "zero teleports: " . json_encode($zero) . "\n";
foreach (array_slice($byName, 0, 15, true) as $k => $v) echo "  $v x $k\n";
echo "unhandled map items near quest scripts: " . array_sum(array_map('count', $attrib)) . " in " . count($attrib) . " quests; not near: " . count($noQuest) . "\n";
foreach ($attrib as $q => $l) echo "  $q: " . count($l) . "\n";
echo "unplaced npc files: " . count($unplaced) . " (with mission/quest keywords: " . count(array_filter($unplaced, fn($u) => $u['quest_kw'] > 0)) . ")\n";
foreach ($unplaced as $u) if ($u['quest_kw'] > 0 || $u['ns']) echo "  " . $u['name'] . " [" . $u['file'] . "] kw=" . $u['quest_kw'] . " ns=" . implode(',', $u['ns']) . "\n";
echo "placed without npc file: " . count($placedNoFile) . "\n  " . implode("\n  ", $placedNoFile) . "\n";
