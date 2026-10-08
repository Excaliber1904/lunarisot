# The release client on the release server (the release build chat, 2026-10-07; the owner's D101;
# deploy/RELEASE-BUILD-CHAT-PROMPT.md part D). Needs the release server running (deploy\tests\release-server-run.ps1
# -Start). Builds a release Lunaris Client into deploy\out\release-chat\ltc from a boss-sprites release folder
# (deploy\build-ltc.ps1 with the release list's check before its zip, the release's minimap areas, this PC's game key,
# the test channel, its own settings name lunarisclient-release), then logs in twice with a throwaway account in the
# release server's database (a random password, never printed; two level-250 knights):
#   "Release Trader" in the Thais depot booth: the Market (a search per Phase Regalia set: nothing) and the Cyclopedia's
#     item list (none of our ids), then logs out;
#   "Release Hunter" on a protection-zone square of the Hall of Phases: opens the room's door (-HallDoor), walks into the
#     Hall, fights the nearest creature (its health must drop; no held creature in sight), walks back and logs out.
# The account is this runner's own (id 900, e-mail @relhunter, only in the release server's scratch database): an earlier
# run's copy is removed first, and this run's after it.
# The probe mod deploy\ltc\feasibility\relprobe is copied into the client for the runs and removed after; every check is
# the probe's ([relprobe] PASS/FAIL), and the client's log must hold no [error] (the login's Market price list read
# without errors).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\release-client-run.ps1 [-ReleaseFiles <a boss-sprites release
#     folder>] [-Rebuild] [-Minutes 4]
param([string]$ReleaseFiles = '', [switch]$Rebuild, [int]$Minutes = 4, [string]$HallGoal = '33040,33048,11', [string]$HallHome = '33012,33050,11',
	[string]$HallDoor = '33026,33053,11')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $ReleaseFiles) { $ReleaseFiles = "$R\deploy\out\release-chat\files" }
$ReleaseFiles = (Resolve-Path $ReleaseFiles).Path
$S = "$R\deploy\out\release-chat\server"
$out = "$R\deploy\out\release-chat\ltc"
$client = "$out\LunarisClient"
$exe = "$client\LunarisClient.exe"
$mod = "$client\mods\relprobe"
$compact = 'lunarisclient-release'
$DB = 'lunaris_test_release'
$php = "$R\tools\php\php.exe"
$list = "$R\deploy\release\release-list.json"
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Invoke-Sql([string]$query) {
	$env:MYSQL_PWD = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	try { $res = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $DB --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	return $res
}
if (-not (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$S\canary.exe" })) { throw 'the release server does not run: deploy\tests\release-server-run.ps1 -Start' }

# ---- the release Lunaris Client ----
if ($Rebuild -or -not (Test-Path $exe)) {
	Write-Host 'Building the release Lunaris Client (test channel, its own settings name)...'
	$hidden = "$R\deploy\out\release-chat\hidden-areas-release.tsv"
	& $php "$R\deploy\release\release-datapack.php" minimap --list $list --tsv "$R\deploy\ltc\minimap\hidden-areas.tsv" --out $hidden
	if ($LASTEXITCODE -ne 0) { throw 'the release''s minimap areas failed' }
	$log = "$R\deploy\out\release-chat\ltc-build.log"
	$p = Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\ltc\build-ltc.ps1`"", '-Out', "`"$out`"", '-ClientDir', "`"$ReleaseFiles\client`"",
		'-LoginUrl', 'http://127.0.0.1:8388/login', '-WebsiteUrl', 'http://localhost:8080', '-SettingsName', $compact, '-GameKeyFile', "`"$R\server\key.pub.txt`"", '-Exe', 'C:\ltcb\bin\otclient_gl_x64.exe',
		'-HiddenAreas', "`"$hidden`"", '-ReleaseList', "`"$list`"", '-ReleaseServer', "`"$ReleaseFiles\server\appearances.dat`"") -RedirectStandardOutput $log -RedirectStandardError "$log.err" -NoNewWindow -PassThru
	$null = $p.Handle
	$p.WaitForExit()
	Get-Content $log | Where-Object { $_ -match 'release-check|minimap:|assets:|exe:' } | ForEach-Object { "  $_" }
	Check ($p.ExitCode -eq 0) "the release Lunaris Client builds, its release check passed ($log)"
	if ($p.ExitCode -ne 0) { Get-Content "$log.err" | Select-Object -First 10; exit 1 }
}
$initLua = [IO.File]::ReadAllText("$client\init.lua")
if ([regex]::Match($initLua, 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value -ne $compact) { throw "not my release client ($client)" }
$logFile = "$client\$compact.log"
function Read-Log {
	if (-not (Test-Path $logFile)) { return @() }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return ((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
}

# ---- the throwaway account and its two knights (level 250, 257,325,000 experience; not a first login) ----
$accountId = 900
$email = '@relhunter'
function Remove-Throwaway {
	# only this runner's own account (both its id and its e-mail), and only while none of its characters is online
	if ((Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.account_id = $accountId") -ne '0') { throw "a character of account $accountId is online: not removed" }
	Invoke-Sql "DELETE FROM players WHERE account_id = $accountId AND EXISTS (SELECT 1 FROM accounts WHERE id = $accountId AND email = '$email');
		DELETE FROM accounts WHERE id = $accountId AND email = '$email';" | Out-Null
}
if ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE (id = $accountId) <> (email = '$email') AND (id = $accountId OR email = '$email')") -ne '0') { throw "account $accountId or $email is not this runner's: not touched" }
Remove-Throwaway
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 20
$rng.GetBytes($bytes)
$set = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
$password = -join ($bytes | ForEach-Object { $set[$_ % $set.Length] })
$hash = (([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($password))) | ForEach-Object { $_.ToString('x2') }) -join ''
$home_ = $HallHome.Split(',')
Invoke-Sql "INSERT INTO accounts (id, name, email, password, type, premdays, lastday, creation, created, email_verified, vip_until)
	VALUES ($accountId, 'relhunter', '$email', '$hash', 1, 0, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 1, 0);
	INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, posx, posy, posz, conditions, cap, sex, skill_sword, skill_shielding, created, lastlogin)
	VALUES ('Release Trader', 1, $accountId, 250, 4, 3815, 3815, 257325000, 106, 95, 78, 116, 131, 1300, 1300, 8, 32352, 32226, 7, '', 6520, 1, 110, 105, UNIX_TIMESTAMP(), UNIX_TIMESTAMP() - 86400),
	('Release Hunter', 1, $accountId, 250, 4, 3815, 3815, 257325000, 106, 95, 78, 116, 131, 1300, 1300, 8, $($home_[0]), $($home_[1]), $($home_[2]), '', 6520, 1, 110, 105, UNIX_TIMESTAMP(), UNIX_TIMESTAMP() - 86400);" | Out-Null
foreach ($name in 'Release Trader', 'Release Hunter') {
	$pid_ = Invoke-Sql "SELECT id FROM players WHERE name = '$name' AND account_id = $accountId"
	# a magic sword (left hand), crown helmet, armor and legs, a great shield (right hand), and a backpack with 100 supreme
	# health potions (the probe drinks them in the Hall: its creatures come in packs)
	Invoke-Sql "INSERT INTO player_items (player_id, pid, sid, itemtype, count, attributes) VALUES ($pid_, 6, 101, 3288, 1, ''), ($pid_, 1, 102, 3385, 1, ''), ($pid_, 4, 103, 3381, 1, ''), ($pid_, 7, 104, 3382, 1, ''), ($pid_, 5, 105, 3422, 1, ''),
		($pid_, 3, 106, 2854, 1, ''), ($pid_, 106, 107, 23375, 100, '');" | Out-Null
}
Write-Host "made the throwaway account $accountId with Release Trader (Thais depot) and Release Hunter ($HallHome)"

# ---- the two runs ----
function Invoke-Probe([string]$character, [string]$mode, [string]$goal, [string]$door) {
	$charId = Invoke-Sql "SELECT id FROM players WHERE name = '$character' AND account_id = $accountId"
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$R\deploy\ltc\feasibility\relprobe\*" $mod -Force
	[IO.File]::WriteAllText("$mod\creds.txt", ("$email`n$password`n$character`n$mode`n$goal`n$door`n"), (New-Object Text.UTF8Encoding $false))
	$p = $null
	$lines = @()
	try {
		# (a session mark a killed run left would ask "did not close normally" at the start: cleared, as every runner does)
		$sessions = "$client\.lunaris-update\sessions.lua"
		if (Test-Path $sessions) { [IO.File]::Delete($sessions) }
		$p = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
		$deadline = (Get-Date).AddMinutes($Minutes)
		while ((Get-Date) -lt $deadline -and -not $p.HasExited) {
			Start-Sleep -Seconds 2
			if ((Read-Log) -match '\[relprobe\] DONE') { break }
		}
		for ($t = 0; $t -lt 40 -and (Invoke-Sql "SELECT COUNT(*) FROM players_online WHERE player_id = $charId") -ne '0'; $t += 2) { Start-Sleep -Seconds 2 }
		$offline = (Invoke-Sql "SELECT COUNT(*) FROM players_online WHERE player_id = $charId") -eq '0'
		$lines = @(Read-Log)
		Start-Sleep -Seconds 1
	} finally {
		if (Test-Path "$mod\creds.txt") { [IO.File]::Delete("$mod\creds.txt") }
		if ($p -and -not $p.HasExited) {
			[void]$p.CloseMainWindow()
			if (-not $p.WaitForExit(10000)) { Stop-Process -Id $p.Id -Force }
		}
		if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	}
	$probe = @($lines | Where-Object { $_ -match '\[relprobe\]' } | ForEach-Object { $_ -replace '^.*\[relprobe\] ', '' })
	$probe | ForEach-Object { Write-Host "  $character | $_" }
	$done = [string]($probe | Where-Object { $_ -match '^DONE \d+ passed, \d+ failed' } | Select-Object -First 1)
	$m = [regex]::Match($done, '^DONE (\d+) passed, (\d+) failed')
	Check ($m.Success -and [int]$m.Groups[1].Value -gt 0 -and $m.Groups[2].Value -eq '0') "$character ($mode): the probe's checks all pass ($done)"
	Check $offline "$character logged out (no longer online)"
	$errors = @($lines | Where-Object { $_ -match '\[error\]' })
	Check ($errors.Count -eq 0) "$character's run: no [error] in the client's log ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "    $_" }
}
try {
	Invoke-Probe 'Release Trader' 'market' '' ''
	Invoke-Probe 'Release Hunter' 'hall' $HallGoal $HallDoor
} finally {
	$password = $null
	Remove-Throwaway
	Check ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId") -eq '0') "the throwaway account $accountId is removed"
}
$shots = "$env:APPDATA\lunarisot\$compact\$compact"
Get-ChildItem $shots -Filter 'rel_*.png' -ErrorAction SilentlyContinue | Copy-Item -Destination "$R\deploy\out\release-chat\" -Force
Write-Host ("pictures: " + ((Get-ChildItem "$R\deploy\out\release-chat" -Filter 'rel_*.png' | ForEach-Object { $_.Name }) -join ', '))
if ($failed) { Write-Host "release-client-run: $failed failed"; exit 1 }
Write-Host 'release-client-run: all passed'
