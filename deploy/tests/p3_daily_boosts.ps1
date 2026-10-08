# Runs p3_daily_boosts_rules.php (the rules and the start-up step in LuaJIT, no server), then on server 1
# p3_daily_boosts (rules, history, cooldown reset, then a real next pick as the server save writes it), restarts
# Canary, and runs p3_daily_boosts_after (Canary loaded that pick). Then (D97, 2026-10-07) a start that missed the save:
# p3_daily_boosts_missed dates the rows another day, Canary restarts, our start-up step must have picked by our rules
# (its "[DailyBoosts] next boosted creature" line in the start's log, no "not picked by us") and p3_daily_boosts_after
# checks Canary kept it. Needs 1 bot. About 6 minutes (three restarts of server 1: agree the slot with the chats on it).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p3_daily_boosts.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out = "$R\logs\p3_daily_boosts"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
# first the rules and the start-up step outside the server (LuaJIT with stand-ins, seconds): no restart if they fail
& "$R\tools\php\php.exe" "$R\deploy\tests\p3_daily_boosts_rules.php"
if ($LASTEXITCODE -ne 0) { Write-Host 'FAILED (p3_daily_boosts_rules)'; exit 1 }
$steps = @(
	@('-Restart', '-Bots', '1', '-Seconds', '40', 'p3_prey_price', 'p3_daily_boosts'),
	@('-Restart', '-Seconds', '10', 'p3_daily_boosts_after'),
	@('-Seconds', '10', 'p3_daily_boosts_missed'),
	@('-Restart', '-Seconds', '10', 'p3_daily_boosts_after')
)
for ($i = 0; $i -lt $steps.Count; $i++) {
	$step = $steps[$i]
	$name = "$($i + 1)-$($step[-1])"; $tests = $step | Where-Object { $_ -like 'p3_*' }
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1") + $step) `
		-RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -WindowStyle Hidden -PassThru
	$p | Wait-Process -Timeout 600
	$lines = Get-Content "$out\$name.txt"
	$lines | Where-Object { $_ -match 'Startup|\[test |DailyBoosts|\[(warning|error)\]' } | ForEach-Object { $_ -replace '^\[[^\]]+\] \[info\] ', '' }
	foreach ($test in $tests) {
		$failed += @($lines | Where-Object { $_ -match "\[test $test\] FAIL" }).Count
		if (-not ($lines -match "\[test $test\] DONE")) { $failed++ }
	}
	if ($i -eq 3) {
		# the start after the missed save: its log (run.ps1 prints only the start's warnings and errors)
		$log = [regex]::Match(($lines -join "`n"), 'Canary restarted with /test enabled \((.+?)\)').Groups[1].Value
		$boosts = @(if ($log -and (Test-Path $log)) { Select-String -Path $log -Pattern '\[DailyBoosts\]' | ForEach-Object { $_.Line } })
		$boosts | ForEach-Object { Write-Host "  start: $($_ -replace '^\[[^\]]+\] \[info\] ', '')" }
		$picked = @($boosts | Where-Object { $_ -match 'next boosted creature' }).Count -ge 1
		$canary = @($boosts | Where-Object { $_ -match 'not picked by us|failed' }).Count -eq 0
		if ($picked -and $canary) { Write-Host 'PASS the start that missed the save: our start-up step picked by our rules, not Canary' }
		else { Write-Host 'FAIL the start that missed the save: no start-up pick of ours in the log, or Canary picked'; $failed++ }
	}
}
if ($failed) { Write-Host 'FAILED'; exit 1 }
Write-Host 'Daily boosts are picked like real Tibia'
