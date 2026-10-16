<?php
// The quality backlog chat (2026-10-15, part F2; the start-up log audit): an item that items.xml turns on use
// (transformOnUse) has no Lua action in data/scripts/actions/items/decay_to.lua as well. Canary then ran the action and
// warned at every use ("item with id 2910 already have action registered and cannot be use transformTo tag",
// actions.cpp internalUseItem). Checks the file as it is (no id in both) and the file before the fix (2b3cd7b6: the 26
// lamps were in both, with the same targets, so leaving them to items.xml changes nothing a player sees), and that the
// two copies agree. No server needed.
//   tools\php\php.exe deploy\tests\qb_decay_to_overlap.php
declare(strict_types=1);
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$git = "$root/tools/git/cmd/git.exe";
$file = 'data/scripts/actions/items/decay_to.lua';
$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	if (!$ok) {
		$failed++;
	}
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
$xml = simplexml_load_file("$root/server/data/items/items.xml");
$onUse = [];
foreach ($xml->item as $item) {
	foreach ($item->attribute as $a) {
		if ((string)$a['key'] === 'transformOnUse') {
			$onUse[(int)$item['id']] = (int)$a['value'];
		}
	}
}
$overlap = function (string $lua) use ($onUse): array {
	preg_match_all('/^\s*\[(\d+)\]\s*=\s*(\d+)\s*,/m', $lua, $m, PREG_SET_ORDER);
	$both = [];
	foreach ($m as $r) {
		if (isset($onUse[(int)$r[1]])) {
			$both[(int)$r[1]] = [(int)$r[2], $onUse[(int)$r[1]]];
		}
	}
	return $both;
};
$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$file"));
$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$file"));
check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $file");
check(count($onUse) > 40, 'items.xml turns ' . count($onUse) . ' items on use');
$now = $overlap($a);
check($now === [], '[overlap] no id of decay_to.lua is turned by items.xml too (' . count($now) . ($now ? ': ' . implode(', ', array_keys($now)) : '') . ')');
exec('"' . $git . '" -C "' . $root . '" show 2b3cd7b6:server/' . $file, $lines, $code);
$then = $overlap(implode("\n", $lines));
$same = array_filter($then, fn($p) => $p[0] === $p[1]);
check($code === 0 && count($then) === 26 && count($same) === 26, 'before the fix: 26 ids in both, each to the same item (' . count($then) . ', ' . count($same) . ' the same)');
echo PHP_EOL . ($failed === 0 ? 'VERDICT PASS' : "VERDICT FAIL ($failed)") . PHP_EOL;
exit($failed === 0 ? 0 : 1);
