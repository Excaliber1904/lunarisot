# moonart/render.ps1 - builds the website's night scene (owner, 2026-10-02; deploy/WEBSITE-PLAN.md "Polish"):
#   1. moon.php    the moon pictures (website/images/lunaris/moon/moon-<size>.webp/png)
#   2. scene.php   the sky layers (stars, twinkling stars, Milky Way) and the moonlit clouds (SVG, served as they are)
#   3. land.php    the landscape painting as SVG (2560 x 1440, sky transparent), then rendered ONCE here by headless
#                  Edge and turned into land.webp by PHP's GD, so visitors get one light picture and their browser never
#                  runs the painting's filters
#   4. brand.php   the logo's small pictures from the new moon (favicons, the home-screen icon), and share.html
#                  rendered by headless Edge into the share picture (templates/tibiacom/images/lunaris/share.png)
#
#   powershell -ExecutionPolicy Bypass -File tools\moonart\render.ps1 [-Only land] [-Seed 1212]
#
# Nothing is downloaded; everything is drawn from our own code. Re-run after changing any of the three scripts.
param(
	[ValidateSet('all', 'moon', 'scene', 'land', 'brand')]
	[string]$Only = 'all',
	[int]$Seed = 1212,
	[int]$Quality = 82
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = Join-Path $R 'tools\php\php.exe'
if (-not (Test-Path $php)) { $php = 'C:\Users\svega\TibiaOT\tools\php\php.exe' } # a worktree has no PHP of its own
$out = Join-Path $R 'website\images\lunaris'
$work = Join-Path $R 'logs\moonart'
New-Item -ItemType Directory -Force $work, "$out\moon", "$out\scene" | Out-Null

if ($Only -in 'all', 'moon') {
	& $php -d memory_limit=1024M (Join-Path $PSScriptRoot 'moon.php') "$out\moon" --seed $Seed
}
if ($Only -in 'all', 'scene') {
	& $php (Join-Path $PSScriptRoot 'scene.php') "$out\scene" --seed $Seed
}
if ($Only -in 'all', 'land') {
	$svg = Join-Path $work 'land.svg'
	$png = Join-Path $work 'land.png'
	& $php (Join-Path $PSScriptRoot 'land.php') $svg --seed $Seed
	$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
		Where-Object { Test-Path $_ } | Select-Object -First 1
	if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }
	$edgeProfile = Join-Path $work 'edge-profile'
	if (Test-Path $png) { Move-Item $png "$png.old" -Force }
	$uri = 'file:///' + ($svg -replace '\\', '/')
	$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
		'--default-background-color=00000000', '--window-size=2560,1440', "--user-data-dir=$edgeProfile", '--no-first-run',
		'--virtual-time-budget=4000', "--screenshot=$png", $uri) -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $png)) { throw "Edge did not write $png (exit $($p.ExitCode))" }
	$code = @'
$src = imagecreatefrompng($argv[1]);
imagealphablending($src, false);
imagesavealpha($src, true);
imagewebp($src, $argv[2], (int)$argv[3]);
printf("land.webp: %d x %d, %.1f KB\n", imagesx($src), imagesy($src), filesize($argv[2]) / 1024);
'@
	$tmp = Join-Path $work 'towebp.php'
	[IO.File]::WriteAllText($tmp, "<?php`n" + $code, (New-Object Text.UTF8Encoding $false))
	& $php $tmp $png "$out\scene\land.webp" $Quality
}
if ($Only -in 'all', 'brand') {
	& $php (Join-Path $PSScriptRoot 'brand.php') (Join-Path $R 'website')
	$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
		Where-Object { Test-Path $_ } | Select-Object -First 1
	if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }
	$share = Join-Path $R 'website\templates\tibiacom\images\lunaris\share.png'
	$shot = Join-Path $work 'share.png'
	if (Test-Path $shot) { Move-Item $shot "$shot.old" -Force }
	$uri = 'file:///' + ((Join-Path $PSScriptRoot 'share.html') -replace '\\', '/')
	$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
		'--window-size=1200,630', "--user-data-dir=$(Join-Path $work 'edge-profile')", '--no-first-run', '--allow-file-access-from-files',
		'--virtual-time-budget=4000', "--screenshot=$shot", $uri) -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $shot)) { throw "Edge did not write $shot (exit $($p.ExitCode))" }
	$code = @'
$src = imagecreatefrompng($argv[1]);
imagepng($src, $argv[2], 9);
printf("share.png: %d x %d, %.1f KB\n", imagesx($src), imagesy($src), filesize($argv[2]) / 1024);
'@
	$tmp = Join-Path $work 'topng.php'
	[IO.File]::WriteAllText($tmp, "<?php`n" + $code, (New-Object Text.UTF8Encoding $false))
	& $php $tmp $shot $share
}
