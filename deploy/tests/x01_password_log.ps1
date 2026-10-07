# The test of Astra 04's X-01 (engine chat K, 2026-10-07): a refused password-mode game login writes no stored password
# hash to the log (deploy\tests\x01_password_log.php has the details). SERVER 2 ONLY: it stops server 2 (Ctrl+C), puts
# authType = "password" in server2\config.lua (the file's bytes are kept and put back), starts server 2 with the exe it
# has (no sync), tries the login with a throwaway account, reads the log, then deletes the account, stops server 2, puts
# the config back and starts server 2 again in session mode. Announce it to the other chats first.
# Never pipe this script (Canary would inherit the pipe): start it with Start-Process and output files.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\x01_password_log.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$php = "$R\tools\php\php.exe"
$configPath = "$s2\config.lua"

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

function Stop-Canary2 {
	$c = Get-Canary2
	if (-not $c) { return }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
	if (-not $c.WaitForExit(180000)) { throw 'server 2 did not stop within 3 minutes' }
}

# starts server 2 as run.ps1 does, but without setup-server2.ps1 -Sync (the exe and config it has stay); returns its log
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	# (Out-Host: only the log's path is this function's output)
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin | Out-Host
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "server 2 online ($log), startup warnings/errors: $(@(Get-Content $log | Select-String '\[(warning|error|critical)\]').Count)"
	return $log
}

if (-not (Get-Canary2)) { throw 'server 2 must be running: run.ps1 -Server 2 starts it' }
Write-Host "server 2 exe sha256 $((Get-FileHash "$s2\canary.exe").Hash.Substring(0, 16))"
$configBytes = [IO.File]::ReadAllBytes($configPath)
$text = [Text.Encoding]::UTF8.GetString($configBytes)
if ($text -notmatch '(?m)^authType = "session"') { throw 'server2\config.lua has no authType = "session" line' }
$verdict = 'FAIL'
Stop-Canary2
try {
	[IO.File]::WriteAllText($configPath, ($text -replace '(?m)^authType = "session"', 'authType = "password"'), (New-Object Text.UTF8Encoding $false))
	& $php "$PSScriptRoot\x01_password_log.php" prepare
	if ($LASTEXITCODE -ne 0) { throw 'could not make the throwaway account' }
	$log = Start-Canary2
	$from = @(Get-Content $log).Count
	& $php "$PSScriptRoot\x01_password_log.php" attempt
	$attempted = $LASTEXITCODE -eq 0
	Start-Sleep 2
	& $php "$PSScriptRoot\x01_password_log.php" check $log $from
	if ($attempted -and $LASTEXITCODE -eq 0) { $verdict = 'PASS' }
} finally {
	& $php "$PSScriptRoot\x01_password_log.php" cleanup
	Stop-Canary2
	[IO.File]::WriteAllBytes($configPath, $configBytes)
	Write-Host 'server2\config.lua is back (session mode)'
	$null = Start-Canary2
}
Write-Host "VERDICT $verdict"
if ($verdict -ne 'PASS') { exit 1 }
