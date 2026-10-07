# Typing with REAL key presses on the Lunaris Client's login screen and character list (client chat, 2026-10-05; the
# owner could not type into the login fields: deploy/CLIENT-DEEP-DIVE.md part A). Every older client test signed in by
# script (it set the fields' text and called the login), so none could see that no key reached the new screens; this one
# never does. The test mod keys_test\ asks for each input with "[KEYS] DO <n> <action> <args>" in the client's log; this
# runner gives it to the client's window as Windows would, then writes <n> into the mod's ack.txt:
#   click X Y      a left click at window coordinates (mouse move, button down, button up)
#   dblclick X Y   two such clicks 0.1 s apart (a double-click)
#   posttype HEX   keys posted to the window's queue: Windows' own TranslateMessage in the client's loop makes the
#                  letters (keys with no Shift only)
#   type HEX       each letter with its real key, Shift held where the keyboard needs it (the client reads Shift and Ctrl
#                  from Windows' key state, so they are really held for its keyboard thread); a letter with no key on
#                  this keyboard (an accented one on a US keyboard) comes as Windows' character message alone, as after a
#                  dead key or Alt+0233
#   typesecret     the test account's password, typed the same way (it never shows in the log)
#   key NAME       tab, shift+tab, enter, escape, backspace, ctrl+a, ctrl+v, up, down
#   clip HEX       the text on the clipboard (the owner's clipboard text is put back at the end)
#   shot NAME      the window's picture into logs\keys-run\<time>\NAME.png
#   moving X Y W H how many different pictures that part of the window shows in a second (answered in ack.txt)
#   collected      the test account's VIP ends and its first character takes its daily reward (for the second login)
# The test account (id 120, '@keys', two characters) is made for the run with a new random password and removed at the
# end; nobody's real account or password is used. No game server test runs (no run.ps1); the client stops at the
# character list.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\keys-run.ps1 -Client deploy\out\keys\LunarisClient
#     [-Width 1280 -Height 800]   (the window's size: 1280 x 800 is the smallest layout step, 2560 x 1400 a large one)
param([Parameter(Mandatory = $true)][string]$Client, [int]$Width = 1280, [int]$Height = 800)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
$logFile = "$client\$compact.log"
$shots = "$R\logs\keys-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
$latin1 = [Text.Encoding]::GetEncoding(28591)

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Read-Log {
	if (-not (Test-Path $logFile)) { return @() }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return ((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
}
# the real key presses and clicks (shared with deep-run.ps1)
. "$PSScriptRoot\real-input.ps1"

# the test account: made for this run, removed at the end (id 120 is kept for it; never another account's)
$accountId = 120
$email = '@keys'
$names = @('Keys Tester', 'Keys Tester Two')
$taken = Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId AND email <> '$email'"
if ($taken -ne '0') { throw "account id $accountId belongs to another account: not touched" }
$takenNames = Invoke-Sql "SELECT COUNT(*) FROM players WHERE name IN ('$($names -join "','")') AND account_id <> $accountId"
if ($takenNames -ne '0') { throw "a character named '$($names -join "' or '")' belongs to another account" }
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
function Pick([string]$set, [int]$count) {
	$b = New-Object byte[] $count
	$rng.GetBytes($b)
	return -join ($b | ForEach-Object { $set[$_ % $set.Length] })
}
# letters, digits, signs that need Shift and the accented e, n and u (no key on a US keyboard: they come as Windows'
# character message), shuffled; the website allows any letters in a password and keeps the SHA-1 of their UTF-8
$accents = [string][char]0xE9 + [char]0xF1 + [char]0xFC
$parts = (Pick 'ABCDEFGHJKLMNPQRSTUVWXYZ' 3) + (Pick 'abcdefghijkmnopqrstuvwxyz' 4) + (Pick '23456789' 3) + (Pick '!#$%&*' 2) + $accents
$password = -join ($parts.ToCharArray() | Sort-Object { Get-Random })
$hash = (([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($password))) | ForEach-Object { $_.ToString('x2') }) -join ''
$runWord = (Pick 'abcdefghijkmnopqrstuvwxyz' 8)

$mod = "$client\mods\lunaris_keys_test"
$clipboard = $null
$otc = $null
try {
	# (10 days of VIP: the character list's "VIP - 10 Days Left"; no daily reward taken yet: a gift on each character)
	Invoke-Sql "DELETE FROM accounts WHERE id = $accountId; DELETE FROM account_sessions WHERE account_id = $accountId;
		INSERT INTO accounts (id, name, email, password, type, premdays, lastday, creation, created, email_verified, vip_until)
		VALUES ($accountId, 'keystester', '$email', '$hash', 1, 0, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 1, UNIX_TIMESTAMP() + 10 * 86400);
		INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, conditions, cap, sex, created) VALUES
		('$($names[0])', 1, $accountId, 20, 1, 185, 185, 98800, 106, 95, 78, 116, 130, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP()),
		('$($names[1])', 1, $accountId, 8, 2, 185, 185, 4200, 106, 95, 78, 116, 130, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP());" | Out-Null

	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\keys_test\*" $mod -Force
	$pwHex = (($latin1.GetBytes($password)) | ForEach-Object { $_.ToString('x2') }) -join ''
	[IO.File]::WriteAllText("$mod\creds.txt", "$email`n$pwHex`n$($names[0])`n$($names[1])`n$runWord`n", (New-Object Text.UTF8Encoding $false))
	$pwHex = $null
	try { $clipboard = Get-Clipboard -Raw -ErrorAction Stop } catch { $clipboard = $null }
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	# a clean start: the test build's own settings go (a device or e-mail an earlier run remembered changes the first screen)
	# (OTClient keeps them in %APPDATA%\lunarisot\<name>\<name>\; the device has its own file there since client chat 3,
	# lunaris-device.json, and a crash leaves its report in crashes\, whose question takes the keys too)
	foreach ($old in 'config.otml', 'lunaris-device.json') {
		Get-ChildItem (Join-Path $env:APPDATA "lunarisot\$compact") -Recurse -Filter $old -ErrorAction SilentlyContinue | Remove-Item -Force
	}
	Get-ChildItem (Join-Path $env:APPDATA "lunarisot\$compact") -Recurse -Directory -Filter crashes -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
	# (and the session marks, as deep-run.ps1: a runner that stopped this build by force, the forge and Helper suites' do,
	# left one, and the start asked "did not close normally: send a report?", which took the e-mail's keys; client chat 2,
	# 2026-10-07)
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	New-Item -ItemType Directory -Force $shots | Out-Null

	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 60 -and $otc.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $otc.Refresh() }
	$h = $otc.MainWindowHandle
	if ($h -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	Start-Sleep -Milliseconds 500
	# a -Width x -Height window (a first start opens maximized: back to a normal window first, 9 = SW_RESTORE)
	[void][LtcRealInput]::ShowWindow($h, 9)
	[void][LtcRealInput]::MoveWindow($h, $(if ($Width -gt 2000) { 0 } else { 40 }), $(if ($Height -gt 1200) { 0 } else { 40 }), $Width, $Height, $true)

	$done = @{}
	$deadline = (Get-Date).AddSeconds(300)
	while ((Get-Date) -lt $deadline -and -not $otc.HasExited) {
		Start-Sleep -Milliseconds 150
		$lines = Read-Log
		foreach ($m in ($lines | Select-String '\[KEYS\] DO (\d+) (\S+)(?: (.*))?$')) {
			$n = [int]$m.Matches[0].Groups[1].Value
			if ($done.ContainsKey($n)) { continue }
			$done[$n] = $true
			$action = $m.Matches[0].Groups[2].Value
			$arg = $m.Matches[0].Groups[3].Value.Trim()
			if ($action -ne 'collected') {
				# (every input but this run's own: real-input.ps1)
				$result = Invoke-RealInput $h $action $arg $password $shots
			} else {
				# the account's VIP ends and the first character takes its daily reward (storage 13412 = the last server save,
				# as the game sets it: the later of global storage 14110 and today's or yesterday's globalServerSaveTime)
				$save = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^globalServerSaveTime\s*=\s*"([^"]*)"').Groups[1].Value
				$hms = @(($save -split ':') | ForEach-Object { [int]$_ }) + @(0, 0, 0)
				$at = (Get-Date).Date.AddHours($hms[0]).AddMinutes($hms[1]).AddSeconds($hms[2])
				if ($at -gt (Get-Date)) { $at = $at.AddDays(-1) }
				$last = [DateTimeOffset]::new($at).ToUnixTimeSeconds()
				$stored = Invoke-Sql ('SELECT `value` FROM `global_storage` WHERE `key` = ''14110''')
				if ($stored -match '^\d+$' -and [int64]$stored -gt $last) { $last = [int64]$stored }
				Invoke-Sql ('INSERT INTO `player_storage` (`player_id`, `key`, `value`) SELECT `id`, 13412, ' + $last + ' FROM `players` WHERE `account_id` = ' + $accountId + ' AND `name` = ''' + $names[0] + ''' ON DUPLICATE KEY UPDATE `value` = ' + $last + '; UPDATE `accounts` SET `vip_until` = 0 WHERE `id` = ' + $accountId + ' AND `email` = ''' + $email + '''') | Out-Null
			}
			Write-Host "did $n $action$(if ($action -ne 'typesecret' -and $arg) { ' ' + $arg })$(if ($null -ne $result) { ' -> ' + $result })"
			[IO.File]::WriteAllText("$mod\ack.txt", "$n $result", (New-Object Text.UTF8Encoding $false))
			$result = $null
		}
		if ($lines | Select-String '\[KEYS\] DONE' -Quiet) { break }
	}
	[LtcRealInput]::Shot($h, "$shots\end.png")
} finally {
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
	if ($null -ne $clipboard) { try { Set-Clipboard -Value $clipboard } catch {} }
	$password = $null
	# never under a character still in the game: the server would save it into rows that are gone (it drops a character
	# whose client closed within about 3 minutes)
	$online = '0'
	for ($t = 0; $t -lt 60; $t++) {
		$online = Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.account_id = $accountId"
		if ($online -eq '0') { break }
		if ($t -eq 0) { Write-Host 'a test character is still in the game: waiting for the server to drop it (up to 5 minutes)' }
		Start-Sleep -Seconds 5
	}
	if ($online -ne '0') {
		Write-Host "FAIL a test character stayed in the game: the test account $accountId is left in place (remove it once the character is out)"; $failed++
	} else {
		try { Invoke-Sql "DELETE FROM accounts WHERE id = $accountId AND email = '$email'; DELETE FROM account_sessions WHERE account_id = $accountId;" | Out-Null } catch { Write-Host "FAIL the test account was not removed: $_"; $failed++ }
	}
}

$logLines = Read-Log
$lines = @($logLines | Where-Object { $_ -match '\[KEYS\] (PASS|FAIL|DONE|NOTE)' } | ForEach-Object { $_ -replace '^.*\[KEYS\] ', '' })
$lines | ForEach-Object { Write-Host $_ }
Check (@($lines | Where-Object { $_ -match '^DONE \d+ passed, 0 failed' }).Count -eq 1) 'the client test finished with no failure'
Check ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId") -eq '0') 'the test account is gone again'
$errors = @($logLines | Where-Object { ($_ -match '\[error\]|LUA ERROR|ERROR:') -and $_ -notmatch 'Invalid thing type client id 0' })
Check ($errors.Count -eq 0) "no client errors in its log ($($errors.Count))"
$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
Write-Host "pictures: $shots"
if ($failed) { Write-Host "keys-run: $failed failed"; exit 1 }
Write-Host 'keys-run: all passed'
