# Checks the server name and branding that players see, against deploy/config-settings.lua: the login server's
# world list (what the client shows), the status protocol (server lists read it), the website title and the
# Downloads link, then logs a character into the game. Needs the local stack running (START-SERVER.bat).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\branding-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$failed = 0
function Check([bool]$ok, [string]$text) {
	if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ }
}
function Setting([string]$key) {
	$m = Select-String -Path "$R\deploy\config-settings.lua" -Pattern "^$key\s*=\s*(.*)$"
	if (-not $m) { throw "$key not in config-settings.lua" }
	$m.Matches[0].Groups[1].Value.Trim().Trim('"')
}
$name = Setting 'serverName'
$motd = Setting 'serverMotd'

# Login server (the client's world list); also proves its SERVER_NAME matches config.lua (it refuses otherwise).
$accounts = Get-Content "$R\setup\accounts.local.sql" -Raw
$password = [regex]::Match($accounts, 'email: @player1\s+password: (\S+)').Groups[1].Value
$body = @{ type = 'login'; email = '@player1'; password = $password } | ConvertTo-Json
$reply = Invoke-RestMethod -Uri 'http://127.0.0.1:8088/login' -Method Post -Body $body -ContentType 'application/json'
$worlds = @($reply.playdata.worlds)
Check ($worlds.Count -eq 1 -and $worlds[0].name -ceq $name) "login server lists one world named '$name' (got '$($worlds.name -join ', ')')"
$character = @($reply.playdata.characters)[0].name

# Status protocol (port 7171), as MyAAC and the server lists query it.
$client = New-Object Net.Sockets.TcpClient('127.0.0.1', 7171)
$stream = $client.GetStream()
$request = [byte[]](6, 0, 0xFF, 0xFF) + [Text.Encoding]::ASCII.GetBytes('info')
$stream.Write($request, 0, $request.Length)
$stream.ReadTimeout = 5000
$buffer = New-Object byte[] 65536; $read = 0
try { while (($n = $stream.Read($buffer, $read, $buffer.Length - $read)) -gt 0) { $read += $n } } catch {}
$client.Close()
[xml]$status = [Text.Encoding]::UTF8.GetString($buffer, 0, $read)
$si = $status.tsqp.serverinfo
Check ($si.servername -ceq $name) "status protocol servername '$($si.servername)'"
Check ($si.location -ceq (Setting 'location')) "status protocol location '$($si.location)'"
Check ($status.tsqp.owner.name -ceq (Setting 'ownerName')) "status protocol owner '$($status.tsqp.owner.name)'"
Check ($status.tsqp.motd -ceq $motd) "status protocol MOTD"

# Website: title and the Downloads page's client link.
$page = Invoke-WebRequest -UseBasicParsing 'http://localhost:8080/'
Check ($page.Content -match "<title>[^<]*$([regex]::Escape($name))[^<]*</title>") "website title contains '$name'"
Check ($page.Content -notmatch 'TibiaOT|OTServBR') "website home page has no 'TibiaOT'/'OTServBR' text"
$downloads = Invoke-WebRequest -UseBasicParsing 'http://localhost:8080/downloads'
# the theme writes links from the site root (MyAAC's <base href>): "files/..." as well as "/files/..."
# (R1, 2026-10-16: D104, e2c18a19: the Lunaris Client's zip is the only client offered; the check asked for the Standard
# Client's "<name>-client.zip", which the page never lists since)
Check ($downloads.Content -match '["/]files/LunarisClient-[\d.]+-windows\.zip') "Downloads page links the Lunaris Client (files/LunarisClient-<version>-windows.zip)"
Check ($downloads.Content -notmatch ('["/]files/' + [regex]::Escape($name) + '-client\.zip')) "Downloads page does not link the Standard Client's files/$name-client.zip (D104)"
Check (Test-Path "$R\website\files\$name-client.zip") "local client zip website\files\$name-client.zip exists"

# Game login with that character (checks the game server accepts logins after the rename). The password goes in over
# standard input ("-"), never on a command line (a process list shows those)
$out = $password | & "$R\tools\php\php.exe" "$R\setup\test-game-login.php" '@player1' - $character 2>&1
Check ($LASTEXITCODE -eq 0) "game login as '$character': $($out | Select-Object -Last 1)"

if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host "All branding checks passed"
