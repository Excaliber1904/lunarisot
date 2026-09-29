# Runs p3_daily_boosts (rules, history, cooldown reset, then a real next pick as the server save writes it), restarts
# Canary, and runs p3_daily_boosts_after (Canary loaded that pick). Needs 1 bot. About 4 minutes (two restarts).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p3_daily_boosts.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out = "$R\logs\p3_daily_boosts"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
foreach ($step in @(@('-Restart', '-Bots', '1', '-Seconds', '40', 'p3_prey_price', 'p3_daily_boosts'), @('-Restart', '-Seconds', '10', 'p3_daily_boosts_after'))) {
	$name = $step[-1]; $tests = $step | Where-Object { $_ -like 'p3_*' }
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1") + $step) `
		-RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -WindowStyle Hidden -PassThru
	$p | Wait-Process -Timeout 600
	$lines = Get-Content "$out\$name.txt"
	$lines | Where-Object { $_ -match 'Startup|\[test |DailyBoosts|\[(warning|error)\]' } | ForEach-Object { $_ -replace '^\[[^\]]+\] \[info\] ', '' }
	foreach ($test in $tests) {
		$failed += @($lines | Where-Object { $_ -match "\[test $test\] FAIL" }).Count
		if (-not ($lines -match "\[test $test\] DONE")) { $failed++ }
	}
}
if ($failed) { Write-Host 'FAILED'; exit 1 }
Write-Host 'Daily boosts are picked like real Tibia'
