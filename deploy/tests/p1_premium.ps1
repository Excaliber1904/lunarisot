# Runs deploy/tests/p1_premium.lua with "Web Tester" (an account without premium time) logged in by the test bot.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p1_premium.ps1 [-Restart]
param([switch]$Restart)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$password = [regex]::Match((Get-Content "$R\setup\accounts.local.sql" -Raw), 'email: webtest@tibiaot\.test\s+password: (\S+)').Groups[1].Value
if (-not $password) { throw 'Web Tester password not found in setup\accounts.local.sql' }
$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Seconds', '25', 'p1_premium')
if ($Restart) {
	# restart first (without the test), so Web Tester logs in to the restarted server
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Restart -Seconds 5
}
$env:TIBIAOT_BOT_STILL = '1'
$bot = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList "`"$R\setup\bot.php`"", 'webtest@tibiaot.test', $password, '"Web Tester"', 40 -WindowStyle Hidden -PassThru
Start-Sleep 4
& powershell.exe @runArgs
$bot | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
