# "Remember Me on This Device" end to end (client launch chat, 2026-10-04; deploy/ltc/fixes/login-tokens.diff): a test
# build of the Lunaris Client runs the test mod login_test\ as Bot Tester 9 (@bot9): a login with the box ticked, one
# with the device token alone, the box unticked, an empty password and a wrong one (it stops at the character list,
# never enters the game). This runner also checks the server's side: the device's token rows, ended once the box is
# unticked. The credentials file is written for the run only and deleted at the end (never printed). Needs the local
# login server in session mode; no server test runs (no run.ps1).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\login-run.ps1 -Client deploy\out\launch\LunarisClient
param([Parameter(Mandatory = $true)][string]$Client)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
$logFile = "$client\$compact.log"

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
}
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
# the client keeps its log open: read it shared
function Read-Log {
	if (-not (Test-Path $logFile)) { return '' }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
}
# (the devices still working: since D94 a forgotten device keeps its row a day as a hidden mark, its expiry in the past)
$tokenRows = "SELECT COUNT(*) FROM lunaris_login_tokens t JOIN accounts a ON a.id = t.account_id WHERE a.email = '@bot9' AND t.expires >= UNIX_TIMESTAMP()"

$mod = "$client\mods\lunaris_login_test"
if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\login_test\*" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
[IO.File]::WriteAllText("$mod\creds.txt", "@bot9`n$botPassword`nBot Tester 9`n", (New-Object Text.UTF8Encoding $false))
$botPassword = $null
if (Test-Path $logFile) { Remove-Item $logFile -Force }

$otc = $null
try {
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	$forgottenSeen = $false
	$deadline = (Get-Date).AddSeconds(120)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 500
		$text = Read-Log
		if (-not $forgottenSeen -and $text.Contains('[LOGIN] forgotten')) {
			$forgottenSeen = $true
			# the client tells the server in the background: up to 10 s for the row to go
			$rows = ''
			for ($i = 0; $i -lt 20; $i++) {
				$rows = Invoke-Sql $tokenRows
				if ($rows -eq '0') { break }
				Start-Sleep -Milliseconds 500
			}
			Check ($rows -eq '0') "C. the server ended the device's token too (rows left: $rows)"
		}
		if ($text.Contains('[LOGIN] DONE')) { break }
		if ($otc.HasExited) { break }
	}
} finally {
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
}
$logLines = (Read-Log) -split "`r?`n"
$lines = @($logLines | Where-Object { $_ -match '\[LOGIN\] ' } | ForEach-Object { $_ -replace '^.*\[LOGIN\] ', '' })
$lines | ForEach-Object { Write-Host $_ }
Check (@($lines | Where-Object { $_ -like 'DONE * 0 failed' }).Count -eq 1) 'the client test finished with no failure'
Check $forgottenSeen 'the client reached step C (the server side was checked)'
$errors = @($logLines | Where-Object { $_ -match '\[error\]|ERROR:' -and $_ -notmatch 'Invalid thing type client id 0' })
Check ($errors.Count -eq 0) "no client errors in its log ($($errors.Count))"
if ($failed) { Write-Host "login-run: $failed failed"; exit 1 }
Write-Host 'login-run: all passed'
