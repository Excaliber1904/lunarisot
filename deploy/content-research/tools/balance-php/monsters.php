<?php
// Parse every monster file into monsters.json + monsters.csv
require __DIR__ . '/lib.php';

$items = loadItems();
$app = loadAppearances();
$wiki = loadWikiValues();

// spawns on the real map
$spawn = [];
$sx = file_get_contents(DP . '/world/otservbr-monster.xml');
preg_match_all('/<monster\s+name="([^"]+)"/i', $sx, $m);
foreach ($m[1] as $n) { $k = strtolower(html_entity_decode($n)); $spawn[$k] = ($spawn[$k] ?? 0) + 1; }

$files = new RecursiveIteratorIterator(new RecursiveDirectoryIterator(DP . '/monster'));
$mons = [];
$unresolved = [];
foreach ($files as $f) {
	if (!str_ends_with($f->getFilename(), '.lua')) continue;
	$raw = file_get_contents($f->getPathname());
	if (!preg_match('/Game\.createMonsterType\("([^"]+)"/', $raw, $nm)) continue;
	$src = stripComments($raw);
	$rel = str_replace('\\', '/', substr($f->getPathname(), strlen(DP . '/monster/')));
	$e = ['name' => $nm[1], 'file' => $rel, 'folder' => explode('/', $rel)[0]];
	foreach (['experience', 'health', 'maxHealth', 'speed', 'raceId'] as $k) {
		$e[$k] = preg_match('/monster\.' . $k . '\s*=\s*(-?\d+)/', $src, $mm) ? (int)$mm[1] : null;
	}
	$best = block($src, 'monster.Bestiary');
	if ($best !== null) {
		$e['bclass'] = fstr($best, 'class');
		foreach (['toKill', 'CharmsPoints', 'Stars', 'Occurrence'] as $k) $e[$k] = fnum($best, $k);
	}
	$boss = block($src, 'monster.bosstiary');
	if ($boss !== null) {
		$e['bossRace'] = fword($boss, 'bossRace');
		$e['bossRaceId'] = fnum($boss, 'bossRaceId');
	}
	$flags = block($src, 'monster.flags') ?? '';
	foreach (['rewardBoss', 'attackable', 'hostile', 'summonable', 'convinceable', 'illusionable'] as $k) {
		$e[$k] = preg_match('/\b' . $k . '\s*=\s*true/', $flags) ? 1 : 0;
	}
	// loot
	$loot = [];
	$lb = block($src, 'monster.loot');
	$valNpc = 0.0; $valMk = 0.0; $rareMax = 0; $nEntries = 0; $goldCoins = 0.0;
	if ($lb !== null) {
		foreach (entries($lb) as $le) {
			$chance = fnum($le, 'chance'); if ($chance === null) continue;
			$id = fnum($le, 'id'); $name = fstr($le, 'name');
			$iid = $id !== null ? (int)$id : ($name !== null ? resolveItemId($name, $items, $app, $wiki) : null);
			if ($iid === null) { $unresolved[$name ?? '?'] = true; continue; }
			$max = fnum($le, 'maxCount') ?? 1; $min = fnum($le, 'minCount') ?? 1;
			$stack = isset($items['byId'][$iid]['a']['type']) ? false : null;
			$p = min(1.0, $chance / 100000);
			$avg = $max > 1 ? ($min + $max) / 2 : 1;
			$uv = unitValue($iid, $app, $wiki);
			$valNpc += $p * $avg * $uv['npc'];
			$valMk += $p * $avg * $uv['market'];
			if (coinValue($iid) !== null) $goldCoins += $p * $avg * coinValue($iid);
			$nEntries++;
			if ($chance <= 2000) $rareMax = max($rareMax, $uv['market']);
			$loot[] = ['id' => $iid, 'chance' => (int)$chance, 'min' => (int)$min, 'max' => (int)$max, 'npc' => $uv['npc'], 'mk' => $uv['market'], 'unique' => str_contains($le, 'unique = true') ? 1 : 0];
		}
	}
	$e['loot'] = $loot;
	$e['lootNpc'] = round($valNpc, 1);
	$e['lootMarket'] = round($valMk, 1);
	$e['lootCoins'] = round($goldCoins, 1);
	$e['lootEntries'] = $nEntries;
	$e['rareMaxValue'] = $rareMax;
	// attacks
	$melee = null; $spell = 0; $dps = 0.0; $spellTypes = [];
	$ab = block($src, 'monster.attacks');
	if ($ab !== null) {
		foreach (entries($ab) as $at) {
			$n = fstr($at, 'name') ?? '';
			$interval = fnum($at, 'interval') ?? 2000; $ch = fnum($at, 'chance') ?? 100;
			$min = fnum($at, 'minDamage'); $max = fnum($at, 'maxDamage');
			if (strtolower($n) === 'melee') {
				if ($max === null && ($sk = fnum($at, 'skill')) !== null && ($atk = fnum($at, 'attack')) !== null) {
					$max = -ceil($sk * ($atk * 0.05) + $atk * 0.5); $min = 0;
				}
				if ($max !== null) {
					$melee = max($melee ?? 0, abs($max));
					$dps += ($ch / 100) * (abs($min ?? 0) + abs($max)) / 2 / ($interval / 1000);
				}
				continue;
			}
			if ($max === null && $min === null) continue;
			$hi = max(abs($min ?? 0), abs($max ?? 0));
			if ($hi <= 0) continue;
			$type = fword($at, 'type') ?? $n;
			if (stripos($type, 'HEALING') !== false) continue;
			$spell = max($spell, $hi);
			$spellTypes[$type] = max($spellTypes[$type] ?? 0, $hi);
			$dps += ($ch / 100) * (abs($min ?? 0) + abs($max ?? 0)) / 2 / ($interval / 1000);
		}
	}
	$e['maxMelee'] = $melee; $e['maxSpell'] = $spell ?: null; $e['rawDps'] = round($dps, 1);
	arsort($spellTypes); $e['spellTypes'] = $spellTypes;
	$db = block($src, 'monster.defenses') ?? '';
	$e['defense'] = fnum($db, 'defense'); $e['armor'] = fnum($db, 'armor'); $e['mitigation'] = fnum($db, 'mitigation');
	$el = [];
	$eb = block($src, 'monster.elements') ?? '';
	foreach (entries($eb) as $x) { $t = fword($x, 'type'); $p = fnum($x, 'percent'); if ($t && $p !== null) $el[str_replace(['COMBAT_', 'DAMAGE'], '', $t)] = $p; }
	$ib = block($src, 'monster.immunities') ?? '';
	foreach (entries($ib) as $x) {
		$t = fstr($x, 'type');
		if ($t && preg_match('/combat\s*=\s*true/', $x)) {
			$map = ['physical' => 'PHYSICAL', 'energy' => 'ENERGY', 'fire' => 'FIRE', 'earth' => 'EARTH', 'poison' => 'EARTH', 'ice' => 'ICE', 'holy' => 'HOLY', 'death' => 'DEATH', 'lifedrain' => 'LIFEDRAIN', 'manadrain' => 'MANADRAIN', 'drown' => 'DROWN'];
			if (isset($map[$t])) $el[$map[$t]] = 100;
		}
		if ($t && preg_match('/condition\s*=\s*true/', $x)) $e['immune'][] = $t;
	}
	$e['elements'] = $el;
	$e['spawns'] = $spawn[strtolower($e['name'])] ?? 0;
	$e['isBoss'] = ($e['rewardBoss'] || isset($e['bossRace']) || $e['folder'] === 'bosses') ? 1 : 0;
	$mons[] = $e;
}
file_put_contents(WORK . '/monsters.json', json_encode($mons, JSON_PRETTY_PRINT));
// csv without loot list
$fh = fopen(WORK . '/monsters.csv', 'w');
$cols = ['name', 'file', 'experience', 'health', 'speed', 'bclass', 'Stars', 'CharmsPoints', 'toKill', 'Occurrence', 'bossRace', 'rewardBoss', 'isBoss', 'spawns', 'maxMelee', 'maxSpell', 'rawDps', 'armor', 'defense', 'mitigation', 'lootNpc', 'lootMarket', 'lootCoins', 'lootEntries', 'rareMaxValue', 'elements'];
fputcsv($fh, $cols);
foreach ($mons as $e) {
	$row = [];
	foreach ($cols as $c) $row[] = $c === 'elements' ? json_encode($e['elements']) : ($e[$c] ?? '');
	fputcsv($fh, $row);
}
fclose($fh);
echo count($mons), " monsters; unresolved loot names: ", count($unresolved), "\n";
echo implode(', ', array_slice(array_keys($unresolved), 0, 40)), "\n";
