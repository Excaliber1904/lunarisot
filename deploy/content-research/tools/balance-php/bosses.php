<?php
// Boss reference: bosstiary class, health, exp, loot shape, lever cooldowns -> out-bosses.md, bosses.csv
require __DIR__ . '/lib.php';
$mons = json_decode(file_get_contents(WORK . '/monsters.json'), true);
$items = loadItems();

// ---- lever / cooldown configs ----
$levers = []; // lower boss name => [cooldown seconds, level, players, file]
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator(DP . '/scripts'));
$evalExpr = function (string $x): ?float {
	$x = trim($x);
	if (preg_match('/ParseDuration\("(\d+)([hmsd])"\)/', $x, $m)) return (float)$m[1] * ['h' => 3600, 'm' => 60, 's' => 1, 'd' => 86400][$m[2]];
	if (!preg_match('/^[\d\s\*\+\-\/\(\)\.]+$/', $x)) return null;
	try { return (float)eval('return ' . $x . ';'); } catch (Throwable $t) { return null; }
};
$custom = [];
foreach ($it as $f) {
	if (!str_ends_with($f->getFilename(), '.lua')) continue;
	$raw = file_get_contents($f->getPathname());
	$rel = str_replace('\\', '/', substr($f->getPathname(), strlen(DP . '/scripts/')));
	if (!str_contains($raw, 'timeToFightAgain') && !str_contains($raw, 'BossLever(')) continue;
	$src = stripComments($raw);
	$isLever = str_contains($src, 'BossLever(');
	// every "boss = { name = "X"" or "bossName = "X"" with the nearest timeToFightAgain in the same file
	preg_match_all('/boss\s*=\s*\{[^}]*?name\s*=\s*"([^"]+)"/s', $src, $bm);
	$names = $bm[1];
	if (!$names && preg_match_all('/(?:bossName|name)\s*=\s*"([^"]+)"/', $src, $bm2)) $names = $bm2[1];
	preg_match_all('/timeToFightAgain\s*=\s*([^,\n]+)/', $src, $tm);
	$cds = array_map($evalExpr, $tm[1]);
	preg_match_all('/requiredLevel\s*=\s*(\d+)/', $src, $lm);
	$nPos = preg_match_all('/\{\s*pos\s*=\s*Position/', $src);
	foreach ($names as $i => $n) {
		$cd = $cds[$i] ?? ($cds[0] ?? null);
		if ($cd === null && $isLever) $cd = 72000; // BossLever default: bossDefaultTimeToFightAgain = 20 h (config.lua)
		elseif ($cd !== null && !$isLever && $cd <= 200) $cd *= 3600; // custom scripts give hours
		elseif ($cd !== null && $isLever && $cd <= 200) $cd *= 3600; // a few lever configs still say hours (comment "In hour")
		$levers[strtolower($n)] = ['cd' => $cd, 'level' => (int)($lm[1][$i] ?? ($lm[1][0] ?? 0)), 'players' => $nPos, 'file' => $rel, 'lever' => $isLever];
	}
}

$bosses = array_values(array_filter($mons, fn($e) => isset($e['bossRace'])));
$csv = fopen(WORK . '/bosses.csv', 'w');
fputcsv($csv, ['name', 'class', 'rewardBoss', 'health', 'experience', 'maxMelee', 'maxSpell', 'rawDps', 'lootEntries', 'lootNpc', 'lootMarket', 'lootCoins', 'equipEntries', 'rarest_equipment', 'cooldown_h', 'level', 'lever_players', 'lever_file', 'spawns', 'file']);
$cls = [];
$equipTypes = ['armors', 'helmets', 'legs', 'boots', 'shields', 'spellbooks', 'amulets and necklaces', 'rings', 'sword weapons', 'axe weapons', 'club weapons', 'distance weapons', 'wands', 'rods', 'quivers', 'fist weapons'];
foreach ($bosses as $e) {
	$c = str_replace('RARITY_', '', $e['bossRace']);
	$lv = $levers[strtolower($e['name'])] ?? null;
	$equip = 0; $rarest = '';
	$rarestChance = PHP_INT_MAX;
	foreach ($e['loot'] as $l) {
		$pt = strtolower($items['byId'][$l['id']]['a']['primarytype'] ?? '');
		if (in_array($pt, $equipTypes, true)) {
			$equip++;
			if ($l['chance'] < $rarestChance) { $rarestChance = $l['chance']; $rarest = $items['byId'][$l['id']]['name'] . ' ' . round($l['chance'] / 1000, 2) . '%'; }
		}
	}
	$row = ['name' => $e['name'], 'class' => $c, 'rewardBoss' => $e['rewardBoss'], 'health' => $e['health'], 'experience' => $e['experience'], 'maxMelee' => $e['maxMelee'], 'maxSpell' => $e['maxSpell'], 'rawDps' => $e['rawDps'], 'lootEntries' => $e['lootEntries'], 'lootNpc' => $e['lootNpc'], 'lootMarket' => $e['lootMarket'], 'lootCoins' => $e['lootCoins'], 'equipEntries' => $equip, 'rarest' => $rarest, 'cd' => $lv ? round($lv['cd'] / 3600, 1) : '', 'level' => $lv['level'] ?? '', 'players' => $lv['players'] ?? '', 'leverfile' => $lv['file'] ?? '', 'spawns' => $e['spawns'], 'file' => $e['file']];
	fputcsv($csv, array_values($row));
	$cls[$c][] = $row;
}
fclose($csv);

$out = "## Bosses by bosstiary class\n\n" . count($bosses) . " monster types carry a bosstiary entry (" . count(array_filter($bosses, fn($b) => $b['rewardBoss'])) . " of them reward bosses with a reward chest). Lever/cooldown configs found for " . count($levers) . " boss names.\n\n";
$out .= "| Class | n | HP median (IQR) | HP max | Exp median (IQR) | Exp per HP | Max spell hit median / p90 | Loot entries median | NPC value/kill median (IQR) | Market/kill median | Equipment entries median | Cooldown (levers) median, range | Lever level median |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|\n";
foreach (['BANE', 'ARCHFOE', 'NEMESIS'] as $c) {
	$b = $cls[$c] ?? [];
	$g = fn($k) => array_values(array_filter(array_map(fn($r) => $r[$k] === '' ? null : $r[$k], $b), fn($v) => $v !== null));
	$hp = $g('health'); $exp = $g('experience'); $sp = $g('maxSpell'); $le = $g('lootEntries'); $npc = $g('lootNpc'); $mk = $g('lootMarket'); $eq = $g('equipEntries'); $cd = $g('cd'); $lvl = array_values(array_filter($g('level'), fn($x) => $x > 0));
	$ratio = array_map(fn($r) => $r['experience'] / max(1, $r['health']), $b);
	$out .= "| $c | " . count($b) . " | " . kfmt(median($hp)) . ' (' . kfmt(pct($hp, .25)) . '–' . kfmt(pct($hp, .75)) . ") | " . kfmt($hp ? max($hp) : null) . " | " . kfmt(median($exp)) . ' (' . kfmt(pct($exp, .25)) . '–' . kfmt(pct($exp, .75)) . ") | " . number_format(median($ratio), 2) . " | " . kfmt(median($sp)) . ' / ' . kfmt(pct($sp, .9)) . " | " . fmt(median($le)) . " | " . kfmt(median($npc)) . ' (' . kfmt(pct($npc, .25)) . '–' . kfmt(pct($npc, .75)) . ") | " . kfmt(median($mk)) . " | " . fmt(median($eq)) . " | " . ($cd ? fmt(median($cd)) . ' h (' . fmt(min($cd)) . '–' . fmt(max($cd)) . ' h, n=' . count($cd) . ')' : '-') . " | " . ($lvl ? fmt(median($lvl)) . ' (n=' . count($lvl) . ')' : '-') . " |\n";
}
// examples per class
foreach (['BANE', 'ARCHFOE', 'NEMESIS'] as $c) {
	$b = $cls[$c] ?? [];
	usort($b, fn($x, $y) => $x['health'] <=> $y['health']);
	$n = count($b);
	$pick = [];
	foreach ([0.1, 0.3, 0.5, 0.7, 0.9] as $q) $pick[] = $b[(int)floor(($n - 1) * $q)];
	$out .= "\n**$c examples (10th/30th/50th/70th/90th percentile by HP):**\n\n| Boss | HP | Exp | Max spell | Loot entries | NPC value/kill | Equipment entries | Rarest equipment drop | Cooldown | Lever level / slots |\n|---|---|---|---|---|---|---|---|---|---|\n";
	foreach ($pick as $r) $out .= "| {$r['name']} | " . kfmt($r['health']) . " | " . kfmt($r['experience']) . " | " . kfmt($r['maxSpell']) . " | {$r['lootEntries']} | " . kfmt($r['lootNpc']) . " | {$r['equipEntries']} | {$r['rarest']} | " . ($r['cd'] !== '' ? $r['cd'] . ' h' : 'no lever found') . " | " . ($r['level'] !== '' ? $r['level'] . ' / ' . $r['players'] : '-') . " |\n";
}
// cooldown distribution over all levers
$cdAll = array_map(fn($l) => round($l['cd'] / 3600, 1), array_filter($levers, fn($l) => $l['cd'] !== null));
$h = array_count_values(array_map('strval', $cdAll)); ksort($h, SORT_NUMERIC);
$out .= "\n**Cooldown values across all lever/encounter scripts (hours: count):** ";
$parts = []; foreach ($h as $k => $v) $parts[] = "$k h: $v"; $out .= implode(', ', $parts) . "\n";
file_put_contents(WORK . '/out-bosses.md', $out);
file_put_contents(WORK . '/levers.json', json_encode($levers, JSON_PRETTY_PRINT));
echo $out;
