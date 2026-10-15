# playtest chat B (B3, 2026-10-14): for points of a picture, the place in an art file their 3x3 neighbourhood comes from (exact match or the
# closest), to learn how CipSoft slices a border image
param([string]$Image, [int]$OX, [int]$OY, [string]$Art, [string[]]$Points)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile($Image)
$bmpA = [System.Drawing.Bitmap]::FromFile($Art)
$aw = $bmpA.Width; $ah = $bmpA.Height
$A = New-Object 'int[,]' $aw, $ah
for ($y = 0; $y -lt $ah; $y++) { for ($x = 0; $x -lt $aw; $x++) { $p = $bmpA.GetPixel($x, $y); $A[$x, $y] = ($p.R -shl 16) -bor ($p.G -shl 8) -bor $p.B } }
foreach ($ps in $Points) {
	$px, $py = [int]($ps -split ',')[0], [int]($ps -split ',')[1]
	$S = New-Object 'int[]' 9; $i = 0
	for ($dy = -1; $dy -le 1; $dy++) { for ($dx = -1; $dx -le 1; $dx++) { $p = $src.GetPixel($px + $OX + $dx, $py + $OY + $dy); $S[$i++] = ($p.R -shl 16) -bor ($p.G -shl 8) -bor $p.B } }
	$hits = @()
	for ($y = 1; $y -lt $ah - 1; $y++) { for ($x = 1; $x -lt $aw - 1; $x++) {
		$ok = $true; $i = 0
		for ($dy = -1; $dy -le 1 -and $ok; $dy++) { for ($dx = -1; $dx -le 1; $dx++) { if ($A[($x + $dx), ($y + $dy)] -ne $S[$i]) { $ok = $false; break }; $i++ } }
		if ($ok) { $hits += "$x,$y" }
	} }
	"$px,$py -> " + $(if ($hits.Count) { $hits -join ' ' } else { 'no exact match' })
}
$src.Dispose(); $bmpA.Dispose()
