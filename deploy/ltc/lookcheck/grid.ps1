# chat D (2026-10-15, part D2): a window of a picture, zoomed with a coordinate grid, to read where CipSoft puts its
# parts: lines every -Step px (brighter every 50), the window's own coordinates written at the left and top.
#   grid.ps1 -Image <png> -X <window left> -Y <window top> -W <width> -H <height> [-RX 0 -RY 0 -RW w -RH h] [-Zoom 3] -Out <png>
# -RX/-RY/-RW/-RH: only that part of the window (window coordinates).
param([string]$Image, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$RX = 0, [int]$RY = 0, [int]$RW = 0, [int]$RH = 0, [int]$Zoom = 3, [int]$Step = 10, [string]$Out)
Add-Type -AssemblyName System.Drawing
if ($RW -le 0) { $RW = $W - $RX }
if ($RH -le 0) { $RH = $H - $RY }
$src = [System.Drawing.Bitmap]::FromFile($Image)
$part = $src.Clone((New-Object System.Drawing.Rectangle(($X + $RX), ($Y + $RY), $RW, $RH)), $src.PixelFormat)
$m = 30
$bmp = New-Object System.Drawing.Bitmap(($RW * $Zoom + $m), ($RH * $Zoom + $m))
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Black)
$g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
$g.DrawImage($part, $m, $m, $RW * $Zoom, $RH * $Zoom)
$g.PixelOffsetMode = 'Default'
$font = New-Object System.Drawing.Font('Arial', 7)
for ($gx = [Math]::Ceiling($RX / $Step) * $Step; $gx -le $RX + $RW; $gx += $Step) {
	$px = $m + ($gx - $RX) * $Zoom
	$pen = if ($gx % 50 -eq 0) { New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(160, 255, 255, 0)) } else { New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(70, 0, 255, 255)) }
	$g.DrawLine($pen, $px, $m, $px, $m + $RH * $Zoom)
	if ($gx % 50 -eq 0) { $g.DrawString("$gx", $font, [System.Drawing.Brushes]::Yellow, $px - 8, 2) }
}
for ($gy = [Math]::Ceiling($RY / $Step) * $Step; $gy -le $RY + $RH; $gy += $Step) {
	$py = $m + ($gy - $RY) * $Zoom
	$pen = if ($gy % 50 -eq 0) { New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(160, 255, 255, 0)) } else { New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(70, 0, 255, 255)) }
	$g.DrawLine($pen, $m, $py, $m + $RW * $Zoom, $py)
	if ($gy % 50 -eq 0) { $g.DrawString("$gy", $font, [System.Drawing.Brushes]::Yellow, 0, $py - 6) }
}
$bmp.Save($Out)
$src.Dispose()
"saved $Out"
