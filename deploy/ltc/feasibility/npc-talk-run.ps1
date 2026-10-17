# The Lunaris Client's NPC talk test (chat G, D113, 2026-10-16): a test build of the Lunaris Client plays "Talk Tester"
# on SERVER 2 with the mod npc_talk_test\ (no real input: the console's own send) while deploy/tests/g1_talk_scene.lua
# (server 2's GOD) puts the character beside Daniel Steelsoul. The client asks him "curse" (his five-part question) and
# checks what it got: since D113 every part in one moment, the first as mode 10 with his place (over his head), the
# others as CipSoft's NPC_FROM, mode 11 (the console only), every part in the NPCs tab, the client still in the game.
# This runner then compares the parts the client got (its "NOTE got" lines) with what the server sent (the scene's
# "SENT" lines): the same texts in the same order and modes. Results in logs\npc-talk-run\<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\npc-talk-run.ps1 [-Client deploy\out\npctalk\LunarisClient]
# The test build logs in on server 2's login server, with our own exe:
#   deploy\ltc\build-ltc.ps1 -Out <repo>\deploy\out\npctalk -SettingsName lunarisclient-npctalk -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe
# "Talk Tester" is a test character of its own in server 2's database (account @npctalk, made here the first time, with
# the bot accounts' password: its hash copied, never read); it never starts The Curse Spreads (the scene checks it). The
# credentials file the client reads exists only during the run (never printed). Never pipe this script (Canary would
# inherit the pipe if run.ps1 had to start it).
param([string]$Client = '', [int]$Seconds = 240)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\npctalk\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 -Out $R\deploy\out\npctalk -SettingsName lunarisclient-npctalk -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe)" }
if ((Get-Item $exe).VersionInfo.CompanyName -ne 'LunarisOT') { throw "$exe is the OTClient release's exe, not ours: build the test client with -Exe C:\ltcb\bin\otclient_gl_x64.exe" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
. "$PSScriptRoot\client-key-check.ps1"
Assert-ClientGameKey $client
$logFile = "$client\$compact.log"
$name = 'Talk Tester'
$email = '@npctalk'
$out = "$R\logs\npc-talk-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null

$config2 = [IO.File]::ReadAllText("$R\server2\config.lua")
function Get-Setting([string]$key) { [regex]::Match($config2, "(?m)^$key\s*=\s*`"([^`"]*)`"").Groups[1].Value }
function Invoke-Sql([string]$query) {
	$env:MYSQL_PWD = Get-Setting 'mysqlPass'
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u (Get-Setting 'mysqlUser') (Get-Setting 'mysqlDatabase') --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Test-Online { (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = '$name'") -ne '0' }
function Read-ClientLog {
	if (-not (Test-Path $logFile)) { return @() }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return ((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
}
function Get-Log2 { Get-ChildItem "$R\logs\server2\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1 }

if (-not (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server2\canary.exe" })) {
	throw 'server 2 must be running (with /test): deploy\tests\run.ps1 -Server 2 starts it'
}
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\deploy\tests\server2\setup-server2.ps1" -StartLogin
if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }

# the test character and its account, the first time (the bot accounts' password: its hash is copied, never read)
if ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE email = '$email'") -eq '0') {
	$from = if ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE email = '@bot10'") -ne '0') { '@bot10' } else { '@bot1' }
	Invoke-Sql "INSERT INTO accounts (name, email, password, type, premdays, lastday, creation, created, email_verified) SELECT 'npctalktester', '$email', password, type, premdays, lastday, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), email_verified FROM accounts WHERE email = '$from'" | Out-Null
	Write-Host "made the account $email (the password of $from)"
}
if ((Invoke-Sql "SELECT COUNT(*) FROM players WHERE name = '$name'") -eq '0') {
	$temple = (Invoke-Sql 'SELECT posx, posy, posz FROM towns WHERE id = 8') -split "`t"
	Invoke-Sql "INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, posx, posy, posz, conditions, cap, sex, created) SELECT '$name', 1, id, 8, 1, 185, 185, 4200, 106, 95, 78, 116, 130, 90, 90, 8, $($temple[0]), $($temple[1]), $($temple[2]), '', 470, 1, UNIX_TIMESTAMP() FROM accounts WHERE email = '$email'" | Out-Null
	Write-Host "made the character $name"
}
if (Test-Online) { throw "$name is online (an earlier run?): wait until the server drops it" }

$mod = "$client\mods\lunaris_npc_talk_test"
$helper = $null
$otc = $null
$serverStarted = $false
$failed = 0
try {
	# 1. the server half (GOD runs /test g1_talk_scene on server 2); the client only once it started
	$log2 = Get-Log2
	$mark = @{ Path = $log2.FullName; Length = $log2.Length }
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Server', '2', '-Seconds', "$Seconds", 'g1_talk_scene' `
		-RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	for ($t = 0; $t -lt 180 -and -not $serverStarted; $t++) {
		Start-Sleep -Milliseconds 500
		$fs = [IO.File]::Open($mark.Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
		try { [void]$fs.Seek($mark.Length, [IO.SeekOrigin]::Begin); $serverStarted = (New-Object IO.StreamReader($fs)).ReadToEnd().Contains('[test g1_talk_scene] START') } finally { $fs.Dispose() }
		if ($helper.HasExited) { break }
	}
	if (-not $serverStarted) { throw "the server half did not start (no '[test g1_talk_scene] START' in server 2's log)" }

	# 2. the client: a clean start (its own settings and session marks gone), the mod and the credentials (run only)
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\npc_talk_test\*" $mod -Force
	$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	[IO.File]::WriteAllText("$mod\creds.txt", "$email`n$botPassword`n$name`n", (New-Object Text.UTF8Encoding $false))
	$botPassword = $null
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if ($compact -and (Test-Path $settingsRoot)) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	# (a build with a release shows What's New before any module loads: nothing here presses Enter, so the runner waits
	# for the mod's first line and stops if it never comes)
	for ($t = 0; $t -lt 120 -and -not ((Read-ClientLog) | Select-String '\[NPCTALK\]' -Quiet); $t++) { Start-Sleep -Milliseconds 250 }
	if (-not ((Read-ClientLog) | Select-String '\[NPCTALK\]' -Quiet)) { throw 'the test mod never logged a line (What''s New first? a build without a release has none)' }

	# 3. until the mod's DONE
	$deadline = (Get-Date).AddSeconds($Seconds + 30)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 250
		if ($otc.HasExited) { break }
		if ((Read-ClientLog) | Select-String '\[NPCTALK\] DONE' -Quiet) { break }
	}
} finally {
	try { if (Test-Path $mod) { [IO.File]::WriteAllText("$mod\creds.txt", '') } } catch {}
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Copy-Item $logFile "$out\client.log" -Force -ErrorAction SilentlyContinue
	try { if (Test-Path $mod) { Remove-Item $mod -Recurse -Force } } catch {}
	if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout ($Seconds + 60) -ErrorAction SilentlyContinue }
	for ($t = 0; $t -lt 90 -and (Test-Online); $t++) { Start-Sleep 2 }
	if (Test-Online) { Write-Host "FAIL $name stayed in the game"; $failed++ }
}
Write-Host '--- client'
$clientLines = @(Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[NPCTALK\] (PASS|FAIL|DONE|NOTE)|LUA ERROR|\[error\]' })
$clientLines | ForEach-Object { $_ -replace '^.*\[NPCTALK\] ', '' }
Write-Host '--- server half'
$serverLines = @(Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[test g1_talk_scene\]|\[error\]' })
$serverLines | ForEach-Object { $_ }
# what the client got against what the server sent: the same parts, texts and modes in order
$sent = @($serverLines | ForEach-Object { if ($_ -match '\[test g1_talk_scene\] SENT \d+ (\d+) (.*?)\s*$') { "$($Matches[1]) $($Matches[2])" } })
$got = @($clientLines | ForEach-Object { if ($_ -match '\[NPCTALK\] NOTE got \d+ (\d+) (.*?)\s*$') { "$($Matches[1]) $($Matches[2])" } })
# (the server's SENT lines hold his greeting, his answer to "no" and his farewell too: the five from the client's first)
$at = if ($got.Count -gt 0) { [array]::IndexOf($sent, $got[0]) } else { -1 }
$parts = if ($at -ge 0 -and $sent.Count -ge $at + 5) { $sent[$at..($at + 4)] } else { @() }
$same = ($got.Count -eq 5) -and ($parts.Count -eq 5) -and (-not (Compare-Object -SyncWindow 0 $parts $got))
if ($same) { Write-Host 'PASS the client got the five parts the server sent, the same texts and modes in order' } else { Write-Host "FAIL the client's parts ($($got.Count)) are not the server's ($($parts.Count)): see $out"; $failed++ }
$clientFails = @($clientLines | Where-Object { $_ -match '\[NPCTALK\] FAIL |LUA ERROR' }).Count
$serverFails = @($serverLines | Where-Object { $_ -match '\[test g1_talk_scene\] FAIL|\[error\]' }).Count
$doneLine = @($clientLines | Where-Object { $_ -match '\[NPCTALK\] DONE' })
$failed += $clientFails + $serverFails + $(if ($doneLine.Count -eq 1) { 0 } else { 1 })
Write-Host "Results in $out"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $(if ($failed) { 1 } else { 0 })
