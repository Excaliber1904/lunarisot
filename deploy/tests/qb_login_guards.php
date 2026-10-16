<?php
// The quality backlog chat (2026-10-15, part B; finding (121), lesson L70): two quests' login events let the login
// through when their library is missing or throws. deploy/tests/qb_login_guards.lua runs them with LuaJIT and stubs;
// this runs it on the files as they are (every check passes) and on the files before the fix (the "[throws]" and
// "[missing]" checks fail there: a login refused), and checks that server/ and deploy/server-overrides/ agree. No
// server or database needed.
//   tools\php\php.exe deploy\tests\qb_login_guards.php
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$git = "$root/tools/git/cmd/git.exe";
// the files, and the commit of each before the fix
$files = [
	'data-otservbr-global/scripts/quests/almanac/almanac_places.lua' => '04b656e8',
	'data-otservbr-global/scripts/quests/the_way_of_the_monk/login.lua' => 'e406f387',
];
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
function run(string $luajit, array $paths): array
{
	$cmd = '"' . $luajit . '" "' . __DIR__ . '/qb_login_guards.lua"';
	foreach ($paths as $p) {
		$cmd .= ' "' . $p . '"';
	}
	exec($cmd . ' 2>&1', $out);
	$results = [];
	foreach ($out as $line) {
		if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
			$results[] = [$m[1] === 'PASS', $m[2]];
		}
	}
	return [$results, in_array('DONE', $out, true), $out];
}

foreach (array_keys($files) as $f) {
	$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$f"));
	$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$f"));
	check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $f");
}

[$now, $done, $out] = run($luajit, array_map(fn($f) => "$root/server/$f", array_keys($files)));
check($done && count($now) === 10, 'the standalone check ran its 10 checks on the files as they are (' . count($now) . ')' . ($done ? '' : ': ' . implode(' | ', array_slice($out, -3))));
foreach ($now as [$ok, $what]) {
	check($ok, "now: $what");
}

$old = [];
foreach ($files as $f => $commit) {
	$path = sys_get_temp_dir() . '/qb_login_before_' . getmypid() . '_' . basename(dirname($f)) . '.lua';
	$lines = [];
	exec('"' . $git . '" -C "' . $root . '" show ' . $commit . ':server/' . $f, $lines, $code);
	file_put_contents($path, implode("\n", $lines) . "\n");
	$old[] = $path;
}
[$then, $doneThen] = run($luajit, $old);
foreach ($old as $path) {
	@unlink($path);
}
check($doneThen && count($then) === count($now), 'the check ran to its end on the files before the fix (' . count($then) . ' checks)');
$faults = 0;
foreach ($then as [$ok, $what]) {
	if (str_starts_with($what, '[throws]') || str_starts_with($what, '[missing]')) {
		$faults++;
		check(!$ok, "before the fix this fails: $what");
	} else {
		check($ok, "before the fix this passes too: $what");
	}
}
check($faults === 8, "the eight fault checks ran on the files before the fix ($faults)");

echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
echo $failed === 0 ? 'VERDICT PASS' . PHP_EOL : 'VERDICT FAIL' . PHP_EOL;
exit($failed === 0 ? 0 : 1);
