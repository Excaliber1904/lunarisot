# Two Lunaris Client windows on one computer sharing one Remember Me device (client chat 3, 2026-10-07;
# deploy/CLIENT-BETA-CHAT-PROMPT.md part B; Astra 04's item (16); the mod twowin_test\). Two or three processes of one
# test build share its settings folder, as a player's windows do. The steps:
#   1. the bug: A signs in with the password and Remember Me; B starts and waits; A signs in by token twice; then B by
#      token: no copy alarm, both on the character list, the device's newest token on disk (the build before part B: B
#      sent the token it read at its start, and the login server ended the device and every game session of the account);
#   2. the race: A and B sign in by token at the same moment: both get in (one waits for the other's turn); a third sign-in
#      by token then works;
#   3. the exit save: A closes, then B closes last; C starts and signs in by token (the build before: B's exit wrote its
#      older token back); the device survived the restart;
#   4. a token whose answer never came is never sent again: a crash between the answer and the write (A's process ends
#      when its answer comes; B signs in at once, as Windows let go of the crashed window's turn); then an answer that was
#      lost: the next sign-in asks for the password and ends the device with a forget, no copy alarm (the account's game
#      sessions stay). A sign-in that never left this computer, or the login server's code 30 (before it looks at a
#      token), keeps the token usable;
#   5. Forget: B forgets; A then asks for the password and sends no token; its box and hint follow;
#   6. the file: an older build's device in config.otml moves into the file once and leaves it; with both, the file wins;
#      a damaged file, and one sealed for another Windows account, are dropped calmly (the box off, no Lua error); a file
#      another program holds open: the sign-in says busy, and nothing in the file is lost (another address's device
#      stays); --user-dir=<folder> keeps the file inside that folder;
#   7. a window that never showed the device (its box unticked since its start) signs in without Remember Me: the device
#      another window remembered meanwhile stays;
#   8. a sign-in whose answer never comes gives the turn up after 90 s, and the next window then never sends its token;
#   9. a window's first sign-in, cancelled while its answer is held, then a new one at once: the held answer (a code 30)
#      does not end the new one;
#  10. an older boot step without the lock functions (an update it finished at that start): sign-ins still end their turn;
#  11. a window that never showed the device (its box unticked since its start) signs in with an empty password after
#      another window remembered it (Astra 04's A-13): its box follows the file and it keeps the new token, so the other
#      window's sign-in by token, more than 2 minutes later, is no copy (the build before kept the token it had sent,
#      already replaced, and that sign-in ended the device and every game session of the account); about 2.5 minutes;
#  12. a box unticked in this window while another program held the file (the forget could neither read nor write it):
#      the window asks for the password and sends no token (the build before signed in by the device's token anyway);
#  13. a device file another program holds for reading only, as a virus scanner can (Astra 04's A-14): a token whose answer
#      never came is forgotten once, once its removal is on disk, never twice (the build before forgot it at each try, and
#      the second, the device ended, was a copy that ended every game session of the account); a password sign-in with
#      Remember Me that can't write its new device ends that device at once and keeps the other token for later;
#  14. a sign-in by token whose answer is held back after it reached the login server (A-14's review): Forget This Device
#      in another window within 90 s leaves the device to that answer, which ends it with one forget; a box unticked while
#      the file can't be written and such a sign-in is on its way is refused for now, and says so (the build before lost
#      that forget); past 90 s, another window's sign-in forgets the token, and the late answer sends no second forget (the
#      build before did: the device ended, it was a copy that ended every game session of the account); about 2 minutes.
# The test account (id 122, '@twowin', one character) is made for the run with a new random password and removed at the
# end; nobody's real account is used. Sign-ins go through the build's own login address (8088 by default; a test copy's
# for a build made with -LoginUrl), never restarted here. No game server.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\twowin-run.ps1 -Client <test build folder>
#     [-Only 1,2,...]   (the steps to run; default all; the build before part B fails step 1 and stops there)
param([Parameter(Mandatory = $true)][string]$Client, [string]$Only = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if (-not $compact -or $compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
$steps = @(if ($Only) { ($Only -split ',') | ForEach-Object { [int]$_ } } else { 1..14 })
$settings = Join-Path $env:APPDATA "lunarisot\$compact\$compact"
$deviceFile = "$settings\lunaris-device.json"
# the build's own login address (init.lua's status: 8088 for a default build, a test copy's for one built with -LoginUrl;
# Astra 04 round 2's tracker item (7): the runner signed in through 8088 only)
$loginUrl = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), '(?m)^\s*status = "(http[^"]+)"').Groups[1].Value
if (-not $loginUrl) { throw "no login address in $client\init.lua" }
$mod = "$client\mods\lunaris_twowin_test"
$shots = "$R\logs\twowin-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $shots | Out-Null
$runStart = Get-Date

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	return $out
}
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

# the test account: made for this run, removed at the end (id 122 is kept for it; never another account's)
$accountId = 122
$email = '@twowin'
$character = 'Twowin Tester'
if ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId AND email <> '$email'") -ne '0') { throw "account id $accountId belongs to another account: not touched" }
if ((Invoke-Sql "SELECT COUNT(*) FROM players WHERE name = '$character' AND account_id <> $accountId") -ne '0') { throw "the name $character belongs to another account" }
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
function Pick([string]$set, [int]$count) {
	$b = New-Object byte[] $count
	$rng.GetBytes($b)
	return -join ($b | ForEach-Object { $set[$_ % $set.Length] })
}
$password = (Pick 'ABCDEFGHJKLMNPQRSTUVWXYZ' 4) + (Pick 'abcdefghijkmnopqrstuvwxyz' 6) + (Pick '23456789' 4)
$hash = (([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($password))) | ForEach-Object { $_.ToString('x2') }) -join ''

# the device as the login server has it, and as this computer keeps it (unsealed with this Windows user's key, the
# client's own entropy: c4-dpapi.diff)
Add-Type -AssemblyName System.Security
# (the devices still working: since D94 a forgotten or ended device keeps its row a day as a hidden mark, with its expiry
# in the past; Astra 04 round 2)
function Get-ServerDevices { @(Invoke-Sql "SELECT id FROM lunaris_login_tokens WHERE account_id = $accountId AND expires >= UNIX_TIMESTAMP()" | Where-Object { $_ }) }
function Get-Sessions { [int](Invoke-Sql "SELECT COUNT(*) FROM account_sessions WHERE account_id = $accountId") }
function Unseal([string]$sealed) {
	if (-not $sealed -or -not $sealed.StartsWith('dpapi:')) { return '' }
	try {
		$plain = [Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($sealed.Substring(6)), [Text.Encoding]::ASCII.GetBytes('LunarisOT device'), 'CurrentUser')
		return [Text.Encoding]::UTF8.GetString($plain)
	} catch { return '' }
}
function Seal([string]$plain, [string]$entropy = 'LunarisOT device') {
	return 'dpapi:' + [Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($plain), [Text.Encoding]::ASCII.GetBytes($entropy), 'CurrentUser'))
}
function Read-DeviceFile {
	if (-not (Test-Path $deviceFile)) { return $null }
	try { return (Get-Content $deviceFile -Raw | ConvertFrom-Json) } catch { return $null }
}
function Get-FileToken {
	$file = Read-DeviceFile
	if (-not $file -or -not $file.devices) { return '' }
	$entry = $file.devices.PSObject.Properties[$loginUrl]
	if (-not $entry) { return '' }
	return (Unseal ([string]$entry.Value.token))
}
function Get-TokenHash([string]$token) { return (([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($token))) | ForEach-Object { $_.ToString('x2') }) -join '' }
# whether a token's device (its chain: the token's first 32 hex digits, the same for every token of the device) is still
# on the server (a device's current token can be newer than the one a test holds; damaged files leave others there)
function Test-ChainLive([string]$token) {
	if ($token.Length -lt 32) { return $false }
	return [int](Invoke-Sql "SELECT COUNT(*) FROM lunaris_login_tokens WHERE account_id = $accountId AND chain = '$($token.Substring(0, 32))' AND expires >= UNIX_TIMESTAMP()") -gt 0
}
# a game login of the account that only a copy alarm ends (it deletes every session of the account; a forget, B-10, only
# the one its device's last replacement made): a row of its own, made here
function New-Sentinel {
	$id = Get-TokenHash ([guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N'))
	Invoke-Sql "INSERT INTO account_sessions (id, account_id, expires) VALUES ('$id', $accountId, UNIX_TIMESTAMP() + 3600)" | Out-Null
	return $id
}
function Test-SentinelLives([string]$id) { return [int](Invoke-Sql "SELECT COUNT(*) FROM account_sessions WHERE id = '$id'") -eq 1 }
# waits (up to $seconds) until $test is true: a forget sits in that window's one HTTP queue for a moment
function Wait-Until([scriptblock]$test, [int]$seconds = 10) {
	$deadline = (Get-Date).AddSeconds($seconds)
	while ((Get-Date) -lt $deadline) {
		if (& $test) { return $true }
		Start-Sleep -Milliseconds 200
	}
	return [bool](& $test)
}
# before a check that something did NOT happen (no copy alarm, no second forget): a forget a window sends leaves at once,
# behind at most its other requests, and reaches the server within this time. A poll can't wait for nothing: one whose
# condition the first forget already met let the copy check run before the second forget arrived
function Wait-Settle { Start-Sleep -Seconds 3 }
function Get-Forgets([string]$state) { return [int][regex]::Match($state, 'forgets=(\d+)').Groups[1].Value }
function Test-DiskIsNewest([switch]$Among) {
	$token = Get-FileToken
	# (@(): one row comes back from a function as a plain string, and [0] would be its first letter)
	$server = @(Get-ServerDevices)
	if ($Among) {
		# (after a damaged file the client can't end the device it lost: that one stays on the server until it runs out)
		return ($token -ne '' -and $server -contains (Get-TokenHash $token))
	}
	return ($token -ne '' -and $server.Count -eq 1 -and $server[0] -eq (Get-TokenHash $token))
}

# the windows: role -> process; each command gets the next number
$windows = @{}
$cmdNumber = @{}
function Start-Window([string]$role, [string]$arguments = '') {
	Remove-Item "$mod\cmd-$role.txt", "$mod\out-$role.txt" -Force -ErrorAction SilentlyContinue
	$env:LUNARIS_TWOWIN_ROLE = $role
	try {
		if ($arguments) { $p = Start-Process -FilePath $exe -ArgumentList $arguments -WorkingDirectory $client -PassThru }
		else { $p = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru }
	} finally { $env:LUNARIS_TWOWIN_ROLE = $null }
	$null = $p.Handle
	$windows[$role] = $p
	$cmdNumber[$role] = 0
	$ready = Send $role 'ready' '' 90
	Check ($ready -eq 'ok') "window $role started (its login screen: $ready)"
}
function Send-Command([string]$role, [string]$action, [string]$arg) {
	$cmdNumber[$role] = $cmdNumber[$role] + 1
	[IO.File]::WriteAllText("$mod\cmd-$role.txt", "$($cmdNumber[$role]) $action $arg`n", (New-Object Text.UTF8Encoding $false))
	return $cmdNumber[$role]
}
# a window's finished answers so far (read sharing the file with the window, which may be writing to it: a plain read
# then failed with "being used by another process" and stopped the run; the next look tries again). A line counts once
# its newline is written
function Read-Answers([string]$role) {
	try {
		$fs = [IO.File]::Open("$mod\out-$role.txt", 'Open', 'Read', 'ReadWrite')
		try { $parts = @((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
	} catch [IO.IOException] { return @() }
	return @($parts | Select-Object -First ($parts.Count - 1))
}
function Wait-Answer([string]$role, [int]$n, [int]$seconds = 100) {
	$deadline = (Get-Date).AddSeconds($seconds)
	while ((Get-Date) -lt $deadline) {
		if (Test-Path "$mod\out-$role.txt") {
			foreach ($line in (Read-Answers $role)) {
				if ($line -match "^$n (.*)$") { return $Matches[1] }
			}
		}
		if ($windows[$role].HasExited) { return "exited ($($windows[$role].ExitCode))" }
		Start-Sleep -Milliseconds 100
	}
	return 'no answer'
}
function Send([string]$role, [string]$action, [string]$arg = '', [int]$seconds = 100) {
	$n = Send-Command $role $action $arg
	$result = Wait-Answer $role $n $seconds
	Write-Host "  $role $action $arg -> $result"
	return $result
}
function Stop-Window([string]$role) {
	$p = $windows[$role]
	if (-not $p -or $p.HasExited) { return }
	$null = Send $role 'exit' '' 10
	if (-not $p.WaitForExit(20000)) { Stop-Process -Id $p.Id -Force; Write-Host "  $role did not close within 20 s: stopped" }
}
function Stop-All { foreach ($role in @($windows.Keys)) { Stop-Window $role } }

# the client's log: the processes share it; a Lua error in it fails the run
function Get-LuaErrors {
	$logFile = "$client\$compact.log"
	if (-not (Test-Path $logFile)) { return @() }
	$fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite')
	try { $text = (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
	return @($text -split "`r?`n" | Where-Object { $_ -match '\[error\]|lua_|stack traceback|attempt to (call|index|compare|perform)' })
}

try {
	Invoke-Sql "DELETE FROM accounts WHERE id = $accountId; DELETE FROM account_sessions WHERE account_id = $accountId;
		INSERT INTO accounts (id, name, email, password, type, premdays, lastday, creation, created, email_verified, vip_until)
		VALUES ($accountId, 'twowintester', '$email', '$hash', 1, 0, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 1, 0);
		INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, conditions, cap, sex, created)
		VALUES ('$character', 1, $accountId, 8, 1, 185, 185, 4200, 106, 95, 78, 116, 130, 90, 90, 8, '', 470, 1, UNIX_TIMESTAMP());" | Out-Null
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\twowin_test\*" $mod -Force
	$pwHex = (([Text.Encoding]::GetEncoding(28591).GetBytes($password)) | ForEach-Object { $_.ToString('x2') }) -join ''
	[IO.File]::WriteAllText("$mod\creds.txt", "$email`n$pwHex`n", (New-Object Text.UTF8Encoding $false))
	# a clean start: the build's whole settings folder (and the session marks, so no "did not close normally" question)
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if (Test-Path $settingsRoot) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	Remove-Item "$client\$compact.log" -Force -ErrorAction SilentlyContinue

	# --- 1. the bug -------------------------------------------------------------------------------------------------
	if ($steps -contains 1) {
		Write-Host '1. the bug: B read its device at its start; A then used the token twice; B signs in by token'
		Start-Window 'A'
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me'
		$null = Send 'A' 'back'
		Start-Window 'B'
		Check ((Send 'A' 'token') -eq 'ok chars') 'A signs in by token (1)'
		$null = Send 'A' 'back'
		Check ((Send 'A' 'token') -eq 'ok chars') 'A signs in by token (2)'
		$null = Send 'A' 'back'
		$sessionsBefore = Get-Sessions
		$b = Send 'B' 'token'
		Check ($b -eq 'ok chars') "B signs in by token: no copy alarm ($b)"
		Check ((Get-ServerDevices).Count -eq 1 -and (Get-Sessions) -ge $sessionsBefore) "the device lives on the server, and the account's game sessions too ($((Get-ServerDevices).Count) device, $(Get-Sessions) sessions, $sessionsBefore before)"
		Check (Test-DiskIsNewest) 'the newest token is on disk (the device file holds the token the server has now)'
		if ($b -ne 'ok chars') { throw 'step 1 failed: the steps after it build on it' }
		$null = Send 'B' 'back'
	}

	# --- 2. the race ------------------------------------------------------------------------------------------------
	if ($steps -contains 2) {
		Write-Host '2. the race: A and B sign in by token at the same moment'
		if (-not $windows['A']) { Start-Window 'A'; $null = Send 'A' 'password' '1'; $null = Send 'A' 'back' }
		if (-not $windows['B']) { Start-Window 'B' }
		$na = Send-Command 'A' 'token' ''
		$nb = Send-Command 'B' 'token' ''
		$ra = Wait-Answer 'A' $na
		$rb = Wait-Answer 'B' $nb
		Write-Host "  A token -> $ra; B token -> $rb"
		Check ($ra -eq 'ok chars' -and $rb -eq 'ok chars') 'both get in (one waited for the other''s turn)'
		Check (Test-DiskIsNewest) 'the newest token is on disk'
		$null = Send 'A' 'back'
		$null = Send 'B' 'back'
		Check ((Send 'A' 'token') -eq 'ok chars') 'a third sign-in by token then works'
		$null = Send 'A' 'back'
	}

	# --- 3. the exit save -------------------------------------------------------------------------------------------
	if ($steps -contains 3) {
		Write-Host '3. the exit save: B signs in, A closes, then B closes last; C starts and signs in by token'
		if (-not $windows['B'] -or $windows['B'].HasExited) { Start-Window 'B' }
		Check ((Send 'B' 'token') -eq 'ok chars') 'B signs in by token'
		$null = Send 'B' 'back'
		if ($windows['A'] -and -not $windows['A'].HasExited) {
			Check ((Send 'A' 'token') -eq 'ok chars') 'A signs in by token after it (B''s token in memory is older now)'
			$null = Send 'A' 'back'
			Stop-Window 'A'
		}
		Stop-Window 'B'
		Check (Test-DiskIsNewest) 'after B closed last, the device on disk is still the newest'
		Check (-not ([IO.File]::ReadAllText("$settings\config.otml") -match 'lunarisDevice')) 'config.otml holds no device'
		Start-Window 'C'
		Check ((Send 'C' 'token') -eq 'ok chars') 'C (a new start) signs in by token: the device survived the restart'
		$null = Send 'C' 'back'
		Stop-Window 'C'
	}

	# --- 4. a token whose answer never came is never sent again ------------------------------------------------------
	# (the next token sign-in in $role: the password is asked, no token goes out, the device ends with a forget, no copy
	# alarm; then the password and Remember Me make a new device. $ended: the game sessions that forget ends, the one an
	# unanswered sign-in made on the server, which nobody got: owner D94 refined 2026-10-08, Astra 04 B-10)
	function Test-NeverResent([string]$role, [string]$why, [int]$ended = 0) {
		$entry = (Read-DeviceFile).devices.PSObject.Properties[$loginUrl].Value
		Check ($null -ne $entry.sent) "$why`: the token is marked sent in the file"
		$token = Get-FileToken
		$sessionsBefore = Get-Sessions
		$before = Send $role 'state'
		$result = Send $role 'token'
		$after = Send $role 'state'
		Check ($result -like 'err - Your last sign-in on this computer did not finish*') "$why`: the next sign-in asks for the password ($result)"
		Check (([regex]::Match($before, 'tokens=(\d+)').Groups[1].Value) -eq ([regex]::Match($after, 'tokens=(\d+)').Groups[1].Value)) "$why`: and sends no token ($before / $after)"
		Start-Sleep -Seconds 2
		Check (-not (Test-ChainLive $token)) "$why`: the device ended on the server (a forget: no copy alarm)"
		Check ((Get-Sessions) -eq $sessionsBefore - $ended) "$why`: the account's game sessions stay ($(Get-Sessions) of $sessionsBefore$(if ($ended) { ': all but the one the unanswered sign-in made, B-10' }))"
		Check ((Send $role 'password' '1') -eq 'ok chars') "$why`: the password and Remember Me make a new device"
		$null = Send $role 'back'
	}
	if ($steps -contains 4) {
		Write-Host '4. a token whose answer never came is never sent again'
		Start-Window 'A'
		Start-Window 'B'
		if ((Get-FileToken) -eq '') { $null = Send 'B' 'password' '1'; $null = Send 'B' 'back' }
		$null = Send 'A' 'crash'
		$crash = Send 'A' 'token' '' 30
		Check ($crash -like 'exited*') "A's process ends when its answer comes, before it writes the token ($crash)"
		$started = Get-Date
		# (A's sign-in reached the server, which replaced its token and made a game session that A, gone, never used)
		Test-NeverResent 'B' 'after the crash' 1
		Check (((Get-Date) - $started).TotalSeconds -lt 30) ('B had the turn at once: Windows let go of the crashed window''s ({0:N0} s)' -f ((Get-Date) - $started).TotalSeconds)
		# a sign-in that never left this computer, and a refusal before the token was looked at: the token stays usable
		# (the outcome is the network's own words when no answer came: the box then says "could not be reached")
		foreach ($case in @(@('connect', 'err - Cannot connect to url*', 'a sign-in that never left this computer'), @('busy', 'err 30 *', 'the login server''s code 30'))) {
			$null = Send 'B' 'fail' $case[0]
			# (not $failed: that is the run's count of failed checks, and PowerShell's names ignore case)
			$refusal = Send 'B' 'token'
			Check ($refusal -like $case[1]) "$($case[2]): its refusal shows ($refusal)"
			$entry = (Read-DeviceFile).devices.PSObject.Properties[$loginUrl].Value
			Check ($null -eq $entry.sent) "$($case[2]): the token is not marked sent"
			Check ((Send 'B' 'token') -eq 'ok chars') "$($case[2]): the next sign-in by token gets in"
			$null = Send 'B' 'back'
		}
		# an answer lost after the sign-in went
		$null = Send 'B' 'fail' 'lost'
		$lost = Send 'B' 'token'
		Check ($lost -like 'err - Cannot retrieve status line*') "an answer lost after the sign-in went ($lost)"
		Test-NeverResent 'B' 'after the lost answer'
		Stop-All
	}

	# --- 5. Forget --------------------------------------------------------------------------------------------------
	if ($steps -contains 5) {
		Write-Host '5. Forget in one window; the other asks for the password and sends no token'
		Start-Window 'A'
		Start-Window 'B'
		if ((Get-FileToken) -eq '') { $null = Send 'A' 'password' '1'; $null = Send 'A' 'back' }
		$null = Send 'B' 'refresh'
		Check ((Send 'B' 'state') -like 'remembered=1 box=1 hint=1*') 'B shows the device remembered'
		$token = Get-FileToken
		$null = Send 'A' 'forget'
		Start-Sleep -Seconds 1
		Check ((Get-FileToken) -eq '' -and -not (Test-ChainLive $token)) 'the device left the disk and the server'
		$before = Send 'B' 'state'
		$b = Send 'B' 'token'
		$after = Send 'B' 'state'
		Check ($b -eq 'err - Please enter your password.') "B asks for the password ($b)"
		Check (([regex]::Match($before, 'tokens=(\d+)').Groups[1].Value) -eq ([regex]::Match($after, 'tokens=(\d+)').Groups[1].Value)) "and sends no token ($before / $after)"
		Check ($after -like 'remembered=0 box=0 hint=0*') "B's box and hint follow ($after)"
		Stop-All
	}

	# --- 6. the file ------------------------------------------------------------------------------------------------
	if ($steps -contains 6) {
		Write-Host '6. the file: an older build''s device moves in; both: the file wins; damaged or sealed elsewhere: dropped calmly'
		Start-Window 'A'
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me'
		$null = Send 'A' 'back'
		Stop-All
		$file = Get-Content $deviceFile -Raw | ConvertFrom-Json
		$entry = $file.devices.PSObject.Properties[$loginUrl].Value
		# the device as a build before part B kept it: the node lunarisDevice in config.otml, the same sealed texts (OTClient's
		# writer puts a login address down as a tag ending in ':', which its reader takes whole: otmlparser.cpp)
		$config = [IO.File]::ReadAllText("$settings\config.otml")
		$node = "lunarisDevice:`n  ${loginUrl}:`n    account: $($entry.account)`n    token: $($entry.token)`n"
		[IO.File]::WriteAllText("$settings\config.otml", $config.TrimEnd() + "`n" + $node, (New-Object Text.UTF8Encoding $false))
		Remove-Item $deviceFile -Force
		Start-Window 'A'
		Check ((Get-FileToken) -ne '' -and -not ([IO.File]::ReadAllText("$settings\config.otml") -match 'lunarisDevice')) 'the old device moved into the file and left config.otml'
		Check ((Send 'A' 'token') -eq 'ok chars') 'and signs in by token'
		$null = Send 'A' 'back'
		Stop-All
		# both: the node holds another token (sealed, its own chain): the file's is used, the node goes
		$fake = -join (1..64 | ForEach-Object { '0123456789abcdef'[(Get-Random -Maximum 16)] })
		$config = [IO.File]::ReadAllText("$settings\config.otml")
		$node = "lunarisDevice:`n  ${loginUrl}:`n    account: $(Seal $email)`n    token: $(Seal $fake)`n"
		[IO.File]::WriteAllText("$settings\config.otml", $config.TrimEnd() + "`n" + $node, (New-Object Text.UTF8Encoding $false))
		$kept = Get-FileToken
		Start-Window 'A'
		Check ((Get-FileToken) -eq $kept -and -not ([IO.File]::ReadAllText("$settings\config.otml") -match 'lunarisDevice')) 'with both, the file''s device stays and the node goes'
		Check ((Send 'A' 'token') -eq 'ok chars') 'and its token signs in'
		$null = Send 'A' 'back'
		Stop-All
		# a damaged file, then one sealed for another Windows account (another key: CryptUnprotectData refuses it)
		foreach ($case in 'damaged', 'sealed elsewhere') {
			if ($case -eq 'damaged') {
				[IO.File]::WriteAllText($deviceFile, '{"version":1,"devices":{"' + $loginUrl + '":{"account":"dpapi:', (New-Object Text.UTF8Encoding $false))
			} else {
				$other = @{ version = 1; forgets = 0; devices = @{ $loginUrl = @{ account = (Seal $email 'another key'); token = (Seal $fake 'another key') } } }
				[IO.File]::WriteAllText($deviceFile, ($other | ConvertTo-Json -Depth 5 -Compress), (New-Object Text.UTF8Encoding $false))
			}
			$errorsBefore = (Get-LuaErrors).Count
			Start-Window 'A'
			$state = Send 'A' 'state'
			Check ($state -like 'remembered=0 box=0 hint=0*') "a $case file: no device, the box off ($state)"
			$t = Send 'A' 'token'
			Check ($t -eq 'err - Please enter your password.') "and a sign-in asks for the password ($t)"
			Check ((Send 'A' 'password' '1') -eq 'ok chars') 'the password and Remember Me make a new device'
			$null = Send 'A' 'back'
			Check (Test-DiskIsNewest -Among) 'which the file now holds (the lost one stays on the server until it runs out)'
			Stop-All
			Check ((Get-LuaErrors).Count -eq $errorsBefore) "no Lua error ($((Get-LuaErrors).Count - $errorsBefore) new)"
		}
		# a file another program holds open (an antivirus, a backup tool): the sign-in says busy, nothing in it is lost
		$file = Read-DeviceFile
		$otherUrl = 'https://other.example/login'
		$file.devices | Add-Member -NotePropertyName $otherUrl -NotePropertyValue ([pscustomobject]@{ account = (Seal $email); token = (Seal $fake) }) -Force
		[IO.File]::WriteAllText($deviceFile, ($file | ConvertTo-Json -Depth 5 -Compress), (New-Object Text.UTF8Encoding $false))
		$kept = Get-FileToken
		Start-Window 'A'
		$held = [IO.File]::Open($deviceFile, 'Open', 'Read', 'None')
		try { $busy = Send 'A' 'token' } finally { $held.Dispose() }
		Check ($busy -like 'err - Your saved login on this computer is busy right now*') "a device file another program holds: the sign-in says busy ($busy)"
		$file = Read-DeviceFile
		Check ($null -ne $file.devices.PSObject.Properties[$otherUrl] -and (Get-FileToken) -eq $kept) 'nothing in the file was lost (the other address''s device, this one''s token)'
		Check ((Send 'A' 'token') -eq 'ok chars') 'once it is let go, the sign-in by token gets in'
		$null = Send 'A' 'back'
		Stop-All
		# --user-dir=<folder> (OTClient's option for a profile of its own): the file goes inside that folder
		$userDir = "$R\deploy\out\cc3\twowin-userdir"
		if (Test-Path $userDir) { Remove-Item $userDir -Recurse -Force }
		Remove-Item "$userDir*lunaris-device.json" -Force -ErrorAction SilentlyContinue
		Start-Window 'D' "--user-dir=$userDir"
		Check ((Send 'D' 'password' '1') -eq 'ok chars') '--user-dir: the password and Remember Me make a device'
		$null = Send 'D' 'back'
		Stop-Window 'D'
		$beside = @(Get-ChildItem (Split-Path $userDir) -Filter "$(Split-Path -Leaf $userDir)*lunaris-device.json" -ErrorAction SilentlyContinue)
		Check ((Test-Path "$userDir\lunaris-device.json") -and $beside.Count -eq 0) "--user-dir: the device file is inside the folder ($(if ($beside.Count) { 'found beside it: ' + $beside[0].Name } else { 'none beside it' }))"
		if ((Test-Path "$userDir\lunaris-device.json")) {
			$deviceFileSaved = $deviceFile
			$deviceFile = "$userDir\lunaris-device.json"
			$udToken = Get-FileToken
			$deviceFile = $deviceFileSaved
			if ($udToken) { $null = Invoke-Sql "DELETE FROM lunaris_login_tokens WHERE account_id = $accountId AND id = '$(Get-TokenHash $udToken)'" }
		}
		Remove-Item $userDir -Recurse -Force -ErrorAction SilentlyContinue
		$beside | Remove-Item -Force -ErrorAction SilentlyContinue
	}

	# --- 7. a window that never showed the device -------------------------------------------------------------------
	if ($steps -contains 7) {
		Write-Host '7. a window that never showed the device signs in without Remember Me: the device stays'
		Start-Window 'A'
		if ((Get-FileToken) -ne '') { $null = Send 'A' 'forget' }
		Start-Window 'B'
		Check ((Send 'B' 'state') -like 'remembered=0 box=0*') 'B starts with no device'
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me'
		$null = Send 'A' 'back'
		$kept = Get-FileToken
		Check ((Send 'B' 'password' '0') -eq 'ok chars') 'B, its box unticked since its start, signs in with the password'
		$null = Send 'B' 'back'
		Start-Sleep -Seconds 1
		Check ($kept -ne '' -and (Get-FileToken) -eq $kept -and (Test-DiskIsNewest -Among)) 'A''s device stays, on disk and on the server'
		Stop-All
	}

	# --- 8. a sign-in whose answer never comes ----------------------------------------------------------------------
	if ($steps -contains 8) {
		Write-Host '8. a sign-in whose answer never comes gives the turn up after 90 s'
		Start-Window 'A'
		Start-Window 'B'
		if ((Get-FileToken) -eq '') { $null = Send 'A' 'password' '1'; $null = Send 'A' 'back' }
		$token = Get-FileToken
		$null = Send 'A' 'fail' 'hold'
		$na = Send-Command 'A' 'token' ''
		Start-Sleep -Seconds 2
		$started = Get-Date
		$b = Send 'B' 'token' '' 130
		$waited = ((Get-Date) - $started).TotalSeconds
		Check ($b -like 'err - Your last sign-in on this computer did not finish*' -and $waited -gt 75 -and $waited -lt 110) ("B got the turn when A's ran out (after {0:N0} s) and never sent A's unanswered token: $b" -f $waited)
		Start-Sleep -Seconds 2
		Check (-not (Test-ChainLive $token)) 'the device ended on the server (a forget: no copy alarm)'
		Stop-All
	}

	# --- 9. Cancel, then a new sign-in, then the held answer ------------------------------------------------------------
	if ($steps -contains 9) {
		Write-Host '9. a window''s first sign-in, cancelled while its answer is held; a new one at once; then the held answer'
		Start-Window 'A'
		if ((Get-FileToken) -eq '') { $null = Send 'A' 'password' '1'; $null = Send 'A' 'back' }
		Stop-All
		Start-Window 'C'
		$c = Send 'C' 'cancelrace'
		Check ($c -eq 'ok chars') "the held answer does not end the new sign-in, which gets in ($c)"
		$null = Send 'C' 'back'
		Stop-All
	}

	# --- 10. an older boot step without the lock functions --------------------------------------------------------------
	if ($steps -contains 10) {
		Write-Host '10. an older boot step without the lock functions: sign-ins still end their turn'
		Start-Window 'A'
		$first = Send 'A' 'nounlock' '' 100
		Check ($first -eq 'ok chars') "a sign-in without the lock functions gets in ($first)"
		$null = Send 'A' 'back'
		$started = Get-Date
		$second = Send 'A' 'password' '0'
		Check ($second -eq 'ok chars' -and ((Get-Date) - $started).TotalSeconds -lt 20) ("and the next one does not wait for a turn that never ended ($second, {0:N0} s)" -f ((Get-Date) - $started).TotalSeconds)
		$null = Send 'A' 'back'
		Stop-All
	}

	# --- 11. a window that never showed the device signs in with an empty password (Astra 04's A-13) ------------------
	if ($steps -contains 11) {
		Write-Host '11. a window that never showed the device signs in with an empty password: it follows the file and keeps the new token'
		Start-Window 'A'
		if ((Get-FileToken) -ne '') { $null = Send 'A' 'forget' }
		Start-Window 'B'
		Check ((Send 'B' 'state') -like 'remembered=0 box=0*') 'B starts with no device, its box unticked'
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me'
		$null = Send 'A' 'back'
		$b = Send 'B' 'token'
		$signedIn = Get-Date
		Check ($b -eq 'ok chars') "B, its box still unticked, signs in with an empty password: the device A remembered ($b)"
		$state = Send 'B' 'state'
		Check ($state -like 'remembered=1 box=1*') "B's box followed the file before it signed in ($state)"
		# (-Among: step 6's damaged files leave devices on the server that no file holds)
		Check (Test-DiskIsNewest -Among) 'the token on disk is one the server has now (the build before kept the one B had sent, already replaced)'
		$null = Send 'B' 'back'
		$sessions = Get-Sessions
		# (the token it replaced works for 2 minutes from the same address: a copy shows only after them)
		$wait = 125 - ((Get-Date) - $signedIn).TotalSeconds
		if ($wait -gt 0) { Write-Host ('  waiting {0:N0} s (past the 2 minutes a replaced token still works from the same address)' -f $wait); Start-Sleep -Seconds ([int][Math]::Ceiling($wait)) }
		$a = Send 'A' 'token'
		Check ($a -eq 'ok chars') "A signs in by token more than 2 minutes later: no copy alarm ($a)"
		$token = Get-FileToken
		Check ((Test-ChainLive $token) -and (Get-Sessions) -ge $sessions) "the device and the account's game sessions live on ($(Get-Sessions) sessions, $sessions before)"
		Check (Test-DiskIsNewest -Among) 'and the newest token is on disk'
		$null = Send 'A' 'back'
		Stop-All
	}

	# --- 12. a box unticked here whose forget could not be written (Astra 04's A-13, its review) ----------------------
	if ($steps -contains 12) {
		Write-Host '12. a box unticked here while the file was held: the window asks for the password and sends no token'
		Start-Window 'A'
		if ((Get-FileToken) -eq '') { $null = Send 'A' 'password' '1'; $null = Send 'A' 'back' }
		$null = Send 'A' 'refresh'
		$token = Get-FileToken
		Check ($token -ne '' -and (Send 'A' 'state') -like 'remembered=1 box=1*') 'A shows the device remembered'
		# (another program holds the file while the player unticks: the forget can neither read nor write it)
		$held = [IO.File]::Open($deviceFile, 'Open', 'Read', 'None')
		try { $null = Send 'A' 'untick' } finally { $held.Dispose() }
		Check ((Get-FileToken) -eq $token -and (Test-ChainLive $token)) 'the forget could not go through: the device is still on the file and on the server'
		$before = Send 'A' 'state'
		$a = Send 'A' 'token'
		$after = Send 'A' 'state'
		Check ($a -eq 'err - Please enter your password.') "A, its box unticked here, asks for the password ($a)"
		Check (([regex]::Match($before, 'tokens=(\d+)').Groups[1].Value) -eq ([regex]::Match($after, 'tokens=(\d+)').Groups[1].Value)) "and sends no token ($before / $after)"
		if ($a -eq 'ok chars') { $null = Send 'A' 'back' }
		Stop-All
	}

	# --- 13. a device file that can be read but not replaced (Astra 04's A-14) ----------------------------------------
	# (only a copy ends the sentinel: a game login of the account made by a window that keeps no device)
	if ($steps -contains 13) {
		Write-Host '13. a device file another program holds for reading only: a token is forgotten once, never twice'
		Start-Window 'A'
		Start-Window 'B'
		Start-Window 'C'
		if ((Get-FileToken) -ne '') { $null = Send 'A' 'forget' }
		$before = @(Invoke-Sql "SELECT id FROM account_sessions WHERE account_id = $accountId" | Where-Object { $_ })
		Check ((Send 'C' 'password' '0') -eq 'ok chars') 'C signs in with the password, without Remember Me (the sentinel game login)'
		$sentinel = @(Invoke-Sql "SELECT id FROM account_sessions WHERE account_id = $accountId" | Where-Object { $_ -and $before -notcontains $_ })
		Check ($sentinel.Count -eq 1) 'the sentinel game login is found'
		$noCopy = { param([string]$why) Check ([int](Invoke-Sql "SELECT COUNT(*) FROM account_sessions WHERE account_id = $accountId AND id = '$($sentinel[0])'") -eq 1) "$why`: no copy alarm (the sentinel game login stays)" }
		# (a) the next sign-in finds a token whose answer never came, and can't take it off the file
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me'
		$null = Send 'A' 'back'
		$null = Send 'A' 'crash'
		$crash = Send 'A' 'token' '' 30
		Check ($crash -like 'exited*') "A's process ends when its answer comes, before it writes the new token ($crash)"
		$token = Get-FileToken
		$held = [IO.File]::Open($deviceFile, 'Open', 'Read', 'Read')
		try {
			$before = Send 'B' 'state'
			$b = Send 'B' 'token'
			$after = Send 'B' 'state'
		} finally { $held.Dispose() }
		Check ($b -like 'err - *' -and $b -notlike 'err 32*') "B finds A's unanswered token and can't take it off the file: it asks for the password ($b)"
		Check (([regex]::Match($before, 'forgets=(\d+)').Groups[1].Value) -eq ([regex]::Match($after, 'forgets=(\d+)').Groups[1].Value)) "and sends no forget while the token stays on the file ($before / $after)"
		Check ((Get-FileToken) -eq $token -and (Test-ChainLive $token)) 'the token stays on the file, marked, and its device on the server'
		$b = Send 'B' 'token'
		Check ($b -like 'err - Your last sign-in on this computer did not finish*') "once the file can be written, the next sign-in takes it off and asks for the password ($b)"
		Check (Wait-Until { (Get-FileToken) -eq '' -and -not (Test-ChainLive $token) }) 'the token left the file, and its device ended on the server (one forget)'
		Wait-Settle
		& $noCopy 'after the file was held'
		# (b) a password sign-in with Remember Me while the file holds such a token and can't be replaced (a sentinel of
		# its own: a copy in (a) would have ended the first one; A-14's review)
		$sentinelB = New-Sentinel
		Check ((Send 'B' 'password' '1') -eq 'ok chars') 'B signs in with the password and Remember Me (a device again)'
		$null = Send 'B' 'back'
		$null = Send 'B' 'crash'
		$crash = Send 'B' 'token' '' 30
		Check ($crash -like 'exited*') "B's process ends when its answer comes ($crash)"
		$token = Get-FileToken
		$devicesBefore = @(Get-ServerDevices)
		Start-Window 'A' # (A's own process ended in (a))
		$held = [IO.File]::Open($deviceFile, 'Open', 'Read', 'Read')
		try { $a = Send 'A' 'password' '1' } finally { $held.Dispose() }
		Check ($a -eq 'ok chars') "A signs in with the password and Remember Me while the file can't be replaced ($a)"
		Check (Wait-Until { -not (Compare-Object $devicesBefore @(Get-ServerDevices)) }) "A's new device, which this computer could not write down, ended on the server at once"
		Check ((Get-FileToken) -eq $token -and (Test-ChainLive $token)) "and the file still holds B's unanswered token, whose device waits for its forget"
		$null = Send 'A' 'back'
		$a = Send 'A' 'token'
		Check ($a -like 'err - Your last sign-in on this computer did not finish*') "once the file can be written, the next sign-in takes B's token off and asks for the password ($a)"
		Check (Wait-Until { (Get-FileToken) -eq '' -and -not (Test-ChainLive $token) }) 'the token left the file, and its device ended on the server (one forget)'
		Wait-Settle
		Check (Test-SentinelLives $sentinelB) "after the password sign-in: no copy alarm (the second sentinel game login stays)"
		Stop-All
	}

	# --- 14. a sign-in by token whose answer is held back (A-14's review) ---------------------------------------------
	if ($steps -contains 14) {
		Write-Host '14. an answer held back after it reached the login server: one forget, never a second one'
		Start-Window 'A'
		Start-Window 'B'
		if ((Get-FileToken) -ne '') { $null = Send 'A' 'forget' }
		# (a) within 90 s: B forgets the device while A's sign-in holds the turn; A's answer ends the device, once
		$sentinel = New-Sentinel
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me'
		$null = Send 'A' 'back'
		$token = Get-FileToken
		$a = Send 'A' 'heldtoken'
		Check ($a -eq 'ok sent') "A signs in by token; the answer is held once it comes ($a)"
		$bBefore = Send 'B' 'state'
		$b = Send 'B' 'forget'
		$bAfter = Send 'B' 'state'
		Check ($b -eq 'ok' -and (Get-Forgets $bAfter) -eq (Get-Forgets $bBefore) -and (Get-FileToken) -eq '') "B forgets the device while A's sign-in is on its way: off the file, no forget sent from B ($b; $bBefore / $bAfter)"
		$aBefore = Send 'A' 'state'
		$a = Send 'A' 'deliver' 'lost'
		Check ($a -like 'err - *') "A's answer comes as lost ($a)"
		Check (Wait-Until { -not (Test-ChainLive $token) }) "A's answer ends the device on the server"
		$aAfter = Send 'A' 'state'
		Check ((Get-Forgets $aAfter) - (Get-Forgets $aBefore) -eq 1) "with one forget ($aBefore / $aAfter)"
		Wait-Settle
		Check (Test-SentinelLives $sentinel) '(a): no copy alarm (the sentinel game login stays)'
		# (b) the box unticked in B while another program holds the file and A's sign-in is on its way: the forget can
		# neither be written nor left to A's answer, so it is refused for now (the build before: nothing written, nothing
		# sent, the box unticked: the forget was lost)
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me again'
		$null = Send 'A' 'back'
		$null = Send 'B' 'look'
		$bState = Send 'B' 'state'
		Check ($bState -like 'remembered=1 box=1*') "B shows the device remembered, its box ticked ($bState)"
		$token = Get-FileToken
		$a = Send 'A' 'heldtoken'
		Check ($a -eq 'ok sent') "A signs in by token, its answer held ($a)"
		$held = [IO.File]::Open($deviceFile, 'Open', 'Read', 'Read')
		try { $b = Send 'B' 'untickcard' } finally { $held.Dispose() }
		$bState = Send 'B' 'state'
		Check ($b -like 'busy *' -and $bState -like 'remembered=1 box=1*') "B's box unticked while the file is held: refused for now, the box stays ticked ($b; $bState)"
		$a = Send 'A' 'deliver' 'lost'
		$a = Send 'A' 'token'
		Check ($a -like 'err - Your last sign-in on this computer did not finish*') "A's next sign-in takes its unanswered token off and asks for the password ($a)"
		Check (Wait-Until { (Get-FileToken) -eq '' -and -not (Test-ChainLive $token) }) 'the device ended on the server (one forget)'
		Wait-Settle
		Check (Test-SentinelLives $sentinel) '(b): no copy alarm'
		# (c) past 90 s: A's turn is over; B's sign-in finds A's token unanswered and forgets it; then A's answer comes. Its
		# own forget would be a second one, the device ended: a copy (the build before sent it)
		$sentinel = New-Sentinel
		Check ((Send 'A' 'password' '1') -eq 'ok chars') 'A signs in with the password and Remember Me again'
		$null = Send 'A' 'back'
		$token = Get-FileToken
		$a = Send 'A' 'heldtoken'
		Check ($a -eq 'ok sent') "A signs in by token, its answer held ($a)"
		Write-Host '  (waiting 95 s: A keeps the sign-in turn for 90)'
		Start-Sleep -Seconds 95
		$b = Send 'B' 'token'
		Check ($b -like 'err - Your last sign-in on this computer did not finish*') "B's sign-in finds A's token unanswered, takes it off and asks for the password ($b)"
		Check (Wait-Until { -not (Test-ChainLive $token) }) "B's forget ends the device"
		$aBefore = Send 'A' 'state'
		$a = Send 'A' 'deliver' 'lost'
		Wait-Settle
		$aAfter = Send 'A' 'state'
		Check ((Get-Forgets $aAfter) -eq (Get-Forgets $aBefore)) "A's late answer sends no second forget ($aBefore / $aAfter)"
		Check (Test-SentinelLives $sentinel) '(c): no copy alarm (the sentinel game login stays)'
		Stop-All
	}
} catch {
	Write-Host "FAIL the run stopped: $_"
	$failed++
} finally {
	foreach ($role in @($windows.Keys)) {
		$p = $windows[$role]
		if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
	}
	Copy-Item "$client\$compact.log" "$shots\client.log" -Force -ErrorAction SilentlyContinue
	Get-ChildItem $mod -Filter 'out-*.txt' -ErrorAction SilentlyContinue | Copy-Item -Destination $shots -Force
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
	# (step 4's ended processes leave session marks and, as os.exit in a callback crashes OTClient (0xC0000005), crash
	# reports: the next start of this build would ask "send a report?")
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	Get-ChildItem (Join-Path $env:APPDATA "lunarisot\$compact") -Recurse -Directory -Filter crashes -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
	try { Invoke-Sql "DELETE FROM accounts WHERE id = $accountId AND email = '$email'; DELETE FROM account_sessions WHERE account_id = $accountId;" | Out-Null } catch { Write-Host "FAIL the test account was not removed: $_"; $failed++ }
}
$errors = Get-LuaErrors
Check ($errors.Count -eq 0) "the client's log has no Lua error ($($errors.Count): $(($errors | Select-Object -First 2) -join ' | '))"
Write-Host "evidence: $shots"
if ($failed) { Write-Host "VERDICT FAIL: $failed check(s) failed"; exit 1 }
Write-Host 'VERDICT PASS'
