# Builds the VPS upload bundle (deploy\out\tibiaot-bundle.tar.gz) from this tested local setup.
# With -Domain it also builds the player clients, pointed at https://<domain>/login.php: the game client zip and the
# Lunaris Client zip and its Android APK (deploy\ltc\build-ltc.ps1 -Android, when the signing key is on this PC), each with a
# .sha256 file. The website's Downloads page lists whatever
# client files are in its files/ folder, with sizes and checksums.
#
#   powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1
#   powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1 -Domain play.example.com [-Trust stable-b,stable-c -Key stable-b]
# -Trust and -Key only when the spare update key takes over (deploy/ltc/UPDATE-KEYS.md). -ClientDir: the 15.11 client
# folder (default: the repository's client\)
param([string]$Domain, [string[]]$Trust = @(), [string]$Key = '', [string]$ClientDir = '')

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$Out = "$PSScriptRoot\out"
# the client's game files, checked before anything is built (client chat 3, 2026-10-07): the packages take only what
# its catalog names, the map files, the catalog and assets.json, never a boss install's lunaris-* or *.s1tmp files nor
# the base files the catalog no longer names (deploy\ltc\client-assets.ps1); a half-done install stops the build here
if (-not $ClientDir) { $ClientDir = "$R\client" }
$ClientDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ClientDir)
. "$PSScriptRoot\ltc\client-assets.ps1"
$clientPackage = Get-ClientPackageAssets -Client $ClientDir
Write-Host ("Client files ({0}): {1} the catalog names, {2} map files; {3} left out of the packages" -f $ClientDir, $clientPackage.Named, $clientPackage.Maps, $clientPackage.LeftOut.Count)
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

Write-Host "Bundle: our engine fixes (install.sh builds Canary with them on the VPS)"
# LunarisOT's own Canary (engine chat K, 2026-10-07; deploy/linux/build-canary.sh): the diffs deploy\canary\build-canary.ps1
# applies on this PC, in its order (Sort-Object Name), byte for byte, with MANIFEST.sha256 in that order ("<sha256>  <name>"
# per line): the build refuses a folder whose diffs are not exactly these. Then the build script and its approved download
# list (LF).
$fixes = @(Get-ChildItem "$PSScriptRoot\canary\fixes" -Filter *.diff | Sort-Object Name)
if (-not $fixes) { throw "no engine fixes in deploy\canary\fixes" }
New-Item -ItemType Directory -Force "$Stage\canary-fixes" | Out-Null
$manifest = foreach ($f in $fixes) {
	# (git apply on Linux would fail on a diff an editor saved with CRLF line ends)
	if ([IO.File]::ReadAllText($f.FullName).Contains("`r")) { throw "$($f.Name) has CRLF line ends: make it again (deploy\canary\make-fix.ps1)" }
	Copy-Item $f.FullName "$Stage\canary-fixes\$($f.Name)"
	'{0}  {1}' -f (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower(), $f.Name
}
[IO.File]::WriteAllText("$Stage\canary-fixes\MANIFEST.sha256", (($manifest -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
# (the copies checked against the repository's: the count and every sha256)
if (@(Get-ChildItem "$Stage\canary-fixes" -Filter *.diff).Count -ne $fixes.Count) { throw "canary-fixes: not every diff was copied" }
foreach ($line in $manifest) {
	$want, $name = $line -split '  ', 2
	if ((Get-FileHash "$Stage\canary-fixes\$name" -Algorithm SHA256).Hash.ToLower() -ne $want) { throw "canary-fixes: $name differs from the repository's" }
}
Write-Lf "$PSScriptRoot\linux\build-canary.sh" "$Stage\build-canary.sh"
Write-Lf "$PSScriptRoot\linux\canary-build-downloads.txt" "$Stage\canary-build-downloads.txt"
Write-Host ("  {0} diffs and MANIFEST.sha256, build-canary.sh, canary-build-downloads.txt" -f $fixes.Count)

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
$assets = "$ClientDir\assets"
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
	# the client folder without this PC's personal files, and only the package's assets (deploy\ltc\client-assets.ps1)
	$staged = New-StandardClientStage -Client $ClientDir -To $cs
	Write-Host ("  assets: {0} files the catalog names, {1} map files, the catalog, assets.json and its .sha256; left out: {2} files" -f $staged.Named, $staged.Maps, $staged.LeftOut.Count)

	$ini = [IO.File]::ReadAllText("$ClientDir\conf\config.ini.original")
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
		$ltcArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\ltc\build-ltc.ps1", '-Version', '4.1', '-LoginUrl', "$base/login.php", '-WebsiteUrl', $base, '-Out', $Out, '-GameKeyFile', $gameKeyFile, '-Exe', $ltcExe, '-ClientDir', $ClientDir)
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
