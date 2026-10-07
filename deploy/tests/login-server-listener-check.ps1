# Checks the login server's start (Astra review 04, A-06): it needs both its servers, so when one can't listen (its
# port already taken) the process must end with an error, so that systemd's Restart=always starts it again. Upstream
# kept running on the other server for good (logins failed, and nothing restarted it).
# Runs a copy of the exe in a throwaway folder on test ports, with a database on a closed port (it reaches neither our
# database nor our servers' ports):
#   1. the HTTP port taken -> the process ends with an error code
#   2. the gRPC port taken -> the same
#   3. both ports free     -> it keeps running and answers on HTTP
#   powershell -ExecutionPolicy Bypass -File deploy\tests\login-server-listener-check.ps1 [-Exe <login-server.exe>]
param([string]$Exe = '', [int]$HttpPort = 8488, [int]$GrpcPort = 9490)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Exe) { $Exe = "$R\login-server\login-server.exe" }
if (-not (Test-Path $Exe)) { throw "no login server at $Exe (deploy\build-login-server.ps1)" }
foreach ($port in $HttpPort, $GrpcPort) {
	if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) { throw "test port $port is in use: pick others with -HttpPort/-GrpcPort" }
}
$work = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-login-listener-check'
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force $work | Out-Null
Copy-Item $Exe "$work\login-server.exe"
# port 9 (discard) is closed here: the copy can't reach any database
[IO.File]::WriteAllLines("$work\.env", @(
	'LOGIN_IP=127.0.0.1', "LOGIN_HTTP_PORT=$HttpPort", "LOGIN_GRPC_PORT=$GrpcPort",
	'MYSQL_HOST=127.0.0.1', 'MYSQL_PORT=9', 'MYSQL_USER=listener_check', 'MYSQL_PASS=', 'MYSQL_DBNAME=listener_check',
	'ENV_LOG_LEVEL=info', 'ENV_LOG_FILE=logs/login-server.txt', 'FAILED_LOGINS_LOG=logs/failed-logins.log', "REPORTS_DIR=$work\reports"))
$failed = 0
function Check([bool]$ok, [string]$text) {
	if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ }
}
function Start-Copy([string]$name) {
	$p = Start-Process -FilePath "$work\login-server.exe" -WorkingDirectory $work -WindowStyle Hidden -PassThru `
		-RedirectStandardOutput "$work\$name.out.txt" -RedirectStandardError "$work\$name.err.txt"
	$null = $p.Handle # (without it Windows PowerShell never learns the exit code)
	return $p
}
function Stop-Copies {
	Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$work\login-server.exe" } | ForEach-Object { Stop-Process -Id $_.Id -Force -Confirm:$false }
}
try {
	foreach ($case in @(@{ Name = 'http'; Port = $HttpPort; Text = 'the HTTP port' }, @{ Name = 'grpc'; Port = $GrpcPort; Text = 'the gRPC port' })) {
		$holder = New-Object System.Net.Sockets.TcpListener ([Net.IPAddress]::Parse('127.0.0.1')), $case.Port
		$holder.Start()
		try {
			$p = Start-Copy $case.Name
			$ended = $p.WaitForExit(8000)
			Check ($ended -and $p.ExitCode -ne 0) ("$($case.Text) taken: the login server ends with an error code (" + $(if ($ended) { "exit $($p.ExitCode)" } else { 'still running after 8 s' }) + ')')
		} finally {
			Stop-Copies
			$holder.Stop()
		}
	}
	$p = Start-Copy 'free'
	$listening = $false
	for ($i = 0; $i -lt 40 -and -not $listening; $i++) {
		Start-Sleep -Milliseconds 250
		$listening = [bool](Get-NetTCPConnection -State Listen -LocalPort $HttpPort -ErrorAction SilentlyContinue) -and
			[bool](Get-NetTCPConnection -State Listen -LocalPort $GrpcPort -ErrorAction SilentlyContinue)
	}
	Start-Sleep -Seconds 2
	$answer = ''
	try {
		$answer = (Invoke-WebRequest -UseBasicParsing -Method Post -Uri "http://127.0.0.1:$HttpPort/login" -ContentType 'application/json' -Body '{"type":"newsviewed"}' -TimeoutSec 5).Content
	} catch {
		$answer = "error: $($_.Exception.Message)"
	}
	Check ($listening -and -not $p.HasExited -and $answer -eq '{}') "both ports free: it keeps running and answers ($answer)"
} finally {
	Stop-Copies
}
Start-Sleep -Milliseconds 300
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
if ($failed -gt 0) { Write-Host "login-server-listener-check: $failed failed"; exit 1 }
Write-Host 'login-server-listener-check: all passed'
