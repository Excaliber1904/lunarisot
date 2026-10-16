# The quality backlog chat's crash and race test of house rent (2026-10-15, part A; engine chat J's finding (45), lesson
# L05). It runs a copy of server 1's exe in a folder of its own under %TEMP% (server 2's config.lua and game key copied
# there and changed, the datapack copied from server\ without its maps, the main map by a hard link) on a throwaway
# database (qb_rent_crash_db.php), and never touches server 1 or 2 or their databases (server 2's is only read):
#   A  the seed start: the first character owns houses 1 and 3, the second house 2, house 4 nobody; the probe
#      (qb_rent_crash_probe.lua) makes house 1's rent due, puts 5 crystal coins on house 2's floor and writes house 4's
#      state for the third character as the file before the fix kept it (the key-value store: 3 days paid, 2 warnings);
#      a stop with its save. Then, in SQL: house 1's rent row due (when the file keeps one), the second owner last seen
#      8 days ago, houses 3 and 4 the third character's (a transfer applied at a start).
#   B  the charge start, with a "website" holding the first owner's row (it adds 777 gold once the game's charge waits
#      for it): the rent is taken once and nobody is warned; the second owner loses house 2 and its coins go to the
#      inbox; house 3 starts a paid week for its new owner, house 4 keeps the state carried over. The process is killed
#      the first moment after the start (the probe's "kill now"), long before an hourly save.
#   C  the start after the crash: the rent is not taken again, and the coins are only in the inbox, not on the floor too.
# The tests prove the file in -Upkeep (default: server\'s). With the file before the fix (c6b69bfd), B warns while
# charging, C charges a second time and the coins are on the floor and in the inbox.
# The folder (the config and key copies first), the throwaway database and the process are removed at the end, also
# when a step fails. Run it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\qb_rent_crash.ps1 [-Upkeep <file>] [-Exe <canary.exe>]
param([string]$Upkeep = '', [string]$Exe = '', [switch]$OnlyA)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
if (-not $Upkeep) { $Upkeep = "$R\server\data\scripts\globalevents\tibiaot_house_upkeep.lua" }
if (-not $Exe) { $Exe = "$R\server\canary.exe" }
$Upkeep = (Resolve-Path $Upkeep).Path
$out = "$R\logs\qb-rent-crash-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$work = Join-Path $env:TEMP "lunaris-qbrent-$PID"
$db = "test_lunaris_rent_$PID"
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

function Invoke-Db([string[]]$dbArgs) {
	$lines = @(& $php "$PSScriptRoot\qb_rent_crash_db.php" @dbArgs)
	if ($LASTEXITCODE -ne 0) { throw "the throwaway database: $($dbArgs -join ' ') failed" }
	return ($lines -join ' ')
}

# one setting of config.lua replaced, or added when it is not there
function Set-Setting([string]$text, [string]$key, [string]$value) {
	$rx = New-Object Text.RegularExpressions.Regex ('(?m)^' + [regex]::Escape($key) + '\s*=[^\r\n]*')
	$n = $rx.Matches($text).Count
	if ($n -gt 1) { throw "config.lua: $key is there $n times" }
	if ($n -eq 0) { return $text + "`r`n$key = $value`r`n" }
	return $rx.Replace($text, ($key + ' = ' + $value).Replace('$', '$$'), 1)
}

# starts the copy with a phase for the probe and waits for a line of its log (default: online); returns the process
# and its log. With -KillAtReady the process is killed (no save) the moment the line is there.
function Start-Copy([string]$name, [string]$phase, [string]$ready = 'server online', [switch]$KillAtReady) {
	[IO.File]::WriteAllText("$work\qb_rent_phase.txt", $phase)
	$log = "$out\canary-$name.log"
	$p = Start-Process -FilePath "$work\qbrent-canary.exe" -WorkingDirectory $work -WindowStyle Hidden -RedirectStandardInput "$work\stdin.txt" -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru
	$null = $p.Handle
	$clock = [Diagnostics.Stopwatch]::StartNew()
	while (-not (Select-String -Path $log -Pattern $ready -Quiet -ErrorAction SilentlyContinue)) {
		if ($p.HasExited) { throw "${name}: the copy stopped before its line '$ready' ($log)" }
		if ($clock.Elapsed.TotalSeconds -gt 300) { throw "${name}: no line '$ready' within 5 minutes ($log)" }
		Start-Sleep -Milliseconds 50
	}
	if ($KillAtReady) {
		Stop-Process -Id $p.Id -Force
		$null = $p.WaitForExit(30000)
		Write-Host "${name}: killed (no save) at its line '$ready', $([Math]::Round($clock.Elapsed.TotalSeconds, 1)) s after the start"
	} else {
		Write-Host "${name}: '$ready' after $([Math]::Round($clock.Elapsed.TotalSeconds, 1)) s"
	}
	return @{ Process = $p; Log = $log }
}

function Wait-Line([hashtable]$run, [string]$pattern, [int]$seconds) {
	for ($t = 0; $t -lt $seconds * 4; $t++) {
		$hit = Select-String -Path $run.Log -Pattern $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
		if ($hit) { return $hit.Line }
		Start-Sleep -Milliseconds 250
	}
	return $null
}

function Stop-Copy([hashtable]$run, [bool]$hard) {
	if ($hard) {
		Stop-Process -Id $run.Process.Id -Force
		$null = $run.Process.WaitForExit(30000)
		Write-Host "killed (no save) at $(Get-Date -Format HH:mm:ss)"
	} else {
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $run.Process.Id
		if (-not $run.Process.WaitForExit(120000)) { throw 'the copy did not stop within 120 s' }
		Write-Host "stopped with its save at $(Get-Date -Format HH:mm:ss)"
	}
}

Write-Host "exe sha256 $((Get-FileHash $Exe).Hash.Substring(0, 8)) ($Exe); upkeep sha256 $((Get-FileHash $Upkeep).Hash.Substring(0, 8)) ($Upkeep)"
if (Get-Process qbrent-canary -ErrorAction SilentlyContinue) { throw 'another qb_rent_crash copy is running' }
if (Test-Path $work) { throw "$work is there already" }
New-Item -ItemType Directory -Force $work | Out-Null
$locker = $null
try {
	Copy-Item $Exe "$work\qbrent-canary.exe"
	Copy-Item "$R\server2\key.pem" "$work\key.pem"
	[IO.File]::WriteAllText("$work\stdin.txt", '')
	$text = [IO.File]::ReadAllText("$R\server2\config.lua")
	# (no hourly or daily save or shutdown during the test; nothing fetched or posted)
	$settings = @{ mysqlDatabase = "`"$db`""; loginProtocolPort = '7481'; gameProtocolPort = '7482'; statusProtocolPort = '7481'; startupDatabaseOptimization = 'false'; mysqlDatabaseBackup = 'false'; toggleDownloadMap = 'false'; discordWebhookURL = '""'; toggleMapCustom = 'false'; toggleSaveInterval = 'false'; globalServerSaveShutdown = 'false'; globalServerSaveNotifyMessage = 'false'; generateLuaApiDocs = 'false'; mapName = '"otservbr"' }
	foreach ($key in $settings.Keys) { $text = Set-Setting $text $key $settings[$key] }
	[IO.File]::WriteAllText("$work\config.lua", $text, (New-Object Text.UTF8Encoding $false))
	# the datapack as copies (robocopy copies what links point to), the main map by a hard link (a file of its own name,
	# removed with the folder; the map itself stays), the file under test and the probe added
	& robocopy "$R\server\data" "$work\data" /E /XD logs reports /NFL /NDL /NJH /NJS /NP | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "the core data copy failed (robocopy $LASTEXITCODE)" }
	& robocopy "$R\server\data-otservbr-global" "$work\data-otservbr-global" /E /XF *.otbm /XD "$R\server\data-otservbr-global\world\custom" /NFL /NDL /NJH /NJS /NP | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "the datapack copy failed (robocopy $LASTEXITCODE)" }
	New-Item -ItemType HardLink -Path "$work\data-otservbr-global\world\otservbr.otbm" -Target "$R\server\data-otservbr-global\world\otservbr.otbm" | Out-Null
	New-Item -ItemType Directory -Force "$work\data\logs", "$work\data\reports", "$work\cache" | Out-Null
	Copy-Item $Upkeep "$work\data\scripts\globalevents\tibiaot_house_upkeep.lua" -Force
	Copy-Item "$PSScriptRoot\qb_rent_crash_probe.lua" "$work\data\scripts\qb_rent_crash_probe.lua"

	$ids = Invoke-Db @('make', $db)
	Write-Host "made $db`: $ids"
	$v = @($ids -split ' ')
	if ($v[0] -ne 'ids' -or $v.Count -ne 9) { throw "unexpected answer from make: $ids" }
	$p1, $p2, $p3, $h1, $h2, $h3, $h4 = $v[2], $v[3], $v[4], $v[5], $v[6], $v[7], $v[8]

	# A: the seed start, stopped with its save
	$a = Start-Copy 'A' "seed $p1 $h1 $h2 $p3 $h4"
	$seeded = Wait-Line $a '\[qb_rent_probe\] seeded' 30
	Check ($null -ne $seeded -and $seeded -match 'coins on house \d+: yes') "A: the probe made the first rent due and put coins on the second house's floor ($seeded)"
	$rent = if ($seeded -match 'rent (\d+)') { [int]$Matches[1] } else { -1 }
	Stop-Copy $a $false
	if ($OnlyA) { Write-Host 'only A (a check of the seed): stopping here'; return }
	Write-Host (Invoke-Db @('due', $db, $h1))
	Write-Host (Invoke-Db @('inactive', $db, $p2))
	Write-Host (Invoke-Db @('owner', $db, $h3, $p3))
	Write-Host (Invoke-Db @('owner', $db, $h4, $p3))
	Write-Host "after A: $(Invoke-Db @('state', $db, $p1, $p2, $p3, $h1, $h2))"

	# B: the charge start, the website holding the first owner's row; killed the first moment after the start
	$locker = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\qb_rent_crash_db.php`"", 'lock', $db, $p1 -RedirectStandardOutput "$out\locker.txt" -RedirectStandardError "$out\locker.err" -WindowStyle Hidden -PassThru
	Start-Sleep 2
	$b = Start-Copy 'B' 'kill' '\[qb_rent_probe\] kill now' -KillAtReady
	$line = Wait-Line $b '\[TibiaOTHouseUpkeep\] \d+ owned houses' 5
	$lockerDone = $locker.WaitForExit(60000)
	$lock = (Get-Content "$out\locker.txt" -ErrorAction SilentlyContinue) -join ' '
	Write-Host "locker: $lock"
	Write-Host "B: $line"
	$afterB = Invoke-Db @('state', $db, $p1, $p2, $p3, $h1, $h2)
	Write-Host "after B (killed): $afterB"
	Check ($lockerDone -and $lock -match '\bSEEN\b' -and $lock -notmatch 'NOT SEEN') "B: the game's charge waited for the website's open row (the race ran)"
	Check (-not (Select-String -Path $b.Log -Pattern 'Lock wait timeout' -Quiet)) 'B: no statement of the start timed out on the held row'
	Check ($line -match '4 owned houses: 1 rents paid, 0 warnings, 1 lost') "B: one rent paid, no warning, one house lost ($line)"
	Check ((Select-String -Path $b.Log -Pattern 'saving the server: 1 house' -Quiet)) 'B: the start that freed a house saved the server before it ended'
	Check ($afterB -match "\b${h3}:owner $p3,left 60[45]\d\d\ds,warnings 0\b" -and $afterB -match "p3_balance=1000000\b") "B: house 3, transferred, starts a paid week for its new owner, nothing taken (MariaDB's ON DUPLICATE KEY UPDATE with another owner)"
	Check ($afterB -match "\b${h4}:owner $p3,left 25\d\d\d\ds,warnings 2\b") 'B: house 4 keeps the state carried over from the key-value store (3 days paid, 2 warnings)'

	# C: the start after the crash
	$c = Start-Copy 'C' "check $h2"
	$line = Wait-Line $c '\[TibiaOTHouseUpkeep\] \d+ owned houses' 30
	$floor = Wait-Line $c '\[qb_rent_probe\] floor coins' 30
	Write-Host "C: $line"
	Stop-Copy $c $true
	$afterC = Invoke-Db @('state', $db, $p1, $p2, $p3, $h1, $h2)
	Write-Host "after C: $afterC"
	$want = 1000000 + 777 - $rent
	Check ($rent -gt 0 -and $afterC -match "p1_balance=$want\b") "C: the rent was taken once in all (want $want = 1,000,000 + 777 - $rent; $afterC)"
	Check ($line -match '3 owned houses: 0 rents paid, 0 warnings, 0 lost') "C: the start after the crash charged and warned nobody ($line)"
	Check ($afterC -match 'h2_owner=0\b' -and $afterC -match 'p2_inbox_coins=5\b') 'C: the second house is free and its 5 coins are in the inbox'
	Check ($floor -match 'floor coins of house \d+: 0\s*$') "C: the coins are not on the house's floor as well ($floor)"
	foreach ($run in 'A', 'B', 'C') {
		$errors = @(Get-Content "$out\canary-$run.log" | Where-Object { $_ -match '\[(error|critical)\]' -and $_ -match 'TibiaOTHouseUpkeep|qb_rent' })
		Check ($errors.Count -eq 0) "${run}: no error line from the rent script or the probe ($($errors.Count))"
	}
} finally {
	if ($locker -and -not $locker.HasExited) { Stop-Process -Id $locker.Id -Force }
	Get-Process qbrent-canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$work\qbrent-canary.exe" } | Stop-Process -Force
	Start-Sleep -Milliseconds 500
	foreach ($secret in "$work\config.lua", "$work\key.pem") {
		if (Test-Path $secret) { [IO.File]::Delete($secret) }
	}
	Check (-not (Test-Path "$work\config.lua") -and -not (Test-Path "$work\key.pem")) 'the config and key copies are deleted'
	# (the folder must hold copies and hard links only: a junction or symbolic link would let the removal reach further)
	$links = @(Get-ChildItem $work -Recurse -Force -Attributes ReparsePoint -ErrorAction SilentlyContinue)
	if ($links.Count -eq 0) {
		Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
	} else {
		Write-Host "the folder holds $($links.Count) link(s), first $($links[0].FullName): left as it is"
	}
	Check (-not (Test-Path $work)) 'the folder with the datapack copies is removed'
	Check (Test-Path "$R\server\data-otservbr-global\world\otservbr.otbm") 'the main map is still there'
	& $php "$PSScriptRoot\qb_rent_crash_db.php" drop $db | Out-Null
	Check ($LASTEXITCODE -eq 0) 'the throwaway database is dropped'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
