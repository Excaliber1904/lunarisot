# The Lunaris Client's login screen art (owner 2026-10-02: "make readability better and more pleasing ... ours looks a
# bit bland"), drawn here, nothing downloaded: a moonlit night landscape for the background (no text in it), the
# LunarisOT logo (the website's moon and Uncial Antiqua, SIL Open Font License, website/templates/tibiacom), and the
# login window's panel and gold button pieces. Our own drawing; same colours as the website's theme A (D41, D-W1).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\make-login-art.ps1 [-OldBackgroundAndLogo]
# Since D52 (2026-10-03) the background is the login painting (tools/moonart/login_finish.php) and the logo the
# website's wordmark (tools/moonart/wordmark.html): a plain run redraws only the window pieces, and writes this
# script's 2026-10-02 background and logo only with -OldBackgroundAndLogo.
param([switch]$OldBackgroundAndLogo)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$images = "$PSScriptRoot\client\data\images"
$lunaris = "$images\lunaris"
New-Item -ItemType Directory -Force $lunaris | Out-Null

function Color([int]$a, [int]$r, [int]$g, [int]$b) { [Drawing.Color]::FromArgb($a, $r, $g, $b) }
# a top-to-bottom gradient between two points (a 90-degree gradient on a wide rectangle wraps near its left edge in GDI+)
function Vertical([double]$y1, [double]$y2, $c1, $c2) {
	New-Object Drawing.Drawing2D.LinearGradientBrush (New-Object Drawing.PointF 0, ([float]($y1 - 1))), (New-Object Drawing.PointF 0, ([float]($y2 + 1))), $c1, $c2
}
function Fill-Ellipse($g, $color, [double]$x, [double]$y, [double]$w, [double]$h) {
	$brush = New-Object Drawing.SolidBrush $color
	$g.FillEllipse($brush, [float]$x, [float]$y, [float]$w, [float]$h)
	$brush.Dispose()
}
# a soft round glow: one radial gradient (no rings), full colour at the centre fading out to the edge
function Glow($g, [double]$cx, [double]$cy, [double]$r, [double]$spread, [int]$alpha, [int]$cr, [int]$cg, [int]$cb, [double]$sy = 1.0) {
	$outer = $r + $spread
	$path = New-Object Drawing.Drawing2D.GraphicsPath
	$path.AddEllipse([float]($cx - $outer), [float]($cy - $outer * $sy), [float](2 * $outer), [float](2 * $outer * $sy))
	$brush = New-Object Drawing.Drawing2D.PathGradientBrush $path
	$brush.CenterPoint = New-Object Drawing.PointF ([float]$cx), ([float]$cy)
	$brush.CenterColor = Color ([Math]::Min(255, $alpha)) $cr $cg $cb
	$brush.SurroundColors = @((Color 0 $cr $cg $cb))
	$blend = New-Object Drawing.Drawing2D.Blend 6
	$blend.Positions = @(0.0, 0.25, 0.5, 0.75, 0.9, 1.0)
	$blend.Factors = @(0.0, 0.05, 0.18, 0.45, 0.8, 1.0)
	$brush.Blend = $blend
	$g.FillPath($brush, $path)
	$brush.Dispose(); $path.Dispose()
}
# a hill/mountain line from layered sines (deterministic)
function Ridge([double]$base, [double]$amp, [double[]]$freqs, [double]$phase) {
	$pts = New-Object System.Collections.Generic.List[Drawing.PointF]
	for ($x = -20; $x -le 1940; $x += 8) {
		$y = $base
		$k = 1.0
		foreach ($f in $freqs) { $y += $amp * $k * [Math]::Sin($x / $f + $phase * $k); $k *= 0.55 }
		$pts.Add((New-Object Drawing.PointF ([float]$x), ([float]$y)))
	}
	$pts.Add((New-Object Drawing.PointF 1940, 1100)); $pts.Add((New-Object Drawing.PointF -20, 1100))
	return $pts.ToArray()
}

# ---------------------------------------------------------------------------------------------- background 1920x1080
$W, $H = 1920, 1080
$bmp = New-Object Drawing.Bitmap $W, $H
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
# sky: deep night at the top, a little violet light at the horizon
$sky = Vertical 0 $H (Color 255 4 7 20) (Color 255 38 40 84)
$blend = New-Object Drawing.Drawing2D.ColorBlend 4
$blend.Colors = @((Color 255 4 7 20), (Color 255 9 14 38), (Color 255 22 28 66), (Color 255 46 44 92))
$blend.Positions = @(0.0, 0.38, 0.68, 1.0)
$sky.InterpolationColors = $blend
$g.FillRectangle($sky, 0, 0, $W, $H)
$sky.Dispose()
$rnd = New-Object Random 2026
# a faint band of the galaxy across the sky
for ($i = 0; $i -lt 1400; $i++) {
	$t = $rnd.NextDouble()
	$x = -100 + $t * 2200
	$y = 620 - $t * 520 + ($rnd.NextDouble() - 0.5) * 220 * (0.4 + $rnd.NextDouble())
	$s = 0.4 + $rnd.NextDouble() * 1.1
	Fill-Ellipse $g (Color ([int](30 + $rnd.Next(80))) 210 215 255) $x $y $s $s
}
for ($i = 0; $i -lt 9; $i++) {
	$t = $i / 8.0
	Glow $g (-100 + $t * 2200) (620 - $t * 520) 0 300 16 120 125 215 0.45
}
# stars
for ($i = 0; $i -lt 900; $i++) {
	$x = $rnd.Next($W); $y = $rnd.Next(820)
	$s = 0.5 + [Math]::Pow($rnd.NextDouble(), 3) * 2.4
	$a = [int](80 + $rnd.Next(175) * (1 - $y / 1100.0))
	Fill-Ellipse $g (Color $a 232 236 255) $x $y $s $s
}
# a few bright stars with a soft glint
for ($i = 0; $i -lt 22; $i++) {
	$x = $rnd.Next($W); $y = $rnd.Next(620)
	Glow $g $x $y 1.5 9 120 200 215 255
	Fill-Ellipse $g (Color 255 245 248 255) ($x - 1.3) ($y - 1.3) 2.6 2.6
	$pen = New-Object Drawing.Pen (Color 90 220 230 255), 1
	$g.DrawLine($pen, [float]($x - 7), [float]$y, [float]($x + 7), [float]$y)
	$g.DrawLine($pen, [float]$x, [float]($y - 7), [float]$x, [float]($y + 7))
	$pen.Dispose()
}
# the moon (upper right) with a wide halo
$mx, $my, $mr = 1460, 250, 132
Glow $g $mx $my 0 ($mr + 430) 60 150 165 230
Glow $g $mx $my 0 ($mr + 120) 150 220 228 255
$rect = New-Object Drawing.RectangleF ($mx - $mr), ($my - $mr), (2 * $mr), (2 * $mr)
$path = New-Object Drawing.Drawing2D.GraphicsPath
$path.AddEllipse($rect)
$moonBrush = New-Object Drawing.Drawing2D.PathGradientBrush $path
$moonBrush.CenterPoint = New-Object Drawing.PointF ($mx - 40), ($my - 45)
$moonBrush.CenterColor = Color 255 255 252 240
$moonBrush.SurroundColors = @((Color 255 196 204 226))
$g.FillPath($moonBrush, $path)
$moonBrush.Dispose(); $path.Dispose()
$mrnd = New-Object Random 11
for ($i = 0; $i -lt 14; $i++) {
	$cr = $mr * (0.04 + $mrnd.NextDouble() * 0.13)
	$ang = $mrnd.NextDouble() * 2 * [Math]::PI
	$dist = $mrnd.NextDouble() * ($mr - $cr) * 0.9
	$x = $mx + [Math]::Cos($ang) * $dist; $y = $my + [Math]::Sin($ang) * $dist
	Fill-Ellipse $g (Color 34 110 116 140) ($x - $cr) ($y - $cr) (2 * $cr) (2 * $cr)
	Fill-Ellipse $g (Color 22 255 255 255) ($x - $cr * 0.8) ($y - $cr * 0.9) (1.6 * $cr) (1.5 * $cr)
}
# far mountains, lit by the moon
$far = New-Object Drawing.SolidBrush (Color 255 30 36 78)
$g.FillPolygon($far, (Ridge 760 70 @(260, 97, 41) 0.7))
$far.Dispose()
# a mist band in the valley (one vertical gradient: clear, misty, clear)
$mistRect = New-Object Drawing.Rectangle 0, 730, $W, 200
$mist = Vertical 730 930 (Color 0 170 180 230) (Color 0 170 180 230)
$mistBlend = New-Object Drawing.Drawing2D.ColorBlend 3
$mistBlend.Colors = @((Color 0 170 180 230), (Color 34 170 180 230), (Color 0 170 180 230))
$mistBlend.Positions = @(0.0, 0.55, 1.0)
$mist.InterpolationColors = $mistBlend
$g.FillRectangle($mist, $mistRect)
$mist.Dispose()
# middle hills with the castle on the left hill
$midPts = Ridge 860 55 @(330, 120, 53) 2.1
$mid = New-Object Drawing.SolidBrush (Color 255 17 21 48)
$g.FillPolygon($mid, $midPts)
# the castle: towers, walls, a keep; a few warm windows
$castle = New-Object Drawing.SolidBrush (Color 255 17 21 48)
$cx0 = 300; $cy0 = 790
$parts = @(@(0, 40, 260, 70), @(20, -10, 46, 120), @(100, -40, 60, 150), @(190, 0, 44, 110), @(60, 10, 30, 90), @(150, 20, 30, 80))
foreach ($p in $parts) { $g.FillRectangle($castle, [float]($cx0 + $p[0]), [float]($cy0 + $p[1]), [float]$p[2], [float]$p[3]) }
# tower roofs
foreach ($roof in @(@(20, -10, 46), @(100, -40, 60), @(190, 0, 44))) {
	# ($roofWidth, not $w: PowerShell names ignore case, and $W is the picture's width)
	$x = $cx0 + $roof[0]; $y = $cy0 + $roof[1]; $roofWidth = $roof[2]
	$g.FillPolygon($castle, [Drawing.PointF[]]@((New-Object Drawing.PointF ([float]($x - 4)), ([float]$y)), (New-Object Drawing.PointF ([float]($x + $roofWidth / 2)), ([float]($y - $roofWidth * 0.9))), (New-Object Drawing.PointF ([float]($x + $roofWidth + 4)), ([float]$y))))
}
# battlements
for ($bx = 0; $bx -lt 260; $bx += 14) { $g.FillRectangle($castle, [float]($cx0 + $bx), [float]($cy0 + 32), 8, 9) }
$castle.Dispose()
foreach ($wnd in @(@(38, 20), @(122, -8), @(130, 30), @(205, 30), @(70, 40), @(160, 46), @(110, 70))) {
	Glow $g ($cx0 + $wnd[0] + 3) ($cy0 + $wnd[1] + 4) 0 14 120 255 190 90
	$brush = New-Object Drawing.SolidBrush (Color 255 255 206 120)
	$g.FillRectangle($brush, [float]($cx0 + $wnd[0]), [float]($cy0 + $wnd[1]), 5, 8)
	$brush.Dispose()
}
$mid.Dispose()
# near hills, nearly black
$near = New-Object Drawing.SolidBrush (Color 255 7 9 20)
$g.FillPolygon($near, (Ridge 950 45 @(410, 150, 61) 4.3))
$near.Dispose()
# fine noise against banding in the dark gradients
$noise = New-Object Random 9
for ($i = 0; $i -lt 60000; $i++) {
	$v = $noise.Next(2)
	Fill-Ellipse $g (Color 7 ($v * 255) ($v * 255) ($v * 255)) $noise.Next($W) $noise.Next($H) 1.2 1.2
}
# a gentle vignette (darker edges keep the eye on the middle): four edge fades drawn line by line (a GDI+ gradient
# brush wraps at its first pixels, which left a lighter seam down the left edge)
foreach ($side in @(@('left', 260), @('right', 260), @('top', 160), @('bottom', 200))) {
	$size = $side[1]
	for ($d = 0; $d -lt $size; $d++) {
		$a = [int](110 * [Math]::Pow(1 - $d / $size, 2))
		if ($a -le 0) { continue }
		$pen = New-Object Drawing.Pen (Color $a 0 0 8), 1
		switch ($side[0]) {
			'left' { $g.DrawLine($pen, [float]($d + 0.5), 0, [float]($d + 0.5), $H) }
			'right' { $g.DrawLine($pen, [float]($W - $d - 0.5), 0, [float]($W - $d - 0.5), $H) }
			'top' { $g.DrawLine($pen, 0, [float]($d + 0.5), $W, [float]($d + 0.5)) }
			'bottom' { $g.DrawLine($pen, 0, [float]($H - $d - 0.5), $W, [float]($H - $d - 0.5)) }
		}
		$pen.Dispose()
	}
}
$g.Dispose()
if ($OldBackgroundAndLogo) { $bmp.Save("$images\background.png", [Drawing.Imaging.ImageFormat]::Png) }
$bmp.Dispose()

# ---------------------------------------------------------------------------------------------- logo
$fonts = New-Object Drawing.Text.PrivateFontCollection
$fonts.AddFontFile("$R\website\templates\tibiacom\uncial-antiqua.ttf")
$family = $fonts.Families[0]
$LW, $LH = 760, 210
$bmp = New-Object Drawing.Bitmap $LW, $LH
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.TextRenderingHint = 'AntiAlias'
$g.Clear([Drawing.Color]::Transparent)
$text = New-Object Drawing.Drawing2D.GraphicsPath
$fmt = New-Object Drawing.StringFormat
$fmt.Alignment = 'Center'
$text.AddString('LunarisOT', $family, 0, 118, (New-Object Drawing.RectangleF 0, 26, $LW, 170), $fmt)
# a soft blue glow, then a thin dark edge, then the silver letters
for ($i = 14; $i -ge 1; $i--) {
	$pen = New-Object Drawing.Pen (Color ([int](7 + (14 - $i) * 1.4)) 120 150 255), ([float]($i * 2.2))
	$pen.LineJoin = 'Round'
	$g.DrawPath($pen, $text)
	$pen.Dispose()
}
$edge = New-Object Drawing.Pen (Color 230 10 14 34), 5
$edge.LineJoin = 'Round'
$g.DrawPath($edge, $text)
$edge.Dispose()
$fill = Vertical 40 180 (Color 255 255 255 255) (Color 255 176 188 222)
$g.FillPath($fill, $text)
$fill.Dispose(); $text.Dispose()
$g.Dispose()
if ($OldBackgroundAndLogo) { $bmp.Save("$lunaris\logo.png", [Drawing.Imaging.ImageFormat]::Png) }
$bmp.Dispose()

# ---------------------------------------------------------------------------------------------- 9-slice pieces
function Rounded([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
	$p = New-Object Drawing.Drawing2D.GraphicsPath
	$p.AddArc([float]$x, [float]$y, [float](2 * $r), [float](2 * $r), 180, 90)
	$p.AddArc([float]($x + $w - 2 * $r), [float]$y, [float](2 * $r), [float](2 * $r), 270, 90)
	$p.AddArc([float]($x + $w - 2 * $r), [float]($y + $h - 2 * $r), [float](2 * $r), [float](2 * $r), 0, 90)
	$p.AddArc([float]$x, [float]($y + $h - 2 * $r), [float](2 * $r), [float](2 * $r), 90, 90)
	$p.CloseFigure()
	return $p
}
# the window panel: deep navy, a little see-through, a silver edge and a faint highlight under the top edge. One colour
# inside: OTClient repeats the middle and the sides of the picture to fill a bigger panel, so a gradient showed as bands
$bmp = New-Object Drawing.Bitmap 64, 64
$g = [Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.Clear([Drawing.Color]::Transparent)
$p = Rounded 0.5 0.5 63 63 9
$bg = New-Object Drawing.SolidBrush (Color 236 13 18 42)
$g.FillPath($bg, $p); $bg.Dispose()
$pen = New-Object Drawing.Pen (Color 210 150 160 200), 1.2
$g.DrawPath($pen, $p); $pen.Dispose(); $p.Dispose()
$hl = New-Object Drawing.Pen (Color 60 220 228 255), 1
$g.DrawLine($hl, 9, 2, 55, 2); $hl.Dispose()
$g.Dispose()
$bmp.Save("$lunaris\panel.png", [Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# the gold button in four states (normal, hover, pressed, disabled), the website's gold
function Button([string]$file, $top, $bottom, $border) {
	$b = New-Object Drawing.Bitmap 48, 26
	$gg = [Drawing.Graphics]::FromImage($b)
	$gg.SmoothingMode = 'AntiAlias'
	$gg.Clear([Drawing.Color]::Transparent)
	$pp = Rounded 0.5 0.5 47 25 5
	$br = Vertical 0 26 $top $bottom
	$gg.FillPath($br, $pp); $br.Dispose()
	$pn = New-Object Drawing.Pen $border, 1
	$gg.DrawPath($pn, $pp); $pn.Dispose(); $pp.Dispose()
	$shine = New-Object Drawing.Pen (Color 110 255 245 210), 1
	$gg.DrawLine($shine, 5, 2, 43, 2); $shine.Dispose()
	$gg.Dispose()
	$b.Save("$lunaris\$file.png", [Drawing.Imaging.ImageFormat]::Png)
	$b.Dispose()
}
Button 'button_gold' (Color 255 238 205 120) (Color 255 190 142 52) (Color 255 104 74 18)
Button 'button_gold_hover' (Color 255 250 222 145) (Color 255 210 162 66) (Color 255 120 86 22)
Button 'button_gold_pressed' (Color 255 182 136 48) (Color 255 222 186 104) (Color 255 96 68 16)
Button 'button_gold_disabled' (Color 255 120 112 96) (Color 255 92 86 74) (Color 255 60 56 50)
# the quiet second button (Create New Account): navy with the silver edge
Button 'button_dark' (Color 255 36 44 88) (Color 255 22 28 60) (Color 255 120 132 180)
Button 'button_dark_hover' (Color 255 48 58 112) (Color 255 30 38 78) (Color 255 160 170 215)
Button 'button_dark_pressed' (Color 255 20 26 56) (Color 255 36 44 88) (Color 255 120 132 180)
Get-ChildItem $lunaris, "$images\background.png" | Select-Object Name, Length | Format-Table -AutoSize | Out-String
