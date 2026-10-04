<?php
// Monster balance table by experience band -> out-bands.md
require __DIR__ . '/lib.php';
$mons = json_decode(file_get_contents(WORK . '/monsters.json'), true);

$bands = [[1, 499, '<500'], [500, 1499, '500-1.5k'], [1500, 2999, '1.5k-3k'], [3000, 4999, '3k-5k'], [5000, 7999, '5k-8k'], [8000, 11999, '8k-12k'], [12000, 19999, '12k-20k'], [20000, PHP_INT_MAX, '20k+']];
$excludeFolders = ['event_creatures', 'traps', 'trainers', 'familiars'];
$pop = array_values(array_filter($mons, fn($e) => !$e['isBoss'] && ($e['experience'] ?? 0) > 0 && $e['spawns'] > 0 && $e['attackable'] && !in_array($e['folder'], $excludeFolders, true) && ($e['health'] ?? 0) > 0));
$allBest = array_values(array_filter($mons, fn($e) => !$e['isBoss'] && ($e['experience'] ?? 0) > 0 && ($e['Stars'] ?? null) !== null));

function wmedian(array $vals, array $w): ?float {
	if (!$vals) return null;
	array_multisort($vals, $w);
	$tot = array_sum($w); $acc = 0;
	foreach ($vals as $i => $v) { $acc += $w[$i]; if ($acc >= $tot / 2) return $v; }
	return end($vals);
}
function mode(array $a) { if (!$a) return '-'; $c = array_count_values(array_map('strval', $a)); arsort($c); return array_key_first($c); }
function dist(array $a): string { if (!$a) return '-'; $c = array_count_values(array_map(fn($x) => (string)(int)$x, $a)); ksort($c); $o = []; foreach ($c as $k => $v) $o[] = "{$k}★:" . $v; return implode(' ', $o); }

$out = "## Population\n\nRegular hunting monsters = not a boss (no bosstiary entry, not rewardBoss, not in monster/bosses/), experience > 0, attackable, and spawning on the real map (otservbr-monster.xml), excluding event/trap/trainer/familiar folders: **" . count($pop) . "** of " . count($mons) . " monster types.\n\n";

$rows1 = $rows2 = $rows3 = $rows4 = [];
$els = ['PHYSICAL', 'FIRE', 'EARTH', 'ENERGY', 'ICE', 'HOLY', 'DEATH'];
$csv = fopen(WORK . '/bands-members.csv', 'w');
fputcsv($csv, ['band', 'name', 'experience', 'health', 'exp_per_hp', 'spawns', 'stars', 'charms', 'maxMelee', 'maxSpell', 'rawDps', 'armor', 'defense', 'mitigation', 'speed', 'lootNpc', 'lootCoins', 'lootMarket', 'npcGoldPer1kExp']);
foreach ($bands as [$lo, $hi, $label]) {
	$b = array_values(array_filter($pop, fn($e) => $e['experience'] >= $lo && $e['experience'] <= $hi));
	if (!$b) continue;
	$col = fn($k) => array_values(array_filter(array_map(fn($e) => $e[$k] ?? null, $b), fn($v) => $v !== null));
	$hp = $col('health'); $exp = $col('experience');
	$ratio = array_map(fn($e) => $e['experience'] / max(1, $e['health']), $b);
	$melee = $col('maxMelee'); $spell = $col('maxSpell'); $dps = $col('rawDps');
	$armor = $col('armor'); $def = $col('defense'); $mit = $col('mitigation'); $spd = $col('speed');
	$stars = $col('Stars'); $charm = $col('CharmsPoints'); $tokill = $col('toKill');
	$npc = $col('lootNpc'); $coins = $col('lootCoins'); $mk = $col('lootMarket');
	$gpk = array_map(fn($e) => 1000 * $e['lootNpc'] / max(1, $e['experience']), $b);
	$gpkMk = array_map(fn($e) => 1000 * $e['lootMarket'] / max(1, $e['experience']), $b);
	$w = array_map(fn($e) => $e['spawns'], $b);
	usort($b, fn($x, $y) => $y['spawns'] <=> $x['spawns']);
	$rep = array_slice(array_map(fn($e) => $e['name'] . ' (' . kfmt($e['experience']) . ' xp/' . kfmt($e['health']) . ' hp, ' . $e['spawns'] . ' sp.)', $b), 0, 3);
	foreach ($b as $e) fputcsv($csv, [$label, $e['name'], $e['experience'], $e['health'], round($e['experience'] / max(1, $e['health']), 3), $e['spawns'], $e['Stars'] ?? '', $e['CharmsPoints'] ?? '', $e['maxMelee'], $e['maxSpell'], $e['rawDps'], $e['armor'], $e['defense'], $e['mitigation'], $e['speed'], $e['lootNpc'], $e['lootCoins'], $e['lootMarket'], round(1000 * $e['lootNpc'] / max(1, $e['experience']), 1)]);
	$iqr = fn($a, $f = 'kfmt') => $f(median($a)) . ' (' . $f(pct($a, .25)) . '–' . $f(pct($a, .75)) . ')';
	$r2 = fn($v) => $v === null ? '-' : number_format($v, 2);
	$rows1[] = "| $label | " . count($b) . " | " . $iqr($exp) . " | " . $iqr($hp) . " | " . $iqr($ratio, $r2) . " | " . kfmt(median($melee)) . ' / ' . kfmt(pct($melee, .9)) . " | " . kfmt(median($spell)) . ' / ' . kfmt(pct($spell, .9)) . " | " . kfmt(median($dps)) . ' / ' . kfmt(pct($dps, .9)) . " | " . fmt(median($armor)) . ' / ' . fmt(median($def)) . ' / ' . $r2(median($mit)) . " | " . fmt(median($spd)) . " |";
	$rows2[] = "| $label | " . dist($stars) . " | " . mode($charm) . " | " . mode($tokill) . " | " . $iqr($npc) . " | " . kfmt(median($coins)) . " | " . $iqr($gpk) . " | " . kfmt(wmedian($gpk, $w)) . " | " . kfmt(median($mk)) . ' / ' . kfmt(median($gpkMk)) . " |";
	$cells = [];
	foreach ($els as $el) {
		$v = array_map(fn($e) => $e['elements'][$el] ?? 0, $b);
		$imm = count(array_filter($v, fn($x) => $x >= 100)); $weak = count(array_filter($v, fn($x) => $x < 0));
		$cells[] = fmt(median($v)) . '% · ' . round(100 * $imm / count($v)) . '% imm · ' . round(100 * $weak / count($v)) . '% weak';
	}
	$rows3[] = "| $label | " . implode(' | ', $cells) . " |";
	$rows4[] = "| $label | " . implode('; ', $rep) . " |";
}
fclose($csv);
$out .= "### A. Combat profile (median and IQR; `/` = median / 90th percentile)\n\n| Exp band | n | Exp | Health | Exp per HP | Max melee | Max spell hit | Raw DPS* | Armor / Def / Mitig. | Speed |\n|---|---|---|---|---|---|---|---|---|---|\n" . implode("\n", $rows1) . "\n\n";
$out .= "*Raw DPS = sum over attacks of chance x average damage / interval, before armor, resistances and targeting: a relative threat index, not real damage taken.\n\n";
$out .= "### B. Bestiary and loot per kill (gold values at loot rate x1)\n\n| Exp band | Stars (count) | Charm pts (mode) | Kills to complete (mode) | NPC value/kill | Coins/kill | NPC gold per 1,000 exp | ...spawn-weighted | Market value/kill / per 1k exp |\n|---|---|---|---|---|---|---|---|---|\n" . implode("\n", $rows2) . "\n\n";
$out .= "### C. Elemental profile (median % / share immune / share weak)\n\n| Exp band | Physical | Fire | Earth | Energy | Ice | Holy | Death |\n|---|---|---|---|---|---|---|---|\n" . implode("\n", $rows3) . "\n\n";
$out .= "### D. Representative monsters (the three most-spawned in the band)\n\n| Exp band | Monsters |\n|---|---|\n" . implode("\n", $rows4) . "\n\n";

// bestiary stars -> charm points / kills (all non-boss bestiary monsters)
$sc = [];
foreach ($allBest as $e) { $s = (int)$e['Stars']; $sc[$s]['n'] = ($sc[$s]['n'] ?? 0) + 1; $sc[$s]['charm'][] = $e['CharmsPoints']; $sc[$s]['kill'][] = $e['toKill']; $sc[$s]['exp'][] = $e['experience']; $sc[$s]['hp'][] = $e['health']; }
ksort($sc);
$out .= "### E. Bestiary difficulty (all non-boss bestiary monsters, spawning or not)\n\n| Stars | n | Charm points (mode) | Kills (mode) | Exp median (IQR) | HP median |\n|---|---|---|---|---|---|\n";
foreach ($sc as $s => $d) $out .= "| $s | {$d['n']} | " . mode($d['charm']) . " | " . mode($d['kill']) . " | " . kfmt(median($d['exp'])) . ' (' . kfmt(pct($d['exp'], .25)) . '–' . kfmt(pct($d['exp'], .75)) . ") | " . kfmt(median($d['hp'])) . " |\n";

// top loot-per-exp outliers among regular monsters (economy hot spots)
usort($pop, fn($x, $y) => (1000 * $y['lootNpc'] / $y['experience']) <=> (1000 * $x['lootNpc'] / $x['experience']));
$out .= "\n### F. Highest NPC gold per 1,000 exp among regular monsters with >= 500 exp (economy hot spots)\n\n| Monster | Exp | HP | NPC value/kill | per 1k exp | Spawns |\n|---|---|---|---|---|---|\n";
$k = 0;
foreach ($pop as $e) { if ($e['experience'] < 500) continue; $out .= "| {$e['name']} | " . kfmt($e['experience']) . " | " . kfmt($e['health']) . " | " . kfmt($e['lootNpc']) . " | " . kfmt(1000 * $e['lootNpc'] / $e['experience']) . " | {$e['spawns']} |\n"; if (++$k >= 15) break; }
file_put_contents(WORK . '/out-bands.md', $out);
echo $out;
