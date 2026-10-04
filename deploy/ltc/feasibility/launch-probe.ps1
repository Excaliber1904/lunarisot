# The launch probe (client launch chat, 2026-10-04): starts a test build of the Lunaris Client that carries the probe mod
# (build-ltc.ps1 -Out <dir> -SettingsName lunarisclient-launch -TestMods deploy\ltc\feasibility\launch_probe), times
# the process start, the window appearing and the probe's marks (module steps, the 15.11 game files, onRun, the first
# poll, the login screen), and records what the probe found (LuaJIT ffi, renames incl. the running exe, the signature
# check, hashing every file in the client, HTTPS). Never the owner's copy: refused for deploy\out\LunarisClient.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\launch-probe.ps1 -Client deploy\out\launch\LunarisClient [-Runs 3]
# Output: logs\launch-probe-<time>\ (run-N.log, summary.txt).
param([Parameter(Mandatory = $true)][string]$Client, [int]$Runs = 3, [int]$TimeoutSec = 120)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$Client = (Resolve-Path $Client).Path
if ($Client.TrimEnd('\') -eq "$R\deploy\out\LunarisClient") { throw 'not the owner''s copy: give a test build (-Out a folder of its own)' }
$exe = "$Client\LunarisClient.exe"
$mod = "$Client\mods\lunaris_launch_probe"
if (-not (Test-Path "$mod\launch_probe.lua")) { throw "no probe in $Client (build with -TestMods deploy\ltc\feasibility\launch_probe)" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$Client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$log = "$Client\$compact.log"
$out = "$R\logs\launch-probe-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null

# the probe hashes every client file in the client and compares with .NET's hashes
$sha = [Security.Cryptography.SHA256]::Create()
$lines = New-Object Collections.Generic.List[string]
$watch = [Diagnostics.Stopwatch]::StartNew()
foreach ($f in Get-ChildItem $Client -Recurse -File) {
	$rel = $f.FullName.Substring($Client.Length + 1).Replace('\', '/')
	if ($rel -like 'mods/lunaris_launch_probe/*' -or $rel -eq "$compact.log" -or $rel -like '.lunaris-probe/*') { continue }
	$stream = [IO.File]::OpenRead($f.FullName)
	try { $hash = -join ($sha.ComputeHash($stream) | ForEach-Object { $_.ToString('x2') }) } finally { $stream.Dispose() }
	$lines.Add("$rel`t$hash")
}
$watch.Stop()
[IO.File]::WriteAllLines("$mod\files.txt", $lines, (New-Object Text.UTF8Encoding $false))
$netLine = "net hashing: $($lines.Count) files in $($watch.ElapsedMilliseconds) ms (.NET, this PC)"

# put the exe back if a run was cut short during the running-exe rename test
function Restore-Exe {
	$aside = "$Client\.lunaris-probe\LunarisClient.old.exe"
	if (-not (Test-Path $exe) -and (Test-Path $aside)) { Move-Item $aside $exe; Write-Host 'restored LunarisClient.exe' }
}

$summary = New-Object Collections.Generic.List[string]
$summary.Add($netLine)
for ($run = 1; $run -le $Runs; $run++) {
	Restore-Exe
	if (Test-Path $log) { [IO.File]::Delete($log) }
	$p = Start-Process -FilePath $exe -WorkingDirectory $Client -PassThru
	$started = $p.StartTime
	$windowMs = -1
	$deadline = (Get-Date).AddSeconds($TimeoutSec)
	$done = $false
	while ((Get-Date) -lt $deadline -and -not $p.HasExited) {
		if ($windowMs -lt 0) {
			$p.Refresh()
			if ($p.MainWindowHandle -ne [IntPtr]::Zero) { $windowMs = [int]((Get-Date) - $started).TotalMilliseconds }
			Start-Sleep -Milliseconds 10
			continue
		}
		if ((Test-Path $log) -and (Select-String -Path $log -Pattern '\[PROBE\] DONE' -Quiet)) { $done = $true; break }
		Start-Sleep -Milliseconds 250
	}
	Start-Sleep -Milliseconds 300
	if (-not $p.HasExited) { $p | Stop-Process -Force }
	$p.WaitForExit(10000) | Out-Null
	Restore-Exe
	Copy-Item $log "$out\run-$run.log" -ErrorAction SilentlyContinue
	$probe = @(Get-Content "$out\run-$run.log" -ErrorAction SilentlyContinue | Select-String '\[PROBE\]' | ForEach-Object { ($_.Line -replace '^.*?\[PROBE\] ', '') })
	$marks = @{}
	foreach ($l in $probe) { if ($l -match '^mark (\S+) (\d+)$') { $marks[$Matches[1]] = [int]$Matches[2] } }
	$summary.Add(("run {0}: window {1} ms | probe {2} | onRun {3} | first-poll {4} | login-visible {5} | done={6}" -f $run, $windowMs, $marks['probe'], $marks['onRun'], $marks['first-poll'], $marks['login-visible'], $done))
	foreach ($l in $probe) { if ($l -notmatch '^mark ') { $summary.Add("  $l") } }
	$errors = @(Get-Content "$out\run-$run.log" -ErrorAction SilentlyContinue | Select-String '\[error\]|LUA ERROR' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' })
	$summary.Add("  client log errors: $($errors.Count)")
	$errors | Select-Object -First 5 | ForEach-Object { $summary.Add("    $($_.Line)") }
	Start-Sleep -Seconds 2
}
[IO.File]::Delete("$mod\files.txt")
[IO.File]::WriteAllLines("$out\summary.txt", $summary, (New-Object Text.UTF8Encoding $false))
$summary
"Results in $out"
