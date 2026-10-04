<?php
// Stage C: per-quest units (quest folders + quest log entries + quest storage namespaces), with evidence.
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
function nsOf($path) {
    if (!$path) return null;
    $path = explode(' | ', $path)[0];
    if (preg_match('/^(Storage\.Quest\.U\d+_\d+\.\w+)/', $path, $m)) return $m[1];
    if (preg_match('/^((?:Global)?Storage\.\w+)/', $path, $m)) return $m[1];
    return null;
}
function norm($s) {
    $s = strtolower($s);
    $s = preg_replace('/\b(the|quest|of|a|an|and|s)\b/', ' ', str_replace("'", '', $s));
    return preg_replace('/[^a-z]/', '', $s);
}

$scan = json_decode(file_get_contents("$W/scan.json"), true);
$qlog = json_decode(file_get_contents("$W/questlog.json"), true);
$mapcheck = json_decode(file_get_contents("$W/mapcheck.json"), true);
$regs = tsv("$W/registrations.tsv");
$status = [];
foreach (file("$W/harness-status.tsv", FILE_IGNORE_NEW_LINES) as $l) { $c = explode("\t", $l); if (count($c) >= 2) $status[$c[0]] = $c[1]; }
$luaIssues = [];
foreach (file("$W/mapout/issues-lua.txt", FILE_IGNORE_NEW_LINES) as $l) {
    if (preg_match('/^(missing|custom-only)\s+(\S+)\s+([^:]+):(\d+)/', $l, $m)) $luaIssues[$m[3]][] = "$m[1] $m[2] line $m[4]";
}
$near = [];
foreach (file("$W/regpos-near.txt", FILE_IGNORE_NEW_LINES) as $l) { $c = explode(' ', $l); if (count($c) >= 2) $near[$c[0]] = $c[1]; }

// ---------------- folders
$folders = [];
foreach ($scan['files'] as $p => $info) {
    if (preg_match('#^data-otservbr-global/scripts/quests/([^/]+)/#', $p, $m)) $folders[$m[1]][] = $p;
}
// namespace -> files by area
$nsFiles = [];
foreach ($scan['files'] as $p => $info) foreach ($info['ns'] as $ns => $c) $nsFiles[$ns][$p] = $c;
// folder top namespaces: namespaces where this folder holds the most quest-folder files
$folderNs = [];
foreach ($folders as $f => $files) {
    $cnt = [];
    foreach ($files as $p) foreach ($scan['files'][$p]['ns'] as $ns => $c) $cnt[$ns] = ($cnt[$ns] ?? 0) + 1;
    arsort($cnt);
    $folderNs[$f] = $cnt;
}
$nsOwner = []; // ns -> folder with most files
foreach ($folderNs as $f => $cnt) foreach ($cnt as $ns => $c) {
    if (!isset($nsOwner[$ns]) || $c > $nsOwner[$ns][1]) $nsOwner[$ns] = [$f, $c];
}
$ignoreNs = ['Storage.Quest.U8_1.TibiaTales' => 0]; // umbrella namespace (several small quests) - not used to merge

// ---------------- union-find over nodes
$parent = [];
function findp($x) { global $parent; if (!isset($parent[$x])) $parent[$x] = $x; while ($parent[$x] !== $x) { $parent[$x] = $parent[$parent[$x]]; $x = $parent[$x]; } return $x; }
function unite($a, $b) { global $parent; $ra = findp($a); $rb = findp($b); if ($ra !== $rb) $parent[$rb] = $ra; }

foreach ($folders as $f => $_) findp("folder:$f");
// folders sharing their top namespace merge (e.g. thieves_guild + the_thieves_guild_quest)
foreach ($folderNs as $f => $cnt) {
    foreach ($cnt as $ns => $c) {
        if (isset($ignoreNs[$ns])) continue;
        if (str_starts_with($ns, 'Storage.Quest.') || str_starts_with($ns, 'GlobalStorage.') || str_starts_with($ns, 'Storage.')) {
            if ($nsOwner[$ns][0] === $f) unite("folder:$f", "ns:$ns");
        }
        break; // only the top namespace
    }
}
// quest log entries
$logInfo = [];
foreach ($qlog as $q) {
    $name = $q['name'] ?? $q['module'];
    $node = "log:$name";
    findp($node);
    $nssAll = []; $cntNs = [];
    $startNs = nsOf($q['startStoragePath'] ?? null);
    if ($startNs) $nssAll[$startNs] = 1;
    foreach ($q['missions'] ?? [] as $m) if ($n = nsOf($m['storagePath'] ?? null)) { $nssAll[$n] = 1; $cntNs[$n] = ($cntNs[$n] ?? 0) + 1; }
    arsort($cntNs);
    // link only via the start storage namespace and the most used mission namespace (umbrella logs list many quests)
    $nss = [];
    if ($startNs) $nss[$startNs] = 1;
    if ($cntNs) $nss[array_key_first($cntNs)] = 1;
    $logInfo[$name] = ['module' => $q['module'], 'ns' => array_keys($nss), 'ns_all' => array_keys($nssAll), 'q' => $q];
    $linked = false;
    foreach ($nss as $ns => $_) {
        if (isset($ignoreNs[$ns])) continue;
        if (isset($nsOwner[$ns])) { unite("folder:" . $nsOwner[$ns][0], $node); $linked = true; }
        else { unite("ns:$ns", $node); }
    }
    if (!$linked) {
        // name similarity with a folder
        $nn = norm($name);
        foreach ($folders as $f => $_) {
            $fn = norm(str_replace('_', ' ', $f));
            if ($fn !== '' && ($fn === $nn || (strlen($fn) > 6 && (str_contains($nn, $fn) || str_contains($fn, $nn))))) { unite("folder:$f", $node); break; }
        }
    }
}
// quest namespaces without folder/log: create nodes if referenced by scripts or npcs
$defined = [];
foreach (file("$W/storages.tsv", FILE_IGNORE_NEW_LINES) as $l) { $c = explode("\t", $l); if ($n = nsOf($c[0])) $defined[$n] = ($defined[$n] ?? 0) + 1; }
foreach ($defined as $ns => $cnt) {
    if (!str_starts_with($ns, 'Storage.Quest.')) continue;
    $node = "ns:$ns";
    findp($node);
}

// merge namespace nodes into the folder that owns them, or the log that uses them
foreach (array_keys($parent) as $node) {
    if (!str_starts_with($node, 'ns:')) continue;
    $ns = substr($node, 3);
    if (isset($nsOwner[$ns]) && !isset($ignoreNs[$ns])) unite('folder:' . $nsOwner[$ns][0], $node);
    foreach ($logInfo as $ln => $li) if (in_array($ns, $li['ns'])) unite("log:$ln", $node);
}
// ---------------- groups
$groups = [];
foreach (array_keys($parent) as $node) $groups[findp($node)][] = $node;

// registrations by file
$regByFile = [];
foreach ($regs as $r) $regByFile[$r['file']][] = $r;
$deadByFile = [];
foreach ($mapcheck['dead_aid'] as $d) if (!$d['dynamic']) foreach ($d['files'] as $f) $deadByFile[$f][] = 'aid ' . $d['aid'];
foreach ($mapcheck['dead_uid'] as $d) if (!$d['dynamic']) foreach ($d['files'] as $f) $deadByFile[$f][] = 'uid ' . $d['uid'];

// npcs
$placed = $scan['placed_npcs'];
$createdNpc = [];
foreach ($scan['files'] as $p => $info) { foreach ($info['create_npc'] as $n) $createdNpc[strtolower($n)][] = $p; $src0 = @file_get_contents("$S/$p"); if ($src0 && str_contains($src0, 'createNpc') && preg_match_all('/\bname\s*=\s*"([^"]+)"/', $src0, $mm0)) foreach ($mm0[1] as $n) $createdNpc[strtolower($n)][] = $p; }
$npcByFile = [];
foreach ($scan['npcs'] as $n) $npcByFile[$n['file']] = $n;
function npcPlaced($n) {
    global $placed, $createdNpc;
    foreach ([$n['type'] ?? null, $n['shown'] ?? null, $n['internal'] ?? null] as $nm) {
        if (!$nm) continue;
        $k = strtolower($nm);
        if (isset($placed[$k])) return 'placed';
        if (isset($createdNpc[$k])) return 'script-spawned';
    }
    return 'NOT PLACED';
}
$monsters = $scan['monsters'];
$spawned = $scan['spawned'];

$units = [];
foreach ($groups as $root => $nodes) {
    $u = ['folders' => [], 'logs' => [], 'ns' => []];
    foreach ($nodes as $n) {
        [$t, $v] = explode(':', $n, 2);
        if ($t === 'folder') $u['folders'][] = $v; elseif ($t === 'log') $u['logs'][] = $v; else $u['ns'][] = $v;
    }
    foreach ($u['logs'] as $l) foreach ($logInfo[$l]['ns'] as $ns) $u['ns'][] = $ns;
    foreach ($u['folders'] as $f) { $top = array_key_first($folderNs[$f] ?? []); if ($top && !in_array($top, $u['ns']) && ($nsOwner[$top][0] ?? '') === $f) $u['ns'][] = $top; }
    $u['ns'] = array_values(array_unique($u['ns']));
    sort($u['folders']); sort($u['logs']);
    // files
    $folderFiles = [];
    foreach ($u['folders'] as $f) foreach ($folders[$f] as $p) $folderFiles[$p] = 1;
    $outside = []; $npcFiles = []; $libFiles = []; $storageRefs = 0;
    foreach ($u['ns'] as $ns) {
        if (isset($ignoreNs[$ns])) continue;
        foreach ($nsFiles[$ns] ?? [] as $p => $c) {
            $storageRefs += $c;
            if (isset($folderFiles[$p])) continue;
            if (str_starts_with($p, 'data-otservbr-global/npc/')) $npcFiles[$p] = 1;
            elseif (preg_match('#^(data-otservbr-global/(lib|startup|monster)/|data/libs/|data/modules|data/npclib)#', $p)) $libFiles[$p] = 1;
            elseif (str_contains($p, '/scripts/')) $outside[$p] = 1;
        }
    }
    $allScript = array_merge(array_keys($folderFiles), array_keys($outside));
    // registrations / hooks
    $nReg = 0; $hooks = ['aid' => 0, 'uid' => 0, 'pos' => 0, 'item' => 0]; $dead = []; $blocked = []; $bosses = []; $loadErr = [];
    $created = []; $markers = 0; $lines = 0; $luaIss = [];
    foreach ($allScript as $p) {
        $lines += $scan['files'][$p]['lines'] ?? 0;
        $markers += $scan['files'][$p]['markers'] ?? 0;
        foreach ($scan['files'][$p]['create_monster'] ?? [] as $m) $created[$m] = 1;
        foreach ($scan['files'][$p]['boss_names'] ?? [] as $m) $created[$m] = 1;
        if (($status[$p] ?? 'ok') !== 'ok') $loadErr[] = basename($p) . ': ' . substr($status[$p], 0, 120);
        foreach ($regByFile[$p] ?? [] as $r) {
            if (!in_array($r['kind'], ['action', 'moveevent', 'bosslever', 'creatureevent', 'globalevent', 'talkaction'])) continue;
            $nReg++;
            $hooks['aid'] += count(array_filter(explode(',', $r['aids'])));
            $hooks['uid'] += count(array_filter(explode(',', $r['uids'])));
            $hooks['item'] += count(array_filter(explode(',', $r['ids'])));
            foreach (array_filter(explode(';', $r['positions'])) as $pp) {
                $hooks['pos']++;
                $k = ltrim($pp, 'P');
                if (isset($near[$k]) && $near[$k] !== 'main:ok' && $near[$k] !== 'main:blocked') $blocked[] = "$k " . $near[$k];
            }
            if ($r['kind'] === 'bosslever') { $bosses[$r['name']] = 'lever'; foreach (array_filter(explode(',', $r['monsters'])) as $mm) $created[$mm] = 1; }
        }
        foreach ($deadByFile[$p] ?? [] as $d) $dead[] = basename($p) . ' ' . $d;
        foreach ($luaIssues[$p] ?? [] as $li) $luaIss[] = basename($p) . ' ' . $li;
    }
    foreach ($created as $m => $_) if (!isset($bosses[$m])) $bosses[$m] = 'created';
    $bossCheck = [];
    foreach ($bosses as $b => $how) {
        $k = strtolower($b);
        if (isset($seenB[$k])) continue; $seenB[$k] = 1;
        $bossCheck[$b] = isset($monsters[$k]) ? 'ok' : 'MISSING';
    }
    $seenB = [];
    // npcs
    $npcs = [];
    foreach (array_keys($npcFiles) as $p) {
        $n = $npcByFile[$p] ?? null;
        if (!$n || (empty($n['internal']) && empty($n['type']) && empty($n['shown']))) continue;
        $npcs[] = ['name' => $n['shown'] ?? $n['type'] ?? basename($p), 'file' => basename($p), 'placed' => npcPlaced($n),
            'dialogue' => ($n['kw_mission'] > 0 || $n['kw_quest'] > 0) ? 'mission/quest keywords' : 'storage only', 'markers' => $n['markers']];
        $markers += 0;
    }
    // quest log details
    $ql = [];
    foreach ($u['logs'] as $l) {
        $q = $logInfo[$l]['q'];
        $missing = []; $empty = 0; $fn = 0;
        foreach ($q['missions'] ?? [] as $m) {
            if (!empty($m['statesEmpty'])) $empty += $m['statesEmpty'];
            if (!empty($m['statesMissingInRange']) && ($m['descriptionType'] ?? '') === '') $missing[] = $m['name'] . ' [' . implode(',', array_slice($m['statesMissingInRange'], 0, 5)) . ']';
        }
        $ql[] = ['name' => $l, 'module' => $logInfo[$l]['module'], 'missions' => count($q['missions'] ?? []), 'empty_states' => $empty, 'missing_states' => $missing];
    }
    $label = $u['logs'][0] ?? null;
    if (!$label && $u['folders']) $label = $u['folders'][0];
    if (!$label) $label = $u['ns'][0] ?? $root;
    $units[] = [
        'label' => $label, 'folders' => $u['folders'], 'quest_log' => $ql, 'namespaces' => $u['ns'],
        'storages_defined' => array_sum(array_map(fn($ns) => $defined[$ns] ?? 0, $u['ns'])),
        'folder_files' => count($folderFiles), 'outside_script_files' => count($outside), 'outside_scripts' => array_keys($outside),
        'lib_files' => array_keys($libFiles), 'storage_refs' => $storageRefs, 'lines' => $lines,
        'registrations' => $nReg, 'hooks' => $hooks, 'dead_hooks' => $dead, 'positions_off_map' => $blocked, 'lua_pos_missing' => $luaIss,
        'bosses' => $bossCheck, 'npcs' => $npcs, 'load_errors' => $loadErr, 'tibiaot_markers' => $markers,
    ];
}
usort($units, fn($a, $b) => strcasecmp($a['label'], $b['label']));
file_put_contents("$W/units.json", json_encode($units, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
// quick view
foreach ($units as $u) {
    if (!$u['folders'] && !$u['quest_log'] && !$u['npcs'] && !$u['outside_script_files'] && !$u['lib_files']) continue;
    $missB = array_keys(array_filter($u['bosses'], fn($v) => $v === 'MISSING'));
    $unpl = array_map(fn($n) => $n['name'], array_filter($u['npcs'], fn($n) => $n['placed'] === 'NOT PLACED'));
    printf("%-40s f=%s log=%s files=%d+%d npcs=%d refs=%d reg=%d dead=%d missBoss=%s unplacedNpc=%s err=%d mk=%d\n", substr($u['label'], 0, 40), implode('+', $u['folders']) ?: '-',
        $u['quest_log'] ? $u['quest_log'][0]['missions'] : '-', $u['folder_files'], $u['outside_script_files'], count($u['npcs']), $u['storage_refs'], $u['registrations'], count($u['dead_hooks']),
        implode('|', $missB) ?: '-', implode('|', $unpl) ?: '-', count($u['load_errors']), $u['tibiaot_markers']);
}
echo count($units) . " units\n";
