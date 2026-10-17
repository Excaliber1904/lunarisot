# The Lunaris Client's NPC Dialog Window test (chat G, part G3, the owner's D113, 2026-10-16): a test build of the Lunaris
# Client plays "Talk Tester" on SERVER 2 with the mod npc_window_test\ while deploy/tests/g3_window_scene.lua (server 2's
# GOD) puts the character beside Daniel Steelsoul, then brings Ebenizer, then puts it beside Chrystal (the client asks
# for each step by facing west). The mod checks the window (its greeting, lines, words to click, buttons, the line to
# type in, its end at "bye" and at walking off), the reveal (Options > Console > Reveal NPC Answers), two NPCs in one
# talk and the trade from the window; see npc_window_test.lua. The mod's "DO <n> <action> <args>" requests are
# real keys and clicks given to the client's window (real-input.ps1, as keys-run.ps1). Pictures npcwin_*.png for the
# look check. Results in
# logs\npc-window-run\<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\npc-window-run.ps1 [-Client deploy\out\npcwin\LunarisClient]
# The test build logs in on server 2's login server, with our own exe:
#   deploy\ltc\build-ltc.ps1 -Out <repo>\deploy\out\npcwin -SettingsName lunarisclient-npcwin -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe
# "Talk Tester" is npc-talk-run.ps1's test character (account @npctalk, made there): run that once first. It never starts
# The Curse Spreads (the scene checks it); its gold and labels are put back. The credentials file the client reads exists
# only during the run (never printed). Never pipe this script (Canary would inherit the pipe if run.ps1 had to start it).
param([string]$Client = '', [int]$Seconds = 300)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\npcwin\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 -Out $R\deploy\out\npcwin -SettingsName lunarisclient-npcwin -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe)" }
if ((Get-Item $exe).VersionInfo.CompanyName -ne 'LunarisOT') { throw "$exe is the OTClient release's exe, not ours: build the test client with -Exe C:\ltcb\bin\otclient_gl_x64.exe" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
. "$PSScriptRoot\client-key-check.ps1"
Assert-ClientGameKey $client
. "$PSScriptRoot\real-input.ps1"
$logFile = "$client\$compact.log"
$name = 'Talk Tester'
$email = '@npctalk'
$out = "$R\logs\npc-window-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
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
if ((Invoke-Sql "SELECT COUNT(*) FROM players WHERE name = '$name'") -eq '0') { throw "no $name on server 2: run npc-talk-run.ps1 once (it makes the account and the character)" }
if (Test-Online) { throw "$name is online (an earlier run?): wait until the server drops it" }
$goldBefore = Invoke-Sql "SELECT CONCAT(balance, ' ', (SELECT COALESCE(SUM(count), 0) FROM player_items pi WHERE pi.player_id = p.id AND pi.itemtype = 3031), ' ', (SELECT COUNT(*) FROM player_items pi WHERE pi.player_id = p.id AND pi.itemtype = 3507)) FROM players p WHERE name = '$name'"

$mod = "$client\mods\lunaris_npc_window_test"
$shots = Join-Path $env:APPDATA "lunarisot\$compact\$compact"
$helper = $null
$otc = $null
$serverStarted = $false
$failed = 0
$started = Get-Date
try {
	# 1. the server half (GOD runs /test g3_window_scene on server 2); the client only once it started
	$log2 = Get-Log2
	$mark = @{ Path = $log2.FullName; Length = $log2.Length }
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Server', '2', '-Seconds', "$Seconds", 'g3_window_scene' `
		-RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	for ($t = 0; $t -lt 180 -and -not $serverStarted; $t++) {
		Start-Sleep -Milliseconds 500
		$fs = [IO.File]::Open($mark.Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
		try { [void]$fs.Seek($mark.Length, [IO.SeekOrigin]::Begin); $serverStarted = (New-Object IO.StreamReader($fs)).ReadToEnd().Contains('[test g3_window_scene] START') } finally { $fs.Dispose() }
		if ($helper.HasExited) { break }
	}
	if (-not $serverStarted) { throw "the server half did not start (no '[test g3_window_scene] START' in server 2's log)" }

	# 2. the client: a clean start (its own settings and session marks gone), the mod and the credentials (run only)
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\npc_window_test\*" $mod -Force
	$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	[IO.File]::WriteAllText("$mod\creds.txt", "$email`n$botPassword`n$name`n", (New-Object Text.UTF8Encoding $false))
	$botPassword = $null
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if ($compact -and (Test-Path $settingsRoot)) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($t = 0; $t -lt 120 -and -not ((Read-ClientLog) | Select-String '\[NPCWIN\]' -Quiet); $t++) { Start-Sleep -Milliseconds 250 }
	if (-not ((Read-ClientLog) | Select-String '\[NPCWIN\]' -Quiet)) { throw 'the test mod never logged a line (What''s New first? a build without a release has none)' }
	for ($t = 0; $t -lt 40 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $t++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	$h = $otc.MainWindowHandle
	if ($h -eq [IntPtr]::Zero) { throw 'the client window did not appear' }

	# 3. until the mod's DONE; its requests for real input ("DO <n> <action> <args>") answered in ack.txt (real-input.ps1,
	# as keys-run.ps1: keys and clicks as Windows messages to the client's window, nothing set by script)
	$done = @{}
	$deadline = (Get-Date).AddSeconds($Seconds + 30)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 150
		if ($otc.HasExited) { break }
		$lines = Read-ClientLog
		foreach ($m in ($lines | Select-String '\[NPCWIN\] DO (\d+) (\S+)(?: (.*))?$')) {
			$n = [int]$m.Matches[0].Groups[1].Value
			if ($done.ContainsKey($n)) { continue }
			$done[$n] = $true
			$result = Invoke-RealInput $h $m.Matches[0].Groups[2].Value $m.Matches[0].Groups[3].Value.Trim() '' $out
			Write-Host "did $n $($m.Matches[0].Groups[2].Value) $($m.Matches[0].Groups[3].Value.Trim())$(if ($null -ne $result) { ' -> ' + $result })"
			[IO.File]::WriteAllText("$mod\ack.txt", "$n $result", (New-Object Text.UTF8Encoding $false))
		}
		if ($lines | Select-String '\[NPCWIN\] DONE' -Quiet) { break }
	}
} finally {
	try { if (Test-Path $mod) { [IO.File]::WriteAllText("$mod\creds.txt", '') } } catch {}
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Copy-Item $logFile "$out\client.log" -Force -ErrorAction SilentlyContinue
	Get-ChildItem $shots -Filter 'npcwin_*.png' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $started } | Copy-Item -Destination $out
	try { if (Test-Path $mod) { Remove-Item $mod -Recurse -Force } } catch {}
	if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout ($Seconds + 60) -ErrorAction SilentlyContinue }
	for ($t = 0; $t -lt 90 -and (Test-Online); $t++) { Start-Sleep 2 }
	if (Test-Online) { Write-Host "FAIL $name stayed in the game"; $failed++ }
}
Write-Host '--- client'
$clientLines = @(Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[NPCWIN\] (PASS|FAIL|DONE|NOTE)|LUA ERROR|\[error\]|ERROR:' })
$clientLines | ForEach-Object { $_ -replace '^.*\[NPCWIN\] ', '' }
Write-Host '--- server half'
$serverLines = @(Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[test g3_window_scene\]|\[error\]' })
$serverLines | ForEach-Object { $_ }
# the character's bank, gold coins and labels as before (the scene puts the gold and the label back)
$goldAfter = Invoke-Sql "SELECT CONCAT(balance, ' ', (SELECT COALESCE(SUM(count), 0) FROM player_items pi WHERE pi.player_id = p.id AND pi.itemtype = 3031), ' ', (SELECT COUNT(*) FROM player_items pi WHERE pi.player_id = p.id AND pi.itemtype = 3507)) FROM players p WHERE name = '$name'"
if ($goldAfter -eq $goldBefore) { Write-Host "PASS $name's bank, gold coins and labels as before ($goldAfter)" } else { Write-Host "FAIL $name's bank, gold coins and labels: $goldAfter, was $goldBefore"; $failed++ }
$clientFails = @($clientLines | Where-Object { $_ -match '\[NPCWIN\] FAIL |LUA ERROR|ERROR:' }).Count
$serverFails = @($serverLines | Where-Object { $_ -match '\[test g3_window_scene\] FAIL|\[error\]' }).Count
$doneLine = @($clientLines | Where-Object { $_ -match '\[NPCWIN\] DONE' })
$failed += $clientFails + $serverFails + $(if ($doneLine.Count -eq 1) { 0 } else { 1 })
Write-Host "Results in $out"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $(if ($failed) { 1 } else { 0 })
