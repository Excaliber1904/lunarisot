# Phase 4 feasibility run: OTClient (otclient\<version>\win, downloaded with the owner's approval, not in git) plays
# "Bot Tester 9" against the local server while deploy/tests/p4_otc_helper.lua does the server side. Collects
# otclient.log ("[FEAS]" lines, packet errors) and the screenshots into logs\otc-feasibility-<stamp>\.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\run.ps1 [-Version 4.1]
# Bot Tester 9 is set to level 100 (Elite Knight) in the Thais temple for the run and put back to a level 8 knight afterwards.
# The credentials file the client reads is written for the run only and deleted at the end (never printed).
# -Ltc runs the built Lunaris Client (deploy\out\LunarisClient, from deploy\ltc\build-ltc.ps1) instead of stock OTClient;
# -Client <folder> runs a Lunaris Client built elsewhere (build-ltc.ps1 -Out <dir>: <dir>\LunarisClient), e.g. while
# someone plays the default build.
# The client starts once the server helper has started (its START in Canary's log): a Canary started without test mode
# has no /test, and the run stops there (deploy\tests\run.ps1 -Restart once starts it with /test).
param([string]$Version = '4.1', [switch]$Ltc, [string]$Client = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if ($Client) { $Ltc = [switch]$true }
$client = if ($Client) { (Resolve-Path $Client).Path } elseif ($Ltc) { "$R\deploy\out\LunarisClient" } else { "$R\otclient\$Version\win" }
$exe = if ($Ltc) { "$client\LunarisClient.exe" } else { "$client\otclient_gl_x64.exe" }
# the client names its log after its short name (init.lua setCompactName): lunarisclient.log in the Lunaris Client,
# lunarisclient-test.log in a test build (build-ltc.ps1 -SettingsName lunarisclient-test)
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logName = if ($compact) { "$compact.log" } elseif ($Ltc) { 'lunarisclient.log' } else { 'otclient.log' }
if (-not (Test-Path $exe)) { throw "OTClient not found at $exe" }
# a client without our own game key never logs in: stop now (stock OTClient carries the public OTServ key every OT
# server shares, so only a Lunaris Client build can play here since 2026-10-04)
. "$PSScriptRoot\client-key-check.ps1"
Assert-ClientGameKey $client $(if ($Ltc) { '' } else { 'deploy\ltc\build-ltc.ps1 and run with -Ltc or -Client <its folder> (stock OTClient has no setting for another key)' })
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\otc-feasibility-$stamp"
New-Item -ItemType Directory -Force $out | Out-Null

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
}
function Get-OurOtc { Get-Process ([IO.Path]::GetFileNameWithoutExtension($exe)) -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } }
# Canary's newest log, and where it ends now (the server helper's START must come after that)
function Get-CanaryLog { Get-ChildItem "$R\logs\canary-2*.log" -Exclude *.err.log -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1 }
function Get-LogMark {
	$log = Get-CanaryLog
	if ($log) { return @{ Path = $log.FullName; Length = $log.Length } }
	return $null
}
# true once "[test <name>] START" is in Canary's log after the mark (a new log, after a restart, is read whole); false
# when the helper ended first or $timeout seconds passed
function Wait-TestStart([string]$test, $mark, $process, [int]$timeout = 90) {
	$line = "[test $test] START"
	$deadline = (Get-Date).AddSeconds($timeout)
	while ((Get-Date) -lt $deadline) {
		$log = Get-CanaryLog
		if ($log) {
			$from = if ($mark -and $log.FullName -eq $mark.Path) { $mark.Length } else { 0 }
			$fs = [IO.File]::Open($log.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
			try {
				if ($from -gt $fs.Length) { $from = 0 }
				[void]$fs.Seek($from, [IO.SeekOrigin]::Begin)
				if ((New-Object IO.StreamReader($fs)).ReadToEnd().Contains($line)) { return $true }
			} finally { $fs.Dispose() }
		}
		if ($process.HasExited) { return $false }
		Start-Sleep -Milliseconds 500
	}
	return $false
}
# a picture of the client's window from Windows (the client's own screenshot crashed it before entering the world)
Add-Type -AssemblyName System.Drawing
if (-not ('FeasWindow' -as [type])) {
	Add-Type @'
using System; using System.Runtime.InteropServices;
public class FeasWindow {
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	public struct RECT { public int Left, Top, Right, Bottom; }
}
'@
}
[void][FeasWindow]::SetProcessDPIAware()
function Save-Window($process, [string]$file) {
	try {
		$process.Refresh()
		$h = $process.MainWindowHandle
		if ($h -eq [IntPtr]::Zero) { return }
		[void][FeasWindow]::SetForegroundWindow($h)
		Start-Sleep -Milliseconds 400
		$r = New-Object FeasWindow+RECT
		[void][FeasWindow]::GetWindowRect($h, [ref]$r)
		$bmp = New-Object Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
		$g = [Drawing.Graphics]::FromImage($bmp)
		$g.CopyFromScreen($r.Left, $r.Top, 0, 0, $bmp.Size)
		$bmp.Save($file, [Drawing.Imaging.ImageFormat]::Png)
		$g.Dispose(); $bmp.Dispose()
	} catch { Write-Host "window capture failed: $_" }
}

if (Get-OurOtc) { throw 'OTClient is already running' }
if ((Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = 'Bot Tester 9'") -ne '0') { throw 'Bot Tester 9 is online' }

# 1. the character: level 100 Elite Knight (promoted, for the Wheel of Destiny) in the Thais temple
$temple = (Invoke-Sql 'SELECT posx, posy, posz FROM towns WHERE id = 8') -split "`t"
# experience for level L: (50 (L-1)^3 - 150 (L-1)^2 + 400 (L-1)) / 3
Invoke-Sql "UPDATE players SET level = 100, experience = 15694800, vocation = 8, health = 1565, healthmax = 1565, mana = 550, manamax = 550, cap = 2770, town_id = 8, posx = $($temple[0]), posy = $($temple[1]), posz = $($temple[2]) WHERE name = 'Bot Tester 9'"

# 2. the client: our login server, no third-party asset download, the test mod and the credentials (run only)
$init = "$client\init.lua"
if (-not $Ltc) {
if (-not (Test-Path "$init.orig")) { Copy-Item $init "$init.orig" }
$text = [IO.File]::ReadAllText("$init.orig")
$text = $text.Replace('--status = "http://localhost/login.php"', 'status = "http://127.0.0.1:8088/login"')
$text = [regex]::Replace($text, '(clientAssets = \{\s*enabled = )true', '${1}false')
$text = [regex]::Replace($text, '\["http://127\.0\.0\.1/login\.php"\] = \{\s*port = 80,', '["http://127.0.0.1:8088/login"] = {' + "`n            port = 8088,")
$text = [regex]::Replace($text, '(?s)\s*-- External server.*?\["ip\.net"\] = \{.*?\}\s*(?=\}\s*end)', "`n    ")
[IO.File]::WriteAllText($init, $text, (New-Object Text.UTF8Encoding $false))
}  # (the Lunaris Client is built with our login server already)
$mod = "$client\mods\lunaris_feasibility"
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\lunaris_feasibility.otmod", "$PSScriptRoot\feasibility.lua" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
[IO.File]::WriteAllText("$mod\creds.txt", "@bot9`n$botPassword`nBot Tester 9`n", (New-Object Text.UTF8Encoding $false))
Remove-Item "$client\$logName" -ErrorAction SilentlyContinue

$serverStarted = $false
try {
	# 3. the server helper (GOD runs /test p4_otc_helper; Bot Tester 1 stays online for the party step); the client only
	# once it started
	$mark = Get-LogMark
	$helper = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\tests\run.ps1", '-Bots', '1', '-Seconds', '370', 'p4_otc_helper' `
		-RedirectStandardOutput "$out\server-helper.txt" -RedirectStandardError "$out\server-helper.err.txt" -WindowStyle Hidden -PassThru
	$serverStarted = Wait-TestStart 'p4_otc_helper' $mark $helper
	if (-not $serverStarted) {
		throw "the server helper did not start: no '[test p4_otc_helper] START' in Canary's log within 90 s (a Canary started without test mode has no /test: run deploy\tests\run.ps1 -Restart once, then this again)"
	}
	# 4. the client
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	# the harness asks for the login-screen extras at 3 s, logs in at 9 s and picks the character 4 s after the list shows
	Start-Sleep 8
	Save-Window $otc "$out\feas_00_login_screen.png"
	Start-Sleep 4
	Save-Window $otc "$out\feas_00_character_list.png"
	$deadline = (Get-Date).AddSeconds(390)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep 5
		if ((Test-Path "$client\$logName") -and (Select-String -Path "$client\$logName" -Pattern '\[FEAS\] DONE' -Quiet)) { break }
		if ($otc.HasExited) { break }
	}
	Start-Sleep 3
} finally {
	# every clean-up step on its own (an empty client log once stopped the rest, and the character stayed level 100)
	try { Remove-Item "$mod\creds.txt" -ErrorAction SilentlyContinue } catch {}
	try { Get-OurOtc | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
	# 5. put Bot Tester 9 back (level 8, Thais temple) once it is out of the game
	try {
		for ($i = 0; $i -lt 30 -and (Invoke-Sql "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = 'Bot Tester 9'") -ne '0'; $i++) { Start-Sleep 2 }
		Invoke-Sql "UPDATE players SET level = 8, experience = 4200, vocation = 4, health = 185, healthmax = 185, mana = 90, manamax = 90, cap = 470, posx = $($temple[0]), posy = $($temple[1]), posz = $($temple[2]) WHERE name = 'Bot Tester 9'"
	} catch { Write-Host "Bot Tester 9 not put back: $_" }
	# (a server helper that never started: GOD logs out by itself, nothing to wait for)
	try { if ($helper -and $serverStarted) { $helper | Wait-Process -Timeout 400 -ErrorAction SilentlyContinue } } catch {}
	try {
		Copy-Item "$client\$logName" "$out\otclient.log" -ErrorAction SilentlyContinue
		$logText = if (Test-Path "$out\otclient.log") { [IO.File]::ReadAllText("$out\otclient.log") } else { '' }
		$writeDir = [regex]::Match($logText, '\[FEAS\] start; write dir (.+?)\r?\n').Groups[1].Value
		if ($writeDir -and (Test-Path $writeDir)) { Get-ChildItem $writeDir -Recurse -Filter 'feas_*.png' | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-15) } | Copy-Item -Destination $out }
	} catch { Write-Host "collecting the results failed: $_" }
}
Get-Content "$out\otclient.log" -ErrorAction SilentlyContinue | Select-String '\[FEAS\]|ERROR|rror' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' } | ForEach-Object { $_.Line }
# the client's own errors, besides the known harmless one (the bestiary lists item-shaped creatures)
$clientErrors = @(Get-Content "$out\otclient.log" -ErrorAction SilentlyContinue | Select-String '\[error\]' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' })
Write-Host ("Client log errors (besides 'Invalid thing type client id 0'): {0}" -f $clientErrors.Count)
Write-Host "Results in $out"
