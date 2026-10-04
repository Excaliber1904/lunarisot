# wheelart/render.ps1 - draws the Lunaris Client's Wheel of Destiny art (wheel chat, D52): wheel.php writes the SVG
# layers, headless Edge renders each one (as the website's art, tools/moonart/render.ps1), oxipng shrinks the PNGs
# without loss (the phone app keeps all art in memory). Nothing is downloaded; everything is drawn from our own code.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\wheelart\render.ps1 [-Looks a] [-Sizes 523,431,361]
# Output: deploy\ltc\client\data\images\lunaris\wheel\<look>\{base,lines,sheet,deco}_<size>.png, the glyphs and gems
# (wheel\icons_<cell>.png, wheel\gems_<cell>.png) and the layouts deploy\ltc\client\modules\game_wheel\wheel_geometry_<size>.lua
# and wheel_icons.lua. Work files: logs\wheelart.
param([string]$Looks = 'a', [string]$Sizes = '523,431,361')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$php = "$R\tools\php\php.exe"
$work = "$R\logs\wheelart"
$art = "$R\deploy\ltc\client\data\images\lunaris\wheel"
$module = "$R\deploy\ltc\client\modules\game_wheel"
New-Item -ItemType Directory -Force $work | Out-Null
$lookList = @($Looks -split ',' | Where-Object { $_ })
$sizeList = @($Sizes -split ',' | Where-Object { $_ } | ForEach-Object { [int]$_ })

# the hub's moon: the sharp one, drawn by tools/moonart/moon.php at its 2048 px master (the owner's request, 2026-10-03:
# "update the moon to the best version we got now"); about a minute, kept in the work folder for later runs
$moonDir = "$work\moon"
if (-not (Test-Path "$moonDir\moon-512.png")) {
	& $php -d memory_limit=3G "$R\tools\moonart\moon.php" $moonDir --master 2048 --sizes 512
	if ($LASTEXITCODE -ne 0 -or -not (Test-Path "$moonDir\moon-512.png")) { throw 'moon.php failed' }
}
& $php "$PSScriptRoot\wheel.php" $work --look ($lookList -join ',') --sizes ($sizeList -join ',') --moon "$moonDir\moon-512.png"
if ($LASTEXITCODE -ne 0) { throw 'wheel.php failed' }
& $php "$PSScriptRoot\icons.php" $work
if ($LASTEXITCODE -ne 0) { throw 'icons.php failed' }

$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }
$edgeProfile = "$work\edge-profile"
function Render([string]$svg, [string]$png, [int]$w, [int]$h) {
	if (Test-Path $png) { Remove-Item $png -Force }
	$uri = 'file:///' + ($svg -replace '\\', '/')
	$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
		'--default-background-color=00000000', "--window-size=$w,$h", "--user-data-dir=$edgeProfile", '--no-first-run',
		'--allow-file-access-from-files', '--virtual-time-budget=3000', "--screenshot=$png", $uri) -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $png)) { throw "Edge did not write $png (exit $($p.ExitCode))" }
}

foreach ($look in $lookList) {
	New-Item -ItemType Directory -Force "$art\$look" | Out-Null
	foreach ($S in $sizeList) {
		foreach ($layer in 'base', 'lines') {
			Render "$work\$layer-$look-$S.svg" "$art\$look\${layer}_$S.png" $S $S
		}
		# the plate for the colour-blind palette
		Render "$work\basecb-$look-$S.svg" "$art\$look\base_cb_$S.png" $S $S
		foreach ($layer in 'sheet', 'deco') {
			$wh = (Get-Content "$work\$layer-$look-$S.size") -split ' '
			Render "$work\$layer-$look-$S.svg" "$art\$look\${layer}_$S.png" ([int]$wh[0]) ([int]$wh[1])
		}
	}
}
foreach ($S in $sizeList) {
	Copy-Item "$work\wheel_geometry_$S.lua" "$module\wheel_geometry_$S.lua" -Force
}
# the glyphs (one sheet per size, the same for every look)
foreach ($cell in 32, 26, 22, 18, 16, 15, 12) {
	$wh = (Get-Content "$work\icons-$cell.size") -split ' '
	Render "$work\icons-$cell.svg" "$art\icons_$cell.png" ([int]$wh[0]) ([int]$wh[1])
}
# the slice icons' orbs and the dedication badges
foreach ($sheet in @(@('orbs', 32), @('orbs', 26), @('orbs', 22), @('orbs', 20), @('orbs', 18), @('orbs', 15), @('badges', 10), @('badges', 9), @('badges', 8))) {
	$wh = (Get-Content "$work\$($sheet[0])-$($sheet[1]).size") -split ' '
	Render "$work\$($sheet[0])-$($sheet[1]).svg" "$art\$($sheet[0])_$($sheet[1]).png" ([int]$wh[0]) ([int]$wh[1])
}
# the gems (grey, tinted in the client)
foreach ($cell in 64, 44, 30) {
	$wh = (Get-Content "$work\gems-$cell.size") -split ' '
	Render "$work\gems-$cell.svg" "$art\gems_$cell.png" ([int]$wh[0]) ([int]$wh[1])
}
Copy-Item "$work\wheel_icons.lua" "$module\wheel_icons.lua" -Force
# the top bar's button and its badge (beside the other Lunaris pictures)
Render "$work\button.svg" "$R\deploy\ltc\client\data\images\lunaris\wheel_button.png" 20 20
Render "$work\button-badge.svg" "$R\deploy\ltc\client\data\images\lunaris\wheel_button_badge.png" 20 20
$oxipng = "$R\tools\oxipng\oxipng.exe"
if (Test-Path $oxipng) {
	$files = @(Get-ChildItem "$art" -Recurse -Filter *.png | ForEach-Object { $_.FullName }) + @("$R\deploy\ltc\client\data\images\lunaris\wheel_button.png", "$R\deploy\ltc\client\data\images\lunaris\wheel_button_badge.png")
	& $oxipng -o 4 --strip safe -q @files
} else {
	Write-Warning 'tools\oxipng\oxipng.exe is missing: the PNGs were not shrunk'
}
Get-ChildItem $art -Recurse -Filter *.png | Group-Object { $_.Directory.Name } | ForEach-Object {
	"{0}: {1} files, {2:N0} KB" -f $_.Name, $_.Count, (($_.Group | Measure-Object Length -Sum).Sum / 1KB)
}
