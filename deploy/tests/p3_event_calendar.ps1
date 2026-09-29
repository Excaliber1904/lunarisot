# Checks the event calendar (server/data/json/eventscheduler/events.json) and what the login server sends the
# client's event calendar. Every event is read the way Canary's EventsScheduler reads it (month/day/year,
# starthour/endhour or hour, default 00:00 and 23:59:59, server-local time) and must reach the client with the
# same name, start and end. Needs the login server running (START-SERVER.bat).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p3_event_calendar.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

# Canary's EventsScheduler::parseDateTime: "%d/%d/%d" = month/day/year, hour "%d:%d[:%d]"; $null when Canary skips it
function Get-CanaryTime([string]$date, [string]$hour) {
	$d = [regex]::Match($date, '^\s*(\d+)/(\d+)/(\d+)\s*$')
	$h = [regex]::Match($hour, '^\s*(\d+):(\d+)(?::(\d+))?\s*$')
	if (-not $d.Success -or -not $h.Success) { return $null }
	try {
		$sec = if ($h.Groups[3].Success) { [int]$h.Groups[3].Value } else { 0 }
		$t = New-Object DateTime ([int]$d.Groups[3].Value), ([int]$d.Groups[1].Value), ([int]$d.Groups[2].Value), ([int]$h.Groups[1].Value), ([int]$h.Groups[2].Value), $sec, ([DateTimeKind]::Local)
		return [DateTimeOffset]::new($t).ToUnixTimeSeconds()
	} catch { return $null }
}

$file = "$R\server\data\json\eventscheduler\events.json"
$override = "$R\deploy\server-overrides\data\json\eventscheduler\events.json"
$json = Get-Content $file -Raw | ConvertFrom-Json
Check ($json.events.Count -gt 0) "events.json has $($json.events.Count) events"
if (Test-Path $override) {
	Check ((Get-FileHash $file).Hash -eq (Get-FileHash $override).Hash) 'events.json equals its deploy/server-overrides copy'
}

$expected = @()
foreach ($e in $json.events) {
	$sh = if ($e.starthour) { $e.starthour } elseif ($e.hour) { $e.hour } else { '00:00' }
	$eh = if ($e.endhour) { $e.endhour } elseif ($e.hour) { $e.hour } else { '23:59:59' }
	$start = Get-CanaryTime $e.startdate $sh
	$end = Get-CanaryTime $e.enddate $eh
	Check ($null -ne $start -and $null -ne $end -and $end -ge $start) "Canary reads '$($e.name)' ($($e.startdate) $sh - $($e.enddate) $eh)"
	if ($null -ne $start -and $null -ne $end -and $end -ge $start) { $expected += [pscustomobject]@{ name = $e.name; start = $start; end = $end } }
}

$reply = Invoke-RestMethod -Uri 'http://127.0.0.1:8088/login' -Method Post -Body '{"type":"eventschedule"}' -ContentType 'application/json'
$list = @($reply.eventlist)
Check ($list.Count -eq $expected.Count) "login server sends $($list.Count) events (file: $($expected.Count) valid)"
for ($i = 0; $i -lt [Math]::Min($list.Count, $expected.Count); $i++) {
	$want = $expected[$i]; $got = $list[$i]
	$fmt = { param($s) [DateTimeOffset]::FromUnixTimeSeconds($s).LocalDateTime.ToString('ddd yyyy-MM-dd HH:mm') }
	Check ($got.name -eq $want.name -and [long]$got.startdate -eq $want.start -and [long]$got.enddate -eq $want.end) `
		("client calendar: '{0}' {1} - {2}" -f $got.name, (& $fmt $got.startdate), (& $fmt $got.enddate))
}

if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'The event calendar is correct'
