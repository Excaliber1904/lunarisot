# deploy/marketing/banners/render.ps1 - draws LunarisOT's banners (launch kit, 2026-10-03): banner.html screenshot by
# headless Edge (the way tools/moonart/share.html is made), finished by finish.php (crop, PNG/JPEG, animated GIF).
#
#   powershell -ExecutionPolicy Bypass -File deploy\marketing\banners\render.ps1 [-Only 468x60,300x250] [-Variant pre|live|all]
#
# Writes deploy/marketing/banners/png/ (committed: the finished banners) and banners/work/ (screenshots, git-ignored).
# Nothing is downloaded; our own art and fonts only. Re-run after changing banner.html.
param(
	[string]$Only = '',
	[ValidateSet('pre', 'live', 'all')]
	[string]$Variant = 'all'
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $here))
$php = Join-Path $R 'tools\php\php.exe'
$out = Join-Path $here 'png'
$work = Join-Path $here 'work'
New-Item -ItemType Directory -Force $out, $work | Out-Null
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }

# name, width, height, extra hash parameters, file type, animated frames (0 = still)
$specs = @(
	@('468x60', 468, 60, '', 'png', 3),
	@('728x90', 728, 90, '', 'png', 3),
	@('250x90', 250, 90, '', 'png', 0),
	@('300x250', 300, 250, '', 'png', 0),
	@('250x250', 250, 250, '', 'png', 0),
	@('125x125', 125, 125, '', 'png', 0),
	@('160x600', 160, 600, '', 'png', 0),
	@('x-header-1500x500', 1500, 500, 'big=x', 'jpg', 0),
	@('youtube-2560x1440', 2560, 1440, 'big=yt', 'jpg', 0),
	@('endcard-1280x720', 1280, 720, 'big=card', 'jpg', 0),
	@('logo-light-1200x300', 1200, 300, 'logo=light', 'png', 0),
	@('logo-dark-1200x300', 1200, 300, 'logo=dark', 'png', 0)
)
$pick = @($Only -split ',' | Where-Object { $_ }) # (PowerShell names ignore case: not $only, that is the parameter)
$variants = if ($Variant -eq 'all') { @('pre', 'live') } else { @($Variant) }
$page = 'file:///' + ((Join-Path $here 'banner.html') -replace '\\', '/')

function Shot([string]$hash, [int]$w, [int]$h, [string]$file, [bool]$alpha) {
	$ww = [Math]::Max($w, 800); $wh = [Math]::Max($h, 600)
	if (Test-Path $file) { Move-Item $file "$file.old" -Force }
	$args = @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', "--window-size=$ww,$wh",
		"--user-data-dir=$(Join-Path $work 'edge-profile')", '--no-first-run', '--allow-file-access-from-files',
		'--virtual-time-budget=5000', "--screenshot=$file", "$page#$hash")
	if ($alpha) { $args = @('--default-background-color=00000000') + $args }
	$p = Start-Process -FilePath $edge -ArgumentList $args -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $file)) { throw "Edge did not write $file (exit $($p.ExitCode))" }
}

foreach ($v in $variants) {
	foreach ($s in $specs) {
		$name, $w, $h, $extra, $type, $frames = $s
		if ($pick.Count -and $name -notin $pick) { continue }
		if ($v -eq 'live' -and $name -like 'logo-*') { continue } # the logo has no date
		$base = if ($v -eq 'live') { "lunarisot-$name-live" } else { "lunarisot-$name" }
		$hash = "w=$w&h=$h&v=$v" + $(if ($extra) { "&$extra" } else { '' })
		$alpha = $extra -like 'logo=*'
		$shot = Join-Path $work "$base.png"
		Shot $hash $w $h $shot $alpha
		& $php (Join-Path $here 'finish.php') png $shot $w $h (Join-Path $out "$base.$type") $(if ($alpha) { 'alpha' } else { '' })
		if ($frames -gt 0) {
			$files = @()
			for ($f = 1; $f -le $frames; $f++) {
				$fs = Join-Path $work "$base-f$f.png"
				Shot "$hash&f=$f" $w $h $fs $false
				$files += $fs
			}
			& $php (Join-Path $here 'finish.php') gif (Join-Path $out "$base.gif") 250 $w $h @files
		}
	}
}
