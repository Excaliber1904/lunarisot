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

# LunarisOT calendar rules (deploy/EVENT-CALENDAR.md)
foreach ($e in $json.events) {
	$keys = if ($e.ingame) { @($e.ingame.PSObject.Properties.Name) } else { @() }
	# the one exception: the launch entry starts at the launch itself, 00:00 (owner, 2026-10-02; the website counts down to it)
	$launch = $e.name -eq 'LunarisOT Launch'
	Check (($e.starthour -eq '06:00' -or ($launch -and $e.starthour -eq '00:00')) -and $e.endhour -eq '06:00') "'$($e.name)' $($e.startdate) runs from server save to server save (06:00)$(if ($launch) { '; the launch from 00:00' })"
	Check (-not ($keys -contains 'bosscooldown')) "'$($e.name)' $($e.startdate) does not use bosscooldown (Canary only changes the Cyclopedia display)"
	Check (($e.name -like '*Compensation*') -or -not ($keys | Where-Object { $_ -in 'lootrate', 'bosslootrate' })) "'$($e.name)' $($e.startdate) has no loot bonus (compensation events only)"
	Check (-not $e.ingame -or (([int]$e.ingame.exprate -le 200) -and ([int]$e.ingame.skillrate -le 200))) "'$($e.name)' $($e.startdate) gives at most double experience and skills"
	# the client's Event Schedule shows no dates, so every text starts with them
	$inv = [Globalization.CultureInfo]::InvariantCulture
	$s = [DateTime]::ParseExact($e.startdate, 'MM/dd/yyyy', $inv); $f = [DateTime]::ParseExact($e.enddate, 'MM/dd/yyyy', $inv)
	$when = if (($f - $s).Days -eq 1) { $s.ToString('ddd d MMM', $inv) + ", from $($e.starthour) (US Eastern). " } else { $s.ToString('ddd d MMM', $inv) + " $($e.starthour) to " + $f.ToString('ddd d MMM', $inv) + " $($e.endhour) (US Eastern). " }
	# ...and ends, after a blank line, with where to find every event (owner)
	$footer = "`n`nSee every event: click the Event Schedule for the calendar, or open Events on the website."
	$body = if ($e.description.EndsWith($footer)) { $e.description.Substring(0, $e.description.Length - $footer.Length) } else { '' }
	Check ($body.StartsWith($when) -and $body.Length -le 200 -and -not $body.Contains("`n")) "'$($e.name)' $($e.startdate) text starts with its dates ('$($when.Trim())'), is short and ends with where to see every event"
}
$moons = @($json.events | Where-Object name -eq 'Full Moon')
Check ($moons.Count -ge 12) "$($moons.Count) Full Moon entries"
$moonOk = $true
for ($i = 0; $i -lt $moons.Count; $i++) {
	$s = [DateTime]::ParseExact($moons[$i].startdate, 'MM/dd/yyyy', $null); $f = [DateTime]::ParseExact($moons[$i].enddate, 'MM/dd/yyyy', $null)
	if ($s.Day -ne 12 -or $f -ne $s.AddDays(3) -or ($i -gt 0 -and $s -ne [DateTime]::ParseExact($moons[0].startdate, 'MM/dd/yyyy', $null).AddMonths($i))) { $moonOk = $false }
}
Check $moonOk 'Full Moon every month, server save of the 12th to the 15th (real Tibia)'
# Feroxa comes on the 13th only: its own one-day entry, so the Full Moon's text is true on every day it shows
$feroxa = @($json.events | Where-Object name -eq 'Feroxa')
$feroxaOk = $feroxa.Count -eq $moons.Count
foreach ($f in $feroxa) {
	$s = [DateTime]::ParseExact($f.startdate, 'MM/dd/yyyy', $null); $e = [DateTime]::ParseExact($f.enddate, 'MM/dd/yyyy', $null)
	if ($s.Day -ne 13 -or $e -ne $s.AddDays(1)) { $feroxaOk = $false }
}
Check $feroxaOk "Feroxa on the 13th of every full moon, one day ($($feroxa.Count) entries)"
# planned ahead: the weekend events (with game effects) must reach at least 6 weeks from today (the server warns too)
$lastWeekend = ($json.events | Where-Object { $_.ingame } | ForEach-Object { Get-CanaryTime $_.enddate $_.endhour } | Measure-Object -Maximum).Maximum
$ahead = [DateTimeOffset]::Now.AddDays(42).ToUnixTimeSeconds()
Check ($lastWeekend -ge $ahead) ("weekend events planned at least 6 weeks ahead (until {0})" -f [DateTimeOffset]::FromUnixTimeSeconds([long]$lastWeekend).LocalDateTime.ToString('ddd d MMM yyyy'))
$lastMoon = ($moons | ForEach-Object { Get-CanaryTime $_.enddate $_.endhour } | Measure-Object -Maximum).Maximum
Check ($lastMoon -ge [DateTimeOffset]::Now.AddDays(90).ToUnixTimeSeconds()) ("Full Moon planned at least 3 months ahead (until {0})" -f [DateTimeOffset]::FromUnixTimeSeconds([long]$lastMoon).LocalDateTime.ToString('ddd d MMM yyyy'))
Check (-not ($moons | Where-Object { $_.description -match 'Feroxa|13th' })) 'the Full Moon text does not name a single day'
# Canary applies only the first of two events active at the same time that set the same value
$clash = @()
for ($i = 0; $i -lt $json.events.Count; $i++) {
	for ($j = $i + 1; $j -lt $json.events.Count; $j++) {
		$a = $json.events[$i]; $b = $json.events[$j]
		if (-not $a.ingame -or -not $b.ingame) { continue }
		$as = Get-CanaryTime $a.startdate $a.starthour; $ae = Get-CanaryTime $a.enddate $a.endhour
		$bs = Get-CanaryTime $b.startdate $b.starthour; $be = Get-CanaryTime $b.enddate $b.endhour
		if ($as -lt $be -and $bs -lt $ae) {
			$shared = @($a.ingame.PSObject.Properties.Name | Where-Object { $_ -in $b.ingame.PSObject.Properties.Name })
			if ($shared) { $clash += "$($a.name) $($a.startdate) / $($b.name) $($b.startdate): $($shared -join ', ')" }
		}
	}
}
Check ($clash.Count -eq 0) ("no two events at the same time change the same value" + $(if ($clash) { ": $($clash -join '; ')" } else { '' }))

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
