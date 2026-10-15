# The Lunaris Client Helper 2 suite (D43, D46, D47): a test build of the Lunaris Client plays "Bot Tester 9" with the
# client timeline helper_suite.lua while deploy/tests/p4_helper_suite.lua does the server side (Bot Tester 1 joins for
# the cases with another player). About 9 minutes. Results: the client's "[HELPER]" lines and the server's checks, in
# logs\helper-suite-<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\helper-run.ps1 [-Client deploy\out\helper2\LunarisClient]
# Bot Tester 9 becomes a level 100 Elite Knight for the run; its database rows (character, items, storages) are copied
# before and put back after it logged out, so skills, magic level, bestiary and supplies are as before. The credentials
# file the client reads exists only during the run (never printed).
# -RestoreOnly: a run that ended with "Bot Tester 9 NOT put back" kept its copies (helper_suite_* tables); this puts
# them back once the character is out of the game (the runner refuses to start while such copies exist).
# The client starts once the server half has started (its START in Canary's log): a Canary started without test mode has
# no /test, and the run stops there (deploy\tests\run.ps1 -Restart once starts it with /test).
# Before it signs in, the suite checks the spell names (B1) on the login screen's preview window, at 1280 x 800 and
# 1020 x 644: the client's window is restored from maximized at its start (its Lua can resize a window, not restore one).
# -Offline: only that part, with no server, no database and no character (about a minute; exit code 1 on a failure).
param([string]$Client = '', [switch]$RestoreOnly, [switch]$Offline)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\helper2\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 -Out $R\deploy\out\helper2 -SettingsName lunarisclient-helper2)" }
# a client built before our own game key never logs in: stop now, with its build line
. "$PSScriptRoot\client-key-check.ps1"
if (-not $RestoreOnly) { Assert-ClientGameKey $client }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logName = "$compact.log"

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Get-OurClient { Get-Process ([IO.Path]::GetFileNameWithoutExtension($exe)) -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } }
function Test-Online([string]$name) { (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = '$name'") -ne '0' }
function Test-Copies { (Invoke-Sql "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'helper_suite_players'") -ne '0' }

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
	for ($i = 0; $i -lt 60 -and (Test-Online 'Bot Tester 9'); $i++) { Start-Sleep 2 }
	if (Test-Online 'Bot Tester 9') { throw 'Bot Tester 9 is still online (log it out, e.g. run.ps1 bots_logout, then helper-run.ps1 -RestoreOnly)' }
	$cols = 'level,vocation,health,healthmax,experience,maglevel,mana,manamax,manaspent,soul,town_id,posx,posy,posz,conditions,cap,stamina,skill_fist,skill_fist_tries,skill_club,skill_club_tries,skill_sword,skill_sword_tries,skill_axe,skill_axe_tries,skill_dist,skill_dist_tries,skill_shielding,skill_shielding_tries,skill_fishing,skill_fishing_tries,manashield,max_manashield,offlinetraining_time,offlinetraining_skill' -split ','
	$set = ($cols | ForEach-Object { "p.$_ = s.$_" }) -join ', '
	Invoke-Sql "UPDATE players p JOIN helper_suite_players s ON s.id = p.id SET $set WHERE p.id = $id; DELETE FROM player_items WHERE player_id = $id; INSERT INTO player_items SELECT * FROM helper_suite_items; DELETE FROM player_storage WHERE player_id = $id; INSERT INTO player_storage SELECT * FROM helper_suite_storage"
	$check = Invoke-Sql "SELECT (SELECT COUNT(*) FROM player_items WHERE player_id = $id) - (SELECT COUNT(*) FROM helper_suite_items), (SELECT COUNT(*) FROM player_storage WHERE player_id = $id) - (SELECT COUNT(*) FROM helper_suite_storage), (SELECT level FROM players WHERE id = $id)"
	Invoke-Sql 'DROP TABLE helper_suite_players; DROP TABLE helper_suite_items; DROP TABLE helper_suite_storage'
	return "Bot Tester 9 put back (item rows, storage rows difference and level: $check)"
}

# the client's window back from maximized, once it shows
function Restore-ClientWindow($process) {
	if (-not ('LtcHelperWindow' -as [type])) {
		Add-Type 'using System; using System.Runtime.InteropServices; public class LtcHelperWindow { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd); }'
	}
	for ($i = 0; $i -lt 40 -and $process.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $process.Refresh() }
	if ($process.MainWindowHandle -ne [IntPtr]::Zero) {
		Start-Sleep -Milliseconds 500
		[void][LtcHelperWindow]::ShowWindow($process.MainWindowHandle, 9) # (SW_RESTORE)
	}
}

if ($Offline) {
	if (Get-OurClient) { throw 'this test client is already running' }
	$out = "$R\logs\helper-suite-offline-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
	New-Item -ItemType Directory -Force $out | Out-Null
	$mod = "$client\mods\lunaris_helper_suite"
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\lunaris_helper_suite.otmod", "$PSScriptRoot\helper_suite.lua" $mod -Force
	[IO.File]::WriteAllText("$mod\creds.txt", "offline`n", (New-Object Text.UTF8Encoding $false))
	if (Test-Path "$client\$logName") { [IO.File]::WriteAllText("$client\$logName", '') }
	$doneLine = $null
	try {
		Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
		$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
		Restore-ClientWindow $otc
		$deadline = (Get-Date).AddSeconds(180)
		while ((Get-Date) -lt $deadline -and -not $otc.HasExited) {
			Start-Sleep 2
			if (Test-Path "$client\$logName") { $doneLine = Select-String -Path "$client\$logName" -Pattern '\[HELPER\] DONE' | Select-Object -Last 1 }
			if ($doneLine) { break }
		}
	} finally {
		try { Get-OurClient | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
		Start-Sleep 1
		try { Copy-Item "$client\$logName" "$out\client.log" -ErrorAction SilentlyContinue } catch {}
		try {
			$shots = "$env:APPDATA\lunarisot\$compact\$compact"
			Get-ChildItem $shots -Filter 'helper_window_names_*.png' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-5) } | Copy-Item -Destination $out
		} catch {}
		try { [IO.Directory]::Delete($mod, $true) } catch {}
	}
	$lines = @(Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Select-String '\[HELPER\]|LUA ERROR|\[error\]' | ForEach-Object { $_.Line })
	$lines | ForEach-Object { Write-Host $_ }
	$fails = @($lines | Where-Object { $_ -match '\[HELPER\] FAIL |LUA ERROR' }).Count
	Write-Host "Results in $out"
	if (-not $doneLine -or $fails -gt 0) { Write-Host "helper-run -Offline: FAILED ($fails failed$(if (-not $doneLine) { ', no DONE' }))"; exit 1 }
	Write-Host 'helper-run -Offline: all passed'
	exit 0
}

$id = Invoke-Sql "SELECT id FROM players WHERE name = 'Bot Tester 9'"
if ($RestoreOnly) {
	if (-not (Test-Copies)) { Write-Host 'No copies of an earlier run: nothing to put back.'; exit 0 }
	Write-Host (Restore-Character $id)
	exit 0
}
if (Get-OurClient) { throw 'this test client is already running' }
# (a new copy would overwrite the one an interrupted run kept: the character's real rows would be lost)
if (Test-Copies) { throw 'copies of an earlier run are still kept (helper_suite_*): run helper-run.ps1 -RestoreOnly first' }
if (Test-Online 'Bot Tester 9') { throw 'Bot Tester 9 is online' }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\helper-suite-$stamp"
New-Item -ItemType Directory -Force $out | Out-Null

# 1. copies of the character's rows, put back at the end
Invoke-Sql "DROP TABLE IF EXISTS helper_suite_players; CREATE TABLE helper_suite_players AS SELECT * FROM players WHERE id = $id; DROP TABLE IF EXISTS helper_suite_items; CREATE TABLE helper_suite_items AS SELECT * FROM player_items WHERE player_id = $id; DROP TABLE IF EXISTS helper_suite_storage; CREATE TABLE helper_suite_storage AS SELECT * FROM player_storage WHERE player_id = $id"
$temple = (Invoke-Sql 'SELECT posx, posy, posz FROM towns WHERE id = 8') -split "`t"
# a level 100 Elite Knight in the Thais temple (experience for level L: (50 (L-1)^3 - 150 (L-1)^2 + 400 (L-1)) / 3)
Invoke-Sql "UPDATE players SET level = 100, experience = 15694800, vocation = 8, health = 1565, healthmax = 1565, mana = 550, manamax = 550, cap = 2770, town_id = 8, posx = $($temple[0]), posy = $($temple[1]), posz = $($temple[2]) WHERE id = $id"

# 2. the client: the suite's mod and the credentials (run only)
$mod = "$client\mods\lunaris_helper_suite"
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\lunaris_helper_suite.otmod", "$PSScriptRoot\helper_suite.lua" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
[IO.File]::WriteAllText("$mod\creds.txt", "@bot9`n$botPassword`nBot Tester 9`n", (New-Object Text.UTF8Encoding $false))
if (Test-Path "$client\$logName") { [IO.File]::WriteAllText("$client\$logName", '') }

$restored = $false
$serverStarted = $false
try {
	# 3. the server side (GOD runs /test p4_helper_suite; Bot Tester 1 joins); the client only once it started
	$mark = Get-LogMark
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1", '-Bots', '1', '-Seconds', '500', 'p4_helper_suite' `
		-RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	$serverStarted = Wait-TestStart 'p4_helper_suite' $mark $helper
	if (-not $serverStarted) {
		throw "the server half did not start: no '[test p4_helper_suite] START' in Canary's log within 90 s (a Canary started without test mode has no /test: run deploy\tests\run.ps1 -Restart once, then this again)"
	}
	# 4. the client (it logs in at 9 s and picks the character). The session marks first, as keys-run.ps1: this runner
	# stops the client by force, which leaves one, and the next start asked "did not close normally: send a report?" over
	# the sign-in and the windows the suite clicks (client chat 3, 2026-10-07; the suite checks it:
	# start_no_report_question)
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	Restore-ClientWindow $otc
	$deadline = (Get-Date).AddSeconds(520)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep 5
		if ((Test-Path "$client\$logName") -and (Select-String -Path "$client\$logName" -Pattern '\[HELPER\] DONE' -Quiet)) { break }
		if ($otc.HasExited) { break }
	}
	Start-Sleep 2
} finally {
	try { [IO.File]::WriteAllText("$mod\creds.txt", '') } catch {}
	try { Get-OurClient | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
	# (a server half that never started: GOD logs out by itself, nothing to wait for)
	try { if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout 360 -ErrorAction SilentlyContinue } } catch {}
	# 5. the character's rows back, once it is out of the game
	try {
		Write-Host (Restore-Character $id)
		$restored = $true
	} catch { Write-Host "Bot Tester 9 NOT put back (copies kept in helper_suite_*): $_" }
	try { Copy-Item "$client\$logName" "$out\client.log" -ErrorAction SilentlyContinue } catch {}
	try {
		$shots = "$env:APPDATA\lunarisot\$compact\$compact"
		Get-ChildItem $shots -Filter 'helper_*.png' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-15) } | Copy-Item -Destination $out
	} catch {}
	try { [IO.Directory]::Delete($mod, $true) } catch {}
}
Write-Host '--- client'
Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Select-String '\[HELPER\]|LUA ERROR|\[error\]' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' } | ForEach-Object { $_.Line }
Write-Host '--- server'
Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Select-String 'PASS|FAIL|DONE|error' | ForEach-Object { $_.Line }
Write-Host "Results in $out (character restored: $restored)"
