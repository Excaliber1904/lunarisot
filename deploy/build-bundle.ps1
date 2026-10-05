# Builds the VPS upload bundle (deploy\out\tibiaot-bundle.tar.gz) from this tested local setup.
# With -Domain it also builds the player clients, pointed at https://<domain>/login.php: the game client zip and the
# Lunaris Client zip and its Android APK (deploy\ltc\build-ltc.ps1 -Android, when the signing key is on this PC), each with a
# .sha256 file. The website's Downloads page lists whatever
# client files are in its files/ folder, with sizes and checksums.
#
#   powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1
#   powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1 -Domain play.example.com [-Trust stable-b,stable-c -Key stable-b]
# -Trust and -Key only when the spare update key takes over (deploy/ltc/UPDATE-KEYS.md)
param([string]$Domain, [string[]]$Trust = @(), [string]$Key = '')

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$Out = "$PSScriptRoot\out"
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Stage = "$Out\build-$Stamp\tibiaot-bundle"   # fresh folder each run; old build-* folders can be deleted
New-Item -ItemType Directory -Force $Stage | Out-Null

function Write-Lf([string]$src, [string]$dst) {
	# Linux scripts must have LF line endings and no BOM.
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}

Write-Host "Bundle: installer and scripts"
Write-Lf "$PSScriptRoot\linux\install.sh" "$Stage\install.sh"
Write-Lf "$PSScriptRoot\config-settings.lua" "$Stage\config-settings.lua"
New-Item -ItemType Directory -Force "$Stage\setup", "$Stage\login-server" | Out-Null
Write-Lf "$PSScriptRoot\linux\backup.sh" "$Stage\setup\backup.sh"
Write-Lf "$PSScriptRoot\linux\restore.sh" "$Stage\setup\restore.sh"
Write-Lf "$PSScriptRoot\linux\healthcheck.sh" "$Stage\setup\healthcheck.sh"
Write-Lf "$PSScriptRoot\linux\tibiaot" "$Stage\setup\tibiaot"
# Every setup PHP script except the local-only router for PHP's built-in web server.
foreach ($f in Get-ChildItem "$R\setup\*.php" | Where-Object Name -ne 'php-router.php') {
	Write-Lf $f.FullName "$Stage\setup\$($f.Name)"
}
# The payment keys template: install.sh makes /opt/tibiaot/payments.local.php from it once (the owner fills it in).
Write-Lf "$PSScriptRoot\payments.example.php" "$Stage\setup\payments.example.php"
# The Discord bridge settings template: install.sh makes /opt/tibiaot/discord.local.php from it once (deploy/DISCORD.md).
Write-Lf "$PSScriptRoot\discord.example.php" "$Stage\setup\discord.example.php"

# LunarisOT's own game-login key (client launch chat, 2026-10-04): the VPS makes it at its first install; its public half,
# copied back to deploy\keys\game-key-production.txt, goes into the clients and into the bundle, where install.sh refuses
# a key.pem that does not match it (a new host without the old key would otherwise lock every client out)
$gameKeyFile = "$PSScriptRoot\keys\game-key-production.txt"
if (Test-Path $gameKeyFile) {
	# checked whole (a copy saved as UTF-16, cut short or edited must not reach the clients or install.sh's guard): the
	# hex is a 1024-bit modulus, the decimal is the same number, the fingerprint is sha256(hex)'s first 16; the bundle
	# gets a plain ASCII copy with LF line ends (install.sh reads it with sed)
	$gk = @{}
	foreach ($line in Get-Content $gameKeyFile) { if ($line -match '^(hex|decimal|fingerprint)=(.+)$') { $gk[$Matches[1]] = $Matches[2].Trim() } }
	if ($gk.hex -cnotmatch '^[89A-F][0-9A-F]{255}$') { throw "$gameKeyFile : no 1024-bit hex= line (copy /opt/tibiaot/server/key.pub.txt again: deploy/DEPLOY.md, step 4)" }
	Add-Type -AssemblyName System.Numerics
	if ([System.Numerics.BigInteger]::Parse('0' + $gk.hex, 'AllowHexSpecifier').ToString() -ne $gk.decimal) { throw "$gameKeyFile : decimal= is not the hex= number" }
	$fp = (([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($gk.hex)) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 16)
	if ($gk.fingerprint -ne $fp) { throw "$gameKeyFile : fingerprint= is not this key's ($fp)" }
	[IO.File]::WriteAllText("$Stage\game-key.pub.txt", "hex=$($gk.hex)`ndecimal=$($gk.decimal)`nfingerprint=$fp`n", [Text.Encoding]::ASCII)
	Write-Host "Bundle: the production game key's public half (fingerprint $fp)"
} else {
	Write-Host "Bundle: no production game key yet (the first install makes it: deploy/DEPLOY.md, step 4: The game login key)"
}

Write-Host "Bundle: Canary v3.6.1 datapack + TibiaOT server overrides"
Copy-Item "$R\_downloads\canary-src.zip" "$Stage\canary-src.zip"
robocopy "$PSScriptRoot\server-overrides" "$Stage\server-overrides" /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
Get-ChildItem "$Stage\server-overrides" -Recurse -File -Include *.lua | ForEach-Object { Write-Lf $_.FullName $_.FullName }

Write-Host "Bundle: login server (Linux build)"
$ls = "$PSScriptRoot\bundle\login-server\login-server"
if (-not (Test-Path $ls)) { throw "Missing $ls - cross-compile the login server first (see DEPLOY.md)." }
Copy-Item $ls "$Stage\login-server\login-server"

Write-Host "Bundle: website (MyAAC 2.x with libraries, without local settings or caches)"
$web = "$R\website"
robocopy $web "$Stage\website" /E /NFL /NDL /NJH /NJS /NP `
	/XF config.local.php `
	/XD "$web\system\cache" "$web\system\logs" "$web\system\php_sessions" "$web\files" "$web\images\outfits" | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
foreach ($d in 'system\cache', 'system\logs', 'system\php_sessions') { New-Item -ItemType Directory -Force "$Stage\website\$d" | Out-Null }
if (Test-Path "$Stage\website\login.php") { throw "website\login.php must not be shipped" }
# The Server Info page (website/plugins/lunaris-site) is built from deploy/SERVER-INFO.md; on the VPS it reads this copy
New-Item -ItemType Directory -Force "$Stage\website\plugins\lunaris-site\data" | Out-Null
Copy-Item "$PSScriptRoot\SERVER-INFO.md" "$Stage\website\plugins\lunaris-site\data\SERVER-INFO.md"

Write-Host "Bundle: outfit pictures (tools/creatureimages for Linux and the 15.11 client's sprites)"
# The website draws each outfit or mount look on its first view (website/plugins/lunaris-site/lib/Outfit.php);
# install.sh puts these in /opt/tibiaot/creatureimages. Only the sprite sheets, their catalog and the appearances.
New-Item -ItemType Directory -Force "$Stage\creatureimages\assets" | Out-Null
$goEnv = @{ GOOS = 'linux'; GOARCH = 'amd64'; CGO_ENABLED = '0'; GOFLAGS = '-mod=mod'; GOPROXY = 'off' }
$saved = @{}
foreach ($k in $goEnv.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k, 'Process'); [Environment]::SetEnvironmentVariable($k, $goEnv[$k], 'Process') }
Push-Location "$R\tools\creatureimages"
try {
	& "$R\tools\go\bin\go.exe" build -trimpath -o "$Stage\creatureimages\creatureimages" .
	if ($LASTEXITCODE -ne 0) { throw "creatureimages: the Linux build failed" }
} finally {
	Pop-Location
	foreach ($k in $goEnv.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k], 'Process') }
}
$assets = "$R\client\assets"
$keep = @((Get-Content "$assets\catalog-content.json" -Raw | ConvertFrom-Json) | Where-Object { $_.type -in 'appearances', 'sprite' } | ForEach-Object { $_.file })
Copy-Item "$assets\catalog-content.json" "$Stage\creatureimages\assets\"
foreach ($f in $keep) { Copy-Item "$assets\$f" "$Stage\creatureimages\assets\$f" }
Write-Host ("  {0} sprite files" -f $keep.Count)

Write-Host "Packing tibiaot-bundle.tar.gz"
tar -czf "$Out\tibiaot-bundle.tar.gz" -C (Split-Path $Stage) tibiaot-bundle
if ($LASTEXITCODE -ne 0) { throw "tar failed" }
$hash = (Get-FileHash "$Out\tibiaot-bundle.tar.gz" -Algorithm SHA256).Hash.ToLower()
"{0}  tibiaot-bundle.tar.gz" -f $hash | Set-Content -Encoding ascii "$Out\tibiaot-bundle.tar.gz.sha256"
Write-Host ("  {0:N1} MB  sha256 {1}" -f ((Get-Item "$Out\tibiaot-bundle.tar.gz").Length / 1MB), $hash)

if ($Domain -and -not (Test-Path $gameKeyFile)) {
	# the clients carry the server's game key: without it they could never enter the game
	Write-Host "Client: skipped. Install the bundle first; then copy the VPS's /opt/tibiaot/server/key.pub.txt to"
	Write-Host "        $gameKeyFile and run this again for the clients (deploy/DEPLOY.md, step 4: The game login key)."
	$Domain = ''
}
if ($Domain) {
	if ($Domain -notmatch '^[A-Za-z0-9.-]+$') { throw "Invalid domain: $Domain" }
	Write-Host "Client: building LunarisOT-client for https://$Domain"
	$cs = "$Out\build-$Stamp\LunarisOT-client"
	# Never ship this PC's own client data: conf\clientoptions.json holds the login e-mail, hotkeys and settings;
	# characterdata, minimap, screenshots, crashdump and log are personal; cache held CipSoft's news (Compendium),
	# OTServBR's example events and old online numbers, read-only, so the client never replaced them with ours.
	# A fresh client creates all of them itself.
	$personal = 'cache', 'characterdata', 'crashdump', 'log', 'minimap', 'screenshots' | ForEach-Object { "$R\client\$_" }
	robocopy "$R\client" $cs /E /NFL /NDL /NJH /NJS /NP /XF Qt6WebEngineCore.rar .gitattributes .gitignore clientoptions.json /XD @personal | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
	foreach ($d in 'cache', 'log') { New-Item -ItemType Directory -Force "$cs\$d" | Out-Null }
	$leak = Get-ChildItem -Recurse -File $cs | Where-Object { $_.Name -eq 'clientoptions.json' -or $_.FullName -match '\\(characterdata|minimap|screenshots|crashdump)\\' }
	if ($leak) { throw "personal client data in the zip: $($leak[0].FullName)" }

	$ini = [IO.File]::ReadAllText("$R\client\conf\config.ini.original")
	$base = "https://$Domain"
	$ini = $ini -replace 'http://127\.0\.0\.1/{0,2}', "$base/"
	$ini = $ini -replace '(?m)^(loginWebService|clientWebService|accountCreationClientServices)=.*$', "`$1=$base/login.php"
	$ini = $ini -replace '(?m)^createAccountUrl=.*$', "createAccountUrl=$base/account/create"
	$ini = $ini -replace '(?m)^lostAccountUrl=.*$', "lostAccountUrl=$base/account/lost"
	$ini = $ini -replace '(?m)^accessAccountUrl=.*$', "accessAccountUrl=$base/account/manage"
	# the login screen's Hint panel: next events and LunarisOT tips (website/plugins/lunaris-client)
	$ini = $ini -replace '(?m)^hintsUrl=.*$', "hintsUrl=$base/client/hints"
	[IO.File]::WriteAllText("$cs\conf\config.ini", $ini, (New-Object Text.UTF8Encoding $false))
	if ($ini -match '127\.0\.0\.1') { throw "config.ini still references 127.0.0.1" }
	# the server's own game key instead of the OTServ key (on the staged copy; this PC's client keeps its own)
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\patch-standard-client.ps1" -Exe "$cs\bin\client.exe" -KeyFile $gameKeyFile
	if ($LASTEXITCODE -ne 0) { throw "the Standard Client's game key could not be set" }
	if (Test-Path "$cs\bin\client.exe.otkey") { [IO.File]::Delete("$cs\bin\client.exe.otkey") }

	$zip = "$Out\LunarisOT-client.zip"
	tar -a -cf $zip -C (Split-Path $cs) LunarisOT-client
	if ($LASTEXITCODE -ne 0) { throw "zip failed" }
	$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
	"{0}  LunarisOT-client.zip" -f $hash | Set-Content -Encoding ascii "$zip.sha256"
	Write-Host ("  {0:N0} MB  {1}  sha256 {2}" -f ((Get-Item $zip).Length / 1MB), $zip, $hash)
	Select-String "$cs\conf\config.ini" -Pattern '^(loginWebService|clientWebService|createAccountUrl)=' | ForEach-Object { "  " + $_.Line }

	# the Lunaris Client (OTClient with our helpers, deploy\ltc): needs the OTClient release files in otclient\<version>
	# (downloaded once with the owner's approval); same login address and website as the game client
	if (Test-Path "$R\otclient\4.1\otclient-windows-solution-opengl.zip") {
		Write-Host "Client: building the Lunaris Client for https://$Domain"
		# our own exe (D73; deploy\ltc\build-otc.ps1 makes it): crash reports, Remember Me protected by Windows and our C++
		# fixes (security review, 2026-10-04: the bundle shipped OTClient's release exe)
		$ltcExe = 'C:\ltcb\bin\otclient_gl_x64.exe'
		if (-not (Test-Path $ltcExe)) { throw "our client exe is not built: deploy\ltc\build-otc.ps1 makes $ltcExe" }
		# no Android app: paused by the owner (2026-10-04, D66: "lets halt for now ... we may continue in the future once we
		# have a stable pc version"); build-ltc.ps1 -Android still works for when it comes back (deploy/ltc/ANDROID.md)
		$ltcArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\ltc\build-ltc.ps1", '-Version', '4.1', '-LoginUrl', "$base/login.php", '-WebsiteUrl', $base, '-Out', $Out, '-GameKeyFile', $gameKeyFile, '-Exe', $ltcExe)
		if ($Trust.Count) { $ltcArgs += @('-Trust', ($Trust -join ',')) }
		Write-Host "Client: the Android app is paused (D66): no APK is built"
		& powershell.exe @ltcArgs
		if ($LASTEXITCODE -ne 0) { throw "Lunaris Client build failed" }
		# the players' update feed and zip: a signed stable release of this client (stable-a; a committed build), its
		# baseline written into the folder, and the zip made from that folder (the zip and a Setup carry the baseline, so a
		# copy unpacked or installed over a newer one is set right by its next update check). Upload the feed's objects/,
		# then lists/, then stable/release.json to the website's files/update/ (deploy/DEPLOY.md)
		$relArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\ltc\release-update.ps1", '-Client', "$Out\LunarisClient", '-Channel', 'stable', '-Feed', "$Out\update", '-Baseline', '-Zip')
		if ($Key) { $relArgs += @('-Key', $Key) }
		& powershell.exe @relArgs
		if ($LASTEXITCODE -ne 0) { throw "the Lunaris Client's release failed (release-update.ps1)" }
	} else {
		Write-Host "Client: the Lunaris Client is skipped (OTClient 4.1 files not in otclient\4.1)"
	}
}

Write-Host "Done. Files are in $Out"
