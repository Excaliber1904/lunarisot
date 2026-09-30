<?php
// Compare the 15.11 client's NPC list (map-*.dat, CipSoft data) with the NPCs our server spawns.
// php npcgap.php <repo root> <out dir>
function varint($b, &$i) { $r = 0; $s = 0; do { $c = ord($b[$i++]); $r |= ($c & 0x7f) << $s; $s += 7; } while ($c & 0x80); return $r; }
function msg($b) { $i = 0; $n = strlen($b); $o = [];
    while ($i < $n) { $k = varint($b, $i); $f = $k >> 3; $w = $k & 7;
        if ($w == 0) $v = varint($b, $i); elseif ($w == 2) { $l = varint($b, $i); $v = substr($b, $i, $l); $i += $l; }
        elseif ($w == 5) { $v = unpack('V', substr($b, $i, 4))[1]; $i += 4; } else { $i += 8; $v = 0; }
        $o[$f][] = $v; }
    return $o; }
$root = rtrim($argv[1], '\\/'); $out = $argv[2];
// server names carry place suffixes ("Buddel (Helheim)", "Tonar Oskayaat"): compare on the base name
function norm($n) { $n = strtolower(trim(preg_replace('/\s*\(.*\)$/', '', $n)));
    $alias = ['uzon back' => 'uzon', 'tonar oskayaat' => 'tonar', 'hawkhurst ingol' => 'hawkhurst',
        'awarness of the emperor' => 'awareness of the emperor', 'rashid of island' => 'rashid'];
    return $alias[$n] ?? $n; }
$mapFile = glob("$root/client/assets/map-*.dat")[0];
$top = msg(file_get_contents($mapFile));
$areas = [];
foreach ($top[1] as $a) { $m = msg($a); $areas[$m[1][0]] = $m[2][0] ?? '?'; }
$client = []; // lower name => list of [name,x,y,z,area]
foreach ($top[2] as $e) { $m = msg($e); $p = msg($m[2][0]);
    $name = $m[1][0]; $area = $areas[$m[3][0] ?? -1] ?? '?';
    $client[norm($name)][] =[$name, $p[1][0] ?? 0, $p[2][0] ?? 0, $p[3][0] ?? 0, $area]; }

// server: spawn XMLs
$spawned = []; // lower name => list of [x,y,z,file]
$dp = "$root/server/data-otservbr-global";
$xmls = array_merge(glob("$dp/world/*npc*.xml"), glob("$dp/world/*/*npc*.xml"), glob("$dp/world/*/*/*npc*.xml"));
foreach ($xmls as $xf) { $x = simplexml_load_file($xf);
    foreach ($x->npc as $blk) { $cx = (int)$blk['centerx']; $cy = (int)$blk['centery'];
        foreach ($blk->npc as $n) { $spawned[norm((string)$n['name'])][] = [$cx + (int)$n['x'], $cy + (int)$n['y'], (int)$n['z'], basename($xf), (string)$n['name']]; } } }
// server: script-created NPCs (names only)
$scripted = ['rashid' => 'rashid.lua (moves daily)', 'yasir' => 'oriental_trader.lua (random)'];
$t = file_get_contents("$dp/scripts/world_changes/spawns_npc_by_time.lua");
if (preg_match_all('/name\s*=\s*"([^"]+)"/', $t, $mm)) foreach ($mm[1] as $nm) $scripted[strtolower($nm)] = 'spawns_npc_by_time.lua';
// server: NPC definitions (npc/*.lua internal names)
$defs = [];
$rii = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$dp/npc"));
foreach ($rii as $f) { if ($f->isFile() && substr($f, -4) == '.lua') { $s = file_get_contents($f);
    if (preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $s, $mm)) $defs[norm($mm[1])] = str_replace('\\', '/', substr($f, strlen($dp) + 1));
    elseif (preg_match('/Game\.createNpcType\("([^"]+)"/', $s, $mm)) $defs[norm($mm[1])] = str_replace('\\', '/', substr($f, strlen($dp) + 1)); } }

$missingNoFile = []; $missingHasFile = []; $scriptOnly = []; $moved = []; $ok = 0;
foreach ($client as $ln => $list) {
    if (isset($spawned[$ln])) {
        // each client position should have a server spawn within 10 tiles on the same floor
        foreach ($list as $c) { $best = PHP_INT_MAX;
            foreach ($spawned[$ln] as $s) if ($s[2] == $c[3]) $best = min($best, max(abs($s[0] - $c[1]), abs($s[1] - $c[2])));
            if ($best > 10) $moved[] = [$c, $spawned[$ln], $best]; else $ok++; }
        continue; }
    if (isset($scripted[$ln])) { $scriptOnly[] = [$list[0], $scripted[$ln]]; continue; }
    if (isset($defs[$ln])) $missingHasFile[] = [$list, $defs[$ln]]; else $missingNoFile[] = $list;
}
$serverOnly = array_diff(array_keys($spawned), array_keys($client));

ob_start();
$clientPlaces = array_sum(array_map('count', $client));
echo "Client NPC list: " . count($client) . " names, $clientPlaces places\n";
echo "Server spawns: " . count($spawned) . " names in " . count($xmls) . " XML files; NPC files: " . count($defs) . "\n\n";
echo "Present at the right place: $ok places\n";
echo "Script-created (not checked by place): " . count($scriptOnly) . "\n";
echo "Spawned but >10 tiles from the client's place (or other floor): " . count($moved) . "\n";
echo "NPC file exists but never spawned: " . count($missingHasFile) . "\n";
echo "No NPC file at all: " . count($missingNoFile) . "\n";
echo "Spawned on our server but not in the client list: " . count($serverOnly) . "\n\n";
$byArea = function ($rows, $fmt) { $g = []; foreach ($rows as $r) { $g[$fmt($r)[0]][] = $fmt($r)[1]; } ksort($g);
    foreach ($g as $a => $names) echo "  [$a] " . implode(', ', $names) . "\n"; };
echo "== No NPC file at all ==\n";
$byArea($missingNoFile, fn($l) => [$l[0][4], $l[0][0] . " ({$l[0][1]},{$l[0][2]},{$l[0][3]})" . (count($l) > 1 ? " +" . (count($l) - 1) : '')]);
echo "\n== NPC file exists but never spawned ==\n";
$byArea($missingHasFile, fn($r) => [$r[0][0][4], $r[0][0][0] . " ({$r[0][0][1]},{$r[0][0][2]},{$r[0][0][3]})"]);
echo "\n== Spawned far from the client's place ==\n";
foreach ($moved as [$c, $s, $d]) echo "  {$c[0]} client {$c[1]},{$c[2]},{$c[3]} [{$c[4]}] / server " . implode('; ', array_map(fn($p) => "$p[0],$p[1],$p[2]", array_slice($s, 0, 3))) . "\n";
echo "\n== Script-created ==\n"; foreach ($scriptOnly as [$c, $w]) echo "  {$c[0]}: $w\n";
echo "\n== Server-only names ==\n  " . implode(', ', $serverOnly) . "\n";
file_put_contents("$out/npc-gap.txt", ob_get_clean());
file_put_contents("$out/npc-gap.json", json_encode(['missingNoFile' => $missingNoFile, 'missingHasFile' => $missingHasFile, 'moved' => $moved, 'serverOnly' => array_values($serverOnly)], JSON_PRETTY_PRINT));
echo file_get_contents("$out/npc-gap.txt");
