# The test of `k05-status-record` (engine chat K, 2026-10-07; the launch kit chat's finding (1)(a) and the review of
# part B). SERVER 2 ONLY: it stops server 2 (Ctrl+C, a save), stores both records 0 (Canary reads them at its start),
# starts it again with the exe it has (no sync: a test build stays), then runs k05_status_record with five bots and GOD
# from one address and asks the status port ten times while they are in: every answer's peak must not be below its
# online count, and with all six online the status port says online 4 and peak 4; Canary's own players_record (the
# website's "Online Record") counts all six characters (k05_status_record.lua). Then server 2 stops, gets its records
# from before and starts.
# The exe before k05 fails it (peak 6 above online 4); the first k05 fails it too (players_record 4 below the six).
# Not staged here: a count that rises without a login (a reconnect to a character still in the game, or an idle one
# acting again). The status port raises its record to the count it reports before it reports it (checked by review).
# Bot Tester 1 is snapshotted before and compared after. Announce it to the other chats first. Never pipe this script
# (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\k05_status_record.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$php = "$R\tools\php\php.exe"
$outDir = "$logDir\k05_status_record-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $outDir | Out-Null

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

function Stop-Canary2 {
	$c = Get-Canary2
	if (-not $c) { return }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
	if (-not $c.WaitForExit(180000)) { throw 'server 2 did not stop within 3 minutes' }
}

# starts server 2 as run.ps1 does, but without setup-server2.ps1 -Sync (the exe it has stays)
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "server 2 online ($log), startup warnings/errors: $(@(Get-Content $log | Select-String '\[(warning|error|critical)\]').Count)"
}

# run.ps1 starts a stopped server 2 WITH a sync (server 1's exe over the one under test): never let it
function Assert-Canary2 { if (-not (Get-Canary2)) { throw 'server 2 is not running (it stopped during the test)' } }

function Get-Status {
	# (all of its output first: Select-Object -First on a native command's pipe ends that command early)
	$out = @(& $php "$PSScriptRoot\k05_status_record.php" status)
	$line = if ($out) { [string]$out[0] } else { '' }
	$online = if ($line -match 'online=(\d+)') { [int]$Matches[1] } else { -1 }
	$peak = if ($line -match 'peak=(\d+)') { [int]$Matches[1] } else { -1 }
	return [pscustomobject]@{ Line = $line; Online = $online; Peak = $peak; Time = Get-Date -Format 'HH:mm:ss' }
}

Assert-Canary2
$exe = (Get-FileHash "$s2\canary.exe").Hash.Substring(0, 16)
Write-Host "server 2 exe sha256 $exe"
& $php "$PSScriptRoot\bot_snapshot.php" --server=2 save "$outDir\bot-before.json"
if ($LASTEXITCODE -ne 0) { throw 'bot_snapshot save failed (is Bot Tester 1 logged out?)' }
$fails = @()
$stored = $null
try {
	Stop-Canary2
	$out = @(& $php "$PSScriptRoot\k05_status_record.php" get)
	$code = $LASTEXITCODE
	$old = if ($out) { [string]$out[0] } else { '' }
	if ($code -ne 0 -or $old -notmatch '^players=(\d+) status=(\d+|none)$') { throw "could not read the stored records ($old, exit $code)" }
	$stored = @($Matches[1], $Matches[2])
	Write-Host "the stored records were $old; 0 for the test"
	& $php "$PSScriptRoot\k05_status_record.php" set 0 0
	if ($LASTEXITCODE -ne 0) { throw 'could not store the records' }
	Start-Canary2

	Assert-Canary2
	$out = "$outDir\k05_status_record.txt"
	$run = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', '2', '-Bots', '5', '-Seconds', '25', 'k05_status_record' `
		-RedirectStandardOutput $out -RedirectStandardError "$out.err" -WindowStyle Hidden -PassThru
	# the status port is asked only once the bots (first) and GOD (4 s later) are in, 1.2 s apart: each question is a
	# connection from this address too, and Canary blocks an address for 3 s when a sixth connection in a row comes
	# within 0.5 s of the one before (Ban::acceptConnection): the bots' or GOD's login would then be refused
	Start-Sleep 10
	$seen = @()
	for ($i = 0; $i -lt 10 -and -not $run.HasExited; $i++) {
		$seen += Get-Status
		Start-Sleep -Milliseconds 1200
	}
	$run | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
	$answers = @($seen | Where-Object { $_.Online -ge 0 })
	Write-Host "the status port answered $($answers.Count) of $($seen.Count) times; the counts it gave: $((@($answers | ForEach-Object { "$($_.Online)/$($_.Peak)" }) | Select-Object -Unique) -join ', ') (online/peak)"
	$below = @($answers | Where-Object { $_.Peak -lt $_.Online })
	if ($below) { $fails += "a status answer gave a peak below its online count: $($below[0].Time) $($below[0].Line)" } else { Write-Host 'PASS every status answer gave a peak not below its online count' }
	$full = @($answers | Where-Object { $_.Online -eq 4 })
	if (-not $full) { $fails += 'the status port never counted 4 online (the six characters from one address)' }
	elseif (@($full | Where-Object { $_.Peak -ne 4 })) { $fails += "with six characters from one address the status port must say online 4 and peak 4: $(@($full | Where-Object { $_.Peak -ne 4 })[0].Line)" }
	else { Write-Host "PASS online 4 and peak 4 with six characters from one address ($($full.Count) answers)" }
	$lines = @(Get-Content $out | Where-Object { $_ -match '\[test k05_status_record\]' })
	$lines | ForEach-Object { Write-Host "  $_" }
	if (@($lines | Where-Object { $_ -cmatch ' FAIL ' }).Count -or @($lines | Where-Object { $_ -match ' DONE ' }).Count -ne 1) { $fails += 'k05_status_record' }
} catch {
	$fails += "the test stopped: $($_.Exception.Message)"
} finally {
	# put back, each step on its own: the records from before (with server 2 stopped), server 2 running its exe again
	try { Stop-Canary2 } catch { $fails += "stop: $($_.Exception.Message)" }
	if ($stored) {
		& $php "$PSScriptRoot\k05_status_record.php" set $stored[0] $stored[1]
		if ($LASTEXITCODE -ne 0) { $fails += 'the records from before could not be stored again' }
	}
	try { if (-not (Get-Canary2)) { Start-Canary2 } } catch { $fails += "start: $($_.Exception.Message)" }
	$now = (Get-FileHash "$s2\canary.exe").Hash.Substring(0, 16)
	if ($now -ne $exe) { $fails += "server 2's exe changed during the test ($exe -> $now)" }
	Start-Sleep 2
	& $php "$PSScriptRoot\bot_snapshot.php" --server=2 compare "$outDir\bot-before.json"
	if ($LASTEXITCODE -ne 0) { $fails += 'Bot Tester 1 changed (see above)' }
}
$fails | ForEach-Object { Write-Host "FAIL $_" }
Write-Host $(if ($fails) { "VERDICT FAIL ($($fails.Count))" } else { 'VERDICT PASS' })
if ($fails) { exit 1 }
