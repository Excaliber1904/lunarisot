# The test of `k06-log-dates` (engine chat K, 2026-10-07; LAUNCH-PLAN finding (58)): Canary's log lines are dated
# year-month-day (upstream wrote "%Y-%d-%m": 7 October read "2026-07-10"). Reads the newest log of server 1 or 2 (no
# restart): its first dated line must carry today's date as yyyy-MM-dd. Undecided on a day whose day equals its month.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\k06_log_dates.ps1 [-Server 2]
param([ValidateSet(1, 2)][int]$Server = 2)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$logDir = if ($Server -eq 2) { "$R\logs\server2" } else { "$R\logs" }
$log = Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $log) { throw "no Canary log in $logDir" }
$first = Get-Content $log.FullName | Where-Object { $_ -match '^\[(\d{4})-(\d{2})-(\d{2}) ' } | Select-Object -First 1
if (-not $first) { throw "no dated line in $($log.Name)" }
$null = $first -match '^\[(\d{4})-(\d{2})-(\d{2}) '
$logged = "$($Matches[1])-$($Matches[2])-$($Matches[3])"
# the day the log was started (its name), not today: a log may be older than today
$started = [datetime]::ParseExact(($log.BaseName -replace '^canary-(\d{8})-.*$', '$1'), 'yyyyMMdd', $null)
$want = $started.ToString('yyyy-MM-dd')
Write-Host "$($log.Name): first line dated $logged; the log was started $want"
if ($started.Day -eq $started.Month) { Write-Host 'VERDICT UNDECIDED (day equals month)'; exit 2 }
if ($logged -eq $want) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL (year-day-month: $($started.ToString('yyyy-dd-MM')))"
exit 1
