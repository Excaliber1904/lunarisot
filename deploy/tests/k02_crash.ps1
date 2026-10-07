# The crash test of `k02-kv-savepoint` (engine chat K, 2026-10-07; LAUNCH-PLAN finding (60)). SERVER 2 ONLY: it kills
# server 2's canary.exe once (Stop-Process -Force by its full path, never another canary.exe) and starts it again with the
# exe it has (no sync: a test build stays). Announce it to the other chats first. Built on deploy\tests\j02_crash.ps1.
#   1. k02_crash_a (Bot Tester 1 online): a boss cooldown (a key), a rope (an item) and a key the database refuses (a test
#      trigger); the bot's client logs out (its save); kill; start.
#   2. k02_crash_b: the rope and the cooldown came back (the logout save went through beside the refused key; before k02
#      it failed whole and both were lost); the trigger dropped, the bot put back.
# If part b never ran, the trigger is dropped here (it refuses only the test's own keys meanwhile).
# Never pipe this script (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\k02_crash.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

function Stop-Canary2Hard {
	$c = Get-Canary2
	if (-not $c) { throw 'server 2 is not running' }
	Stop-Process -Id $c.Id -Force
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

# drops the test trigger straight in server 2's database (when part b could not)
function Remove-TestTrigger {
	& "$R\tools\php\php.exe" "$PSScriptRoot\k02_drop_trigger.php"
}

if (-not (Get-Canary2)) { throw 'server 2 must be running (with /test): run.ps1 -Server 2 starts it' }
Write-Host "server 2 exe sha256 $((Get-FileHash "$s2\canary.exe").Hash.Substring(0, 16))"
$partB = $false
try {
	# 1. a key, an item and a refused key, then the bot's logout
	$canaryLog = Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1
	$logoutsBefore = @(Select-String -Path $canaryLog.FullName -Pattern 'Bot Tester 1 has logged out').Count
	# (the log may hold earlier tests' lines: only this test's are shown below)
	$linesBefore = @(Get-Content $canaryLog.FullName).Count
	Invoke-Run @('-Bots', '1', '-Seconds', '20', 'k02_crash_a')
	for ($t = 0; @(Select-String -Path $canaryLog.FullName -Pattern 'Bot Tester 1 has logged out').Count -le $logoutsBefore; $t++) {
		if ($t -ge 60) { throw 'Bot Tester 1 did not log out within 60 s after k02_crash_a' }
		Start-Sleep 1
	}
	Start-Sleep 2
	Write-Host 'the logout save (from the log):'
	@(Get-Content $canaryLog.FullName) | Select-Object -Skip $linesBefore | Select-String 'Some of Bot Tester 1|Error occurred saving player|Failed to save player Bot Tester 1|The database refused the key' | Select-Object -Last 6 | ForEach-Object { Write-Host "  $($_.Line)" }
	Stop-Canary2Hard
	$null = Start-Canary2

	# 2. both back? then the trigger dropped and the bot put back
	Invoke-Run @('-Bots', '1', '-Seconds', '20', 'k02_crash_b')
	$partB = $true
} finally {
	if (-not $partB) { Remove-TestTrigger }
}
