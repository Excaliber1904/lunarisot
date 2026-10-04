<?php
// Stage A: static scan of Lua files (storage namespaces, creations, markers), NPCs, monsters, NPC placement.
ini_set('memory_limit', '2G');
$S = 'C:/Users/svega/TibiaOT/server';
$W = __DIR__;

function rglob($dir, $ext = 'lua') {
    $out = [];
    $it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS));
    foreach ($it as $f) if ($f->isFile() && strtolower($f->getExtension()) === $ext) $out[] = str_replace('\\', '/', $f->getPathname());
    sort($out);
    return $out;
}
function rel($p) { global $S; return substr($p, strlen($S) + 1); }
function stripComments($src) {
    // remove block comments and line comments (rough, keeps strings mostly)
    $src = preg_replace('/--\[(=*)\[.*?\]\1\]/s', '', $src);
    $src = preg_replace('/--[^\n]*/', '', $src);
    return $src;
}

$roots = [
    "$S/data-otservbr-global/scripts", "$S/data/scripts", "$S/data-otservbr-global/npc", "$S/data-otservbr-global/lib",
    "$S/data/libs", "$S/data-otservbr-global/startup", "$S/data-otservbr-global/monster", "$S/data/modules", "$S/data/npclib",
];
$files = [];
foreach ($roots as $r) foreach (rglob($r) as $f) $files[] = $f;

$fileInfo = [];
foreach ($files as $f) {
    $raw = file_get_contents($f);
    $src = stripComments($raw);
    $info = ['ns' => [], 'create_monster' => [], 'create_npc' => [], 'boss_names' => [], 'markers' => 0, 'dyn_aids' => [], 'lines' => substr_count($raw, "\n") + 1];
    if (preg_match_all('/\bStorage\.Quest\.(U\d+_\d+)\.(\w+)/', $src, $m)) foreach ($m[1] as $i => $u) { $k = "Storage.Quest.$u." . $m[2][$i]; $info['ns'][$k] = ($info['ns'][$k] ?? 0) + 1; }
    if (preg_match_all('/\bStorage\.(?!Quest\b)(\w+)/', $src, $m)) foreach ($m[1] as $n) { $k = "Storage.$n"; $info['ns'][$k] = ($info['ns'][$k] ?? 0) + 1; }
    if (preg_match_all('/\bGlobalStorage\.(\w+)/', $src, $m)) foreach ($m[1] as $n) { $k = "GlobalStorage.$n"; $info['ns'][$k] = ($info['ns'][$k] ?? 0) + 1; }
    if (preg_match_all('/createMonster\(\s*"([^"]+)"/', $src, $m)) $info['create_monster'] = array_values(array_unique($m[1]));
    if (preg_match_all('/createNpc\(\s*"([^"]+)"/', $src, $m)) $info['create_npc'] = array_values(array_unique($m[1]));
    if (preg_match_all('/\b(?:bossName|boss|bossname)\s*=\s*"([^"]+)"/', $src, $m)) $info['boss_names'] = array_values(array_unique($m[1]));
    $info['markers'] = preg_match_all('/TibiaOT|LunarisOT/', $raw);
    if (preg_match_all('/(?:setActionId|ITEM_ATTRIBUTE_ACTIONID\s*,|setUniqueId|ITEM_ATTRIBUTE_UNIQUEID\s*,)\s*\(?\s*(\d{3,6})/', $src, $m)) $info['dyn_aids'] = array_values(array_unique(array_map('intval', $m[1])));
    $fileInfo[rel($f)] = $info;
}

// NPC files
$npcs = [];
foreach (rglob("$S/data-otservbr-global/npc") as $f) {
    $raw = file_get_contents($f);
    $src = stripComments($raw);
    $n = ['file' => rel($f)];
    if (preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $src, $m)) $n['internal'] = $m[1];
    if (preg_match('/createNpcType\(\s*"([^"]+)"/', $src, $m)) $n['type'] = $m[1];
    if (preg_match('/npcConfig\.name\s*=\s*"([^"]+)"/', $src, $m)) $n['shown'] = $m[1];
    if (!isset($n['type'])) $n['type'] = $n['internal'] ?? null;
    $n['kw_mission'] = preg_match_all('/["\']mission["\']|"missions?"|mission/i', $src);
    $n['kw_quest'] = preg_match_all('/["\']quest["\']/i', $src);
    $n['storage_refs'] = preg_match_all('/StorageValue\(|Storage\.|kv\(|:kv\b|getStorageValue|setStorageValue/', $src);
    $n['ns'] = $fileInfo[rel($f)]['ns'] ?? [];
    $n['lines'] = substr_count($raw, "\n") + 1;
    $n['markers'] = preg_match_all('/TibiaOT|LunarisOT/', $raw);
    $npcs[] = $n;
}

// monsters
$monsters = [];
foreach (rglob("$S/data-otservbr-global/monster") as $f) {
    $src = file_get_contents($f);
    if (preg_match_all('/createMonsterType\(\s*"([^"]+)"/', $src, $m)) foreach ($m[1] as $name) $monsters[strtolower($name)] = rel($f);
}
// placed npcs (xml)
$placed = [];
foreach (["$S/data-otservbr-global/world/otservbr-npc.xml", "$S/data-otservbr-global/world/custom/otservbr-custom-npc.xml", "$S/data-otservbr-global/world/annual_events/winterlight_solstice/island-npc.xml"] as $x) {
    $src = file_get_contents($x);
    if (preg_match_all('/<npc\s+name="([^"]+)"[^>]*x="(-?\d+)"[^>]*y="(-?\d+)"/', $src, $m)) foreach ($m[1] as $i => $name) { $placed[strtolower($name)][] = basename($x); }
}
// monsters placed on map (spawn xml) - names only
$spawned = [];
$src = file_get_contents("$S/data-otservbr-global/world/otservbr-monster.xml");
if (preg_match_all('/<monster\s+name="([^"]+)"/', $src, $m)) foreach ($m[1] as $name) $spawned[strtolower($name)] = ($spawned[strtolower($name)] ?? 0) + 1;
foreach (glob("$S/data-otservbr-global/world/{quest,world_changes,annual_events}/*/*-monster.xml", GLOB_BRACE) ?: [] as $x) {
    $src = file_get_contents($x);
    if (preg_match_all('/<monster\s+name="([^"]+)"/', $src, $m)) foreach ($m[1] as $name) $spawned[strtolower($name)] = ($spawned[strtolower($name)] ?? 0) + 1;
}
foreach (glob("$S/data-otservbr-global/world/quest/*/*/*-monster.xml") ?: [] as $x) {
    $src = file_get_contents($x);
    if (preg_match_all('/<monster\s+name="([^"]+)"/', $src, $m)) foreach ($m[1] as $name) $spawned[strtolower($name)] = ($spawned[strtolower($name)] ?? 0) + 1;
}

file_put_contents("$W/scan.json", json_encode(['files' => $fileInfo, 'npcs' => $npcs, 'monsters' => $monsters, 'placed_npcs' => $placed, 'spawned' => $spawned], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
echo count($fileInfo) . " files, " . count($npcs) . " npcs, " . count($monsters) . " monster types, " . count($placed) . " placed npc names, " . count($spawned) . " spawned monster names\n";
