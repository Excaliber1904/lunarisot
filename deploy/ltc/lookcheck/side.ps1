# playtest chat B (B3, 2026-10-14): CipSoft's window (from the owner's picture) beside ours (from a probe's picture), and a 4x crop pair
param([string]$Tag, [string]$Size = '1280', [int]$ZX = -1, [int]$ZY = 0, [int]$ZW = 130, [int]$ZH = 130, [string]$Reference = '', [int]$RefX = 11, [int]$RefY = 12, [int]$Width = 538, [int]$Height = 522, [string]$Step = '')
$s = Split-Path -Parent $MyInvocation.MyCommand.Path
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $s))
$work = "$R\deploy\out\lookcheck"
if (-not $Reference) { $Reference = "$R\deploy\out\playtest-b\grab-std-rewardwall.png" } # the owner's Standard Client picture: the window's top left at RefX, RefY
Add-Type -AssemblyName System.Drawing
# (chat D, 2026-10-15) -Step <name>: another probe's picture (its log line "[RWPROBE] <name> window ...", picture rwprobe_<name>.png)
$log = "$work\$Tag\client.log"
$m = [regex]::Match([IO.File]::ReadAllText($log), "\[RWPROBE\] $(if ($Step) { $Step } else { "size_$Size" }) window (\d+),(\d+) (\d+)x(\d+)")
$wx, $wy = [int]$m.Groups[1].Value, [int]$m.Groups[2].Value
$src = [System.Drawing.Bitmap]::FromFile("$work\$Tag\rwprobe_$(if ($Step) { $Step } else { $Size }).png")
$ours = $src.Clone((New-Object System.Drawing.Rectangle($wx, $wy, $Width, $Height)), $src.PixelFormat)
$ours.Save("$work\ours-$Tag-$(if ($Step) { $Step } else { $Size }).png")
$std = [System.Drawing.Bitmap]::FromFile($Reference)
$cs = $std.Clone((New-Object System.Drawing.Rectangle($RefX, $RefY, $Width, $Height)), $std.PixelFormat)
if ($ZX -lt 0) {
	$both = New-Object System.Drawing.Bitmap(($Width * 2 + 10), $Height)
	$g = [System.Drawing.Graphics]::FromImage($both)
	$g.DrawImage($cs, 0, 0); $g.DrawImage($ours, ($Width + 10), 0)
	$both.Save("$work\side-$Tag-$(if ($Step) { $Step } else { $Size }).png")
} else {
	$f = 4
	$both = New-Object System.Drawing.Bitmap(($ZW * $f * 2 + 10), ($ZH * $f))
	$g = [System.Drawing.Graphics]::FromImage($both)
	$g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
	$r = New-Object System.Drawing.Rectangle($ZX, $ZY, $ZW, $ZH)
	$g.DrawImage($cs, (New-Object System.Drawing.Rectangle(0, 0, ($ZW * $f), ($ZH * $f))), $r, 'Pixel')
	$g.DrawImage($ours, (New-Object System.Drawing.Rectangle(($ZW * $f + 10), 0, ($ZW * $f), ($ZH * $f))), $r, 'Pixel')
	$both.Save("$work\zoom-$Tag-$(if ($Step) { $Step } else { $Size })-$ZX-$ZY.png")
}
$g.Dispose(); $both.Dispose(); $cs.Dispose(); $std.Dispose(); $ours.Dispose(); $src.Dispose()
"window at $wx,$wy"
