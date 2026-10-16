<?php
// The second quality backlog chat (2026-10-15, part B; finding (108)'s rest, its adversarial review, lessons L60 and
// L86): an item type with a duration and no decayTo never decays. Canary reads a missing decayTo as -1
// (items.hpp), and Item::canDecay refuses it, so neither the engine nor a script's item:decay() starts anything: the
// vial of liquid silver and the lion's mane flower never expired. This check lists every such type in items.xml
// (ranges too) and fails on one not in the list below: a new type with a duration needs a decayTo (0: it vanishes), or
// its own line here with the reason. A type taken off the list fails too, until its line goes. It also proves itself on
// items.xml before the fix (21589f9c): there it finds exactly the vial and the flower. Both copies must agree.
//   tools\php\php.exe deploy\tests\qb2_items_decay_to.php
declare(strict_types=1);
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$git = "$root/tools/git/cmd/git.exe";

// known, each to be checked against real Tibia (LAUNCH-PLAN "Findings (the second quality backlog chat, 2026-10-15)"
// (1))
const KNOWN = [
	907 => 'shapeshifter ring', 908 => 'shapeshifter ring', 4829 => "witches' cap spot",
	7372 => 'ice cream cone', 7373 => 'ice cream cone', 7374 => 'ice cream cone', 7375 => 'ice cream cone',
	7376 => 'ice cream cone', 7377 => 'ice cream cone',
	9063 => 'crystal pedestal', 9064 => 'crystal pedestal', 9065 => 'crystal pedestal', 9066 => 'crystal pedestal',
	25758 => 'spectral bolt', 29299 => 'golden idol of Tukh',
	29307 => 'bucket with some ectoplasm', 29308 => 'bucket with ectoplasm', 29309 => 'bucket full of ectoplasm',
	29351 => 'strangely ornamented key', 30277 => 'icicle',
];

$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	if (!$ok) {
		$failed++;
	}
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

// id => name of every type with a duration above 0 and no decayTo
function neverDecaying(string $xmlText): array
{
	$xml = simplexml_load_string($xmlText);
	$found = [];
	foreach ($xml->item as $item) {
		$duration = 0;
		$hasDecayTo = false;
		foreach ($item->attribute as $a) {
			$key = strtolower((string)$a['key']);
			if ($key === 'duration') {
				$duration = (int)$a['value'];
			} elseif ($key === 'decayto') {
				$hasDecayTo = true;
			}
		}
		if ($duration <= 0 || $hasDecayTo) {
			continue;
		}
		$ids = isset($item['id']) ? [(int)$item['id']] : range((int)$item['fromid'], (int)$item['toid']);
		foreach ($ids as $id) {
			$found[$id] = (string)$item['name'];
		}
	}
	ksort($found);
	return $found;
}

$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/data/items/items.xml"));
$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/data/items/items.xml"));
check($a !== '' && $a === $b, 'server/ and deploy/server-overrides/ hold the same data/items/items.xml');

$now = neverDecaying($a);
$new = array_diff_key($now, KNOWN);
$gone = array_diff_key(KNOWN, $now);
check($new === [], 'every item type with a duration has a decayTo, or its line in the known list (' . (count($new) ? 'new: ' . implode(', ', array_map(fn($id, $n) => "$id $n", array_keys($new), $new)) : 'none new') . ')');
check($gone === [], 'every type of the known list still has no decayTo; a fixed one leaves the list (' . (count($gone) ? 'gone: ' . implode(', ', array_keys($gone)) : 'none gone') . ')');
check(!isset($now[22058]) && !isset($now[21389]), 'the vial of liquid silver (22058) and the lion\'s mane flower (21389) decay (they have a decayTo)');

// the check on items.xml before the fix: exactly the two this chat fixed are found
$lines = [];
exec('"' . $git . '" -C "' . $root . '" show 21589f9c:server/data/items/items.xml', $lines, $code);
$before = neverDecaying(implode("\n", $lines));
$newBefore = array_keys(array_diff_key($before, KNOWN));
check($code === 0 && $newBefore === [21389, 22058], 'before the fix (21589f9c) the check finds exactly the flower and the vial (' . implode(', ', $newBefore) . ')');

echo PHP_EOL . ($failed === 0 ? 'VERDICT PASS' : 'VERDICT FAIL') . PHP_EOL;
exit($failed === 0 ? 0 : 1);
