# Lunaris Client (rewardwall2-look.diff, playtest chat B, 2026-10-14): the Reward Wall's pictures the build makes
# (deploy/ltc/build-ltc.ps1 step 3a), into data/images/lunaris/rewardwall: its panel picture as CipSoft's 15.11 client
# draws its panels, composed from the build's own copy of the same art (data/images/ui/widget-borderimage.png, CipSoft's
# picture as OTClient ships it), so nothing of CipSoft's is in git; and our own day ribbon (below).
#
# CipSoft draws that art without its inner sunken frame and with a taller title band (measured on the owner's Standard
# Client, deploy/PATCHES.md "The Reward Wall as CipSoft draws it"): a 2 px light edge at the top and left, a 14-row title
# band, a 1 px dark line from the band's 2nd column, the plain inner texture, a 2 px dark edge at the bottom and right.
# The picture made here is 104 x 117 and is used with image borders top 17, left, right and bottom 2.
param([Parameter(Mandatory = $true)][string]$Stage)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$source = Join-Path $Stage 'data\images\ui\widget-borderimage.png'
$outDir = Join-Path $Stage 'data\images\lunaris\rewardwall'
if (-not (Test-Path $source)) { throw "missing $source (the panel art the Reward Wall's panels are made from)" }
New-Item -ItemType Directory -Force $outDir | Out-Null

$art = [System.Drawing.Bitmap]::FromFile($source)
$panel = New-Object System.Drawing.Bitmap(104, 117, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
	if ($art.Width -ne 104 -or $art.Height -ne 115) { throw "$source is $($art.Width)x$($art.Height), not the 104x115 art this was measured on" }
	# the art: rows 0-1 light edge, 2-13 band, 14 the band's line, 15-110 inner texture (111-112 the inner frame), 113-114
	# dark edge; columns 0-1 light edge, 2-3 the inner frame, 4-99 texture (100-101 the inner frame), 102-103 dark edge
	for ($y = 0; $y -lt 117; $y++) {
		if ($y -le 1) { $sy = $y }
		elseif ($y -le 15) { $sy = 2 + (($y - 2) % 12) }
		elseif ($y -eq 16) { $sy = 14 }
		elseif ($y -le 114) { $sy = 15 + (($y - 17) % 96) }
		else { $sy = $y - 2 }
		for ($x = 0; $x -lt 104; $x++) {
			if ($x -le 1 -or $x -ge 102) { $sx = $x } else { $sx = 4 + (($x - 2) % 96) }
			$row = $sy
			# the line starts at the band's 2nd column: its first column is band
			if ($y -eq 16 -and $x -eq 2) { $row = 13 }
			# the light edge runs down the whole left side and the dark one the whole right side (the corners from the art)
			if (($x -le 1 -or $x -ge 102) -and $y -ge 2 -and $y -le 114) { $row = 15 + (($y - 2) % 96) }
			$panel.SetPixel($x, $y, $art.GetPixel($sx, $row))
		}
	}
	$panel.Save((Join-Path $outDir 'panel.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
	$panel.Dispose()
	$art.Dispose()
}

# Our own day ribbon (35 x 35) for a build without the Standard Client (the build unpacks CipSoft's, step 5c): a band
# across the bottom right corner in flat colours, an orange line and a dark one on each side, the day's digit drawn on
# it by the client
$ribbon = New-Object System.Drawing.Bitmap(35, 35, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
	$orange = [System.Drawing.Color]::FromArgb(255, 0xF1, 0xB2, 0x55)
	$dark = [System.Drawing.Color]::FromArgb(255, 0x06, 0x06, 0x05)
	$band = [System.Drawing.Color]::FromArgb(255, 0x13, 0x57, 0x62)
	for ($y = 0; $y -lt 35; $y++) {
		for ($x = 0; $x -lt 35; $x++) {
			$d = $x + $y
			if ($d -eq 34 -or $d -eq 55) { $ribbon.SetPixel($x, $y, $orange) }
			elseif ($d -eq 35 -or $d -eq 36 -or $d -eq 53 -or $d -eq 54 -or $d -eq 56) { $ribbon.SetPixel($x, $y, $dark) }
			elseif ($d -gt 36 -and $d -lt 53) { $ribbon.SetPixel($x, $y, $band) }
		}
	}
	$ribbon.Save((Join-Path $outDir 'banner-days.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
	$ribbon.Dispose()
}
