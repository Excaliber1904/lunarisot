# Runs deploy/tests/p2_vip_engine.lua (VIP and Loyalty v2 step 4, D78: the engine perks g01-g04 and g06's look text)
# with Bot Tester 1 logged in by its own client, which casts Avatar of Steel ("uteta res eq") about 24 s and 36 s after
# its login; then p2_vip_engine_cleanup once the bot logged out, and puts back its account's VIP time and its Gift of
# Life storage (the test puts back the rest itself: boots, spell, wheel stages, health).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_vip_engine.ps1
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
$GIFT_OF_LIFE_COOLDOWN = 43200
$saved = Invoke-Sql "SELECT p.id, p.account_id, a.vip_until FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = 'Bot Tester 1'"
if (-not $saved) { throw 'Bot Tester 1 not found (setup\bot-accounts.local.sql)' }
$v = $saved -split "`t"
$storage = Invoke-Sql "SELECT value FROM player_storage WHERE player_id = $($v[0]) AND ``key`` = $GIFT_OF_LIFE_COOLDOWN"
$botOut = "$R\logs\p2_vip_engine-bot.log"
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
try {
	$env:TIBIAOT_BOT_STILL = '1'
	$bot = Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", '@bot1', $botPassword, '"Bot Tester 1"', 70, '"@wait 24;uteta res eq;@wait 12;uteta res eq"' `
		-RedirectStandardOutput $botOut -WindowStyle Hidden -PassThru
	Start-Sleep 4
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Seconds 55 p2_vip_engine
	$bot | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	Start-Sleep 8 # the bot logs out and saves
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Seconds 6 p2_vip_engine_cleanup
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
