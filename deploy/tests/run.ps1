# Runs in-server datapack tests (deploy/tests/<name>.lua) through the god-only /test command.
# The /test command only exists when Canary runs with TIBIAOT_TEST_DIR set, so -Restart restarts Canary
# (Ctrl+C = save and exit) with it set. Prints the test's lines and every warning/error Canary logged meanwhile.
#
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Restart npc001_angus
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 40 npc001_angus other_test
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 3 q2003_cracklers   (bot characters for tests)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 setup_test "@say Some words" check_test
#     ("@say <text>": GOD's client says the text in normal chat, e.g. a phrase a talkaction listens to)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 90 af1_start
#     (-Server 2: the second test server, server2\ on 7271/7272 with its own login server on 8188 and database
#     lunaris_test2: deploy\tests\server2\setup-server2.ps1, deploy\quest-chats\README.md "Servers". Without -Server
#     everything runs on server 1 exactly as before.)
# One run per server at a time (the quality gate chat, 2026-10-15; finding (169)): a run takes the server's lease
# (deploy\tests\run-lease.ps1); a second run on that server waits up to -LeaseWait seconds (60), then refuses, naming
# when the other run started. A run started by a runner that holds the lease runs inside it.
# Server 2 starts in an order that never leaves it down (the reward wall chat's finding (15)): its Canary stopped, its
# login server stopped only when server 1's login-server.exe changed (the sync cannot copy it while it runs), the sync,
# its login server, its Canary; a sync that refuses still starts server 2 again on its own files, and the run stops.
[CmdletBinding(PositionalBinding = $false)]
param([switch]$Restart, [int]$Seconds = 20, [int]$Bots = 0, [ValidateSet(1, 2)][int]$Server = 1, [int]$LeaseWait = 60, [Parameter(ValueFromRemainingArguments)][string[]]$Names)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$serverDir = if ($Server -eq 2) { "$R\server2" } else { "$R\server" }
$logDir = if ($Server -eq 2) { "$R\logs\server2" } else { "$R\logs" }

function Get-CanaryLog { Get-ChildItem "$logDir\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1 }
# only this repository's server (another tool's canary.exe may run on the same machine; server 1 and 2 by their paths)
function Get-OurCanary { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$serverDir\canary.exe" } | Select-Object -First 1 }
function Get-Login2 { Get-Process login-server -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server2\login-server\login-server.exe" } | Select-Object -First 1 }

. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server $Server -Root $R -WaitSeconds $LeaseWait
try {
$willStart = $Restart -or -not (Get-OurCanary)
$syncError = $null
if ($willStart) {
	$canary = Get-OurCanary
	if ($canary) {
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $canary.Id
		$canary | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
		if (Get-Process -Id $canary.Id -ErrorAction SilentlyContinue) { throw 'Canary did not stop within 2 minutes' }
	}
	if ($Server -eq 2) {
		# its login server runs an older build when server 1's changed: the sync refuses to copy it while it runs
		$login2 = Get-Login2
		if ($login2 -and (Test-Path "$R\login-server\login-server.exe") -and (Get-FileHash "$R\login-server\login-server.exe").Hash -ne (Get-FileHash $login2.Path).Hash) {
			Stop-Process -Id $login2.Id -Force
			$login2 | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
		}
		# the same build, key, settings and data root files as server 1 (a stopped server 2 takes them over)
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -Sync
		if ($LASTEXITCODE -ne 0) { $syncError = 'setup-server2.ps1 -Sync refused (its output is above)' }
	}
}
if ($Server -eq 2) {
	# server 2's bots get their session from its own login server (setup/tibia-protocol.php reads TIBIAOT_LOGIN_URL)
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
	$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'
}

if ($willStart) {
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	Start-Process -FilePath "$serverDir\canary.exe" -WorkingDirectory $serverDir -WindowStyle Minimized `
		-RedirectStandardOutput "$logDir\canary-$stamp.log" -RedirectStandardError "$logDir\canary-$stamp.err.log"
	$log = "$logDir\canary-$stamp.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'Canary did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "Canary restarted with /test enabled ($log)"
	$startup = Get-Content $log | Select-String '\[(warning|error|critical)\]'
	Write-Host ("Startup warnings/errors: {0}" -f @($startup).Count)
	$startup | Select-Object -First 20 | ForEach-Object { Write-Host "  $($_.Line)" }
	if ($syncError) { throw "server 2 could not be synced ($syncError): it was started again on its own files, and no test ran" }
}

$log = (Get-CanaryLog).FullName
$from = (Get-Content $log).Count
$godPassword = [regex]::Match((Get-Content "$R\setup\accounts.local.sql" -Raw), 'email: @admin\s+password: (\S+)').Groups[1].Value
# a name is a test (/test <name>); "@use ..." / "@rotate ..." are sent as client actions (see setup/bot.php)
$commands = ($Names | ForEach-Object { if ($_ -like '@say *') { $_.Substring(5) } elseif ($_ -like '@*') { $_ } else { "/test $_" } }) -join ';'
$env:TIBIAOT_BOT_STILL = '1'
# -Bots N: "Bot Tester 1".."Bot Tester N" stay logged in during the test (tests can move them with teleportTo)
$botProcs = @()
if ($Bots -gt 0) {
	$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	for ($i = 1; $i -le $Bots; $i++) {
		$botArgs = @("`"$R\setup\bot.php`"", "@bot$i", $botPassword, "`"Bot Tester $i`"", ($Seconds + 6))
		# server 2: bot.php's [host] [port] after an empty command list (";": Start-Process drops empty strings)
		if ($Server -eq 2) { $botArgs += ';', '127.0.0.1', '7272' }
		$botProcs += Start-Process -FilePath $php -ArgumentList $botArgs -WindowStyle Hidden -PassThru
	}
	Start-Sleep 4
}
if ($Server -eq 2) {
	& $php "$R\setup\bot.php" '@admin' $godPassword 'GOD' $Seconds $(if ($commands) { $commands } else { ';' }) '127.0.0.1' '7272' | Out-Null
} else {
	& $php "$R\setup\bot.php" '@admin' $godPassword 'GOD' $Seconds $commands | Out-Null
}
$botProcs | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
Start-Sleep 1
# everything Canary logged meanwhile (Lua errors span several lines), without the god's own login noise
Get-Content $log | Select-Object -Skip $from | Where-Object { $_ -notmatch 'GOD has logged (in|out)|/test ' -or $_ -match '\[test ' }
} finally {
	Exit-RunLease $lease
}
