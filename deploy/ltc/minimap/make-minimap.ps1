# Makes the Lunaris Client's minimap from our own server map (client chat 2, 2026-10-07; the owner: the whole map on every
# floor from a character's first login, like RubinOT's client, from our own map, staff rooms and areas not yet open left
# off). tools\minimapgen writes CipSoft's static map files (minimap-*.bmp.lzma) for floors 0-15, which the client draws
# under what the character sees (deploy/ltc/cxx/c11-minimap-static-under-seen.diff). deploy\ltc\build-ltc.ps1 puts them in
# data\things\1511 in place of CipSoft's 15.11 ones; deploy\ltc\feasibility\deep-run.ps1 -Part minimap asks for the colours
# of squares (-At). The squares left off: deploy\ltc\minimap\hidden-areas.tsv.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\minimap\make-minimap.ps1 -Out <folder>
#   ... -At "x,y,z;x,y,z"    prints one "AT x,y,z square=<on our map> colour=<n> rgb=<r,g,b> items=..." line a square
#   ... -HiddenAreas <file>  the squares left off (default: hidden-areas.tsv beside this script; deploy\build-bundle.ps1
#                            passes the release's copy, made from deploy/release/release-list.json's stage)
#   ... -Client <folder>     the 15.11 client folder whose objects colour the map (default: the repository's client\;
#                            build-ltc.ps1 passes its -ClientDir, client chat 3)
# The custom maps count as the live server loads them (toggleMapCustom on: this PC since 2026-10-05, the VPS by the launch
# for the Almanac), whatever config.lua says on the PC that builds. The same map always gives the same files.
param([string]$Out = '', [string]$At = '', [string]$Client = '', [string]$HiddenAreas = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if (-not $Client) { $Client = "$R\client" }
if (-not $HiddenAreas) { $HiddenAreas = "$PSScriptRoot\hidden-areas.tsv" }
if (-not (Test-Path -LiteralPath $HiddenAreas -PathType Leaf)) { throw "no hidden-areas file at $HiddenAreas" }
$tool = "$R\tools\minimapgen"
$exe = "$tool\minimapgen.exe"

# the tool, built from its source when there is no exe or a source file is newer than it (Go from tools\go, its one
# library from tools\gopath: nothing is downloaded)
$newest = (Get-ChildItem $tool -File | Where-Object { $_.Extension -in '.go', '.mod', '.sum' } | Measure-Object LastWriteTime -Maximum).Maximum
if (-not (Test-Path $exe) -or (Get-Item $exe).LastWriteTime -lt $newest) {
	$saved = @{}
	foreach ($name in 'GOPATH', 'GOMODCACHE', 'GOPROXY', 'GOFLAGS', 'GOTOOLCHAIN', 'GOTELEMETRY') { $saved[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
	$env:GOPATH = "$R\tools\gopath"; $env:GOMODCACHE = "$R\tools\gopath\pkg\mod"; $env:GOPROXY = 'off'
	$env:GOFLAGS = '-mod=mod'; $env:GOTOOLCHAIN = 'local'; $env:GOTELEMETRY = 'off'
	Push-Location $tool
	try {
		& "$R\tools\go\bin\go.exe" build -o minimapgen.exe .
		if ($LASTEXITCODE -ne 0) { throw 'tools\minimapgen did not build' }
	} finally {
		Pop-Location
		foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name, $saved[$name], 'Process') }
	}
}

$world = "$R\server\data-otservbr-global\world"
foreach ($f in "$world\otservbr.otbm", "$Client\assets\catalog-content.json") {
	if (-not (Test-Path $f)) { throw "missing $f (the minimap is made from our map and the 15.11 client's objects)" }
}
if (-not $Out) { $Out = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-minimap' }
$env:MAPCUSTOM = '1'
$env:AT = $At
try {
	$lines = & $exe $world "$R\server\data-otservbr-global" "$Client\assets" $HiddenAreas $Out
	if ($LASTEXITCODE -ne 0) { throw "tools\minimapgen failed ($LASTEXITCODE)" }
} finally {
	$env:MAPCUSTOM = $null
	$env:AT = $null
}
if ($At) {
	$lines | Where-Object { $_ -like 'AT *' }
	return
}
$lines
