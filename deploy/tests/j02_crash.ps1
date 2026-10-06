# The crash test of `j02-kv-saved-with-player` (engine chat J, 2026-10-05; LAUNCH-PLAN Quests finding (35)). SERVER 2
# ONLY: it kills server 2's canary.exe twice (Stop-Process -Force by its full path, never another canary.exe) and
# starts it again with the exe it has (no sync: a test build stays). Announce it to the other chats first.
#   1. j02_crash_a (Bot Tester 1 online): a boss cooldown (a key) and a rope (an item); the bot's client logs out
#      (its save); kill; start.
#   2. j02_crash_b: both came back; then another cooldown and rope while online; kill with the bot online; start.
#   3. j02_crash_c: what came while online is lost, the key and the item alike; the bot is put back.
# Never pipe this script (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\j02_crash.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

function Stop-Canary2Hard {
	$c = Get-Canary2
	if (-not $c) { throw 'server 2 is not running' }
	Stop-Process -Id $c.Id -Force
	# (the process object answers; Get-Process -Id can still list a killed process while handles to it are open)
	if (-not $c.WaitForExit(30000)) { throw 'server 2 did not die' }
	Write-Host "server 2 killed (pid $($c.Id), no save) at $(Get-Date -Format HH:mm:ss)"
}

# starts server 2 as run.ps1 does, but without setup-server2.ps1 -Sync (the exe it has stays)
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	$warnings = @(Get-Content $log | Select-String '\[(warning|error|critical)\]').Count
	Write-Host "server 2 online again ($log), startup warnings/errors: $warnings"
	return $log
}

function Invoke-Run([string[]]$runArgs) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server 2 @runArgs
}

if (-not (Get-Canary2)) { throw 'server 2 must be running (with /test): run.ps1 -Server 2 starts it' }
Write-Host "server 2 exe sha256 $((Get-FileHash "$s2\canary.exe").Hash.Substring(0, 16))"

# 1. a key and an item, then the bot's logout
$canaryLog = Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1
$logoutsBefore = @(Select-String -Path $canaryLog.FullName -Pattern 'Bot Tester 1 has logged out').Count
Invoke-Run @('-Bots', '1', '-Seconds', '20', 'j02_crash_a')
for ($t = 0; @(Select-String -Path $canaryLog.FullName -Pattern 'Bot Tester 1 has logged out').Count -le $logoutsBefore; $t++) {
	if ($t -ge 60) { throw 'Bot Tester 1 did not log out within 60 s after j02_crash_a' }
	Start-Sleep 1
}
Start-Sleep 2
Stop-Canary2Hard
$null = Start-Canary2

# 2. both back? then more while online, and the kill with the bot online
$out = "$logDir\j02_crash_b-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
$b = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', '2', '-Bots', '1', '-Seconds', '60', 'j02_crash_b' `
	-RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
$canaryLog = Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1
for ($t = 0; -not (Select-String -Path $canaryLog.FullName -Pattern '\[test j02_crash_b\] DONE' -Quiet); $t++) {
	if ($t -ge 90) { throw 'j02_crash_b did not finish within 90 s' }
	Start-Sleep 1
}
if (-not (Select-String -Path $canaryLog.FullName -Pattern 'Bot Tester 1 has logged out' -Quiet)) { Write-Host 'the bot is still online: killing now' }
Stop-Canary2Hard
$b | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
Get-Content $out | Where-Object { $_ -match '\[test ' }
$null = Start-Canary2

# 3. lost the same way; the bot put back (its logout saves that)
Invoke-Run @('-Bots', '1', '-Seconds', '20', 'j02_crash_c')
