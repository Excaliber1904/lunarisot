<?php
// Loot audit: every creature's loot in our monster files against TibiaWiki (owner, 2026-10-01: "accurately reflect
// the loot dropped by creatures ... not the loot rate ... but the loot type and quantity").
//   tools\php\php.exe tools\loot-audit\audit.php <repo> <wiki dir from fetch-wiki.php> <out dir>
// Writes <out dir>/audit.json (per creature: our entries, the wiki's list, the differences) and summary.txt.
// Nothing is changed here; apply.php writes the fixes.
declare(strict_types=1);

[$script, $repo, $wikiDir, $outDir] = array_pad($argv, 4, null);
if ($outDir === null) {
	fwrite(STDERR, "usage: php audit.php <repo> <wiki dir> <out dir>\n");
	exit(2);
}
@mkdir($outDir, 0777, true);
require __DIR__ . '/lib.php';

$wikiCreatures = json_decode((string)file_get_contents("$wikiDir/creatures.json"), true);
$wikiStats = json_decode((string)file_get_contents("$wikiDir/lootstats.json"), true);
$wikiItems = json_decode((string)file_get_contents("$wikiDir/items.json"), true);

$items = loadItemsXml("$repo/server/data/items/items.xml");
$wikiItemIds = wikiItemIds($wikiItems, $items);
// item id => creatures its page says drop it ("droppedby"), lower case
$droppedBy = [];
foreach ($wikiItems as $name => $text) {
	if (is_string($text) && preg_match('/\|\s*droppedby\s*=\s*\{\{Dropped By\|([^}]*)\}\}/i', $text, $d)) {
		foreach ($wikiItemIds[$name]['ids'] ?? [] as $id) {
			foreach (explode('|', $d[1]) as $c) {
				if (trim($c) !== '') {
					$droppedBy[$id][strtolower(trim($c))] = true;
				}
			}
		}
	}
}

// wiki creatures by lower-case name (infobox name, actualname and page title)
$wiki = [];
foreach ($wikiCreatures as $title => $text) {
	$c = parseWikiCreature($title, $text);
	foreach (array_unique([strtolower($c['name']), strtolower($c['actualname'] ?? ''), strtolower(preg_replace('/ \(.*\)$/', '', $title))]) as $key) {
		if ($key !== '' && !isset($wiki[$key])) {
			$wiki[$key] = $c;
		}
	}
}

$ours = loadOurMonsters($repo);
$report = [];
$totals = ['creatures' => 0, 'matched' => 0, 'not on TibiaWiki' => 0, 'add' => 0, 'remove' => 0, 'amount' => 0, 'kept extras' => 0, 'unresolved' => 0, 'hp differs' => 0, 'exp differs' => 0, 'loot right' => 0];
foreach ($ours as $name => $m) {
	$totals['creatures']++;
	// by name, else by the name players see (variants such as "Nomad Blue", "Feroxa5")
	$w = $wiki[strtolower($name)] ?? ($m['shown'] !== null ? ($wiki[strtolower($m['shown'])] ?? null) : null);
	if ($w === null) {
		$totals['not on TibiaWiki']++;
		$report[$name] = ['file' => $m['file'], 'wiki' => null, 'our_count' => count($m['loot'])];
		continue;
	}
	$totals['matched']++;
	$stats = parseLootStats($wikiStats['Loot Statistics:' . $w['title']] ?? null);
	$diff = compareLoot($m, $w, $stats, $items, $wikiItemIds, $droppedBy);
	// a creature without any loot here is often meant to drop nothing (a boss's earlier form, a summon, a copy):
	// only a regular creature of that very name gets the wiki's loot; the rest are listed for a look by hand
	$byOwnName = isset($wiki[strtolower($name)]);
	if (!$m['has_loot'] || count($m['loot']) === 0) {
		if (!$byOwnName || $w['isboss'] || $m['reward_boss'] || count($w['loot']) < 3) {
			$diff['skipped'] = array_values(array_filter($diff['actions'], fn($a) => $a['do'] === 'add'));
			$diff['actions'] = array_values(array_filter($diff['actions'], fn($a) => $a['do'] !== 'add'));
			$totals['skipped (no loot here)'] = ($totals['skipped (no loot here)'] ?? 0) + count($diff['skipped']);
		}
	}
	foreach ($diff['actions'] as $a) {
		$totals[$a['do']]++;
	}
	$totals['kept extras'] += count($diff['kept']);
	$totals['unresolved'] += count($diff['unresolved']);
	$statDiff = [];
	if ($w['hp'] !== null && $m['health'] !== null && (int)$w['hp'] !== (int)$m['health']) {
		$statDiff['hp'] = [$m['health'], $w['hp']];
		$totals['hp differs']++;
	}
	if ($w['exp'] !== null && $m['experience'] !== null && (int)$w['exp'] !== (int)$m['experience']) {
		$statDiff['exp'] = [$m['experience'], $w['exp']];
		$totals['exp differs']++;
	}
	if (!$diff['actions']) {
		$totals['loot right']++;
	}
	$report[$name] = ['file' => $m['file'], 'wiki' => $w['title'], 'isboss' => $w['isboss'], 'stats' => $stats ? ['version' => $stats['version'], 'kills' => $stats['kills'], 'rc' => $stats['rc']] : null, 'stat_diff' => $statDiff] + $diff;
}

file_put_contents("$outDir/audit.json", json_encode($report, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
$lines = [];
foreach ($totals as $k => $v) {
	$lines[] = sprintf('%-18s %d', $k, $v);
}
file_put_contents("$outDir/summary.txt", implode("\n", $lines) . "\n");
echo implode("\n", $lines) . "\n";