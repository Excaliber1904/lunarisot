# Checks the premium time the game server sends the client (packet 0x9F), which the client shows on the character list
# after logging out. With free premium and 0 premium days Canary sent "until now + 1 day" ("1 day left"); every account
# is now kept at a year of premium at login (data/libs/systems/vip.lua), and the login resends it.
# Web Tester's account is emptied first (like a new account), then Web Tester logs in twice with the test bot.
# Needs the local stack running (Canary with the current datapack).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\premium-display-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { $out = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$out
}
$password = [regex]::Match((Get-Content "$R\setup\accounts.local.sql" -Raw), 'email: webtest@tibiaot\.test\s+password: (\S+)').Groups[1].Value
if (-not $password) { throw 'Web Tester password not found in setup\accounts.local.sql' }

function Get-PremiumDays {
	$env:TIBIAOT_BOT_STILL = '1'
	$env:TIBIAOT_BOT_PREMIUM = '1'
	try { $lines = & "$R\tools\php\php.exe" "$R\setup\bot.php" 'webtest@tibiaot.test' $password 'Web Tester' 8 } finally { $env:TIBIAOT_BOT_PREMIUM = $null }
	$days = @($lines | ForEach-Object { if ($_ -match 'premium (yes|no) until \d+ \(([\d.]+) days\)') { [double]$matches[2] } })
	Start-Sleep 3 # logout save
	, $days
}

Invoke-Sql "UPDATE accounts SET premdays = 0, premdays_purchased = 0, lastday = 0 WHERE email = 'webtest@tibiaot.test'" | Out-Null
$first = Get-PremiumDays
Check ($first.Count -ge 1) ("first login (account with 0 premium days): premium times sent: {0}" -f ($first -join ', '))
Check ($first.Count -ge 1 -and $first[-1] -ge 364) "first login: the last premium time sent is a year (the client keeps the last one)"
$db = Invoke-Sql "SELECT premdays FROM accounts WHERE email = 'webtest@tibiaot.test'"
Check ([int]$db -ge 364) "the account now has $db premium days"
$second = Get-PremiumDays
Check ($second.Count -ge 1 -and ($second | Where-Object { $_ -lt 364 }).Count -eq 0) ("second login: premium times sent: {0} (all a year)" -f ($second -join ', '))
if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'The client gets a year of premium'
