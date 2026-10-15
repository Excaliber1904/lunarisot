# Engine chat M's trade test (2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A5, m08): makes the throwaway level-25
# knights "Gold Tester" (Bot Tester 3's account) and "Trade Tester" (Bot Tester 4's) with em_tester.php, logs both in as
# real game clients (one pr_client.php), runs the server test em08_trade (m08, playtest chat C's finding (147) and its
# review: a trade never takes an item without giving the other, and what cannot be moved cannot be traded), logs both
# out, then removes them and their keys (also when a test fails), as em_gold.ps1 does. Canary must already run with
# /test enabled. Start it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em_trade.ps1 [-Server 2]
param([ValidateSet(1, 2)][int]$Server = 2)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\em-trade-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and (($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') -eq ($Server -eq 2)) }).Count
if ($busy -gt 0) { throw "another test's bots are running on server $Server ($busy process(es))" }
if ($Server -eq 2) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
	$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'
}
$dir = "$R\logs\pr-client-$Server"
New-Item -ItemType Directory -Force $dir | Out-Null
$testers = @('Gold Tester', 'Trade Tester')
$slugs = @('gold-tester', 'trade-tester')

# one server test through run.ps1 (never piped: Start-Process with output files); its lines printed, its verdict checked
function Invoke-ServerTest([string]$name, [int]$seconds) {
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
	if ($Server -eq 2) { $runArgs += '-Server', '2' }
	$runArgs += '-Seconds', "$seconds", $name
	$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -WindowStyle Hidden -PassThru
	$test | Wait-Process -Timeout ($seconds + 120) -ErrorAction SilentlyContinue
	$lines = @(Get-Content "$out\$name.txt" -ErrorAction SilentlyContinue)
	$lines | Where-Object { $_ -match "\[test $name\]" } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($lines | Where-Object { $_ -match "\[test $name\] DONE \d+ passed, 0 failed\s*$" }).Count -eq 1) "server test ${name}: DONE, 0 failed"
	$errors = @($lines | Where-Object { $_ -cmatch '\[error\]|\[critical\]|Lua Script Error' -and $_ -notmatch '\[test ' })
	Check ($errors.Count -eq 0) "no error in the server log during $name ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
}

foreach ($name in $testers) {
	& $php "$PSScriptRoot\em_tester.php" "--server=$Server" "--name=$name" make
	if ($LASTEXITCODE -ne 0) { throw "$name could not be made" }
}
$client = $null
try {
	foreach ($slug in $slugs) {
		foreach ($f in @("$slug.req", "$slug.ack", "$slug.req.tmp", "$slug.ack.tmp")) {
			if (Test-Path "$dir\$f") { [IO.File]::Delete("$dir\$f") }
		}
	}
	$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", '240', '"@bot3:Gold Tester"', '"@bot4:Trade Tester"' `
		-WorkingDirectory $R -RedirectStandardOutput "$out\client.txt" -RedirectStandardError "$out\client.err.txt" -WindowStyle Hidden -PassThru
	for ($i = 0; $i -lt 40 -and @(Select-String -Path "$out\client.txt" -Pattern 'logged in' -ErrorAction SilentlyContinue).Count -lt 2; $i++) {
		Start-Sleep -Seconds 1
	}
	foreach ($name in $testers) {
		Check (Select-String -Path "$out\client.txt" -Pattern "${name}: logged in" -Quiet -ErrorAction SilentlyContinue) "$name's client logged in"
	}
	Start-Sleep -Seconds 3 # (the client waits 2 s after its logins before it reads requests)
	Invoke-ServerTest 'em08_trade' 120
} finally {
	if ($client) {
		foreach ($slug in $slugs) {
			[IO.File]::WriteAllText("$dir\$slug.req", '{"n":1000000,"op":"quit"}')
		}
		$client | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
		if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }
		Write-Host '--- clients ---'
		Get-Content "$out\client.txt" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $_" }
	}
	Start-Sleep -Seconds 5 # the testers' logout saves
	# their keys through the engine first (lesson L06), then the characters
	Invoke-ServerTest 'em_tester_keys' 15
	foreach ($name in $testers) {
		& $php "$PSScriptRoot\em_tester.php" "--server=$Server" "--name=$name" remove
		Check ($LASTEXITCODE -eq 0) "$name and its keys removed"
	}
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
