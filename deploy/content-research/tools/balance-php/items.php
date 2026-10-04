<?php
// Equipment reference: wearables by level band and slot, sources, ceilings -> equipment.csv, out-equipment.md
require_once __DIR__ . '/lib.php';
require_once __DIR__ . '/chests.php';
$items = loadItems();
$app = loadAppearances();
$wiki = loadWikiValues();
$mons = json_decode(file_get_contents(WORK . '/monsters.json'), true);
$chests = parseChests();

$catOf = function (array $r, int $id = 0) use (&$app): ?string {
	// the client's own body slot wins (items.xml has wrong slots, e.g. stoic iks casque = feet)
	$cs = [1 => 'helmet', 2 => 'amulet', 4 => 'armor', 7 => 'legs', 8 => 'boots', 9 => 'ring'];
	$wt0 = strtolower($r['a']['weapontype'] ?? ($r['s']['weapontype'] ?? ''));
	if ($id && isset($app[$id]['clothes'], $cs[$app[$id]['clothes']]) && $wt0 === '' && (isset($r['s']['slot']) || isset($r['a']['slottype']))) return $cs[$app[$id]['clothes']];
	$pt = strtolower($r['a']['primarytype'] ?? '');
	$wt = strtolower($r['a']['weapontype'] ?? ($r['s']['weapontype'] ?? ''));
	$slot = strtolower($r['s']['slot'] ?? ($r['a']['slottype'] ?? ''));
	$bySlot = ['head' => 'helmet', 'armor' => 'armor', 'legs' => 'legs', 'feet' => 'boots', 'necklace' => 'amulet', 'ring' => 'ring'];
	if (isset($bySlot[$slot]) && $wt === '') return $bySlot[$slot];
	$map = ['helmets' => 'helmet', 'helmet' => 'helmet', 'armors' => 'armor', 'legs' => 'legs', 'boots' => 'boots', 'shields' => 'shield', 'spellbooks' => 'spellbook', 'amulets and necklaces' => 'amulet', 'rings' => 'ring', 'sword weapons' => 'sword', 'axe weapons' => 'axe', 'club weapons' => 'club', 'distance weapons' => 'distance', 'wands' => 'wand', 'rods' => 'rod', 'quivers' => 'quiver', 'fist weapons' => 'fist'];
	if (isset($map[$pt])) {
		if ($pt === 'wands' && isset($r['s']['vocation']) && stripos($r['s']['vocation'], 'druid') !== false) return 'rod';
		return $map[$pt];
	}
	if ($pt === '' && ($slot || $wt)) {
		if ($wt === 'wand') return (isset($r['s']['vocation']) && stripos($r['s']['vocation'], 'druid') !== false) ? 'rod' : 'wand';
		if (in_array($wt, ['sword', 'axe', 'club', 'distance', 'fist'], true)) return $wt;
		if ($wt === 'shield') return 'shield';
		if ($wt === 'spellbook') return 'spellbook';
		$sm = ['head' => 'helmet', 'armor' => 'armor', 'body' => 'armor', 'legs' => 'legs', 'feet' => 'boots', 'necklace' => 'amulet', 'ring' => 'ring', 'shield' => 'shield'];
		return $sm[$slot] ?? null;
	}
	return null;
};

// ---- sources ----
$drops = []; // id => [ [monster, chance, isBoss] ]
foreach ($mons as $e) foreach ($e['loot'] as $l) $drops[$l['id']][] = [$e['name'], $l['chance'], $e['isBoss'], $e['spawns']];
$quest = []; // id => [labels]
foreach ($chests as $c) foreach ($c['rewards'] as [$id, $cnt]) $quest[$id][] = $c['quest'] ?: $c['label'];
// quest/NPC scripts: addItem(ID / itemId = ID / reward tables in quest folders and NPC files
$scriptRefs = [];
$dirs = [DP . '/scripts/quests', DP . '/scripts/actions', DP . '/npc', DP . '/scripts/creaturescripts', REPO . '/server/data/scripts', DP . '/lib', DP . '/scripts/custom', REPO . '/server/data/libs/systems'];
foreach ($dirs as $d) {
	if (!is_dir($d)) continue;
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($d)) as $f) {
		if (!str_ends_with($f->getFilename(), '.lua')) continue;
		$src = file_get_contents($f->getPathname());
		$rel = str_replace('\\', '/', substr($f->getPathname(), strlen(REPO . '/server/')));
		if (preg_match_all('/(?:addItem|addItemEx|addRewardItem|addInboxItem|addStoreItem)\(\s*(\d{3,5})|(?:itemId|itemid|itemID|rewardId|reward|item)\s*=\s*(\d{3,5})\b|\{\s*(?:id\s*=\s*)?(\d{4,5})\s*,\s*(?:count\s*=\s*)?\d+\s*\}|\{\s*id\s*=\s*(\d{4,5})\s*,|(?:ChargeID|chargeId|transformTo|newId)\s*=\s*(\d{4,5})/', $src, $m, PREG_SET_ORDER)) {
			foreach ($m as $x) { $id = (int)(($x[1] ?? '') ?: (($x[2] ?? '') ?: (($x[3] ?? '') ?: (($x[4] ?? '') ?: ($x[5] ?? 0))))); if ($id) $scriptRefs[$id][$rel] = true; }
		}
	}
}

$bands = [0, 50, 100, 150, 200, 250, 300, 400];
$bandOf = function (int $lvl) use ($bands) { $b = 0; foreach ($bands as $x) if ($lvl >= $x) $b = $x; return $b; };
$rows = [];
$seen = [];
foreach ($items['byId'] as $id => $r) {
	$cat = $catOf($r, (int)$id);
	if (!$cat) continue;
	$a = $r['a']; $s = $r['s'];
	$lvl = (int)($s['level'] ?? 0);
	if (!$lvl && isset($app[$id]['mlevel'])) $lvl = (int)$app[$id]['mlevel'];
	$abs = [];
	foreach ($a as $k => $v) {
		if (preg_match('/^absorbpercent(\w+)$/', $k, $m)) {
			$el = $m[1];
			$map = ['poison' => 'earth', 'earth' => 'earth'];
			$el = $map[$el] ?? $el;
			$targets = match ($el) {
				'all' => ['physical', 'fire', 'earth', 'energy', 'ice', 'holy', 'death', 'lifedrain', 'manadrain', 'drown'],
				'elements' => ['fire', 'earth', 'energy', 'ice'],
				'magic' => ['fire', 'earth', 'energy', 'ice', 'holy', 'death'],
				default => [$el],
			};
			foreach ($targets as $t) $abs[$t] = ($abs[$t] ?? 0) + (int)$v;
		}
	}
	$skills = [];
	foreach (['skillsword' => 'sword', 'skillaxe' => 'axe', 'skillclub' => 'club', 'skilldist' => 'dist', 'skillshield' => 'shield', 'skillfist' => 'fist', 'magiclevelpoints' => 'ML'] as $k => $n) if (isset($a[$k])) $skills[$n] = (int)$a[$k];
	foreach (['fire', 'ice', 'earth', 'energy', 'holy', 'death', 'healing'] as $el) if (isset($a[$el . 'magiclevelpoints'])) $skills[$el . 'ML'] = (int)$a[$el . 'magiclevelpoints'];
	$atk = (int)($a['attack'] ?? 0); $eatk = 0; $eType = '';
	foreach (['elementfire' => 'fire', 'elementice' => 'ice', 'elementearth' => 'earth', 'elementenergy' => 'energy', 'elementdeath' => 'death', 'elementholy' => 'holy'] as $k => $n) if (isset($a[$k])) { $eatk = (int)$a[$k]; $eType = $n; }
	$wandAvg = isset($s['fromdamage']) ? ((int)$s['fromdamage'] + (int)($s['todamage'] ?? $s['fromdamage'])) / 2 : null;
	$posAbs = array_filter(array_intersect_key($abs, array_flip(['physical', 'fire', 'earth', 'energy', 'ice', 'holy', 'death'])), fn($v) => $v > 0);
	$elemAbs = array_diff_key($posAbs, ['physical' => 1, 'lifedrain' => 1, 'manadrain' => 1, 'drown' => 1]);
	$row = [
		'id' => $id, 'name' => $r['name'], 'cat' => $cat, 'level' => $lvl, 'band' => $bandOf($lvl), 'voc' => $s['vocation'] ?? '',
		'armor' => (int)($a['armor'] ?? 0), 'defense' => (int)($a['defense'] ?? 0), 'extradef' => (int)($a['extradef'] ?? 0),
		'attack' => $atk, 'eattack' => $eatk, 'etype' => $eType, 'wandAvg' => $wandAvg, 'wandType' => $s['wandtype'] ?? '',
		'abs' => $abs, 'absTotal' => array_sum($posAbs), 'absPhys' => $abs['physical'] ?? 0, 'absMaxElem' => $elemAbs ? max($elemAbs) : 0,
		'skills' => $skills, 'skillMax' => array_diff_key($skills, ['ML' => 1]) ? max(array_diff_key($skills, ['ML' => 1, 'fireML' => 1, 'iceML' => 1, 'earthML' => 1, 'energyML' => 1, 'holyML' => 1, 'deathML' => 1, 'healingML' => 1]) ?: [0]) : 0, 'ml' => $skills['ML'] ?? 0,
		'imbue' => $r['imbue'], 'tier' => $app[$id]['tierclass'] ?? 0,
		'crit' => (int)($a['criticalhitchance'] ?? 0) . '/' . (int)($a['criticalhitdamage'] ?? 0),
		'leech' => (int)($a['lifeleechamount'] ?? 0) . '/' . (int)($a['manaleechamount'] ?? 0),
		'speed' => (int)($a['speed'] ?? 0), 'augments' => count($r['augments']),
		'npcBuy' => $app[$id]['npcbuy'] ?? 0, 'npcSale' => $app[$id]['npcsale'] ?? 0, 'tokenSale' => isset($app[$id]['tokensale']) ? 1 : 0,
		'market' => $wiki[$id]['market'] ?? null,
		'consumable' => (isset($a['charges']) || isset($a['duration']) || isset($a['transformequipto']) || isset($a['showduration']) || isset($a['showcharges'])) ? 1 : 0,
	];
	// sources (also by name: active/inactive ring ids etc.)
	$sameName = $items['byName'][strtolower($r['name'])] ?? [$id];
	$dl = [];
	foreach ($sameName as $sid) foreach ($drops[$sid] ?? [] as $d) $dl[$d[0]] = $d;
	usort($dl, fn($x, $y) => $y[1] <=> $x[1]);
	$reg = array_values(array_filter($dl, fn($d) => !$d[2] && $d[3] > 0));
	$bos = array_values(array_filter($dl, fn($d) => $d[2]));
	$q = []; $sr = [];
	foreach ($sameName as $sid) { foreach ($quest[$sid] ?? [] as $x) $q[$x] = true; foreach ($scriptRefs[$sid] ?? [] as $x => $_) $sr[$x] = true; }
	$src = [];
	if ($reg) $src[] = 'drop: ' . $reg[0][0] . ' ' . round($reg[0][1] / 1000, 2) . '%' . (count($reg) > 1 ? ' +' . (count($reg) - 1) : '');
	if ($bos) $src[] = 'boss: ' . $bos[0][0] . ' ' . round($bos[0][1] / 1000, 2) . '%' . (count($bos) > 1 ? ' +' . (count($bos) - 1) : '');
	if ($q) $src[] = 'chest: ' . implode('/', array_slice(array_keys($q), 0, 2));
	if ($row['npcSale']) $src[] = 'NPC ' . $row['npcSale'] . 'gp';
	if ($row['tokenSale']) $src[] = 'token NPC';
	if (!$q && $sr) $src[] = 'script: ' . implode(', ', array_map(fn($p) => basename(dirname($p)) . '/' . basename($p), array_slice(array_keys($sr), 0, 2)));
	$row['src'] = implode('; ', $src) ?: 'none found';
	$bag = (bool)array_filter(array_keys($sr), fn($p) => str_contains($p, 'reward_bags') || str_contains($p, 'soul_war'));
	$row['srcKind'] = $q ? 'quest' : ($reg ? 'drop' : ($bos ? 'boss' : ($bag ? 'boss' : ($sr ? 'script' : ($row['npcSale'] || $row['tokenSale'] ? 'npc' : 'none')))));
	if ($bag) $row['src'] .= ' (boss reward bag)';
	$row['regDrop'] = (bool)$reg; $row['bossDrop'] = (bool)$bos; $row['questSrc'] = (bool)($q || $sr);
	// dedupe active/inactive copies: same name+cat keeps the strongest record
	$key = $cat . '|' . strtolower($r['name']);
	$score = $row['armor'] + $row['defense'] + $row['attack'] + $row['absTotal'] + array_sum($skills) + $row['imbue'] + $row['level'] / 1000;
	if (isset($seen[$key]) && $seen[$key]['score'] >= $score) continue;
	$row['score'] = $score;
	$seen[$key] = $row;
}
$rows = array_values($seen);
$fh = fopen(WORK . '/equipment.csv', 'w');
fputcsv($fh, ['id', 'name', 'cat', 'level', 'band', 'voc', 'armor', 'defense', 'extradef', 'attack', 'eattack', 'etype', 'wandAvg', 'abs', 'absTotal', 'skills', 'imbue', 'tier', 'crit', 'leech', 'speed', 'augments', 'npcBuy', 'npcSale', 'market', 'src', 'srcKind', 'consumable']);
foreach ($rows as $r) fputcsv($fh, [$r['id'], $r['name'], $r['cat'], $r['level'], $r['band'], $r['voc'], $r['armor'], $r['defense'], $r['extradef'], $r['attack'], $r['eattack'], $r['etype'], $r['wandAvg'], json_encode($r['abs']), $r['absTotal'], json_encode($r['skills']), $r['imbue'], $r['tier'], $r['crit'], $r['leech'], $r['speed'], $r['augments'], $r['npcBuy'], $r['npcSale'], $r['market'], $r['src'], $r['srcKind'], $r['consumable']]);
fclose($fh);
file_put_contents(WORK . '/equipment.json', json_encode($rows));

// ---- report ----
$cats = ['helmet', 'armor', 'legs', 'boots', 'shield', 'spellbook', 'amulet', 'ring', 'quiver', 'sword', 'axe', 'club', 'distance', 'wand', 'rod', 'fist'];
$out = "## Equipment counts by required level band and slot (deduplicated by name; items with no source found included)\n\n| Slot | " . implode(' | ', array_map(fn($b) => $b === 400 ? '400+' : (string)$b, $bands)) . " | of which no source found |\n|---|" . str_repeat('---|', count($bands) + 1) . "\n";
foreach ($cats as $c) {
	$line = "| $c |";
	foreach ($bands as $b) $line .= ' ' . count(array_filter($rows, fn($r) => $r['cat'] === $c && $r['band'] === $b)) . ' |';
	$line .= ' ' . count(array_filter($rows, fn($r) => $r['cat'] === $c && $r['srcKind'] === 'none')) . ' |';
	$out .= $line . "\n";
}
// source mix per band
$out .= "\n### Where gear comes from, by level band (share of items in the band)\n\n| Band | Items | Regular drop | Boss drop/bag only | Quest chest | Other script | NPC only | None found |\n|---|---|---|---|---|---|---|---|\n";
foreach ($bands as $b) {
	$x = array_filter($rows, fn($r) => $r['band'] === $b); $n = count($x) ?: 1;
	$cnt = fn($k) => count(array_filter($x, fn($r) => $r['srcKind'] === $k));
	$out .= "| " . ($b === 400 ? '400+' : $b) . " | " . count($x) . " | " . round(100 * $cnt('drop') / $n) . "% | " . round(100 * $cnt('boss') / $n) . "% | " . round(100 * $cnt('quest') / $n) . "% | " . round(100 * $cnt('script') / $n) . "% | " . round(100 * $cnt('npc') / $n) . "% | " . round(100 * $cnt('none') / $n) . "% |\n";
}
// ceilings: cumulative "usable at level T" over items with a source found
$thr = [0, 50, 100, 150, 200, 250, 300, 400, 9999];
$best = function (array $xs, string $k) { $b = null; foreach ($xs as $r) { $v = is_array($k) ? 0 : $r[$k]; if ($v > 0 && ($b === null || $v > $b[$k] || ($v == $b[$k] && $r['level'] < $b['level']))) $b = $r; } return $b; };
$cell = function ($b, $k, $suffix = '') { return $b ? ($b[$k] . $suffix . ' ' . $b['name'] . ($b['level'] ? " (L{$b['level']})" : '')) : '-'; };
$out .= "\n## Best-in-slot ceilings (usable at level T = required level <= T; only items with a known source; charged/timed items such as stone skin amulet, might ring, power ring excluded)\n\nEach cell: best value, the item, its level. Resist = sum of positive elemental+physical protection %. Imbue = imbuement slots; Tier = forge upgrade classification (0 = cannot be forged).\n";
foreach ($cats as $c) {
	$xs = array_values(array_filter($rows, fn($r) => $r['cat'] === $c && $r['srcKind'] !== 'none' && !$r['consumable']));
	$weapon = in_array($c, ['sword', 'axe', 'club', 'distance', 'fist'], true);
	$wand = in_array($c, ['wand', 'rod'], true);
	if ($weapon) $hdr = ['Attack (phys+elem)', 'Defense', 'Best skill', 'ML', 'Imbue', 'Tier'];
	elseif ($wand) $hdr = ['Avg damage', 'ML', 'Resist total', 'Imbue', 'Tier'];
	else $hdr = ['Armor', 'Defense', 'Best skill', 'ML', 'Resist total', 'Phys %', 'Best single elem %', 'Imbue', 'Tier'];
	$out .= "\n### " . ucfirst($c) . "\n\n| T | " . implode(' | ', $hdr) . " |\n|---|" . str_repeat('---|', count($hdr)) . "\n";
	foreach ($thr as $t) {
		$u = array_values(array_filter($xs, fn($r) => $r['level'] <= $t));
		foreach ($u as &$r) { $r['atkTot'] = $r['attack'] + $r['eattack']; } unset($r);
		$cells = [];
		if ($weapon) {
			$cells = [$cell($best($u, 'atkTot'), 'atkTot'), $cell($best($u, 'defense'), 'defense'), $cell($best($u, 'skillMax'), 'skillMax', ''), $cell($best($u, 'ml'), 'ml'), $cell($best($u, 'imbue'), 'imbue'), $cell($best($u, 'tier'), 'tier')];
		} elseif ($wand) {
			$cells = [$cell($best($u, 'wandAvg'), 'wandAvg'), $cell($best($u, 'ml'), 'ml'), $cell($best($u, 'absTotal'), 'absTotal', '%'), $cell($best($u, 'imbue'), 'imbue'), $cell($best($u, 'tier'), 'tier')];
		} else {
			$cells = [$cell($best($u, 'armor'), 'armor'), $cell($best($u, 'defense'), 'defense'), $cell($best($u, 'skillMax'), 'skillMax'), $cell($best($u, 'ml'), 'ml'), $cell($best($u, 'absTotal'), 'absTotal', '%'), $cell($best($u, 'absPhys'), 'absPhys', '%'), $cell($best($u, 'absMaxElem'), 'absMaxElem', '%'), $cell($best($u, 'imbue'), 'imbue'), $cell($best($u, 'tier'), 'tier')];
		}
		$out .= "| " . ($t === 9999 ? 'any' : $t) . " | " . implode(' | ', $cells) . " |\n";
	}
}
file_put_contents(WORK . '/out-equipment.md', $out);
echo strlen($out), " bytes; rows ", count($rows), "\n";
