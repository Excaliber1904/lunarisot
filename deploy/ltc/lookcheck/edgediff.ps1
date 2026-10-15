# chat D (2026-10-15, part D2): the edges (edges.ps1) of CipSoft's window that ours lacks, and ours that CipSoft's lacks:
# an edge matches one of the other picture at the same row (column), the same kind, and a span within -Tol px at each
# end. What is left is where a frame, a box or a line is off.
#   edgediff.ps1 -Ref <png> -RX <x> -RY <y> -Ours <png> -OX <x> -OY <y> -W <w> -H <h> [-Min 25] [-Tol 2]
param([string]$Ref, [int]$RX, [int]$RY, [string]$Ours, [int]$OX, [int]$OY, [int]$W, [int]$H, [int]$Min = 25, [int]$Tol = 2)
$s = Split-Path -Parent $MyInvocation.MyCommand.Path
function Read-Edges($img, $x, $y) {
	& "$s\edges.ps1" -Image $img -X $x -Y $y -W $W -H $H -Min $Min | ForEach-Object {
		if ($_ -match '^(H|V)\s+(\d+)\s+(\d+)-\s*(\d+) (dark|light)$') {
			[pscustomobject]@{ D = $Matches[1]; P = [int]$Matches[2]; A = [int]$Matches[3]; B = [int]$Matches[4]; K = $Matches[5]; T = $_ }
		}
	}
}
$cip = @(Read-Edges $Ref $RX $RY)
$our = @(Read-Edges $Ours $OX $OY)
function Missing($from, $in) {
	foreach ($e in $from) {
		$hit = $in | Where-Object { $_.D -eq $e.D -and $_.P -eq $e.P -and $_.K -eq $e.K -and [Math]::Abs($_.A - $e.A) -le $Tol -and [Math]::Abs($_.B - $e.B) -le $Tol }
		if (-not $hit) { $e.T }
	}
}
"CipSoft's edges ours lacks ($($cip.Count) in all):"
Missing $cip $our
""
"our edges CipSoft's lacks ($($our.Count) in all):"
Missing $our $cip
