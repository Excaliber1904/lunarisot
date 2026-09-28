# Runs in-server datapack tests (deploy/tests/<name>.lua) through the god-only /test command.
# The /test command only exists when Canary runs with TIBIAOT_TEST_DIR set, so -Restart restarts Canary
# (Ctrl+C = save and exit) with it set. Prints the test's lines and every warning/error Canary logged meanwhile.
#
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Restart npc001_angus
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 40 npc001_angus other_test
param([switch]$Restart, [int]$Seconds = 20, [Parameter(ValueFromRemainingArguments)][string[]]$Names)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"

function Get-CanaryLog { Get-ChildItem "$R\logs\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1 }

if ($Restart -or -not (Get-Process canary -ErrorAction SilentlyContinue)) {
	$canary = Get-Process canary -ErrorAction SilentlyContinue
	if ($canary) {
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $canary.Id
		$canary | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
		if (Get-Process -Id $canary.Id -ErrorAction SilentlyContinue) { throw 'Canary did not stop within 2 minutes' }
	}
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	Start-Process -FilePath "$R\server\canary.exe" -WorkingDirectory "$R\server" -WindowStyle Minimized `
		-RedirectStandardOutput "$R\logs\canary-$stamp.log" -RedirectStandardError "$R\logs\canary-$stamp.err.log"
	$log = "$R\logs\canary-$stamp.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'Canary did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "Canary restarted with /test enabled ($log)"
	$startup = Get-Content $log | Select-String '\[(warning|error|critical)\]'
	Write-Host ("Startup warnings/errors: {0}" -f @($startup).Count)
	$startup | Select-Object -First 20 | ForEach-Object { Write-Host "  $($_.Line)" }
}

$log = (Get-CanaryLog).FullName
$from = (Get-Content $log).Count
$godPassword = [regex]::Match((Get-Content "$R\setup\accounts.local.sql" -Raw), 'email: @admin\s+password: (\S+)').Groups[1].Value
$commands = ($Names | ForEach-Object { "/test $_" }) -join ';'
$env:TIBIAOT_BOT_STILL = '1'
& $php "$R\setup\bot.php" '@admin' $godPassword 'GOD' $Seconds $commands | Out-Null
Start-Sleep 1
# everything Canary logged meanwhile (Lua errors span several lines), without the god's own login noise
Get-Content $log | Select-Object -Skip $from | Where-Object { $_ -notmatch 'GOD has logged (in|out)|/test ' -or $_ -match '\[test ' }
