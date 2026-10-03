# The Lunaris Client Helper window's art (Helper 2, D43/D46), drawn here, nothing downloaded: the same navy, silver and
# gold as the login screen (make-login-art.ps1). 9-slice pieces keep a flat middle (OTClient repeats the middle and
# the sides to fill a bigger widget, so a gradient there shows as bands).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\make-helper-art.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$lunaris = "$PSScriptRoot\client\data\images\lunaris"
New-Item -ItemType Directory -Force $lunaris | Out-Null

function Color([int]$a, [int]$r, [int]$g, [int]$b) { [Drawing.Color]::FromArgb($a, $r, $g, $b) }
function Rounded([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
	$p = New-Object Drawing.Drawing2D.GraphicsPath
	$p.AddArc([float]$x, [float]$y, [float](2 * $r), [float](2 * $r), 180, 90)
	$p.AddArc([float]($x + $w - 2 * $r), [float]$y, [float](2 * $r), [float](2 * $r), 270, 90)
	$p.AddArc([float]($x + $w - 2 * $r), [float]($y + $h - 2 * $r), [float](2 * $r), [float](2 * $r), 0, 90)
	$p.AddArc([float]$x, [float]($y + $h - 2 * $r), [float](2 * $r), [float](2 * $r), 90, 90)
	$p.CloseFigure()
	return $p
}
function New-Canvas([int]$w, [int]$h) {
	$b = New-Object Drawing.Bitmap $w, $h
	$gg = [Drawing.Graphics]::FromImage($b)
	$gg.SmoothingMode = 'AntiAlias'
	$gg.Clear([Drawing.Color]::Transparent)
	return @($b, $gg)
}
function Save-Canvas($canvas, [string]$name) {
	$canvas[1].Dispose()
	$canvas[0].Save("$lunaris\$name.png", [Drawing.Imaging.ImageFormat]::Png)
	$canvas[0].Dispose()
}
function Fill-Path($g, $path, $color) {
	$brush = New-Object Drawing.SolidBrush $color
	$g.FillPath($brush, $path)
	$brush.Dispose()
}
function Draw-Path($g, $path, $color, [double]$width) {
	$pen = New-Object Drawing.Pen $color, ([float]$width)
	$g.DrawPath($pen, $path)
	$pen.Dispose()
}

# a window's panel (64x64, border 12): the login panel's navy and silver edge, nearly opaque so a window full of
# controls reads well over the game (the login panel is more see-through)
$c = New-Canvas 64 64
$p = Rounded 0.5 0.5 63 63 9
Fill-Path $c[1] $p (Color 250 13 18 42)
Draw-Path $c[1] $p (Color 210 150 160 200) 1.2
$p.Dispose()
$hl = New-Object Drawing.Pen (Color 60 220 228 255), 1
$c[1].DrawLine($hl, 9, 2, 55, 2)
$hl.Dispose()
Save-Canvas $c 'window'

# an item or spell frame (36x36, border 5): a dark well with the silver edge
$c = New-Canvas 36 36
$p = Rounded 0.5 0.5 35 35 4
Fill-Path $c[1] $p (Color 255 8 11 28)
Draw-Path $c[1] $p (Color 200 120 132 180) 1
$p.Dispose()
Save-Canvas $c 'slot'

# a choice box (96x26, border 5, right 22): navy field, silver edge, a light arrow in its own part on the right
foreach ($state in @(@('combo', 120, 132, 180, 20, 26, 56), @('combo_hover', 160, 170, 215, 28, 36, 74))) {
	$c = New-Canvas 96 26
	$p = Rounded 0.5 0.5 95 25 4
	Fill-Path $c[1] $p (Color 255 $state[4] $state[5] $state[6])
	Draw-Path $c[1] $p (Color 255 $state[1] $state[2] $state[3]) 1
	$p.Dispose()
	$pen = New-Object Drawing.Pen (Color 150 $state[1] $state[2] $state[3]), 1
	$c[1].DrawLine($pen, 74.5, 4, 74.5, 22)
	$pen.Dispose()
	$arrow = New-Object Drawing.SolidBrush (Color 255 223 228 246)
	$c[1].FillPolygon($arrow, [Drawing.PointF[]]@((New-Object Drawing.PointF 80, 10.5), (New-Object Drawing.PointF 90, 10.5), (New-Object Drawing.PointF 85, 16.5)))
	$arrow.Dispose()
	Save-Canvas $c $state[0]
}

# a text field (64x26, border 5): the choice box's field without the arrow
foreach ($state in @(@('field', 120, 132, 180), @('field_focus', 200, 206, 235))) {
	$c = New-Canvas 64 26
	$p = Rounded 0.5 0.5 63 25 4
	Fill-Path $c[1] $p (Color 255 14 19 44)
	Draw-Path $c[1] $p (Color 255 $state[1] $state[2] $state[3]) 1
	$p.Dispose()
	Save-Canvas $c $state[0]
}

# the window's close button (18x18): a navy disc with a silver edge and a light cross
foreach ($state in @(@('close', 120, 132, 180, 22, 28, 60), @('close_hover', 200, 206, 235, 60, 32, 44))) {
	$c = New-Canvas 18 18
	$p = New-Object Drawing.Drawing2D.GraphicsPath
	$p.AddEllipse(0.5, 0.5, 17, 17)
	Fill-Path $c[1] $p (Color 255 $state[4] $state[5] $state[6])
	Draw-Path $c[1] $p (Color 255 $state[1] $state[2] $state[3]) 1
	$p.Dispose()
	$pen = New-Object Drawing.Pen (Color 255 223 228 246), 1.8
	$pen.StartCap = 'Round'; $pen.EndCap = 'Round'
	$c[1].DrawLine($pen, 6, 6, 12, 12)
	$c[1].DrawLine($pen, 12, 6, 6, 12)
	$pen.Dispose()
	Save-Canvas $c $state[0]
}

# small chevrons for the order buttons (12x8)
foreach ($dir in @('up', 'down')) {
	$c = New-Canvas 12 8
	$pen = New-Object Drawing.Pen (Color 255 223 228 246), 2
	$pen.StartCap = 'Round'; $pen.EndCap = 'Round'; $pen.LineJoin = 'Round'
	if ($dir -eq 'up') { $pts = [Drawing.PointF[]]@((New-Object Drawing.PointF 2, 6), (New-Object Drawing.PointF 6, 2), (New-Object Drawing.PointF 10, 6)) }
	else { $pts = [Drawing.PointF[]]@((New-Object Drawing.PointF 2, 2), (New-Object Drawing.PointF 6, 6), (New-Object Drawing.PointF 10, 2)) }
	$c[1].DrawLines($pen, $pts)
	$pen.Dispose()
	Save-Canvas $c "arrow_$dir"
}

# the Helper's top-bar icon (20x20) in three states: on (a gold crescent), paused (two bars over a dimmed crescent),
# waiting (grey: away from the keyboard or in an arena; the on-screen status says which)
function Crescent($g, $color) {
	$moon = New-Object Drawing.Drawing2D.GraphicsPath
	$moon.AddEllipse(2, 2, 16, 16)
	$bite = New-Object Drawing.Drawing2D.GraphicsPath
	$bite.AddEllipse(7, 0, 14, 14)
	$region = New-Object Drawing.Region $moon
	$region.Exclude($bite)
	$brush = New-Object Drawing.SolidBrush $color
	$g.FillRegion($brush, $region)
	$brush.Dispose(); $region.Dispose(); $moon.Dispose(); $bite.Dispose()
}
$c = New-Canvas 20 20
Crescent $c[1] (Color 255 242 210 122)
$star = New-Object Drawing.SolidBrush (Color 255 255 244 214)
$c[1].FillEllipse($star, 13, 12, 3.5, 3.5)
$star.Dispose()
Save-Canvas $c 'helper_on'
$c = New-Canvas 20 20
Crescent $c[1] (Color 110 242 210 122)
$bars = New-Object Drawing.SolidBrush (Color 255 245 150 90)
$c[1].FillRectangle($bars, 7, 5, 2.6, 10)
$c[1].FillRectangle($bars, 11.5, 5, 2.6, 10)
$bars.Dispose()
Save-Canvas $c 'helper_paused'
$c = New-Canvas 20 20
Crescent $c[1] (Color 255 140 148 176)
Save-Canvas $c 'helper_waiting'

# a copy button (20x40: up, then pressed below it) for the Inspect window's "Copy information" (it used a picture of
# OTClient's proprietary wheel art, which the build leaves out): two pages on our navy button
$c = New-Canvas 20 40
foreach ($state in @(@(0, 20, 26, 56, 120, 132, 180, 0), @(20, 12, 16, 38, 160, 170, 215, 1))) {
	$y = $state[0]
	$p = Rounded 0.5 ($y + 0.5) 19 19 3
	Fill-Path $c[1] $p (Color 255 $state[1] $state[2] $state[3])
	Draw-Path $c[1] $p (Color 255 $state[4] $state[5] $state[6]) 1
	$p.Dispose()
	# (crisp 1 px page edges on whole pixels: anti-aliased curves blur at this size)
	$c[1].SmoothingMode = 'None'
	$o = $y + $state[7]
	$pen = New-Object Drawing.Pen (Color 255 160 170 205), 1
	$c[1].DrawRectangle($pen, 5, $o + 4, 7, 8)
	$pen.Dispose()
	$fill = New-Object Drawing.SolidBrush (Color 255 $state[1] $state[2] $state[3])
	$c[1].FillRectangle($fill, 8, $o + 7, 7, 8)
	$fill.Dispose()
	$pen = New-Object Drawing.Pen (Color 255 230 234 248), 1
	$c[1].DrawRectangle($pen, 8, $o + 7, 7, 8)
	$pen.Dispose()
	$c[1].SmoothingMode = 'AntiAlias'
}
Save-Canvas $c 'copy_button'

Get-ChildItem $lunaris -Filter *.png | Where-Object { $_.Name -match '^(window|slot|combo|field|close|arrow_|helper_|copy_)' } | Select-Object Name, Length | Format-Table -AutoSize | Out-String
