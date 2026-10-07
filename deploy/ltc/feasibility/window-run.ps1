# The Lunaris Client's window keeps its size from one start to the next (client chat 2, 2026-10-07; cxx/c9 and
# deploy/upstream/report-otclient-window-grows.md): OTClient 4.1's WIN32Window::getClientRect took a Windows RECT's
# exclusive right and bottom as inclusive, so every start gave the window back 1 px wider and taller than it was closed
# at. This runner starts a test build (its own settings name, never the players' settings; they are cleared first),
# makes its window -Width x -Height, closes it with the window's close button and starts it again -Restarts times,
# reading the window's inside (GetClientRect) each time; then maximizes it, closes it maximized and starts it again (it
# must come back maximized), restores it (it must come back to the size it had before) and starts it once more. No
# server: the login screen is enough. PASS/FAIL lines, then "DONE <passed> passed, <failed> failed" (exit 1 on a FAIL).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\window-run.ps1 -Client deploy\out\<test>\LunarisClient
#     [-Width 1280 -Height 800] [-Restarts 3]
param([Parameter(Mandatory = $true)][string]$Client, [int]$Width = 1280, [int]$Height = 800, [ValidateRange(1, 10)][int]$Restarts = 3)
$ErrorActionPreference = 'Stop'
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if (-not $compact -or $compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
. "$PSScriptRoot\real-input.ps1"
[void][LtcRealInput]::SetProcessDPIAware()
if (-not ('LtcWindowState' -as [type])) {
	Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class LtcWindowState {
	[DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
}
'@
}
$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
$config = "$settingsRoot\$compact\config.otml"
$passed = 0
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text"; $script:passed++ } else { Write-Host "FAIL $text"; $script:failed++ } }
function Start-Client {
	$p = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	for ($i = 0; $i -lt 80 -and $p.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
	if ($p.MainWindowHandle -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	return $p
}
# the window's inside ("<width>x<height>") once it has stopped changing (startup.lua sizes it, places it, then
# maximizes it when it was closed maximized)
function Get-Inside($p) {
	$last = $null
	$same = 0
	for ($i = 0; $i -lt 80; $i++) {
		Start-Sleep -Milliseconds 250
		$r = New-Object 'LtcRealInput+RECT'
		[void][LtcRealInput]::GetClientRect($p.MainWindowHandle, [ref]$r)
		$now = '{0}x{1}' -f ($r.Right - $r.Left), ($r.Bottom - $r.Top)
		if ($now -eq $last) {
			$same++
			if ($same -ge 6) { return $now }
		} else {
			$same = 0
			$last = $now
		}
	}
	return $last
}
function Close-Client($p) {
	# (the window's close button: the client saves its settings on the way out)
	[LtcRealInput]::Close($p.MainWindowHandle)
	if (-not $p.WaitForExit(30000)) { throw 'the client did not close within 30 s of its close button' }
}
function Get-Saved {
	if (-not (Test-Path $config)) { return '(no settings file)' }
	return (@(Select-String -Path $config -Pattern '^\s*window-(size|maximized):' | ForEach-Object { $_.Line.Trim() }) -join ', ')
}

$p = $null
try {
	# a clean start: the test build's own settings and its session marks (a killed client's mark asks about a report)
	if (Test-Path $settingsRoot) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue

	# 1. a first start fills the screen (the Lunaris Client's default): a normal -Width x -Height window, then closed
	$p = Start-Client
	[void](Get-Inside $p)
	[void][LtcRealInput]::ShowWindow($p.MainWindowHandle, 9) # SW_RESTORE
	[void][LtcRealInput]::MoveWindow($p.MainWindowHandle, 40, 40, $Width, $Height, $true)
	$size = Get-Inside $p
	Write-Host "NOTE a $Width x $Height window: its inside is $size"
	Close-Client $p
	Write-Host "NOTE saved at the close: $(Get-Saved)"
	for ($n = 1; $n -le $Restarts; $n++) {
		$p = Start-Client
		$now = Get-Inside $p
		Check ($now -eq $size) "start $($n + 1): the window came back at the size it was closed at ($now; it was $size)"
		Close-Client $p
		Write-Host "NOTE saved at the close: $(Get-Saved)"
	}

	# 2. maximized and closed: it starts maximized; restored, it has the size it had before; and keeps it
	$p = Start-Client
	[void](Get-Inside $p)
	[void][LtcRealInput]::ShowWindow($p.MainWindowHandle, 3) # SW_MAXIMIZE
	$max = Get-Inside $p
	Check ([LtcWindowState]::IsZoomed($p.MainWindowHandle)) "maximized ($max)"
	Close-Client $p
	Write-Host "NOTE saved at the close: $(Get-Saved)"
	$p = Start-Client
	$again = Get-Inside $p
	Check ([LtcWindowState]::IsZoomed($p.MainWindowHandle) -and $again -eq $max) "started again maximized ($again)"
	[void][LtcRealInput]::ShowWindow($p.MainWindowHandle, 9) # SW_RESTORE
	$restored = Get-Inside $p
	Check ($restored -eq $size) "restored: the size it had before it was maximized ($restored; it was $size)"
	Close-Client $p
	$p = Start-Client
	$last = Get-Inside $p
	Check ((-not [LtcWindowState]::IsZoomed($p.MainWindowHandle)) -and $last -eq $size) "started once more: a normal window of that size ($last)"
	Close-Client $p
	$p = $null
} finally {
	if ($p -and -not $p.HasExited) { try { $p.Kill() } catch {} }
}
Write-Host "DONE $passed passed, $failed failed"
if ($failed -gt 0) { exit 1 }
