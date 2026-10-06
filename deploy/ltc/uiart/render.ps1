# uiart/render.ps1 - draws the Lunaris Client's framed look (client launch chat, 2026-10-04; owner's picks D67, D68 and
# "make sure things are readable ... symmetrical ... crisp"): the parts the launch screens use now and the login screen
# and character list will use (D68): gold and navy buttons, the title band with the website's crescent caps, the navy
# card with its gold edge and corner marks, the "Launching..." pill, the release badges and the progress bar. Each part
# is drawn pixel for pixel at the four sizes the screens use (S, M, L, XL: 1, 1.25, 1.5 and 2 times the 1280 x 800
# layout), so nothing is ever scaled: OTClient repeats the middle of a framed picture, so a picture made for one height
# stays sharp only at that height. One page per run: headless Edge draws it (as wheelart/render.ps1), System.Drawing
# cuts the parts out, oxipng shrinks them without loss. Nothing is downloaded: our own drawing; Lato Bold (badges) is
# the client's own font file.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\uiart\render.ps1
# Output: deploy\ltc\client\data\images\lunaris\ui\*.png, deploy\ltc\client\data\styles\42-lunaris-ui.otui (the styles,
# one per size) and deploy\ltc\client\modules\client_launch\ui_steps.lua (the sizes, for the layout). Work: logs\uiart.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$work = "$R\logs\uiart"
$art = "$R\deploy\ltc\client\data\images\lunaris\ui"
$stylesFile = "$R\deploy\ltc\client\data\styles\42-lunaris-ui.otui"
$stepsFile = "$R\deploy\ltc\client\modules\client_launch\ui_steps.lua"
$lato = "$R\deploy\ltc\client\data\fonts\ttf\lato-bold.ttf"
New-Item -ItemType Directory -Force $work, $art | Out-Null
$inv = [Globalization.CultureInfo]::InvariantCulture
function Px([double]$v) { $v.ToString('0.###', $inv) }
# round half up (PowerShell's [Math]::Round rounds 42.5 to 42)
function Rnd([double]$v) { [int][Math]::Floor($v + 0.5) }

$steps = @(
	[ordered]@{ name = 'S'; u = 1.0 },
	[ordered]@{ name = 'M'; u = 1.25 },
	[ordered]@{ name = 'L'; u = 1.5 },
	[ordered]@{ name = 'XL'; u = 2.0 }
)
foreach ($s in $steps) {
	$u = $s.u
	$s.button = Rnd (34 * $u); $s.buttonRadius = Rnd (5 * $u)
	$s.pill = Rnd (44 * $u); $s.pillBorder = 1.5 * $u
	$s.band = Rnd (38 * $u); $s.cap = Rnd ($s.band * 0.6)
	$s.cardRadius = Rnd (6 * $u); $s.cardBorder = $(if ($u -ge 2) { 2 } else { 1 })
	$s.corner = Rnd (18 * $u)
	$s.badgeW = Rnd (78 * $u); $s.badgeH = Rnd (19 * $u); $s.badgeFont = 10.5 * $u; $s.badgeRadius = Rnd (3 * $u)
	$s.track = Rnd (8 * $u)
	# the login screen's parts (D68): text fields as tall as the buttons, the check box, the bottom bar, its icons and
	# the green "online" dot
	$s.fieldRadius = Rnd (4 * $u)
	$s.check = Rnd (18 * $u); $s.checkRadius = Rnd (3 * $u)
	$s.bar = Rnd (64 * $u)
	$s.icon = Rnd (20 * $u)
	$s.dot = Rnd (10 * $u)
	$s.row = Rnd (64 * $u); $s.rowRadius = Rnd (6 * $u)
}
# the icons: Font Awesome Free 5.11.2 glyphs (the website's own copy, website/tools/webfonts; icons CC BY 4.0, credited
# in deploy/ltc/LICENSES.txt), cream on nothing
$fa = "$R\website\tools\webfonts"
$icons = [ordered]@{
	'options' = @('fas', 0xF013); 'sound' = @('fas', 0xF028); 'mute' = @('fas', 0xF6A9); 'whatsnew' = @('fas', 0xF005)
	'discord' = @('fab', 0xF392); 'website' = @('fas', 0xF186); 'guides' = @('fas', 0xF518); 'exit' = @('fas', 0xF2F5)
	# (Log Out on the character list's bar: back to Sign In, an arrow to the left)
	'logout' = @('fas', 0xF060)
	# (the character list: a daily reward ready to collect; client chat, 2026-10-05)
	'gift' = @('fas', 0xF06B)
}

# --- the page: every part in a cell of its own, 8 px apart; $cells records where to cut
$cells = New-Object Collections.Generic.List[object]
$html = New-Object Text.StringBuilder
$x = 8; $y = 8; $rowH = 0; $pageW = 1400
function Cell([string]$name, [int]$w, [int]$h, [string]$inner) {
	if ($script:x + $w + 8 -gt $script:pageW) { $script:x = 8; $script:y += $script:rowH + 8; $script:rowH = 0 }
	$script:cells.Add([pscustomobject]@{ name = $name; x = $script:x; y = $script:y; w = $w; h = $h })
	[void]$script:html.Append("<div class=""cell"" style=""left:$($script:x)px;top:$($script:y)px;width:${w}px;height:${h}px"">$inner</div>`n")
	$script:x += $w + 8
	if ($h -gt $script:rowH) { $script:rowH = $h }
}

$buttonLooks = [ordered]@{
	'gold' = 'background:linear-gradient(180deg,#fbe7a8 0%,#e8c46a 42%,#c69a3e 100%);border-color:#7a5d1c;box-shadow:inset 0 1px 0 rgba(255,250,225,.55)'
	'gold_hover' = 'background:linear-gradient(180deg,#fff1c6 0%,#f3d47e 42%,#d8ac4e 100%);border-color:#8f6e24;box-shadow:inset 0 1px 0 rgba(255,252,235,.7)'
	'gold_pressed' = 'background:linear-gradient(180deg,#c49840 0%,#e0ba62 58%,#eed28a 100%);border-color:#6a4f14;box-shadow:inset 0 1px 2px rgba(60,40,0,.35)'
	'gold_disabled' = 'background:linear-gradient(180deg,#8a8372 0%,#6c675b 100%);border-color:#4a463d;box-shadow:none'
	'navy' = 'background:linear-gradient(180deg,#33478e 0%,#24346f 50%,#1b2756 100%);border-color:#8d7a48;box-shadow:inset 0 1px 0 rgba(240,214,138,.18)'
	'navy_hover' = 'background:linear-gradient(180deg,#3f57aa 0%,#2c4088 50%,#213068 100%);border-color:#c9a552;box-shadow:inset 0 1px 0 rgba(240,214,138,.3)'
	'navy_pressed' = 'background:linear-gradient(180deg,#1b2756 0%,#24346f 50%,#2c4088 100%);border-color:#8d7a48;box-shadow:inset 0 1px 2px rgba(0,0,0,.4)'
	'navy_disabled' = 'background:linear-gradient(180deg,#262c46 0%,#1c2135 100%);border-color:#4b4a52;box-shadow:none'
}
$badgeLooks = [ordered]@{
	'new' = @('NEW', 'background:linear-gradient(180deg,#f6dc92,#d9b45a);color:#2b1d08')
	'changed' = @('CHANGED', 'background:linear-gradient(180deg,#3b53a2,#2c3f80);color:#f6ecd0')
	'fixed' = @('FIXED', 'background:linear-gradient(180deg,#38824b,#2a6338);color:#e8f6ea')
	'removed' = @('REMOVED', 'background:linear-gradient(180deg,#5e6482,#474c66);color:#e6e9f2')
}

foreach ($s in $steps) {
	$k = $s.name; $u = $s.u
	# buttons: the full height, a 8 px middle OTClient repeats sideways
	$bh = $s.button; $br = $s.buttonRadius; $bw = 2 * ($br + 3) + 8
	foreach ($look in $buttonLooks.Keys) {
		Cell "btn_${look}_$bh" $bw $bh "<div class=""box"" style=""width:${bw}px;height:${bh}px;border:1px solid;border-radius:${br}px;$($buttonLooks[$look])""></div>"
	}
	# the pill ("Launching..."): fully round ends
	$ph = $s.pill; $pw = $ph + 8
	Cell "pill_$ph" $pw $ph "<div class=""box"" style=""width:${pw}px;height:${ph}px;border-radius:$($ph / 2)px;border:$(Px $s.pillBorder)px solid #d4b062;background:linear-gradient(180deg,#2a3b7a,#111a3f);box-shadow:inset 0 1px 0 rgba(240,214,138,.25)""></div>"
	# the title band: the crescent caps (the website's box title) and an 8 px middle between them
	$hb = $s.band; $cw = $s.cap; $lw = 1.5 * $hb / 40
	$capSvg = "<svg xmlns='http://www.w3.org/2000/svg' width='$cw' height='$hb' viewBox='0 0 24 40' preserveAspectRatio='none'><defs><linearGradient id='g$k' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#2a3b7a'/><stop offset='.55' stop-color='#1a2656'/><stop offset='1' stop-color='#111a3f'/></linearGradient></defs><path d='M24 .75H11.5L1 20l10.5 19.25H24' fill='url(#g$k)' stroke='#d4b062' stroke-width='1.5'/><path d='M24 3.4H13L4.1 20 13 36.6H24' fill='none' stroke='#f3dc9a' stroke-opacity='.35' stroke-width='.8'/><circle cx='12.5' cy='20' r='4.4' fill='#f0d68a'/><circle cx='14.3' cy='18.6' r='3.7' fill='#1a2656'/></svg>"
	$bandW = 2 * $cw + 8
	# (the middle's colours run over the whole height as the caps' do, and it carries the caps' faint inner line on)
	$inner = 0.8 * $hb / 40; $innerTop = (3.4 - 0.4) * $hb / 40; $innerBottom = (36.6 - 0.4) * $hb / 40
	$mid = "<div style=""position:absolute;left:$($cw - 1)px;top:0;width:10px;height:${hb}px;box-sizing:border-box;border-top:$(Px $lw)px solid #d4b062;border-bottom:$(Px $lw)px solid #d4b062;background:linear-gradient(180deg,#2a3b7a 0%,#1a2656 55%,#111a3f 100%) border-box""></div>" +
		"<div style=""position:absolute;left:$($cw - 1)px;top:$(Px $innerTop)px;width:10px;height:$(Px $inner)px;background:rgba(243,220,154,.35)""></div>" +
		"<div style=""position:absolute;left:$($cw - 1)px;top:$(Px $innerBottom)px;width:10px;height:$(Px $inner)px;background:rgba(243,220,154,.35)""></div>"
	$left = "<div style=""position:absolute;left:0;top:0;width:${cw}px;height:${hb}px"">$capSvg</div>"
	$right = "<div style=""position:absolute;left:$($cw + 8)px;top:0;width:${cw}px;height:${hb}px;transform:scaleX(-1)"">$capSvg</div>"
	Cell "band_$hb" $bandW $hb "$mid$left$right"
	# the card: navy, a little see-through, the gold edge (the corner marks are pictures of their own)
	$cr = $s.cardRadius; $cb = $s.cardBorder
	Cell "card_$k" 48 48 "<div class=""box"" style=""width:48px;height:48px;border-radius:${cr}px;border:${cb}px solid #b8913f;background:rgba(14,21,50,.94);box-shadow:inset 0 0 0 1px rgba(240,214,138,.08)""></div>"
	# the corner marks (bottom left and right), the website's
	$cm = $s.corner
	$cornerSvg = "<svg xmlns='http://www.w3.org/2000/svg' width='$cm' height='$cm' viewBox='0 0 20 20'><path d='M1.6 18V7.2C1.6 4.1 4.1 1.6 7.2 1.6H18' fill='none' stroke='#c9a24f' stroke-width='1.6' stroke-linecap='round'/><path d='M7.4 3.9l.95 2.55 2.55.95-2.55.95-.95 2.55-.95-2.55-2.55-.95 2.55-.95z' fill='#e9c86f'/></svg>"
	Cell "corner_${k}_l" $cm $cm "<div style=""width:${cm}px;height:${cm}px;transform:scaleY(-1)"">$cornerSvg</div>"
	Cell "corner_${k}_r" $cm $cm "<div style=""width:${cm}px;height:${cm}px;transform:scale(-1,-1)"">$cornerSvg</div>"
	# the release badges, their word in the picture (English only, D69)
	foreach ($kind in $badgeLooks.Keys) {
		$word = $badgeLooks[$kind][0]
		Cell "badge_${kind}_$k" $s.badgeW $s.badgeH "<div class=""box badge"" style=""width:$($s.badgeW)px;height:$($s.badgeH)px;border-radius:$($s.badgeRadius)px;font-size:$(Px $s.badgeFont)px;letter-spacing:$(Px (0.6 * $u))px;$($badgeLooks[$kind][1])"">$word</div>"
	}
	# the progress bar: its dark track with the gold edge, and the gold fill inside it (1 px in)
	$th = $s.track; $tw = $th + 10
	Cell "track_$th" $tw $th "<div class=""box"" style=""width:${tw}px;height:${th}px;border-radius:$($th / 2)px;border:1px solid rgba(184,145,63,.78);background:rgba(5,8,22,.86)""></div>"
	$fh = $th - 2; $fw = $fh + 10
	Cell "fill_$fh" $fw $fh "<div class=""box"" style=""width:${fw}px;height:${fh}px;border-radius:$($fh / 2)px;background:linear-gradient(180deg,#f9e5a4 0%,#e3bc60 55%,#c08f38 100%);box-shadow:inset 0 1px 0 rgba(255,255,255,.35)""></div>"
	# a text field (as tall as the buttons): dark, a blue-grey edge, gold when it has the focus
	$fr = $s.fieldRadius; $fieldW = 2 * ($fr + 3) + 8
	Cell "field_$bh" $fieldW $bh "<div class=""box"" style=""width:${fieldW}px;height:${bh}px;border-radius:${fr}px;border:1px solid #5a6aa8;background:rgba(5,8,22,.88);box-shadow:inset 0 1px 2px rgba(0,0,0,.5)""></div>"
	Cell "field_focus_$bh" $fieldW $bh "<div class=""box"" style=""width:${fieldW}px;height:${bh}px;border-radius:${fr}px;border:1px solid #d9b45a;background:rgba(5,8,22,.92);box-shadow:inset 0 1px 2px rgba(0,0,0,.5),0 0 0 1px rgba(217,180,90,.25)""></div>"
	# the check box: off, on (a gold tick), and the edge brighter under the mouse
	$c = $s.check; $cr2 = $s.checkRadius
	$tick = "<svg xmlns='http://www.w3.org/2000/svg' width='$c' height='$c' viewBox='0 0 18 18'><path d='M4.2 9.4l3.1 3.1 6.5-7' fill='none' stroke='#f0d68a' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'/></svg>"
	Cell "check_$k" $c $c "<div class=""box"" style=""width:${c}px;height:${c}px;border-radius:${cr2}px;border:1px solid #b8913f;background:rgba(5,8,22,.9)""></div>"
	Cell "check_hover_$k" $c $c "<div class=""box"" style=""width:${c}px;height:${c}px;border-radius:${cr2}px;border:1px solid #f0d68a;background:rgba(5,8,22,.9)""></div>"
	Cell "check_on_$k" $c $c "<div class=""box"" style=""width:${c}px;height:${c}px;border-radius:${cr2}px;border:1px solid #d9b45a;background:rgba(21,32,73,.95)""></div><div style=""position:absolute;left:0;top:0"">$tick</div>"
	# the bottom bar: deep navy, a gold line on top with a faint glow under it (an 8 px middle repeated sideways)
	$barH = $s.bar
	Cell "bar_$barH" 16 $barH "<div class=""box"" style=""width:16px;height:${barH}px;background:linear-gradient(180deg,rgba(14,20,48,.96),rgba(7,11,29,.98));border-top:1px solid #b8913f;box-shadow:inset 0 1px 0 rgba(240,214,138,.15)""></div>"
	# the green "online" dot with a soft glow
	$d = $s.dot; $dc = $d + 8
	Cell "dot_$k" $dc $dc "<div style=""position:absolute;left:4px;top:4px;width:${d}px;height:${d}px;border-radius:50%;background:#4caf50;box-shadow:0 0 $([int]($d * 0.6))px #4caf50""></div>"
	# a character's row in the character list: navy, a faint gold edge; brighter under the mouse; chosen: lighter, gold
	$rh = $s.row; $rr = $s.rowRadius; $rw = 2 * ($rr + 3) + 8
	Cell "row_$rh" $rw $rh "<div class=""box"" style=""width:${rw}px;height:${rh}px;border-radius:${rr}px;border:1px solid rgba(184,145,63,.45);background:rgba(21,32,73,.82)""></div>"
	Cell "row_hover_$rh" $rw $rh "<div class=""box"" style=""width:${rw}px;height:${rh}px;border-radius:${rr}px;border:1px solid rgba(240,214,138,.75);background:rgba(27,40,90,.88)""></div>"
	Cell "row_on_$rh" $rw $rh "<div class=""box"" style=""width:${rw}px;height:${rh}px;border-radius:${rr}px;border:1px solid #f0d68a;background:rgba(40,58,122,.94);box-shadow:inset 0 0 0 1px rgba(240,214,138,.35)""></div>"
	# the icons
	$ic = $s.icon
	foreach ($name in $icons.Keys) {
		$family = $(if ($icons[$name][0] -eq 'fab') { 'FABrands' } else { 'FASolid' })
		$glyph = '&#x{0:X};' -f $icons[$name][1]
		Cell "icon_${name}_$k" $ic $ic "<div class=""box icon"" style=""width:${ic}px;height:${ic}px;font-family:'$family';font-size:$([int]($ic * 0.86))px"">$glyph</div>"
	}
}
# stretched to their place (no frame): the card's sheen, the card's shadow (a frame of its own), the dark shade behind
# the launch line, the glint that runs along the line while something loads
Cell 'card_sheen' 8 128 "<div class=""box"" style=""width:8px;height:128px;background:linear-gradient(180deg,rgba(64,90,180,.12) 0%,rgba(0,0,0,0) 48%,rgba(0,0,0,.14) 100%)""></div>"
# (the shadow's box: 88 x 88 at 52,46 of 192 x 192; the card covers the box, ui_steps.lua says how far the picture
# reaches past the card on each side)
Cell 'card_shadow' 192 192 "<div style=""position:absolute;left:52px;top:46px;width:88px;height:88px;border-radius:10px;box-shadow:0 14px 34px 4px rgba(0,0,0,.6),0 2px 6px rgba(0,0,0,.35)""></div>"
Cell 'shade' 600 220 "<div class=""box"" style=""width:600px;height:220px;background:radial-gradient(closest-side,rgba(5,8,22,.74) 0%,rgba(5,8,22,.52) 45%,rgba(5,8,22,.2) 76%,rgba(5,8,22,0) 100%)""></div>"
Cell 'glint' 256 16 "<div class=""box"" style=""width:256px;height:16px;background:linear-gradient(90deg,rgba(255,236,170,0) 0%,rgba(255,236,170,.95) 50%,rgba(255,236,170,0) 100%)""></div>"
$pageH = $y + $rowH + 8

$latoUrl = 'file:///' + ($lato -replace '\\', '/')
$faSolidUrl = 'file:///' + ("$fa\fa-solid-900.ttf" -replace '\\', '/')
$faBrandsUrl = 'file:///' + ("$fa\fa-brands-400.ttf" -replace '\\', '/')
$page = @"
<!doctype html>
<html><head><meta charset="utf-8"><style>
@font-face { font-family: 'Lato'; font-weight: 700; src: url('$latoUrl'); }
@font-face { font-family: 'FASolid'; font-weight: 900; src: url('$faSolidUrl'); }
@font-face { font-family: 'FABrands'; font-weight: 400; src: url('$faBrandsUrl'); }
.icon { display: flex; align-items: center; justify-content: center; color: #f6ecd0; line-height: 1; }
html, body { margin: 0; padding: 0; background: transparent; width: ${pageW}px; height: ${pageH}px; overflow: hidden; }
.cell { position: absolute; overflow: hidden; }
.cell svg { display: block; }
.box { position: absolute; left: 0; top: 0; box-sizing: border-box; }
.badge { display: flex; align-items: center; justify-content: center; font-family: 'Lato'; font-weight: 700; padding-top: 1px; }
</style></head><body>
$($html.ToString())</body></html>
"@
$pageFile = "$work\parts.html"
[IO.File]::WriteAllText($pageFile, $page, (New-Object Text.UTF8Encoding $false))

$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }
$shot = "$work\parts.png"
if (Test-Path $shot) { Remove-Item $shot -Force }
# (--disable-lcd-text: grey edges on the badges' letters, not the screen's red and blue ones)
$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', '--disable-lcd-text',
	'--default-background-color=00000000', "--window-size=$pageW,$pageH", "--user-data-dir=$work\edge-profile", '--no-first-run',
	'--allow-file-access-from-files', '--virtual-time-budget=4000', "--screenshot=$shot", ('file:///' + ($pageFile -replace '\\', '/'))) -PassThru -Wait -WindowStyle Hidden
if (-not (Test-Path $shot)) { throw "Edge did not write $shot (exit $($p.ExitCode))" }

# --- cut the parts out (the old ones go first: a part no longer drawn must not stay behind)
Get-ChildItem $art -Filter *.png | Remove-Item -Force
$sheet = [Drawing.Bitmap]::FromFile($shot)
try {
	if ($sheet.Width -lt $pageW -or $sheet.Height -lt $pageH) { throw "the picture is $($sheet.Width)x$($sheet.Height), the page ${pageW}x${pageH}" }
	foreach ($c in $cells) {
		$part = $sheet.Clone((New-Object Drawing.Rectangle $c.x, $c.y, $c.w, $c.h), [Drawing.Imaging.PixelFormat]::Format32bppArgb)
		$part.Save("$art\$($c.name).png", [Drawing.Imaging.ImageFormat]::Png)
		$part.Dispose()
	}
} finally { $sheet.Dispose() }

# --- the styles: one per size (OTClient's states each name their picture)
$o = New-Object Text.StringBuilder
[void]$o.AppendLine('// Lunaris Client: the framed look''s parts at four sizes (S, M, L, XL = 1, 1.25, 1.5, 2 times the 1280 x 800 layout).')
[void]$o.AppendLine('// MADE BY deploy/ltc/uiart/render.ps1 - do not edit by hand. The launch screens choose the size by the window''s size')
[void]$o.AppendLine('// (modules/client_launch/ui.lua); each picture is drawn for its exact height, so it stays sharp.')
# the fonts' sizes at S, scaled and rounded as modules/client_launch/ui.lua does (LunarisUi.px), so text measured there
# is the text drawn here
$fontBase = @{ button = 15; pill = 21; band = 19 }
foreach ($s in $steps) {
	$k = $s.name; $bh = $s.button; $edgeW = $s.buttonRadius + 3
	$f = @{ button = (Rnd ($fontBase.button * $s.u)); pill = (Rnd ($fontBase.pill * $s.u)); band = (Rnd ($fontBase.band * $s.u)) }
	foreach ($kind in 'gold', 'navy') {
		$color = $(if ($kind -eq 'gold') { '#2b1d08' } else { '#f6ecd0' })
		$off = $(if ($kind -eq 'gold') { '#4a4436' } else { '#7f86a6' })
		$title = (Get-Culture).TextInfo.ToTitleCase($kind)
		[void]$o.AppendLine('')
		[void]$o.AppendLine("LunarisUi${title}Button$k < UIButton")
		[void]$o.AppendLine("  height: $bh")
		[void]$o.AppendLine("  image-source: /images/lunaris/ui/btn_${kind}_$bh")
		[void]$o.AppendLine("  image-border: $edgeW")
		[void]$o.AppendLine('  ttf-font: lato-bold')
		[void]$o.AppendLine("  ttf-font-size: $($f.button)")
		[void]$o.AppendLine("  color: $color")
		[void]$o.AppendLine('  text-align: center')
		[void]$o.AppendLine('  text-offset: 0 0')
		[void]$o.AppendLine('  $hover !disabled:')
		[void]$o.AppendLine("    image-source: /images/lunaris/ui/btn_${kind}_hover_$bh")
		[void]$o.AppendLine('  $pressed:')
		[void]$o.AppendLine("    image-source: /images/lunaris/ui/btn_${kind}_pressed_$bh")
		[void]$o.AppendLine('    text-offset: 0 1')
		[void]$o.AppendLine('  $disabled:')
		[void]$o.AppendLine("    image-source: /images/lunaris/ui/btn_${kind}_disabled_$bh")
		[void]$o.AppendLine("    color: $off")
	}
	[void]$o.AppendLine('')
	[void]$o.AppendLine("LunarisUiPill$k < UILabel")
	[void]$o.AppendLine("  height: $($s.pill)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/pill_$($s.pill)")
	[void]$o.AppendLine("  image-border-left: $([int]($s.pill / 2) + 1)")
	[void]$o.AppendLine("  image-border-right: $([int]($s.pill / 2) + 1)")
	[void]$o.AppendLine("  image-border-top: $([int]($s.pill / 4))")
	[void]$o.AppendLine("  image-border-bottom: $([int]($s.pill / 4))")
	[void]$o.AppendLine('  ttf-font: marcellus-sc')
	[void]$o.AppendLine("  ttf-font-size: $($f.pill)")
	[void]$o.AppendLine('  color: #f6ecd0')
	[void]$o.AppendLine('  text-align: center')
	[void]$o.AppendLine('  phantom: true')
	[void]$o.AppendLine('')
	[void]$o.AppendLine("LunarisUiBand$k < UILabel")
	[void]$o.AppendLine("  height: $($s.band)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/band_$($s.band)")
	[void]$o.AppendLine("  image-border-left: $($s.cap)")
	[void]$o.AppendLine("  image-border-right: $($s.cap)")
	[void]$o.AppendLine('  image-border-top: 2')
	[void]$o.AppendLine('  image-border-bottom: 2')
	[void]$o.AppendLine('  ttf-font: marcellus-sc')
	[void]$o.AppendLine("  ttf-font-size: $($f.band)")
	[void]$o.AppendLine('  color: #f6ecd0')
	[void]$o.AppendLine('  text-align: center')
	[void]$o.AppendLine('  phantom: true')
	[void]$o.AppendLine('')
	[void]$o.AppendLine("LunarisUiCard$k < UIWidget")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/card_$k")
	[void]$o.AppendLine("  image-border: $($s.cardRadius + $s.cardBorder + 2)")
	[void]$o.AppendLine('')
	[void]$o.AppendLine("LunarisUiTrack$k < UIWidget")
	[void]$o.AppendLine("  height: $($s.track)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/track_$($s.track)")
	[void]$o.AppendLine("  image-border-left: $([int]($s.track / 2) + 1)")
	[void]$o.AppendLine("  image-border-right: $([int]($s.track / 2) + 1)")
	[void]$o.AppendLine("  image-border-top: $([int]($s.track / 4))")
	[void]$o.AppendLine("  image-border-bottom: $([int]($s.track / 4))")
	[void]$o.AppendLine('  phantom: true')
	[void]$o.AppendLine('')
	# a text field: Lato at the body size, the text in the middle of its height
	$fieldFont = Rnd (14 * $s.u); $padX = Rnd (10 * $s.u); $padY = [int][Math]::Floor(($s.button - (Rnd ($fieldFont * 1.2))) / 2)
	[void]$o.AppendLine("LunarisUiField$k < UITextEdit")
	[void]$o.AppendLine("  height: $($s.button)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/field_$($s.button)")
	[void]$o.AppendLine("  image-border: $($s.fieldRadius + 3)")
	[void]$o.AppendLine('  ttf-font: lato-bold')
	[void]$o.AppendLine("  ttf-font-size: $fieldFont")
	[void]$o.AppendLine('  color: #eef1fb')
	[void]$o.AppendLine("  padding: $padY $padX $padY $padX")
	[void]$o.AppendLine('  selection-color: #ffffff')
	[void]$o.AppendLine('  selection-background-color: #4a548c')
	[void]$o.AppendLine('  text-align: left')
	[void]$o.AppendLine('  $focus:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/field_focus_$($s.button)")
	[void]$o.AppendLine('')
	# the check box: the box at the left, in the middle of the height, the words after it
	$checkFont = Rnd (14 * $s.u); $checkH = [Math]::Max($s.check, (Rnd ($checkFont * 1.3)))
	[void]$o.AppendLine("LunarisUiCheck$k < UICheckBox")
	[void]$o.AppendLine("  height: $checkH")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/check_$k")
	[void]$o.AppendLine("  image-rect: 0 $([int][Math]::Floor(($checkH - $s.check) / 2)) $($s.check) $($s.check)")
	[void]$o.AppendLine('  ttf-font: lato-bold')
	[void]$o.AppendLine("  ttf-font-size: $checkFont")
	[void]$o.AppendLine('  color: #dfe4f6')
	[void]$o.AppendLine('  text-align: left')
	[void]$o.AppendLine("  text-offset: $($s.check + (Rnd (10 * $s.u))) 0")
	[void]$o.AppendLine('  $hover !checked:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/check_hover_$k")
	[void]$o.AppendLine('  $checked:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/check_on_$k")
	[void]$o.AppendLine('')
	# a square navy button with an icon in its middle (the icon is set per button: icon-source)
	[void]$o.AppendLine("LunarisUiIconButton$k < UIButton")
	[void]$o.AppendLine("  size: $($s.button) $($s.button)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/btn_navy_$($s.button)")
	[void]$o.AppendLine("  image-border: $edgeW")
	[void]$o.AppendLine('  icon-align: center')
	[void]$o.AppendLine('  icon-color: #ffffff')
	[void]$o.AppendLine('  $hover !disabled:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/btn_navy_hover_$($s.button)")
	[void]$o.AppendLine('  $pressed:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/btn_navy_pressed_$($s.button)")
	[void]$o.AppendLine('  $disabled:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/btn_navy_disabled_$($s.button)")
	[void]$o.AppendLine('    icon-color: #ffffff66')
	[void]$o.AppendLine('')
	# a character's row: chosen ($focus, kept while the list has the focus) gold; the mouse over it, brighter
	[void]$o.AppendLine("LunarisUiRow$k < UIWidget")
	[void]$o.AppendLine("  height: $($s.row)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/row_$($s.row)")
	[void]$o.AppendLine("  image-border: $($s.rowRadius + 3)")
	[void]$o.AppendLine('  focusable: true')
	[void]$o.AppendLine('  $hover !on:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/row_hover_$($s.row)")
	[void]$o.AppendLine('  $on:')
	[void]$o.AppendLine("    image-source: /images/lunaris/ui/row_on_$($s.row)")
	[void]$o.AppendLine('')
	[void]$o.AppendLine("LunarisUiBar$k < UIWidget")
	[void]$o.AppendLine("  height: $($s.bar)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/bar_$($s.bar)")
	[void]$o.AppendLine('  image-border-left: 2')
	[void]$o.AppendLine('  image-border-right: 2')
	[void]$o.AppendLine('  image-border-top: 3')
	[void]$o.AppendLine('  image-border-bottom: 1')
	[void]$o.AppendLine('')
	[void]$o.AppendLine("LunarisUiFill$k < UIWidget")
	[void]$o.AppendLine("  height: $($s.track - 2)")
	[void]$o.AppendLine("  image-source: /images/lunaris/ui/fill_$($s.track - 2)")
	[void]$o.AppendLine("  image-border-left: $([int](($s.track - 2) / 2) + 1)")
	[void]$o.AppendLine("  image-border-right: $([int](($s.track - 2) / 2) + 1)")
	[void]$o.AppendLine("  image-border-top: $([int](($s.track - 2) / 4))")
	[void]$o.AppendLine("  image-border-bottom: $([int](($s.track - 2) / 4))")
	[void]$o.AppendLine('  phantom: true')
}
[IO.File]::WriteAllText($stylesFile, $o.ToString().Replace("`r`n", "`n"), (New-Object Text.UTF8Encoding $false))

# --- the sizes, for the layout in Lua
$l = New-Object Text.StringBuilder
[void]$l.AppendLine('-- MADE BY deploy/ltc/uiart/render.ps1 - do not edit by hand: the pixel sizes of the framed parts at each size step')
[void]$l.AppendLine('-- (data/images/lunaris/ui, data/styles/42-lunaris-ui.otui). Used by modules/client_launch/ui.lua.')
[void]$l.AppendLine('LunarisUiSteps = {')
foreach ($s in $steps) {
	[void]$l.AppendLine(("	{{ name = '{0}', u = {1}, button = {2}, pill = {3}, band = {4}, cap = {5}, cardRadius = {6}, cardBorder = {7}, corner = {8}, badgeW = {9}, badgeH = {10}, track = {11}, check = {12}, bar = {13}, icon = {14}, dot = {15}, row = {16} }}," -f $s.name, (Px $s.u), $s.button, $s.pill, $s.band, $s.cap, $s.cardRadius, $s.cardBorder, $s.corner, $s.badgeW, $s.badgeH, $s.track, $s.check, $s.bar, $s.icon, ($s.dot + 8), $s.row))
}
[void]$l.AppendLine('}')
[void]$l.AppendLine('-- the card''s shadow picture (card_shadow, framed by 64): how far it reaches past the card on each side')
[void]$l.AppendLine('LunarisUiShadow = { left = 52, top = 46, right = 52, bottom = 58, border = 64 }')
[IO.File]::WriteAllText($stepsFile, $l.ToString().Replace("`r`n", "`n"), (New-Object Text.UTF8Encoding $false))

$oxipng = "$R\tools\oxipng\oxipng.exe"
if (Test-Path $oxipng) {
	& $oxipng -o 4 --strip safe -q @(Get-ChildItem $art -Filter *.png | ForEach-Object { $_.FullName })
} else {
	Write-Warning 'tools\oxipng\oxipng.exe is missing: the PNGs were not shrunk'
}
$files = @(Get-ChildItem $art -Filter *.png)
"{0} parts, {1:N0} KB in {2}" -f $files.Count, (($files | Measure-Object Length -Sum).Sum / 1KB), $art
"styles: $stylesFile"
"sizes: $stepsFile"
