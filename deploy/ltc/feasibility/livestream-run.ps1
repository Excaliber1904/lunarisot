# The Lunaris Client as a livestream viewer (the livestream viewer chat, 2026-10-08/14; the owner's viewer crashed: report
# LR-QNC2D6): a test build of the Lunaris Client watches Bot Tester 1's stream with the mod livestream_test\ while
# deploy/tests/ls1_viewer_scene.lua (the server's GOD, run.ps1 -Bots 2) streams. Before the viewer comes, the streamer's
# client meets a Rabbit (then sent out of sight) and Bot Tester 2 (then logged out); once the viewer watches, the Rabbit
# comes back, Bot Tester 2 logs in again (this runner starts it at the scene's "relog") with the same creature id, and the
# streamer teleports. Then a viewer of the other kind of client (setup/bot.php as the Standard Client's kind) tries the same
# stream and must be told which client to use. Once the Lunaris Client has left, a bot viewer of the streamer's kind pings
# by hand, alone (deploy/tests/ls2_viewer_ping.php, f06): its own pings must be answered, and its answers to the
# streamer's pings must not be. Both bots are compared with bot_snapshot.php before and after (after a short login
# first, see below), and a bot that a login put beside its saved square (the square was taken) is put back on it, with a
# NOTE (finding (178)). Results: the client's "[LSTREAM]" lines, the server half's checks, the other viewers' answers, the
# bots and the client's own fate (a crash or a client that dies before its DONE line fails), in
# logs\livestream-run\<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\livestream-run.ps1 [-Server 2] [-Client <test build>]
# Server 1 (default): the login server on 8088; server 2 (deploy\tests\engine-suite.ps1 runs it there): 8188, and its
# login server is started here. A test build for each, with our own exe (its login address is set when it is built):
#   deploy\ltc\build-ltc.ps1 -Out <repo>\deploy\out\livestream -SettingsName lunarisclient-livestream -Exe C:\ltcb\bin\otclient_gl_x64.exe
#   deploy\ltc\build-ltc.ps1 -Out <repo>\deploy\out\livestream2 -SettingsName lunarisclient-livestream2 -LoginUrl http://127.0.0.1:8188/login -Exe C:\ltcb\bin\otclient_gl_x64.exe
# What it proved (2026-10-14, server 1): on the engine before f05 a client before c13 crashed when the Rabbit came back
# (the owner's crash, the same address), and a client with c13 lived but missed the Rabbit and Bot Tester 2 and logged
# "server said that a creature is known, but it's not" (FAIL); on the engine with f05 both clients passed. f06 (2026-10-14):
# on the engine before it (server 2) the viewer that pings by hand failed both checks (0 of 3 pings answered, 3 answers it
# never asked for) while every other check passed; on f06 (server 1) it passed both. The server must
# run with /test (run.ps1 [-Server 2] -Restart once). Never pipe this script (Canary would inherit the pipe if run.ps1 had
# to start it).
param([ValidateSet(1, 2)][int]$Server = 1, [string]$Client = '', [int]$Seconds = 150, [int]$Width = 1280, [int]$Height = 800)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$serverDir = if ($Server -eq 2) { "$R\server2" } else { "$R\server" }
$logDir = if ($Server -eq 2) { "$R\logs\server2" } else { "$R\logs" }
$loginUrl = if ($Server -eq 2) { 'http://127.0.0.1:8188/login' } else { 'http://127.0.0.1:8088/login' }
$gamePort = if ($Server -eq 2) { '7272' } else { '7172' }
$build = if ($Server -eq 2) { "-Out $R\deploy\out\livestream2 -SettingsName lunarisclient-livestream2 -LoginUrl $loginUrl" } else { "-Out $R\deploy\out\livestream -SettingsName lunarisclient-livestream" }
$client = if ($Client) { (Resolve-Path $Client).Path } elseif ($Server -eq 2) { "$R\deploy\out\livestream2\LunarisClient" } else { "$R\deploy\out\livestream\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 $build -Exe C:\ltcb\bin\otclient_gl_x64.exe)" }
if ((Get-Item $exe).VersionInfo.CompanyName -ne 'LunarisOT') { throw "$exe is the OTClient release's exe, not ours: build the test client with -Exe C:\ltcb\bin\otclient_gl_x64.exe" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$init = [IO.File]::ReadAllText("$client\init.lua")
$compact = [regex]::Match($init, 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
if (-not $init.Contains('["' + $loginUrl + '"]')) { throw "$client logs in elsewhere, not on server $Server's login server $loginUrl (deploy\ltc\build-ltc.ps1 $build -Exe C:\ltcb\bin\otclient_gl_x64.exe)" }
. "$PSScriptRoot\client-key-check.ps1"
Assert-ClientGameKey $client
$logFile = "$client\$compact.log"
$crashDir = Join-Path $env:APPDATA "lunarisot\$compact\$compact\crashes"
$streamer = 'Bot Tester 1'
$second = 'Bot Tester 2'
$phaseFile = "$R\logs\livestream-scene.txt"
$out = "$R\logs\livestream-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null

function Read-ClientLog {
	if (-not (Test-Path $logFile)) { return @() }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return ((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
}
function Get-ServerLog { Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1 }
# the scene's steps, a line each: the last line that starts with the word ($null when none), and the last line
function Read-Phase([string]$word = '') {
	if (-not (Test-Path $phaseFile)) { return $null }
	$fs = [IO.File]::Open($phaseFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { $lines = @((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n" | Where-Object { $_.Trim() }) } finally { $fs.Dispose() }
	if (-not $word) { return ($lines | Select-Object -Last 1) }
	return ($lines | Where-Object { $_ -match "^$word( |$)" } | Select-Object -Last 1)
}
$config = [IO.File]::ReadAllText("$serverDir\config.lua")
function Get-Setting([string]$key) { [regex]::Match($config, "(?m)^$key\s*=\s*`"([^`"]*)`"").Groups[1].Value }
function Invoke-Sql([string]$query) {
	$env:MYSQL_PWD = Get-Setting 'mysqlPass'
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u (Get-Setting 'mysqlUser') (Get-Setting 'mysqlDatabase') --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Test-Online([string]$name) { (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = '$name'") -ne '0' }
# a bot's saved square in the database, "x,y,z"
function Get-Square([string]$name) { ([string](Invoke-Sql "SELECT CONCAT(posx, ',', posy, ',', posz) FROM players WHERE name = '$name'")).Trim() }
# (finding (178), 2026-10-14) a login onto a taken square puts the character on a free square beside it (Canary looks for
# one), so a bot can end the run saved beside its square. Each bot's square from before this run's first login is put
# back after its logins: one statement, and only while the bot is offline. A NOTE says so; false when it can't
function Restore-Square([string]$name, [string]$square, [string]$when) {
	$now = Get-Square $name
	if ($now -eq $square) { return $true }
	$x, $y, $z = $square -split ','
	$count = ([string](Invoke-Sql "UPDATE players p LEFT JOIN players_online po ON po.player_id = p.id SET p.posx = $x, p.posy = $y, p.posz = $z WHERE p.name = '$name' AND po.player_id IS NULL; SELECT ROW_COUNT()")).Trim()
	$ok = $count -eq '1'
	Write-Host ("{0} {1} was saved at {2} {3}, beside its own square {4} (taken when it logged in): {5}" -f $(if ($ok) { 'NOTE' } else { 'FAIL' }), $name, $now, $when, $square, $(if ($ok) { 'put back' } else { 'not put back (online?)' }))
	return $ok
}
# at the scene's "relog", Bot Tester 2 logs in again for 60 s (the bots' password: never printed); returns the process
function Start-Relog($started) {
	if ($started -or -not (Read-Phase 'relog')) { return $started }
	$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	$env:TIBIAOT_BOT_STILL = '1'
	$env:TIBIAOT_LOGIN_URL = $loginUrl
	try {
		return Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList "`"$R\setup\bot.php`"", '@bot2', $botPassword, "`"$second`"", '60', ';', '127.0.0.1', $gamePort `
			-WorkingDirectory $R -RedirectStandardOutput "$out\relog.txt" -RedirectStandardError "$out\relog.err.txt" -WindowStyle Hidden -PassThru
	} finally {
		$env:TIBIAOT_LOGIN_URL = $null
	}
}
# both bots logged out (their last save in the database): up to $seconds
function Wait-Offline([int]$seconds) {
	for ($t = 0; $t -lt $seconds; $t += 2) {
		if (-not (Test-Online $streamer) -and -not (Test-Online $second)) { return $true }
		Start-Sleep 2
	}
	return $false
}

if (-not (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$serverDir\canary.exe" })) {
	throw "server $Server must be running (with /test): deploy\tests\run.ps1 $(if ($Server -eq 2) { '-Server 2 ' })-Restart starts it"
}
# both bots as they are now (deploy/tests/bot_snapshot.php), compared at the end: the scene puts everything back. First a
# short login of each: a bot's first login of a day changes it by itself (the account's premium days, titles checked
# again: 2026-10-14, Bot Tester 2 after six days), which is the game's doing, not the test's
if (-not (Wait-Offline 60)) { throw "$streamer or $second is still online (an earlier run?): wait until they log out" }
# (finding (178)) each bot's saved square before any login of this run
$squares = @{}
foreach ($bot in $streamer, $second) { $squares[$bot] = Get-Square $bot }
$warm = @()
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
$env:TIBIAOT_BOT_STILL = '1'
$env:TIBIAOT_LOGIN_URL = $loginUrl
foreach ($n in 1, 2) {
	$warm += Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList "`"$R\setup\bot.php`"", "@bot$n", $botPassword, "`"Bot Tester $n`"", '5', ';', '127.0.0.1', $gamePort `
		-WorkingDirectory $R -RedirectStandardOutput "$out\warm$n.txt" -RedirectStandardError "$out\warm$n.err.txt" -WindowStyle Hidden -PassThru
}
$env:TIBIAOT_LOGIN_URL = $null
$botPassword = $null
$warm | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
if (-not (Wait-Offline 60)) { throw "$streamer or $second stayed online after a short login" }
foreach ($bot in $streamer, $second) {
	if (-not (Restore-Square $bot $squares[$bot] 'after the short login')) { throw "$bot could not be put back on its square" }
}
$serverFlag = if ($Server -eq 2) { '--server=2' } else { '--server=1' }
foreach ($bot in $streamer, $second) {
	& "$R\tools\php\php.exe" "$R\deploy\tests\bot_snapshot.php" $serverFlag save "$out\$($bot -replace ' ', '')-before.json" $bot | Out-Null
	if ($LASTEXITCODE -ne 0) { throw "bot_snapshot save failed for $bot" }
}
if ($Server -eq 2) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\deploy\tests\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
}
$before = Invoke-RestMethod -Uri $loginUrl -Method Post -ContentType 'application/json' -Body (@{ type = 'login'; email = '@livestream'; password = 'watch' } | ConvertTo-Json)
if ([int]$before.errorCode -ne 3) { throw "the login server $loginUrl should answer 'nobody streams' (error 3) before the scene, got $($before.errorCode): $($before.errorMessage) (a stream left on?)" }
if (Test-Path $phaseFile) { Remove-Item $phaseFile -Force }

$mod = "$client\mods\lunaris_livestream_test"
$helper = $null
$other = $null
$pinger = $null
$relog = $null
$otc = $null
$serverStarted = $false
$failed = 0
$exitNote = ''
try {
	# 1. the server half (GOD runs /test ls1_viewer_scene with Bot Tester 1); the client once the Rabbit is away.
	# The streamer logs in as the Lunaris Client's kind of client (TIBIAOT_BOT_OTCR: setup/tibia-protocol.php), so the
	# server builds its packets, which the viewer gets as they are, in the viewer's layout (the owner streamed from a
	# Lunaris Client too)
	$log = Get-ServerLog
	$mark = @{ Path = $log.FullName; Length = $log.Length }
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"")
	if ($Server -eq 2) { $runArgs += @('-Server', '2') }
	$runArgs += @('-Bots', '2', '-Seconds', "$Seconds", 'ls1_viewer_scene')
	$env:TIBIAOT_BOT_OTCR = '1'
	$helper = Start-Process powershell.exe -ArgumentList $runArgs -RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	$env:TIBIAOT_BOT_OTCR = $null
	for ($t = 0; $t -lt 180 -and -not $serverStarted; $t++) {
		Start-Sleep -Milliseconds 500
		$fs = [IO.File]::Open($mark.Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
		try { [void]$fs.Seek($mark.Length, [IO.SeekOrigin]::Begin); $serverStarted = (New-Object IO.StreamReader($fs)).ReadToEnd().Contains('[test ls1_viewer_scene] START') } finally { $fs.Dispose() }
		if ($helper.HasExited) { break }
	}
	if (-not $serverStarted) { throw "the server half did not start (no '[test ls1_viewer_scene] START' in server $Server's log)" }
	for ($t = 0; $t -lt 120 -and -not (Read-Phase 'ready'); $t++) {
		Start-Sleep -Milliseconds 500
		if ($helper.HasExited) { break }
	}
	if (-not (Read-Phase 'ready')) { throw "the scene never got ready (last step '$(Read-Phase)'; see $out\server.txt)" }

	# 2. the client: a clean start (its own settings and session marks gone), the mod and the credentials (run only)
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\livestream_test\*" $mod -Force
	# (a viewer's password is the stream's; the scene's stream is open, so any word does)
	[IO.File]::WriteAllText("$mod\creds.txt", "@livestream`nwatch`n$streamer`n$phaseFile`n", (New-Object Text.UTF8Encoding $false))
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if ($compact -and (Test-Path $settingsRoot)) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 60 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	if ($otc.MainWindowHandle -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	$h = $otc.MainWindowHandle
	Start-Sleep -Milliseconds 500
	. "$PSScriptRoot\real-input.ps1"
	[void][LtcRealInput]::ShowWindow($h, 9)
	[void][LtcRealInput]::MoveWindow($h, 40, 40, $Width, $Height, $true)
	# (a build with a release shows What's New before any module loads: Enter, as a player)
	for ($t = 0; $t -lt 32 -and -not ((Read-ClientLog) | Select-String '\[LSTREAM\]' -Quiet); $t++) { Start-Sleep -Milliseconds 250 }
	if (-not ((Read-ClientLog) | Select-String '\[LSTREAM\]' -Quiet)) {
		Invoke-RealInput $h 'key' 'enter' | Out-Null
		Write-Host 'did 0 key enter (the first start waited: What''s New, Continue)'
	}

	# 3. the client plays by itself; a client that dies is the crash this test is for (its crash report counts too: the
	# window of a client that crashed can stay drawn). Once it watches, a viewer of the other kind of client (setup/bot.php
	# as the Standard Client's kind) tries the same stream: it must be told which client to use, never let in to read the
	# streamer's packets wrong (f05). (It starts only now: on an engine that lets it in, it must not be the viewer the scene
	# waits for, 2026-10-08.) At the scene's "relog", Bot Tester 2 logs in again (the bots' password: never printed).
	$deadline = (Get-Date).AddSeconds($Seconds + 60)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 250
		if ($otc.HasExited) {
			$exitNote = "the client died before its DONE line (exit code $($otc.ExitCode), last step '$(Read-Phase)')"
			break
		}
		$report = Get-ChildItem $crashDir -Filter *.txt -ErrorAction SilentlyContinue | Select-Object -First 1
		if ($report) {
			$exitNote = "the client crashed ($((Get-Content $report.FullName | Where-Object { $_ -match '^(reason|address):' }) -join '; '); last step '$(Read-Phase)')"
			break
		}
		$relog = Start-Relog $relog
		$lines = Read-ClientLog
		if (-not $other -and ($lines | Select-String '\[LSTREAM\] NOTE entered the stream' -Quiet)) {
			$env:TIBIAOT_BOT_STILL = '1'
			$env:TIBIAOT_LOGIN_URL = $loginUrl
			# (bot.php's [host] [port] after an empty command list: ";" as run.ps1 does it, Start-Process drops empty strings)
			$other = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList "`"$R\setup\bot.php`"", '@livestream', 'watch', "`"$streamer`"", '12', ';', '127.0.0.1', $gamePort `
				-WorkingDirectory $R -RedirectStandardOutput "$out\other-kind.txt" -RedirectStandardError "$out\other-kind.err.txt" -WindowStyle Hidden -PassThru
			$env:TIBIAOT_LOGIN_URL = $null
		}
		if ($lines | Select-String '\[LSTREAM\] DONE' -Quiet) { break }
	}
	if (-not $otc.HasExited) { [LtcRealInput]::Shot($h, "$out\end.png") }
	# 4. (f06, 2026-10-14) the Lunaris Client logged out at the scene's "leave"; at "ping" a bot viewer of the streamer's
	# kind that pings by hand watches alone (deploy/tests/ls2_viewer_ping.php). Alone: two viewers at once would raise the
	# streamer's live-record, which the scene can't write back
	for ($t = 0; $t -lt 120 -and $serverStarted -and -not (Read-Phase 'ping') -and -not (Read-Phase 'done'); $t++) {
		$relog = Start-Relog $relog
		Start-Sleep -Milliseconds 500
	}
	if ((Read-Phase 'ping') -and -not (Read-Phase 'done')) {
		$env:TIBIAOT_BOT_OTCR = '1'
		$env:TIBIAOT_LOGIN_URL = $loginUrl
		try {
			$pinger = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList "`"$R\deploy\tests\ls2_viewer_ping.php`"", 'watch', "`"$streamer`"", '127.0.0.1', $gamePort `
				-WorkingDirectory $R -RedirectStandardOutput "$out\viewer-ping.txt" -RedirectStandardError "$out\viewer-ping.err.txt" -WindowStyle Hidden -PassThru
		} finally {
			$env:TIBIAOT_BOT_OTCR = $null
			$env:TIBIAOT_LOGIN_URL = $null
		}
		$pinger | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	}
	# (after a crash too, Bot Tester 2 comes back when the scene asks, so the scene can put it home)
	for ($t = 0; $t -lt ($Seconds + 60) * 2 -and $serverStarted -and -not (Read-Phase 'done'); $t++) {
		$relog = Start-Relog $relog
		Start-Sleep -Milliseconds 500
	}
} finally {
	try { if (Test-Path $mod) { [IO.File]::WriteAllText("$mod\creds.txt", '') } } catch {}
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Copy-Item $logFile "$out\client.log" -Force -ErrorAction SilentlyContinue
	# (a crash leaves its report in the settings folder: kept with the results)
	if ($compact -and (Test-Path $crashDir)) { Copy-Item $crashDir "$out\crashes" -Recurse -Force -ErrorAction SilentlyContinue }
	try { if (Test-Path $mod) { Remove-Item $mod -Recurse -Force } } catch {}
	if ($other) { $other | Wait-Process -Timeout 40 -ErrorAction SilentlyContinue }
	if ($pinger) { $pinger | Wait-Process -Timeout 40 -ErrorAction SilentlyContinue }
	if ($relog) { $relog | Wait-Process -Timeout 90 -ErrorAction SilentlyContinue }
	if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout ($Seconds + 60) -ErrorAction SilentlyContinue }
}
Write-Host '--- the bots'
if (Wait-Offline 120) {
	foreach ($bot in $streamer, $second) {
		if (-not (Restore-Square $bot $squares[$bot] 'after the run')) { $failed++ }
		$compare = @(& "$R\tools\php\php.exe" "$R\deploy\tests\bot_snapshot.php" $serverFlag compare "$out\$($bot -replace ' ', '')-before.json" $bot)
		$same = $LASTEXITCODE -eq 0
		Write-Host ("{0} {1} is as before the run{2}" -f $(if ($same) { 'PASS' } else { 'FAIL' }), $bot, $(if ($same) { '' } else { ': ' + (($compare | Where-Object { $_ -notmatch '^info ' }) -join ' | ') }))
		if (-not $same) { $failed++ }
	}
} else {
	Write-Host "FAIL $streamer or $second stayed online"
	$failed++
}
Write-Host '--- the other kind of client'
if ($other) {
	$otherText = [string](Get-Content "$out\other-kind.txt" -Raw -ErrorAction SilentlyContinue)
	# (the owner's words, 2026-10-14)
	$otherOk = $otherText -match 'REFUSED: Lunaris Client Needed\r?\n\r?\nPlease use the Lunaris Client\r?\nto watch this stream and\r?\nensure compatibility\.'
	Write-Host ("{0} a viewer with the Standard Client's kind of client is told to use the Lunaris Client ({1})" -f $(if ($otherOk) { 'PASS' } else { 'FAIL' }), ($otherText.Trim() -replace '\r?\n', ' / '))
} else {
	$otherOk = $false
	Write-Host 'FAIL the other kind of client never tried (the Lunaris Client never watched)'
}
if (-not $otherOk) { $failed++ }
Write-Host '--- a viewer that pings by hand (f06)'
if ($pinger) {
	$pingLines = @(Get-Content "$out\viewer-ping.txt" -ErrorAction SilentlyContinue)
	$pingLines | ForEach-Object { Write-Host $_ }
	$pingOk = @($pingLines | Where-Object { $_ -match '^DONE 2 passed, 0 failed$' }).Count -eq 1
	if (-not $pingOk) { Write-Host 'FAIL the viewer that pings by hand did not pass both checks' }
} else {
	$pingOk = $false
	Write-Host 'FAIL the viewer that pings by hand never started (the Lunaris Client never watched)'
}
if (-not $pingOk) { $failed++ }
Write-Host '--- client'
$clientLines = @(Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[LSTREAM\] (PASS|FAIL|DONE|NOTE)|LUA ERROR|\[error\]|creature is known' })
$clientLines | ForEach-Object { $_ -replace '^.*\[LSTREAM\] ', '' }
if ($exitNote) { Write-Host "FAIL $exitNote"; $failed++ }
Write-Host '--- server half'
Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[test ls1_viewer_scene\]|\[error\]' } | ForEach-Object { $_ }
$clientFails = @($clientLines | Where-Object { $_ -match '\[LSTREAM\] FAIL |LUA ERROR|\[error\]' }).Count
$serverFails = @(Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '\[test ls1_viewer_scene\] FAIL|\[error\]' }).Count
$doneLine = @($clientLines | Where-Object { $_ -match '\[LSTREAM\] DONE' })
$failed += $clientFails + $serverFails + $(if ($doneLine.Count -eq 1) { 0 } else { 1 })
Write-Host "Results in $out"
Write-Host $(if ($failed) { "VERDICT FAIL ($failed)" } else { 'VERDICT PASS' })
exit $(if ($failed) { 1 } else { 0 })
