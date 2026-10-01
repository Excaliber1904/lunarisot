<?php
// Shared parsing for the loot audit (audit.php, apply.php).
declare(strict_types=1);

const RARITY_CHANCE = [
	// TibiaWiki's rarity words -> a Canary chance (1/100000) for an item we add without statistics: the middle of
	// each band as TibiaWiki defines them (always 100%, common 25-99.99%, uncommon 5-24.99%, semi-rare 1-4.99%,
	// rare 0.2-0.99%, very rare below 0.2%)
	'always' => 100000, 'common' => 40000, 'uncommon' => 12000, 'semi-rare' => 2500, 'rare' => 500, 'very rare' => 120,
];

function loadItemsXml(string $file): array
{
	$byId = [];
	$byName = [];
	$xml = (string)file_get_contents($file);
	preg_match_all('/<item\s+([^>]*?)\/?>/', $xml, $m);
	foreach ($m[1] as $attrs) {
		preg_match_all('/(\w+)="([^"]*)"/', $attrs, $a, PREG_SET_ORDER);
		$at = [];
		foreach ($a as $kv) {
			$at[$kv[1]] = html_entity_decode($kv[2], ENT_QUOTES);
		}
		if (!isset($at['name'])) {
			continue;
		}
		$from = isset($at['id']) ? (int)$at['id'] : (int)($at['fromid'] ?? 0);
		$to = isset($at['id']) ? (int)$at['id'] : (int)($at['toid'] ?? 0);
		for ($id = $from; $id <= $to && $id > 0; $id++) {
			$byId[$id] = ['name' => $at['name'], 'article' => $at['article'] ?? '', 'plural' => $at['plural'] ?? null];
			$byName[strtolower($at['name'])][] = $id;
		}
	}
	return ['byId' => $byId, 'byName' => $byName];
}

function infoboxField(string $text, string $field): ?string
{
	if (preg_match('/^\|\s*' . preg_quote($field, '/') . '\s*=[ \t]*(.*)$/mi', $text, $m)) {
		$v = trim($m[1]);
		return $v === '' ? null : $v;
	}
	return null;
}

// wiki item name => ['ids' => [client ids that exist in our items.xml], 'stackable' => bool|null]
function wikiItemIds(array $wikiItems, array $items): array
{
	$out = [];
	foreach ($wikiItems as $name => $text) {
		$ids = [];
		$stackable = null;
		if (is_string($text)) {
			if (($v = infoboxField($text, 'itemid')) !== null && preg_match_all('/\d+/', $v, $m)) {
				foreach ($m[0] as $id) {
					if (isset($items['byId'][(int)$id])) {
						$ids[] = (int)$id;
					}
				}
			}
			$s = infoboxField($text, 'stackable');
			$stackable = $s === null ? null : str_starts_with(strtolower($s), 'yes');
		}
		// no itemid on the page: our item of that name; an itemid we don't define (a newer item, or the pickupable
		// Dragon Trophy 44158 while our "dragon trophy" 2681 is the wall one) stays unresolved, never a namesake
		$pageIds = is_string($text) && ($v = infoboxField($text, 'itemid')) !== null && preg_match('/\d/', $v);
		if (!$ids && !$pageIds && isset($items['byName'][strtolower($name)])) {
			$ids = $items['byName'][strtolower($name)];
		}
		$out[$name] = ['ids' => array_values(array_unique($ids)), 'stackable' => $stackable, 'page_ids' => $pageIds ? (string)infoboxField((string)$text, 'itemid') : null];
	}
	return $out;
}

// the text between "{{Name" and its matching "}}", starting at $start
function braceBlock(string $text, int $start): string
{
	$depth = 0;
	$len = strlen($text);
	for ($i = $start; $i < $len - 1; $i++) {
		if ($text[$i] === '{' && $text[$i + 1] === '{') {
			$depth++;
			$i++;
		} elseif ($text[$i] === '}' && $text[$i + 1] === '}') {
			$depth--;
			$i++;
			if ($depth === 0) {
				return substr($text, $start, $i + 1 - $start);
			}
		}
	}
	return substr($text, $start);
}

function parseAmount(?string $s): ?array
{
	if ($s === null) {
		return null;
	}
	$s = trim($s);
	if (preg_match('/^(\d+)\s*-\s*(\d+)$/', $s, $m)) {
		return [max(1, (int)$m[1]), (int)$m[2]];
	}
	if (preg_match('/^(\d+)$/', $s, $m)) {
		return [max(1, (int)$m[1]), (int)$m[1]];
	}
	return null; // "?", "1+", ...
}

function parseWikiCreature(string $title, string $text): array
{
	$num = function (?string $v): ?int {
		if ($v === null || !preg_match('/^\s*([\d,.]+)\s*$/', $v, $m)) {
			return null;
		}
		return (int)str_replace([',', '.'], '', $m[1]);
	};
	$c = [
		'title' => $title,
		'name' => infoboxField($text, 'name') ?? $title,
		'actualname' => infoboxField($text, 'actualname'),
		'hp' => $num(infoboxField($text, 'hp')),
		'exp' => $num(infoboxField($text, 'exp')),
		'armor' => $num(infoboxField($text, 'armor')),
		'speed' => $num(infoboxField($text, 'speed')),
		'isboss' => strtolower((string)infoboxField($text, 'isboss')) === 'yes',
		'bosstiaryclass' => infoboxField($text, 'bosstiaryclass'),
		'loot' => [],
		'has_loot_field' => false,
	];
	if (preg_match('/^\|\s*loot\s*=/mi', $text, $m, PREG_OFFSET_CAPTURE)) {
		$c['has_loot_field'] = true;
		$pos = strpos($text, '{{', $m[0][1]);
		$nextField = preg_match('/^\|\s*\w+\s*=/m', $text, $n, PREG_OFFSET_CAPTURE, $m[0][1] + 3) ? $n[0][1] : strlen($text);
		if ($pos !== false && $pos < $nextField) {
			$block = braceBlock($text, $pos);
			if (preg_match_all('/\{\{Loot Item\|([^{}]*)\}\}/i', $block, $li)) {
				foreach ($li[1] as $args) {
					$parts = array_map('trim', explode('|', $args));
					$positional = array_values(array_filter($parts, fn($p) => !str_contains($p, '=')));
					$amount = null;
					if ($positional && preg_match('/^[\d\-+? ]+$/', $positional[0])) {
						$amount = array_shift($positional);
					}
					$name = $positional[0] ?? null;
					if ($name === null || $name === '') {
						continue;
					}
					$rarity = isset($positional[1]) ? strtolower($positional[1]) : null;
					$c['loot'][] = ['name' => $name, 'amount_text' => $amount, 'amount' => parseAmount($amount), 'rarity' => $rarity];
				}
			}
		}
	}
	return $c;
}

function versionKey(string $v): array
{
	return array_map('intval', array_slice(preg_split('/[^\d]+/', $v), 0, 3));
}

// the most useful statistics block: the newest version with at least 50 kills, else the one with the most kills
function parseLootStats(?string $text): ?array
{
	if (!is_string($text)) {
		return null;
	}
	$blocks = [];
	$offset = 0;
	while (preg_match('/\{\{Loot2(_RC)?/i', $text, $m, PREG_OFFSET_CAPTURE, $offset)) {
		$start = $m[0][1];
		$block = braceBlock($text, $start);
		$offset = $start + max(1, strlen($block));
		$b = ['rc' => !empty($m[1][0]), 'version' => '', 'kills' => 0, 'items' => []];
		if (preg_match('/\|\s*version\s*=\s*([^\n|]+)/', $block, $v)) {
			$b['version'] = trim($v[1]);
		}
		if (preg_match('/\|\s*kills\s*=\s*(\d+)/', $block, $k)) {
			$b['kills'] = (int)$k[1];
		}
		if (preg_match_all('/^\|([^|=\n]+?),\s*times:\s*(\d+)(?:,\s*amount:\s*([\d\-]+))?/m', $block, $it, PREG_SET_ORDER)) {
			foreach ($it as $row) {
				$name = trim($row[1]);
				if (strcasecmp($name, 'Empty') === 0 || (int)$row[2] === 0) { // "times:0": never seen
					continue;
				}
				$amount = isset($row[3]) && $row[3] !== '' ? parseAmount($row[3]) : [1, 1];
				$b['items'][$name] = ['times' => (int)$row[2], 'amount' => $amount];
			}
		}
		$blocks[] = $b;
	}
	if (!$blocks) {
		return null;
	}
	$good = array_filter($blocks, fn($b) => $b['kills'] >= 50);
	$pool = $good ?: $blocks;
	usort($pool, function ($a, $b) use ($good) {
		if ($good) {
			return versionKey($b['version']) <=> versionKey($a['version']);
		}
		return $b['kills'] <=> $a['kills'];
	});
	$best = $pool[0];
	$best['max_kills'] = max(array_column($blocks, 'kills'));
	$best['all_names'] = [];
	foreach ($blocks as $b) {
		foreach ($b['items'] as $n => $_) {
			$best['all_names'][strtolower($n)] = true;
		}
	}
	return $best;
}

// Our monster files: name => [file, health, experience, loot entries with their line text]
function loadOurMonsters(string $repo): array
{
	$out = [];
	$base = "$repo/server/data-otservbr-global/monster";
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($base, FilesystemIterator::SKIP_DOTS));
	$files = [];
	foreach ($it as $f) {
		if ($f->isFile() && str_ends_with($f->getFilename(), '.lua')) {
			$files[] = $f->getPathname();
		}
	}
	sort($files);
	foreach ($files as $path) {
		$text = (string)file_get_contents($path);
		if (!preg_match('/Game\.createMonsterType\("([^"]+)"\)/', $text, $m)) {
			continue;
		}
		$name = $m[1];
		$rel = str_replace('\\', '/', substr($path, strlen("$repo/server/")));
		$entry = [
			'file' => $rel,
			'health' => preg_match('/^monster\.maxHealth\s*=\s*(\d+)/m', $text, $h) ? (int)$h[1] : (preg_match('/^monster\.health\s*=\s*(\d+)/m', $text, $h2) ? (int)$h2[1] : null),
			'experience' => preg_match('/^monster\.experience\s*=\s*(\d+)/m', $text, $e) ? (int)$e[1] : null,
			// the name players see ("a nomad" for the type "Nomad Blue")
			'shown' => preg_match('/^monster\.description\s*=\s*"(?:(?:a|an|the)\s+)?([^"]+)"/mi', $text, $d) ? $d[1] : null,
			'reward_boss' => (bool)preg_match('/\brewardBoss\s*=\s*true/', $text),
			'loot' => [],
			'has_loot' => false,
		];
		if (preg_match('/^monster\.loot\s*=\s*\{/m', $text, $l, PREG_OFFSET_CAPTURE)) {
			$entry['has_loot'] = true;
			$start = $l[0][1] + strlen($l[0][0]) - 1;
			// the loot table up to its closing brace
			$depth = 0;
			for ($i = $start; $i < strlen($text); $i++) {
				if ($text[$i] === '{') {
					$depth++;
				} elseif ($text[$i] === '}') {
					$depth--;
					if ($depth === 0) {
						break;
					}
				}
			}
			$block = substr($text, $start, $i - $start + 1);
			foreach (explode("\n", $block) as $line) {
				if (!preg_match('/^\s*\{(.*)\},?\s*(--.*)?$/', $line, $lm) || !preg_match('/\b(name|id)\s*=/', $lm[1])) {
					continue;
				}
				$e = ['line' => rtrim($line), 'name' => null, 'id' => null, 'chance' => null, 'min' => null, 'max' => null, 'unique' => false];
				if (preg_match('/\bname\s*=\s*"([^"]*)"/', $lm[1], $x)) {
					$e['name'] = $x[1];
				}
				if (preg_match('/\bid\s*=\s*(\d+)/', $lm[1], $x)) {
					$e['id'] = (int)$x[1];
				}
				if (preg_match('/\bchance\s*=\s*(\d+)/', $lm[1], $x)) {
					$e['chance'] = (int)$x[1];
				}
				if (preg_match('/\bminCount\s*=\s*(\d+)/', $lm[1], $x)) {
					$e['min'] = (int)$x[1];
				}
				if (preg_match('/\bmaxCount\s*=\s*(\d+)/', $lm[1], $x)) {
					$e['max'] = (int)$x[1];
				}
				$e['unique'] = (bool)preg_match('/\bunique\s*=\s*true/', $lm[1]);
				$e['other'] = (bool)preg_match('/\b(subType|text|actionId|child)\s*=/', $lm[1]);
				$entry['loot'][] = $e;
			}
		}
		$out[$name] = $out[$name] ?? $entry; // first file wins (as Canary: a second type with the same name is refused)
	}
	return $out;
}

function ourItemId(array $e, array $items): ?int
{
	if ($e['id'] !== null) {
		return $e['id'];
	}
	$ids = $items['byName'][strtolower((string)$e['name'])] ?? [];
	return $ids[0] ?? null;
}

// ids a wiki item name stands for (its page's itemid, else our items.xml name)
function wikiIdsFor(string $name, array $items, array $wikiItemIds): array
{
	$info = $wikiItemIds[$name] ?? null;
	if ($info !== null) {
		return $info['ids'];
	}
	return $items['byName'][strtolower($name)] ?? [];
}

// The amount (stackable items) a creature should drop:
// 1. TibiaWiki's loot statistics when the sample is big enough to have seen the whole range (version 10+, at least 30
//    drops and 5 drops per possible amount): the observed range is the real one (e.g. Dragon Ham 1-2 in 10,517 drops,
//    although the infobox still says 1-3);
// 2. else the infobox amount (for a boss only widening ours: its infobox ranges come from a handful of kills);
// 3. else ours, widened to anything the statistics have seen (a small sample can't say the range is narrower).
function amountTarget(?array $infobox, ?array $stat, ?string $statVersion, array $ours, bool $boss = false): array
{
	if ($stat !== null) {
		[$smin, $smax] = $stat['amount'];
		$major = (int)(versionKey((string)$statVersion)[0] ?? 0);
		if ($major >= 10 && $stat['times'] >= max(30, 5 * ($smax - $smin + 1))) {
			return [[$smin, $smax], 'statistics'];
		}
	}
	// an infobox far above anything the statistics saw is a typo (Orc Cult Priest: gold "1-1816", 1-185 seen)
	if ($infobox !== null && $stat !== null && $stat['times'] >= 10 && $infobox[1] > 3 * max(1, $stat['amount'][1])) {
		return [[min($ours[0], $stat['amount'][0]), max($stat['amount'][1], min($ours[1], 3 * $stat['amount'][1]))], 'statistics (infobox looks wrong)'];
	}
	if ($infobox !== null) {
		// a boss: widen ours, unless ours has nothing in common with it (then ours was simply wrong)
		if ($boss && $ours[1] >= $infobox[0] && $ours[0] <= $infobox[1]) {
			return [[min($ours[0], $infobox[0]), max($ours[1], $infobox[1])], 'infobox (widened, boss)'];
		}
		return [$infobox, 'infobox'];
	}
	if ($stat !== null) {
		return [[min($ours[0], $stat['amount'][0]), max($ours[1], $stat['amount'][1])], 'statistics (widened)'];
	}
	return [$ours, 'ours'];
}

function compareLoot(array $m, array $w, ?array $stats, array $items, array $wikiItemIds, array $droppedBy = []): array
{
	$boss = $w['isboss'] || ($stats['rc'] ?? false);
	$creature = strtolower($w['name']);
	$diff = ['actions' => [], 'kept' => [], 'unresolved' => [], 'matched' => 0, 'wiki_count' => count($w['loot']), 'our_count' => count($m['loot'])];
	// statistics: chosen block by id, and every id any block has seen
	$statById = [];
	foreach ($stats['items'] ?? [] as $n => $s) {
		foreach (wikiIdsFor($n, $items, $wikiItemIds) as $id) {
			$statById[$id] = $s;
		}
	}
	$seenIds = [];
	foreach (array_keys($stats['all_names'] ?? []) as $lower) {
		foreach ($wikiItemIds as $n => $info) {
			if (strtolower($n) === $lower) {
				foreach ($info['ids'] as $id) {
					$seenIds[$id] = true;
				}
			}
		}
		foreach ($items['byName'][$lower] ?? [] as $id) {
			$seenIds[$id] = true;
		}
	}
	$matchedIds = [];
	$handledIds = [];
	$used = [];
	foreach ($w['loot'] as $wl) {
		$ids = wikiIdsFor($wl['name'], $items, $wikiItemIds);
		$stackable = $wikiItemIds[$wl['name']]['stackable'] ?? null;
		if (!$ids) {
			$diff['unresolved'][] = $wl['name'] . (isset($wikiItemIds[$wl['name']]['page_ids']) ? ' (TibiaWiki item id ' . $wikiItemIds[$wl['name']]['page_ids'] . ', not in our items.xml)' : '');
			continue;
		}
		// one item listed twice under two names ("Insectoid Eggs" and "Insectoid Egg"): the first one counts
		if (array_intersect($ids, $handledIds)) {
			continue;
		}
		array_push($handledIds, ...$ids);
		$found = null;
		foreach ($m['loot'] as $i => $e) {
			if (!isset($used[$i]) && ($oid = ourItemId($e, $items)) !== null && in_array($oid, $ids, true)) {
				$found = $i;
				break;
			}
		}
		$st = null;
		foreach ($ids as $id) {
			$st ??= $statById[$id] ?? null;
		}
		if ($stackable === null) {
			$stackable = ($wl['amount'][1] ?? 1) > 1 || ($st['amount'][1] ?? 1) > 1;
		}
		if ($found === null) {
			[$amount, $amountSource] = $stackable ? amountTarget($wl['amount'], $st, $stats['version'] ?? null, [1, 1]) : [[1, 1], 'not stackable'];
			$bigSample = ($stats['kills'] ?? 0) >= 100 || ($st['times'] ?? 0) >= 10;
			if ($st && ($stats['kills'] ?? 0) > 0 && ($bigSample || !isset(RARITY_CHANCE[$wl['rarity'] ?? '']))) {
				$chance = (int)max(1, round(100000 * min(1, $st['times'] / $stats['kills'])));
				$chanceSource = sprintf('statistics %d/%d kills', $st['times'], $stats['kills']);
			} elseif (isset(RARITY_CHANCE[$wl['rarity'] ?? ''])) {
				$chance = RARITY_CHANCE[$wl['rarity']];
				$chanceSource = 'TibiaWiki rarity "' . $wl['rarity'] . '"';
			} elseif (in_array(strtolower($wl['name']), ['gold coin', 'platinum coin', 'crystal coin'], true)) {
				$chance = 100000; // coins with no rarity: bosses' coins always drop
				$chanceSource = 'coins, no rarity on TibiaWiki (always)';
			} else {
				$chance = 1000;
				$chanceSource = 'no rarity on TibiaWiki (1%)';
			}
			$diff['actions'][] = ['do' => 'add', 'name' => $wl['name'], 'id' => $ids[0], 'chance' => $chance, 'chance_source' => $chanceSource, 'amount' => $amount, 'amount_source' => $amountSource, 'stackable' => $stackable];
			continue;
		}
		$used[$found] = true;
		$matchedIds[ourItemId($m['loot'][$found], $items)] = $found;
		$diff['matched']++;
		$e = $m['loot'][$found];
		$ours = [$e['min'] ?? 1, $e['max'] ?? 1];
		if ($stackable) {
			[$want, $source] = amountTarget($wl['amount'], $st, $stats['version'] ?? null, $ours, $boss);
			// several entries of one item (old files split gold above 100 into two lines): the amount is for all of them
			$dupes = [];
			foreach ($m['loot'] as $i => $e2) {
				if ($i !== $found && !isset($used[$i]) && ourItemId($e2, $items) === ourItemId($e, $items)) {
					$dupes[] = $i;
				}
			}
			if ($dupes && $source !== 'ours' && $source !== 'statistics (widened)') {
				foreach ($dupes as $i) {
					$used[$i] = true;
					$diff['actions'][] = ['do' => 'remove', 'name' => $wl['name'], 'line' => $m['loot'][$i]['line'], 'why' => 'second entry of the same item, merged into one (' . $want[0] . '-' . $want[1] . ')'];
				}
			}
			if ($want !== $ours) {
				$diff['actions'][] = ['do' => 'amount', 'name' => $wl['name'], 'line' => $e['line'], 'from' => $ours, 'to' => $want, 'source' => $source];
			}
		}
	}
	foreach ($m['loot'] as $i => $e) {
		if (isset($used[$i])) {
			continue;
		}
		$oid = ourItemId($e, $items);
		$name = $oid !== null ? ($items['byId'][$oid]['name'] ?? (string)$e['name']) : (string)$e['name'];
		if ($oid !== null && isset($seenIds[$oid])) {
			$diff['kept'][] = ['name' => $name, 'why' => 'not in the infobox, but in the loot statistics'];
		} elseif ($oid !== null && isset($droppedBy[$oid][$creature])) {
			$diff['kept'][] = ['name' => $name, 'why' => 'not in the infobox, but the item\'s page says this creature drops it'];
		} elseif ($oid !== null && isset($matchedIds[$oid])) {
			$diff['kept'][] = ['name' => $name, 'why' => 'second entry of an item whose amount stays'];
		} elseif ($e['other']) {
			$diff['kept'][] = ['name' => $name, 'why' => 'a special entry (subType, text or action id)'];
		} elseif ($stats && $stats['max_kills'] < 50) {
			$diff['kept'][] = ['name' => $name, 'why' => 'too few kills in the TibiaWiki statistics to say it never drops (' . $stats['max_kills'] . ')'];
		} elseif (count($w['loot']) >= 3 && !$diff['unresolved']) {
			$diff['actions'][] = ['do' => 'remove', 'name' => $name, 'line' => $e['line'], 'why' => 'TibiaWiki lists ' . count($w['loot']) . ' items for it and its loot statistics' . ($stats ? ' (' . ($stats['kills'] ?? 0) . ' kills)' : '') . ' never had this one'];
		} else {
			$diff['kept'][] = ['name' => $name, 'why' => count($w['loot']) < 3 ? 'TibiaWiki lists fewer than 3 items' : 'some TibiaWiki items could not be matched'];
		}
	}
	return $diff;
}