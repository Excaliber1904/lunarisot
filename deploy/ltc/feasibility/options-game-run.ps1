# The options that need a character in the game (client launch chat, 2026-10-04; owner D70; fixes/options-lunaris.diff):
# a test build of the Lunaris Client runs the test mod options_game\ as Bot Tester 9 (@bot9) through LunarisOT's Sign In
# card and character list: Always Turn When Walking Into a Wall (on and off), Stay Logged In for Session (off: the Sign
# In card; on: the character list), and a logout that the Helper's Reconnect never undoes. The credentials file is
# written for the run only and deleted at the end (never printed). Needs the local login and game servers; no server
# test runs (no run.ps1).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\options-game-run.ps1 -Client deploy\out\forge\LunarisClient
param([Parameter(Mandatory = $true)][string]$Client)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
# a client built before our own game key never logs in: stop now, with its build line
. "$PSScriptRoot\client-key-check.ps1"
Assert-ClientGameKey $client
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
$logFile = "$client\$compact.log"

function Invoke-Sql([string]$query) {
	$pw = [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	$env:MYSQL_PWD = $pw
	try { & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary canary --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
}
$online = "SELECT COUNT(*) FROM players_online po JOIN players p ON p.id = po.player_id WHERE p.name = 'Bot Tester 9'"
if ((Invoke-Sql $online) -ne '0') { throw 'Bot Tester 9 is online (another test?): try again once it is out' }
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
# the client keeps its log open: read it shared
function Read-Log {
	if (-not (Test-Path $logFile)) { return '' }
	$fs = [IO.File]::Open($logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
}

$mod = "$client\mods\lunaris_options_game"
if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
New-Item -ItemType Directory -Force $mod | Out-Null
Copy-Item "$PSScriptRoot\options_game\*" $mod -Force
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
[IO.File]::WriteAllText("$mod\creds.txt", "@bot9`n$botPassword`nBot Tester 9`n", (New-Object Text.UTF8Encoding $false))
$botPassword = $null
if (Test-Path $logFile) { Remove-Item $logFile -Force }

# check A needs a wall beside the character (finding (31): it was skipped when Bot Tester 9 had been left in the open):
# a square of the Thais temple with a pillar to its east; the character's own place comes back after the run
$botRow = (Invoke-Sql "SELECT id, posx, posy, posz FROM players WHERE name = 'Bot Tester 9'") -split "`t"
Invoke-Sql "UPDATE players SET posx = 32364, posy = 32241, posz = 7 WHERE id = $($botRow[0])" | Out-Null

$otc = $null
try {
	# (the session marks first, as keys-run.ps1: this runner stops the client by force, which leaves one, and the next
	# start asked "did not close normally: send a report?" over the sign-in; client chat 3, 2026-10-07; the mod checks it)
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	$deadline = (Get-Date).AddSeconds(180)
	while ((Get-Date) -lt $deadline) {
		Start-Sleep -Milliseconds 500
		if ((Read-Log).Contains('[OPTGAME] DONE')) { break }
		if ($otc.HasExited) { break }
	}
} finally {
	# (the credentials go first, whatever happened)
	try { [IO.File]::WriteAllText("$mod\creds.txt", '') } catch {}
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(10000)) { $otc.Kill() }
	}
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
}
$logLines = (Read-Log) -split "`r?`n"
$lines = @($logLines | Where-Object { $_ -match '\[OPTGAME\] ' } | ForEach-Object { $_ -replace '^.*\[OPTGAME\] ', '' })
$lines | ForEach-Object { Write-Host $_ }
Check (@($lines | Where-Object { $_ -like 'DONE * 0 failed' }).Count -eq 1) 'the client test finished with no failure'
$errors = @($logLines | Where-Object { $_ -match '\[error\]|ERROR:' -and $_ -notmatch 'Invalid thing type client id 0' })
Check ($errors.Count -eq 0) "no client errors in its log ($($errors.Count))"
$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
Check (@($lines | Where-Object { $_ -like 'A. skipped*' }).Count -eq 0) 'check A ran (a wall beside the character)'
# (the character out of the game again: a test that stopped half way may have left it in; then its own place back)
for ($t = 0; $t -lt 60 -and (Invoke-Sql $online) -ne '0'; $t++) { Start-Sleep -Seconds 3 }
Check ((Invoke-Sql $online) -eq '0') 'Bot Tester 9 is out of the game'
if ((Invoke-Sql $online) -eq '0') { Invoke-Sql "UPDATE players SET posx = $($botRow[1]), posy = $($botRow[2]), posz = $($botRow[3]) WHERE id = $($botRow[0])" | Out-Null }
if ($failed) { Write-Host "options-game-run: $failed failed"; exit 1 }
Write-Host 'options-game-run: all passed'
