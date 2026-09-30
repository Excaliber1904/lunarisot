# Load / stability test: logs in bot characters that walk, talk and answer pings for a while, plus GOD
# running admin commands, while sampling Canary's memory/CPU, the status port, the website and the log.
# Report: logs\soak-<date>.txt
#
#   powershell -ExecutionPolicy Bypass -File scripts\soak-test.ps1 -Minutes 10 -Bots 10
param([int]$Minutes = 10, [int]$Bots = 10)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$php = "$R\tools\php\php.exe"
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$report = "$R\logs\soak-$stamp.txt"
$work = "$R\logs\soak-$stamp"
New-Item -ItemType Directory -Force $work | Out-Null

function Log([string]$line) { Write-Host $line; Add-Content -Path $report -Value $line }

$accounts = Get-Content "$R\setup\accounts.local.sql" -Raw
$godPassword = [regex]::Match($accounts, 'email: @admin\s+password: (\S+)').Groups[1].Value
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
$canaryLog = Get-ChildItem "$R\logs\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1
$logStartLines = (Get-Content $canaryLog.FullName).Count
$seconds = $Minutes * 60

Log "Soak test ${stamp}: $Bots bots + GOD for $Minutes min. Canary log: $($canaryLog.Name)"

# Start the bots, one per second (also exercises back-to-back logins).
$procs = @()
for ($i = 1; $i -le $Bots; $i++) {
	$procs += Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", "@bot$i", $botPassword, "`"Bot Tester $i`"", $seconds `
		-RedirectStandardOutput "$work\bot$i.out" -RedirectStandardError "$work\bot$i.err" -WindowStyle Hidden -PassThru
	Start-Sleep -Milliseconds 1000
}
# GOD: broadcast, spawn some monsters next to the temple, save the world mid-test.
$godCommands = '/b Load test running;/m rat;/m rat;/m cave rat;/m troll;/save'
$procs += Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", '@admin', $godPassword, 'GOD', $seconds, "`"$godCommands`"" `
	-RedirectStandardOutput "$work\god.out" -RedirectStandardError "$work\god.err" -WindowStyle Hidden -PassThru

Log ("{0,-8} {1,8} {2,8} {3,7} {4,8} {5,9} {6,6}" -f 'time', 'RAM_MB', 'CPU_s', 'status', 'website', 'web_ms', 'warns')
$samples = @()
$deadline = (Get-Date).AddSeconds($seconds + 5)
while ((Get-Date) -lt $deadline) {
	Start-Sleep 30
	$c = Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server\canary.exe" } | Select-Object -First 1
	if (-not $c) { Log "!! Canary process is gone"; break }
	$online = & $php -r "require '$($R -replace '\\','/')/setup/tibia-protocol.php'; echo tibia_status_online('127.0.0.1') ?? 'down';"
	$sw = [Diagnostics.Stopwatch]::StartNew()
	try {
		$page = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 http://127.0.0.1:8080/online).Content
		$webOnline = ([regex]::Matches($page, 'Bot Tester \d+|>GOD<')).Count
	} catch { $webOnline = 'ERR' }
	$ms = $sw.ElapsedMilliseconds
	$warns = @(Get-Content $canaryLog.FullName | Select-Object -Skip $logStartLines | Select-String '\[(warning|error|critical)\]').Count
	$samples += [pscustomobject]@{ ram = [math]::Round($c.WorkingSet64 / 1MB); cpu = [math]::Round($c.CPU, 1) }
	Log ("{0,-8} {1,8} {2,8} {3,7} {4,8} {5,9} {6,6}" -f (Get-Date -Format 'HH:mm:ss'), $samples[-1].ram, $samples[-1].cpu, $online, $webOnline, $ms, $warns)
	if (-not ($procs | Where-Object { -not $_.HasExited })) { break }
}

$procs | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
Log ""
Log "Bot results:"
$ok = 0
foreach ($f in Get-ChildItem "$work\*.out" | Sort-Object Name) {
	$line = (Get-Content $f.FullName -Raw).Trim()
	if ($line -match ' OK ') { $ok++ }
	Log "  $line"
	$err = Get-Content ($f.FullName -replace '\.out$', '.err') -Raw -ErrorAction SilentlyContinue
	if ($err) { Log "    stderr: $($err.Trim())" }
}
$newLog = Get-Content $canaryLog.FullName | Select-Object -Skip $logStartLines
$problems = $newLog | Select-String '\[(warning|error|critical)\]'
Log ""
Log ("Bots OK: {0}/{1}" -f $ok, ($Bots + 1))
if ($samples.Count) {
	Log ("Canary RAM: start {0} MB, max {1} MB, end {2} MB; CPU used during test: {3:N1} s" -f $samples[0].ram, ($samples.ram | Measure-Object -Maximum).Maximum, $samples[-1].ram, ($samples[-1].cpu - $samples[0].cpu))
}
Log ("Canary log during test: {0} lines, {1} warnings/errors, {2} logins, {3} logouts, {4} saves" -f $newLog.Count, @($problems).Count, @($newLog | Select-String 'has logged in').Count, @($newLog | Select-String 'has logged out').Count, @($newLog | Select-String 'Server saved').Count)
$problems | Select-Object -First 30 | ForEach-Object { Log "  $($_.Line)" }
Log "Report: $report"
