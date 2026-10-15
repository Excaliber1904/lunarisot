# A spawn's checks at an event's spawn rate (engine chat M, m03; playtest chat C's findings (153) and (154),
# 2026-10-14) and one respawn countdown at a time (m06, found by m03's review): runs deploy\tests\em03_spawn_interval.lua
# and em06_spawn_countdown.lua on SERVER 2 once for the normal rate and once for each spawn rate our events use (100,
# 150, 200 and 500: deploy\canary\..\server\data\json\eventscheduler\events.json), with an event of that rate active. It
# RESTARTS SERVER 2 once per rate and once at the end (announce it to the other chats first).
# The event goes in through server 2 alone: server2\data\json is a link to server 1's folder, so the link is renamed for
# the run and server 2 gets a copy of the folder whose events.json holds one event, active now, of the rate (Canary reads
# events.json only at a start). At the end the copy is kept in the run's folder, the link goes back (checked: a link to
# server\data\json, and server 1's events.json unchanged by its hash), and a last start clears the test's spawns, which
# Canary keeps until a restart. Server 2 keeps its exe: to test a build, put it in server2\canary.exe first (never
# run.ps1's -Restart or setup-server2.ps1 -Sync: they copy server 1's). Start it with Start-Process and output files,
# never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em03_spawn.ps1 [-Rates 100,150,200,500]
param([string]$Rates = '100,150,200,500')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$json = "$s2\data\json"
$jsonLink = "$s2\data\json-link-em03"
$target = "$R\server\data\json"
$events1 = "$target\eventscheduler\events.json"
$rateFile = "$R\logs\em03-rate.txt"
$out = "$R\logs\server2\em03-spawn-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$rateList = @($Rates -split ',' | ForEach-Object { [int]$_.Trim() })
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }
function Stop-Canary2 {
	$c = Get-Canary2
	if ($c) {
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
		$c | Wait-Process -Timeout 180 -ErrorAction SilentlyContinue
		if (Get-Process -Id $c.Id -ErrorAction SilentlyContinue) { throw 'server 2 did not stop within 3 minutes' }
		Write-Host "server 2 stopped (saved) at $(Get-Date -Format HH:mm:ss)"
	}
}
# starts server 2 on its own exe and config with /test enabled (as run.ps1 does, without its -Sync); returns its log
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	$env:TIBIAOT_TEST_DIR = "$R\deploy\tests" -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$R\logs\server2\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$R\logs\server2\canary-$stamp.err.log" | Out-Null
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Write-Host "server 2 online at $(Get-Date -Format HH:mm:ss) (exe $((Get-FileHash "$s2\canary.exe" -Algorithm SHA256).Hash.Substring(0, 8)), $log)"
	return $log
}
# one event, active from yesterday to tomorrow, with this spawn rate (UTF-8 without a byte-order mark)
function Write-Events([int]$rate) {
	$from = (Get-Date).AddDays(-1).ToString('MM/dd/yyyy', [Globalization.CultureInfo]::InvariantCulture)
	$to = (Get-Date).AddDays(1).ToString('MM/dd/yyyy', [Globalization.CultureInfo]::InvariantCulture)
	$text = @"
{
	"events": [
		{
			"name": "Engine chat M spawn rate test",
			"startdate": "$from",
			"enddate": "$to",
			"starthour": "00:00",
			"endhour": "00:00",
			"ingame": {
				"spawnrate": $rate
			},
			"description": "deploy/tests/em03_spawn.ps1: server 2 only, for one test run.",
			"colors": {
				"colordark": "#1f2a44",
				"colorlight": "#34466e"
			},
			"details": {
				"displaypriority": 1,
				"isseasonal": 0,
				"specialevent": 0
			}
		}
	]
}
"@
	[IO.File]::WriteAllText("$json\eventscheduler\events.json", $text, (New-Object Text.UTF8Encoding $false))
}

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and ($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') }).Count
if ($busy -gt 0) { throw "another test's bots are running on server 2 ($busy process(es))" }
$link = Get-Item $json -Force
if ($link.LinkType -ne 'Junction' -or "$($link.Target)" -ne $target) { throw "server2\data\json is not the link to server\data\json (setup-server2.ps1 repairs it)" }
if (Test-Path $jsonLink) { throw "$jsonLink is left from an earlier run: put it back as server2\data\json by hand first" }
$eventsHash = (Get-FileHash $events1 -Algorithm SHA256).Hash

$swapped = $false
try {
	foreach ($rate in $rateList) {
		Stop-Canary2
		if (-not $swapped) {
			Move-Item -LiteralPath $json -Destination $jsonLink # (the link itself is renamed; its target is untouched)
			$swapped = $true
			Copy-Item -LiteralPath $target -Destination $json -Recurse
		}
		Write-Events $rate
		[IO.File]::WriteAllText($rateFile, "$rate", (New-Object Text.UTF8Encoding $false))
		$log = Start-Canary2
		Write-Host "--- spawn rate $rate ---"
		foreach ($test in @(@{ Name = 'em03_spawn_interval'; Seconds = 40 }, @{ Name = 'em06_spawn_countdown'; Seconds = 45 })) {
			$name = $test.Name
			$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Seconds', "$($test.Seconds)", $name)
			$proc = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\$name-$rate.txt" -RedirectStandardError "$out\$name-$rate.err.txt" -WindowStyle Hidden -PassThru
			$proc | Wait-Process -Timeout 200 -ErrorAction SilentlyContinue
			$lines = @(Get-Content "$out\$name-$rate.txt" -ErrorAction SilentlyContinue)
			$lines | Where-Object { $_ -match "\[test $name\]" } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
			Check (@($lines | Where-Object { $_ -match "\[test $name\] DONE \d+ passed, 0 failed\s*$" }).Count -eq 1) "server test $name at a spawn rate of ${rate}: DONE, 0 failed"
		}
		$logLines = @(Get-Content $log)
		Check (@($logLines | Where-Object { $_ -match 'Active EventScheduler: Engine chat M spawn rate test' }).Count -ge 1) "server 2 started with the test event of $rate"
		$errors = @($logLines | Where-Object { $_ -cmatch '\[error\]|\[critical\]|Lua Script Error' })
		Check ($errors.Count -eq 0) "no error in server 2's log of this start ($($errors.Count))"
		$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
		$clamps = @($logLines | Where-Object { $_ -match 'spawntime cannot be less than' })
		Write-Host "  (the start's 'spawntime cannot be less than 1 second' warnings: $($clamps.Count))"
	}
} finally {
	Stop-Canary2
	if ($swapped) {
		if (Test-Path -LiteralPath $json) { Move-Item -LiteralPath $json -Destination "$out\json-copy" }
		Move-Item -LiteralPath $jsonLink -Destination $json
	}
	if (Test-Path $rateFile) { [IO.File]::Delete($rateFile) }
	$back = Get-Item $json -Force
	Check ($back.LinkType -eq 'Junction' -and "$($back.Target)" -eq $target) 'server2\data\json is the link to server\data\json again'
	Check ((Get-FileHash $events1 -Algorithm SHA256).Hash -eq $eventsHash) "server 1's events.json unchanged (its hash)"
	$null = Start-Canary2
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'em03_spawn: PASS'; Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "em03_spawn: FAIL ($failed)"
Write-Host "VERDICT FAIL ($failed)"
exit 1
