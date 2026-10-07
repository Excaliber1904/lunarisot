# The Lunaris Client Exaltation Forge suite (the forge chat): a test build of the Lunaris Client plays "Forge Tester"
# with the client timeline forge_suite.lua while deploy/tests/p4_forge_suite.lua does the server side. Results: the
# client's "[FORGE]" lines and the server's checks, in logs\forge-suite-<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\forge-run.ps1 [-Client deploy\out\forge\LunarisClient]
# "Forge Tester" is a test character of its own (account @forge, made here the first time, with the bot accounts'
# password). Its database rows (character, items, storages, forge history) are copied before and put back after it
# logged out. The credentials file the client reads exists only during the run (never printed).
# A crash of the client (the forge crash the owner hit: heap corruption, exit code 0xC0000374) ends the run early: the
# runner says so, with the client's last line and any new crash dump in %LOCALAPPDATA%\CrashDumps.
# "[FORGE] REALCLICK x y" in the client's log: the runner posts a real left click (button down, button up) to the
# client's window at those window coordinates, so a click also goes through the client's own input path.
# -RestoreOnly: a run that ended with "Forge Tester NOT put back" kept its copies (forge_suite_* tables); this puts them
# back once the character is out of the game (the runner refuses to start while such copies exist).
# -SetupOnly: only sets Forge Tester up at the forge (its rows copied, as for a run), e.g. for the phone test
# (deploy/ltc/feasibility/phone.ps1 -Do login -Account @forge -Character "Forge Tester"); -RestoreOnly puts it back after.
# The client starts once the server half has started (its START in Canary's log): a Canary started without test mode has
# no /test, and the run stops there (deploy\tests\run.ps1 -Restart once starts it with /test).
# -Seconds: how long the server side runs, counted from the start (the client enters the world about 15 s in).
param([string]$Client = '', [switch]$RestoreOnly, [switch]$SetupOnly, [int]$Seconds = 400)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\forge\LunarisClient" }
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client (deploy\ltc\build-ltc.ps1 -Out $R\deploy\out\forge -SettingsName lunarisclient-forge)" }
# a client built before our own game key never logs in: stop now, with its build line
. "$PSScriptRoot\client-key-check.ps1"
if (-not ($RestoreOnly -or $SetupOnly)) { Assert-ClientGameKey $client }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logName = "$compact.log"
$name = 'Forge Tester'

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Get-OurClient { Get-Process ([IO.Path]::GetFileNameWithoutExtension($exe)) -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } }
# the client's log while the client writes it (it keeps the file open)
function Read-ClientLog([string]$path) {
	$fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try {
		$reader = New-Object IO.StreamReader($fs)
		return $reader.ReadToEnd() -split "`r?`n"
	} finally { $fs.Dispose() }
}
function Test-Online { (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = '$name'") -ne '0' }
function Test-Copies { (Invoke-Sql "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'forge_suite_players'") -ne '0' }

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
	if (Test-Online) { throw "$name is still online (log it out, then forge-run.ps1 -RestoreOnly)" }
	$cols = 'level,vocation,health,healthmax,experience,maglevel,mana,manamax,manaspent,soul,town_id,posx,posy,posz,conditions,cap,stamina,balance,forge_dusts,forge_dust_level,prey_wildcard,task_points,skill_fist,skill_fist_tries,skill_club,skill_club_tries,skill_sword,skill_sword_tries,skill_axe,skill_axe_tries,skill_dist,skill_dist_tries,skill_shielding,skill_shielding_tries,skill_fishing,skill_fishing_tries' -split ','
	$set = ($cols | ForEach-Object { "p.$_ = s.$_" }) -join ', '
	Invoke-Sql "UPDATE players p JOIN forge_suite_players s ON s.id = p.id SET $set WHERE p.id = $id; DELETE FROM player_items WHERE player_id = $id; INSERT INTO player_items SELECT * FROM forge_suite_items; DELETE FROM player_storage WHERE player_id = $id; INSERT INTO player_storage SELECT * FROM forge_suite_storage; DELETE FROM forge_history WHERE player_id = $id; INSERT INTO forge_history SELECT * FROM forge_suite_history"
	$check = Invoke-Sql "SELECT (SELECT COUNT(*) FROM player_items WHERE player_id = $id) - (SELECT COUNT(*) FROM forge_suite_items), (SELECT COUNT(*) FROM player_storage WHERE player_id = $id) - (SELECT COUNT(*) FROM forge_suite_storage), (SELECT COUNT(*) FROM forge_history WHERE player_id = $id) - (SELECT COUNT(*) FROM forge_suite_history), (SELECT CONCAT(level, ' ', balance, ' ', forge_dusts, '/', forge_dust_level) FROM players WHERE id = $id)"
	Invoke-Sql 'DROP TABLE forge_suite_players; DROP TABLE forge_suite_items; DROP TABLE forge_suite_storage; DROP TABLE forge_suite_history'
	return "$name put back (item, storage and history rows difference; level, bank, dust: $check)"
}

# copies of the character's rows (put back by Restore-Character), then a level 300 Elite Knight in front of the
# Adventurers' Guild's forge (experience for level L: (50 (L-1)^3 - 150 (L-1)^2 + 400 (L-1)) / 3; a knight's health,
# mana and capacity: 185 / 90 / 470 at level 8, +15 / +5 / +25 a level) with 20 old forge history rows (round 4 pages
# through them: conversions a minute apart, a day ago)
function Set-UpCharacter([string]$id) {
	Invoke-Sql "DROP TABLE IF EXISTS forge_suite_players; CREATE TABLE forge_suite_players AS SELECT * FROM players WHERE id = $id; DROP TABLE IF EXISTS forge_suite_items; CREATE TABLE forge_suite_items AS SELECT * FROM player_items WHERE player_id = $id; DROP TABLE IF EXISTS forge_suite_storage; CREATE TABLE forge_suite_storage AS SELECT * FROM player_storage WHERE player_id = $id; DROP TABLE IF EXISTS forge_suite_history; CREATE TABLE forge_suite_history AS SELECT * FROM forge_history WHERE player_id = $id"
	Invoke-Sql "UPDATE players SET level = 300, experience = 441084800, vocation = 8, health = 4565, healthmax = 4565, mana = 1550, manamax = 1550, cap = 7770, town_id = 8, posx = 32208, posy = 32275, posz = 7 WHERE id = $id"
	$day = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 86400
	# (oldest first, as a player's rows are written: the server lists them in the order they were added)
	$rows = (20..1 | ForEach-Object { "($id, 2, 'Converted 60 dust to 3 slivers.', $(($day - $_ * 60) * 1000), 1)" }) -join ', '
	Invoke-Sql "INSERT INTO forge_history (player_id, action_type, description, done_at, is_success) VALUES $rows"
}

# the test character and its account, the first time (the bot accounts' password: its hash is copied, never read)
if ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE email = '@forge'") -eq '0') {
	Invoke-Sql "INSERT INTO accounts (name, email, password, type, premdays, lastday, creation, created, email_verified) SELECT 'forgetester', '@forge', password, type, premdays, lastday, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), email_verified FROM accounts WHERE email = '@bot10'"
	Write-Host 'made the account @forge'
}
if ((Invoke-Sql "SELECT COUNT(*) FROM players WHERE name = '$name'") -eq '0') {
	Invoke-Sql "INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, conditions, cap, sex, created) SELECT '$name', 1, id, 8, 4, 185, 185, 4200, 106, 95, 78, 116, 131, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP() FROM accounts WHERE email = '@forge'"
	Write-Host "made the character $name"
}
$id = Invoke-Sql "SELECT id FROM players WHERE name = '$name'"
if ($RestoreOnly) {
	if (-not (Test-Copies)) { Write-Host 'No copies of an earlier run: nothing to put back.'; exit 0 }
	Write-Host (Restore-Character $id)
	exit 0
}
if ($SetupOnly) {
	if (Test-Copies) { throw 'copies of an earlier run are still kept (forge_suite_*): run forge-run.ps1 -RestoreOnly first' }
	if (Test-Online) { throw "$name is online" }
	Set-UpCharacter $id
	Write-Host "$name is set up at the forge (rows copied): play it, then forge-run.ps1 -RestoreOnly once it is out of the game"
	exit 0
}
if (Get-OurClient) { throw 'this test client is already running' }
# (a new copy would overwrite the one an interrupted run kept: the character's real rows would be lost)
if (Test-Copies) { throw 'copies of an earlier run are still kept (forge_suite_*): run forge-run.ps1 -RestoreOnly first' }
if (Test-Online) { throw "$name is online" }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\forge-suite-$stamp"
New-Item -ItemType Directory -Force $out | Out-Null
$dumps = "$env:LOCALAPPDATA\CrashDumps"
$started = Get-Date

# 1. copies of the character's rows, put back at the end; the character set up at the forge
Set-UpCharacter $id

# 2. the client: the suite's mod and the credentials (run only)
$mod = "$client\mods\lunaris_forge_suite"
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\lunaris_forge_suite.otmod", "$PSScriptRoot\forge_suite.lua" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
[IO.File]::WriteAllText("$mod\creds.txt", "@forge`n$botPassword`n$name`n", (New-Object Text.UTF8Encoding $false))
$botPassword = $null
if (Test-Path "$client\$logName") { [IO.File]::WriteAllText("$client\$logName", '') }

if (-not ('LtcForgeWindow' -as [type])) {
	Add-Type 'using System; using System.Runtime.InteropServices; public class LtcForgeWindow { [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd); [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l); }'
}

$restored = $false
$serverStarted = $false
$crash = $null
$clicked = @{}
try {
	# 3. the server side (GOD runs /test p4_forge_suite); the client only once it started
	$mark = Get-LogMark
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Seconds', "$Seconds", 'p4_forge_suite' `
		-RedirectStandardOutput "$out\server.txt" -RedirectStandardError "$out\server.err.txt" -WindowStyle Hidden -PassThru
	$serverStarted = Wait-TestStart 'p4_forge_suite' $mark $helper
	if (-not $serverStarted) {
		throw "the server half did not start: no '[test p4_forge_suite] START' in Canary's log within 90 s (a Canary started without test mode has no /test: run deploy\tests\run.ps1 -Restart once, then this again)"
	}
	# 4. the client (it logs in at 9 s and picks the character); a window saved maximized is restored. The session marks
	# first, as keys-run.ps1: this runner stops the client by force, which leaves one, and the next start asked "did not
	# close normally: send a report?" over the sign-in and the window the suite clicks (client chat 3, 2026-10-07; the
	# suite checks it: start_no_report_question)
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 40 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	if ($otc.MainWindowHandle -ne [IntPtr]::Zero) {
		Start-Sleep -Milliseconds 500
		[void][LtcForgeWindow]::ShowWindow($otc.MainWindowHandle, 9) # (SW_RESTORE)
	}
	$deadline = (Get-Date).AddSeconds($Seconds + 10)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 400
		if (Test-Path "$client\$logName") {
			$lines = Read-ClientLog "$client\$logName"
			# real clicks the client asks for (each once)
			foreach ($m in ($lines | Select-String '\[FORGE\] REALCLICK (\d+) (\d+)')) {
				$key = $m.LineNumber
				if ($clicked.ContainsKey($key)) { continue }
				$clicked[$key] = $true
				$x = [int]$m.Matches[0].Groups[1].Value; $y = [int]$m.Matches[0].Groups[2].Value
				$otc.Refresh()
				$lp = [IntPtr](($y -shl 16) -bor ($x -band 0xFFFF))
				[void][LtcForgeWindow]::PostMessage($otc.MainWindowHandle, 0x0200, [IntPtr]0, $lp) # WM_MOUSEMOVE
				Start-Sleep -Milliseconds 120
				[void][LtcForgeWindow]::PostMessage($otc.MainWindowHandle, 0x0201, [IntPtr]1, $lp) # WM_LBUTTONDOWN (MK_LBUTTON)
				Start-Sleep -Milliseconds 120
				[void][LtcForgeWindow]::PostMessage($otc.MainWindowHandle, 0x0202, [IntPtr]0, $lp) # WM_LBUTTONUP
				Write-Host "posted a real left click at $x,$y"
			}
			if ($lines | Select-String '\[FORGE\] DONE' -Quiet) { break }
		}
		if ($otc.HasExited) { break }
	}
	Start-Sleep 2
	if ($otc.HasExited) {
		$code = $otc.ExitCode
		$newDumps = @(Get-ChildItem $dumps -Filter 'LunarisClient.exe.*.dmp' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $started })
		$doneSeen = (Test-Path "$client\$logName") -and (Select-String -Path "$client\$logName" -Pattern '\[FORGE\] DONE' -Quiet)
		if (-not $doneSeen) {
			$crash = "the client closed before the end: exit code $code (0x{0:X8})" -f $code
			if ($newDumps) { $crash += '; crash dump ' + ($newDumps.Name -join ', ') }
		}
	}
} finally {
	try { [IO.File]::WriteAllText("$mod\creds.txt", '') } catch {}
	try { Get-OurClient | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
	# (a server half that never started: GOD logs out by itself after -Seconds, nothing to wait for)
	try { if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout ($Seconds + 60) -ErrorAction SilentlyContinue } } catch {}
	# 5. the character's rows back, once it is out of the game
	try {
		Write-Host (Restore-Character $id)
		$restored = $true
	} catch { Write-Host "$name NOT put back (copies kept in forge_suite_*): $_" }
	try { Copy-Item "$client\$logName" "$out\client.log" -ErrorAction SilentlyContinue } catch {}
	try {
		$shots = "$env:APPDATA\lunarisot\$compact\$compact"
		Get-ChildItem $shots -Filter 'forge_*.png' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $started } | Copy-Item -Destination $out
	} catch {}
	try { [IO.Directory]::Delete($mod, $true) } catch {}
}
Write-Host '--- client'
Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Select-String '\[FORGE\]|LUA ERROR|\[error\]' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0|\] click ' } | ForEach-Object { $_.Line }
$lastClick = Get-Content "$out\client.log" -ErrorAction SilentlyContinue | Select-String '\[FORGE\] click ' | Select-Object -Last 1
if ($lastClick) { Write-Host "last click: $($lastClick.Line)" }
if ($crash) { Write-Host "[FORGE] FAIL client_alive: $crash" } else { Write-Host '[FORGE] PASS client_alive: the client ran to the end' }
Write-Host '--- server'
Get-Content "$out\server.txt" -ErrorAction SilentlyContinue | Select-String 'PASS|FAIL|DONE|error' | ForEach-Object { $_.Line }
Write-Host "Results in $out (character restored: $restored)"
