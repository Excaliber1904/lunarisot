# playtest chat B (B3, 2026-10-14): CipSoft's window against ours pixel by pixel: a heat map (grey = CipSoft's picture dimmed, red = a
# difference over the threshold) and the 10 px cells with the most differing pixels
param([string]$Tag, [string]$Size = '1280', [int]$Threshold = 60, [int]$Top = 25, [string]$Reference = '', [int]$RefX = 11, [int]$RefY = 12, [int]$Width = 538, [int]$Height = 522, [string]$Step = '')
$s = Split-Path -Parent $MyInvocation.MyCommand.Path
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $s))
$work = "$R\deploy\out\lookcheck"
if (-not $Reference) { $Reference = "$R\deploy\out\playtest-b\grab-std-rewardwall.png" } # the owner's Standard Client picture: the window's top left at RefX, RefY
Add-Type -AssemblyName System.Drawing
# (chat D, 2026-10-15) -Step <name>: another probe's picture (its log line "[RWPROBE] <name> window ...", picture rwprobe_<name>.png)
$log = "$work\$Tag\client.log"
$m = [regex]::Match([IO.File]::ReadAllText($log), "\[RWPROBE\] $(if ($Step) { $Step } else { "size_$Size" }) window (\d+),(\d+) (\d+)x(\d+)")
$wx, $wy = [int]$m.Groups[1].Value, [int]$m.Groups[2].Value
$o = [System.Drawing.Bitmap]::FromFile("$work\$Tag\rwprobe_$(if ($Step) { $Step } else { $Size }).png")
$c = [System.Drawing.Bitmap]::FromFile($Reference)
$map = New-Object System.Drawing.Bitmap($Width, $Height)
$cells = @{}
for ($y = 0; $y -lt $Height; $y++) {
	for ($x = 0; $x -lt $Width; $x++) {
		$a = $c.GetPixel($x + $RefX, $y + $RefY); $b = $o.GetPixel($x + $wx, $y + $wy)
		$d = [Math]::Abs($a.R - $b.R) + [Math]::Abs($a.G - $b.G) + [Math]::Abs($a.B - $b.B)
		if ($d -gt $Threshold) {
			$map.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, 255, 0, 0))
			$k = "{0},{1}" -f ([Math]::Floor($x / 10) * 10), ([Math]::Floor($y / 10) * 10)
			if ($cells.ContainsKey($k)) { $cells[$k]++ } else { $cells[$k] = 1 }
		} else {
			$g = [int](($a.R + $a.G + $a.B) / 6)
			$map.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $g, $g, $g))
		}
	}
}
$map.Save("$work\diffmap-$Tag-$(if ($Step) { $Step } else { $Size }).png")
$total = 0; foreach ($v in $cells.Values) { $total += $v }
"differing pixels: $total"
$cells.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { "$($_.Key): $($_.Value)" }
$map.Dispose(); $o.Dispose(); $c.Dispose()
