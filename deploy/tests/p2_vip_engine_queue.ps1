# g05 (deploy/canary/fixes/g05-vip-login-queue.diff): LunarisOT VIP goes first in the login queue. maxPlayers is set to 1
# in server2\config.lua (a copy kept and put back byte for byte: maxPlayers is not one of deploy\config-settings.lua's
# settings), server 2 restarted, and with Bot Tester 1 holding the one place:
#   Bot Tester 2 (no VIP) waits at place 1; Bot Tester 3 (VIP, its account's vip_until read at login by g01) waits at
#   place 1 ahead of it, and Bot Tester 2 is at place 2 from then on; once Bot Tester 1 left, Bot Tester 3 gets in and Bot
#   Tester 2 still waits; while Bot Tester 3 plays, Bot Tester 2 is at place 1 (the old code erased Bot Tester 3's entry
#   from the wrong list); once it left, Bot Tester 2 gets in.
# Then config.lua is put back and server 2 restarted again, so it ends as it started (a config reload would also take
# maxPlayers back and keeps the settings read once at startup: p6_config_reload.ps1).
# SERVER 2 only (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15): it edited server 1's
# config.lua and restarted server 1 twice. Server 2 is stopped and started here on its own exe and config (run.ps1's
# -Restart and setup-server2.ps1 -Sync would remake config.lua from server 1's); its database lunaris_test2, its login
# server on 8188, its game port 7272. It STOPS AND STARTS SERVER 2 twice: announce it to the other chats first.
# engine-suite.ps1 -WithRestarts runs it.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_engine_queue.ps1
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
# the server's lease for the whole run (run.ps1's calls below run inside it; it frees itself when this process ends)
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server 2 -Root $R
$php = "$R\tools\php\php.exe"
$s2 = "$R\server2"
$configPath = "$s2\config.lua"
$configBytes = [IO.File]::ReadAllBytes($configPath)
$latin1 = [Text.Encoding]::GetEncoding(28591)
$configText = $latin1.GetString($configBytes)
$database = [regex]::Match($configText, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
if ($database -ne 'lunaris_test2') { throw "server2\config.lua names the database '$database', not lunaris_test2: run setup-server2.ps1 first" }
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match($configText, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }
function Stop-Canary2 {
	$c = Get-Canary2
	if ($c) {
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
		$c | Wait-Process -Timeout 180 -ErrorAction SilentlyContinue
		if (Get-Process -Id $c.Id -ErrorAction SilentlyContinue) { throw 'server 2 did not stop within 3 minutes' }
		Write-Host "server 2 stopped (saved) at $(Get-Date -Format HH:mm:ss)"
	}
}
# starts server 2 on its own exe and config with /test enabled (as run.ps1 does, without its -Sync)
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	$env:TIBIAOT_TEST_DIR = "$R\deploy\tests" -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$R\logs\server2\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$R\logs\server2\canary-$stamp.err.log" | Out-Null
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Write-Host "server 2 online at $(Get-Date -Format HH:mm:ss) ($log)"
}
$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and ($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') }).Count
if ($busy -gt 0) { throw "another test's bots are running on server 2 ($busy process(es))" }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login' # (bot.php's session login on server 2's login server)
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
$env:TIBIAOT_BOT_STILL = '1'
$script:passed = 0
$script:failed = 0
function Check([bool]$ok, [string]$text) {
	if ($ok) { $script:passed++; Write-Host "PASS $text" } else { $script:failed++; Write-Host "FAIL $text" }
}
# one login of Bot Tester <n> for <seconds>, each with its own output file: a refused login prints its reason and ends
# at once; one that got in runs on (and prints only at its end). @{ In; Place (waiting list place or 0); Text; Process }
$logDir = "$env:TEMP\p2_vip_engine_queue"
New-Item -ItemType Directory -Force $logDir | Out-Null
$script:tries = 0
function Try-Login([int]$n, [int]$seconds) {
	$script:tries++
	$out = "$logDir\try$($script:tries)-bot$n.log"
	$p = Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", "@bot$n", $botPassword, "`"Bot Tester $n`"", $seconds, ';', '127.0.0.1', '7272' -RedirectStandardOutput $out -WindowStyle Hidden -PassThru
	$p | Wait-Process -Timeout 5 -ErrorAction SilentlyContinue
	$text = ((Get-Content $out -ErrorAction SilentlyContinue) -join ' ').Trim()
	$place = 0
	if ($text -match 'place (\d+) on the waiting list') { $place = [int]$Matches[1] }
	@{ In = (-not $p.HasExited) -or ($text -match '\bOK\b'); Place = $place; Text = $text; Process = $p }
}
# the players the website's table lists as online (tibiaot_players_online.lua keeps it at every login and logout)
function Get-Online { [int](Invoke-Sql "SELECT COUNT(*) FROM players_online") }

$accounts = @{}
foreach ($n in 2, 3) {
	$row = Invoke-Sql "SELECT a.id, a.vip_until FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = 'Bot Tester $n'"
	if (-not $row) { throw "Bot Tester $n not found (setup\bot-accounts.local.sql)" }
	$accounts[$n] = $row -split "`t"
}
# Bot Tester 3 plays from Thais' temple (its own square may be outside a protection zone, where a fight can refuse its
# logout and keep the character in the game); its square is put back after the last restart
$pos3 = (Invoke-Sql "SELECT posx, posy, posz FROM players WHERE name = 'Bot Tester 3'") -split "`t"
if (([regex]::Matches($configText, '(?m)^maxPlayers = 0\r?$')).Count -ne 1) { throw 'server2\config.lua has no single "maxPlayers = 0" line' }
try {
	Stop-Canary2
	$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
	Invoke-Sql "UPDATE accounts SET vip_until = $($now + 86400) WHERE id = $($accounts[3][0])" | Out-Null
	Invoke-Sql "UPDATE accounts SET vip_until = 0 WHERE id = $($accounts[2][0])" | Out-Null
	Invoke-Sql "UPDATE players SET posx = 32373, posy = 32236, posz = 7 WHERE name = 'Bot Tester 3'" | Out-Null
	[IO.File]::WriteAllBytes($configPath, $latin1.GetBytes(([regex]::Replace($configText, '(?m)^maxPlayers = 0(\r?)$', 'maxPlayers = 1$1'))))
	Start-Canary2
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server 2 -Seconds 4 p2_vip_engine_queue_on
	Start-Sleep 3 # the god logged out

	$holder = Try-Login 1 30
	Check $holder.In "Bot Tester 1 takes the one place ($($holder.Text))"
	Start-Sleep 2
	$a = Try-Login 2 30
	Check ((-not $a.In) -and $a.Place -eq 1) "the server is full: Bot Tester 2 (no VIP) waits at place 1 ($($a.Text))"
	$b = Try-Login 3 30
	Check ((-not $b.In) -and $b.Place -eq 1) "Bot Tester 3 (VIP) waits at place 1, ahead of it ($($b.Text))"
	$c = Try-Login 2 30
	Check ((-not $c.In) -and $c.Place -eq 2) "Bot Tester 2 is now at place 2 ($($c.Text))"
	# both keep their places by trying again (a place is kept 20 s after a try); once Bot Tester 1 left, the next try of
	# the VIP gets in, and Bot Tester 2 never does before it
	$order, $vip, $until = $true, $null, (Get-Date).AddSeconds(60)
	while ((Get-Date) -lt $until) {
		Start-Sleep 2
		$b = Try-Login 3 30
		if ($b.In) { $vip = $b; break }
		$c = Try-Login 2 30
		if ($c.In -or $b.Place -ne 1 -or $c.Place -ne 2) {
			$order = $false
			Write-Host "  while waiting: Bot Tester 3: $($b.Text) | Bot Tester 2: $($c.Text)"
			break
		}
	}
	Check ($order -and $holder.Process.HasExited -and $vip) "while the server was full, the VIP kept place 1 and the other place 2; once Bot Tester 1 left, the VIP got its place"
	if ($vip) {
		Start-Sleep 2
		$c = Try-Login 2 30
		Check ((-not $c.In) -and $c.Place -eq 1) "while the VIP plays, Bot Tester 2 is at place 1 (the VIP's entry left the priority list: $($c.Text))"
		$vip.Process | Wait-Process -Timeout 40 -ErrorAction SilentlyContinue
		# (Bot Tester 3's square is outside a protection zone: a logout can be refused for a while after a fight, and
		# the character stays in the game until it may leave)
		for ($t = 0; $t -lt 60 -and (Get-Online) -gt 0; $t++) { Start-Sleep 1 }
		Write-Host "  the VIP's character left the game $t s after its client"
		$c = Try-Login 2 8
		Check $c.In "after the VIP left, Bot Tester 2 gets in ($($c.Text))"
		$c.Process | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
	}
	Start-Sleep 3
} finally {
	Stop-Canary2
	[IO.File]::WriteAllBytes($configPath, $configBytes)
	Invoke-Sql "UPDATE accounts SET vip_until = $($accounts[3][1]) WHERE id = $($accounts[3][0])" | Out-Null
	Invoke-Sql "UPDATE accounts SET vip_until = $($accounts[2][1]) WHERE id = $($accounts[2][0])" | Out-Null
	Invoke-Sql "UPDATE players SET posx = $($pos3[0]), posy = $($pos3[1]), posz = $($pos3[2]) WHERE name = 'Bot Tester 3'" | Out-Null
	$same = [Linq.Enumerable]::SequenceEqual([byte[]][IO.File]::ReadAllBytes($configPath), [byte[]]$configBytes)
	Check $same 'server2\config.lua put back byte for byte'
	Start-Canary2
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server 2 -Seconds 4 p2_vip_engine_queue_off
	# (R1, 2026-10-16: Bot Tester 3 played as a VIP and got the VIP mounts; VIP takes them away at a login once it has
	# ended, data/libs/systems/vip.lua: one short login with its VIP time put back, so the bot ends as it started)
	$back = Try-Login 3 5
	$back.Process | Wait-Process -Timeout 20 -ErrorAction SilentlyContinue
	Start-Sleep 3 # the logout's save
}
Write-Host ("DONE {0} passed, {1} failed" -f $script:passed, $script:failed)
if ($script:failed) { exit 1 }
