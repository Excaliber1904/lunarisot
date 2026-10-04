# Makes our moon icon (deploy/ltc/installer/lunarisot.ico; not in git: made from the client's own clienticon.png) for the
# Setup (make-installer.ps1) and our exe's resources (deploy/ltc/build-otc.ps1, c5-exe-resources.diff): one .ico with every
# size Windows asks for (PNG inside each, as Windows allows).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\installer\make-icon.ps1 [-Out <file>]
param([string]$Out = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$ico = if ($Out) { $Out } else { "$PSScriptRoot\lunarisot.ico" }
Add-Type -AssemblyName System.Drawing
$src = [Drawing.Image]::FromFile("$R\deploy\ltc\client\data\images\clienticon.png")
$entries = New-Object Collections.Generic.List[object]
foreach ($size in 16, 20, 24, 32, 40, 48, 64, 128, 256) {
	$bmp = New-Object Drawing.Bitmap $size, $size
	$g = [Drawing.Graphics]::FromImage($bmp)
	$g.InterpolationMode = 'HighQualityBicubic'
	$g.PixelOffsetMode = 'HighQuality'
	$g.CompositingQuality = 'HighQuality'
	$g.DrawImage($src, 0, 0, $size, $size)
	$g.Dispose()
	$png = New-Object IO.MemoryStream
	$bmp.Save($png, [Drawing.Imaging.ImageFormat]::Png)
	$bmp.Dispose()
	$entries.Add(@{ Size = $size; Data = $png.ToArray() })
}
$src.Dispose()
$file = New-Object IO.MemoryStream
$w = New-Object IO.BinaryWriter($file)
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$entries.Count)
$offset = 6 + 16 * $entries.Count
foreach ($e in $entries) {
	$side = if ($e.Size -ge 256) { 0 } else { $e.Size }
	$w.Write([byte]$side); $w.Write([byte]$side); $w.Write([byte]0); $w.Write([byte]0)
	$w.Write([uint16]1); $w.Write([uint16]32); $w.Write([uint32]$e.Data.Length); $w.Write([uint32]$offset)
	$offset += $e.Data.Length
}
foreach ($e in $entries) { $w.Write([byte[]]$e.Data) }
$w.Flush()
[IO.File]::WriteAllBytes($ico, $file.ToArray())
"made $ico ($($entries.Count) sizes)"
