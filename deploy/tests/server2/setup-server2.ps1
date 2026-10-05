# The second test server (Q0 quest foundation chat, 2026-10-05; owner D-QC25; deploy/quest-chats/README.md "Servers"):
# server2\ beside server\, so a second quest chat can run bot tests at the same time. Ports 7271 (login/status) and
# 7272 (game), its own login server on 8188 (gRPC 9190), database lunaris_test2 (test characters only: db-copy.php),
# the same build (server\canary.exe, copied when it changes) and the same datapack (folder links), its own logs
# (logs\server2\), Lua cache, player reports and GM command logs.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\server2\setup-server2.ps1             set up or repair (makes the database if missing)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\server2\setup-server2.ps1 -Sync       build, key, config, root files: run.ps1 -Server 2 runs it before starting server 2
#   powershell -ExecutionPolicy Bypass -File deploy\tests\server2\setup-server2.ps1 -Database   rebuild the database copy (stops server 2 first)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\server2\setup-server2.ps1 -Stop       stop server 2 (Canary saved with Ctrl+C, then its login server)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\server2\setup-server2.ps1 -StartLogin start its login server if it is not running
# Processes are found by their full path only (server2\canary.exe, server2\login-server\login-server.exe): server 1, the
# owner's own projects and any other canary.exe are never touched. Never pipe this script (Canary would inherit the pipe).
param([switch]$Sync, [switch]$Database, [switch]$Stop, [switch]$StartLogin)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$s1 = "$repo\server"
$s2 = "$repo\server2"
$login1 = "$repo\login-server"
$login2 = "$s2\login-server"
$logs2 = "$repo\logs\server2"
$ports = @{ Login = 7271; Game = 7272; LoginHttp = 8188; LoginGrpc = 9190 }

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }
function Get-Login2 { Get-Process login-server -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$login2\login-server.exe" } | Select-Object -First 1 }
function Get-FileHashOrNull([string]$path) { if (Test-Path $path) { return (Get-FileHash $path -Algorithm SHA256).Hash } return $null }

function Stop-Server2 {
	$canary = Get-Canary2
	if ($canary) {
		Write-Host 'Server 2: saving and shutting down Canary...'
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$repo\scripts\send-ctrl-c.ps1" -ProcessId $canary.Id
		$canary | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue
		if (Get-Process -Id $canary.Id -ErrorAction SilentlyContinue) { throw 'server 2 did not stop within 2 minutes' }
		Write-Host 'Server 2: Canary stopped (saved)'
	}
	$login = Get-Login2
	if ($login) {
		Stop-Process -Id $login.Id -Force
		Write-Host 'Server 2: login server stopped'
	}
}

# a port another program holds (server 2's own processes excepted)
function Assert-PortFree([int]$port, [string]$what) {
	$used = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue | ForEach-Object { Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue } |
		Where-Object { $_.Path -ne "$s2\canary.exe" -and $_.Path -ne "$login2\login-server.exe" } | Select-Object -First 1
	if ($used) { throw "port $port ($what) is in use by $($used.ProcessName) ($($used.Path))" }
}

# copies a file when it differs; refuses while the program that uses it runs
function Sync-File([string]$from, [string]$to, [scriptblock]$running, [string]$what) {
	if ((Get-FileHashOrNull $from) -eq (Get-FileHashOrNull $to)) { return $false }
	if (& $running) { throw "$what changed: stop server 2 first (setup-server2.ps1 -Stop)" }
	Copy-Item $from $to -Force
	return $true
}

# a settings file with some keys replaced (Lua "key = value" or .env "KEY=value"); every key must be found
function Write-Derived([string]$from, [string]$to, [hashtable]$set, [string]$style) {
	$text = [IO.File]::ReadAllText($from)
	foreach ($k in $set.Keys) {
		$pattern = if ($style -eq 'lua') { "(?m)^([ \t]*$k[ \t]*=[ \t]*)[^\r\n]*" } else { "(?m)^($k=)[^\r\n]*" }
		$value = [string]$set[$k]
		if ([regex]::IsMatch($text, $pattern)) { $text = [regex]::Replace($text, $pattern, { param($m) $m.Groups[1].Value + $value }) }
		elseif ($style -eq 'env') { $text = $text.TrimEnd("`r", "`n") + "`n$k=$value`n" }
		else { throw "$from has no '$k' line" }
	}
	$old = if (Test-Path $to) { [IO.File]::ReadAllText($to) } else { $null }
	if ($old -ne $text) { [IO.File]::WriteAllText($to, $text, (New-Object System.Text.UTF8Encoding $false)); return $true }
	return $false
}

function Sync-Server2 {
	New-Item -ItemType Directory -Force $s2, "$s2\data", "$s2\data\logs", "$s2\data\reports", "$s2\data\reports\players", "$s2\data\reports\bugs", $login2, "$login2\logs", "$login2\reports", $logs2 | Out-Null
	$changed = @()
	# the datapack: data-otservbr-global whole; data folder by folder except logs and reports (player reports and GM
	# command logs are written there: server 2 keeps its own), and data's few root files copied
	$links = @(, @("$s2\data-otservbr-global", "$s1\data-otservbr-global")) # (the comma keeps the pair one element)
	foreach ($d in Get-ChildItem "$s1\data" -Directory) {
		if ($d.Name -in 'logs', 'reports') { continue }
		$links += , @("$s2\data\$($d.Name)", $d.FullName)
	}
	foreach ($l in $links) {
		$item = Get-Item $l[0] -ErrorAction SilentlyContinue
		if (-not $item) { New-Item -ItemType Junction -Path $l[0] -Target $l[1] | Out-Null; $changed += "link $($l[0] | Split-Path -Leaf)"; continue }
		if ($item.LinkType -ne 'Junction' -or (@($item.Target)[0] -ne $l[1])) { throw "$($l[0]) exists but is not a folder link to $($l[1]); move it away, then run setup again" }
	}
	foreach ($f in Get-ChildItem "$s1\data" -File) {
		if (Sync-File $f.FullName "$s2\data\$($f.Name)" { Get-Canary2 } "data\$($f.Name)") { $changed += "data\$($f.Name)" }
	}
	# the build, and the game key as a hard link (one file: bot.php reads server\key.pem's public half)
	if (Sync-File "$s1\canary.exe" "$s2\canary.exe" { Get-Canary2 } 'canary.exe') { $changed += 'canary.exe' }
	$keyHash = Get-FileHashOrNull "$s1\key.pem"
	if (-not $keyHash) { throw "$s1\key.pem is missing" }
	if ((Get-FileHashOrNull "$s2\key.pem") -ne $keyHash) {
		if (Get-Canary2) { throw 'the game key changed: stop server 2 first (setup-server2.ps1 -Stop)' }
		if (Test-Path "$s2\key.pem") { [IO.File]::Delete("$s2\key.pem") }
		New-Item -ItemType HardLink -Path "$s2\key.pem" -Target "$s1\key.pem" | Out-Null
		$changed += 'key.pem (link)'
	}
	# its settings, from server 1's (apply-config.ps1 keeps those up to date): its ports, database, loopback only,
	# nothing that posts anywhere, no Lua API documentation (server 1 writes it; server2\ has no src\ to scan)
	$cfg = @{ loginProtocolPort = $ports.Login; gameProtocolPort = $ports.Game; statusProtocolPort = $ports.Login; mysqlDatabase = '"lunaris_test2"';
		ip = '"127.0.0.1"'; bindOnlyGlobalAddress = 'true'; discordWebhookURL = '""'; metricsEnablePrometheus = 'false'; metricsEnableOstream = 'false';
		generateLuaApiDocs = 'false' }
	if (Write-Derived "$s1\config.lua" "$s2\config.lua" $cfg 'lua') {
		if (Get-Canary2) { Write-Host 'Server 2: config.lua updated; it takes effect at the next start' }
		$changed += 'config.lua'
	}
	# its login server: same program, its own .env, folder, logs and problem reports
	if (Sync-File "$login1\login-server.exe" "$login2\login-server.exe" { Get-Login2 } 'login-server.exe') { $changed += 'login-server.exe' }
	$fwd = { param($p) $p -replace '\\', '/' }
	$envSet = @{ MYSQL_DBNAME = 'lunaris_test2'; LOGIN_IP = '127.0.0.1'; LOGIN_HTTP_PORT = $ports.LoginHttp; LOGIN_GRPC_PORT = $ports.LoginGrpc; SERVER_PORT = $ports.Game;
		SERVER_PATH = (& $fwd $s2); ENV_LOG_FILE = (& $fwd "$login2\logs\login-server.txt"); FAILED_LOGINS_LOG = (& $fwd "$login2\logs\failed-logins.log"); REPORTS_DIR = (& $fwd "$login2\reports") }
	if (Write-Derived "$login1\.env" "$login2\.env" $envSet 'env') {
		if (Get-Login2) { Write-Host 'Server 2: login server settings updated; they take effect at its next start' }
		$changed += 'login .env'
	}
	return $changed
}

function Start-Login2 {
	if (Get-Login2) { return }
	Assert-PortFree $ports.LoginHttp 'server 2 login (HTTP)'
	Assert-PortFree $ports.LoginGrpc 'server 2 login (gRPC)'
	Start-Process -FilePath "$login2\login-server.exe" -WorkingDirectory $login2 -WindowStyle Hidden `
		-RedirectStandardOutput "$logs2\login-server.out.log" -RedirectStandardError "$logs2\login-server.err.log"
	for ($t = 0; -not (Get-NetTCPConnection -State Listen -LocalPort $ports.LoginHttp -ErrorAction SilentlyContinue); $t++) {
		if ($t -ge 30) { throw "server 2's login server did not open port $($ports.LoginHttp) within 30 s ($logs2\login-server.err.log)" }
		Start-Sleep 1
	}
	Write-Host "Server 2: login server on $($ports.LoginHttp)"
}

if ($Stop) { Stop-Server2; return }
if ($StartLogin) { Start-Login2; return }
if ($Sync) {
	$c = Sync-Server2
	if ($c) { Write-Host ('Server 2 synced: ' + ($c -join ', ')) }
	return
}

# full setup / repair
if ($Database) { Stop-Server2 }
$changes = Sync-Server2
Write-Host ('Server 2 folder: ' + $(if ($changes) { $changes -join ', ' } else { 'up to date' }))
if ($Database -and (Get-Canary2)) { throw 'stop server 2 before rebuilding its database' }
# the database: rebuilt with -Database, otherwise made only when missing
& "$repo\tools\php\php.exe" "$PSScriptRoot\db-copy.php" $(if (-not $Database) { '--if-missing' })
if ($LASTEXITCODE -ne 0) { throw 'the database copy failed' }
if (-not (Get-Canary2) -and -not (Get-Login2)) {
	foreach ($p in $ports.GetEnumerator()) { Assert-PortFree $p.Value $p.Key }
}
Write-Host 'Server 2 is ready: run.ps1 -Server 2 starts it (and its login server) when a test needs it.'
