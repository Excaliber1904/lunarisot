# A picture of a built Lunaris Client's login screen, taken from Windows (for checking the design without logging in):
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\login-shot.ps1 [-Client deploy\out\dev\LunarisClient] [-Out logs\ltc-login.png] [-Seconds 12]
#     [-Width 1280 -Height 800 [-Inner] | -Maximized] [-Lua "modules.client_bottommenu.onClickOnCalendar()"] [-LuaAt 9]
# Starts the client, waits, saves the window as a PNG and closes that client again (only the one it started). -Width and
# -Height size the window, or with -Inner the client's own area inside the frame (1020 x 644 is the smallest the client
# allows); -Maximized fills the screen, as a first start does. -Lua runs a line of client Lua at -LuaAt seconds (e.g. open
# a window to photograph) through a temporary mod, removed after.
param([string]$Client = '', [string]$Out = '', [int]$Seconds = 12, [int]$Width = 1280, [int]$Height = 800, [switch]$Inner, [switch]$Maximized, [string]$Lua = '', [int]$LuaAt = 9)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Client) { $Client = "$R\deploy\out\dev\LunarisClient" }
$Client = (Resolve-Path $Client).Path
if (-not $Out) { $Out = "$R\logs\ltc-login-$(Get-Date -Format 'yyyyMMdd-HHmmss').png" }
$exe = "$Client\LunarisClient.exe"
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
Add-Type -AssemblyName System.Drawing
if (-not ('LtcShotWindow' -as [type])) {
	Add-Type @'
using System; using System.Runtime.InteropServices;
public class LtcShotWindow {
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool repaint);
	[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
	public struct RECT { public int Left, Top, Right, Bottom; }
}
'@
}
[void][LtcShotWindow]::SetProcessDPIAware()
$mod = "$Client\mods\lunaris_shot"
# (a run stopped from outside leaves its mod behind: it must not run again in this start)
if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
if ($Lua) {
	New-Item -ItemType Directory -Force $mod | Out-Null
	[IO.File]::WriteAllText("$mod\lunaris_shot.otmod", "Module`n  name: lunaris_shot`n  description: login-shot.ps1 (test only)`n  author: LunarisOT`n  autoload: true`n  autoload-priority: 9999`n  scripts: [ shot ]`n", (New-Object Text.UTF8Encoding $false))
	[IO.File]::WriteAllText("$mod\shot.lua", "scheduleEvent(function()`n  local ok, err = pcall(function()`n    $Lua`n  end)`n  if not ok then g_logger.warning('[shot] ' .. tostring(err)) end`nend, $($LuaAt * 1000))`n", (New-Object Text.UTF8Encoding $false))
}
$p = Start-Process -FilePath $exe -WorkingDirectory $Client -PassThru
try {
	for ($i = 0; $i -lt 40 -and $p.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
	$h = $p.MainWindowHandle
	if ($h -eq [IntPtr]::Zero) { throw 'the client window did not appear' }
	# (a first start opens maximized: back to a normal window first; 9 = SW_RESTORE, 3 = SW_MAXIMIZE)
	Start-Sleep -Milliseconds 500
	[void][LtcShotWindow]::ShowWindow($h, $(if ($Maximized) { 3 } else { 9 }))
	if (-not $Maximized) { [void][LtcShotWindow]::MoveWindow($h, 40, 40, $Width, $Height, $true) }
	if ($Inner -and -not $Maximized) {
		# the frame's size, added so that the area inside it is -Width x -Height
		Start-Sleep -Milliseconds 300
		$c = New-Object LtcShotWindow+RECT
		[void][LtcShotWindow]::GetClientRect($h, [ref]$c)
		[void][LtcShotWindow]::MoveWindow($h, 40, 40, $Width + ($Width - $c.Right), $Height + ($Height - $c.Bottom), $true)
	}
	Start-Sleep -Seconds $Seconds
	[void][LtcShotWindow]::SetForegroundWindow($h)
	Start-Sleep -Milliseconds 500
	$r = New-Object LtcShotWindow+RECT
	[void][LtcShotWindow]::GetWindowRect($h, [ref]$r)
	$bmp = New-Object Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
	$g = [Drawing.Graphics]::FromImage($bmp)
	# the window's own picture (PrintWindow, full content): right even when another window lies over it (the owner may be
	# using the PC); copying the screen only when Windows cannot give it
	$hdc = $g.GetHdc()
	$printed = [LtcShotWindow]::PrintWindow($h, $hdc, 2)
	$g.ReleaseHdc($hdc)
	if (-not $printed) { $g.CopyFromScreen($r.Left, $r.Top, 0, 0, $bmp.Size) }
	New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
	$bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png)
	$g.Dispose(); $bmp.Dispose()
	"saved $Out"
} finally {
	if (-not $p.HasExited) { $p | Stop-Process -Force }
	if ($Lua) { Start-Sleep -Milliseconds 500; Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue }
}
# the client's errors and warnings of this start (a Lua error in a module leaves its part of the screen out)
$compact = [regex]::Match([IO.File]::ReadAllText("$Client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$log = "$Client\$compact.log"
if (Test-Path $log) {
	$problems = @(Get-Content $log | Select-String '\[(error|warning)\]|LUA ERROR' | Where-Object { $_.Line -notmatch 'Invalid thing type client id 0' })
	"client errors/warnings: $($problems.Count)"
	$problems | Select-Object -First 10 | ForEach-Object { "  $($_.Line)" }
}
