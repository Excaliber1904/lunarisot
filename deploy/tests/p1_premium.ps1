# Runs deploy/tests/p1_premium.lua with "Web Tester" (an account without premium time) logged in by the test bot.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_premium.ps1 [-Restart] [-Server 2]
# (-Server 2: R1, the beta readiness chat, 2026-10-16; systems-suite.ps1 runs it there: its database lunaris_test2,
# its bots through server 2's login server on 8188 and game port 7272)
param([switch]$Restart, [ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$password = [regex]::Match((Get-Content "$R\setup\accounts.local.sql" -Raw), 'email: webtest@tibiaot\.test\s+password: (\S+)').Groups[1].Value
if (-not $password) { throw 'Web Tester password not found in setup\accounts.local.sql' }
$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', $Server, '-Seconds', '25', 'p1_premium')
if ($Restart) {
	# restart first (without the test), so Web Tester logs in to the restarted server
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Restart -Seconds 5
}
$env:TIBIAOT_BOT_STILL = '1'
$botArgs = @("`"$R\setup\bot.php`"", 'webtest@tibiaot.test', $password, '"Web Tester"', 40)
if ($Server -eq 2) { $botArgs += ';', '127.0.0.1', '7272'; $env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login' }
$bot = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList $botArgs -WindowStyle Hidden -PassThru
Start-Sleep 4
& powershell.exe @runArgs
$bot | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
