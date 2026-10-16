<?php
// The quality backlog chat (2026-10-15, part C1; the quality review's (1b), lesson L01): the economy snapshot's rows
// reach the database in their order. deploy/tests/qb_economy_order.lua runs data/libs/systems/economy.lua with LuaJIT and
// a stand-in database that runs queued statements newest first; this runs it on the file as it is (every check passes)
// and on the file before the fix (the "[order]" and "[failed write]" checks fail there), and checks that server/ and
// deploy/server-overrides/ agree. No server or database needed.
//   tools\php\php.exe deploy\tests\qb_economy_order.php
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$git = "$root/tools/git/cmd/git.exe";
$file = 'data/libs/systems/economy.lua';
$before = 'bdbe4c64'; // (the file as it was before the fix)
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
function run(string $luajit, string $path): array
{
	exec('"' . $luajit . '" "' . __DIR__ . '/qb_economy_order.lua" "' . $path . '" 2>&1', $out);
	$results = [];
	foreach ($out as $line) {
		if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
			$results[] = [$m[1] === 'PASS', $m[2]];
		}
	}
	return [$results, in_array('DONE', $out, true), $out];
}

$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$file"));
$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$file"));
check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $file");

[$now, $done, $out] = run($luajit, "$root/server/$file");
check($done && count($now) === 4, 'the standalone check ran its 4 checks on the file as it is (' . count($now) . ')' . ($done ? '' : ': ' . implode(' | ', array_slice($out, -3))));
foreach ($now as [$ok, $what]) {
	check($ok, "now: $what");
}

$tmp = sys_get_temp_dir() . '/qb_economy_before_' . getmypid() . '.lua';
exec('"' . $git . '" -C "' . $root . '" show ' . $before . ':server/' . $file, $lines, $code);
file_put_contents($tmp, implode("\n", $lines) . "\n");
[$then, $doneThen] = run($luajit, $tmp);
@unlink($tmp);
check($code === 0 && $doneThen && count($then) === count($now), "the check ran to its end on the file before the fix ($before, " . count($then) . ' checks)');
foreach ($then as [$ok, $what]) {
	if (str_starts_with($what, '[order]') || str_starts_with($what, '[failed write]')) {
		check(!$ok, "before the fix this fails: $what");
	} else {
		check($ok, "before the fix this passes too: $what");
	}
}

echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
echo $failed === 0 ? 'VERDICT PASS' . PHP_EOL : 'VERDICT FAIL' . PHP_EOL;
exit($failed === 0 ? 0 : 1);
