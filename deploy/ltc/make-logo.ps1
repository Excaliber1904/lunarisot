# The Lunaris Client's logo at every size it is shown (owner 2026-10-04: "a bit low quality when in full screen. Should be
# sharp and crisp"). One picture showed at every size: the graphics card shrank or stretched it, which looks soft. Now
# tools/moonart/wordmark.html?v=epic is shot by headless Edge at each width below into
# client/data/images/lunaris/wordmark/<width>.png, and the client shows the widest that fits pixel for pixel
# (modules/client_launch/ui.lua, U.logo). Also lunaris/logo.png (1080 px wide), the picture OTClient's own login window
# shows (deploy/ltc/fixes/login-screen-look.diff).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\make-logo.ps1
# The widths: 8 % apart from 288 (the logo in a 1020 x 644 window) to 1450 (wider than a 4K screen's), and 830, the
# logo's own width over a 2560-wide window (U.LOGO_W). Nothing is downloaded: our page and fonts, Edge on this PC,
# tools\oxipng to shrink the files without loss.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$widths = @(288, 311, 336, 363, 392, 423, 457, 494, 533, 576, 622, 672, 725, 783, 830, 846, 914, 987, 1066, 1151, 1243, 1342, 1450)
$lunaris = "$PSScriptRoot\client\data\images\lunaris"
$out = "$lunaris\wordmark"
$work = "$R\logs\moonart\wordmark"
New-Item -ItemType Directory -Force $out, $work | Out-Null
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }
$oxipng = "$R\tools\oxipng\oxipng.exe"
if (-not (Test-Path $oxipng)) { throw "tools\oxipng\oxipng.exe not found" }
$uri = 'file:///' + ("$R\tools\moonart\wordmark.html".Replace('\', '/')) + '?v=epic'
$invariant = [Globalization.CultureInfo]::InvariantCulture

# the page is 540 x 150: a width w is the page at w / 540 device pixels per pixel, height w * 150 / 540 rounded
function Shoot([int]$width, [string]$png) {
	$scale = ([double]$width / 540).ToString('R', $invariant)
	if (Test-Path $png) { [IO.File]::Delete($png) }
	$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars', "--force-device-scale-factor=$scale",
		'--default-background-color=00000000', '--window-size=540,150', "--user-data-dir=$work\edge-profile", '--no-first-run',
		'--allow-file-access-from-files', '--virtual-time-budget=4000', "--screenshot=$png", $uri) -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $png)) { throw "Edge did not write $png (exit $($p.ExitCode))" }
	$image = [Drawing.Image]::FromFile($png)
	$size = "$($image.Width) x $($image.Height)"
	$image.Dispose()
	$want = "$width x $([Math]::Floor($width * 150 / 540 + 0.5))"
	if ($size -ne $want) { throw "Edge drew $png at $size, not $want" }
}

# old pictures of widths no longer in the list go
$keep = @{}
foreach ($width in $widths) { $keep["$width.png"] = $true }
Get-ChildItem $out -Filter '*.png' | Where-Object { -not $keep.ContainsKey($_.Name) } | ForEach-Object { [IO.File]::Delete($_.FullName) }

foreach ($width in $widths) {
	$shot = "$work\$width.png"
	Shoot $width $shot
	Copy-Item $shot "$out\$width.png" -Force
}
Shoot 1080 "$work\logo.png"
Copy-Item "$work\logo.png" "$lunaris\logo.png" -Force
& $oxipng -o 4 --strip safe -q (@(Get-ChildItem $out -Filter '*.png' | ForEach-Object { $_.FullName }) + "$lunaris\logo.png")
if ($LASTEXITCODE -ne 0) { throw "oxipng failed (exit $LASTEXITCODE)" }
$files = @(Get-ChildItem $out -Filter '*.png')
'{0} sizes from {1} to {2} px wide, {3:N0} KB in all; logo.png {4:N0} KB' -f $files.Count, $widths[0], $widths[-1], (($files | Measure-Object Length -Sum).Sum / 1KB), ((Get-Item "$lunaris\logo.png").Length / 1KB)
