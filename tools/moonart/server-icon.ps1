# moonart/server-icon.ps1 - the Discord server icon (2026-10-05; deploy/marketing/discord/server-icon/SOURCES.txt):
#   1. server_icon_finish.php   the AI painting without the white corners the model drew, at full size (the master)
#   2. server-icon-name.html    "LunarisOT" straight above the moon in the logo's gold, shot by headless Edge at full size
#   3. server_icon_finish.php   that picture scaled to 1024 and 512 (deploy/marketing/discord/server-icon/)
#   4. server-icon-preview.html both icons where Discord shows them (logs/discord-icon/preview.png)
#
#   powershell -ExecutionPolicy Bypass -File tools\moonart\server-icon.ps1 [-Font 188] [-Baseline 432] [-Shift 172] [-Guide]
#
# The defaults are the owner's icon (2026-10-05): the largest name that stays 60 px inside Discord's circle (176 px was
# tried too: harder to read at 80 px). -Guide only shoots step 2 with Discord's circle and the letters' box drawn on it
# (logs/discord-icon/guide.png). The painting (logs/discord-icon/howl-raw-2048.png) stays on this PC; nothing is downloaded.
param(
	[double]$Font = 188,
	[double]$Baseline = 432,
	[double]$Shift = 172,
	[switch]$Guide,
	[string]$Raw = 'logs\discord-icon\howl-raw-2048.png',
	[string]$Out = 'deploy\marketing\discord\server-icon'
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $R
$php = Join-Path $R 'tools\php\php.exe'
$work = Join-Path $R 'logs\discord-icon'
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }

function Shoot([string]$page, [string]$query, [int]$w, [int]$h, [double]$scale, [string]$png) {
	if (Test-Path $png) { Remove-Item $png }
	$uri = 'file:///' + ((Join-Path $PSScriptRoot $page) -replace '\\', '/') + '?' + $query
	$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars',
		"--force-device-scale-factor=$scale", "--window-size=$w,$h", "--user-data-dir=$(Join-Path $work 'edge-profile')",
		'--no-first-run', '--allow-file-access-from-files', '--virtual-time-budget=6000', "--screenshot=$png", $uri) -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $png)) { throw "Edge did not write $png (exit $($p.ExitCode))" }
}

# 1. The master: the model's white corners painted over in the night's colour, 4 px of edge line trimmed.
$master = "$work\options\howl-master.png"
if (-not (Test-Path $master)) {
	& $php -d memory_limit=2048M (Join-Path $PSScriptRoot 'server_icon_finish.php') $Raw "$work\options" howl --fill-corners --trim=4 --master
	if ($LASTEXITCODE) { throw 'server_icon_finish.php failed' }
}

# 2. The name above the moon.
$q = 'bg=' + [uri]::EscapeDataString('../../logs/discord-icon/options/howl-master.png') + "&s=2040&f=$Font&y=$Baseline&dy=$Shift"
if ($Guide) {
	Shoot 'server-icon-name.html' "$q&debug=1" 2040 2040 1 "$work\guide.png"
	Write-Host "guide: $work\guide.png"
	return
}
Shoot 'server-icon-name.html' $q 2040 2040 1 "$work\howl-name-2040.png"

# 3. The sizes for Discord: with the name, and the painting alone.
New-Item -ItemType Directory -Force $Out | Out-Null
& $php -d memory_limit=1024M (Join-Path $PSScriptRoot 'server_icon_finish.php') "$work\howl-name-2040.png" $Out lunarisot-server-icon
if ($LASTEXITCODE) { throw 'server_icon_finish.php failed' }
& $php -d memory_limit=1024M (Join-Path $PSScriptRoot 'server_icon_finish.php') $master $Out lunarisot-server-icon-plain
if ($LASTEXITCODE) { throw 'server_icon_finish.php failed' }

# 4. Where Discord shows them, side by side.
$o = { param($n, $f) 'o=' + [uri]::EscapeDataString("$n|../../$($f -replace '\\', '/')") }
$q = (& $o 'With the Name' "$Out\lunarisot-server-icon-1024.png") + '&' + (& $o 'Without the Name' "$Out\lunarisot-server-icon-plain-1024.png") +
	'&a=' + [uri]::EscapeDataString('../../deploy/marketing/discord/avatar/lunarisot-admin-avatar-512.png')
Shoot 'server-icon-preview.html' $q 1112 1060 2 "$work\preview.png"
Write-Host "preview: $work\preview.png"
