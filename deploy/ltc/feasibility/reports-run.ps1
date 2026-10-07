# Problem reports end to end (client launch chat, 2026-10-04; owner: crashes and errors players can report, recorded so
# they can be fixed fast): a test build of the Lunaris Client with our exe (the crash handler: c6-crash-reports.diff)
# and the test mod reports_test\ against the local login server's /client-report (deploy/login-server-overrides/src/
# api/client_report.go; it must be the build with that route). Steps, each a start of the client:
#   none      a first start after a normal close: no question
#   crash     a write to address 0: the crash handler writes crash-*.txt and .dmp into the settings folder and shows its
#             message, which this runner closes; the client ends with 0xC0000005
#   answer    the next start asks ("closed because of an error"); Send Report gives a number; the server keeps the
#             report (kind crash, its minidump, a signature and the place in our exe); the crash files are gone; the
#             frames get function names from the kept PDB (deploy\ltc\reports.ps1 -Show)
#   idle      a start this runner stops by force; then answer: the question says the client "did not close normally" and
#             the report (kind closed) carries the stopped session's log
#   crash, decline   Don't Send: the crash files go, no report
#   problem   Report a Problem with the player's words: a number; the server keeps them
#   crash, offline   Send Report while the address answers nothing: kept on the PC; the next start (none) sends it
# Crash dumps Windows itself writes for the crashing process (%LOCALAPPDATA%\CrashDumps) are deleted (only its own).
# The reports this run sends go again at its end (client chat 3, 2026-10-07): each carries the run's word (the test mod
# logs it, and puts it in the problem's words), and the reports received since the run started that hold it are removed
# with their index lines, as deep-run's game part does. Reports of other runs stay.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\reports-run.ps1 -Exe C:\ltcb\bin\otclient_gl_x64.exe [-NoBuild]
param([Parameter(Mandatory = $true)][string]$Exe, [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
$Repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$settings = 'lunarisclient-reports'
$out = "$Repo\deploy\out\reports-test"
$client = "$out\LunarisClient"
$writeDir = "$env:APPDATA\lunarisot\$settings\$settings"
$serverReports = "$Repo\login-server\reports"
if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$Repo\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\reports_test", '-Exe', (Resolve-Path $Exe).Path)
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}
# the login server must have the route (an empty report is refused, never kept)
try {
	$probe = Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:8088/client-report' -Body '{}' -ContentType 'application/json' -TimeoutSec 5
} catch { throw "the local login server does not answer /client-report: rebuild and restart it (deploy\build-login-server.ps1)" }
if (-not $probe.errorMessage) { throw 'the local login server answered /client-report without a refusal: an old build?' }

if (-not ('LunarisWindows' -as [type])) {
	Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class LunarisWindows {
	delegate bool EnumProc(IntPtr hwnd, IntPtr data);
	[DllImport("user32.dll")] static extern bool EnumWindows(EnumProc proc, IntPtr data);
	[DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr hwnd, StringBuilder name, int max);
	[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr hwnd, StringBuilder text, int max);
	[DllImport("user32.dll")] static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr w, IntPtr l);
	[DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent, EnumProc proc, IntPtr data);
	// the message box (dialog class #32770) of a process, closed with a click on its button (a box with only OK gives
	// that button the id IDCANCEL: a posted WM_COMMAND IDOK did nothing): its title, or null
	public static string CloseDialog(int pid) {
		string title = null;
		EnumWindows(delegate (IntPtr hwnd, IntPtr data) {
			uint owner; GetWindowThreadProcessId(hwnd, out owner);
			if (owner != (uint)pid) return true;
			StringBuilder cls = new StringBuilder(64); GetClassName(hwnd, cls, 64);
			if (cls.ToString() != "#32770") return true;
			StringBuilder text = new StringBuilder(256); GetWindowText(hwnd, text, 256);
			title = text.ToString();
			EnumChildWindows(hwnd, delegate (IntPtr child, IntPtr d) {
				StringBuilder childClass = new StringBuilder(64); GetClassName(child, childClass, 64);
				if (childClass.ToString() != "Button") return true;
				PostMessage(child, 0x00F5, IntPtr.Zero, IntPtr.Zero); // BM_CLICK
				return false;
			}, IntPtr.Zero);
			return false;
		}, IntPtr.Zero);
		return title;
	}
}
'@
}

$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Get-Facts {
	$facts = @{}
	$file = Join-Path $writeDir 'reports-test-results.txt'
	if (Test-Path -LiteralPath $file) {
		foreach ($line in [IO.File]::ReadAllLines($file)) { if ($line -match '^(\S+) ?(.*)$') { $facts[$Matches[1]] = $Matches[2] } }
	}
	return $facts
}
function Get-Report([string]$id) {
	$hit = Get-ChildItem -LiteralPath $serverReports -Recurse -Filter "$id.json" -ErrorAction SilentlyContinue | Select-Object -First 1
	if (-not $hit) { return $null }
	return ([IO.File]::ReadAllText($hit.FullName, [Text.Encoding]::UTF8) | ConvertFrom-Json)
}
function Crash-Files { return @(Get-ChildItem -LiteralPath (Join-Path $writeDir 'crashes') -File -ErrorAction SilentlyContinue) }
# this run's word: in every report it sends, so they can be told apart from other runs' and removed at the end
$runStart = Get-Date
$runWord = -join (1..8 | ForEach-Object { 'abcdefghijkmnopqrstuvwxyz'[(Get-Random -Maximum 25)] })
function Remove-RunReports {
	$removed = 0
	foreach ($json in @(Get-ChildItem -LiteralPath $serverReports -Recurse -Filter 'LR-*.json' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $runStart.AddSeconds(-5) })) {
		if (-not [IO.File]::ReadAllText($json.FullName).Contains($runWord)) { continue }
		$id = [IO.Path]::GetFileNameWithoutExtension($json.Name)
		Get-ChildItem -LiteralPath $json.DirectoryName -Filter "$id*" | Remove-Item -Force
		foreach ($index in Get-ChildItem -LiteralPath $serverReports -Filter 'index-*.tsv') {
			$kept = @(Get-Content -LiteralPath $index.FullName | Where-Object { -not $_.Contains($id) })
			[IO.File]::WriteAllText($index.FullName, $(if ($kept.Count) { ($kept -join "`n") + "`n" } else { '' }), (New-Object Text.UTF8Encoding $false))
		}
		$removed++
	}
	Write-Host "NOTE this run's reports removed from the login server's folder: $removed"
	return $removed
}
# one start of the client for a step: its facts, exit code and the title of a dialog it showed
function Invoke-Step([string]$step, [int]$seconds = 90, [switch]$Kill) {
	[IO.File]::WriteAllText("$client\reports-test-step.txt", "$step $runWord")
	$results = Join-Path $writeDir 'reports-test-results.txt'
	if (Test-Path -LiteralPath $results) { Remove-Item -LiteralPath $results -Force }
	$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
	$dialog = $null
	$deadline = (Get-Date).AddSeconds($seconds)
	while (-not $c.HasExited -and (Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 300
		if ($Kill -and (Get-Facts).ContainsKey('idle')) { Start-Sleep -Seconds 2; $c.Kill(); break }
		$title = [LunarisWindows]::CloseDialog($c.Id)
		if ($title) { $dialog = $title }
	}
	if (-not $c.HasExited) { $c.Kill(); if (-not $Kill) { Write-Host "  (the $step start did not finish in $seconds s)" } }
	$c.WaitForExit()
	Start-Sleep -Seconds 2
	$dump = "$env:LOCALAPPDATA\CrashDumps\LunarisClient.exe.$($c.Id).dmp"
	if (Test-Path -LiteralPath $dump) { Remove-Item -LiteralPath $dump -Force }
	return [pscustomobject]@{ Facts = (Get-Facts); Code = $c.ExitCode; Dialog = $dialog }
}

# a clean start: no crash files, pending reports or session marks from earlier runs
foreach ($old in (Join-Path $writeDir 'crashes'), (Join-Path $writeDir 'reports'), "$client\.lunaris-update\sessions.lua") {
	if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force }
}

$removed = 0
try {
# 1. a first start: no question
$r = Invoke-Step 'none'
Check ($r.Facts['question'] -eq 'none') "none: no question at a first start ($($r.Facts['question']))"

# 2. a crash
$r = Invoke-Step 'crash'
$files = Crash-Files
Check ($r.Code -eq -1073741819) ("crash: the client ended with an access violation (exit 0x{0:X8})" -f $r.Code)
Check ($r.Dialog -eq 'Lunaris Client') "crash: the crash handler told the player (dialog '$($r.Dialog)')"
$txt = $files | Where-Object { $_.Extension -eq '.txt' } | Select-Object -First 1
$dmp = $files | Where-Object { $_.Extension -eq '.dmp' } | Select-Object -First 1
Check ($null -ne $txt -and $null -ne $dmp) "crash: crash-*.txt and .dmp in the settings folder ($($files.Name -join ', '))"
if ($txt) {
	$crashText = [IO.File]::ReadAllText($txt.FullName)
	Check ($crashText -match '(?m)^reason: Access violation \(0xC0000005\)') 'crash: its reason'
	Check ($crashText -match '(?m)^exe pdb: [0-9A-F]{33,}') 'crash: the PDB it needs'
	Check ($crashText -match '(?m)^\s+\d+ LunarisClient\.exe\+0x[0-9a-f]+') 'crash: frames as LunarisClient.exe+offset'
	Check ($crashText -notmatch [regex]::Escape($env:USERNAME)) 'crash: no Windows user name in it'
}
if ($dmp) { Check ([Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($dmp.FullName), 0, 4) -eq 'MDMP') "crash: a minidump ($([math]::Round($dmp.Length / 1KB)) KB)" }

# 3. the next start asks; Send Report
$r = Invoke-Step 'answer'
Check ($r.Facts['question'] -like '*closed because of an error*') "answer: the question after a crash"
$crashId = $r.Facts['thanks']
Check ($crashId -match '^LR-[2-9A-Z]{6}$') "answer: a report number ($crashId)"
$report = if ($crashId -match '^LR-') { Get-Report $crashId } else { $null }
Check ($null -ne $report -and $report.kind -eq 'crash' -and $report.dump -and $report.where -like 'LunarisClient.exe+0x*') "answer: the server keeps it (kind $($report.kind), $($report.where), dump $($report.dump))"
Check ($null -ne $report -and $report.log -match 'reports-test|REPORTS|\[info\]') 'answer: with the crashed session''s log'
Check ((Crash-Files).Count -eq 0) 'answer: the crash files are gone'
# (the minidump the server got names no Windows account: the client takes the name out of its paths before sending,
# and the exe and the DLL no longer carry the build PC's; security review, 2026-10-04)
$serverDump = if ($report -and $report.dump) { Get-ChildItem -LiteralPath $serverReports -Recurse -Filter $report.dump -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
if ($serverDump) {
	$dumpBytes = [IO.File]::ReadAllBytes($serverDump.FullName)
	$account = Split-Path -Leaf $env:USERPROFILE
	$asText = [Text.Encoding]::GetEncoding(28591).GetString($dumpBytes)
	$wideAccount = -join ($account.ToCharArray() | ForEach-Object { "$_`0" })
	$named = $asText.IndexOf("\$account\", [StringComparison]::OrdinalIgnoreCase) -ge 0 -or $asText.IndexOf("\`0$wideAccount\`0", [StringComparison]::OrdinalIgnoreCase) -ge 0
	Check (-not $named) "answer: the minidump names no Windows account ($([math]::Round($dumpBytes.Length / 1KB)) KB)"
}
if ($crashId -match '^LR-') {
	$shown = & powershell -NoProfile -ExecutionPolicy Bypass -File "$Repo\deploy\ltc\reports.ps1" -Dir $serverReports -Show $crashId
	$named = @($shown | Where-Object { $_ -match 'LunarisClient\.exe\+0x[0-9a-f]+\s{3}\S.*\((src|C:)\\' })
	Check ($named.Count -ge 1) "reports.ps1: frames with function names ($($named.Count))"
	$named | Select-Object -First 4 | ForEach-Object { Write-Host "  $_" }
}

# 4. a start stopped by force, then the next start
$r = Invoke-Step 'idle' -Kill
$r = Invoke-Step 'answer'
Check ($r.Facts['question'] -like '*did not close normally*') "closed: the question after a stop by force"
$closedId = $r.Facts['thanks']
$report = if ($closedId -match '^LR-') { Get-Report $closedId } else { $null }
Check ($null -ne $report -and $report.kind -eq 'closed' -and $report.log -match 'idle') "closed: the report carries the stopped session's log ($closedId)"

# 5. a crash, then Don't Send
$null = Invoke-Step 'crash'
$before = @(Get-ChildItem -LiteralPath $serverReports -Recurse -Filter 'LR-*.json' -ErrorAction SilentlyContinue).Count
$r = Invoke-Step 'decline'
$after = @(Get-ChildItem -LiteralPath $serverReports -Recurse -Filter 'LR-*.json' -ErrorAction SilentlyContinue).Count
Check ($r.Facts['crashFilesLeft'] -eq '0' -and (Crash-Files).Count -eq 0) "decline: Don't Send removes the crash files"
Check ($after -eq $before) 'decline: nothing is sent'

# 6. Report a Problem
$r = Invoke-Step 'problem'
$problemId = $r.Facts['thanks']
$report = if ($problemId -match '^LR-') { Get-Report $problemId } else { $null }
Check ($null -ne $report -and $report.kind -eq 'problem' -and $report.text -like '*backpack window closed*') "problem: kept with the player's words ($problemId)"
Check ($null -ne $report -and $report.system.gpu -and $report.client.build) 'problem: the client and system facts'

# 7. offline: a crash, Send Report while nothing answers: kept on the PC, sent at the next start
$null = Invoke-Step 'crash'
$before = @(Get-ChildItem -LiteralPath $serverReports -Recurse -Filter 'LR-*.json' -ErrorAction SilentlyContinue).Count
$r = Invoke-Step 'offline'
Check ($r.Facts['answer'] -like '*send it the next time*') "offline: the player is told ($($r.Facts['answer']))"
Check (@(Get-ChildItem -LiteralPath (Join-Path $writeDir 'reports') -Filter 'pending-*.json' -ErrorAction SilentlyContinue).Count -eq 1) 'offline: one report waits on the PC'
Check ((Crash-Files).Count -eq 0) 'offline: the crash files are in that report now'
$r = Invoke-Step 'none'
Start-Sleep -Seconds 2
$waiting = @(Get-ChildItem -LiteralPath (Join-Path $writeDir 'reports') -Filter 'pending-*.json' -ErrorAction SilentlyContinue).Count
$after = @(Get-ChildItem -LiteralPath $serverReports -Recurse -Filter 'LR-*.json' -ErrorAction SilentlyContinue).Count
Check ($waiting -eq 0 -and $after -eq $before + 1) "offline: sent at the next start (waiting $waiting, on the server $($after - $before) more)"
Check ($r.Facts['question'] -eq 'none') 'none: no question after a normal close'
} finally {
	# (also when a step stopped the run: what it sent goes)
	$removed = Remove-RunReports
}
# the crash, the closed session, the problem and the offline crash: four reports, all gone again
Check ($removed -eq 4) "the run's own reports are removed at its end ($removed of 4; other runs' stay)"

if ($failed) { Write-Host "reports-run: $failed failed"; exit 1 }
Write-Host 'reports-run: all passed'
