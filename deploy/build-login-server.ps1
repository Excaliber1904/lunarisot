# Builds the client login server (opentibiabr/login-server, source in login-server-src\, not in git) with TibiaOT's
# changes: copies deploy\login-server-overrides\ over the source, runs the Go tests, then builds
#   login-server\login-server.exe             (local Windows server; stop it first with STOP-SERVER.bat or stop-all)
#   deploy\bundle\login-server\login-server   (Linux amd64, shipped by build-bundle.ps1 to the VPS)
#   powershell -ExecutionPolicy Bypass -File deploy\build-login-server.ps1 [-SkipWindows]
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
	$env:CGO_ENABLED = '0'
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
	Remove-Item Env:GOOS, Env:GOARCH, Env:CGO_ENABLED -ErrorAction SilentlyContinue
	Pop-Location
}
Write-Host 'Built the login server (Windows and Linux).'
