<?php
// Tests that start their own listeners on fixed ports refuse a port another program holds, before they send anything
// (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15): p5_payments_schema.php would log Bot Tester
// 3's account in and post a webhook to whatever listens on 8096, healthcheck-check.sh would post its staff alerts to
// whatever listens on 18083. Each port is held here by a listener of this test that logs every request it gets; the
// test runs, and must stop with its "is free" FAIL line and exit 1, with no request at the holder.
//   tools\php\php.exe deploy\tests\tools_port_guards.php        (in deploy/tests/tools-suite.ps1; a few seconds)
// QG_PAYMENTS_SCHEMA=<file>, QG_HEALTHCHECK_SH=<file>: test those files instead (to run this test on earlier versions).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): bool {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
	return $ok;
};
$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_port_guards_' . getmypid();
@mkdir($T, 0777, true);
$holders = [];
register_shutdown_function(function () use (&$holders, $T) {
	foreach ($holders as $h) { proc_terminate($h); proc_close($h); }
	foreach (glob("$T/*") ?: [] as $f) @unlink($f);
	@rmdir($T);
});
file_put_contents("$T/holder.php", "<?php file_put_contents(getenv('HOLDER_LOG'), \$_SERVER['REQUEST_METHOD'] . ' ' . \$_SERVER['REQUEST_URI'] . \"\\n\", FILE_APPEND); echo 'held';\n");

// holds the port with a php -S of this test; returns its request log (false when the port was not free)
function hold(int $port): string|false
{
	global $T, $holders;
	$probe = @fsockopen('127.0.0.1', $port, $errno, $errstr, 0.5);
	if ($probe) { fclose($probe); return false; }
	$log = "$T/holder-$port.log";
	file_put_contents($log, '');
	$holders[$port] = proc_open([PHP_BINARY, '-S', "127.0.0.1:$port", "$T/holder.php"], [0 => ['pipe', 'r'], 1 => ['file', "$T/holder-$port.out", 'w'], 2 => ['file', "$T/holder-$port.err", 'w']], $pipes, $T, getenv() + ['HOLDER_LOG' => $log]);
	for ($i = 0; $i < 50; $i++) {
		usleep(100000);
		$probe = @fsockopen('127.0.0.1', $port, $errno, $errstr, 0.2);
		if ($probe) { fclose($probe); return $log; }
	}
	return false;
}
function release(int $port): void
{
	global $holders;
	if (isset($holders[$port])) { proc_terminate($holders[$port]); proc_close($holders[$port]); unset($holders[$port]); }
}
// runs a command line; returns [exit code, output]
function run(array $cmd, string $cwd): array
{
	global $T;
	$out = "$T/run-" . uniqid() . '.txt';
	$p = proc_open($cmd, [0 => ['pipe', 'r'], 1 => ['file', $out, 'w'], 2 => ['redirect', 1]], $pipes, $cwd);
	fclose($pipes[0]);
	$code = proc_close($p);
	return [$code, (string)file_get_contents($out)];
}

// --- p5_payments_schema.php and port 8096
$file = getenv('QG_PAYMENTS_SCHEMA') ?: "$R/deploy/tests/p5_payments_schema.php";
$log = hold(8096);
if ($check($log !== false, 'port 8096 held by this test')) {
	[$code, $out] = run([PHP_BINARY, $file], $R);
	$check($code === 1, "p5_payments_schema.php exits 1 (exit $code)");
	$check(str_contains($out, 'FAIL port 8096 is free'), 'p5_payments_schema.php names the busy port');
	$got = trim((string)file_get_contents($log));
	$check($got === '', 'no request reached the program on port 8096' . ($got !== '' ? ': ' . str_replace("\n", ', ', $got) : ''));
	release(8096);
}

// --- healthcheck-check.sh and port 18083 (the staff webhook's stand-in), run as healthcheck-check.ps1 runs it
$sh = getenv('QG_HEALTHCHECK_SH') ?: "$R/deploy/tests/healthcheck-check.sh";
foreach (['check.sh' => $sh, 'healthcheck.sh' => "$R/deploy/linux/healthcheck.sh"] as $name => $src) {
	file_put_contents("$T/$name", ltrim(str_replace("\r\n", "\n", (string)file_get_contents($src)), "\xEF\xBB\xBF"));
}
$log = hold(18083);
if ($check($log !== false, 'port 18083 held by this test')) {
	$php = preg_replace('/^([A-Za-z]):/', '/$1', str_replace('\\', '/', PHP_BINARY));
	[$code, $out] = run(["$R/tools/git/bin/bash.exe", 'check.sh', 'healthcheck.sh', $php], $T);
	$check($code === 1, "healthcheck-check.sh exits 1 (exit $code)");
	$check(str_contains($out, 'FAIL port 18083 is free') && !str_contains($out, 'PASS '), 'healthcheck-check.sh names the busy port and checks nothing');
	$got = trim((string)file_get_contents($log));
	$check($got === '', 'no request reached the program on port 18083' . ($got !== '' ? ': ' . count(explode("\n", $got)) . ' requests' : ''));
	release(18083);
}

echo $fail ? "tools_port_guards: $fail failed\n" : "tools_port_guards: all passed\n";
exit($fail ? 1 : 0);
