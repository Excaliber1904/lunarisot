# Checks that the login server tells the client every account is premium when config.lua has freePremium = true
# (the client otherwise shows free-account screens such as the "Premium Features" panel). Logs in through the real
# login webservice with Web Tester's account, which has no premium days. Needs the local stack running.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\login-premium-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

$free = [regex]::Match([IO.File]::ReadAllText("$R\deploy\config-settings.lua"), '(?m)^freePremium\s*=\s*(\w+)').Groups[1].Value
Check ($free -eq 'true') "config-settings.lua: freePremium = true"
$password = [regex]::Match((Get-Content "$R\setup\accounts.local.sql" -Raw), 'email: webtest@tibiaot\.test\s+password: (\S+)').Groups[1].Value
$body = @{ type = 'login'; email = 'webtest@tibiaot.test'; password = $password } | ConvertTo-Json
$reply = Invoke-RestMethod -Uri 'http://127.0.0.1:8088/login' -Method Post -Body $body -ContentType 'application/json'
$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$days = ([int64]$reply.session.premiumuntil - $now) / 86400
Check ($reply.session.ispremium -eq $true) "login reply: ispremium = $($reply.session.ispremium) for an account with 0 premium days"
Check ($days -gt 364 -and $days -le 365) ("login reply: premium until {0:N1} days from now" -f $days)
if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'The login server reports free premium'
