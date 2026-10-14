# Equipment moves that fail move nothing (playtest chat C, part C1, 2026-10-14; deploy/tests/eq_moves.lua): makes the
# throwaway level-25 knight "Equip Tester" on Bot Tester 3's account (eq_tester.php), logs it in as a real game client
# (pr_client.php), runs the server test, then removes the character and its keys again (also when the test fails), as
# deploy/tests/pr12_bow_shot.ps1 does. Canary must already run with /test enabled. Start it with Start-Process and
# output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\eq_moves.ps1 [-Server 2]
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\eq-moves-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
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

& $php "$PSScriptRoot\eq_tester.php" "--server=$Server" make
if ($LASTEXITCODE -ne 0) { throw 'the tester could not be made' }
try {
	$dir = "$R\logs\pr-client-$Server"
	New-Item -ItemType Directory -Force $dir | Out-Null
	foreach ($f in @('equip-tester.req', 'equip-tester.ack', 'equip-tester.req.tmp', 'equip-tester.ack.tmp')) {
		if (Test-Path "$dir\$f") { [IO.File]::Delete("$dir\$f") }
	}
	$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", '160', '"@bot3:Equip Tester"' `
		-WorkingDirectory $R -RedirectStandardOutput "$out\client.txt" -RedirectStandardError "$out\client.err.txt" -WindowStyle Hidden -PassThru
	Start-Sleep -Seconds 5
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
	if ($Server -eq 2) { $runArgs += '-Server', '2' }
	$runArgs += '-Seconds', '150', 'eq_moves'
	$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\test.txt" -RedirectStandardError "$out\test.err.txt" -WindowStyle Hidden -PassThru
	$test | Wait-Process -Timeout 260 -ErrorAction SilentlyContinue
	$client | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }

	$testLines = Get-Content "$out\test.txt"
	$testLines | Where-Object { $_ -match '\[test eq_moves\]' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($testLines | Where-Object { $_ -match '\[test eq_moves\] DONE \d+ passed, 0 failed' }).Count -eq 1) 'server test eq_moves: DONE, 0 failed'
	$errors = @($testLines | Where-Object { $_ -cmatch '\[error\]|Lua Script Error' })
	Check ($errors.Count -eq 0) "no error in the server log meanwhile ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
	Write-Host '--- client ---'
	Get-Content "$out\client.txt" | ForEach-Object { Write-Host "  $_" }
} finally {
	Start-Sleep -Seconds 5 # the tester's logout save
	# its keys through the engine first: the running server keeps them in its cache and would write them back at the
	# next save, after eq_tester.php deleted their rows (orphan rows, lesson L06, 2026-10-14)
	$keysArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
	if ($Server -eq 2) { $keysArgs += '-Server', '2' }
	$keysArgs += '-Seconds', '15', 'eq_tester_keys'
	$keys = Start-Process powershell.exe -ArgumentList $keysArgs -WorkingDirectory $R -RedirectStandardOutput "$out\keys.txt" -RedirectStandardError "$out\keys.err.txt" -WindowStyle Hidden -PassThru
	$keys | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
	$keyLines = @(Get-Content "$out\keys.txt" -ErrorAction SilentlyContinue)
	$keyLines | Where-Object { $_ -match '\[test eq_tester_keys\] (PASS|FAIL)' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($keyLines | Where-Object { $_ -match '\] \[test eq_tester_keys\] DONE \d+ passed, 0 failed\s*$' }).Count -eq 1) 'the tester''s keys removed through the engine (eq_tester_keys)'
	& $php "$PSScriptRoot\eq_tester.php" "--server=$Server" remove
	Check ($LASTEXITCODE -eq 0) 'the tester and its keys removed'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'eq_moves: PASS'; exit 0 }
Write-Host "eq_moves: FAIL ($failed)"
exit 1
