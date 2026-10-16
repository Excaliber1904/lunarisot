<?php
// scripts/start-all.ps1 keeps its logs (the quality gate chat, 2026-10-15; lesson L13, the quality review's finding (14):
// mariadb.log, login-server.out.log and website.log were overwritten at every start, and the database side of the 5 Oct
// outage was lost). Never runs start-all.ps1: PowerShell's parser takes the function Save-OldLog out of the script and
// it runs alone on scratch files:
//   - a log with lines keeps them under its name plus its last write's time; the plain name is free for the new start;
//   - a second log of the same second gets "-2"; an empty log and a missing one are left as they are;
//   - every log the script starts a service with under a fixed name (not a dated canary-<stamp>.log) is kept first.
//   tools\php\php.exe deploy\tests\tools_start_all_logs.php        (in deploy/tests/tools-suite.ps1)
// QG_START_ALL=<file>: test that script instead (to run this test on an earlier version).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$script = getenv('QG_START_ALL') ?: "$R/scripts/start-all.ps1";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
};
$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_start_all_logs_' . getmypid();
@mkdir("$T/logs", 0777, true);
register_shutdown_function(function () use ($T) {
	foreach (array_merge(glob("$T/logs/*") ?: [], glob("$T/*") ?: []) as $f) if (is_file($f)) @unlink($f);
	@rmdir("$T/logs");
	@rmdir($T);
});

// the static half: each fixed-name log of a Start-Process is kept by Save-OldLog before it
$src = (string)file_get_contents($script);
preg_match_all('/-RedirectStandard(?:Output|Error)\s+"\$R\\\\logs\\\\([^"$]+)"/', $src, $m);
$fixed = array_values(array_unique($m[1]));
$check(count($fixed) >= 5, 'the script starts services with fixed-name logs (' . implode(', ', $fixed) . ')');
foreach ($fixed as $name) {
	$check(str_contains($src, "Save-OldLog \"\$R\\logs\\$name\""), "$name is kept (Save-OldLog) before its service starts");
}

// the function alone
file_put_contents("$T/logs/website.log", "PHP Warning: the evidence\n");
touch("$T/logs/website.log", mktime(9, 33, 12, 10, 5, 2026));
file_put_contents("$T/logs/login-server.out.log", "");
$ps = <<<'PS'
param([string]$Script, [string]$Dir)
$ast = [System.Management.Automation.Language.Parser]::ParseFile($Script, [ref]$null, [ref]$null)
$fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Save-OldLog' }, $true)
if (-not $fn) { Write-Output 'NOFUNCTION'; exit 3 }
. ([scriptblock]::Create($fn.Extent.Text))
Save-OldLog "$Dir\website.log"
Set-Content -LiteralPath "$Dir\website.log" -Value 'the next start' -NoNewline
(Get-Item -LiteralPath "$Dir\website.log").LastWriteTime = [datetime]'2026-10-05 09:33:12'
Save-OldLog "$Dir\website.log"
Save-OldLog "$Dir\login-server.out.log"
Save-OldLog "$Dir\mariadb.log"
Write-Output 'RAN'
PS;
file_put_contents("$T/run.ps1", $ps);
$p = proc_open(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$T/run.ps1", '-Script', str_replace('/', '\\', $script), '-Dir', str_replace('/', '\\', "$T/logs")],
	[0 => ['pipe', 'r'], 1 => ['file', "$T/out.txt", 'w'], 2 => ['redirect', 1]], $pp);
fclose($pp[0]);
$rc = proc_close($p);
$out = trim((string)file_get_contents("$T/out.txt"));
$check($rc === 0 && str_contains($out, 'RAN'), "Save-OldLog is in the script and runs on scratch files (exit $rc: " . substr($out, 0, 200) . ')');
$check(@file_get_contents("$T/logs/website-20261005-093312.log") === "PHP Warning: the evidence\n", 'a log with lines is kept under its name plus its last write\'s time (website-20261005-093312.log)');
$check(@file_get_contents("$T/logs/website-20261005-093312-2.log") === 'the next start', 'a second log of the same second gets "-2", nothing overwritten');
$check(!is_file("$T/logs/website.log"), 'the plain name is free for the new start');
$check(is_file("$T/logs/login-server.out.log") && count(glob("$T/logs/login-server.out-*") ?: []) === 0, 'an empty log is left as it is');
$check(count(glob("$T/logs/mariadb*") ?: []) === 0, 'a missing log: nothing is made');

echo $fail ? "tools_start_all_logs: $fail failed\n" : "tools_start_all_logs: all passed\n";
exit($fail ? 1 : 0);
