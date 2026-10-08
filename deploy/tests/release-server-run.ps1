# The release server (the release build chat, 2026-10-07; the owner's D101, with their OK for a scratch database;
# deploy/RELEASE-BUILD-CHAT-PROMPT.md part D): a Canary made from a release bundle the way deploy/linux/install.sh makes
# the VPS's, on its own ports and database, to prove that the release server starts with a clean log and holds nothing
# held (deploy/tests/rel_release_server.lua), and to log a release Lunaris Client in (deploy/tests/release-client-run.ps1).
#   - the server folder deploy\out\release-chat\server: Canary's stock files from the bundle's canary-src.zip, then
#     install.sh's own block "the release's server files" (Git bash: deploy/tests/release-server-install.sh), the real map
#     and this PC's game key from server\, our engine build server\canary.exe;
#   - config.lua: install.sh's settings code on config.lua.dist (deploy/tests/install-settings-check.sh), then this PC's
#     host values (as install.sh sets the VPS's): ports 7371/7372, the database lunaris_test_release, loopback only,
#     nothing that posts anywhere;
#   - the database: Canary's schema.sql, then setup/myaac-bootstrap.php into a scratch copy of the website (as the VPS's
#     first install does), GOD's password set to a random one (in deploy\out\release-chat\release-server.local.txt, never
#     printed);
#   - a copy of the login server on 8388/9390 with its own .env, logs and reports.
# Never server 1 or 2, server\'s files, the website's own settings or the login server on 8088: processes are found by
# their full paths, and every step refuses a folder or database it did not make.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\release-server-run.ps1 -Setup -Bundle <an unpacked tibiaot-bundle>
#   ... -Start [-ItemsXml <file>]   Canary with /test, and the login server (-ItemsXml: that items.xml for this start only)
#   ... -Test [-Seconds 25]         GOD runs /test rel_release_server (setup\bot.php); the test's lines, the log's errors
#   ... -Stop                       both stopped (Canary saved with Ctrl+C)
#   ... -Drop                       stopped, the database dropped, the server folder and the website copy removed
# Never pipe it (Canary would inherit the pipe).
[CmdletBinding()]
param([switch]$Setup, [string]$Bundle = '', [switch]$Start, [string]$ItemsXml = '', [switch]$Test, [int]$Seconds = 25, [switch]$Stop, [switch]$Drop)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$S = "$R\deploy\out\release-chat\server"
$W = "$R\deploy\out\release-chat\website"
$L = "$S\login-server"
$logs = "$S\logs"
$secretFile = "$R\deploy\out\release-chat\release-server.local.txt"
$DB = 'lunaris_test_release'
$ports = @{ Login = 7371; Game = 7372; LoginHttp = 8388; LoginGrpc = 9390 }
$php = "$R\tools\php\php.exe"
$mariadb = "$R\mariadb\bin\mariadb.exe"
$bash = "$R\tools\git\bin\bash.exe"
$marker = "$S\release-server.txt"

function Get-RelCanary { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$S\canary.exe" } | Select-Object -First 1 }
function Get-RelLogin { Get-Process login-server -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$L\login-server.exe" } | Select-Object -First 1 }
function Get-Secret([string]$file, [string]$key) {
	foreach ($line in [IO.File]::ReadAllLines($file)) { if ($line -match "^$key=(.*)$") { return $Matches[1] } }
	throw "$file has no $key"
}
function Get-GamePassword { [regex]::Match([IO.File]::ReadAllText("$R\server\config.lua"), '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value }
# a statement as MariaDB's root (its password from secrets.local.txt, never printed); its output lines
function Invoke-Root([string]$sql, [string]$database = '') {
	$env:MYSQL_PWD = Get-Secret "$R\secrets.local.txt" 'DB_ROOT_PASSWORD'
	try {
		$a = @('-h', '127.0.0.1', '-u', 'root', '--batch', '--skip-column-names', '-e', $sql)
		if ($database) { $a = @($database) + $a }
		$out = & $mariadb @a
		if ($LASTEXITCODE -ne 0) { throw "MariaDB refused a statement ($LASTEXITCODE)" }
		return $out
	} finally { $env:MYSQL_PWD = $null }
}
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
# install.sh's set_lua: the key's line replaced, or appended when there is none
function Set-LuaValue([string]$text, [string]$key, [string]$value) {
	$pattern = "(?m)^$key[ \t]*=.*$"
	if ([regex]::IsMatch($text, $pattern)) { return [regex]::Replace($text, $pattern, { param($m) "$key = $value" }) }
	return $text.TrimEnd("`r", "`n") + "`n$key = $value`n"
}
function Assert-PortFree([int]$port) {
	$used = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue | ForEach-Object { Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue } |
		Where-Object { $_.Path -ne "$S\canary.exe" -and $_.Path -ne "$L\login-server.exe" } | Select-Object -First 1
	if ($used) { throw "port $port is in use by $($used.ProcessName) ($($used.Path))" }
}
function Stop-Release {
	$c = Get-RelCanary
	if ($c) {
		Write-Host 'Release server: saving and shutting down Canary...'
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
		$c | Wait-Process -Timeout 180 -ErrorAction SilentlyContinue
		if (Get-Process -Id $c.Id -ErrorAction SilentlyContinue) { throw 'the release server did not stop within 3 minutes' }
		Write-Host 'Release server: Canary stopped (saved)'
	}
	$l = Get-RelLogin
	if ($l) { Stop-Process -Id $l.Id -Force; Write-Host 'Release server: its login server stopped' }
}

if ($Setup) {
	if (Test-Path $S) { throw "$S exists: -Drop it first" }
	if (Test-Path $W) { throw "$W exists: -Drop it first" }
	if (-not $Bundle) { throw '-Setup needs -Bundle <an unpacked tibiaot-bundle folder>' }
	$Bundle = (Resolve-Path $Bundle).Path
	foreach ($f in 'canary-src.zip', 'install.sh', 'config-settings.lua', 'server-overrides\data\items\appearances.dat') { if (-not (Test-Path "$Bundle\$f")) { throw "the bundle lacks $f" } }
	if (Invoke-Root "SHOW DATABASES LIKE '$DB'") { throw "the database $DB exists: -Drop it first" }
	New-Item -ItemType Directory -Force $S, $logs, "$S\data\logs", "$S\data\reports" | Out-Null
	[IO.File]::WriteAllText($marker, "deploy\tests\release-server-run.ps1's release server: -Drop removes it.`n")
	Write-Host 'Release server: Canary''s stock files (the bundle''s canary-src.zip)'
	Add-Type -AssemblyName System.IO.Compression.FileSystem
	[IO.Compression.ZipFile]::ExtractToDirectory("$Bundle\canary-src.zip", "$S\src")
	robocopy (Get-ChildItem "$S\src" -Directory | Select-Object -First 1).FullName $S /E /NFL /NDL /NJH /NJS /NP | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
	cmd /c rmdir /s /q "`"$S\src`""
	Write-Host 'Release server: install.sh''s block "the release''s server files" (Git bash)'
	Write-Lf "$Bundle\install.sh" "$S\install.sh"
	Write-Lf "$R\deploy\tests\release-server-install.sh" "$S\release-server-install.sh"
	$fwd = { param($p) $p -replace '\\', '/' }
	& $bash "$S\release-server-install.sh" (& $fwd "$S\install.sh") (& $fwd $S) (& $fwd $Bundle) (& $fwd "$S\base")
	if ($LASTEXITCODE -ne 0) { throw 'install.sh''s block failed' }
	Write-Host 'Release server: the real map, this PC''s game key, our engine build'
	Copy-Item "$R\server\data-otservbr-global\world\otservbr.otbm" "$S\data-otservbr-global\world\otservbr.otbm"
	Copy-Item "$R\server\key.pem" "$S\key.pem"
	Copy-Item "$R\server\canary.exe" "$S\canary.exe"
	Write-Host 'Release server: config.lua (install.sh''s settings code, then this PC''s host values)'
	Write-Lf "$Bundle\config-settings.lua" "$S\config-settings.lua"
	Write-Lf "$R\deploy\tests\install-settings-check.sh" "$S\settings.sh"
	Push-Location $S
	try { & $bash settings.sh install.sh config-settings.lua config.lua.dist config.lua | Out-Null } finally { Pop-Location }
	if ($LASTEXITCODE -ne 0) { throw 'install.sh''s settings code failed' }
	$cfg = [IO.File]::ReadAllText("$S\config.lua")
	$host_ = [ordered]@{ mysqlHost = '"127.0.0.1"'; mysqlPort = '3306'; mysqlUser = '"canary"'; mysqlPass = '"' + (Get-GamePassword) + '"'; mysqlDatabase = "`"$DB`"";
		url = '"http://localhost:8080/"'; ip = '"127.0.0.1"'; loginProtocolPort = $ports.Login; gameProtocolPort = $ports.Game; statusProtocolPort = $ports.Login;
		dataPackDirectory = '"data-otservbr-global"'; toggleDownloadMap = 'false'; toggleSaveIntervalCleanMap = 'false'; coinImagesURL = '"http://localhost:8080/images/store/"';
		bindOnlyGlobalAddress = 'true'; discordWebhookURL = '""'; metricsEnablePrometheus = 'false'; metricsEnableOstream = 'false'; generateLuaApiDocs = 'false' }
	foreach ($k in $host_.Keys) { $cfg = Set-LuaValue $cfg $k ([string]$host_[$k]) }
	[IO.File]::WriteAllText("$S\config.lua", $cfg, (New-Object Text.UTF8Encoding $false))
	$cfg = $null
	Write-Host "Release server: the database $DB (Canary's schema.sql)"
	$cs = Invoke-Root "SELECT CONCAT(DEFAULT_CHARACTER_SET_NAME, ' ', DEFAULT_COLLATION_NAME) FROM information_schema.SCHEMATA WHERE SCHEMA_NAME = 'canary'"
	$csParts = "$cs".Split(' ')
	Invoke-Root "CREATE DATABASE ``$DB`` CHARACTER SET $($csParts[0]) COLLATE $($csParts[1]); GRANT ALL PRIVILEGES ON ``$DB``.* TO 'canary'@'localhost'; FLUSH PRIVILEGES;" | Out-Null
	Invoke-Root ('source ' + (& $fwd "$S\schema.sql")) $DB | Out-Null
	Write-Host 'Release server: the website''s tables (setup/myaac-bootstrap.php into a scratch copy of the website)'
	robocopy "$R\website" $W /E /NFL /NDL /NJH /NJS /NP /XF config.local.php /XD "$R\website\system\cache" "$R\website\system\logs" "$R\website\system\php_sessions" "$R\website\files" "$R\website\images\outfits" | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "robocopy of the website failed ($LASTEXITCODE)" }
	foreach ($d in 'system\cache', 'system\logs', 'system\php_sessions') { New-Item -ItemType Directory -Force "$W\$d" | Out-Null }
	$envSet = @{ TIBIAOT_WEB = $W; TIBIAOT_SERVER = $S; TIBIAOT_SITE_URL = 'http://localhost:8399'; TIBIAOT_DB_HOST = '127.0.0.1'; TIBIAOT_DB_NAME = $DB; TIBIAOT_DB_USER = 'canary'; TIBIAOT_DB_PASSWORD = (Get-GamePassword) }
	foreach ($k in $envSet.Keys) { [Environment]::SetEnvironmentVariable($k, $envSet[$k], 'Process') }
	try { & $php "$R\setup\myaac-bootstrap.php" | Out-Null } finally { foreach ($k in $envSet.Keys) { [Environment]::SetEnvironmentVariable($k, $null, 'Process') } }
	if ($LASTEXITCODE -ne 0) { throw 'setup/myaac-bootstrap.php failed' }
	# GOD: as install.sh (account 1 the admin, its character GOD in group 6), with a random password of its own
	$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
	$bytes = New-Object byte[] 20
	$rng.GetBytes($bytes)
	$set = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
	$godPassword = -join ($bytes | ForEach-Object { $set[$_ % $set.Length] })
	$hash = (([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($godPassword))) | ForEach-Object { $_.ToString('x2') }) -join ''
	Invoke-Root "UPDATE accounts SET name = 'relgod', email = '@relgod', password = '$hash', type = 6 WHERE id = 1; UPDATE players SET group_id = 6 WHERE account_id = 1 AND name = 'GOD';" $DB | Out-Null
	$god = Invoke-Root "SELECT COUNT(*) FROM players WHERE account_id = 1 AND name = 'GOD' AND group_id = 6" $DB
	if ("$god" -ne '1') { throw "the schema's GOD character was not found on account 1 ($god)" }
	[IO.File]::WriteAllText($secretFile, "god-email=@relgod`ngod-password=$godPassword`n", (New-Object Text.UTF8Encoding $false))
	$godPassword = $null
	Write-Host 'Release server: a copy of the login server (8388/9390, its own .env)'
	New-Item -ItemType Directory -Force $L, "$L\logs", "$L\reports" | Out-Null
	Copy-Item "$R\login-server\login-server.exe" "$L\login-server.exe"
	$envText = [IO.File]::ReadAllText("$R\login-server\.env")
	$envSet = [ordered]@{ MYSQL_DBNAME = $DB; LOGIN_IP = '127.0.0.1'; LOGIN_HTTP_PORT = $ports.LoginHttp; LOGIN_GRPC_PORT = $ports.LoginGrpc; SERVER_PORT = $ports.Game;
		SERVER_PATH = (& $fwd $S); ENV_LOG_FILE = (& $fwd "$L\logs\login-server.txt"); FAILED_LOGINS_LOG = (& $fwd "$L\logs\failed-logins.log"); REPORTS_DIR = (& $fwd "$L\reports") }
	foreach ($k in $envSet.Keys) {
		$pattern = "(?m)^$k=[^\r\n]*"
		$value = [string]$envSet[$k]
		if ([regex]::IsMatch($envText, $pattern)) { $envText = [regex]::Replace($envText, $pattern, { param($m) "$k=$value" }) } else { $envText = $envText.TrimEnd("`r", "`n") + "`n$k=$value`n" }
	}
	[IO.File]::WriteAllText("$L\.env", $envText, (New-Object Text.UTF8Encoding $false))
	$envText = $null
	Write-Host "Release server: ready in $S (database $DB)"
}

if ($Start) {
	if (-not (Test-Path $marker)) { throw "no release server in ${S}: -Setup first" }
	if (Get-RelCanary) { throw 'the release server runs already: -Stop first' }
	foreach ($p in $ports.Values) { Assert-PortFree $p }
	# -ItemsXml: that items.xml for this start only (the release's own is kept as items.xml.release and put back at the
	# next start without it)
	$items = "$S\data\items\items.xml"
	if ($ItemsXml) {
		if (-not (Test-Path "$items.release")) { Copy-Item $items "$items.release" }
		Copy-Item $ItemsXml $items -Force
		Write-Host "Release server: items.xml from $ItemsXml for this start"
	} elseif (Test-Path "$items.release") {
		Copy-Item "$items.release" $items -Force
		[IO.File]::Delete("$items.release")
	}
	if (-not (Get-RelLogin)) {
		Start-Process -FilePath "$L\login-server.exe" -WorkingDirectory $L -WindowStyle Hidden -RedirectStandardOutput "$logs\login-server.out.log" -RedirectStandardError "$logs\login-server.err.log"
		for ($t = 0; -not (Get-NetTCPConnection -State Listen -LocalPort $ports.LoginHttp -ErrorAction SilentlyContinue); $t++) {
			if ($t -ge 30) { throw "the login server copy did not open $($ports.LoginHttp) within 30 s ($logs\login-server.err.log)" }
			Start-Sleep 1
		}
	}
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logs\canary-$stamp.log"
	Start-Process -FilePath "$S\canary.exe" -WorkingDirectory $S -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logs\canary-$stamp.err.log"
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 420) { throw "the release server did not come online within 7 minutes ($log)" }
		if (-not (Get-RelCanary) -and $t -gt 5) { throw "the release server stopped while starting ($log)" }
		Start-Sleep 1
	}
	Write-Host "Release server online: $log"
	$bad = @(Get-Content $log | Select-String '\[(error|critical)\]|lua_pcall|Lua Script Error|stack traceback')
	Write-Host ("Its start: {0} error line(s), {1} warning line(s)" -f $bad.Count, @(Get-Content $log | Select-String '\[warning\]').Count)
	$bad | Select-Object -First 30 | ForEach-Object { Write-Host "  $($_.Line)" }
}

if ($Test) {
	if (-not (Get-RelCanary)) { throw 'the release server does not run: -Start first' }
	$log = (Get-ChildItem "$logs\canary-2*.log" -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1).FullName
	$from = (Get-Item $log).Length
	$env:TIBIAOT_LOGIN_URL = "http://127.0.0.1:$($ports.LoginHttp)/login"
	$env:TIBIAOT_BOT_STILL = '1'
	& $php "$R\setup\bot.php" (Get-Secret $secretFile 'god-email') (Get-Secret $secretFile 'god-password') 'GOD' $Seconds '/test rel_release_server' '127.0.0.1' "$($ports.Game)" | Out-Null
	Start-Sleep 1
	$fs = [IO.File]::Open($log, 'Open', 'Read', 'ReadWrite')
	try { $fs.Seek($from, 'Begin') | Out-Null; $since = (New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n" } finally { $fs.Dispose() }
	$lines = @($since | Where-Object { $_ -match '\[test |\[(error|critical)\]|lua_pcall|stack traceback' -and $_ -notmatch 'GOD has logged' })
	$lines | ForEach-Object { Write-Host $_ }
	$fails = @($lines | Where-Object { $_ -match '\[test rel_release_server\] FAIL|\[(error|critical)\]|lua_pcall|stack traceback' })
	$done = @($lines | Where-Object { $_ -match '\[test rel_release_server\] DONE' })
	if ($fails.Count -or -not $done.Count) { Write-Host "release server test: FAILED ($($fails.Count) failure line(s), finished: $($done.Count -gt 0))"; exit 1 }
	Write-Host 'release server test: all passed, no error in the log since its start'
}

if ($Stop -or $Drop) { Stop-Release }

if ($Drop) {
	if (Test-Path $S) {
		if (-not (Test-Path $marker)) { throw "$S is not this script's release server: not removed" }
		cmd /c rmdir /s /q "`"$S`""
	}
	if (Test-Path $W) { cmd /c rmdir /s /q "`"$W`"" }
	if (Invoke-Root "SHOW DATABASES LIKE '$DB'") { Invoke-Root "DROP DATABASE ``$DB``" | Out-Null; Write-Host "Release server: the database $DB dropped" }
	if (Test-Path $secretFile) { [IO.File]::Delete($secretFile) }
	Write-Host 'Release server: removed'
}
