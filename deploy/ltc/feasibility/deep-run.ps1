# The Lunaris Client's deep check with REAL input (client chat, 2026-10-05; prompt deploy/CLIENT-LOGIN-INPUT-CHAT-PROMPT.md
# part C, deploy/CLIENT-DEEP-DIVE.md): every part a player uses, clicked and typed as a player does. The test mod
# deep_test\ asks for each input with "[DEEP] DO <n> <action> <args>" in the client's log; this runner gives it to the
# client's window as Windows would (real-input.ps1), then writes <n> into the mod's ack.txt. Nothing sets a field's text,
# clicks a button or calls a login by script; what a link opens is recorded instead of opening a browser.
#   -Part login   the login screen's every control, the character list (ten characters: the wheel, the keys, every link),
#                 Log Out and back; no game server needed (about 2 minutes)
#   -Part cancel  logins to the game started and cancelled while they connect, many times (to a port nobody listens on:
#                 no game server needed); the client must keep running (deep_test\deep_cancel.lua, cxx c8)
#   -Part game    the login, then the game on server 1 (ask the other chats first): chat in Default, with an NPC, private
#                 and in a party (Bot Tester 7 as the other player), hotkeys and the action bar, the windows of the game,
#                 a problem report, logging out and in again (at the Thais depot: the Market), closing the client and
#                 starting it again (what must be kept is kept)
#   -Part minimap the login, then the minimap on server 1 (client chat 2, 2026-10-07; deep_test\deep_minimap.lua): its
#                 picture at the Thais temple (the real map, its colours where they are), at the depot, a floor below and
#                 in the Hall of Phases (a GOD scene moves the character at each turn it makes: deploy/tests/
#                 ltc_minimap_moves.lua), walking, the Cyclopedia's map, zoom by buttons and the wheel, the full map, a
#                 mark kept after closing and starting the client again; the client's memory along the way
# Runner actions besides real-input.ps1's: "online" (how many characters the database has online, for the Players Online
# check), "offline" (waits until the test character is out of the game), "depot" (puts it in front of a Thais depot
# locker while it is out), "restart" (the window's close button, then the client started again for the mod's next
# phase), "scene NAME SECONDS" (a server scene deploy/tests/NAME.lua run by GOD through run.ps1, in the background),
# "silent" (a local port that takes a connection and never answers: a login sent there stays "Connecting"; the answer is
# the port, the same one for the whole run, closed at the end), "expect x,y,z;..." (the colours our minimap gives these
# squares, r,g,b;... from deploy\ltc\minimap\make-minimap.ps1 -At), "memory" (the client's memory: private and working
# set, in MB).
# The test account (id 120, '@keys', ten characters) is made for the run with a new random password and removed at the
# end; Bot Tester 7 (Android tests only, paused by D66) is put back where it was. Nobody's real account or password is
# used.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\deep-run.ps1 -Client deploy\out\keys\LunarisClient
#     [-Part login|game|cancel|minimap] [-Width 1280 -Height 800]   (1020 x 644 is the smallest window the client allows)
#     [-NewsPosts N]   N test posts in the website's news for the run (removed at the end): the character list's Latest
#                      News card with several posts (without: the website's own posts)
#     [-StaleMap]      with -Part minimap (client chat 3, 2026-10-07; part E): before the client starts, every minimap file
#                      of floor 7 gets a stale twin no signed list names (what a zip unpacked over an older folder leaves):
#                      the same part of the map, named to sort first (the client takes the first file by name), another
#                      floor's picture inside. A build with a release baseline removes them at its start; one without draws
#                      them, and the pictures' colours fail. Twins left at the end are removed
param([Parameter(Mandatory = $true)][string]$Client, [ValidateSet('login', 'game', 'cancel', 'minimap')][string]$Part = 'login', [int]$Width = 1280, [int]$Height = 800, [ValidateRange(0, 9)][int]$NewsPosts = 0, [switch]$StaleMap)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
if ($Part -in 'game', 'minimap') {
	# a client built before our own game key never logs in
	. "$PSScriptRoot\client-key-check.ps1"
	Assert-ClientGameKey $client
}
$logFile = "$client\$compact.log"
$shots = "$R\logs\deep-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')-$Part-${Width}x$Height"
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
# the real key presses and clicks (shared with keys-run.ps1)
. "$PSScriptRoot\real-input.ps1"

# the test account: made for this run, removed at the end (id 120 is kept for it; never another account's)
$accountId = 120
$email = '@keys'
$names = @('Keys Tester', 'Keys Tester Two', 'Keys Tester Three', 'Keys Tester Four', 'Keys Tester Five', 'Keys Tester Six',
	'Keys Tester Seven', 'Keys Tester Eight', 'Keys Tester Nine', 'Keys Tester Ten')
$taken = Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId AND email <> '$email'"
if ($taken -ne '0') { throw "account id $accountId belongs to another account: not touched" }
$takenNames = Invoke-Sql "SELECT COUNT(*) FROM players WHERE name IN ('$($names -join "','")') AND account_id <> $accountId"
if ($takenNames -ne '0') { throw "a test character's name belongs to another account" }
if ((Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.account_id = $accountId") -ne '0') { throw 'a test character is still in the game (an earlier run): wait for the server to drop it' }
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
function Pick([string]$set, [int]$count) {
	$b = New-Object byte[] $count
	$rng.GetBytes($b)
	return -join ($b | ForEach-Object { $set[$_ % $set.Length] })
}
$parts = (Pick 'ABCDEFGHJKLMNPQRSTUVWXYZ' 3) + (Pick 'abcdefghijkmnopqrstuvwxyz' 5) + (Pick '23456789' 3) + (Pick '!#$%&*' 2)
$password = -join ($parts.ToCharArray() | Sort-Object { Get-Random })
$hash = (([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($password))) | ForEach-Object { $_.ToString('x2') }) -join ''
$runWord = (Pick 'abcdefghijkmnopqrstuvwxyz' 8)

# the Thais temple (town 8) for the start, a booth of the Thais depot (the locker north of it) for the second login
$temple = (Invoke-Sql 'SELECT posx, posy, posz FROM towns WHERE id = 8') -split "`t"
$depot = @(32352, 32226, 7)
# Bot Tester 7: the other player for private and party chat (its place is put back at the end)
$bot = 'Bot Tester 7'
$botRow = (Invoke-Sql "SELECT id, posx, posy, posz FROM players WHERE name = '$bot'") -split "`t"

function Test-TesterOnline { (Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.account_id = $accountId") -ne '0' }
function Wait-Offline([int]$seconds) {
	for ($t = 0; $t -lt $seconds; $t += 2) {
		if (-not (Test-TesterOnline)) { return $true }
		Start-Sleep -Seconds 2
	}
	return -not (Test-TesterOnline)
}
function Start-Client {
	$p = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 60 -and $p.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
	if ($p.MainWindowHandle -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	Start-Sleep -Milliseconds 500
	return $p
}
function Set-WindowSize([IntPtr]$h) {
	# a -Width x -Height window (a first start opens maximized: back to a normal window first, 9 = SW_RESTORE)
	[void][LtcRealInput]::ShowWindow($h, 9)
	[void][LtcRealInput]::MoveWindow($h, $(if ($Width -gt 2000) { 0 } else { 40 }), $(if ($Height -gt 1200) { 0 } else { 40 }), $Width, $Height, $true)
}
function Write-Creds([string]$phase) {
	$pwHex = (($latin1.GetBytes($password)) | ForEach-Object { $_.ToString('x2') }) -join ''
	$lines = @($phase, $email, $pwHex, $runWord, $bot) + $names
	[IO.File]::WriteAllText("$mod\creds.txt", (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
}

$mod = "$client\mods\lunaris_deep_test"
$runStart = Get-Date
$clipboard = $null
$otc = $null
$scenes = @()
$botProc = $null
$silent = $null
$testPosts = @()
$staleTwins = @()
if ($StaleMap -and $Part -ne 'minimap') { throw '-StaleMap goes with -Part minimap' }
try {
	# no VIP (the character list offers Get VIP), ten characters, highest level first; the first in the Thais temple
	$rows = for ($i = 0; $i -lt $names.Count; $i++) {
		$level = if ($i -eq 0) { 20 } else { 11 - $i }
		$vocation = if ($i -eq 0) { 1 } else { 1 + ($i % 4) }
		$experience = [int64]((50 * [Math]::Pow($level - 1, 3) - 150 * [Math]::Pow($level - 1, 2) + 400 * ($level - 1)) / 3)
		"('$($names[$i])', 1, $accountId, $level, $vocation, 185, 185, $experience, 106, 95, 78, 116, 130, 90, 90, 8, $($temple[0]), $($temple[1]), $($temple[2]), '', 470, 1, UNIX_TIMESTAMP())"
	}
	Invoke-Sql "DELETE FROM accounts WHERE id = $accountId; DELETE FROM account_sessions WHERE account_id = $accountId;
		INSERT INTO accounts (id, name, email, password, type, premdays, lastday, creation, created, email_verified, vip_until)
		VALUES ($accountId, 'keystester', '$email', '$hash', 1, 0, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 1, 0);
		INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, lookbody, lookfeet, lookhead, looklegs, looktype, mana, manamax, town_id, posx, posy, posz, conditions, cap, sex, created) VALUES
		$($rows -join ",`n");" | Out-Null

	# (the Latest News card with several posts: test posts newer than the website's own, a long headline first; their
	# words carry the editor's entities, as real posts do)
	for ($n = 1; $n -le $NewsPosts; $n++) {
		$title = if ($n -eq 1) { 'Deep Check Post 1: A Headline Long Enough to Need Two Lines on the Smallest Window' } else { "Deep Check Post $n" }
		$body = "<p>Deep check test post $n (made for a client test run and removed after it). The moon&rsquo;s light falls on Thais &amp; Carlin&hellip; Players gather at the temple, trade at the depot and set out for the wild lands beyond the walls.</p><p>A second paragraph gives the card words to fill its room with: a short excerpt cut at a word, then the older headlines below it, as many as fit, and More News at the foot.</p>"
		$testPosts += [int](Invoke-Sql "INSERT INTO myaac_news (title, body, type, date, category, player_id, hide) VALUES ('$title', '$body', 1, UNIX_TIMESTAMP() - $n * 3600, 1, 0, 0); SELECT LAST_INSERT_ID();")
	}
	if ($testPosts.Count) { Write-Host "NOTE $($testPosts.Count) test news posts: $($testPosts -join ', ')" }
	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\deep_test\*" $mod -Force
	Write-Creds $Part
	try { $clipboard = Get-Clipboard -Raw -ErrorAction Stop } catch { $clipboard = $null }
	if (Test-Path $logFile) { Remove-Item $logFile -Force }
	# a clean start: the test build's own settings go, all of them (OTClient keeps them in %APPDATA%\lunarisot\<name>\<name>\:
	# config.otml, and the action bars and hotkeys in settings\clientoptions.json: a slot set by an earlier run stayed set)
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if ($compact -and (Test-Path $settingsRoot)) { Remove-Item $settingsRoot -Recurse -Force }
	# (and the session marks: a run that had to kill its client left one, and the next start asked "did not close
	# normally: send a report?", which took this run's first keys; the release baseline beside it stays)
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	New-Item -ItemType Directory -Force $shots | Out-Null

	if ($Part -eq 'game') {
		# Bot Tester 7 next to the temple, standing still, for the whole game part
		if ($botRow.Count -lt 4) { throw "no character '$bot'" }
		if ((Invoke-Sql "SELECT COUNT(*) FROM players_online WHERE player_id = $($botRow[0])") -ne '0') { throw "$bot is online (another test?): not used" }
		Invoke-Sql "UPDATE players SET posx = $($temple[0]), posy = $($temple[1]), posz = $($temple[2]) WHERE id = $($botRow[0])" | Out-Null
		$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
		$env:TIBIAOT_BOT_STILL = '1'
		$botProc = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList "`"$R\setup\bot.php`"", '@bot7', $botPassword, "`"$bot`"", 900 -WindowStyle Hidden -PassThru
		$env:TIBIAOT_BOT_STILL = $null
		$botPassword = $null
	}

	if ($StaleMap) {
		# (part E's pixel proof: floor 7's stale twins, each with a deep floor's picture of the same zoom level inside)
		$mapDir = (Get-ChildItem "$client\data\things" -Directory | Select-Object -First 1).FullName
		$mapFiles = @(Get-ChildItem $mapDir -File | Where-Object { $_.Name -match '^minimap-\d+-\d+-\d+-\d+-[0-9a-f]{64}\.bmp\.lzma$' })
		foreach ($f in $mapFiles) {
			$m = [regex]::Match($f.Name, '^minimap-(\d+)-(\d+)-(\d+)-(\d+)-')
			if ([int]$m.Groups[4].Value -ne 7) { continue }
			$donor = @($mapFiles | Where-Object { $_.Name -match "^minimap-$($m.Groups[1].Value)-\d+-\d+-(1[3-5])-" })[0]
			if (-not $donor) { continue }
			$twin = Join-Path $mapDir ("minimap-{0}-{1}-{2}-{3}-{4}.bmp.lzma" -f $m.Groups[1].Value, $m.Groups[2].Value, $m.Groups[3].Value, $m.Groups[4].Value, ('0' * 64))
			[IO.File]::Copy($donor.FullName, $twin, $true)
			$staleTwins += $twin
		}
		Write-Host "NOTE -StaleMap: $($staleTwins.Count) stale twins of floor 7's minimap files put beside them"
		if (-not (Test-Path "$client\.lunaris-update\installed.json")) { Write-Host 'NOTE this build has no release baseline: it cannot tell its own map files from stale ones' }
	}
	$otc = Start-Client
	$h = $otc.MainWindowHandle
	Set-WindowSize $h
	# the first start of a build with a release shows What's New before any module (this test's too) loads: a player
	# presses Enter (Continue). Without the test's first line after 8 s, the runner does that, with a picture first
	for ($t = 0; $t -lt 32 -and -not ((Read-Log) | Select-String '\[DEEP\]' -Quiet); $t++) { Start-Sleep -Milliseconds 250 }
	if ($StaleMap) {
		$left = @($staleTwins | Where-Object { Test-Path -LiteralPath $_ }).Count
		Write-Host "NOTE -StaleMap: the client's start removed $($staleTwins.Count - $left) of the $($staleTwins.Count) stale twins"
	}
	if (-not ((Read-Log) | Select-String '\[DEEP\]' -Quiet)) {
		[LtcRealInput]::Shot($h, "$shots\l0-first-start.png")
		Invoke-RealInput $h 'key' 'enter' | Out-Null
		Write-Host 'did 0 key enter (the first start waited: What''s New, Continue)'
	}

	$done = @{}
	$deadline = (Get-Date).AddSeconds($(switch ($Part) { 'game' { 1200 } 'minimap' { 900 } 'cancel' { 120 } default { 300 } }))
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 150
		if ($otc.HasExited) { break }
		$lines = Read-Log
		foreach ($m in ($lines | Select-String '\[DEEP\] DO (\d+) (\S+)(?: (.*))?$')) {
			$n = [int]$m.Matches[0].Groups[1].Value
			if ($done.ContainsKey($n)) { continue }
			$done[$n] = $true
			$action = $m.Matches[0].Groups[2].Value
			$arg = $m.Matches[0].Groups[3].Value.Trim()
			$result = $null
			switch ($action) {
				# (the website's rule, functions_custom.php tibiaot_public_player_sql: no staff character, no staff account)
				'online' { $result = Invoke-Sql 'SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id JOIN accounts a ON a.id = p.account_id WHERE p.group_id < 4 AND a.type < 4' }
				'offline' { $result = if (Wait-Offline 300) { 'yes' } else { 'no' } }
				'depot' {
					# (only while the character is out of the game: the server would save its old place over it)
					if (Wait-Offline 300) {
						Invoke-Sql "UPDATE players SET posx = $($depot[0]), posy = $($depot[1]), posz = $($depot[2]) WHERE account_id = $accountId AND name = '$($names[0])'" | Out-Null
						$result = 'yes'
					} else { $result = 'no' }
				}
				'silent' {
					# (Windows completes each connection into the listener's queue by itself; nobody ever reads one)
					if (-not $silent) {
						$silent = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback, 0)
						$silent.Start()
					}
					$result = $silent.LocalEndpoint.Port
				}
				'expect' {
					# the colours our minimap gives these squares (the same map, the same tool as the build)
					$colours = @(& "$R\deploy\ltc\minimap\make-minimap.ps1" -At $arg | ForEach-Object { if ($_ -match ' rgb=(\d+,\d+,\d+) ') { $Matches[1] } else { '-' } })
					$result = $colours -join ';'
				}
				'memory' {
					$otc.Refresh()
					$result = 'private={0} working={1}' -f [Math]::Round($otc.PrivateMemorySize64 / 1MB), [Math]::Round($otc.WorkingSet64 / 1MB)
				}
				'scene' {
					$v = $arg -split ' '
					$scenes += Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1", '-Seconds', $v[1], $v[0] `
						-RedirectStandardOutput "$shots\scene-$($v[0]).txt" -RedirectStandardError "$shots\scene-$($v[0]).err.txt" -WindowStyle Hidden -PassThru
				}
				'restart' {
					# the window's close button, then a new start with the mod's next phase
					[LtcRealInput]::Close($h)
					if (-not $otc.WaitForExit(30000)) { throw 'the client did not close within 30 s of its close button' }
					Copy-Item $logFile "$shots\client-before-restart.log" -Force -ErrorAction SilentlyContinue
					Write-Creds $arg
					Remove-Item $logFile -Force -ErrorAction SilentlyContinue
					# (the new process counts its requests from 1 again: no old answer may match one)
					Remove-Item "$mod\ack.txt" -Force -ErrorAction SilentlyContinue
					$otc = Start-Client
					$h = $otc.MainWindowHandle
					# (the size it was closed at must come back by itself: not set again)
					$done = @{}
					$result = 'started'
				}
				default { $result = Invoke-RealInput $h $action $arg $password $shots }
			}
			Write-Host "did $n $action$(if ($action -ne 'typesecret' -and $arg) { ' ' + $arg })$(if ($null -ne $result) { ' -> ' + $result })"
			if ($action -eq 'restart') {
				# (the new process's log starts again at request 1; the old log's DONE of its phase must not end the run)
				$lines = @()
				break
			}
			[IO.File]::WriteAllText("$mod\ack.txt", "$n $result", (New-Object Text.UTF8Encoding $false))
		}
		if ($lines | Select-String '\[DEEP\] DONE(?!.*\(phase (game|minimap)\))' -Quiet) { break }
	}
	if ($otc -and -not $otc.HasExited) { [LtcRealInput]::Shot($otc.MainWindowHandle, "$shots\end.png") }
} finally {
	if ($otc -and -not $otc.HasExited) {
		# (a run that stopped in the game logs out first, so the close is a normal one: Ctrl+L, as the test does)
		if ($Part -in 'game', 'minimap') {
			try { Invoke-RealInput $otc.MainWindowHandle 'key' 'ctrl+l' | Out-Null; Start-Sleep -Seconds 3 } catch {}
		}
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Copy-Item $logFile "$shots\client.log" -Force -ErrorAction SilentlyContinue
	$twinsLeft = @($staleTwins | Where-Object { Test-Path -LiteralPath $_ })
	foreach ($twin in $twinsLeft) { Remove-Item -LiteralPath $twin -Force -ErrorAction SilentlyContinue }
	if ($twinsLeft.Count) { Write-Host "NOTE -StaleMap: the $($twinsLeft.Count) stale twins left at the end removed" }
	if ($silent) { try { $silent.Stop() } catch {} }
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
	if ($testPosts.Count) {
		try { Invoke-Sql "DELETE FROM myaac_news WHERE id IN ($($testPosts -join ',')) AND title LIKE 'Deep Check Post %'" | Out-Null; Write-Host 'NOTE the test news posts removed' } catch { Write-Host "FAIL the test news posts were not removed: $_"; $failed++ }
	}
	if ($null -ne $clipboard) { try { Set-Clipboard -Value $clipboard } catch {} }
	$password = $null
	foreach ($s in $scenes) { try { $s | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue } catch {} }
	if ($botProc -and -not $botProc.HasExited) { try { $botProc.Kill() } catch {} }
	# never under a character still in the game: the server would save it into rows that are gone (it drops a character
	# whose client closed within about 3 minutes)
	if (-not (Wait-Offline 300)) {
		Write-Host "FAIL a test character stayed in the game: the test account $accountId is left in place (remove it once the character is out)"; $failed++
	} else {
		try { Invoke-Sql "DELETE FROM accounts WHERE id = $accountId AND email = '$email'; DELETE FROM account_sessions WHERE account_id = $accountId;" | Out-Null } catch { Write-Host "FAIL the test account was not removed: $_"; $failed++ }
	}
	# the problem report the game part sent (its words hold this run's word): its files and its index line go again
	if ($Part -eq 'game') {
		try {
			$reportsRoot = "$R\login-server\reports"
			foreach ($json in Get-ChildItem $reportsRoot -Recurse -Filter '*.json' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $runStart }) {
				if ([IO.File]::ReadAllText($json.FullName).Contains($runWord)) {
					$id = [IO.Path]::GetFileNameWithoutExtension($json.Name)
					Get-ChildItem $json.DirectoryName -Filter "$id*" | Remove-Item -Force
					foreach ($index in Get-ChildItem $reportsRoot -Filter 'index-*.tsv') {
						$kept = @(Get-Content $index.FullName | Where-Object { -not $_.Contains($id) })
						[IO.File]::WriteAllText($index.FullName, $(if ($kept.Count) { ($kept -join "`n") + "`n" } else { '' }), (New-Object Text.UTF8Encoding $false))
					}
					Write-Host "NOTE the test's problem report $id removed"
				}
			}
		} catch { Write-Host "NOTE the test's problem report was not removed: $_" }
	}
	if ($Part -eq 'game' -and $botRow.Count -ge 4) {
		for ($t = 0; $t -lt 60 -and (Invoke-Sql "SELECT COUNT(*) FROM players_online WHERE player_id = $($botRow[0])") -ne '0'; $t++) { Start-Sleep 2 }
		try { Invoke-Sql "UPDATE players SET posx = $($botRow[1]), posy = $($botRow[2]), posz = $($botRow[3]) WHERE id = $($botRow[0])" | Out-Null } catch { Write-Host "NOTE $bot's place was not put back: $_" }
	}
}

$logLines = @(Get-Content "$shots\client-before-restart.log" -ErrorAction SilentlyContinue) + @(Read-Log)
$lines = @($logLines | Where-Object { $_ -match '\[DEEP\] (PASS|FAIL|DONE|NOTE|FINDING)' } | ForEach-Object { $_ -replace '^.*\[DEEP\] ', '' })
$lines | ForEach-Object { Write-Host $_ }
Check (@($lines | Where-Object { $_ -match '^DONE \d+ passed, 0 failed' }).Count -ge 1 -and @($lines | Where-Object { $_ -match '^DONE \d+ passed, [1-9]' }).Count -eq 0) 'the client test finished with no failure'
Check ((Invoke-Sql "SELECT COUNT(*) FROM accounts WHERE id = $accountId") -eq '0') 'the test account is gone again'
$errors = @($logLines | Where-Object { ($_ -cmatch '\[error\]|LUA ERROR|ERROR:') -and $_ -notmatch 'Invalid thing type client id 0' })
Check ($errors.Count -eq 0) "no client errors in its log ($($errors.Count))"
$errors | Select-Object -First 8 | ForEach-Object { Write-Host "  $_" }
Write-Host "pictures and logs: $shots"
if ($failed) { Write-Host "deep-run: $failed failed"; exit 1 }
Write-Host 'deep-run: all passed'
