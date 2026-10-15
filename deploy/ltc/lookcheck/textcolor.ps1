# playtest chat B (B3, 2026-10-14): the brightest pixels inside a rectangle of CipSoft's window and of ours (window coordinates), as a
# histogram of the top colours, to compare text colours
param([string]$Tag, [string]$Size = '1280', [int]$X0, [int]$Y0, [int]$X1, [int]$Y1, [int]$Top = 6, [string]$Reference = '', [int]$RefX = 11, [int]$RefY = 12, [int]$Width = 538, [int]$Height = 522, [string]$Step = '')
$s = Split-Path -Parent $MyInvocation.MyCommand.Path
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $s))
$work = "$R\deploy\out\lookcheck"
if (-not $Reference) { $Reference = "$R\deploy\out\playtest-b\grab-std-rewardwall.png" } # the owner's Standard Client picture: the window's top left at RefX, RefY
Add-Type -AssemblyName System.Drawing
# (chat D, 2026-10-15) -Step <name>: another probe's picture (its log line "[RWPROBE] <name> window ...", picture rwprobe_<name>.png)
$log = "$work\$Tag\client.log"
$m = [regex]::Match([IO.File]::ReadAllText($log), "\[RWPROBE\] $(if ($Step) { $Step } else { "size_$Size" }) window (\d+),(\d+) (\d+)x(\d+)")
$wx, $wy = [int]$m.Groups[1].Value, [int]$m.Groups[2].Value
$ours = [System.Drawing.Bitmap]::FromFile("$work\$Tag\rwprobe_$(if ($Step) { $Step } else { $Size }).png")
$std = [System.Drawing.Bitmap]::FromFile($Reference)
foreach ($pair in @(@('cipsoft', $std, $RefX, $RefY), @('ours', $ours, $wx, $wy))) {
	$name, $bmp, $ox, $oy = $pair
	$h = @{}
	for ($y = $Y0; $y -le $Y1; $y++) { for ($x = $X0; $x -le $X1; $x++) {
		$c = $bmp.GetPixel($x + $ox, $y + $oy); $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
		if ($h.ContainsKey($k)) { $h[$k]++ } else { $h[$k] = 1 }
	} }
	$list = $h.GetEnumerator() | ForEach-Object { $c = [Convert]::ToInt32($_.Key, 16); [pscustomobject]@{ K = $_.Key; N = $_.Value; L = ((($c -shr 16) -band 255) * 299 + (($c -shr 8) -band 255) * 587 + ($c -band 255) * 114) / 1000 } } | Sort-Object L -Descending | Select-Object -First $Top
	"$name : " + (($list | ForEach-Object { "#$($_.K) x$($_.N)" }) -join ', ')
}
$ours.Dispose(); $std.Dispose()
