# wheelart/preview.ps1 - a quick picture of the wheel art layered the way the client layers it (test aid): the plate,
# fills (tinted, cut from the sheet and turned about the corner of their centre pixel, as OTClient does), outlines and
# glows, then the lines on top. State per slice: -Fill "15=1,16=0.5,..." (share of the slice filled), -Open "9,10",
# -Selected 8. Writes logs\wheelart\preview-<look>-<size>.png.
param([string]$Look = 'a', [int]$Size = 523, [string]$Fill = '15=1,16=1,22=1,21=1,9=1,10=0.4,14=1,8=0.6,13=1,7=0.2', [string]$Open = '3,23,28,27,20,19,26', [int]$Selected = 8)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$art = "$R\deploy\ltc\client\data\images\lunaris\wheel\$Look"
$geo = Get-Content "$R\deploy\ltc\client\modules\game_wheel\wheel_geometry_$Size.lua" -Raw
$levels = [int]([regex]::Match($geo, 'levels = (\d+)').Groups[1].Value)
$rings = @{}
foreach ($m in [regex]::Matches($geo, '\[(\d)\] = \{ inner = [\d.]+, outer = [\d.]+, span = \d+, w = (\d+), h = (\d+), clips = \{(.*?)\} \},')) {
	$clips = @{}
	foreach ($c in [regex]::Matches($m.Groups[4].Value, '(\w+) = \{ (\d+), (\d+), (\d+), (\d+) \}')) { $clips[$c.Groups[1].Value] = @([int]$c.Groups[2].Value, [int]$c.Groups[3].Value, [int]$c.Groups[4].Value, [int]$c.Groups[5].Value) }
	$rings[[int]$m.Groups[1].Value] = $clips
}
$slots = @{}
foreach ($m in [regex]::Matches($geo, '\[(\d+)\] = \{ ring = (\d), domain = (\d), angle = ([\d.]+), from = [-\d.]+, to = [\d.]+, rect = \{ (-?\d+), (-?\d+), (\d+), (\d+) \}')) {
	$slots[[int]$m.Groups[1].Value] = @{ ring = [int]$m.Groups[2].Value; domain = [int]$m.Groups[3].Value; angle = [double]$m.Groups[4].Value; x = [int]$m.Groups[5].Value; y = [int]$m.Groups[6].Value; w = [int]$m.Groups[7].Value; h = [int]$m.Groups[8].Value }
}
$colours = @{ a = @('#7cbf3a', '#c8365f', '#2a9fb8', '#9c45cf'); b = @('#45b873', '#b52a40', '#2a5cb4', '#b07ee6'); c = @('#22a35c', '#c4262f', '#2150d6', '#8a35d6') }[$Look]
$pad = 60
$canvas = New-Object Drawing.Bitmap ($Size + 2 * $pad), ($Size + 2 * $pad)
$g = [Drawing.Graphics]::FromImage($canvas)
$g.Clear([Drawing.Color]::FromArgb(255, 13, 18, 42))
$g.InterpolationMode = 'Bilinear'
$g.DrawImage([Drawing.Image]::FromFile("$art\base_$Size.png"), $pad, $pad, $Size, $Size)
$sheet = [Drawing.Image]::FromFile("$art\sheet_$Size.png")
function Draw($slot, [string]$clipKey, [string]$hex, [double]$alpha) {
	$c = $rings[$slot.ring][$clipKey]
	$col = [Drawing.ColorTranslator]::FromHtml($hex)
	$cm = New-Object Drawing.Imaging.ColorMatrix
	$cm.Matrix00 = $col.R / 255; $cm.Matrix11 = $col.G / 255; $cm.Matrix22 = $col.B / 255; $cm.Matrix33 = $alpha; $cm.Matrix44 = 1
	$ia = New-Object Drawing.Imaging.ImageAttributes
	$ia.SetColorMatrix($cm)
	$state = $g.Save()
	$px = $pad + $slot.x + [Math]::Floor(($slot.w - 1) / 2)
	$py = $pad + $slot.y + [Math]::Floor(($slot.h - 1) / 2)
	$g.TranslateTransform($px, $py)
	$g.RotateTransform($slot.angle)
	$g.TranslateTransform(-$px, -$py)
	$g.DrawImage($sheet, (New-Object Drawing.Rectangle ($pad + $slot.x), ($pad + $slot.y), $slot.w, $slot.h), $c[0], $c[1], $c[2], $c[3], [Drawing.GraphicsUnit]::Pixel, $ia)
	$g.Restore($state)
}
$fills = @{}
foreach ($pair in ($Fill -split ',' | Where-Object { $_ })) { $kv = $pair -split '='; $fills[[int]$kv[0]] = [double]$kv[1] }
foreach ($id in $fills.Keys) {
	$s = $slots[$id]
	$lvl = [Math]::Max(1, [Math]::Min($levels, [Math]::Ceiling($fills[$id] * $levels)))
	Draw $s "fill$lvl" $colours[$s.domain] 1.0
}
foreach ($id in ($Open -split ',' | Where-Object { $_ } | ForEach-Object { [int]$_ })) { Draw $slots[$id] 'glow' $colours[$slots[$id].domain] 0.9 }
$g.DrawImage([Drawing.Image]::FromFile("$art\lines_$Size.png"), $pad, $pad, $Size, $Size)
if ($Selected) { Draw $slots[$Selected] 'edge' '#ffffff' 1.0 }
$g.Dispose()
$out = "$R\logs\wheelart\preview-$Look-$Size.png"
$canvas.Save($out, [Drawing.Imaging.ImageFormat]::Png)
$canvas.Dispose(); $sheet.Dispose()
"written $out"
