# The daily reward's crash test (the reward wall chat, 2026-10-07; CLAUDE.md section 3: money, items and the "done"
# flag change together). SERVER 2 ONLY: it kills server 2's canary.exe twice (Stop-Process -Force by its full path,
# never another canary.exe) and starts it again with the exe it has (no sync). Announce it to the other chats first.
#   1. rw_crash_a (Bot Tester 3 online): an open day saved, then a claim (two training swords, the mark, the next day,
#      the streak) while online; kill with the bot online, before any save; start.
#   2. rw_crash_b: none of it came back (the reward and its mark were lost together); a claim again, then the bot's
#      client logs out (its save); kill; start.
#   3. rw_crash_c: all of it came back together; the bot is put back.
# Never pipe this script (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\rw_claim_crash.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$bot = 'Bot Tester 3'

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
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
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

function Get-Log2 { Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1 }

# a part in the background; returns once its DONE is in the log (the bot is still online then)
function Start-Part([string]$name, [int]$seconds) {
	$out = "$logDir\$name-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
	$p = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Bots', '3', '-Seconds', "$seconds", $name `
		-RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
	$log = Get-Log2
	for ($t = 0; -not (Select-String -Path $log.FullName -Pattern "\[test $name\] DONE" -Quiet); $t++) {
		if ($t -ge 90) { throw "$name did not finish within 90 s" }
		Start-Sleep 1
		$log = Get-Log2
	}
	return @{ Process = $p; Out = $out; Log = $log.FullName }
}

if (-not (Get-Canary2)) { throw 'server 2 must be running (with /test): run.ps1 -Server 2 starts it' }

# 1. the claim while online, then the kill with the bot online
$a = Start-Part 'rw_crash_a' 60
Stop-Canary2Hard
$a.Process | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
Get-Content $a.Out | Where-Object { $_ -match '\[test ' }
$null = Start-Canary2

# 2. nothing came back; a claim again, then the bot's logout (its save), then the kill
$logoutsBefore = 0
$b = Start-Part 'rw_crash_b' 20
$logoutsBefore = @(Select-String -Path $b.Log -Pattern "$bot has logged out").Count
for ($t = 0; @(Select-String -Path $b.Log -Pattern "$bot has logged out").Count -le $logoutsBefore -and -not $b.Process.HasExited; $t++) {
	if ($t -ge 60) { throw "$bot did not log out within 60 s after rw_crash_b" }
	Start-Sleep 1
}
$b.Process | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
if (-not (Select-String -Path $b.Log -Pattern "$bot has logged out" -Quiet)) { throw "$bot never logged out after rw_crash_b" }
Start-Sleep 2
Stop-Canary2Hard
Get-Content $b.Out | Where-Object { $_ -match '\[test ' }
$null = Start-Canary2

# 3. all of it came back together; the bot is put back (its logout saves that)
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server 2 -Bots 3 -Seconds 20 rw_crash_c
