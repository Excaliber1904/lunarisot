# Astra 02 X-01 (engine fix h01-coins-one-step): starts the "website" locker (p2_coins_one_step_locker.php) and runs the
# game test p2_coins_one_step.lua with Bot Tester 1 on server 1 (or 2). Exit code 1 if a check failed.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_coins_one_step.ps1 [-Server 2]
# (-Server 2: R1, the beta readiness chat, 2026-10-16; engine-suite.ps1 runs it there: its database lunaris_test2,
# its bots through server 2's login server on 8188 and game port 7272)
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$env:TEMP\p2_coins_one_step_locker.txt"
Remove-Item $out -ErrorAction SilentlyContinue
$locker = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\p2_coins_one_step_locker.php`"", $Server -WindowStyle Hidden -RedirectStandardOutput $out -PassThru
try {
	$lines = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 1 -Seconds 30 p2_coins_one_step
	$lines | ForEach-Object { Write-Host $_ }
} finally {
	$locker | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	if (-not $locker.HasExited) { $locker | Stop-Process -Force }
}
Get-Content $out -ErrorAction SilentlyContinue | ForEach-Object { Write-Host $_ }
if (($lines -match '\] FAIL |\[(error|critical)\]') -or -not ($lines -match '\] PASS ')) { exit 1 }
