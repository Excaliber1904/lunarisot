# Placeholder art for the Lunaris Client until the Phase 5 brand art exists: the login background (1920x1080, a night
# sky with a full moon and the server name) and the window icon (256x256 moon). Drawn here, nothing downloaded.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\make-placeholder-art.ps1 -Force
# Retired (D52, 2026-10-03): the background is the login painting (tools/moonart/login_finish.php) and the window and
# Android icons come from the website's moon (tools/moonart/client_icons.php). Kept for the record; it refuses to run
# without -Force, since it would overwrite all of them.
param([switch]$Force)
$ErrorActionPreference = 'Stop'
if (-not $Force) { throw 'make-placeholder-art.ps1 is retired (D52): it would overwrite the login painting and the icons. Use tools\moonart\client_icons.php for the icons.' }
Add-Type -AssemblyName System.Drawing
$out = "$PSScriptRoot\client\data\images"
New-Item -ItemType Directory -Force $out | Out-Null

function New-Moon([Drawing.Graphics]$g, [float]$cx, [float]$cy, [float]$r) {
	# glow
	for ($i = 8; $i -ge 1; $i--) {
		$a = [int](10 * (9 - $i))
		$brush = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb([Math]::Min(60, $a / 2), 200, 215, 255))
		$gr = $r + $i * $r / 10
		$g.FillEllipse($brush, $cx - $gr, $cy - $gr, 2 * $gr, 2 * $gr)
		$brush.Dispose()
	}
	$rect = New-Object Drawing.RectangleF ($cx - $r), ($cy - $r), (2 * $r), (2 * $r)
	$moon = New-Object Drawing.Drawing2D.LinearGradientBrush $rect, ([Drawing.Color]::FromArgb(255, 250, 248, 235)), ([Drawing.Color]::FromArgb(255, 205, 210, 225)), 45
	$g.FillEllipse($moon, $rect)
	$moon.Dispose()
	# a few soft craters
	$rnd = New-Object Random 7
	for ($i = 0; $i -lt 9; $i++) {
		$cr = $r * (0.06 + $rnd.NextDouble() * 0.12)
		$ang = $rnd.NextDouble() * 2 * [Math]::PI
		$dist = $rnd.NextDouble() * ($r - $cr) * 0.85
		$x = $cx + [Math]::Cos($ang) * $dist
		$y = $cy + [Math]::Sin($ang) * $dist
		$crater = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(45, 120, 125, 145))
		$g.FillEllipse($crater, [float]($x - $cr), [float]($y - $cr), [float](2 * $cr), [float](2 * $cr))
		$crater.Dispose()
	}
}

# login background
$bmp = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'AntiAliasGridFit'
$sky = New-Object Drawing.Drawing2D.LinearGradientBrush (New-Object Drawing.Rectangle 0, 0, 1920, 1080), ([Drawing.Color]::FromArgb(255, 6, 10, 28)), ([Drawing.Color]::FromArgb(255, 28, 34, 72)), 90
$g.FillRectangle($sky, 0, 0, 1920, 1080)
$rnd = New-Object Random 42
for ($i = 0; $i -lt 420; $i++) {
	$s = [float](0.6 + $rnd.NextDouble() * 1.8)
	$star = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb([int](90 + $rnd.Next(165)), 230, 235, 255))
	$g.FillEllipse($star, [float]$rnd.Next(1920), [float]$rnd.Next(760), $s, $s)
	$star.Dispose()
}
New-Moon $g 1420 300 170
# hills
$hill = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 8, 12, 24))
$pts = @()
for ($x = 0; $x -le 1920; $x += 40) { $pts += New-Object Drawing.PointF $x, ([float](900 + 60 * [Math]::Sin($x / 210.0) + 30 * [Math]::Sin($x / 77.0))) }
$pts += New-Object Drawing.PointF 1920, 1080
$pts += New-Object Drawing.PointF 0, 1080
$g.FillPolygon($hill, [Drawing.PointF[]]$pts)
$font = New-Object Drawing.Font 'Georgia', 96, ([Drawing.FontStyle]::Bold)
$small = New-Object Drawing.Font 'Georgia', 30, ([Drawing.FontStyle]::Italic)
$white = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(235, 240, 242, 255))
$soft = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(200, 190, 200, 235))
$g.DrawString('LunarisOT', $font, $white, 150, 190)
$g.DrawString('Lunaris Client', $small, $soft, 160, 330)
$g.Dispose()
$bmp.Save("$out\background.png", [Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# window icon
$icon = New-Object Drawing.Bitmap 256, 256
$g = [Drawing.Graphics]::FromImage($icon)
$g.SmoothingMode = 'AntiAlias'
$g.Clear([Drawing.Color]::Transparent)
$bg = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 14, 18, 44))
$g.FillEllipse($bg, 4, 4, 248, 248)
New-Moon $g 128 128 82
$g.Dispose()
$icon.Save("$out\clienticon.png", [Drawing.Imaging.ImageFormat]::Png)
$icon.Dispose()
Get-ChildItem $out | Select-Object Name, Length

# Android launcher icons (build-ltc.ps1 -Android puts them into the APK): the same moon on the dark round background
# for older phones (ic_launcher, ic_launcher_round: 48 dp), and the moon alone as the foreground of Android 8+'s
# adaptive icon (108 dp, the moon inside the 66 dp safe circle; the background colour is set in the build)
$android = "$PSScriptRoot\android\res"
foreach ($density in @(@('mdpi', 1.0), @('hdpi', 1.5), @('xhdpi', 2.0), @('xxhdpi', 3.0), @('xxxhdpi', 4.0))) {
	$dir = "$android\mipmap-$($density[0])"
	New-Item -ItemType Directory -Force $dir | Out-Null
	$size = [int](48 * $density[1])
	$bmp = New-Object Drawing.Bitmap $size, $size
	$g = [Drawing.Graphics]::FromImage($bmp)
	$g.SmoothingMode = 'AntiAlias'
	$g.Clear([Drawing.Color]::Transparent)
	$bg = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 14, 18, 44))
	$g.FillEllipse($bg, [float]($size * 0.02), [float]($size * 0.02), [float]($size * 0.96), [float]($size * 0.96))
	New-Moon $g ($size / 2) ($size / 2) ($size * 0.32)
	$g.Dispose()
	$bmp.Save("$dir\ic_launcher.png", [Drawing.Imaging.ImageFormat]::Png)
	$bmp.Save("$dir\ic_launcher_round.png", [Drawing.Imaging.ImageFormat]::Png)
	$bmp.Dispose()
	$size = [int](108 * $density[1])
	$bmp = New-Object Drawing.Bitmap $size, $size
	$g = [Drawing.Graphics]::FromImage($bmp)
	$g.SmoothingMode = 'AntiAlias'
	$g.Clear([Drawing.Color]::Transparent)
	New-Moon $g ($size / 2) ($size / 2) ($size * 0.21)
	$g.Dispose()
	$bmp.Save("$dir\ic_launcher_foreground.png", [Drawing.Imaging.ImageFormat]::Png)
	$bmp.Dispose()
}
Get-ChildItem -Recurse $android -File | Select-Object @{ n = 'File'; e = { $_.FullName.Replace("$PSScriptRoot\", '') } }, Length
