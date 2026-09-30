# Starts MariaDB, the Canary game server, the login server and the website (local test setup).
param([switch]$Client, [switch]$Browser)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
New-Item -ItemType Directory -Force "$R\logs" | Out-Null

function Test-Port([int]$port) {
	[bool](Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue)
}

function Wait-Port([int]$port, [string]$name, [int]$timeoutSec = 120) {
	$t = 0
	while (-not (Test-Port $port)) {
		if ($t -ge $timeoutSec) { throw "$name did not start listening on port $port within $timeoutSec s. Check $R\logs." }
		Start-Sleep 1; $t++
	}
	Write-Host "  $name is up (port $port)" -ForegroundColor Green
}

Write-Host "[1/4] MariaDB"
if (Test-Port 3306) {
	Write-Host "  already running"
} else {
	Start-Process -FilePath "$R\mariadb\bin\mariadbd.exe" `
		-ArgumentList "--defaults-file=`"$R\mariadb-data\my.ini`"", "--console" `
		-WindowStyle Minimized -RedirectStandardError "$R\logs\mariadb.log"
	Wait-Port 3306 'MariaDB' 60
}

Write-Host "[2/4] Canary game server"
if (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server\canary.exe" } | Select-Object -First 1) {
	Write-Host "  already running"
} else {
	# Output goes to logs\canary-<date>.log (watch it live with VIEW-SERVER-LOG.bat).
	# Stop with STOP-SERVER.bat, which saves players and houses before exiting.
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	Start-Process -FilePath "$R\server\canary.exe" -WorkingDirectory "$R\server" -WindowStyle Minimized `
		-RedirectStandardOutput "$R\logs\canary-$stamp.log" -RedirectStandardError "$R\logs\canary-$stamp.err.log"
	Wait-Port 7172 'Canary' 180
}

Write-Host "[3/4] Login server"
if (Test-Port 8088) {
	Write-Host "  already running"
} else {
	Start-Process -FilePath "$R\login-server\login-server.exe" -WorkingDirectory "$R\login-server" `
		-WindowStyle Minimized -RedirectStandardOutput "$R\logs\login-server.out.log" -RedirectStandardError "$R\logs\login-server.err.log"
	Wait-Port 8088 'Login server' 30
}

Write-Host "[4/4] Website (MyAAC)"
if (Test-Port 8080) {
	Write-Host "  already running"
} else {
	# PHP's built-in server is fine for local testing; use nginx + PHP-FPM when hosting publicly.
	Start-Process -FilePath "$R\tools\php\php.exe" `
		-ArgumentList '-S', '127.0.0.1:8080', '-t', "`"$R\website`"", "`"$R\setup\php-router.php`"" `
		-WorkingDirectory "$R\website" -WindowStyle Minimized `
		-RedirectStandardOutput "$R\logs\website.out.log" -RedirectStandardError "$R\logs\website.log"
	Wait-Port 8080 'Website' 30
}

Write-Host ""
Write-Host "Server is ready." -ForegroundColor Cyan
Write-Host "  Website:  http://localhost:8080   (admin panel: http://localhost:8080/admin/)"
Write-Host "  Accounts: setup\accounts.local.sql"

if ($Browser) {
	Start-Process 'http://localhost:8080/'
}
if ($Client) {
	Start-Process -FilePath "$R\client\bin\client.exe" -WorkingDirectory "$R\client\bin"
}
