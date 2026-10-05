# g05 (deploy/canary/fixes/g05-vip-login-queue.diff): LunarisOT VIP goes first in the login queue. maxPlayers is set to 1
# in server\config.lua (a copy kept and put back byte for byte: maxPlayers is not one of deploy\config-settings.lua's
# settings), Canary restarted, and with Bot Tester 1 holding the one place:
#   Bot Tester 2 (no VIP) waits at place 1; Bot Tester 3 (VIP, its account's vip_until read at login by g01) waits at
#   place 1 ahead of it, and Bot Tester 2 is at place 2 from then on; once Bot Tester 1 left, Bot Tester 3 gets in and Bot
#   Tester 2 still waits; while Bot Tester 3 plays, Bot Tester 2 is at place 1 (the old code erased Bot Tester 3's entry
#   from the wrong list); once it left, Bot Tester 2 gets in.
# Then config.lua is put back and Canary restarted again, so the server ends as it started (a config reload would also
# take maxPlayers back and keeps the settings read once at startup: p6_config_reload.ps1). Restarts: tell the other
# chats first.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_engine_queue.ps1
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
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
	$p = Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", "@bot$n", $botPassword, "`"Bot Tester $n`"", $seconds -RedirectStandardOutput $out -WindowStyle Hidden -PassThru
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
$configPath = "$R\server\config.lua"
$configBytes = [IO.File]::ReadAllBytes($configPath)
$latin1 = [Text.Encoding]::GetEncoding(28591)
$configText = $latin1.GetString($configBytes)
if (([regex]::Matches($configText, '(?m)^maxPlayers = 0\r?$')).Count -ne 1) { throw 'config.lua has no single "maxPlayers = 0" line' }
try {
	$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
	Invoke-Sql "UPDATE accounts SET vip_until = $($now + 86400) WHERE id = $($accounts[3][0])" | Out-Null
	Invoke-Sql "UPDATE accounts SET vip_until = 0 WHERE id = $($accounts[2][0])" | Out-Null
	Invoke-Sql "UPDATE players SET posx = 32373, posy = 32236, posz = 7 WHERE name = 'Bot Tester 3'" | Out-Null
	[IO.File]::WriteAllBytes($configPath, $latin1.GetBytes(([regex]::Replace($configText, '(?m)^maxPlayers = 0(\r?)$', 'maxPlayers = 1$1'))))
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Restart -Seconds 4 p2_vip_engine_queue_on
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
	[IO.File]::WriteAllBytes($configPath, $configBytes)
	Invoke-Sql "UPDATE accounts SET vip_until = $($accounts[3][1]) WHERE id = $($accounts[3][0])" | Out-Null
	Invoke-Sql "UPDATE accounts SET vip_until = $($accounts[2][1]) WHERE id = $($accounts[2][0])" | Out-Null
	$same = [Linq.Enumerable]::SequenceEqual([byte[]][IO.File]::ReadAllBytes($configPath), [byte[]]$configBytes)
	Write-Host "config.lua put back byte for byte: $same"
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Restart -Seconds 4 p2_vip_engine_queue_off
	Invoke-Sql "UPDATE players SET posx = $($pos3[0]), posy = $($pos3[1]), posz = $($pos3[2]) WHERE name = 'Bot Tester 3'" | Out-Null
}
Write-Host ("DONE {0} passed, {1} failed" -f $script:passed, $script:failed)
