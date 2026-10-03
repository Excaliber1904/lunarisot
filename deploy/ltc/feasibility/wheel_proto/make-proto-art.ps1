# Test art for the wheel prototype (test only, never shipped): an arrow with a cross-hair to see which way OTClient's
# widget rotation turns and where its pivot is, and two ring sectors (canonical, pointing up) to assemble rings by
# rotation. Writes the PNGs and proto_geometry.lua next to this script.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\wheel_proto\make-proto-art.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dir = $PSScriptRoot

function Save([Drawing.Bitmap]$b, [string]$name) { $b.Save("$dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $b.Dispose() }

# the arrow: a cross-hair through the bitmap's centre, an arrow from the centre straight up, a green dot on the up side
# and a yellow one on the right side (odd size: the centre is a pixel; even size: between pixels)
foreach ($n in 101, 100) {
	$b = New-Object Drawing.Bitmap $n, $n
	$g = [Drawing.Graphics]::FromImage($b)
	$g.Clear([Drawing.Color]::FromArgb(70, 30, 40, 90))
	$c = $n / 2.0
	$white = New-Object Drawing.Pen ([Drawing.Color]::White), 1
	$g.DrawLine($white, [float]0, [float]$c, [float]$n, [float]$c)
	$g.DrawLine($white, [float]$c, [float]0, [float]$c, [float]$n)
	$red = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(255, 255, 60, 60)), 3
	$g.DrawLine($red, [float]$c, [float]$c, [float]$c, [float]6)
	$g.FillPolygon((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 255, 60, 60))), [Drawing.PointF[]]@((New-Object Drawing.PointF ($c - 8), 14), (New-Object Drawing.PointF ($c + 8), 14), (New-Object Drawing.PointF $c, 2)))
	$g.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::Lime)), [float]($c - 4), [float]20, 8, 8)
	$g.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::Yellow)), [float]($n - 22), [float]($c - 4), 8, 8)
	$g.Dispose()
	Save $b "arrow_$n"
}

# a plain white square (tinted by image-color in the timing check)
$b = New-Object Drawing.Bitmap 8, 8
$g = [Drawing.Graphics]::FromImage($b)
$g.Clear([Drawing.Color]::White)
$g.Dispose()
Save $b 'white'

# canonical ring sectors (pointing up, centred on the vertical axis) of a wheel of radius R
$R = 180.0
$lua = New-Object Text.StringBuilder
[void]$lua.AppendLine('-- written by make-proto-art.ps1')
[void]$lua.AppendLine('ProtoGeometry = {')
foreach ($s in @(@{ name = 'sec_r0'; inner = 0.18; outer = 0.34; span = 90 }, @{ name = 'sec_r2'; inner = 0.50; outer = 0.66; span = 30 }, @{ name = 'sec_r4'; inner = 0.83; outer = 1.0; span = 90 })) {
	$big = [int](2 * $R + 8)
	$C = $big / 2.0
	$tmp = New-Object Drawing.Bitmap $big, $big
	$g = [Drawing.Graphics]::FromImage($tmp)
	$g.SmoothingMode = 'AntiAlias'
	$g.Clear([Drawing.Color]::Transparent)
	$ri = $s.inner * $R; $ro = $s.outer * $R
	$p = New-Object Drawing.Drawing2D.GraphicsPath
	# GDI+ angles: 0 = east, clockwise; north = -90
	$a0 = -90 - $s.span / 2.0
	$p.AddArc([float]($C - $ro), [float]($C - $ro), [float](2 * $ro), [float](2 * $ro), [float]$a0, [float]$s.span)
	$p.AddArc([float]($C - $ri), [float]($C - $ri), [float](2 * $ri), [float](2 * $ri), [float]($a0 + $s.span), [float](-$s.span))
	$p.CloseFigure()
	$g.FillPath((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 235, 235, 235))), $p)
	$g.DrawPath((New-Object Drawing.Pen ([Drawing.Color]::FromArgb(255, 40, 40, 60)), 1.5), $p)
	$g.Dispose()
	# the tight box, made symmetric about the wheel's vertical axis and odd in both sizes
	$minX = $big; $maxX = -1; $minY = $big; $maxY = -1
	for ($y = 0; $y -lt $big; $y++) { for ($x = 0; $x -lt $big; $x++) { if ($tmp.GetPixel($x, $y).A -gt 0) { if ($x -lt $minX) { $minX = $x }; if ($x -gt $maxX) { $maxX = $x }; if ($y -lt $minY) { $minY = $y }; if ($y -gt $maxY) { $maxY = $y } } } }
	$half = [Math]::Max($C - $minX, $maxX + 1 - $C)
	$w = [int][Math]::Ceiling(2 * $half); if ($w % 2 -eq 0) { $w++ }
	$h = $maxY - $minY + 1; if ($h % 2 -eq 0) { $h++ }
	$left = [int][Math]::Floor($C - $w / 2.0)
	$crop = New-Object Drawing.Bitmap $w, $h
	$g = [Drawing.Graphics]::FromImage($crop)
	$g.DrawImage($tmp, (New-Object Drawing.Rectangle 0, 0, $w, $h), (New-Object Drawing.Rectangle $left, $minY, $w, $h), [Drawing.GraphicsUnit]::Pixel)
	$g.Dispose()
	$tmp.Dispose()
	Save $crop $s.name
	# the box centre's distance above the wheel centre (continuous coordinates)
	$d = $C - ($minY + $h / 2.0)
	[void]$lua.AppendLine(("  {0} = {{ w = {1}, h = {2}, d = {3:0.###}, span = {4} }}," -f $s.name, $w, $h, $d, $s.span))
}
[void]$lua.AppendLine("  R = $R,")
[void]$lua.AppendLine('}')
[IO.File]::WriteAllText("$dir\proto_geometry.lua", $lua.ToString(), (New-Object Text.UTF8Encoding $false))
Get-Content "$dir\proto_geometry.lua"
