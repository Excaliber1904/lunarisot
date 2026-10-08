# Builds the VPS upload bundle (deploy\out\tibiaot-bundle.tar.gz) from this tested local setup.
# With -Domain it also builds the player clients, pointed at https://<domain>/login.php: the game client zip and the
# Lunaris Client zip and its Android APK (deploy\ltc\build-ltc.ps1 -Android, when the signing key is on this PC), each with a
# .sha256 file. The website's Downloads page lists whatever
# client files are in its files/ folder, with sizes and checksums.
#
#   powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1
#   powershell -ExecutionPolicy Bypass -File deploy\build-bundle.ps1 -Domain play.example.com [-Trust stable-b,stable-c -Key stable-b]
# -Trust and -Key only when the spare update key takes over (deploy/ltc/UPDATE-KEYS.md). -ClientDir: the 15.11 client
# folder the release copy is made from (default: the repository's client\)
#
# The release (the release build chat, 2026-10-07; the owner's D93, D99, D100, D101): everything that reaches players
# comes from deploy/release/release-list.json, and only what it launches of ours ships; the list, the minimap's hidden
# areas and the launched sources are read from the same commit as the server files (git:HEAD), and the earlier build's
# files at the names that are uploaded are moved into this build's folder (build-<time>\previous) first. The client
# files come from tools\boss-sprites release (CipSoft's base files plus the launched objects: none today), the bundle's server files from
# deploy\release\release-datapack.php (the last commit's deploy\server-overrides without the held files, lines and items,
# with the release's server appearances; -DatapackSource dir:<folder> for tests), the minimap from the release's
# hidden areas (the list's stage). A check stops the build before anything is packed (tools\boss-sprites release-check
# and release-datapack.php check): no id of ours the list does not launch in a package, the creature pictures or the
# server's appearances, no server object a package lacks, no held file, line, item, creature, global, talkaction,
# achievement, Quest Log module or custom map in the server files. -Out: another folder than deploy\out for every file
# this writes (tests; deploy\out holds the owner's test copy of the Lunaris Client and the real update feed). The
# players' feed is also copied without the other channels' files to <Out>\update-upload (what goes to the website's
# files/update/).
# Tests of the client packages (deploy\tests\release-build-run.ps1): -GameKeyFile a test key's public half (the
# production key exists only after the VPS's first install: never a made-up file at its path) and -UpdateChannel test
# (signed with the test key, never stable-a, into <Out>\update).
param([string]$Domain, [string[]]$Trust = @(), [string]$Key = '', [string]$ClientDir = '', [string]$Out = '',
	[string]$ReleaseList = '', [string]$DatapackSource = 'git:HEAD', [string]$GameKeyFile = '',
	[ValidateSet('stable', 'test')][string]$UpdateChannel = 'stable')

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
# a folder of server files (dir:) is for tests, into their own -Out (the adversarial review's L6, 2026-10-08: a real
# build into deploy\out from a test's stand-in folder)
if ($DatapackSource -notmatch '^git:[\w./^~-]+$' -and -not $PSBoundParameters.ContainsKey('Out')) {
	throw "-DatapackSource $DatapackSource : a real build takes the server files from a commit (git:HEAD); a folder (dir:) only with a test's own -Out"
}
if (-not $Out) { $Out = "$PSScriptRoot\out" }
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
New-Item -ItemType Directory -Force $Out | Out-Null
if (-not $ClientDir) { $ClientDir = "$R\client" }
$ClientDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ClientDir)
$php = "$R\tools\php\php.exe"
$releaseTool = "$PSScriptRoot\release\release-datapack.php"
# the client's game files, checked before anything is made or moved (client chat 3, 2026-10-07): a half-done boss
# install (a lock, a leftover *.s1tmp, a file the catalog names gone) stops the build here, read only. (The release
# build chat, 2026-10-08: the earlier-files step below once ran first, and a test of this stop, package-run.ps1, moved
# the owner's files at deploy\out: lesson L58)
. "$PSScriptRoot\ltc\client-assets.ps1"
$null = Get-ClientPackageAssets -Client $ClientDir
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$Build = "$Out\build-$Stamp"
$Stage = "$Build\tibiaot-bundle"   # fresh folder each run; old build-* folders can be deleted
New-Item -ItemType Directory -Force $Stage | Out-Null

# the earlier build's files at the names that are uploaded (deploy/DEPLOY.md, steps 4 and 5) are moved into this build's
# folder first, never deleted: a build the check stops leaves nothing there to upload by mistake (the adversarial review's
# M1, 2026-10-08: the bundle of 2026-10-07 and a Lunaris Client zip with all 26 held objects sat at those names). The
# owner's copy of the Lunaris Client (<Out>\LunarisClient) stays: only a -Domain build replaces it
$previous = "$Build\previous"
foreach ($name in 'tibiaot-bundle.tar.gz', 'tibiaot-bundle.tar.gz.sha256', 'LunarisOT-client.zip', 'LunarisOT-client.zip.sha256',
	'LunarisClient-4.1-windows.zip', 'LunarisClient-4.1-windows.zip.sha256', 'update-upload') {
	if (Test-Path -LiteralPath "$Out\$name") {
		New-Item -ItemType Directory -Force $previous | Out-Null
		Move-Item -LiteralPath "$Out\$name" -Destination "$previous\$name"
		Write-Host "The earlier build's $name moved to $previous"
	}
}

# the release's inputs from the same commit as the server files (the adversarial review's M2, 2026-10-08: the list, the
# minimap's areas and the launched sources were read from the working folder, where another chat's unsaved edit would
# decide what ships): with git:<revision> and no -ReleaseList, deploy/release/release-list.json, deploy/ltc/minimap/
# hidden-areas.tsv and deploy/assets/lunaris come from that revision (git archive, byte for byte, into the build folder);
# -ReleaseList (tests) and dir: read the files as they are
$hiddenSource = "$PSScriptRoot\ltc\minimap\hidden-areas.tsv"
$launchSources = "$PSScriptRoot\assets\lunaris"
if (-not $ReleaseList -and $DatapackSource -match '^git:([\w./^~-]+)$') {
	$rev = $Matches[1]
	$fromGit = "$Build\from-git"
	New-Item -ItemType Directory -Force $fromGit | Out-Null
	# (the paths from the repository's top, as release-datapack.php's git: source reads them; through cmd: a PowerShell 5.1
	# pipe would re-encode the tar's bytes)
	$top = (& "$R\tools\git\cmd\git.exe" -C $R rev-parse --show-toplevel)
	if ($LASTEXITCODE -ne 0 -or -not $top) { throw "$R is in no git repository: git:$rev needs one" }
	cmd /c "`"$R\tools\git\cmd\git.exe`" -C `"$top`" archive --format=tar $rev deploy/release/release-list.json deploy/ltc/minimap/hidden-areas.tsv deploy/assets/lunaris | tar -xf - -C `"$fromGit`""
	if ($LASTEXITCODE -ne 0 -or -not (Test-Path "$fromGit\deploy\release\release-list.json") -or -not (Test-Path "$fromGit\deploy\ltc\minimap\hidden-areas.tsv")) {
		throw "the release list, the minimap's areas and the sources could not be taken from $rev (git archive)"
	}
	$ReleaseList = "$fromGit\deploy\release\release-list.json"
	$hiddenSource = "$fromGit\deploy\ltc\minimap\hidden-areas.tsv"
	$launchSources = "$fromGit\deploy\assets\lunaris"
	Write-Host "Release: the list, the minimap's areas and the sources as $rev has them"
}
if (-not $ReleaseList) { $ReleaseList = "$PSScriptRoot\release\release-list.json" }
$ReleaseList = (Resolve-Path -LiteralPath $ReleaseList).Path

# tools\boss-sprites\boss-sprites.exe, built from its source when there is none or a source file is newer (Go from
# tools\go, its one library from tools\gopath: nothing is downloaded)
$bossSprites = "$R\tools\boss-sprites\boss-sprites.exe"
$bossNewest = (Get-ChildItem "$R\tools\boss-sprites" -File | Where-Object { $_.Extension -in '.go', '.mod', '.sum' } | Measure-Object LastWriteTime -Maximum).Maximum
if (-not (Test-Path $bossSprites) -or (Get-Item $bossSprites).LastWriteTime -lt $bossNewest) {
	$savedGo = @{}
	foreach ($name in 'GOPATH', 'GOCACHE', 'GOPROXY', 'GOFLAGS', 'GOTOOLCHAIN', 'GOOS', 'GOARCH', 'CGO_ENABLED') { $savedGo[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
	$env:GOPATH = "$R\tools\gopath"; $env:GOCACHE = "$R\tools\gocache"; $env:GOPROXY = 'off'; $env:GOFLAGS = '-mod=mod'; $env:GOTOOLCHAIN = 'local'
	$env:GOOS = $null; $env:GOARCH = $null; $env:CGO_ENABLED = $null
	Push-Location "$R\tools\boss-sprites"
	try {
		& "$R\tools\go\bin\go.exe" build -o boss-sprites.exe .
		if ($LASTEXITCODE -ne 0) { throw 'tools\boss-sprites did not build' }
	} finally {
		Pop-Location
		foreach ($name in $savedGo.Keys) { [Environment]::SetEnvironmentVariable($name, $savedGo[$name], 'Process') }
	}
}
# a native tool that may print to stderr (PowerShell 5.1 under 'Stop' turns such a line into a fatal error: lesson
# L19): its output lines and exit code
function Invoke-Native([string]$exe, [string[]]$arguments) {
	$saved = $ErrorActionPreference
	$ErrorActionPreference = 'Continue'
	try { $lines = @(& $exe @arguments 2>&1 | ForEach-Object { "$_" }) } finally { $ErrorActionPreference = $saved }
	return [pscustomobject]@{ Lines = $lines; Exit = $LASTEXITCODE }
}

# the release's client files (tools\boss-sprites release): a copy of the client folder with CipSoft's base files and
# only what the list launches of ours, and the server's appearances that go with it; the client itself is only read
Write-Host "Release: the client files from $ClientDir and $ReleaseList"
$rel = Invoke-Native $bossSprites @('release', '-list', $ReleaseList, '-client', $ClientDir, '-src', $launchSources, '-out', "$Build\release")
$rel.Lines | Where-Object { $_ -notmatch '^left out: ' } | ForEach-Object { "  $_" }
@($rel.Lines | Where-Object { $_ -match '^left out: ' }) | ForEach-Object { "  " + ($(if ($_.Length -gt 200) { $_.Substring(0, 200) + '...' } else { $_ })) }
if ($rel.Exit -ne 0) { throw 'the release of the client files failed (tools\boss-sprites release, listed above)' }
$releaseClient = "$Build\release\client"
$releaseServer = "$Build\release\server\appearances.dat"
# the release's minimap: the hidden areas as the list's stage has them (deploy\release\release-datapack.php minimap)
$hiddenAreas = "$Build\hidden-areas.tsv"
$mm = Invoke-Native $php @($releaseTool, 'minimap', '--list', $ReleaseList, '--tsv', $hiddenSource, '--out', $hiddenAreas)
$mm.Lines | ForEach-Object { "  $_" }
if ($mm.Exit -ne 0) { throw 'the release''s minimap areas failed (listed above)' }

# the release copy's game files, checked the same way: the packages take only what its catalog names, the map files,
# the catalog and assets.json, never a boss install's lunaris-* or *.s1tmp files nor the base files the catalog no
# longer names (deploy\ltc\client-assets.ps1)
$clientPackage = Get-ClientPackageAssets -Client $releaseClient
Write-Host ("Client files (the release copy): {0} the catalog names, {1} map files; {2} left out of the packages" -f $clientPackage.Named, $clientPackage.Maps, $clientPackage.LeftOut.Count)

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
# (-GameKeyFile: the same variable, PowerShell names ignore case; given only by tests)
if (-not $gameKeyFile) { $gameKeyFile = "$PSScriptRoot\keys\game-key-production.txt" }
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

Write-Host "Bundle: Canary v3.6.1 datapack + the release's server files ($DatapackSource without the held content)"
Copy-Item "$R\_downloads\canary-src.zip" "$Stage\canary-src.zip"
# (never the working folder: another chat's unsaved files and half-done edits would ship; the release list's held files,
# lines and items left out, the release's server appearances in; release-held.txt for install.sh, which moves a held file
# an earlier bundle shipped out of the server)
$dp = Invoke-Native $php @($releaseTool, 'build', '--list', $ReleaseList, '--out', "$Stage\server-overrides", '--server-appearances', $releaseServer, '--source', $DatapackSource, '--held-out', "$Stage\release-held.txt")
$dp.Lines | ForEach-Object { "  $_" }
if ($dp.Exit -ne 0) { throw 'the release''s server files hold held content, or the release list no longer fits them (listed above)' }
Get-ChildItem "$Stage\server-overrides" -Recurse -File -Include *.lua | ForEach-Object { Write-Lf $_.FullName $_.FullName }
Copy-Item $ReleaseList "$Stage\release-list.json"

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
$assets = "$releaseClient\assets"
$keep = @((Get-Content "$assets\catalog-content.json" -Raw | ConvertFrom-Json) | Where-Object { $_.type -in 'appearances', 'sprite' } | ForEach-Object { $_.file })
Copy-Item "$assets\catalog-content.json" "$Stage\creatureimages\assets\"
foreach ($f in $keep) { Copy-Item "$assets\$f" "$Stage\creatureimages\assets\$f" }
Write-Host ("  {0} sprite files" -f $keep.Count)

# the release check, before anything is packed: what the VPS gets holds nothing the release list keeps out
Write-Host "Release check: the release's client files, the creature pictures, the server files"
$chk = Invoke-Native $bossSprites @('release-check', '-list', $ReleaseList, '-src', $launchSources, '-server', "$Stage\server-overrides\data\items\appearances.dat", '-assets', "$releaseClient\assets;$Stage\creatureimages\assets", '-files', "$releaseClient;$Stage\creatureimages")
$chk.Lines | ForEach-Object { "  $_" }
$dpc = Invoke-Native $php @($releaseTool, 'check', '--list', $ReleaseList, '--dir', "$Stage\server-overrides")
$dpc.Lines | ForEach-Object { "  $_" }
if ($chk.Exit -ne 0 -or $dpc.Exit -ne 0) { throw 'the release check found held content: nothing is packed (listed above)' }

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
	# ($Build's own path, written out: deploy\ltc\feasibility\package-run.ps1 runs the lines from here to the config.ini step)
	$cs = "$Out\build-$Stamp\LunarisOT-client"
	# the release copy without this PC's personal files, and only the package's assets (deploy\ltc\client-assets.ps1)
	$staged = New-StandardClientStage -Client $releaseClient -To $cs
	Write-Host ("  assets: {0} files the catalog names, {1} map files, the catalog, assets.json and its .sha256; left out: {2} files" -f $staged.Named, $staged.Maps, $staged.LeftOut.Count)

	$ini = [IO.File]::ReadAllText("$releaseClient\conf\config.ini.original")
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
	# the release check on the Standard Client's files, before its zip
	$chk = Invoke-Native $bossSprites @('release-check', '-list', $ReleaseList, '-src', $launchSources, '-server', $releaseServer, '-assets', "$cs\assets", '-files', $cs)
	$chk.Lines | ForEach-Object { "  $_" }
	if ($chk.Exit -ne 0) { throw 'the release check found held content in the Standard Client''s files: no zip is made (listed above)' }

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
		# (the release copy's game files, the release's minimap areas, and the release check before build-ltc makes its zip)
		$ltcArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\ltc\build-ltc.ps1", '-Version', '4.1', '-LoginUrl', "$base/login.php", '-WebsiteUrl', $base, '-Out', $Out, '-GameKeyFile', $gameKeyFile, '-Exe', $ltcExe,
			'-ClientDir', $releaseClient, '-HiddenAreas', $hiddenAreas, '-ReleaseList', $ReleaseList, '-ReleaseServer', $releaseServer, '-Channel', $UpdateChannel)
		if ($Trust.Count) { $ltcArgs += @('-Trust', ($Trust -join ',')) }
		Write-Host "Client: the Android app is paused (D66): no APK is built"
		& powershell.exe @ltcArgs
		if ($LASTEXITCODE -ne 0) { throw "Lunaris Client build failed" }
		# the players' update feed and zip: a signed stable release of this client (stable-a; a committed build), its
		# baseline written into the folder, and the zip made from that folder (the zip and a Setup carry the baseline, so a
		# copy unpacked or installed over a newer one is set right by its next update check). Upload <Out>\update-upload's
		# objects/, then lists/, then stable/release.json to the website's files/update/ (deploy/DEPLOY.md)
		$relArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\ltc\release-update.ps1", '-Client', "$Out\LunarisClient", '-Channel', $UpdateChannel, '-Feed', "$Out\update", '-Baseline', '-Zip')
		if ($Key) { $relArgs += @('-Key', $Key) }
		& powershell.exe @relArgs
		if ($LASTEXITCODE -ne 0) { throw "the Lunaris Client's release failed (release-update.ps1)" }
		# what goes to the website: this release's release.json, its lists and only the objects they name (the feed folder
		# keeps every channel's objects: on 2026-10-07 the test channel's held the Phase Regalia's pictures), each game file
		# the release names being the checked one, and every checked game file named
		Write-Host "Release check: the update feed's files to upload ($Out\update-upload)"
		$upload = "$Out\update-upload"
		if (Test-Path $upload) { Remove-Item $upload -Recurse -Force }
		New-Item -ItemType Directory -Force "$upload\objects", "$upload\lists", "$upload\$UpdateChannel" | Out-Null
		$envelope = [IO.File]::ReadAllText("$Out\update\$UpdateChannel\release.json") | ConvertFrom-Json
		$payload = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($envelope.payload)) | ConvertFrom-Json
		$things = "$Out\LunarisClient\data\things\1511"
		$named = @{}
		foreach ($list in $payload.lists.PSObject.Properties) {
			$listFile = "$Out\update\lists\$($list.Value.sha256).json"
			[IO.File]::Copy($listFile, "$upload\lists\$($list.Value.sha256).json", $true)
			foreach ($e in ([IO.File]::ReadAllText($listFile) | ConvertFrom-Json).files) {
				if ($e.h -notmatch '^[0-9a-f]{64}$') { throw "the feed's list $($list.Name) names an object that is no SHA-256: $($e.h)" }
				[IO.File]::Copy("$Out\update\objects\$($e.h)", "$upload\objects\$($e.h)", $true)
				if ($e.p.StartsWith('data/things/1511/')) {
					$local = Join-Path $things $e.p.Substring(17).Replace('/', '\')
					if (-not (Test-Path -LiteralPath $local) -or (Get-FileHash -LiteralPath $local -Algorithm SHA256).Hash.ToLower() -ne $e.h) { throw "the feed's $($e.p) is not the checked game file" }
					$named[$e.p.Substring(17).Replace('/', '\').ToLowerInvariant()] = $true
				}
			}
		}
		$unnamed = @(Get-ChildItem $things -Recurse -File | Where-Object { -not $named.ContainsKey($_.FullName.Substring($things.Length + 1).ToLowerInvariant()) })
		if ($unnamed.Count) { throw "the feed leaves out $($unnamed.Count) checked game file(s) ($($unnamed[0].Name))" }
		[IO.File]::Copy("$Out\update\$UpdateChannel\release.json", "$upload\$UpdateChannel\release.json", $true)
		Write-Host ("  {0} objects, {1} game files the release names, each the checked one" -f @(Get-ChildItem "$upload\objects" -File).Count, $named.Count)
	} else {
		Write-Host "Client: the Lunaris Client is skipped (OTClient 4.1 files not in otclient\4.1)"
	}
}

Write-Host "Done. Files are in $Out"
