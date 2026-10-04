# The launch screens in pictures (client launch chat, 2026-10-04): starts a test build of the Lunaris Client that carries
# the preview mod (build-ltc.ps1 -Out <dir> -SettingsName lunarisclient-launchui -TestMods
# deploy\ltc\feasibility\launch_preview), takes a picture of the window's inside each time the mod says a screen is ready
# ("[PREVIEW] shot <size> <scenario>"), and checks the places the mod logs: the card, the logo, the launch line and the
# button pairs centred, every text inside its box, every part inside its card and the window. Never the owner's copy.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\launch-preview.ps1 -Client deploy\out\launch-ui\LunarisClient
# Output: logs\launch-preview-<time>\ (<size>-<scenario>.png, geo.txt, summary.txt).
# -Mod lunaris_login_preview takes the login screen's pictures the same way (modules/client_lunaris_screen, D68; build
# with -TestMods deploy\ltc\feasibility\login_preview).
param([Parameter(Mandatory = $true)][string]$Client, [int]$TimeoutSec = 600, [string]$Mod = 'lunaris_launch_preview')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$Client = (Resolve-Path $Client).Path
if ($Client.TrimEnd('\') -eq "$R\deploy\out\LunarisClient") { throw 'not the owner''s copy: give a test build (-Out a folder of its own)' }
$exe = "$Client\LunarisClient.exe"
if (-not (Test-Path "$Client\mods\$Mod")) { throw "no $Mod in $Client (build with -TestMods deploy\ltc\feasibility\<its folder>)" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$Client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$log = "$Client\$compact.log"
$out = "$R\logs\launch-preview-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -AssemblyName System.Drawing
if (-not ('LunarisShot' -as [type])) {
	Add-Type @'
using System; using System.Runtime.InteropServices;
public class LunarisShot {
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
	public struct RECT { public int Left, Top, Right, Bottom; }
	public struct POINT { public int X, Y; }
}
'@
}
[void][LunarisShot]::SetProcessDPIAware()

# the inside of the window (no frame), as the client draws it (PrintWindow: works while other windows cover it)
function Save-Shot($handle, [string]$file) {
	$wr = New-Object LunarisShot+RECT
	[void][LunarisShot]::GetWindowRect($handle, [ref]$wr)
	$cr = New-Object LunarisShot+RECT
	[void][LunarisShot]::GetClientRect($handle, [ref]$cr)
	$pt = New-Object LunarisShot+POINT
	[void][LunarisShot]::ClientToScreen($handle, [ref]$pt)
	$w = $wr.Right - $wr.Left; $h = $wr.Bottom - $wr.Top
	$bmp = New-Object Drawing.Bitmap $w, $h
	$g = [Drawing.Graphics]::FromImage($bmp)
	$hdc = $g.GetHdc()
	[void][LunarisShot]::PrintWindow($handle, $hdc, 2)
	$g.ReleaseHdc($hdc)
	$g.Dispose()
	$inside = New-Object Drawing.Rectangle ($pt.X - $wr.Left), ($pt.Y - $wr.Top), ($cr.Right - $cr.Left), ($cr.Bottom - $cr.Top)
	$part = $bmp.Clone($inside, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
	# PrintWindow sometimes hands back a blank (white) frame of an OpenGL window: one colour at nine points = no picture
	$colours = @{}
	foreach ($fx in 0.2, 0.5, 0.8) { foreach ($fy in 0.2, 0.5, 0.8) { $colours[$part.GetPixel([int]($part.Width * $fx), [int]($part.Height * $fy)).ToArgb()] = 1 } }
	$blank = $colours.Count -eq 1
	if (-not $blank) { $part.Save($file, [Drawing.Imaging.ImageFormat]::Png) }
	$part.Dispose(); $bmp.Dispose()
	return (-not $blank)
}

# the log, read while the client writes it
function Read-Log {
	if (-not (Test-Path $log)) { return @() }
	$fs = New-Object IO.FileStream $log, 'Open', 'Read', 'ReadWrite'
	try { $sr = New-Object IO.StreamReader $fs; $text = $sr.ReadToEnd() } finally { $fs.Dispose() }
	return @($text -split "`r?`n")
}

if (Test-Path $log) { [IO.File]::Delete($log) }
$p = Start-Process -FilePath $exe -WorkingDirectory $Client -PassThru
$null = $p.Handle
$shots = 0; $taken = @{}; $blankShots = @()
$deadline = (Get-Date).AddSeconds($TimeoutSec)
$done = $false
while ((Get-Date) -lt $deadline -and -not $p.HasExited) {
	$n = 0
	foreach ($line in (Read-Log | Where-Object { $_ -match '\[PREVIEW\] (shot .+|DONE|restore|maximize)$' })) {
		$n++
		if ($line -match '\[PREVIEW\] DONE') { $done = $true; continue }
		# the mod asks for its window maximized (the owner's screen) or back to normal (a maximized window takes no size)
		if ($line -match '\[PREVIEW\] (restore|maximize)$') {
			$how = $(if ($Matches[1] -eq 'restore') { 9 } else { 3 })
			if (-not $taken.ContainsKey("window $n")) { $taken["window $n"] = 1; $p.Refresh(); [void][LunarisShot]::ShowWindow($p.MainWindowHandle, $how) }
			continue
		}
		$key = ($line -replace '^.*\[PREVIEW\] shot ', '').Trim()
		if ($taken.ContainsKey($key)) { continue }
		$taken[$key] = 1
		$p.Refresh()
		$saved = $false
		for ($try = 0; $try -lt 8 -and -not $saved; $try++) {
			if ($try -gt 0) { Start-Sleep -Milliseconds 120 }
			$saved = Save-Shot $p.MainWindowHandle "$out\$($key -replace ' ', '-').png"
		}
		if ($saved) { $shots++ } else { $blankShots += $key }
	}
	if ($done) { break }
	Start-Sleep -Milliseconds 120
}
$p.WaitForExit(15000) | Out-Null
if (-not $p.HasExited) { $p | Stop-Process -Force; $p.WaitForExit(10000) | Out-Null }
$lines = Read-Log
Copy-Item $log "$out\client.log" -ErrorAction SilentlyContinue

# the checks on the places the mod logged
$summary = New-Object Collections.Generic.List[string]
$summary.Add("pictures: $shots, finished: $done")
if ($blankShots.Count) { $summary.Add("blank captures (no picture saved): $($blankShots -join ', ')") }
$geo = @($lines | Where-Object { $_ -match '\[PREVIEW\] (geo|window) ' } | ForEach-Object { $_ -replace '^.*\[PREVIEW\] ', '' })
[IO.File]::WriteAllLines("$out\geo.txt", [string[]]$geo, (New-Object Text.UTF8Encoding $false))
$problems = @($lines | Where-Object { $_ -match '\[PREVIEW\] problem ' } | ForEach-Object { $_ -replace '^.*\[PREVIEW\] ', '' })
$windows = @{}
$rects = @{}
foreach ($g in $geo) {
	$f = $g -split ' '
	if ($f[0] -eq 'window') { $windows["$($f[1]) $($f[2])"] = [int](($f[3] -split 'x')[0]); continue }
	$rects["$($f[1]) $($f[2]) $($f[3])"] = @([int]$f[4], [int]$f[5], [int]$f[6], [int]$f[7])
}
# centred: these parts' middles on the window's middle (1 px of rounding allowed)
foreach ($k in $rects.Keys) {
	$f = $k -split ' '
	$id = $f[2]
	if ($id -notin @('logo', 'pill', 'line', 'status', 'card', 'band', 'continueButton', 'divider', 'pageLabel', 'heading', 'date', 'intro', 'stopText', 'progressTrack', 'bar', 'enterButton')) { continue }
	$w = $windows["$($f[0]) $($f[1])"]
	if (-not $w) { continue }
	$r = $rects[$k]
	$mid = $r[0] + $r[2] / 2
	if ([Math]::Abs($mid - $w / 2) -gt 1.01) { $problems += "$k not centred (middle $mid, window $($w / 2))" }
}
# the logo pixel for pixel (owner 2026-10-04: "sharp and crisp"): exactly the size of one of its pictures
# (deploy/ltc/make-logo.ps1), never shrunk or stretched by the graphics card
# (from the script's own folder: the loops above use $r, which PowerShell takes for $R)
$logoWidths = @{}
Get-ChildItem "$PSScriptRoot\..\client\data\images\lunaris\wordmark" -Filter '*.png' | ForEach-Object { $logoWidths[[int]$_.BaseName] = $true }
foreach ($k in $rects.Keys) {
	if (($k -split ' ')[2] -ne 'logo') { continue }
	$lr = $rects[$k]
	if (-not $logoWidths.ContainsKey($lr[2]) -or $lr[3] -ne [Math]::Floor($lr[2] * 150 / 540 + 0.5)) { $problems += "$k is $($lr[2]) x $($lr[3]), not one of the logo's pictures (so not pixel for pixel)" }
}
# pairs: the same gap to the window's middle on both sides, the same size
foreach ($k in $windows.Keys) {
	$w = $windows[$k]
	# the bar: its left group (login: Options .. Guides; character list: Log Out .. What's New) and right group (Website
	# .. Exit) mirror each other
	foreach ($group in @(@('optionsButton', 'guidesButton'), @('logoutButton', 'whatsNewButton'))) {
		$o = $rects["$k $($group[0])"]; $g = $rects["$k $($group[1])"]; $s = $rects["$k websiteButton"]; $e = $rects["$k exitButton"]
		if ($group[0] -eq 'optionsButton' -and $rects["$k logoutButton"]) { continue }
		if ($o -and $g -and $s -and $e) {
			$outer = [Math]::Abs($o[0] - ($w - ($e[0] + $e[2]))); $innerEdge = [Math]::Abs(($g[0] + $g[2]) - ($w - $s[0]))
			if ($outer -gt 1.01 -or $innerEdge -gt 1.01) { $problems += "$k the bar's two button groups are not mirrored (outer $outer, inner $innerEdge)" }
		}
	}
	foreach ($pair in @(@('olderButton', 'newerButton'), @('exitButton', 'downloadsButton'), @('cornerLeft', 'cornerRight'), @('signCard', 'eventsCard'), @('listCard', 'accountCard'))) {
		$a = $rects["$k $($pair[0])"]; $b = $rects["$k $($pair[1])"]
		if (-not $a -or -not $b) { continue }
		$leftGap = $w / 2 - ($a[0] + $a[2]); $rightGap = $b[0] - $w / 2
		if ([Math]::Abs($leftGap - $rightGap) -gt 1.01 -or $a[2] -ne $b[2] -or $a[1] -ne $b[1]) { $problems += "$k $($pair[0])/$($pair[1]) not mirrored (gaps $leftGap/$rightGap, widths $($a[2])/$($b[2]), tops $($a[1])/$($b[1]))" }
	}
}
# "max" must really be the whole screen's width
Add-Type -AssemblyName System.Windows.Forms
$screenW = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Width
foreach ($k in $windows.Keys) { if ($k -like 'max *' -and $windows[$k] -lt $screenW * 0.95) { $problems += "$k is $($windows[$k]) wide, the screen $screenW (not maximized)" } }
$errors = @($lines | Where-Object { $_ -match '\[error\]|LUA ERROR|attempt to' -and $_ -notmatch 'Invalid thing type client id 0' })
$summary.Add("problems: $($problems.Count)")
$problems | ForEach-Object { $summary.Add("  $_") }
$summary.Add("client log errors: $($errors.Count)")
$errors | Select-Object -First 20 | ForEach-Object { $summary.Add("  $_") }
[IO.File]::WriteAllLines("$out\summary.txt", [string[]]$summary, (New-Object Text.UTF8Encoding $false))
$summary
"Results in $out"
