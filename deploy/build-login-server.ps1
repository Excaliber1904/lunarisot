# Builds the client login server (opentibiabr/login-server, source in login-server-src\, not in git) with TibiaOT's
# changes: copies deploy\login-server-overrides\ over the source, runs the Go tests, then builds
#   login-server\login-server.exe             (local Windows server; stop it first with STOP-SERVER.bat or stop-all)
#   deploy\bundle\login-server\login-server   (Linux amd64, shipped by build-bundle.ps1 to the VPS)
#   powershell -ExecutionPolicy Bypass -File deploy\build-login-server.ps1 [-SkipWindows]
# It never downloads (GOPROXY=off): the libraries are the ones go.mod/go.sum in the overrides name, from Go's module cache;
# a missing one stops the build (updating them is a download the owner approves first).
param([switch]$SkipWindows)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$src = "$R\login-server-src"
$go = "$R\tools\go\bin\go.exe"
if (-not (Test-Path "$src\src\main.go")) { throw "login-server-src\ is missing (opentibiabr/login-server source)" }

robocopy "$PSScriptRoot\login-server-overrides" $src /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }

Push-Location $src
try {
	# never a download of its own (owner rule: every download is asked first, with its source, files and size): the
	# libraries come from Go's module cache only, and Go never fetches a toolchain
	$env:GOPROXY = 'off'; $env:GOTOOLCHAIN = 'local'; $env:GOFLAGS = '-mod=readonly'
	$env:CGO_ENABLED = '0'
	$ErrorActionPreference = 'Continue'
	& $go list -deps -test ./src/... | Out-Null
	$listed = $LASTEXITCODE -eq 0
	$ErrorActionPreference = 'Stop'
	if (-not $listed) { throw 'a library is missing from the Go module cache: this build never downloads; ask the owner first (source, files, size), then fetch it with go mod download' }
	& $go test ./src/...
	if ($LASTEXITCODE -ne 0) { throw 'login server tests failed' }
	if (-not $SkipWindows) {
		$env:GOOS = 'windows'; $env:GOARCH = 'amd64'
		& $go build -ldflags '-s -w' -o "$R\login-server\login-server.exe" ./src/
		if ($LASTEXITCODE -ne 0) { throw 'Windows build failed' }
	}
	$env:GOOS = 'linux'; $env:GOARCH = 'amd64'
	New-Item -ItemType Directory -Force "$PSScriptRoot\bundle\login-server" | Out-Null
	& $go build -ldflags '-s -w' -o "$PSScriptRoot\bundle\login-server\login-server" ./src/
	if ($LASTEXITCODE -ne 0) { throw 'Linux build failed' }
} finally {
	Remove-Item Env:GOOS, Env:GOARCH, Env:CGO_ENABLED, Env:GOPROXY, Env:GOTOOLCHAIN, Env:GOFLAGS -ErrorAction SilentlyContinue
	Pop-Location
}
Write-Host $(if ($SkipWindows) { 'Built the login server (Linux).' } else { 'Built the login server (Windows and Linux).' })
