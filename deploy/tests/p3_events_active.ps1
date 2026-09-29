# Starts Canary with a test event calendar whose events cover today (every event key LunarisOT uses, in the real
# calendar's format), runs deploy/tests/p3_events_active.lua, then always puts the real events.json back and restarts
# Canary with it. Takes about 5 minutes (two restarts).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p3_events_active.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$file = "$R\server\data\json\eventscheduler\events.json"
$backup = "$R\logs\events.json.p3-backup"
$out = "$R\logs\p3_events_active"
New-Item -ItemType Directory -Force $out | Out-Null

function Invoke-Run([string[]]$runArgs, [string]$name) {
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1") + $runArgs) `
		-RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -WindowStyle Hidden -PassThru
	$p | Wait-Process -Timeout 600
	Get-Content "$out\$name.txt"
}

Copy-Item $file $backup -Force
try {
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
	[IO.File]::WriteAllText($file, ($test | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
	$lines = Invoke-Run @('-Restart', '-Seconds', '15', 'p3_events_active') 'active'
	$lines | Where-Object { $_ -match 'Startup|\[Events\]|\[test ' -or $_ -match '\[(warning|error)\]' } | ForEach-Object { $_ -replace '^\[[^\]]+\] \[info\] ', '' }
	$failed = @($lines | Where-Object { $_ -match '\[test p3_events_active\] (FAIL|DONE \d+ passed, [1-9])' }).Count
	if (-not ($lines -match '\[test p3_events_active\] DONE')) { $failed++ }
} finally {
	Copy-Item $backup $file -Force
	Remove-Item $backup
	Invoke-Run @('-Restart', '-Seconds', '5') 'restore' | Where-Object { $_ -match 'Startup|\[Events\]' }
	Write-Host 'The real event calendar is back and Canary was restarted with it.'
}
if ($failed) { Write-Host 'FAILED'; exit 1 }
Write-Host 'Every event key reached the engine'
