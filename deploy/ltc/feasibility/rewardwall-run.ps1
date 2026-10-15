# The Lunaris Client's Reward Wall test (the reward wall chat, 2026-10-07): a test build of the Lunaris Client plays
# "Reward Tester" on SERVER 2 with the mod rewardwall_test\ (real mouse moves and clicks: real-input.ps1) while
# deploy/tests/rw_wall_scene.lua (server 2's GOD) gives the character a known daily reward state. Results: the client's
# "[RWALL]" lines and the server half's checks, in logs\rewardwall-run\<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\rewardwall-run.ps1 [-Client deploy\out\rewardwall\LunarisClient]
# The test build logs in on server 2's login server, with our own exe (the OTClient release's, build-ltc.ps1's default,
# has none of our C++ fixes: this test's steps never start on it, 2026-10-08):
#   deploy\ltc\build-ltc.ps1 -Out <repo>\deploy\out\rewardwall -SettingsName lunarisclient-rewardwall -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe
# "Reward Tester" is a test character of its own in server 2's database (account @rewardwall, made here the first time,
# with the bot accounts' password: its hash copied, never read). Its daily reward state is the server half's; nothing
# else of it changes. The credentials file the client reads exists only during the run (never printed).
# Never pipe this script (Canary would inherit the pipe if run.ps1 had to start it).
# (chat D, 2026-10-15: 450 s, the server half's four streak states took 2 minutes more)
param([string]$Client = '', [int]$Seconds = 450, [int]$Width = 1280, [int]$Height = 800)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\rewardwall\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 -Out $R\deploy\out\rewardwall -SettingsName lunarisclient-rewardwall -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe)" }
if ((Get-Item $exe).VersionInfo.CompanyName -ne 'LunarisOT') { throw "$exe is the OTClient release's exe, not ours: build the test client with -Exe C:\ltcb\bin\otclient_gl_x64.exe (this test's steps never start on the release's)" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
. "$PSScriptRoot\client-key-check.ps1"
Assert-ClientGameKey $client
. "$PSScriptRoot\real-input.ps1"
$logFile = "$client\$compact.log"
$name = 'Reward Tester'
$email = '@rewardwall'
$out = "$R\logs\rewardwall-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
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
	Invoke-Sql "INSERT INTO accounts (name, email, password, type, premdays, lastday, creation, created, email_verified) SELECT 'rewardwalltester', '$email', password, type, premdays, lastday, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), email_verified FROM accounts WHERE email = '$from'" | Out-Null
	Write-Host "made the account $email (the password of $from)"
}
if ((Invoke-Sql "SELECT COUNT(*) FROM players WHERE name = '$name'") -eq '0') {
	$temple = (Invoke-Sql 'SELECT posx, posy, posz FROM towns WHERE id = 8') -split "`t"
	Invoke-Sql "INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, posx, posy, posz, conditions, cap, sex, created) SELECT '$name', 1, id, 8, 1, 185, 185, 4200, 106, 95, 78, 116, 130, 90, 90, 8, $($temple[0]), $($temple[1]), $($temple[2]), '', 470, 1, UNIX_TIMESTAMP() FROM accounts WHERE email = '$email'" | Out-Null
	Write-Host "made the character $name"
}
if (Test-Online) { throw "$name is online (an earlier run?): wait until the server drops it" }

$mod = "$client\mods\lunaris_rewardwall_test"
$helper = $null
$otc = $null
$serverStarted = $false
$failed = 0
# 0. (chat D, 2026-10-15) the datapack's packet outside the server: the streak's state and the jokers needed
$luajit = "$R\tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe"
$packetLines = @(& $luajit "$R\deploy\tests\rw_streak_packet.lua" $R)
$packetCode = $LASTEXITCODE
[IO.File]::WriteAllLines("$out\packet.txt", [string[]]$packetLines)
Write-Host '--- the packet (rw_streak_packet.lua)'
$packetLines | ForEach-Object { $_ }
if ($packetCode -ne 0 -or -not ($packetLines -match '^DONE ')) { $failed += [Math]::Max(1, @($packetLines -match '^FAIL ').Count) }
try {
	# 1. the server half (GOD runs /test rw_wall_scene on server 2); the client only once it started
	$log2 = Get-Log2
	$mark = @{ Path = $log2.FullName; Length = $log2.Length }
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Server', '2', '-Seconds', "$Seconds", 'rw_wall_scene' `
		-RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	for ($t = 0; $t -lt 180 -and -not $serverStarted; $t++) {
		Start-Sleep -Milliseconds 500
		$fs = [IO.File]::Open($mark.Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
		try { [void]$fs.Seek($mark.Length, [IO.SeekOrigin]::Begin); $serverStarted = (New-Object IO.StreamReader($fs)).ReadToEnd().Contains('[test rw_wall_scene] START') } finally { $fs.Dispose() }
		if ($helper.HasExited) { break }
	}
	if (-not $serverStarted) { throw "the server half did not start (no '[test rw_wall_scene] START' in server 2's log)" }

	# 2. the client: a clean start (its own settings and session marks gone), the mod and the credentials (run only)
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\rewardwall_test\*" $mod -Force
	$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	[IO.File]::WriteAllText("$mod\creds.txt", "$email`n$botPassword`n$name`n", (New-Object Text.UTF8Encoding $false))
	$botPassword = $null
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if ($compact -and (Test-Path $settingsRoot)) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 60 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	if ($otc.MainWindowHandle -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	$h = $otc.MainWindowHandle
	Start-Sleep -Milliseconds 500
	[void][LtcRealInput]::ShowWindow($h, 9)
	[void][LtcRealInput]::MoveWindow($h, 40, 40, $Width, $Height, $true)
	# (a build with a release shows What's New before any module loads: Enter, as a player)
	for ($t = 0; $t -lt 32 -and -not ((Read-ClientLog) | Select-String '\[RWALL\]' -Quiet); $t++) { Start-Sleep -Milliseconds 250 }
	if (-not ((Read-ClientLog) | Select-String '\[RWALL\]' -Quiet)) {
		Invoke-RealInput $h 'key' 'enter' | Out-Null
		Write-Host 'did 0 key enter (the first start waited: What''s New, Continue)'
	}

	# 3. the real moves and clicks the mod asks for, until its DONE
	$done = @{}
	$deadline = (Get-Date).AddSeconds($Seconds + 60)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 120
		if ($otc.HasExited) { break }
		$lines = Read-ClientLog
		foreach ($m in ($lines | Select-String '\[RWALL\] DO (\d+) (\S+)(?: (.*))?$')) {
			$n = [int]$m.Matches[0].Groups[1].Value
			if ($done.ContainsKey($n)) { continue }
			$done[$n] = $true
			$result = Invoke-RealInput $h $m.Matches[0].Groups[2].Value $m.Matches[0].Groups[3].Value.Trim() '' $out
			[IO.File]::WriteAllText("$mod\ack.txt", "$n $result", (New-Object Text.UTF8Encoding $false))
		}
		if ($lines | Select-String '\[RWALL\] DONE' -Quiet) { break }
	}
	if (-not $otc.HasExited) { [LtcRealInput]::Shot($h, "$out\end.png") }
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
$clientLines = @(Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[RWALL\] (PASS|FAIL|DONE|NOTE)|LUA ERROR|\[error\]' })
$clientLines | ForEach-Object { $_ -replace '^.*\[RWALL\] ', '' }
Write-Host '--- server half'
Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[test rw_wall_scene\]|\[error\]' } | ForEach-Object { $_ }
$clientFails = @($clientLines | Where-Object { $_ -match '\[RWALL\] FAIL |LUA ERROR' }).Count
$serverFails = @(Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[test rw_wall_scene\] FAIL|\[error\]' }).Count
$doneLine = @($clientLines | Where-Object { $_ -match '\[RWALL\] DONE' })
$failed += $clientFails + $serverFails + $(if ($doneLine.Count -eq 1) { 0 } else { 1 })
Write-Host "Results in $out"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $(if ($failed) { 1 } else { 0 })
