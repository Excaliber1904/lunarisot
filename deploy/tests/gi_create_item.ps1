# The GM's /i (playtest chat C, part C2, 2026-10-14): GOD types each case of deploy/tests/gi_lib.lua (GI.CASES, read here
# in order) with his own client between gi_setup (arranges his bags) and gi_check (counts, compares the message, takes
# away what the case added). gi_precheck runs first, alone: when GOD is not as the cases need, nothing is said. Canary
# must already run with /test enabled (run.ps1 starts it only when it is down). The edge cases run without a server:
# gi_create_item_logic.php. Start with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\gi_create_item.ps1 [-Server 2]
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out = "$R\logs\gi-create-item-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
New-Item -ItemType Directory -Force $out | Out-Null

$php = "$R\tools\php\php.exe"
$says = @([regex]::Matches([IO.File]::ReadAllText("$PSScriptRoot\gi_lib.lua"), '(?m)^\s*say = "(/i [^"]+)"') | ForEach-Object { $_.Groups[1].Value })
if ($says.Count -lt 1) { throw 'no cases found in gi_lib.lua' }
# GOD's saved state before (he is logged out between runs; run.ps1 logs him out at its end)
& $php "$PSScriptRoot\bot_snapshot.php" "--server=$Server" save "$out\god-before.json" 'GOD'
if ($LASTEXITCODE -ne 0) { throw 'GOD could not be snapshotted (is he logged in?)' }

function Invoke-Run([string[]]$Names, [string]$Into) {
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
	if ($Server -eq 2) { $runArgs += '-Server', '2' }
	$runArgs += '-Seconds', ([string](10 + 3 * $Names.Count))
	$runArgs += $Names | ForEach-Object { if ($_ -like '@say *') { "`"$_`"" } else { $_ } }
	$run = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\$Into.txt" -RedirectStandardError "$out\$Into.err.txt" -WindowStyle Hidden -PassThru
	$null = $run.Handle
	$run | Wait-Process -Timeout 300 -ErrorAction SilentlyContinue
	return @(Get-Content "$out\$Into.txt")
}
$failed = 0

# the precheck, alone (it also takes away what a stopped run left, and arms this run)
$pre = Invoke-Run @('gi_precheck') 'precheck'
$pre | Where-Object { $_ -match '\[test gi_precheck\]' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
$lines = @()
if (-not @($pre | Where-Object { $_ -match '\] \[test gi_precheck\] DONE \d+ passed, 0 failed\s*$' }).Count) {
	$failed++
	Write-Host 'FAIL the precheck: GOD is not as the cases need, so no "/i" was said'
} else {
	$names = @()
	foreach ($say in $says) { $names += 'gi_setup', "@say $say", 'gi_check' }
	$lines = Invoke-Run $names 'test'
	$lines | Where-Object { $_ -match '\[test gi_(setup|check)\]' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	# (anchored: a FAIL line can quote GOD's messages, the harness's own DONE lines among them)
	$done = @($lines | Where-Object { $_ -match '\] \[test gi_(setup|check)\] DONE \d+ passed, \d+ failed\s*$' })
	$clean = @($done | Where-Object { $_ -match ', 0 failed' })
	$fails = @($lines | Where-Object { $_ -cmatch '\[test gi_(setup|check)\] FAIL ' })
	if ($done.Count -ne 2 * $says.Count -or $clean.Count -ne $done.Count -or $fails.Count) { $failed++; Write-Host ("FAIL the cases: {0} of {1} parts done without a failure" -f $clean.Count, (2 * $says.Count)) } else { Write-Host "PASS the cases: all $($says.Count) passed" }
}
$errors = @(($pre + $lines) | Where-Object { $_ -cmatch '\[error\]|Lua Script Error' })
if ($errors.Count) { $failed++; Write-Host "FAIL $($errors.Count) error line(s) in the server log meanwhile"; $errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" } } else { Write-Host 'PASS no error in the server log meanwhile' }
Start-Sleep -Seconds 3 # GOD's logout save
& $php "$PSScriptRoot\bot_snapshot.php" "--server=$Server" compare "$out\god-before.json" 'GOD' > "$out\god-compare.txt"
if ($LASTEXITCODE -ne 0) { $failed++; Write-Host 'FAIL GOD is not as before (see god-compare.txt)'; Get-Content "$out\god-compare.txt" | Select-Object -First 10 | ForEach-Object { Write-Host "  $_" } } else { Write-Host 'PASS GOD as before the run (bot_snapshot.php)' }
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'gi_create_item: PASS'; Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "gi_create_item: FAIL ($failed)"
Write-Host "VERDICT FAIL ($failed)"
exit 1
