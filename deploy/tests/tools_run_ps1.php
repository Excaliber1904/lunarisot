<?php
// deploy/tests/run.ps1's lease and server 2's start order, with no game server (the quality gate chat, 2026-10-15;
// finding (169) of P0-H1: two runs at once on one server; the reward wall chat's finding (15): server 2 left down when
// its sync refused). run.ps1 runs in a scratch repository of its own with stand-ins: Canary (a small program that
// prints "server online" and waits), the login servers, php (bot.php's call), setup-server2.ps1 (it records its calls,
// copies the login server only while it is stopped, and refuses as the real one does). Nothing real is started.
//   - the lease: a second run on a server held by another process waits, then refuses and names when that run began; a
//     run started by the holder runs inside its lease; a lease whose process is gone is free; a run gives it back;
//   - server 2 stopped and its login server on an older build: it is stopped before the sync, the sync passes, server 2
//     starts (the old order started the login server first, the sync refused, server 2 stayed down);
//   - a sync that refuses: server 2 is started again on its own files, the run stops and says so.
//   tools\php\php.exe deploy\tests\tools_run_ps1.php        (in deploy/tests/tools-suite.ps1; about 60 s)
// QG_RUN_PS1=<file>: test that run.ps1 instead (to run this test on an earlier version).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$runPs1 = getenv('QG_RUN_PS1') ?: "$R/deploy/tests/run.ps1";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
};
$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_run_ps1_' . getmypid();
$W = str_replace('/', '\\', $T);
function ps(string $script, array $args = [], ?string &$out = null, array $env = []): int
{
	global $T;
	$log = "$T/ps-" . uniqid() . '.txt';
	$e = getenv();
	foreach ($env as $k => $v) $e[$k] = $v;
	$p = proc_open(array_merge(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script], $args), [0 => ['pipe', 'r'], 1 => ['file', $log, 'w'], 2 => ['redirect', 1]], $pp, null, $e);
	fclose($pp[0]);
	$rc = proc_close($p);
	$out = (string)@file_get_contents($log);
	return $rc;
}
// stops every stand-in this test started (by its path under the scratch folder) and removes the folder
$cleanup = function () use ($T, $W) {
	$cmd = "Get-Process | Where-Object { \$_.Path -and \$_.Path.StartsWith('$W\\') } | Stop-Process -Force -ErrorAction SilentlyContinue";
	$p = proc_open(['powershell.exe', '-NoProfile', '-Command', $cmd], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pp);
	fclose($pp[0]);
	stream_get_contents($pp[1]);
	proc_close($p);
	if (!is_dir($T)) return;
	usleep(500000);
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($T, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($it as $f) $f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	@rmdir($T);
};
register_shutdown_function($cleanup);

// the scratch repository
foreach (['deploy/tests/server2', 'scripts', 'server', 'server2/login-server', 'login-server', 'setup', 'tools/php', 'logs/server2'] as $d) @mkdir("$T/$d", 0777, true);
copy($runPs1, "$T/deploy/tests/run.ps1");
if (is_file("$R/deploy/tests/run-lease.ps1")) copy("$R/deploy/tests/run-lease.ps1", "$T/deploy/tests/run-lease.ps1");
copy("$R/scripts/send-ctrl-c.ps1", "$T/scripts/send-ctrl-c.ps1");
file_put_contents("$T/setup/accounts.local.sql", "-- email: @admin  password: stand-in\n");
file_put_contents("$T/deploy/tests/qg_stand_in.lua", "return function(t) t.done() end\n");
file_put_contents("$T/deploy/tests/server2/setup-server2.ps1", <<<'PS'
# a stand-in for setup-server2.ps1 (tools_run_ps1.php): records each call with whether server 2's login server runs
param([switch]$Sync, [switch]$StartLogin, [switch]$Stop)
$root = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$login2 = "$root\server2\login-server\login-server.exe"
$running = Get-Process login-server -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $login2 }
$what = if ($Sync) { 'Sync' } elseif ($StartLogin) { 'StartLogin' } else { 'Stop' }
Add-Content -LiteralPath "$root\calls.txt" ("{0} login2={1}" -f $what, [bool]$running)
if ($Sync) {
	if (Test-Path "$root\refuse-sync.txt") { Write-Host 'the stand-in refuses the sync'; exit 1 }
	if ((Get-FileHash $login2).Hash -ne (Get-FileHash "$root\login-server\login-server.exe").Hash) {
		if ($running) { Write-Host 'login-server.exe changed: stop server 2 first (setup-server2.ps1 -Stop)'; exit 1 }
		Copy-Item "$root\login-server\login-server.exe" $login2 -Force
	}
	exit 0
}
if ($StartLogin) { if (-not $running) { Start-Process -FilePath $login2 -WindowStyle Hidden }; exit 0 }
PS);
// the stand-in programs, compiled once: Canary prints "server online" and waits; the others only wait (a Ctrl+C ends them)
$build = "$T/build.ps1";
file_put_contents($build, <<<'PS'
param([string]$Root)
$wait = 'using System; using System.Threading; class P { static void Main() { Console.WriteLine("[info] stand-in {0}"); Console.Out.Flush(); Thread.Sleep(600000); } }'
Add-Type -TypeDefinition ($wait -replace '\{0\}', 'server online') -OutputAssembly "$Root\server\canary.exe" -OutputType ConsoleApplication
Copy-Item "$Root\server\canary.exe" "$Root\server2\canary.exe"
Add-Type -TypeDefinition ($wait -replace '\{0\}', 'login server, the old build') -OutputAssembly "$Root\server2\login-server\login-server.exe" -OutputType ConsoleApplication
Add-Type -TypeDefinition ($wait -replace '\{0\}', 'login server, the new build') -OutputAssembly "$Root\login-server\login-server.exe" -OutputType ConsoleApplication
Add-Type -TypeDefinition 'class P { static void Main() { } }' -OutputAssembly "$Root\tools\php\php.exe" -OutputType ConsoleApplication
PS);
$rc = ps($build, ['-Root', $W], $out);
$check($rc === 0 && is_file("$T/server2/canary.exe") && is_file("$T/tools/php/php.exe"), "the stand-in programs are built ($rc" . ($rc === 0 ? ')' : ": $out)"));

$run = "$W\\deploy\\tests\\run.ps1";
$psCount = function (string $exe) use ($W): int {
	$p = proc_open(['powershell.exe', '-NoProfile', '-Command', "@(Get-Process | Where-Object { \$_.Path -eq '$W\\$exe' }).Count"], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pp);
	fclose($pp[0]);
	$o = trim(stream_get_contents($pp[1]));
	proc_close($p);
	return (int)$o;
};
$calls = function () use ($T): array {
	$c = @file("$T/calls.txt", FILE_IGNORE_NEW_LINES) ?: [];
	@unlink("$T/calls.txt");
	return $c;
};
$stopAll = function (string $exe) use ($W) {
	$p = proc_open(['powershell.exe', '-NoProfile', '-Command', "Get-Process | Where-Object { \$_.Path -eq '$W\\$exe' } | Stop-Process -Force"], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pp);
	fclose($pp[0]);
	stream_get_contents($pp[1]);
	proc_close($p);
	usleep(300000);
};

// ---- server 2 stopped, its login server running the old build
$p = proc_open(["$T/server2/login-server/login-server.exe"], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $loginPipes);
usleep(500000);
$check($psCount('server2\\login-server\\login-server.exe') === 1 && $psCount('server2\\canary.exe') === 0, "the scene: server 2 stopped, its login server on the old build");
$rc = ps($run, ['-Server', '2', '-Seconds', '1', 'qg_stand_in'], $out);
$c = $calls();
$check($rc === 0 && $psCount('server2\\canary.exe') === 1, "finding (15): server 2 starts (exit $rc; the stand-in setup's calls: " . implode(', ', $c) . ')');
$check(($c[0] ?? '') === 'Sync login2=False' && ($c[1] ?? '') === 'StartLogin login2=False', 'its login server was stopped before the sync, then the sync, then the login server (' . implode(', ', $c) . ')');

// ---- a sync that refuses: server 2 started again on its own files, the run stops
file_put_contents("$T/refuse-sync.txt", '1');
$rc = ps($run, ['-Server', '2', '-Restart', '-Seconds', '1', 'qg_stand_in'], $out);
$calls();
@unlink("$T/refuse-sync.txt");
$check($rc !== 0 && $psCount('server2\\canary.exe') === 1, "a sync that refuses: server 2 runs again (exit $rc)");
$check(str_contains($out, 'started again on its own files'), 'a sync that refuses: the run says so and stops');

// ---- the lease: held by another process
$holder = "$T/holder.ps1";
file_put_contents($holder, <<<'PS'
param([string]$Root, [int]$Server, [string]$Child = '')
. "$Root\deploy\tests\run-lease.ps1"
$lease = Enter-RunLease -Server $Server -Root $Root -WaitSeconds 5
Write-Output "HELD"
if ($Child) {
	# a run started by the holder: it inherits the lease (its environment)
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Child -Server $Server -LeaseWait 2 -Seconds 1 qg_stand_in
	Write-Output "CHILD $LASTEXITCODE"
	Exit-RunLease $lease
	Write-Output "GIVEN BACK $(-not (Test-Path "$Root\logs\run-lease-server$Server.json"))"
	exit 0
}
while (-not (Test-Path "$Root\release.txt")) { Start-Sleep -Milliseconds 200 }
Exit-RunLease $lease
PS);
$hp = proc_open(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $holder, '-Root', $W, '-Server', '1'], [0 => ['pipe', 'r'], 1 => ['file', "$T/holder.txt", 'w'], 2 => ['redirect', 1]], $hpp);
for ($i = 0; $i < 100 && !str_contains((string)@file_get_contents("$T/holder.txt"), 'HELD'); $i++) usleep(200000);
$check(str_contains((string)@file_get_contents("$T/holder.txt"), 'HELD'), 'the holder takes server 1\'s lease');
$t0 = microtime(true);
$rc = ps($run, ['-Server', '1', '-LeaseWait', '3', '-Seconds', '1', 'qg_stand_in'], $out);
$took = microtime(true) - $t0;
$check($rc !== 0 && preg_match('/server 1 is in use by another test run since \d{4}-\d\d-\d\d \d\d:\d\d:\d\d/', $out) === 1, "finding (169): a second run on a held server refuses and names when the other began (exit $rc)");
$check($took >= 3 && $psCount('server\\canary.exe') === 0, sprintf('... after waiting its -LeaseWait (%.1f s), and it started nothing', $took));
file_put_contents("$T/release.txt", '1');
proc_close($hp);
@unlink("$T/release.txt");
$check(!is_file("$T/logs/run-lease-server1.json"), 'the holder gives its lease back');

// ---- a lease whose process is gone is free; a run gives its lease back
file_put_contents("$T/logs/run-lease-server1.json", json_encode(['pid' => 999999, 'started' => '2026-10-15T00:00:00.0000000Z', 'at' => '2026-10-15 00:00:00']));
$rc = ps($run, ['-Server', '1', '-LeaseWait', '3', '-Seconds', '1', 'qg_stand_in'], $out);
$check($rc === 0 && str_contains($out, 'Canary restarted with /test enabled'), "a lease whose process is gone is free: the run goes (exit $rc)");
$check(!is_file("$T/logs/run-lease-server1.json"), 'the run gives its lease back at its end');

// ---- a run started by the holder runs inside its lease
$rc = ps($holder, ['-Root', $W, '-Server', '1', '-Child', $run], $out);
$check(str_contains($out, 'CHILD 0'), 'a run the holder starts runs inside its lease (' . trim(preg_replace('/\s+/', ' ', substr($out, 0, 200))) . ')');
$check(str_contains($out, 'GIVEN BACK True'), '... and leaves it to the holder, who gives it back');

$stopAll('server\\canary.exe');
$stopAll('server2\\canary.exe');
proc_terminate($p);
echo $fail ? "tools_run_ps1: $fail failed\n" : "tools_run_ps1: all passed\n";
exit($fail ? 1 : 0);
