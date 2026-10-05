# Stops Canary (saving players and houses first), the login server, the website and MariaDB.
$R = Split-Path -Parent $PSScriptRoot

# The second test server (deploy\tests\server2), when it is set up: stopped first, by its paths, so it saves before
# MariaDB goes (its Canary with Ctrl+C, then its own login server).
if (Test-Path "$R\server2\canary.exe") {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\deploy\tests\server2\setup-server2.ps1" -Stop
}

$canary = Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server\canary.exe" } | Select-Object -First 1
if ($canary) {
	Write-Host "Saving and shutting down Canary..."
	# Ctrl+C makes Canary kick players, save everything and exit cleanly.
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\send-ctrl-c.ps1" -ProcessId $canary.Id
	$canary | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
	if (Get-Process -Id $canary.Id -ErrorAction SilentlyContinue) {
		Write-Host "Canary did not exit within 2 minutes; leaving it and the database running." -ForegroundColor Red
		Write-Host "Close the Canary window yourself (it saves on close), then run this script again."
		exit 1
	}
	Write-Host "Canary stopped (saved)"
}

Get-Process login-server -ErrorAction SilentlyContinue | Stop-Process -Force
Write-Host "Login server stopped"

# Only the PHP process serving the website (the one listening on 8080), not any other php.exe.
Get-NetTCPConnection -State Listen -LocalPort 8080 -ErrorAction SilentlyContinue |
	ForEach-Object { Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue } |
	Where-Object { $_.Path -eq "$R\tools\php\php.exe" } |
	Stop-Process -Force
Write-Host "Website stopped"

if (Get-NetTCPConnection -State Listen -LocalPort 3306 -ErrorAction SilentlyContinue) {
	$secrets = @{}
	Get-Content "$R\secrets.local.txt" | Where-Object { $_ -match '^([A-Z_]+)=(.*)$' } | ForEach-Object { $secrets[$Matches[1]] = $Matches[2] }
	$env:MYSQL_PWD = $secrets.DB_ROOT_PASSWORD
	& "$R\mariadb\bin\mariadb-admin.exe" -u root -h 127.0.0.1 shutdown
	Write-Host "MariaDB stopped"
}
