<?php
// Writes the loot audit's changes into the monster files (server/ and deploy/server-overrides/, the override is created
// when the file had none). Only the loot table changes: amounts (minCount/maxCount) of stackable items, missing items
// added at the end, items TibiaWiki never saw removed, and a one-line note above the table. Chances of existing items
// are left alone (the owner: the loot rate is the server's choice).
//   tools\php\php.exe tools\loot-audit\apply.php <repo> <audit.json> [--dry-run]
// Writes <audit dir>/changes.txt (every change, per file) next to audit.json.
declare(strict_types=1);

[$script, $repo, $auditFile] = array_pad($argv, 3, null);
$dry = in_array('--dry-run', $argv, true);
if ($auditFile === null) {
	fwrite(STDERR, "usage: php apply.php <repo> <audit.json> [--dry-run]\n");
	exit(2);
}
require __DIR__ . '/lib.php';
$items = loadItemsXml("$repo/server/data/items/items.xml");
$audit = json_decode((string)file_get_contents($auditFile), true);
const NOTE = '-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)';
// forms that drop their boss's loot (Q1-016: killing the active form ends the fight): they get the boss's new table
const MIRRORS = ['The Blazing Time Guardian' => 'The Time Guardian', 'The Freezing Time Guardian' => 'The Time Guardian'];

// the loot entry line for a new item: by name when that name means this id to the engine, else by id
function newLine(array $a, array $items, string $indent): string
{
	$id = (int)$a['id'];
	$name = $items['byId'][$id]['name'] ?? null;
	// by name only when the name means just this one item (else the engine warns "Duplicate item name" at startup)
	// always by id: the engine also knows names from the client's own item list, so a name can be ambiguous to it
	// even when items.xml has it once (it then warns "Duplicate item name" at startup)
	$byName = false;
	$parts = [$byName ? 'name = "' . $name . '"' : 'id = ' . $id, 'chance = ' . (int)$a['chance']];
	if ($a['stackable']) {
		[$min, $max] = $a['amount'];
		if ($min > 1) {
			$parts[] = 'minCount = ' . $min;
		}
		if ($max > 1) {
			$parts[] = 'maxCount = ' . $max;
		}
	}
	return $indent . '{ ' . implode(', ', $parts) . ' },' . ($byName ? '' : ' -- ' . ($name ?? $a['name']));
}

function setAmount(string $line, array $to): string
{
	[$min, $max] = $to;
	$line = preg_replace('/,\s*minCount\s*=\s*\d+/', '', $line);
	$line = preg_replace('/,\s*maxCount\s*=\s*\d+/', '', $line);
	$extra = ($min > 1 ? ', minCount = ' . $min : '') . ($max > 1 ? ', maxCount = ' . $max : '');
	// after the chance (every entry has one), else before the closing brace
	if (preg_match('/chance\s*=\s*\d+/', $line)) {
		return preg_replace('/(chance\s*=\s*\d+)/', '$1' . $extra, $line, 1);
	}
	return preg_replace('/\s*\}(,?\s*(--.*)?)$/', $extra . ' }$1', $line, 1);
}

$log = [];
$filesChanged = 0;
$counts = ['add' => 0, 'remove' => 0, 'amount' => 0];
foreach ($audit as $creature => $r) {
	$actions = isset(MIRRORS[$creature]) ? [] : ($r['actions'] ?? []);
	if (!$actions) {
		continue;
	}
	$live = "$repo/server/" . $r['file'];
	$text = (string)file_get_contents($live);
	if (!preg_match('/^monster\.loot\s*=\s*\{/m', $text, $m, PREG_OFFSET_CAPTURE)) {
		$log[] = "SKIP $creature: no loot table in {$r['file']}";
		continue;
	}
	$eol = str_contains($text, "\r\n") ? "\r\n" : "\n";
	$start = $m[0][1];
	$open = $start + strlen($m[0][0]) - 1;
	$depth = 0;
	for ($i = $open; $i < strlen($text); $i++) {
		if ($text[$i] === '{') {
			$depth++;
		} elseif ($text[$i] === '}' && --$depth === 0) {
			break;
		}
	}
	$close = $i;
	$block = substr($text, $start, $close - $start + 1);
	$lines = preg_split('/\r?\n/', $block);
	$changes = [];
	foreach ($actions as $a) {
		if ($a['do'] === 'amount' || $a['do'] === 'remove') {
			$idx = array_search(rtrim($a['line']), array_map('rtrim', $lines), true);
			if ($idx === false) {
				$changes[] = "  ! line not found for {$a['do']} {$a['name']}: {$a['line']}";
				continue;
			}
			if ($a['do'] === 'remove') {
				$changes[] = "  - {$a['name']}: " . trim($lines[$idx]) . "  ({$a['why']})";
				array_splice($lines, $idx, 1);
			} else {
				$new = setAmount($lines[$idx], $a['to']);
				$changes[] = "  ~ {$a['name']}: {$a['from'][0]}-{$a['from'][1]} -> {$a['to'][0]}-{$a['to'][1]} ({$a['source']})";
				$lines[$idx] = $new;
			}
			$counts[$a['do']]++;
		}
	}
	// additions go before the closing brace; "monster.loot = {}" becomes a table over several lines
	$adds = array_values(array_filter($actions, fn($a) => $a['do'] === 'add'));
	if ($adds) {
		if (count($lines) === 1) {
			$lines = ['monster.loot = {', '}'];
		}
		$indent = "\t";
		foreach ($lines as $l) {
			if (preg_match('/^(\s+)\{/', $l, $im)) {
				$indent = $im[1];
				break;
			}
		}
		$closing = array_pop($lines);
		foreach ($adds as $a) {
			$nl = newLine($a, $items, $indent);
			$lines[] = $nl;
			$changes[] = "  + {$a['name']}: " . trim($nl) . "  (chance: {$a['chance_source']}; amount: {$a['amount_source']})";
			$counts['add']++;
		}
		$lines[] = $closing;
	}
	$newBlock = implode($eol, $lines);
	$before = substr($text, 0, $start);
	if (!str_contains(substr($before, -200), NOTE)) {
		$before .= NOTE . $eol;
	}
	$newText = $before . $newBlock . substr($text, $close + 1);
	if ($newText === $text) {
		continue;
	}
	$filesChanged++;
	$log[] = "$creature ({$r['file']}, TibiaWiki: {$r['wiki']}" . ($r['stats'] ? ", statistics {$r['stats']['version']} {$r['stats']['kills']} kills" : '') . ')';
	array_push($log, ...$changes);
	if (!$dry) {
		file_put_contents($live, $newText);
		$override = "$repo/deploy/server-overrides/" . $r['file'];
		@mkdir(dirname($override), 0777, true);
		file_put_contents($override, $newText);
	}
}
// mirrored forms: the boss's loot table as it is now
foreach (MIRRORS as $form => $boss) {
	$from = (string)file_get_contents("$repo/server/" . $audit[$boss]['file']);
	$to = (string)file_get_contents("$repo/server/" . $audit[$form]['file']);
	$grab = function (string $t): ?array {
		if (!preg_match('/^(-- TibiaOT loot audit[^\n]*\n)?monster\.loot\s*=\s*\{/m', $t, $m, PREG_OFFSET_CAPTURE)) {
			return null;
		}
		$d = 0;
		for ($i = strpos($t, '{', $m[0][1] + strlen($m[1][0] ?? '')); $i < strlen($t); $i++) {
			if ($t[$i] === '{') {
				$d++;
			} elseif ($t[$i] === '}' && --$d === 0) {
				break;
			}
		}
		return [$m[0][1], $i + 1];
	};
	[$fs, $fe] = $grab($from);
	[$ts, $te] = $grab($to);
	$newText = substr($to, 0, $ts) . substr($from, $fs, $fe - $fs) . substr($to, $te);
	if ($newText !== $to) {
		$filesChanged++;
		$log[] = "$form (" . $audit[$form]['file'] . "): the loot table of $boss (it drops its boss's loot)";
		if (!$dry) {
			file_put_contents("$repo/server/" . $audit[$form]['file'], $newText);
			@mkdir(dirname("$repo/deploy/server-overrides/" . $audit[$form]['file']), 0777, true);
			file_put_contents("$repo/deploy/server-overrides/" . $audit[$form]['file'], $newText);
		}
	}
}
$summary = sprintf('%s: %d files, %d added, %d removed, %d amounts', $dry ? 'Dry run' : 'Written', $filesChanged, $counts['add'], $counts['remove'], $counts['amount']);
file_put_contents(dirname($auditFile) . '/changes.txt', $summary . "\n\n" . implode("\n", $log) . "\n");
echo $summary . "\n";
