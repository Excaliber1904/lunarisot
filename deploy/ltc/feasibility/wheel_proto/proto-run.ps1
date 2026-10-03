# Runs the wheel prototype on PC (test only): starts a test build with the prototype mod, samples the two timing squares
# on the screen many times a second, takes a picture, closes the client, and prints the prototype's log lines and the
# delay between each colour change (the client's log time) and the moment the screen showed it.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\wheel_proto\proto-run.ps1 [-Client deploy\out\wheel\LunarisClient]
param([string]$Client = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\wheel\LunarisClient" }
$exe = "$client\LunarisClient.exe"
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$logFile = "$client\$compact.log"
$out = "$R\logs\wheel-proto-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
Add-Type -AssemblyName System.Drawing
if (-not ('ProtoWin' -as [type])) {
	Add-Type @'
using System; using System.Runtime.InteropServices;
public class ProtoWin {
	[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool repaint);
	[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
	public struct RECT { public int Left, Top, Right, Bottom; }
	public struct POINT { public int X, Y; }
}
'@
}
[void][ProtoWin]::SetProcessDPIAware()
$mod = "$client\mods\lunaris_wheel_proto"
if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
New-Item -ItemType Directory -Force $mod | Out-Null
Get-ChildItem $PSScriptRoot -File | Where-Object { $_.Extension -in '.otmod', '.lua', '.png' } | Copy-Item -Destination $mod
if (Test-Path $logFile) { [IO.File]::WriteAllText($logFile, '') }
$p = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
$samples = New-Object System.Collections.Generic.List[string]
try {
	for ($i = 0; $i -lt 40 -and $p.MainWindowHandle -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 250; $p.Refresh() }
	$h = $p.MainWindowHandle
	Start-Sleep -Milliseconds 500
	[void][ProtoWin]::ShowWindow($h, 9)
	[void][ProtoWin]::MoveWindow($h, 40, 40, 1280, 800, $true)
	Start-Sleep -Milliseconds 300
	$c = New-Object ProtoWin+RECT
	[void][ProtoWin]::GetClientRect($h, [ref]$c)
	[void][ProtoWin]::MoveWindow($h, 40, 40, 1280 + (1280 - $c.Right), 800 + (800 - $c.Bottom), $true)
	$started = Get-Date
	# the squares' centres in the client area (setRect takes window coordinates): the squares at (30, 330) and (110, 330), 60 px
	$pts = @()
	foreach ($xy in @(@(60, 360), @(140, 360))) {
		$pt = New-Object ProtoWin+POINT
		$pt.X = $xy[0]; $pt.Y = $xy[1]
		[void][ProtoWin]::ClientToScreen($h, [ref]$pt)
		$pts += , @($pt.X, $pt.Y)
	}
	$bmp = New-Object Drawing.Bitmap 1, 1
	$gfx = [Drawing.Graphics]::FromImage($bmp)
	$shotTaken = $false
	while (((Get-Date) - $started).TotalSeconds -lt 36) {
		$el = ((Get-Date) - $started).TotalSeconds
		if ($el -lt 11) { Start-Sleep -Milliseconds 200; [void][ProtoWin]::SetForegroundWindow($h); continue }
		$cols = @()
		foreach ($pt in $pts) {
			$gfx.CopyFromScreen($pt[0], $pt[1], 0, 0, (New-Object Drawing.Size 1, 1))
			$px = $bmp.GetPixel(0, 0)
			$cols += ('{0:x2}{1:x2}{2:x2}' -f $px.R, $px.G, $px.B)
		}
		$samples.Add(((Get-Date).ToString('HH:mm:ss.fff') + ' ' + ($cols -join ' ')))
		if (-not $shotTaken -and $el -gt 30) {
			$shotTaken = $true
			$r2 = New-Object ProtoWin+RECT
			[void][ProtoWin]::GetClientRect($h, [ref]$r2)
			$o = New-Object ProtoWin+POINT
			[void][ProtoWin]::ClientToScreen($h, [ref]$o)
			$full = New-Object Drawing.Bitmap $r2.Right, $r2.Bottom
			$fg = [Drawing.Graphics]::FromImage($full)
			$fg.CopyFromScreen($o.X, $o.Y, 0, 0, (New-Object Drawing.Size $r2.Right, $r2.Bottom))
			$fg.Dispose()
			$full.Save("$out\proto-pc.png", [Drawing.Imaging.ImageFormat]::Png)
			$full.Dispose()
		}
	}
	$gfx.Dispose(); $bmp.Dispose()
} finally {
	Start-Sleep -Milliseconds 300
	try { $p | Stop-Process -Force -ErrorAction SilentlyContinue } catch {}
	Start-Sleep -Milliseconds 500
	try { Remove-Item $mod -Recurse -Force } catch {}
}
[IO.File]::WriteAllLines("$out\samples.txt", $samples)
Copy-Item $logFile "$out\client.log" -ErrorAction SilentlyContinue
$lines = Get-Content "$out\client.log" | Select-String '\[PROTO\]' | ForEach-Object { $_.Line }
$lines
# the delay of each colour change: the first sample after the log line that shows the new colour
function Get-Time([string]$s) { [DateTime]::ParseExact($s, 'HH:mm:ss.fff', $null) }
$parsed = $samples | ForEach-Object { $f = $_ -split ' '; [pscustomobject]@{ T = Get-Time $f[0]; A = $f[1]; B = $f[2] } }
foreach ($l in $lines) {
	$m = [regex]::Match($l, '^\[\d{4}-\d\d-\d\d (\d\d:\d\d:\d\d\.\d{3})\].*C (plain|repaint) #(\w{6})')
	if (-not $m.Success) { continue }
	$t = Get-Time $m.Groups[1].Value
	$want = $m.Groups[3].Value
	$col = if ($m.Groups[2].Value -eq 'plain') { 'A' } else { 'B' }
	$hit = $parsed | Where-Object { $_.T -ge $t -and $_.$col -like ($(if ($want -eq '00ff00') { '00f*' } else { 'f*00' })) } | Select-Object -First 1
	$prev = $parsed | Where-Object { $_.T -lt $t } | Select-Object -Last 1
	"{0} {1}: shown after {2} ms (samples every ~{3} ms)" -f $m.Groups[2].Value, $want, $(if ($hit) { [int]($hit.T - $t).TotalMilliseconds } else { 'never' }), [int](($parsed[-1].T - $parsed[0].T).TotalMilliseconds / [Math]::Max(1, $parsed.Count))
}
"results in $out"
