# playtest chat B (B3, 2026-10-14): where a small picture (its opaque pixels) sits in a screenshot: the offset with the least colour difference
param([string]$Image, [string]$Template, [int]$OX, [int]$OY, [int]$X0, [int]$X1, [int]$Y0, [int]$Y1, [int]$CX = 0, [int]$CY = 0, [int]$CW = 0, [int]$CH = 0)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile($Image)
$t = [System.Drawing.Bitmap]::FromFile($Template)
if ($CW -le 0) { $CW = $t.Width; $CH = $t.Height }
$pts = New-Object System.Collections.Generic.List[object]
for ($y = $CY; $y -lt $CY + $CH; $y++) { for ($x = $CX; $x -lt $CX + $CW; $x++) { $p = $t.GetPixel($x, $y); if ($p.A -ge 250) { $pts.Add(@(($x - $CX), ($y - $CY), $p.R, $p.G, $p.B)) } } }
$best = [double]::MaxValue; $bx = 0; $by = 0
for ($y = $Y0; $y -le $Y1; $y++) {
	for ($x = $X0; $x -le $X1; $x++) {
		$sum = 0.0; $n = 0
		foreach ($q in $pts) {
			if ($n % 3 -ne 0) { $n++; continue }
			$c = $src.GetPixel($x + $q[0] + $OX, $y + $q[1] + $OY)
			$sum += [Math]::Abs($c.R - $q[2]) + [Math]::Abs($c.G - $q[3]) + [Math]::Abs($c.B - $q[4])
			$n++
		}
		if ($sum -lt $best) { $best = $sum; $bx = $x; $by = $y }
	}
}
"best at $bx,$by (mean diff $([Math]::Round($best / [Math]::Max(1, [Math]::Ceiling($pts.Count / 3)), 1)) over $($pts.Count) opaque pixels)"
$src.Dispose(); $t.Dispose()
