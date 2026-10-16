<?php
// /test leaves a result line for a test file that never runs (the quality gate chat, 2026-10-15; finding (125) of P0-G2:
// a file that stopped at its top level was told to the god only, so a runner showed NO RESULT and an old-code run showed
// nothing). The real tibiaot_test.lua of both datapack copies in LuaJIT with stand-ins (tools_test_result_line.lua):
//   - a syntax error, a stop at the top level, a file that returns no function: each "[test <name>] FAIL <why>" in the
//     log and "[test <name>] DONE 0 passed, 1 failed", the line quest-regression.ps1 and the suites count;
//   - a good test still runs and passes as before.
//   tools\php\php.exe deploy\tests\tools_test_result_line.php [--runner=<tibiaot_test.lua>]   (in tools-suite.ps1)
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
};
$runner = null;
foreach ($argv as $a) if (str_starts_with($a, '--runner=')) $runner = substr($a, 9);
$copies = ["$R/deploy/server-overrides/data/scripts/talkactions/god/tibiaot_test.lua", "$R/server/data/scripts/talkactions/god/tibiaot_test.lua"];
if ($runner === null) {
	$check(file_get_contents($copies[0]) === file_get_contents($copies[1]), 'server/ and deploy/server-overrides/ hold the same tibiaot_test.lua');
	$runner = $copies[1];
}

$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_test_result_line_' . getmypid();
@mkdir($T, 0777, true);
register_shutdown_function(function () use ($T) {
	foreach (glob("$T/*") ?: [] as $f) @unlink($f);
	@rmdir($T);
});
file_put_contents("$T/qgr_syntax.lua", "return function(t\n");
file_put_contents("$T/qgr_top_error.lua", "error(\"boom at the top\")\nreturn function(t) t.done() end\n");
file_put_contents("$T/qgr_no_function.lua", "return 42\n");
file_put_contents("$T/qgr_good.lua", "return function(t)\n\tt.check(true, \"a good check\")\n\tt.done()\nend\n");

$env = getenv();
$env['TIBIAOT_TEST_DIR'] = $T;
$p = proc_open([$luajit, __DIR__ . '/tools_test_result_line.lua', $runner], [0 => ['pipe', 'r'], 1 => ['file', "$T/out.txt", 'w'], 2 => ['redirect', 1]], $pp, null, $env);
fclose($pp[0]);
$rc = proc_close($p);
$out = str_replace("\r", '', (string)file_get_contents("$T/out.txt"));
$check($rc === 0 && str_contains($out, 'RAN'), "the talkaction loads and the four tests are sent (exit $rc" . ($rc === 0 ? ')' : ': ' . trim(substr($out, -400)) . ')'));

foreach (['qgr_syntax' => 'cannot load the test', 'qgr_top_error' => 'stopped at its top level: ', 'qgr_no_function' => 'must return function(t), not number'] as $name => $why) {
	$check(preg_match('/^ERROR \[test ' . $name . '\] FAIL .*' . preg_quote($why, '/') . '/m', $out) === 1, "$name: a FAIL line with the reason in the log ($why)");
	$check(preg_match('/^INFO \[test ' . $name . '\] DONE 0 passed, 1 failed$/m', $out) === 1, "$name: \"DONE 0 passed, 1 failed\", the line the runners count");
}
$check(str_contains($out, 'boom at the top'), "the top-level error's own text is in the line");
$check(preg_match('/^INFO \[test qgr_good\] PASS a good check$/m', $out) === 1 && preg_match('/^INFO \[test qgr_good\] DONE 1 passed, 0 failed$/m', $out) === 1, 'a good test still runs and passes');

echo $fail ? "tools_test_result_line: $fail failed\n" : "tools_test_result_line: all passed\n";
exit($fail ? 1 : 0);
