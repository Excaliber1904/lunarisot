# chat D (2026-10-15, part D2): the long straight edges in a window of a picture (frames of panels, boxes, tabs,
# buttons): runs of at least -Min px along a row (or column) where every pixel differs from the pixel above (or to the
# left) by more than -Delta in the same direction. Prints "H y x0-x1 dark|light" and "V x y0-y1 dark|light" in window
# coordinates, so CipSoft's parts can be measured instead of read by eye.
#   edges.ps1 -Image <png> -X <window left> -Y <window top> -W <width> -H <height> [-Min 20] [-Delta 18]
param([string]$Image, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Min = 20, [int]$Delta = 18)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile($Image)
$lum = New-Object 'int[,]' $W, $H
for ($yy = 0; $yy -lt $H; $yy++) { for ($xx = 0; $xx -lt $W; $xx++) { $c = $src.GetPixel($X + $xx, $Y + $yy); $lum[$xx, $yy] = [int](0.299 * $c.R + 0.587 * $c.G + 0.114 * $c.B) } }
$src.Dispose()
$out = New-Object System.Collections.Generic.List[string]
foreach ($sign in 1, -1) {
	for ($yy = 1; $yy -lt $H; $yy++) {
		$run = 0
		for ($xx = 0; $xx -le $W; $xx++) {
			$ok = $xx -lt $W -and (($lum[$xx, $yy] - $lum[$xx, ($yy - 1)]) * $sign) -gt $Delta
			if ($ok) { $run++ } else {
				if ($run -ge $Min) { $out.Add(('H {0,3} {1,3}-{2,3} {3}' -f $yy, ($xx - $run), ($xx - 1), $(if ($sign -gt 0) { 'light' } else { 'dark' }))) }
				$run = 0
			}
		}
	}
	for ($xx = 1; $xx -lt $W; $xx++) {
		$run = 0
		for ($yy = 0; $yy -le $H; $yy++) {
			$ok = $yy -lt $H -and (($lum[$xx, $yy] - $lum[($xx - 1), $yy]) * $sign) -gt $Delta
			if ($ok) { $run++ } else {
				if ($run -ge $Min) { $out.Add(('V {0,3} {1,3}-{2,3} {3}' -f $xx, ($yy - $run), ($yy - 1), $(if ($sign -gt 0) { 'light' } else { 'dark' }))) }
				$run = 0
			}
		}
	}
}
$out | Sort-Object { $_.Substring(0, 1) }, { [int]$_.Substring(2, 3) }
