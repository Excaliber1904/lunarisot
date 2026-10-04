# The restore drill on this PC (overnight chat, 2026-10-04; deploy/DEPLOY.md "Restore drill"): the real
# deploy/linux/backup.sh dumps the live database (--single-transaction: one consistent snapshot, read only) and the real
# deploy/linux/restore.sh --drill restores it into the scratch database tibiaot_restore_drill, dumps that again and
# compares (the same SQL = nothing lost), then drops it. Around the dump this script counts every live table's rows and
# checksums the key tables (before and after), and compares the restored copy with both: a table the game changed during
# the dump is named as such, anything else must match exactly. Writes logs\restore-drill-<date>.txt.
# Runs the bash scripts in the portable Git bash with this PC's MariaDB tools (mariadb\bin) and MariaDB's root login
# from secrets.local.txt (DB_ROOT_PASSWORD; the canary user may only make test_ databases), written to a temp option
# file that is deleted at the end, like the temp dump (it holds player data). Never prints the password.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\restore-drill.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$date = Get-Date -Format 'yyyy-MM-dd'
$log = Join-Path $R "logs\restore-drill-$date.txt"
$work = Join-Path ([IO.Path]::GetTempPath()) ("lunaris-restore-drill-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force "$work\backups", "$work\root" | Out-Null
$keyTables = 'accounts', 'players', 'player_items', 'player_depotitems', 'player_storage', 'houses', 'guilds', 'lunaris_payments', 'lunaris_coin_ledger', 'myaac_news'
$lines = New-Object System.Collections.Generic.List[string]
function Say([string]$text) { Write-Host $text; $lines.Add($text) }
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}

$secrets = @{}
foreach ($l in Get-Content "$R\secrets.local.txt") { if ($l -match '^([A-Z_]+)=(.*)$') { $secrets[$Matches[1]] = $Matches[2] } }
if (-not $secrets['DB_ROOT_PASSWORD']) { throw 'secrets.local.txt has no DB_ROOT_PASSWORD' }
$lua = [IO.File]::ReadAllText("$R\server\config.lua")
$port = [regex]::Match($lua, '(?m)^\s*mysqlPort\s*=\s*(\d+)').Groups[1].Value
if (-not $port) { $port = '3306' }
$live = [regex]::Match($lua, '(?m)^\s*mysqlDatabase\s*=\s*"([^"]+)"').Groups[1].Value
if (-not $live) { $live = 'canary' }
$opt = Join-Path $work 'client.cnf'
[IO.File]::WriteAllText($opt, "[client]`nuser=root`npassword=$($secrets['DB_ROOT_PASSWORD'])`nhost=127.0.0.1`nport=$port`n", (New-Object Text.UTF8Encoding $false))
$secrets = $null
$optFwd = $opt -replace '\\', '/'
$mariadb = "$R\mariadb\bin\mariadb.exe"
function Sql([string]$q) { (& $mariadb "--defaults-extra-file=$opt" -N -B -e $q) }
$bash = "$R\tools\git\bin\bash.exe"

$verdict = 'FAILED'
try {
	Say "Restore drill, $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz') (overnight chat). Live database: $live (read only). Scratch database: tibiaot_restore_drill."
	Say "Tools: $((& $mariadb --version) -replace '^.*?from ', 'MariaDB client from ') ; scripts: deploy/linux/backup.sh, deploy/linux/restore.sh (Git bash $((& $bash --version)[0] -replace '^GNU bash, version ', ''))"
	if (Sql "SHOW DATABASES LIKE 'tibiaot_restore_drill'") { throw 'tibiaot_restore_drill exists before the drill: look at it first' }

	$snap = {
		$c = @{}
		foreach ($t in (Sql "SELECT table_name FROM information_schema.tables WHERE table_schema = '$live' AND table_type = 'BASE TABLE' ORDER BY table_name")) {
			$c[$t] = [long](Sql "SELECT COUNT(*) FROM ``$live``.``$t``")
		}
		$s = @{}
		foreach ($t in $keyTables) { $s[$t] = ((Sql "CHECKSUM TABLE ``$live``.``$t``") -split "`t")[1] }
		@{ counts = $c; sums = $s }
	}
	$before = & $snap

	Write-Lf "$R\deploy\linux\backup.sh" "$work\backup.sh"
	Write-Lf "$R\deploy\linux\restore.sh" "$work\restore.sh"
	$env:TIBIAOT_ROOT = ($work -replace '\\', '/') + '/root'
	$env:TIBIAOT_BACKUP_DIR = ($work -replace '\\', '/') + '/backups'
	$env:TIBIAOT_DB_NAME = $live
	$env:TIBIAOT_MYSQL_DEFAULTS = $optFwd
	$env:TIBIAOT_SKIP_ROOT_CHECK = '1'
	$env:PATH = "$R\mariadb\bin;$env:PATH"
	$sw = [Diagnostics.Stopwatch]::StartNew()
	$out = & $bash "$work\backup.sh" 2>&1
	$sw.Stop()
	$after = & $snap
	if ($LASTEXITCODE -ne 0) { throw "backup.sh failed: $out" }
	$dump = Get-ChildItem "$work\backups\canary-*.sql.gz" | Select-Object -First 1
	Say ("Backup: backup.sh wrote {0} ({1:N0} bytes) in {2:N1} s; status: {3}" -f $dump.Name, $dump.Length, $sw.Elapsed.TotalSeconds, ((Get-Content "$work\backups\last-backup.status" | Where-Object { $_ -match '^(result|offsite)=' }) -join ', '))

	$dumpFwd = $dump.FullName -replace '\\', '/'
	$check = & $bash "$work\restore.sh" --dry-run $dumpFwd 2>&1
	Say "restore.sh --dry-run: $(($check | Where-Object { $_ -match '^(Dump|Check):' }) -join ' / ')"
	$sw = [Diagnostics.Stopwatch]::StartNew()
	$drill = & $bash "$work\restore.sh" --drill $dumpFwd 2>&1
	$drillCode = $LASTEXITCODE
	$sw.Stop()
	Say ("restore.sh --drill: exit {0}, {1:N1} s" -f $drillCode, $sw.Elapsed.TotalSeconds)
	foreach ($l in $drill) { if ($l -match '^(Drill|Restore|REDUMP|TABLES)') { Say "  $l" } }

	# the restored copy against the live database around the dump
	$restored = @{}
	$sums = @{}
	foreach ($l in $drill) {
		if ($l -match '^COUNT (\S+) (\S+) (\S+)$') { $restored[$Matches[1]] = $Matches[2] }
		if ($l -match '^CHECKSUM (\S+) (\S+) (\S+)$') { $sums[$Matches[1]] = $Matches[2] }
	}
	$bad = 0
	$moving = 0
	Say ''
	Say ('{0,-34} {1,10} {2,10} {3,10}  {4}' -f 'Table', 'Restored', 'Before', 'After', 'Result')
	$names = @($before.counts.Keys + $after.counts.Keys + $restored.Keys | Sort-Object -Unique)
	foreach ($t in $names) {
		$r = $restored[$t]; $b = $before.counts[$t]; $a = $after.counts[$t]
		if ($null -eq $r -or $r -eq '-') { $res = 'MISSING in the restored copy'; $bad++ }
		elseif ($null -eq $b -or $null -eq $a) { $res = 'not in the live database before and after (made or dropped during the drill)'; $moving++ }
		elseif ($b -eq $a) { if ([long]$r -eq $b) { $res = 'same' } else { $res = 'DIFFERENT'; $bad++ } }
		else {
			$lo = [Math]::Min($b, $a); $hi = [Math]::Max($b, $a)
			if ([long]$r -ge $lo -and [long]$r -le $hi) { $res = 'changed during the dump (restored within before..after)'; $moving++ } else { $res = 'DIFFERENT (outside before..after)'; $bad++ }
		}
		Say ('{0,-34} {1,10} {2,10} {3,10}  {4}' -f $t, $r, $b, $a, $res)
	}
	Say ''
	Say ('{0,-22} {1,12} {2,12} {3,12}  {4}' -f 'Key table checksum', 'Restored', 'Before', 'After', 'Result')
	foreach ($t in $keyTables) {
		$r = $sums[$t]; $b = $before.sums[$t]; $a = $after.sums[$t]
		if ($b -ne $a) { $res = 'changed during the dump (not comparable)'; $moving++ }
		elseif ($r -eq $b) { $res = 'same' }
		else { $res = 'DIFFERENT'; $bad++ }
		Say ('{0,-22} {1,12} {2,12} {3,12}  {4}' -f $t, $r, $b, $a, $res)
	}
	$gone = -not (Sql "SHOW DATABASES LIKE 'tibiaot_restore_drill'")
	Say ''
	Say "Scratch database dropped again: $(if ($gone) { 'yes' } else { 'NO' })"
	$redumpOk = [bool]($drill | Where-Object { $_ -like 'REDUMP identical*' })
	if ($drillCode -eq 0 -and $redumpOk -and $bad -eq 0 -and $gone) { $verdict = 'PASSED' }
	Say ("Verdict: {0} ({1} tables compared, {2} different, {3} changed by the running game during the dump; the restored database dumped again gives {4})" -f $verdict, $names.Count, $bad, $moving, $(if ($redumpOk) { 'the same SQL as the backup' } else { 'DIFFERENT SQL' }))
} finally {
	foreach ($v in 'TIBIAOT_ROOT', 'TIBIAOT_BACKUP_DIR', 'TIBIAOT_DB_NAME', 'TIBIAOT_MYSQL_DEFAULTS', 'TIBIAOT_SKIP_ROOT_CHECK') { [Environment]::SetEnvironmentVariable($v, $null, 'Process') }
	if (Sql "SHOW DATABASES LIKE 'tibiaot_restore_drill'") { Sql 'DROP DATABASE `tibiaot_restore_drill`' | Out-Null; Say 'Cleanup: dropped tibiaot_restore_drill' }
	# the temp folder holds the dump (player data) and the option file (the root password): gone
	[IO.Directory]::Delete($work, $true)
	New-Item -ItemType Directory -Force (Split-Path $log) | Out-Null
	[IO.File]::WriteAllLines($log, $lines, (New-Object Text.UTF8Encoding $false))
	Write-Host "Written: $log"
}
if ($verdict -ne 'PASSED') { exit 1 }
