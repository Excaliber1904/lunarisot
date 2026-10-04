# deploy/marketing/banners/render.ps1 - draws LunarisOT's banners (launch kit, 2026-10-03): banner.html screenshot by
# headless Edge (the way tools/moonart/share.html is made), finished by finish.php (scale down, PNG, animated GIF).
#
#   powershell -ExecutionPolicy Bypass -File deploy\marketing\banners\render.ps1 [-Only 468x60,300x250] [-Variant pre|live|all]
#
# Quality (owner, 2026-10-03: "as high quality as possible ... the moon in particular"): every banner is drawn at twice
# its size and scaled down; the moon comes from a 2048 px drawing (tools/moonart/moon.php --master 2048, made once into
# banners/work/moon/); every picture is a lossless PNG, made smaller by oxipng (tools\oxipng, D53) without changing a
# pixel. Writes deploy/marketing/banners/png/ (committed: the finished banners) and banners/work/ (git-ignored).
# Nothing is downloaded: the website's night scene (painted.webp, D61; its sources in website/images/lunaris/scene/
# SOURCES.txt), our own moon and our fonts. Re-run after changing banner.html or the website's scene.
param(
	[string]$Only = '',
	[ValidateSet('pre', 'live', 'all')]
	[string]$Variant = 'all'
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $here))
$php = Join-Path $R 'tools\php\php.exe'
$oxipng = Join-Path $R 'tools\oxipng\oxipng.exe'
$out = Join-Path $here 'png'
$work = Join-Path $here 'work'
$moonDir = Join-Path $work 'moon'
New-Item -ItemType Directory -Force $out, $work, $moonDir | Out-Null
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }

# the moon at 2048 px (about a minute, once; the same face as the website's moon)
if (-not (Test-Path (Join-Path $moonDir 'moon-2048.png'))) {
	& $php -d memory_limit=3G (Join-Path $R 'tools\moonart\moon.php') $moonDir --master 2048 --sizes 2048,1024
}

# name, width, height, extra hash parameters, animated frames (0 = still)
$specs = @(
	@('468x60', 468, 60, '', 3),
	@('728x90', 728, 90, '', 3),
	@('250x90', 250, 90, '', 0),
	@('300x250', 300, 250, '', 0),
	@('250x250', 250, 250, '', 0),
	@('125x125', 125, 125, '', 0),
	@('160x600', 160, 600, '', 0),
	@('x-header-1500x500', 1500, 500, 'big=x', 0),
	@('youtube-2560x1440', 2560, 1440, 'big=yt', 0),
	@('endcard-1280x720', 1280, 720, 'big=card', 0),
	@('avatar-1024', 1024, 1024, 'avatar=1', 0),
	@('logo-light-1200x300', 1200, 300, 'logo=light', 0),
	@('logo-dark-1200x300', 1200, 300, 'logo=dark', 0)
)
$pick = @($Only -split ',' | Where-Object { $_ }) # (PowerShell names ignore case: not $only, that is the parameter)
$variants = if ($Variant -eq 'all') { @('pre', 'live') } else { @($Variant) }
$page = 'file:///' + ((Join-Path $here 'banner.html') -replace '\\', '/')
$scale = 2

function Shot([string]$hash, [int]$w, [int]$h, [string]$file, [bool]$alpha) {
	$ww = [Math]::Max($w, 800); $wh = [Math]::Max($h, 600)
	if (Test-Path $file) { Move-Item $file "$file.old" -Force }
	$args = @('--headless=new', '--disable-gpu', '--hide-scrollbars', "--force-device-scale-factor=$scale", "--window-size=$ww,$wh",
		"--user-data-dir=$(Join-Path $work 'edge-profile')", '--no-first-run', '--allow-file-access-from-files',
		'--virtual-time-budget=6000', "--screenshot=$file", "$page#$hash")
	if ($alpha) { $args = @('--default-background-color=00000000') + $args }
	$p = Start-Process -FilePath $edge -ArgumentList $args -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $file)) { throw "Edge did not write $file (exit $($p.ExitCode))" }
}

$made = @()
foreach ($v in $variants) {
	foreach ($s in $specs) {
		$name, $w, $h, $extra, $frames = $s
		if ($pick.Count -and $name -notin $pick) { continue }
		if ($v -eq 'live' -and ($name -like 'logo-*' -or $name -like 'avatar-*')) { continue } # no date on them
		$base = if ($v -eq 'live') { "lunarisot-$name-live" } else { "lunarisot-$name" }
		$hash = "w=$w&h=$h&v=$v" + $(if ($extra) { "&$extra" } else { '' })
		$alpha = $extra -like 'logo=*'
		$shot = Join-Path $work "$base.png"
		Shot $hash $w $h $shot $alpha
		& $php (Join-Path $here 'finish.php') png $shot $w $h (Join-Path $out "$base.png") $(if ($alpha) { 'alpha' } else { 'opaque' }) $scale
		$made += Join-Path $out "$base.png"
		if ($frames -gt 0) {
			$files = @()
			for ($f = 1; $f -le $frames; $f++) {
				$fs = Join-Path $work "$base-f$f.png"
				Shot "$hash&f=$f" $w $h $fs $false
				$files += $fs
			}
			& $php (Join-Path $here 'finish.php') gif (Join-Path $out "$base.gif") 250 $w $h $scale @files
		}
	}
}
# the moon itself for the creator kit: 1024 px, see-through
if (-not $pick.Count -or 'moon-1024' -in $pick) {
	Copy-Item (Join-Path $moonDir 'moon-1024.png') (Join-Path $out 'lunarisot-moon-1024.png') -Force
	$made += Join-Path $out 'lunarisot-moon-1024.png'
}
# smaller files, the same pixels
if ((Test-Path $oxipng) -and $made.Count) {
	& $oxipng -q -o 4 --strip safe @made
	foreach ($m in $made) { '{0}: {1:N1} KB' -f (Split-Path -Leaf $m), ((Get-Item $m).Length / 1KB) }
}
