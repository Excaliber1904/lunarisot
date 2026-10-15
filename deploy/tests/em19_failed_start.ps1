# Engine chat M's test of m19 (2026-10-15; deploy/ENGINE-NEXT-CHAT-PROMPT.md part D12: engine chat K's finding (7), the
# quality review's (14)): a start that fails before its world has loaded saves nothing, and a missing main map fails
# the start. It runs a copy of an exe (by default the one server 2 runs) in a folder of its own under %TEMP%, with
# server 2's config.lua and game login key copied there and changed, and never touches server 1 or 2:
#   A  no database (a database name that does not exist): the server stops within 30 s and tries no save. Before m19 it
#      saved against the missing database for about 90 s (9 statements, 10 tries each).
#   B  a database (a throwaway test_lunaris_m19_<run> of em19_failed_start_db.php), the start failing at its first
#      module (a core folder that is not there): the house items' table keeps its row. Before m19 the save emptied it:
#      the house items' save deletes every row of tile_store, then writes the houses in memory, none.
#   C  the same database, the datapack copied into the folder (without its maps) and a main map that is not there: the
#      start fails at the map and saves nothing. Before m19 a missing or broken main map was only a warning: the server
#      came online without its world, and its save at the stop (Ctrl+C here) emptied the house items' table.
#   D  the control: a tiny real main map (a 2 KB map of the datapack's, as the main map): the server comes online, and
#      its stop (Ctrl+C) saves as before: the save runs and, with no house in this world, empties the table.
# Canary's own log is read: A, B and C fail on an [error] line their failure does not explain (their lists below); D's
# world has no towns, spawns or quest squares, so the datapack's start-up complains, and only its save is checked.
# The folder (the config, key and datapack copies), the throwaway database and the process are removed at the end, also
# when a case fails; the config and key copies first, by name. Run it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em19_failed_start.ps1 [-Exe <canary.exe>] [-Cases A,B,C,D]
param([string]$Exe = '', [string]$Cases = 'A,B,C,D')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$s2 = "$R\server2"
if (-not $Exe) { $Exe = "$s2\canary.exe" }
$out = "$R\logs\em19-failed-start-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$wanted = @($Cases -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$work = Join-Path $env:TEMP "lunaris-em19-$PID"
$db = "test_lunaris_m19_$PID"
$tinyMap = 'world_changes\fury_gates\carlin.otbm' # (2 KB, in data-otservbr-global\world)
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

function Find([string[]]$lines, [string]$pattern) {
	return @($lines | Where-Object { $_ -match $pattern }).Count
}

# one setting of config.lua replaced (it must be there exactly once)
function Set-Setting([string]$text, [string]$key, [string]$value) {
	$rx = New-Object Text.RegularExpressions.Regex ('(?m)^' + [regex]::Escape($key) + '\s*=[^\r\n]*')
	if ($rx.Matches($text).Count -ne 1) { throw "config.lua: $key is not there exactly once" }
	return $rx.Replace($text, ($key + ' = ' + $value).Replace('$', '$$'), 1)
}

function Invoke-Db([string]$command) {
	$lines = @(& $php "$PSScriptRoot\em19_failed_start_db.php" $command $db)
	if ($LASTEXITCODE -ne 0) { throw "the throwaway database: $command failed" }
	return ($lines -join ' ')
}

# the [error] lines of a case's log that its list does not explain (printed without their level: this script's own
# output is read by the engine suite, which fails on an [error] line in it)
function Test-LogErrors([string]$case, [string[]]$lines, [string[]]$explained) {
	$errors = @($lines | Where-Object { $_ -match '\[(error|critical)\]' })
	$other = @($errors | Where-Object { $line = $_; @($explained | Where-Object { $line -match $_ }).Count -eq 0 })
	$other | Select-Object -First 5 | ForEach-Object { Write-Host ("  unexplained: " + ($_ -replace '^\[[^\]]+\] \[(error|critical)\] ', '')) }
	Check ($other.Count -eq 0) "${case}: its log's error lines are those its failure explains ($($errors.Count), unexplained $($other.Count))"
}

# the exe started in the folder with this case's settings; a server that comes online anyway is stopped with Ctrl+C
# (a stop with its save, as an operator would); returns its time to stop and its log lines
function Invoke-FailedStart([string]$case, [hashtable]$settings) {
	$text = [IO.File]::ReadAllText("$s2\config.lua")
	# (pinned: a missing main map with the download on would fetch the map from the internet, and a webhook would post)
	$all = @{ loginProtocolPort = '7471'; gameProtocolPort = '7472'; statusProtocolPort = '7471'; startupDatabaseOptimization = 'false'; mysqlDatabaseBackup = 'false'; toggleDownloadMap = 'false'; discordWebhookURL = '""' }
	foreach ($key in $settings.Keys) { $all[$key] = $settings[$key] }
	foreach ($key in $all.Keys) { $text = Set-Setting $text $key $all[$key] }
	[IO.File]::WriteAllText("$work\config.lua", $text, (New-Object Text.UTF8Encoding $false))
	$log = "$out\canary-$case.log"
	$clock = [Diagnostics.Stopwatch]::StartNew()
	# (stdin from an empty file: a failed start waits for the enter key when its input is a console)
	$p = Start-Process -FilePath "$work\em19-canary.exe" -WorkingDirectory $work -WindowStyle Hidden -RedirectStandardInput "$work\stdin.txt" -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru
	$null = $p.Handle # (keeps its exit code readable)
	$online = $false
	while (-not $p.HasExited -and $clock.Elapsed.TotalSeconds -lt 240) {
		if (Select-String -Path $log -Pattern 'server online' -Quiet -ErrorAction SilentlyContinue) { $online = $true; break }
		Start-Sleep -Milliseconds 250
	}
	if ($online) {
		Write-Host "${case}: the server came online after $([Math]::Round($clock.Elapsed.TotalSeconds, 1)) s: stopped with Ctrl+C"
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $p.Id
		$p | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
	}
	$stopped = $p.HasExited
	if (-not $stopped) {
		Stop-Process -Id $p.Id -Force
		$p.WaitForExit()
	}
	$seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
	$lines = @(Get-Content $log, "$log.err" -ErrorAction SilentlyContinue)
	$errorCount = @($lines | Where-Object { $_ -match '\[(error|critical)\]' }).Count
	Write-Host "${case}: the exe stopped after $seconds s (exit $($p.ExitCode)), its log has $errorCount error lines ($log)"
	Check $stopped "${case}: the server stopped by itself"
	return @{ Seconds = $seconds; Lines = $lines; Online = $online }
}

# every failed start ends with these three
$failedStart = @('Canary load couldn''t be completed', 'No services running\. The server is NOT online', 'The program will close after pressing the enter key')

Write-Host "exe sha256 $((Get-FileHash $Exe).Hash.Substring(0, 8)) ($Exe)"
if (Test-Path $work) { throw "$work is there already" }
New-Item -ItemType Directory -Force "$work\data-otservbr-global\migrations" | Out-Null
try {
	Copy-Item $Exe "$work\em19-canary.exe"
	Copy-Item "$s2\key.pem" "$work\key.pem"
	[IO.File]::WriteAllText("$work\stdin.txt", '')
	if ($wanted -contains 'C' -or $wanted -contains 'D') {
		# server 2's datapack as copies (robocopy copies what its links point to), without the maps and the logs
		$pack = (Get-Item "$s2\data-otservbr-global").FullName
		& robocopy "$s2\data" "$work\data" /E /XD logs reports /NFL /NDL /NJH /NJS /NP | Out-Null
		if ($LASTEXITCODE -ge 8) { throw "the core data copy failed (robocopy $LASTEXITCODE)" }
		& robocopy $pack "$work\data-otservbr-global" /E /XF *.otbm /XD "$pack\world\custom" /NFL /NDL /NJH /NJS /NP | Out-Null
		if ($LASTEXITCODE -ge 8) { throw "the datapack copy failed (robocopy $LASTEXITCODE)" }
		New-Item -ItemType Directory -Force "$work\data\logs", "$work\data\reports", "$work\cache" | Out-Null
	}
	if ($wanted -contains 'A') {
		$a = Invoke-FailedStart 'A' @{ mysqlDatabase = "`"$($db)_none`""; coreDirectory = '"em19-no-core"' }
		Check ((Find $a.Lines 'Failed to connect to database') -ge 1) 'A: the start failed at the database, as set up'
		Check ($a.Seconds -lt 30) "A: the server stopped within 30 s ($($a.Seconds) s)"
		Check ((Find $a.Lines 'Saving server') -eq 0) 'A: no save was tried'
		Check ((Find $a.Lines 'stops before its world finished loading: nothing is saved') -eq 1) 'A: one warning says nothing is saved'
		Test-LogErrors 'A' $a.Lines ($failedStart + @('Failed to connect to database', 'MySQL error|Unknown database|Access denied'))
	}
	if ($wanted -contains 'B') {
		Write-Host (Invoke-Db 'make')
		$b = Invoke-FailedStart 'B' @{ mysqlDatabase = "`"$db`""; coreDirectory = '"em19-no-core"' }
		Check ((Find $b.Lines 'Database connection established') -ge 1 -and (Find $b.Lines "Unable to open file 'em19-no-core/items/proficiencies\.json'") -ge 1) 'B: the start reached the database, then failed at its first module, as set up'
		$rows = Invoke-Db 'count'
		Check ($rows -eq 'tile_store rows: 1') "B: the house items' table keeps its row ($rows)"
		Check ((Find $b.Lines 'Saving server') -eq 0) 'B: no save was tried'
		Check ((Find $b.Lines 'stops before its world finished loading: nothing is saved') -eq 1) 'B: one warning says nothing is saved'
		Test-LogErrors 'B' $b.Lines $failedStart
	}
	if ($wanted -contains 'C') {
		Write-Host (Invoke-Db 'make')
		$c = Invoke-FailedStart 'C' @{ mysqlDatabase = "`"$db`""; mapName = '"em19-no-map"'; toggleMapCustom = 'false' }
		Check ((Find $c.Lines 'Database connection established') -ge 1 -and (Find $c.Lines 'em19-no-map') -ge 1) 'C: the start reached the database and the map, as set up'
		Check (-not $c.Online) 'C: the server did not come online without its main map'
		Check ((Find $c.Lines 'The main map \S*em19-no-map\.otbm is missing or broken') -ge 1) 'C: the start failed at the main map'
		$rows = Invoke-Db 'count'
		Check ($rows -eq 'tile_store rows: 1') "C: the house items' table keeps its row ($rows)"
		Check ((Find $c.Lines 'Saving server') -eq 0) 'C: no save was tried'
		Check ((Find $c.Lines 'stops before its world finished loading: nothing is saved') -eq 1) 'C: one warning says nothing is saved'
		# (an empty throwaway database has no boosted boss yet)
		Test-LogErrors 'C' $c.Lines ($failedStart + @('IOBosstiary::loadBoostedBoss'))
	}
	if ($wanted -contains 'D') {
		Write-Host (Invoke-Db 'make')
		Copy-Item "$((Get-Item "$s2\data-otservbr-global").FullName)\world\$tinyMap" "$work\data-otservbr-global\world\em19-main.otbm"
		$d = Invoke-FailedStart 'D' @{ mysqlDatabase = "`"$db`""; mapName = '"em19-main"'; toggleMapCustom = 'false' }
		Check $d.Online 'D: with a real main map the server came online'
		Check ((Find $d.Lines 'Saving server') -ge 1 -and (Find $d.Lines 'stops before its world finished loading') -eq 0) 'D: its stop saved, with no warning'
		$rows = Invoke-Db 'count'
		Check ($rows -eq 'tile_store rows: 0') "D: the save ran: with no house in this world it emptied the house items' table ($rows)"
	}
} finally {
	Get-Process em19-canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$work\em19-canary.exe" } | Stop-Process -Force
	Start-Sleep -Milliseconds 500
	foreach ($secret in "$work\config.lua", "$work\key.pem") {
		if (Test-Path $secret) { [IO.File]::Delete($secret) }
	}
	Check (-not (Test-Path "$work\config.lua") -and -not (Test-Path "$work\key.pem")) 'the config and key copies are deleted'
	# (the folder must hold copies only: a link inside it would let the removal reach what it points to)
	$links = @(Get-ChildItem $work -Recurse -Force -Attributes ReparsePoint -ErrorAction SilentlyContinue)
	if ($links.Count -eq 0) {
		Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
	} else {
		Write-Host "the folder holds $($links.Count) link(s), first $($links[0].FullName): left as it is"
	}
	Check (-not (Test-Path $work)) 'the folder with the datapack copies is removed'
	if ($wanted -contains 'B' -or $wanted -contains 'C' -or $wanted -contains 'D') {
		& $php "$PSScriptRoot\em19_failed_start_db.php" drop $db
		Check ($LASTEXITCODE -eq 0) 'the throwaway database is dropped'
	}
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
