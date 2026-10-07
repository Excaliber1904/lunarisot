# The Phase Regalia's real bow shot (C4b, 2026-10-07; deploy/tests/pr12_bow_shot.lua): makes the throwaway level-300
# paladin "Regalia Tester" on Bot Tester 3's account (pr12_tester.php), logs it in as a real game client
# (pr_client.php), runs the server test, then removes the character and its keys again (also when the test fails).
# Canary must already run with /test enabled. Start it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\pr12_bow_shot.ps1 -Server 2
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\pr12-bow-shot-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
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

& $php "$PSScriptRoot\pr12_tester.php" "--server=$Server" make
if ($LASTEXITCODE -ne 0) { throw 'the tester could not be made' }
try {
	$dir = "$R\logs\pr-client-$Server"
	New-Item -ItemType Directory -Force $dir | Out-Null
	Get-ChildItem $dir -File | ForEach-Object { [IO.File]::Delete($_.FullName) }
	$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", '100', '"@bot3:Regalia Tester"' `
		-WorkingDirectory $R -RedirectStandardOutput "$out\client.txt" -RedirectStandardError "$out\client.err.txt" -WindowStyle Hidden -PassThru
	Start-Sleep -Seconds 5
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
	if ($Server -eq 2) { $runArgs += '-Server', '2' }
	$runArgs += '-Seconds', '75', 'pr12_bow_shot'
	$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\test.txt" -RedirectStandardError "$out\test.err.txt" -WindowStyle Hidden -PassThru
	$test | Wait-Process -Timeout 180 -ErrorAction SilentlyContinue
	$client | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }

	$testLines = Get-Content "$out\test.txt"
	$testLines | Where-Object { $_ -match '\[test pr12_bow_shot\]' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($testLines | Where-Object { $_ -match '\[test pr12_bow_shot\] DONE \d+ passed, 0 failed' }).Count -eq 1) 'server test pr12_bow_shot: DONE, 0 failed'
	$errors = @($testLines | Where-Object { $_ -cmatch '\[error\]|Lua Script Error' })
	Check ($errors.Count -eq 0) "no error in the server log meanwhile ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
	Write-Host '--- client ---'
	Get-Content "$out\client.txt" | ForEach-Object { Write-Host "  $_" }
} finally {
	Start-Sleep -Seconds 5 # the tester's logout save
	& $php "$PSScriptRoot\pr12_tester.php" "--server=$Server" remove
	Check ($LASTEXITCODE -eq 0) 'the tester and its keys removed'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'pr12_bow_shot: PASS'; exit 0 }
Write-Host "pr12_bow_shot: FAIL ($failed)"
exit 1
