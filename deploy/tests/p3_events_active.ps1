# Starts Canary with a test event calendar whose events cover today (every event key LunarisOT uses, in the real
# calendar's format), runs deploy/tests/p3_events_active.lua, then puts the real calendar back and starts Canary with it.
# SERVER 2 only (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15): it wrote the test calendar
# into server 1's events.json, which the login server reads too, and restarted server 1 twice. server2\data\json is a
# link to server 1's folder, so the link is renamed for the run and server 2 gets a copy of the folder with the test
# calendar (as em03_spawn.ps1 does); at the end the copy is kept in the run's folder, the link goes back (checked: a
# link to server\data\json, server 1's events.json unchanged by its hash) and server 2 starts again on the real
# calendar. It STOPS AND STARTS SERVER 2 twice (about 3 minutes; announce it to the other chats first); server 2 keeps
# its exe (never run.ps1's -Restart or setup-server2.ps1 -Sync here: they copy server 1's). systems-suite.ps1
# -WithRestarts runs it. Start it with Start-Process and output files, never through a pipe.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p3_events_active.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
# the server's lease for the whole run (run.ps1's calls below run inside it; it frees itself when this process ends)
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server 2 -Root $R
$s2 = "$R\server2"
$json = "$s2\data\json"
$jsonLink = "$s2\data\json-link-p3ev"
$target = "$R\server\data\json"
$events1 = "$target\eventscheduler\events.json"
$out = "$R\logs\server2\p3-events-active-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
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
	Write-Host "server 2 online at $(Get-Date -Format HH:mm:ss) ($log)"
	return $log
}

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and ($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') }).Count
if ($busy -gt 0) { throw "another test's bots are running on server 2 ($busy process(es))" }
$link = Get-Item $json -Force
if ($link.LinkType -ne 'Junction' -or "$($link.Target)" -ne $target) { throw 'server2\data\json is not the link to server\data\json (setup-server2.ps1 repairs it)' }
if (Test-Path $jsonLink) { throw "$jsonLink is left from an earlier run: put it back as server2\data\json by hand first" }
$eventsHash = (Get-FileHash $events1 -Algorithm SHA256).Hash

$swapped = $false
try {
	Stop-Canary2
	Move-Item -LiteralPath $json -Destination $jsonLink # (the link itself is renamed; its target is untouched)
	$swapped = $true
	Copy-Item -LiteralPath $target -Destination $json -Recurse
	$yesterday = (Get-Date).AddDays(-1).ToString('MM/dd/yyyy', [Globalization.CultureInfo]::InvariantCulture)
	$tomorrow = (Get-Date).AddDays(1).ToString('MM/dd/yyyy', [Globalization.CultureInfo]::InvariantCulture)
	$event = { param($name, $ingame) @{ name = $name; startdate = $yesterday; enddate = $tomorrow; starthour = '06:00'; endhour = '06:00'; ingame = $ingame; description = 'test'; colors = @{ colordark = '#000000'; colorlight = '#111111' }; details = @{ displaypriority = 5; isseasonal = 0; specialevent = 1 } } }
	$test = @{ events = @(
			(& $event 'Test Double XP & Skill' @{ exprate = 200; skillrate = 200 }),
			(& $event 'Test Double Bestiary' @{ doublebestiary = $true; doublebosstiary = $true; spawnrate = 150 }),
			(& $event 'Test Fast Exercise' @{ fastexercise = $true }),
			(& $event 'Test Forge Time' @{ forgechance = 120 })
		)
	}
	[IO.File]::WriteAllText("$json\eventscheduler\events.json", ($test | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
	$null = Start-Canary2
	$p = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Seconds', '15', 'p3_events_active' `
		-RedirectStandardOutput "$out\active.txt" -RedirectStandardError "$out\active.err.txt" -WindowStyle Hidden -PassThru
	$p | Wait-Process -Timeout 300 -ErrorAction SilentlyContinue
	$lines = @(Get-Content "$out\active.txt" -ErrorAction SilentlyContinue)
	$lines | Where-Object { $_ -match '\[Events\]|\[test ' -or $_ -match '\[(warning|error)\]' } | ForEach-Object { $_ -replace '^\[[^\]]+\] \[info\] ', '' }
	Check (@($lines | Where-Object { $_ -match '\[test p3_events_active\] DONE \d+ passed, 0 failed\s*$' }).Count -eq 1) 'p3_events_active: every event key reached the engine (DONE, 0 failed)'
} finally {
	Stop-Canary2
	if ($swapped) {
		if (Test-Path -LiteralPath $json) { Move-Item -LiteralPath $json -Destination "$out\json-copy" }
		Move-Item -LiteralPath $jsonLink -Destination $json
	}
	$back = Get-Item $json -Force
	Check ($back.LinkType -eq 'Junction' -and "$($back.Target)" -eq $target) 'server2\data\json is the link to server\data\json again'
	Check ((Get-FileHash $events1 -Algorithm SHA256).Hash -eq $eventsHash) "server 1's events.json unchanged (its hash)"
	$null = Start-Canary2
	Write-Host 'server 2 started again on the real event calendar'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'p3_events_active: PASS'; Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "p3_events_active: FAIL ($failed)"
Write-Host "VERDICT FAIL ($failed)"
exit 1
