<?php
// Quest reward reference: chest.lua groups + per-quest-folder grants -> out-quests.md, quests-chests.csv
require_once __DIR__ . '/lib.php';
require_once __DIR__ . '/chests.php';
$items = loadItems();
$app = loadAppearances();
$wiki = loadWikiValues();
$eq = [];
foreach (json_decode(file_get_contents(WORK . '/equipment.json'), true) as $r) $eq[strtolower($r['name'])] = $r;
$outfits = []; foreach (simplexml_load_file(REPO . '/server/data/XML/outfits.xml')->outfit as $o) $outfits[(int)$o['looktype']] = (string)$o['name'];
$mounts = []; foreach (simplexml_load_file(REPO . '/server/data/XML/mounts.xml')->mount as $o) $mounts[(int)$o['id']] = (string)$o['name'];

$desc = function (int $id, int $cnt) use ($items, $app, $wiki, $eq) {
	$n = $items['byId'][$id]['name'] ?? "#$id";
	$v = unitValue($id, $app, $wiki);
	$e = $eq[strtolower($n)] ?? null;
	$s = ($cnt > 1 ? "$cnt " : '') . $n;
	if ($e) {
		$bits = [];
		if ($e['level']) $bits[] = 'L' . $e['level'];
		if ($e['armor']) $bits[] = 'arm ' . $e['armor'];
		if ($e['attack']) $bits[] = 'atk ' . ($e['attack'] + $e['eattack']);
		if ($e['defense'] && !$e['attack']) $bits[] = 'def ' . $e['defense'];
		if ($e['wandAvg']) $bits[] = 'dmg ' . $e['wandAvg'];
		foreach ($e['skills'] as $k => $x) $bits[] = "$k+$x";
		if ($e['absTotal']) $bits[] = 'res ' . $e['absTotal'] . '%';
		if ($e['imbue']) $bits[] = $e['imbue'] . ' imb';
		$s .= ' [' . implode(', ', $bits) . ']';
	}
	return [$s, $v['npc'] * $cnt, $v['market'] * $cnt];
};

$chests = parseChests();
$groups = [];
foreach ($chests as $c) {
	if (!$c['rewards'] || $c['isKey']) continue;
	$g = $c['quest'] ?: $c['label'];
	$groups[$g]['uids'][] = $c['uid'];
	foreach ($c['rewards'] as [$id, $cnt]) $groups[$g]['items'][] = [$id, $cnt, $c['label']];
}
$fh = fopen(WORK . '/quests-chests.csv', 'w');
fputcsv($fh, ['quest', 'chest_label', 'item', 'npc_value', 'market_value']);
$md = "## Quest chests (startup/tables/chest.lua), grouped by the quest comment\n\n| Quest (chest.lua comment) | Chests | Rewards (each chest; equipment stats in brackets) | NPC value total | Market total |\n|---|---|---|---|---|\n";
foreach ($groups as $g => $d) {
	$parts = []; $npc = 0; $mk = 0;
	foreach ($d['items'] as [$id, $cnt, $label]) { [$s, $v, $m] = $desc($id, $cnt); $parts[] = $s; $npc += $v; $mk += $m; fputcsv($fh, [$g, $label, $s, $v, $m]); }
	$md .= "| $g | " . count($d['uids']) . " | " . implode('; ', $parts) . " | " . kfmt($npc) . " | " . kfmt($mk) . " |\n";
}
fclose($fh);

// per quest folder: outfits, addons, mounts, achievements, items, experience
$md2 = "\n## Grants inside quest scripts (scripts/quests/<folder> + NPC files that name the quest), by folder\n\n| Quest folder | Outfits / addons | Mounts | Achievements | Items given by literal id (first 8) | Experience |\n|---|---|---|---|---|---|\n";
foreach (glob(DP . '/scripts/quests/*', GLOB_ONLYDIR) as $dir) {
	$src = '';
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir)) as $f) if (str_ends_with($f->getFilename(), '.lua')) $src .= file_get_contents($f->getPathname()) . "\n";
	$o = []; $m = []; $a = []; $it = []; $xp = [];
	if (preg_match_all('/addOutfit(?:Addon)?\(\s*(\d+)(?:\s*,\s*(\d+))?/', $src, $mm, PREG_SET_ORDER)) foreach ($mm as $x) $o[($outfits[(int)$x[1]] ?? $x[1]) . (isset($x[2]) ? " +addon{$x[2]}" : '')] = true;
	if (preg_match_all('/addMount\(\s*(\d+)/', $src, $mm)) foreach ($mm[1] as $x) $m[$mounts[(int)$x] ?? $x] = true;
	if (preg_match_all('/(?:addAchievement|addAchievementProgress)\(\s*"([^"]+)"/', $src, $mm)) foreach ($mm[1] as $x) $a[$x] = true;
	if (preg_match_all('/addItem\(\s*(\d{3,5})\s*(?:,\s*(\d+))?/', $src, $mm, PREG_SET_ORDER)) foreach ($mm as $x) { $n = $items['byId'][(int)$x[1]]['name'] ?? $x[1]; $it[(isset($x[2]) && $x[2] > 1 ? $x[2] . ' ' : '') . $n] = true; }
	if (preg_match_all('/addExperience\(\s*(\d+)/', $src, $mm)) foreach ($mm[1] as $x) $xp[] = (int)$x;
	if (!$o && !$m && !$a && !$it && !$xp) continue;
	$md2 .= "| " . basename($dir) . " | " . implode(', ', array_slice(array_keys($o), 0, 6)) . " | " . implode(', ', array_keys($m)) . " | " . implode(', ', array_slice(array_keys($a), 0, 6)) . (count($a) > 6 ? ' (+' . (count($a) - 6) . ')' : '') . " | " . implode(', ', array_slice(array_keys($it), 0, 8)) . " | " . ($xp ? kfmt(max($xp)) . ' max' : '') . " |\n";
}
file_put_contents(WORK . '/out-quests.md', $md . $md2);
echo strlen($md . $md2), " bytes, ", count($groups), " chest groups\n";
