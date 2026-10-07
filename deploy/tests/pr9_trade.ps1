# The Phase Regalia's trade, Market, Supply Stash and forge test (C4b, 2026-10-07; deploy/tests/pr9_trade.lua): logs
# Bot Tester 1 and Bot Tester 2 in as real game clients (deploy/tests/pr_client.php), runs the server test, which tells
# the clients what to send, then compares both bots with their state before (bot_snapshot.php). Canary must already run
# with /test enabled (run.ps1 -Restart once). Start it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\pr9_trade.ps1 -Server 2
# Run it right after a restart: Canary's half-hourly Market price refresh (marketRefreshPricesInterval) keeps every id it
# saw in memory until the next restart, and the test's Market rows live for about a minute.
# -NoMarket: the trade and the forge only (the owner's R12: the server's appearances carry no Market trade ids for the pieces
# until the outdated-client check is live; S2 takes them out, then puts them back before /regalia clientcheck on).
param([ValidateSet(1, 2)][int]$Server = 1, [switch]$NoMarket)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\pr9-trade-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

# another chat's bot test on this server? (count only: the command lines hold passwords)
$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and (($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') -eq ($Server -eq 2)) }).Count
if ($busy -gt 0) { throw "another test's bots are running on server $Server ($busy process(es))" }

# Canary refreshes its Market price list every 30 minutes from its start (Game::loadItemsPrice, marketRefreshPricesInterval)
# and keeps every id it saw until a restart: the run (about 3 minutes) must lie between two refreshes. The refresh's clock
# starts while the server comes up (up to ~3 minutes after the process), so the run starts 4-25 minutes into a half hour.
$serverDir = if ($Server -eq 2) { "$R\server2" } else { "$R\server" }
$canary = Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$serverDir\canary.exe" } | Select-Object -First 1
if (-not $canary) { throw "server $Server's Canary is not running (start it with run.ps1 -Restart first)" }
while ($true) {
	$intoHalfHour = ((Get-Date) - $canary.StartTime).TotalMinutes % 30
	if ($intoHalfHour -ge 4 -and $intoHalfHour -le 25) { break }
	$wait = [math]::Ceiling((((4 - $intoHalfHour) + 30) % 30) * 60)
	Write-Host ("waiting {0} s: Canary's Market price refresh could fall inside the run ({1:N1} minutes into its half hour)" -f $wait, $intoHalfHour)
	Start-Sleep -Seconds ([math]::Min($wait, 600))
}

if ($Server -eq 2) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
	$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'
}

$bots = @('Bot Tester 1', 'Bot Tester 2')
foreach ($b in $bots) {
	& $php "$PSScriptRoot\bot_snapshot.php" "--server=$Server" save "$out\before-$($b -replace ' ', '-').json" $b *> "$out\snapshot-save-$($b -replace ' ', '-').txt"
	if ($LASTEXITCODE -ne 0) { throw "the snapshot of $b failed (is it online?): $out" }
}

$dir = "$R\logs\pr-client-$Server"
New-Item -ItemType Directory -Force $dir | Out-Null
Get-ChildItem $dir -File | ForEach-Object { [IO.File]::Delete($_.FullName) }
[IO.File]::WriteAllText("$dir\market.txt", $(if ($NoMarket) { "off" } else { "on" }))

$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", '175', '"@bot1:Bot Tester 1"', '"@bot2:Bot Tester 2"' `
	-WorkingDirectory $R -RedirectStandardOutput "$out\clients.txt" -RedirectStandardError "$out\clients.err.txt" -WindowStyle Hidden -PassThru
Start-Sleep -Seconds 5
$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
if ($Server -eq 2) { $runArgs += '-Server', '2' }
$runArgs += '-Seconds', '150', 'pr9_trade'
$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\test.txt" -RedirectStandardError "$out\test.err.txt" -WindowStyle Hidden -PassThru
$test | Wait-Process -Timeout 240 -ErrorAction SilentlyContinue
$client | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }

$testLines = Get-Content "$out\test.txt"
$testLines | Where-Object { $_ -match '\[test pr9_trade\]' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
Check (@($testLines | Where-Object { $_ -match '\[test pr9_trade\] DONE \d+ passed, 0 failed' }).Count -eq 1) 'server test pr9_trade: DONE, 0 failed'
$errors = @($testLines | Where-Object { $_ -cmatch '\[error\]|Lua Script Error' })
Check ($errors.Count -eq 0) "no error in the server log meanwhile ($($errors.Count))"
$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
Write-Host '--- clients ---'
Get-Content "$out\clients.txt" | ForEach-Object { Write-Host "  $_" }

Start-Sleep -Seconds 5 # the bots' logout saves reach the database
foreach ($b in $bots) {
	& $php "$PSScriptRoot\bot_snapshot.php" "--server=$Server" compare "$out\before-$($b -replace ' ', '-').json" $b *> "$out\snapshot-compare-$($b -replace ' ', '-').txt"
	Check ($LASTEXITCODE -eq 0) "$b against its state before: $(if ($LASTEXITCODE -eq 0) { 'unchanged' } else { 'CHANGED (see snapshot-compare)' })"
}

Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'pr9_trade: PASS'; exit 0 }
Write-Host "pr9_trade: FAIL ($failed)"
exit 1
