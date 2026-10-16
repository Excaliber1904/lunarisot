# Canary's config reload on the running server (VIP engine findings chat, 2026-10-05; tracker finding (1) of "Findings
# (VIP engine chat, 2026-10-05)"): a reload keeps the settings read once at startup and takes the others from the file.
#   1. config.lua's bytes are kept; maxPlayers = 0 -> 999 (an ordinary setting, not one of deploy\config-settings.lua's)
#      and mapAuthor gets " (reload test)" (a read-once one, shown only in the status answer);
#   2. p6_config_reload: Game.reload(RELOAD_TYPE_CONFIG), then every read-once setting is unchanged (mapAuthor too),
#      maxPlayers is 999; p6_config_reload_bot: Bot Tester 1 logs in (session login) and uses its depot;
#   3. config.lua is put back byte for byte, and both run again (the second reload: maxPlayers 0 again).
# No restart: it runs on the running server 2 (started with /test). SERVER 2 only (R1, the beta readiness chat,
# 2026-10-15; RUNNER-GROUPING.md section 15): it edited server 1's config.lua while server 1 ran. Here it edits
# server2\config.lua, which setup-server2.ps1 -Sync remakes from server 1's only when run.ps1 starts server 2 (never
# during this test: server 2 must be running, and the runs take its lease one at a time). Tell the other chats first.
# engine-suite.ps1 runs it.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p6_config_reload.ps1
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
# the server's lease for the whole run (run.ps1's calls below run inside it; it frees itself when this process ends)
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server 2 -Root $R
$canary = Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server2\canary.exe" }
if (-not $canary) { throw 'server 2 (server2\canary.exe) is not running: this test reloads a running server (run.ps1 -Server 2 starts it)' }
# nothing else may use /test or the bots on server 2 meanwhile (counts only: the command lines hold passwords)
$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and ($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') }).Count
if ($busy -gt 0) { throw "$busy bot process(es) running on server 2: another test uses the server" }

$configPath = "$R\server2\config.lua"
$configBytes = [IO.File]::ReadAllBytes($configPath)
$latin1 = [Text.Encoding]::GetEncoding(28591)
$configText = $latin1.GetString($configBytes)
if (([regex]::Matches($configText, '(?m)^maxPlayers = 0\r?$')).Count -ne 1) { throw 'server2\config.lua has no single "maxPlayers = 0" line' }
if (([regex]::Matches($configText, '(?m)^mapAuthor = "[^"\r\n]*"\r?$')).Count -ne 1) { throw 'server2\config.lua has no single mapAuthor line' }
$changed = [regex]::Replace($configText, '(?m)^maxPlayers = 0(\r?)$', 'maxPlayers = 999$1')
$changed = [regex]::Replace($changed, '(?m)^(mapAuthor = "[^"\r\n]*)"(\r?)$', '$1 (reload test)"$2')
function Invoke-Run([string[]]$runArgs) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server 2 @runArgs
}

$same = $false
try {
	[IO.File]::WriteAllBytes($configPath, $latin1.GetBytes($changed))
	Write-Host '=== 1. config.lua: maxPlayers = 999, mapAuthor changed; reload'
	Invoke-Run @('-Seconds', '15', 'p6_config_reload')
	Write-Host '=== 1b. a bot logs in after the reload'
	Invoke-Run @('-Bots', '1', '-Seconds', '20', 'p6_config_reload_bot')
} finally {
	[IO.File]::WriteAllBytes($configPath, $configBytes)
	$same = [Linq.Enumerable]::SequenceEqual([byte[]][IO.File]::ReadAllBytes($configPath), [byte[]]$configBytes)
	Write-Host "config.lua put back byte for byte: $same"
}
if (-not $same) { throw 'server2\config.lua could not be put back: restart server 2 only after fixing it' }
Write-Host '=== 2. config.lua as before; reload again'
Invoke-Run @('-Seconds', '15', 'p6_config_reload')
Write-Host '=== 2b. a bot logs in after the second reload'
Invoke-Run @('-Bots', '1', '-Seconds', '20', 'p6_config_reload_bot')
