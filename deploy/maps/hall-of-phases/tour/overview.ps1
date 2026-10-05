# An overview picture of one floor of the Hall of Phases from Canary's Map Editor (C2 map chat, 2026-10-05): the
# editor's own Take Screenshot at 1x, centred on a grid of squares 40 apart (east) and 20 apart (south); the middle
# 1280 x 640 pixels of each (40 x 20 squares, the same place in every shot) are laid side by side, then halved.
#   . tools\rme-bridge\rme-bridge.ps1; . deploy\maps\hall-of-phases\tour\overview.ps1
#   Save-HopOverview -X1 33001 -Y1 33032 -Columns 3 -Rows 4 -Z 11 -Out <png>
function Save-HopOverview([int]$X1, [int]$Y1, [int]$Columns, [int]$Rows, [int]$Z, [string]$Out, [int]$Half = 2) {
	Add-Type -AssemblyName System.Drawing
	$tmp = Join-Path ([IO.Path]::GetTempPath()) 'hop-overview'
	New-Item -ItemType Directory -Force $tmp | Out-Null
	$big = New-Object Drawing.Bitmap ($Columns * 1280), ($Rows * 640)
	$g = [Drawing.Graphics]::FromImage($big)
	for ($r = 0; $r -lt $Rows; $r++) {
		for ($c = 0; $c -lt $Columns; $c++) {
			$cx = $X1 + 20 + 40 * $c
			$cy = $Y1 + 10 + 20 * $r
			$file = Join-Path $tmp "shot_$c`_$r.png"
			Save-RmeView -At $cx, $cy, $Z -File $file | Out-Null
			$img = [Drawing.Image]::FromFile($file)
			$sx = [int]($img.Width / 2) - 640
			$sy = [int]($img.Height / 2) - 320
			$g.DrawImage($img, (New-Object Drawing.Rectangle ($c * 1280), ($r * 640), 1280, 640), (New-Object Drawing.Rectangle $sx, $sy, 1280, 640), [Drawing.GraphicsUnit]::Pixel)
			$img.Dispose()
		}
	}
	$g.Dispose()
	$w = [int]($big.Width / $Half); $h = [int]($big.Height / $Half)
	$small = New-Object Drawing.Bitmap $w, $h
	$g2 = [Drawing.Graphics]::FromImage($small)
	$g2.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
	$g2.DrawImage($big, 0, 0, $w, $h)
	$g2.Dispose()
	$small.Save($Out, [Drawing.Imaging.ImageFormat]::Png)
	$small.Dispose(); $big.Dispose()
	$Out
}
