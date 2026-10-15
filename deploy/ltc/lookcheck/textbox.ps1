# playtest chat B (B3, 2026-10-14): the box of the bright pixels (text) inside rectangles of a picture, relative to an origin, and each text
# line's rows (a gap of `Gap` empty rows splits lines)
param([string]$Image, [int]$OX = 0, [int]$OY = 0, [string[]]$Rects, [int]$Min = 150, [int]$Gap = 2)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile($Image)
foreach ($rs in $Rects) {
	$p = $rs -split ','
	$name, $x0, $y0, $x1, $y1 = $p[0], [int]$p[1], [int]$p[2], [int]$p[3], [int]$p[4]
	$rows = @{}
	$minx = 99999; $maxx = -1; $miny = 99999; $maxy = -1
	for ($y = $y0; $y -le $y1; $y++) {
		$rmin = 99999; $rmax = -1
		for ($x = $x0; $x -le $x1; $x++) {
			$c = $src.GetPixel($x + $OX, $y + $OY)
			$l = [int](($c.R * 299 + $c.G * 587 + $c.B * 114) / 1000)
			if ($l -ge $Min) { if ($x -lt $rmin) { $rmin = $x }; if ($x -gt $rmax) { $rmax = $x } }
		}
		if ($rmax -ge 0) { $rows[$y] = @($rmin, $rmax); if ($rmin -lt $minx) { $minx = $rmin }; if ($rmax -gt $maxx) { $maxx = $rmax }; if ($y -lt $miny) { $miny = $y }; if ($y -gt $maxy) { $maxy = $y } }
	}
	if ($maxx -lt 0) { "$name : nothing"; continue }
	$lines = @(); $start = $null; $last = $null; $lx0 = 99999; $lx1 = -1
	foreach ($y in ($rows.Keys | Sort-Object)) {
		if ($null -ne $last -and $y - $last -gt $Gap) { $lines += "y$start-$last x$lx0-$lx1 (w$($lx1-$lx0+1) c$([Math]::Round(($lx0+$lx1)/2,1)))"; $start = $null; $lx0 = 99999; $lx1 = -1 }
		if ($null -eq $start) { $start = $y }
		$last = $y
		if ($rows[$y][0] -lt $lx0) { $lx0 = $rows[$y][0] }; if ($rows[$y][1] -gt $lx1) { $lx1 = $rows[$y][1] }
	}
	$lines += "y$start-$last x$lx0-$lx1 (w$($lx1-$lx0+1) c$([Math]::Round(($lx0+$lx1)/2,1)))"
	"$name : box x$minx-$maxx y$miny-$maxy; lines: " + ($lines -join ' | ')
}
$src.Dispose()
