# The Lunaris Client Wheel of Destiny suite (D52): a test build of the Lunaris Client plays "Wheel Tester" with the
# client timeline wheel_suite.lua while deploy/tests/p4_wheel_suite.lua does the server side. Results: the client's
# "[WHEEL]" lines and the server's checks, in logs\wheel-suite-<stamp>\, then a verdict (exit code 1 when it failed).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\wheel-run.ps1 [-Client deploy\out\wheel\LunarisClient]
# "Wheel Tester" is a test character of its own (account @wheel, made here the first time, with the bot accounts'
# password), so its wheel and gems may change: the server keeps gems and mod grades in its KV store, which cannot be put
# back while it runs (the server half resets the grades its checks need before the login). Its database rows (character
# with its bank balance, items, storages, learned spells, wheel slices) are copied before and put back after it logged
# out. The credentials file the client reads exists only during the run (never printed).
# The client starts once the server half has started (its START in Canary's log): a Canary started without test mode has
# no /test, and the run stops there (deploy\tests\run.ps1 -Restart once starts it with /test).
# -RestoreOnly: a run that ended with "Wheel Tester NOT put back" kept its copies (wheel_suite_* tables); this puts them
# back once the character is out of the game (the runner refuses to start while such copies exist).
# -Seconds: how long the server side runs, counted from the start (the client enters the world about 15 s in; the six
# rounds take about 275 s after that). Round 5 sizes the client's window (1280x800, 1020x644, 1066x480): it is restored
# from maximized at the start, and its presets are looked for on disk at the end.
param([string]$Client = '', [switch]$RestoreOnly, [int]$Seconds = 330)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\wheel\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 -Out $R\deploy\out\wheel -SettingsName lunarisclient-wheel)" }
# a client built before our own game key never logs in: stop now, with its build line
. "$PSScriptRoot\client-key-check.ps1"
if (-not $RestoreOnly) { Assert-ClientGameKey $client }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logName = "$compact.log"
$name = 'Wheel Tester'

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Get-OurClient { Get-Process ([IO.Path]::GetFileNameWithoutExtension($exe)) -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } }
function Test-Online { (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = '$name'") -ne '0' }
function Test-Copies { (Invoke-Sql "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'wheel_suite_players'") -ne '0' }

# Canary's newest log, and where it ends now (the server half's START must come after that)
function Get-CanaryLog { Get-ChildItem "$R\logs\canary-2*.log" -Exclude *.err.log -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1 }
function Get-LogMark {
	$log = Get-CanaryLog
	if ($log) { return @{ Path = $log.FullName; Length = $log.Length } }
	return $null
}
# true once "[test <name>] START" is in Canary's log after the mark (a new log, after a restart, is read whole); false
# when the helper ended first or $timeout seconds passed
function Wait-TestStart([string]$test, $mark, $process, [int]$timeout = 90) {
	$line = "[test $test] START"
	$deadline = (Get-Date).AddSeconds($timeout)
	while ((Get-Date) -lt $deadline) {
		$log = Get-CanaryLog
		if ($log) {
			$from = if ($mark -and $log.FullName -eq $mark.Path) { $mark.Length } else { 0 }
			$fs = [IO.File]::Open($log.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
			try {
				if ($from -gt $fs.Length) { $from = 0 }
				[void]$fs.Seek($from, [IO.SeekOrigin]::Begin)
				if ((New-Object IO.StreamReader($fs)).ReadToEnd().Contains($line)) { return $true }
			} finally { $fs.Dispose() }
		}
		if ($process.HasExited) { return $false }
		Start-Sleep -Milliseconds 500
	}
	return $false
}

# the character's rows back from the copies, once it is out of the game (waits up to 2 minutes)
function Restore-Character([string]$id) {
	for ($i = 0; $i -lt 60 -and (Test-Online); $i++) { Start-Sleep 2 }
	if (Test-Online) { throw "$name is still online (log it out, then wheel-run.ps1 -RestoreOnly)" }
	$cols = 'level,vocation,health,healthmax,experience,maglevel,mana,manamax,manaspent,soul,town_id,posx,posy,posz,conditions,cap,stamina,balance,lookfamiliarstype,skill_fist,skill_fist_tries,skill_club,skill_club_tries,skill_sword,skill_sword_tries,skill_axe,skill_axe_tries,skill_dist,skill_dist_tries,skill_shielding,skill_shielding_tries,skill_fishing,skill_fishing_tries,manashield,max_manashield' -split ','
	$set = ($cols | ForEach-Object { "p.$_ = s.$_" }) -join ', '
	# (the learned spells: copies kept by a run before this runner copied them have none)
	$spells = (Invoke-Sql "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'wheel_suite_spells'") -ne '0'
	$spellsSql = if ($spells) { "; DELETE FROM player_spells WHERE player_id = $id; INSERT INTO player_spells SELECT * FROM wheel_suite_spells" } else { '' }
	Invoke-Sql "UPDATE players p JOIN wheel_suite_players s ON s.id = p.id SET $set WHERE p.id = $id; DELETE FROM player_items WHERE player_id = $id; INSERT INTO player_items SELECT * FROM wheel_suite_items; DELETE FROM player_storage WHERE player_id = $id; INSERT INTO player_storage SELECT * FROM wheel_suite_storage; DELETE FROM player_wheeldata WHERE player_id = $id; INSERT INTO player_wheeldata SELECT * FROM wheel_suite_wheeldata$spellsSql"
	$spellsCheck = if ($spells) { "(SELECT COUNT(*) FROM player_spells WHERE player_id = $id) - (SELECT COUNT(*) FROM wheel_suite_spells)" } else { "'not copied'" }
	$check = Invoke-Sql "SELECT (SELECT COUNT(*) FROM player_items WHERE player_id = $id) - (SELECT COUNT(*) FROM wheel_suite_items), (SELECT COUNT(*) FROM player_storage WHERE player_id = $id) - (SELECT COUNT(*) FROM wheel_suite_storage), (SELECT COUNT(*) FROM player_wheeldata WHERE player_id = $id) - (SELECT COUNT(*) FROM wheel_suite_wheeldata), $spellsCheck, (SELECT CAST(p.balance AS SIGNED) - CAST(s.balance AS SIGNED) FROM players p JOIN wheel_suite_players s ON s.id = p.id WHERE p.id = $id), (SELECT level FROM players WHERE id = $id)"
	Invoke-Sql 'DROP TABLE wheel_suite_players; DROP TABLE wheel_suite_items; DROP TABLE wheel_suite_storage; DROP TABLE wheel_suite_wheeldata; DROP TABLE IF EXISTS wheel_suite_spells'
	return "$name put back (item, storage, wheel slice and spell rows difference, bank difference and level: $check)"
}

# the test character and its account, the first time (the bot accounts' password: its hash is copied, never read)
if ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE email = '@wheel'") -eq '0') {
	Invoke-Sql "INSERT INTO accounts (name, email, password, type, premdays, lastday, creation, created, email_verified) SELECT 'wheeltester', '@wheel', password, type, premdays, lastday, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), email_verified FROM accounts WHERE email = '@bot10'"
	Write-Host 'made the account @wheel'
}
if ((Invoke-Sql "SELECT COUNT(*) FROM players WHERE name = '$name'") -eq '0') {
	Invoke-Sql "INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, conditions, cap, sex, created) SELECT '$name', 1, id, 8, 4, 185, 185, 4200, 106, 95, 78, 116, 131, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP() FROM accounts WHERE email = '@wheel'"
	Write-Host "made the character $name"
}
$id = Invoke-Sql "SELECT id FROM players WHERE name = '$name'"
if ($RestoreOnly) {
	if (-not (Test-Copies)) { Write-Host 'No copies of an earlier run: nothing to put back.'; exit 0 }
	Write-Host (Restore-Character $id)
	exit 0
}
if (Get-OurClient) { throw 'this test client is already running' }
# (a new copy would overwrite the one an interrupted run kept: the character's real rows would be lost)
if (Test-Copies) { throw 'copies of an earlier run are still kept (wheel_suite_*): run wheel-run.ps1 -RestoreOnly first' }
if (Test-Online) { throw "$name is online" }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\wheel-suite-$stamp"
New-Item -ItemType Directory -Force $out | Out-Null
$runStart = Get-Date

# 1. copies of the character's rows, put back at the end
Invoke-Sql "DROP TABLE IF EXISTS wheel_suite_players; CREATE TABLE wheel_suite_players AS SELECT * FROM players WHERE id = $id; DROP TABLE IF EXISTS wheel_suite_items; CREATE TABLE wheel_suite_items AS SELECT * FROM player_items WHERE player_id = $id; DROP TABLE IF EXISTS wheel_suite_storage; CREATE TABLE wheel_suite_storage AS SELECT * FROM player_storage WHERE player_id = $id; DROP TABLE IF EXISTS wheel_suite_wheeldata; CREATE TABLE wheel_suite_wheeldata AS SELECT * FROM player_wheeldata WHERE player_id = $id; DROP TABLE IF EXISTS wheel_suite_spells; CREATE TABLE wheel_suite_spells AS SELECT * FROM player_spells WHERE player_id = $id"
$temple = (Invoke-Sql 'SELECT posx, posy, posz FROM towns WHERE id = 8') -split "`t"
# a level 120 Elite Knight in the Thais temple (experience for level L: (50 (L-1)^3 - 150 (L-1)^2 + 400 (L-1)) / 3;
# a knight's health, mana and capacity: 185 / 90 / 470 at level 8, +15 / +5 / +25 a level)
Invoke-Sql "UPDATE players SET level = 120, experience = 27393800, vocation = 8, health = 1865, healthmax = 1865, mana = 650, manamax = 650, cap = 3270, town_id = 8, posx = $($temple[0]), posy = $($temple[1]), posz = $($temple[2]) WHERE id = $id"

# 2. the client: the suite's mod and the credentials (run only)
$mod = "$client\mods\lunaris_wheel_suite"
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\lunaris_wheel_suite.otmod", "$PSScriptRoot\wheel_suite.lua" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
[IO.File]::WriteAllText("$mod\creds.txt", "@wheel`n$botPassword`n$name`n", (New-Object Text.UTF8Encoding $false))
$botPassword = $null
if (Test-Path "$client\$logName") { [IO.File]::WriteAllText("$client\$logName", '') }

$restored = $false
$serverStarted = $false
$clientEnd = $null
try {
	# 3. the server side (GOD runs /test p4_wheel_suite); the client only once it started
	$mark = Get-LogMark
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Seconds', "$Seconds", 'p4_wheel_suite' `
		-RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	$serverStarted = Wait-TestStart 'p4_wheel_suite' $mark $helper
	if (-not $serverStarted) {
		throw "the server half did not start: no '[test p4_wheel_suite] START' in Canary's log within 90 s (a Canary started without test mode has no /test: run deploy\tests\run.ps1 -Restart once, then this again)"
	}
	# 4. the client (it logs in at 9 s and picks the character); a window saved maximized is restored, since the client's
	# Lua can resize a window but not restore one. The session marks first, as keys-run.ps1: this runner stops the client
	# by force, which leaves one, and the next start asked "did not close normally: send a report?" over the sign-in and
	# the windows the suite clicks (client chat 3, 2026-10-07; the suite checks it: start_no_report_question)
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	if (-not ('LtcWheelWindow' -as [type])) {
		Add-Type 'using System; using System.Runtime.InteropServices; public class LtcWheelWindow { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd); }'
	}
	for ($i = 0; $i -lt 40 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	if ($otc.MainWindowHandle -ne [IntPtr]::Zero) {
		Start-Sleep -Milliseconds 500
		[void][LtcWheelWindow]::ShowWindow($otc.MainWindowHandle, 9) # (SW_RESTORE)
	}
	$deadline = (Get-Date).AddSeconds($Seconds + 10)
	$clientEnd = "the client never reached its DONE within $($Seconds + 10) s"
	while ((Get-Date) -lt $deadline) {
		Start-Sleep 3
		if ((Test-Path "$client\$logName") -and (Select-String -Path "$client\$logName" -Pattern '\[WHEEL\] DONE' -Quiet)) { $clientEnd = $null; break }
		if ($otc.HasExited) { $clientEnd = "the client closed before its DONE (exit code $($otc.ExitCode))"; break }
	}
	Start-Sleep 2
} finally {
	try { [IO.File]::WriteAllText("$mod\creds.txt", '') } catch {}
	try { Get-OurClient | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
	# (a server half that never started: GOD logs out by itself after -Seconds, nothing to wait for)
	try { if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout ($Seconds + 60) -ErrorAction SilentlyContinue } } catch {}
	# 5. the character's rows back, once it is out of the game
	try {
		Write-Host (Restore-Character $id)
		$restored = $true
	} catch { Write-Host "$name NOT put back (copies kept in wheel_suite_*): $_" }
	try { Copy-Item "$client\$logName" "$out\client.log" -ErrorAction SilentlyContinue } catch {}
	try {
		$shots = "$env:APPDATA\lunarisot\$compact\$compact"
		Get-ChildItem $shots -Filter 'wheel_*.png' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $runStart } | Copy-Item -Destination $out
	} catch {}
	try { [IO.Directory]::Delete($mod, $true) } catch {}
}
Write-Host '--- client'
$clientLines = @(Get-Content "$out\client.log" -ErrorAction SilentlyContinue)
$clientLines | Select-String '\[WHEEL\]|LUA ERROR|\[error\]|\[wheel\]' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' } | ForEach-Object { $_.Line }
if ($clientEnd) { Write-Host "[WHEEL] FAIL client_alive: $clientEnd" }
# the presets round 5 left (ten, the first "Suite Preset") are in the settings file the client wrote in this run (the
# suite's own check, r5_preset_saved_to_disk, sees the window's save itself)
$settings = "$env:APPDATA\lunarisot\$compact\$compact\config.otml"
$fresh = (Test-Path $settings) -and (Get-Item $settings).LastWriteTime -gt $runStart
$limitSeen = @($clientLines | Select-String '\[WHEEL\] PASS r5_preset_limit').Count -gt 0
$kept = $fresh -and $limitSeen -and (Select-String -Path $settings -Pattern 'Suite Preset' -SimpleMatch -Quiet) -and (Select-String -Path $settings -Pattern 'Preset 10' -SimpleMatch -Quiet)
Write-Host ("[WHEEL] {0} r5_presets_on_disk: {1}" -f $(if ($kept) { 'PASS' } else { 'FAIL' }), $(if ($kept) { 'the ten presets are in the settings file, written in this run' } else { "not found in $settings (written in this run $fresh, r5_preset_limit passed $limitSeen)" }))
Write-Host '--- server'
$serverLines = @(Get-Content "$out\server.txt" -ErrorAction SilentlyContinue)
$serverLines | Select-String 'PASS|FAIL|DONE|error|not checked' | ForEach-Object { $_.Line }
Write-Host "Results in $out (character restored: $restored)"

# the verdict: the client's DONE with 0 failed and no other FAIL or step error, the server's DONE with 0 failed, the
# presets on disk, the character put back
$problems = @()
if (-not $serverStarted) { $problems += 'the server half never started' }
if ($clientEnd) { $problems += $clientEnd }
$clientDone = $clientLines | Select-String '\[WHEEL\] DONE \d+ passed, 0 failed' | Select-Object -Last 1
if (-not $clientDone) { $problems += 'no client DONE with 0 failed' }
$clientFails = @($clientLines | Select-String '\[WHEEL\] FAIL |\[WHEEL\] step at .*: error').Count
if ($clientFails -gt 0) { $problems += "$clientFails client FAIL or step error lines" }
$serverDone = $serverLines | Select-String '\[test p4_wheel_suite\] DONE \d+ passed, 0 failed' | Select-Object -Last 1
if (-not $serverDone) { $problems += 'no server DONE with 0 failed' }
if (-not $kept) { $problems += 'r5_presets_on_disk failed' }
if (-not $restored) { $problems += "$name not put back" }
if ($problems.Count -eq 0) {
	Write-Host ("VERDICT PASS: client {0}; server {1}" -f ($clientDone.Line -replace '^.*\[WHEEL\] ', ''), ($serverDone.Line -replace '^.*\] DONE', 'DONE'))
	exit 0
}
Write-Host ("VERDICT FAIL: " + ($problems -join '; '))
exit 1
