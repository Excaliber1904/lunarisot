# Engine chat J (2026-10-05), `j04-resting-areas`: runs j04_resting_status.lua with Bot Tester 1's client recording every
# Resting Area status it receives (setup/bot.php TIBIAOT_BOT_RESTING), then compares (j04_resting_status_check.php).
# Server 2 by default (the test moves Bot Tester 1 and sets its daily reward streak; all put back). Never pipe this
# script's output (run.ps1 hangs): start it with Start-Process and output files. Results: logs\j04-resting-status-<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\j04_resting_status.ps1 [-Server 2]
param([ValidateSet(1, 2)][int]$Server = 2)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out = "$R\logs\j04-resting-status-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$env:TIBIAOT_BOT_RESTING = "$out\resting-received.jsonl"
try {
	$p = Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', [string]$Server, '-Bots', '1', '-Seconds', '50', 'j04_resting_status') `
		-RedirectStandardOutput "$out\run.txt" -RedirectStandardError "$out\run.err.txt" -WindowStyle Hidden -PassThru
	$p | Wait-Process
} finally {
	$env:TIBIAOT_BOT_RESTING = $null
}
Get-Content "$out\run.txt" | Select-String '\[test j04_resting_status\] (FAIL|DONE)' | ForEach-Object { $_.Line }
& "$R\tools\php\php.exe" "$PSScriptRoot\j04_resting_status_check.php" "$out\run.txt" "$out\resting-received.jsonl"
$code = $LASTEXITCODE
Write-Host "Results in $out"
exit $code
