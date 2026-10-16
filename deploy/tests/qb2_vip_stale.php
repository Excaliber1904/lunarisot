<?php
// The second quality backlog chat (2026-10-15, part C1; finding (9)): the VIP values kept through failed reads give no
// more than was bought, take nothing away while the VIP runs, and a change made meanwhile shows once the reads work.
// deploy/tests/qb2_vip_stale.lua runs data/libs/systems/vip.lua and the minute's sync with LuaJIT and stubs. A decision
// test (nothing changed in the code, so it passes on the files before too); it checks that server/ and
// deploy/server-overrides/ agree. No server or database needed.
//   tools\php\php.exe deploy\tests\qb2_vip_stale.php
declare(strict_types=1);
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$files = ['data/libs/systems/vip.lua', 'data/scripts/globalevents/tibiaot_vip_sync.lua'];
$passed = $failed = 0;
$check = function (bool $ok, string $what) use (&$passed, &$failed): void {
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
};
foreach ($files as $f) {
	$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$f"));
	$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$f"));
	$check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $f");
}
$cmd = '"' . $luajit . '" "' . __DIR__ . '/qb2_vip_stale.lua"';
foreach ($files as $f) {
	$cmd .= ' "' . "$root/server/$f" . '"';
}
exec($cmd . ' 2>&1', $out);
$n = 0;
foreach ($out as $line) {
	if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
		$n++;
		$check($m[1] === 'PASS', $m[2]);
	}
}
$check(in_array('DONE', $out, true) && $n === 7, "qb2_vip_stale ran its 7 checks to the end ($n)" . (in_array('DONE', $out, true) ? '' : ': ' . implode(' | ', array_slice($out, -3))));
echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
echo $failed === 0 ? 'VERDICT PASS' . PHP_EOL : 'VERDICT FAIL' . PHP_EOL;
exit($failed === 0 ? 0 : 1);
