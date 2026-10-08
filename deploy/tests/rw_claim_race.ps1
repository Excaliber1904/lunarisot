# The daily reward's claim against a second database connection (the reward wall chat, 2026-10-07): starts the locker
# (rw_claim_race_locker.php, server 2's database) and runs the game test rw_claim_race.lua with Bot Tester 3 on server 2.
# Exit code 1 if a check failed.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\rw_claim_race.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
# (its output is read here: a run.ps1 that had to start Canary would hand it this pipe and never return)
if (-not (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server2\canary.exe" })) {
	throw 'server 2 must be running (with /test): run.ps1 -Server 2 starts it'
}
$out = "$env:TEMP\rw_claim_race_locker.txt"
Remove-Item $out -ErrorAction SilentlyContinue
$locker = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\rw_claim_race_locker.php`"" -WindowStyle Hidden -RedirectStandardOutput $out -PassThru
try {
	$lines = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server 2 -Bots 3 -Seconds 40 rw_claim_race
	$lines | ForEach-Object { Write-Host $_ }
} finally {
	$locker | Wait-Process -Timeout 90 -ErrorAction SilentlyContinue
	if (-not $locker.HasExited) { $locker | Stop-Process -Force }
}
Get-Content $out -ErrorAction SilentlyContinue | ForEach-Object { Write-Host $_ }
if (($lines -match '\] FAIL |\[(error|critical)\]') -or -not ($lines -match '\] PASS ')) { exit 1 }
