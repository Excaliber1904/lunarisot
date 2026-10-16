# Runs deploy/tests/p2_vip_engine.lua (VIP and Loyalty v2 step 4, D78: the engine perks g01-g04 and g06's look text)
# with Bot Tester 1 logged in by its own client, which casts Avatar of Steel ("uteta res eq") about 24 s and 36 s after
# its login; then p2_vip_engine_cleanup once the bot logged out, and puts back its account's VIP time and its Gift of
# Life storage (the test puts back the rest itself: boots, spell, wheel stages, health).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_engine.ps1 [-Server 2]
# (-Server 2: R1, the beta readiness chat, 2026-10-16; engine-suite.ps1 runs it there: its database lunaris_test2,
# its bots through server 2's login server on 8188 and game port 7272)
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$config = [IO.File]::ReadAllText($(if ($Server -eq 2) { "$R\server2\config.lua" } else { "$R\server\config.lua" }))
$database = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$GIFT_OF_LIFE_COOLDOWN = 43200
$saved = Invoke-Sql "SELECT p.id, p.account_id, a.vip_until FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = 'Bot Tester 1'"
if (-not $saved) { throw 'Bot Tester 1 not found (setup\bot-accounts.local.sql)' }
$v = $saved -split "`t"
$storage = Invoke-Sql "SELECT value FROM player_storage WHERE player_id = $($v[0]) AND ``key`` = $GIFT_OF_LIFE_COOLDOWN"
$botOut = "$R\logs\p2_vip_engine-bot.log"
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
try {
	$env:TIBIAOT_BOT_STILL = '1'
	$botArgs = @("`"$R\setup\bot.php`"", '@bot1', $botPassword, '"Bot Tester 1"', 70, '"@wait 24;uteta res eq;@wait 12;uteta res eq"')
	if ($Server -eq 2) { $botArgs += '127.0.0.1', '7272'; $env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login' }
	$bot = Start-Process -FilePath $php -ArgumentList $botArgs `
		-RedirectStandardOutput $botOut -WindowStyle Hidden -PassThru
	Start-Sleep 4
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Seconds 55 p2_vip_engine
	$bot | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	Start-Sleep 8 # the bot logs out and saves
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Seconds 6 p2_vip_engine_cleanup
} finally {
	Invoke-Sql "UPDATE accounts SET vip_until = $($v[2]) WHERE id = $($v[1])" | Out-Null
	if ($storage) {
		Invoke-Sql "UPDATE player_storage SET value = $storage WHERE player_id = $($v[0]) AND ``key`` = $GIFT_OF_LIFE_COOLDOWN" | Out-Null
	} else {
		Invoke-Sql "DELETE FROM player_storage WHERE player_id = $($v[0]) AND ``key`` = $GIFT_OF_LIFE_COOLDOWN" | Out-Null
	}
	if (Test-Path $botOut) {
		Write-Host '--- the bot client:'
		Get-Content $botOut | ForEach-Object { Write-Host $_ }
	}
}
