# Antirra Grayhound's boss card (S1b, 2026-10-07; D80): the inset (inset.php, needs S1's outfit renderer on port 7390),
# then card.html shot by headless Edge at 1x (card.png, 568 x 692, CipSoft's card size) and 2x (card-2x.png).
#   powershell -ExecutionPolicy Bypass -File deploy\marketing\cards\antirra-grayhound\make-card.ps1
# Nothing is downloaded; Edge runs with its own throwaway profile under logs\cards.
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$php = Join-Path $R 'tools\php\php.exe'
& $php (Join-Path $PSScriptRoot 'inset.php') --mark-frame 8
if ($LASTEXITCODE -ne 0) { throw 'inset.php failed' }
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found' }
$work = Join-Path $R 'logs\cards'
New-Item -ItemType Directory -Force $work | Out-Null
$uri = 'file:///' + ((Join-Path $PSScriptRoot 'card.html') -replace '\\', '/')
foreach ($s in 1, 2) {
	$name = if ($s -eq 1) { 'card.png' } else { 'card-2x.png' }
	$shot = Join-Path $PSScriptRoot $name
	if (Test-Path $shot) { Remove-Item $shot -Force }
	$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--hide-scrollbars', "--force-device-scale-factor=$s",
		'--window-size=568,692', "--user-data-dir=$(Join-Path $work 'edge-profile')", '--no-first-run', '--allow-file-access-from-files',
		'--virtual-time-budget=4000', "--screenshot=$shot", $uri) -PassThru -Wait -WindowStyle Hidden
	if (-not (Test-Path $shot)) { throw "Edge did not write $shot (exit $($p.ExitCode))" }
	"$name written"
}
