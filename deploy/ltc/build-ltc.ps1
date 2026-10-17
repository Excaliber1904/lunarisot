# Builds the Lunaris Client (LTC, D1/D6) for Windows from the OTClient release (opentibiabr/otclient, MIT; downloaded
# with the owner's approval into otclient\<version>\, not in git) plus our overlay deploy\ltc\client\ and our 15.11
# client's assets. Only Lua modules, config and assets change: no C++ (LAUNCH-PROMPT Phase 4).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\build-ltc.ps1 [-Version 4.1] [-LoginUrl http://127.0.0.1:8088/login]
#     [-WebsiteUrl http://localhost:8080] [-Out deploy\out]
# Output: <Out>\LunarisClient-<version>-windows.zip (+ .sha256) and the unpacked folder <Out>\LunarisClient\.
# Every text patch is checked: if a newer OTClient changed the patched line, the build stops instead of shipping it.
# -Android also builds <Out>\LunarisClient-<version>-android.apk (no sounds, the recommended one) and
# <Out>\LunarisClient-<version>-android-sounds.apk (+ .sha256 each) from the same files (deploy/ltc/ANDROID.md):
# OTClient's release APK with our game package, name, package id and icon, signed with our key (kept outside git:
# -KeyStore, default %USERPROFILE%\LunarisOT-signing\lunaris-client-release.jks, password in keystore-password.txt
# beside it). Needs tools\jdk17, tools\android-sdk\build-tools\36.1.0 and tools\apktool (owner-approved downloads).
param(
	[string]$Version = '4.1',
	[string]$LoginUrl = 'http://127.0.0.1:8088/login',
	[string]$WebsiteUrl = 'http://localhost:8080',
	[string]$Out = '',
	[switch]$Android,
	[string]$KeyStore = "$env:USERPROFILE\LunarisOT-signing\lunaris-client-release.jks",
	[string]$KeyPasswordFile = '',
	[int]$AndroidVersionCode = 1,
	# the client's settings folder in %APPDATA%\lunarisot\ and its log name; a test build (-SettingsName
	# lunarisclient-test) never shares settings with a player's client running on the same PC
	[string]$SettingsName = 'lunarisclient',
	# stop after step 2c: OTClient's files with the upstream fixes and ours, before our overlay and text patches (the
	# base deploy/ltc/make-fix.ps1 makes new fixes against)
	[switch]$FixBase,
	# test builds only: folders of test mods copied into mods\ (e.g. the wheel prototype, a suite that must run on the
	# phone: the APK carries only what the build put in); refused for the players' folder deploy\out. Several folders:
	# comma-separated (powershell -File passes "a,b" as one text)
	[string[]]$TestMods = @(),
	# LunarisOT's own game-login key, its public half (key.pub.txt: hex=, decimal=, fingerprint=; deploy\new-game-key.ps1
	# here, deploy/linux/install.sh on the VPS). Default: server\key.pub.txt for a build that logs in on this PC, and
	# deploy\keys\game-key-production.txt (copied from the VPS) for any other login address; a build for another address
	# without it stops (it could never enter the game)
	[string]$GameKeyFile = '',
	# the self-update (client launch chat, 2026-10-04; brief A): the channel this build follows (stable: the players';
	# test: the owner's copy and our test builds, whose key players' clients never trust) and the feed's address.
	# Defaults: a build that logs in on this PC is "test" with no feed (no update check unless -UpdateUrl is given);
	# any other is "stable" with <WebsiteUrl>/files/update/. Plain http:// only to this computer, for the test channel
	[ValidateSet('', 'stable', 'test')][string]$Channel = '',
	[string]$UpdateUrl = '',
	# the update keys this build trusts (default: stable-a and stable-b, or test); a takeover by the spare names its own
	[string[]]$Trust = @(),
	# our own exe (deploy\ltc\build-otc.ps1, D73) in place of the OTClient release's otclient_gl_x64.exe, which stays the
	# default and the rollback (D65)
	[string]$Exe = '',
	# the 15.11 client folder the game files come from (default: the repository's client\; a test gives a scratch copy,
	# deploy\ltc\feasibility\package-run.ps1)
	[string]$ClientDir = '',
	# the release (deploy\build-bundle.ps1; the owner's D101, 2026-10-07): the squares the minimap leaves off (default:
	# deploy\ltc\minimap\hidden-areas.tsv; the release's copy follows deploy/release/release-list.json's stage), and the
	# release list and the server's appearances that the game files are checked against before the zip is made
	# (tools\boss-sprites release-check: no id of ours the list does not launch, no server object the files lack, no
	# install tool's file); a failed check leaves no zip
	[string]$HiddenAreas = '',
	[string]$ReleaseList = '',
	[string]$ReleaseServer = ''
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Out) { $Out = "$R\deploy\out" }
# a full path: git ignores a relative GIT_CEILING_DIRECTORIES (step 2b), then finds our repository above the stage and
# skips every fix without a word (-Out deploy\out\dev built a client without them)
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
# a login carries the e-mail and password, or a Remember Me token (client chat 3, 2026-10-07; Astra 04's B-04; the client
# refuses it too: login-tokens.diff, secureAddress): https to a name, or plain http only to this computer's own address
# (127.0.0.1), checked as the text is written (.NET's [Uri] reads 127.1 or a single number as 127.0.0.1, the client's
# IXWebSocket does not). The three addresses go into init.lua's Lua strings: no quote, '\' or control character
foreach ($address in $LoginUrl, $WebsiteUrl, $UpdateUrl) {
	if ($address -match '["''\\]|[\x00-\x1f\x7f]') { throw "an address with a quote, '\' or a control character: $address" }
}
if ($LoginUrl -cnotmatch '^https://[A-Za-z0-9.-]+(:\d+)?(/[^@#\s]*)?$' -and $LoginUrl -cnotmatch '^http://127\.0\.0\.1(:\d+)?(/[^@#\s]*)?$') {
	throw "-LoginUrl must be https://<name>[:port]/..., or http://127.0.0.1[:port]/... for a test on this computer (no user part, '#' or space): $LoginUrl"
}
# a build that logs in on this computer: the self-update's channel and feed below, and the game key later
$localLogin = ([Uri]$LoginUrl).Host -in @('127.0.0.1', 'localhost', '::1')
# the self-update's channel and feed (client launch chat, 2026-10-04): set and checked before anything is built (client
# chat 3, 2026-10-07: a feed refused later left a half-made build in -Out). The feed is checked as written, as -LoginUrl
# is: https to a name, or plain http only to this computer's own address and only for the test channel (lesson L44's
# sweep: "http://127.0.0.1:80@other.host/" passed a check by how it starts, and the client's IXWebSocket sends it to
# other.host; the client refuses it too, feedKind in client_launch/launch.lua)
if (-not $Channel) { $Channel = if ($localLogin) { 'test' } else { 'stable' } }
if (-not $PSBoundParameters.ContainsKey('UpdateUrl')) { $UpdateUrl = if ($localLogin) { '' } else { "$WebsiteUrl/files/update/" } }
if ($UpdateUrl -and -not $UpdateUrl.EndsWith('/')) { $UpdateUrl += '/' }
if ($UpdateUrl -and $UpdateUrl -cnotmatch '^https://[A-Za-z0-9.-]+(:\d+)?(/[^@#\s]*)?$' -and -not ($Channel -eq 'test' -and $UpdateUrl -cmatch '^http://127\.0\.0\.1(:\d+)?(/[^@#\s]*)?$')) {
	throw "-UpdateUrl must be https://<name>[:port]/..., or http://127.0.0.1[:port]/... for the test channel (no user part, '#' or space): $UpdateUrl"
}
# the players' channel only through the release check (the release build chat, 2026-10-08; the owner's D101; the
# adversarial review's H2: a stable build from client\, which holds everything of ours, went out unchecked): a stable
# build needs the release list, and its stamp (deploy\ltc\release-stamp.ps1) is what release-update.ps1 -Channel stable
# and a release Setup ask for
if ($Channel -eq 'stable' -and -not $ReleaseList) {
	throw "a stable build (the players' channel) is made only with -ReleaseList and -ReleaseServer (deploy\build-bundle.ps1 -Domain gives them): its game files are checked for held content before the zip"
}
$src = "$R\otclient\$Version"
$winZip = "$src\otclient-windows-solution-opengl.zip"
$androidZip = "$src\otclient-android-release.zip"
foreach ($f in $winZip, $androidZip) { if (-not (Test-Path $f)) { throw "missing $f (OTClient $Version release files)" } }
Add-Type -AssemblyName System.IO.Compression.FileSystem
# the game files this build takes (step 5), checked before anything is built: only what the client's catalog names, the
# map files, the catalog and assets.json (client chat 3, 2026-10-07: a boss install leaves CipSoft's base files and its
# own lunaris-* files beside them, deploy\ltc\client-assets.ps1); a half-done install stops the build here (-FixBase
# stops before step 5 and takes no game files)
if (-not $ClientDir) { $ClientDir = "$R\client" }
$client = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ClientDir)
. "$PSScriptRoot\client-assets.ps1"
if (-not $FixBase) { $package = Get-ClientPackageAssets -Client $client }

$stage = "$Out\LunarisClient"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null
# the earlier build's zip and release-check stamp go with its folder (the adversarial review's M1: a build stopped by the
# release check left the earlier zip at the name that is uploaded)
. "$PSScriptRoot\release-stamp.ps1"
foreach ($old in "$Out\LunarisClient-$Version-windows.zip", "$Out\LunarisClient-$Version-windows.zip.sha256", (Get-ReleaseStampPath $stage)) {
	if (Test-Path $old) { [IO.File]::Delete($old) }
}

# 1. the program (Windows, OpenGL) and OTClient's Lua/data (the same release's data.zip, carried inside its APK)
$tmp = "$Out\ltc-tmp"
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
New-Item -ItemType Directory -Force $tmp | Out-Null
[IO.Compression.ZipFile]::ExtractToDirectory($winZip, "$tmp\win")
if ($Exe) {
	$Exe = (Resolve-Path $Exe).Path
	Copy-Item $Exe "$stage\LunarisClient.exe"
	"exe: ours, $Exe (sha256 $((Get-FileHash $Exe -Algorithm SHA256).Hash.ToLower().Substring(0, 16))...)"
	# what build-otc.ps1 puts beside it: OpenAL Soft as a DLL (the exe needs it to start) and the licence notices
	foreach ($beside in 'OpenAL32.dll', 'THIRD-PARTY-NOTICES.txt') {
		$from = Join-Path (Split-Path $Exe) $beside
		if (Test-Path $from) { Copy-Item $from "$stage\$beside"; "  with $beside" }
	}
	# an exe that loads OpenAL32.dll never starts without it
	if (-not (Test-Path "$stage\OpenAL32.dll") -and [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($Exe)).Contains('OpenAL32.dll')) {
		throw "$Exe loads OpenAL32.dll, which is not beside it"
	}
} else {
	Copy-Item "$tmp\win\otclient_gl_x64.exe" "$stage\LunarisClient.exe"
}
# a client for players (a login that is not this computer's) carries our own exe, never the OTClient release's: that
# one has no crash reports, no Windows-protected Remember Me and none of our C++ fixes (security review, 2026-10-04)
$forPlayers = $LoginUrl -notmatch '^https?://(127\.0\.0\.1|localhost)[:/]'
if ($forPlayers -and $SettingsName -eq 'lunarisclient' -and (Get-Item "$stage\LunarisClient.exe").VersionInfo.CompanyName -ne 'LunarisOT') {
	throw 'a players'' client needs our own exe: give -Exe C:\ltcb\bin\otclient_gl_x64.exe (deploy\ltc\build-otc.ps1)'
}
[IO.Compression.ZipFile]::ExtractToDirectory($androidZip, "$tmp\android")
$apk = [IO.Compression.ZipFile]::OpenRead("$tmp\android\app-release.apk")
try { [IO.Compression.ZipFileExtensions]::ExtractToFile($apk.GetEntry('assets/data.zip'), "$tmp\data.zip", $true) } finally { $apk.Dispose() }
[IO.Compression.ZipFile]::ExtractToDirectory("$tmp\data.zip", $stage)

# 2. what LTC leaves out: the bot (cavebot/targeting, D6) and OTClient's Wheel of Destiny window (proprietary licence,
#    replaced by our own, the overlay's modules/game_wheel), plus the Microsoft and unknown-licence TrueType fonts the
#    client does not need
Remove-Item "$stage\mods\game_bot" -Recurse -Force
Remove-Item "$stage\modules\game_wheel" -Recurse -Force
# the art and data that came with OTClient's proprietary wheel window (its PR #1578 brought the module and these
# pictures in one commit, and its "JP CLIENT EULA" covers "assets"; the strings file has the same keys as tibia.com's
# planner strings, so it is almost certainly CipSoft's). Our own wheel window draws its own art
foreach ($wheelFile in 'data\images\game\wheel', 'data\images\options\button_skillwheeldialog.png', 'data\json\SkillwheelStringsJsonLibrary.json') {
	if (Test-Path "$stage\$wheelFile") { Remove-Item "$stage\$wheelFile" -Recurse -Force }
}
Get-ChildItem "$stage\data\fonts" -Recurse -Filter *.ttf | Remove-Item -Force
# developer tools players should not have (each had a button in the top bar): a Lua terminal (Ctrl+T) that runs any
# script, an interface editor and an HTML sample window
foreach ($dev in 'client_terminal', 'dev_otui', 'game_htmlsample') { Remove-Item "$stage\modules\$dev" -Recurse -Force }

# 2b. fixes OTClient made after this release, taken from its main branch (deploy/ltc/upstream/*.diff, the Lua half of
#     each commit; deploy/upstream/otclient-4.1-to-main.md says why each one matters). git apply refuses a patch whose
#     lines changed: when a newer OTClient release already has a fix, the build stops here and that .diff is deleted
# 2c. our own fixes to OTClient's files, as diffs made after the upstream ones (deploy/ltc/fixes/*.diff)
$git = "$R\tools\git\cmd\git.exe"
if (-not (Test-Path $git)) { throw "missing $git (portable git, used to apply deploy\ltc\upstream\*.diff)" }
$env:GIT_CEILING_DIRECTORIES = $Out # the stage is not a git repository (never look for one above it)
Push-Location $stage
try {
	# inside a repository git apply leaves out every path outside the current folder, and says nothing (git's "not a
	# git repository" on stderr is the answer we want, not an error)
	$ErrorActionPreference = 'Continue'
	$inRepo = & $git rev-parse --is-inside-work-tree 2>$null
	$ErrorActionPreference = 'Stop'
	if ($inRepo -eq 'true') { throw "the stage $stage is inside a git repository: git apply would skip the fixes" }
	foreach ($set in @(@{ Dir = 'upstream'; Name = 'upstream fix' }, @{ Dir = 'fixes'; Name = 'Lunaris fix' })) {
		foreach ($diff in Get-ChildItem "$PSScriptRoot\$($set.Dir)" -Filter *.diff -ErrorAction SilentlyContinue | Sort-Object Name) {
			& $git -c core.autocrlf=false apply --check --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "$($set.Name) $($diff.Name) no longer applies: if this OTClient release already has it, delete the .diff, else make it again" }
			& $git -c core.autocrlf=false apply --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "$($set.Name) $($diff.Name) failed" }
			# and it is in: undoing it must fit
			& $git -c core.autocrlf=false apply --reverse --check --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "$($set.Name) $($diff.Name) did not go in" }
		}
	}
} finally {
	Pop-Location
	Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue
}
if ($FixBase) {
	Remove-Item $tmp -Recurse -Force
	"fix base in $stage"
	return
}

# 3. our overlay (helpers, wheel, art). The wheel's art is drawn first when its scripts changed since the last drawing
#    or it is missing (deploy/ltc/wheelart/render.ps1: our own PHP drawings rendered by headless Edge; not in git)
$wheelArt = "$PSScriptRoot\client\data\images\lunaris\wheel"
$wheelSource = Get-ChildItem "$PSScriptRoot\wheelart" -Recurse -File | Where-Object { $_.Extension -in '.php', '.ps1', '.svg' -and $_.Name -ne 'cip-icons.php' } |
	Sort-Object LastWriteTimeUtc | Select-Object -Last 1
$wheelPngs = @(Get-ChildItem $wheelArt -Recurse -File -Filter *.png -ErrorAction SilentlyContinue | Sort-Object LastWriteTimeUtc)
if ($wheelPngs.Count -eq 0 -or $wheelPngs[0].LastWriteTimeUtc -lt $wheelSource.LastWriteTimeUtc) {
	& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\wheelart\render.ps1"
	if ($LASTEXITCODE -ne 0) { throw "the wheel's art could not be drawn (deploy/ltc/wheelart/render.ps1)" }
}
# (playtest chat B, 2026-10-15) no overlay file is named lunaris-*: the release check keeps that name for the boss install
# tool's own files and refuses a client that ships one (a time bar's picture so named stopped the release build)
$reservedNames = @(Get-ChildItem "$PSScriptRoot\client" -Recurse -File -Filter 'lunaris-*')
if ($reservedNames.Count) { throw "the overlay names a file lunaris-*, the boss install tool's own name, which the release check refuses: $($reservedNames[0].FullName)" }
Copy-Item "$PSScriptRoot\client\*" $stage -Recurse -Force
# 3a. the Reward Wall's panel picture, made from the build's own copy of CipSoft's panel art, and our own day ribbon
#     (deploy/ltc/rewardwall-art.ps1; playtest chat B, 2026-10-14; not in git)
& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\rewardwall-art.ps1" -Stage $stage
if ($LASTEXITCODE -ne 0) { throw "the Reward Wall's pictures could not be made (deploy/ltc/rewardwall-art.ps1)" }
# 3b. test mods (test builds only)
$TestMods = @($TestMods | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
if ($TestMods.Count -gt 0) {
	if ($Out.TrimEnd('\') -eq "$R\deploy\out") { throw '-TestMods: only for a test build (give -Out a folder of its own)' }
	foreach ($testMod in $TestMods) {
		$testDir = (Resolve-Path $testMod).Path
		# (the folder is named after the module: its files are found as /<module>/<file>)
		$otmod = @(Get-ChildItem $testDir -Filter *.otmod)
		$target = "$stage\mods\$(if ($otmod.Count -eq 1) { $otmod[0].BaseName } else { Split-Path -Leaf $testDir })"
		New-Item -ItemType Directory -Force $target | Out-Null
		Get-ChildItem $testDir -File | Where-Object { $_.Extension -in '.otmod', '.lua', '.otui', '.png' } | Copy-Item -Destination $target
	}
	Write-Warning ("test build: test mods inside (" + (($TestMods | ForEach-Object { Split-Path -Leaf $_ }) -join ', ') + ')')
}

# 4. patches (each must match exactly once)
function Edit-Text([string]$file, [string]$old, [string]$new) {
	$path = "$stage\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, [regex]::Escape($old))).Count
	if ($count -ne 1) { throw "patch for $file matched $count times: $old" }
	[IO.File]::WriteAllText($path, $text.Replace($old, $new), (New-Object Text.UTF8Encoding $false))
}
function Edit-Regex([string]$file, [string]$pattern, [string]$replacement) {
	$path = "$stage\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, $pattern)).Count
	if ($count -ne 1) { throw "patch for $file matched $count times: $pattern" }
	[IO.File]::WriteAllText($path, [regex]::Replace($text, $pattern, $replacement), (New-Object Text.UTF8Encoding $false))
}
function Edit-All([string]$file, [string]$old, [string]$new, [int]$expected) {
	$path = "$stage\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, [regex]::Escape($old))).Count
	if ($count -ne $expected) { throw "patch for $file matched $count times (expected $expected): $old" }
	[IO.File]::WriteAllText($path, $text.Replace($old, $new), (New-Object Text.UTF8Encoding $false))
}
$loginUri = [Uri]$LoginUrl
# our login server and website; no download of CipSoft files from a third-party repository (we ship our own copy)
Edit-Text 'init.lua' '--status = "http://localhost/login.php"' "status = `"$LoginUrl`""
Edit-Text 'init.lua' '--websites = "http://localhost/?subtopic=accountmanagement"' "websites = `"$WebsiteUrl/account/manage`""
Edit-Text 'init.lua' '--createAccount = "http://localhost/clientcreateaccount.php"' "createAccount = `"$WebsiteUrl/account/create`""
# (hints and news: the login screen's panel, deploy/ltc/fixes/login-news-hints.diff; the same hints as the official
# client's Hint panel)
# (the login screen's links, modules/client_lunaris_screen, D68: the website, a lost password, the guides, the event
# schedule and the Discord invite, which the website's config.ini holds: an empty one means no Discord button, as on
# the website)
$discordInvite = ''
$siteConfig = "$R\website\templates\tibiacom\config.ini"
if (Test-Path $siteConfig) {
	$m = [regex]::Match([IO.File]::ReadAllText($siteConfig), '(?m)^social_discord\s*=\s*"([^"]*)"')
	if ($m.Success -and $m.Groups[1].Value -match '^https://(discord\.gg|discord\.com/invite)/[A-Za-z0-9-]+$') { $discordInvite = $m.Groups[1].Value }
}
# (reports: the login server's /client-report, beside the login address: modules/client_reports)
$reportsUrl = "$($loginUri.Scheme)://$($loginUri.Authority)/client-report"
Edit-Text 'init.lua' '--getCoinsUrl = "http://localhost/?subtopic=shop&step=terms"' ("getCoinsUrl = `"$WebsiteUrl/coins`", hints = `"$WebsiteUrl/client/hints`", news = `"$WebsiteUrl/news`"," + "`n    website = `"$WebsiteUrl`", lostAccount = `"$WebsiteUrl/account/lost`", guides = `"$WebsiteUrl/server-info`", events = `"$WebsiteUrl/events`", discord = `"$discordInvite`", --./client_lunaris_screen" + "`n    vip = `"$WebsiteUrl/vip`", --./client_lunaris_screen (the character list's Get VIP)" + "`n    reports = `"$reportsUrl`", --./client_reports")
Edit-Regex 'init.lua' '(clientAssets = \{\s*enabled = )true' '${1}false'
Edit-Regex 'init.lua' '\["http://127\.0\.0\.1/login\.php"\] = \{\s*port = 80,' ('["' + $LoginUrl + '"] = {' + "`n            port = $($loginUri.Port),")
# plain HTTP only for an http:// address (local tests); https:// (the VPS) makes the client use HTTPS
Edit-Regex 'init.lua' ('(\["' + [regex]::Escape($LoginUrl) + '"\] = \{\s*port = \d+,\s*protocol = 1511,\s*httpLogin = )true') ('${1}' + $(if ($loginUri.Scheme -eq 'http') { 'true' } else { 'false' }))
Edit-Regex 'init.lua' '(?s)\s*-- External server.*?\["ip\.net"\] = \{.*?\}\s*(?=\}\s*end)' "`n    "
# our own game-login key instead of the OTServ key every OT server shares (client launch chat, 2026-10-04, Security 10):
# g_game.chooseRsa uses OTSERV_RSA for every host that is not CipSoft's ($localLogin: set at the start)
if (-not $GameKeyFile) {
	$GameKeyFile = if ($localLogin) { "$R\server\key.pub.txt" } else { "$R\deploy\keys\game-key-production.txt" }
	if (-not (Test-Path $GameKeyFile)) {
		if (-not $localLogin) { throw "no game key for $LoginUrl : copy the VPS's /opt/tibiaot/server/key.pub.txt to $GameKeyFile (deploy/DEPLOY.md)" }
		Write-Warning "no $GameKeyFile : this local build keeps the public OTServ key (make ours with deploy\new-game-key.ps1)"
		$GameKeyFile = ''
	}
}
if ($GameKeyFile) {
	$gameKey = @{}
	foreach ($line in Get-Content $GameKeyFile) { if ($line -match '^(\w+)=(.+)$') { $gameKey[$Matches[1]] = $Matches[2].Trim() } }
	if ($gameKey.decimal -notmatch '^\d{300,310}$' -or $gameKey.hex -cnotmatch '^[0-9A-F]{256}$') { throw "$GameKeyFile : not a 1024-bit game key (hex=, decimal=)" }
	Edit-Regex 'modules\gamelib\const.lua' "(?s)OTSERV_RSA = '1091201329673994292788609605089955415282375029027981291234687579' \.\..*?'07119674283982419152118103759076030616683978566631413'" ("OTSERV_RSA = '" + $gameKey.decimal + "' -- Lunaris Client: LunarisOT's own game login key (fingerprint " + $gameKey.fingerprint + ")")
	"game key: $($gameKey.fingerprint) ($GameKeyFile)"
}
# the self-update (client launch chat, 2026-10-04; brief A and Security 1-9; modules/client_launch, lunaris_boot.lua):
# the update keys this build trusts (their public halves; deploy\ltc\new-update-key.ps1); its channel and feed are set
# and checked at the start
$updateKeyDir = Join-Path $env:USERPROFILE 'LunarisOT-signing\update-keys'
# -Trust: the keys this build trusts, in place of stable-a and stable-b; after a takeover by the spare the keys folder's
# stable-trust.txt names them for every build (deploy/ltc/UPDATE-KEYS.md)
$trustFile = Join-Path $updateKeyDir 'stable-trust.txt'
if (-not $Trust.Count -and $Channel -eq 'stable' -and (Test-Path $trustFile)) { $Trust = @((Get-Content $trustFile -Raw).Trim()) }
$trustedNames = if ($Trust.Count) { @($Trust | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) } elseif ($Channel -eq 'stable') { @('stable-a', 'stable-b') } else { @('test') }
foreach ($keyName in $trustedNames) {
	if ($keyName -notmatch '^(stable-[a-z]|test(-[a-z])?)$' -or (($Channel -eq 'stable') -ne ($keyName -like 'stable-*'))) { throw "-Trust ${keyName}: not a key of the $Channel channel" }
}
$keyEntries = @()
foreach ($keyName in $trustedNames) {
	$pubFile = Join-Path $updateKeyDir "$keyName.pub.txt"
	if (-not (Test-Path $pubFile)) {
		if ($UpdateUrl) { throw "no $keyName update key (deploy\ltc\new-update-key.ps1 -Name $keyName)" }
		continue
	}
	$k = @{}
	foreach ($line in Get-Content $pubFile) { if ($line -match '^(\w+)=(.+)$') { $k[$Matches[1]] = $Matches[2].Trim() } }
	if ($k.hex -cnotmatch '^[0-9A-F]{768}$' -or $k.decimal -notmatch '^\d{920,926}$') { throw "$pubFile : not a 3072-bit key" }
	$keyEntries += "    ['$keyName'] = { hex = '$($k.hex)', decimal = '$($k.decimal)', fingerprint = '$($k.fingerprint)' },"
}
$keysLua = "-- written by deploy/ltc/build-ltc.ps1: the update keys this $Channel build trusts (their public halves)`nLunarisKeys = {`n  channel = '$Channel',`n  trusted = {`n" + ($keyEntries -join "`n") + "`n  }`n}`n"
[IO.File]::WriteAllText("$stage\modules\client_launch\keys.lua", $keysLua, (New-Object Text.UTF8Encoding $false))
"update: channel $Channel, feed $(if ($UpdateUrl) { $UpdateUrl } else { 'none' }), keys $(if ($keyEntries) { ($trustedNames -join ', ') } else { 'none' })"
Edit-Text 'init.lua' '--updater = "http://localhost/api/updater.php", --./updater' "update = `"$UpdateUrl`", downloads = `"$WebsiteUrl/downloads`", --./client_launch (Lunaris Client: the signed self-update)"
Edit-Text 'init.lua' "g_app.hasUpdater = function()`n    return (Services.updater and Services.updater ~= `"`" and g_modules.getModule(`"updater`"))`nend" "-- Lunaris Client: client, client_locales and game_interface start when our launch module has finished`ng_app.hasUpdater = function()`n    return true`nend"
# the boot step (lunaris_boot.lua) runs before the log is set up: OTClient empties the log file at every start, so the
# step keeps the last session's log first (<name>.previous.log: modules/client_reports sends it with a report about
# that session); its own lines wait until the log is there
Edit-Text 'init.lua' "-- setup logger`ng_logger.setLogFile(g_resources.getWorkDir() .. g_app.getCompactName() .. '.log')`ng_logger.info(`"Operating system: `" .. g_platform.getOSName())`n" ("-- Lunaris Client (client launch chat): first the boot step (lunaris_boot.lua): an update a crash or a power cut cut short`n-- is finished before the settings and any module, and the last session's log is kept as <name>.previous.log before this`n-- session's log starts over it (a report about that session sends it: modules/client_reports)`nlocal lunarisBootError = nil`nif g_resources.fileExists('/lunaris_boot.lua') then`n    local okBoot, errBoot = pcall(dofile, '/lunaris_boot.lua')`n    if not okBoot then lunarisBootError = tostring(errBoot) end`nend`n`n-- setup logger`ng_logger.setLogFile(g_resources.getWorkDir() .. g_app.getCompactName() .. '.log')`ng_logger.info(`"Operating system: `" .. g_platform.getOSName())`n" + "-- (the boot step's lines, kept until the log was set up)`nif LunarisFS and LunarisFS.flushLog then LunarisFS.flushLog() end`nif lunarisBootError then g_logger.warning('[update] ' .. lunarisBootError) end`n")
Edit-Text 'init.lua' "g_modules.ensureModuleLoaded('game_shaders') -- pre load`n" "g_modules.ensureModuleLoaded('game_shaders') -- pre load`ng_modules.ensureModuleLoaded('client_launch') -- Lunaris Client: the launch screen, the update check, What's New`n"
Edit-Text 'init.lua' "-- run updater, must use data.zip`nif g_app.hasUpdater() then`n    g_modules.ensureModuleLoaded(`"updater`")`n    return Updater.init(loadModules)`nend`n`nloadModules()" "-- Lunaris Client (client launch chat): the launch screen, the signed update check and What's New, then the modules`nif LunarisLaunch and LunarisLaunch.start then`n    return LunarisLaunch.start(loadModules)`nend`ng_app.hasUpdater = function() return false end`nloadModules()"
# OTClient's own updater (unsigned, CRC32 only, its server picks the files: deploy/CLIENT-LAUNCH-RESEARCH.md 1.1) is not
# shipped
if (Test-Path "$stage\modules\updater") { Remove-Item "$stage\modules\updater" -Recurse -Force }
Edit-Text 'init.lua' 'g_app.setName("OTClient - Redemption");' 'g_app.setName("Lunaris Client");'
if ($SettingsName -notmatch '^[a-z0-9-]+$') { throw "-SettingsName: lower-case letters, digits and - only" }
Edit-Text 'init.lua' 'g_app.setCompactName("otclient");' "g_app.setCompactName(`"$SettingsName`");"
Edit-Text 'init.lua' 'g_app.setOrganizationName("otcr");' 'g_app.setOrganizationName("lunarisot");'
# the version players see on the login screen (and tell support): OTClient's release and our build (the day it was
# built and the git commit; "+" when the tree had changes not committed yet)
$gitHead = (& "$R\tools\git\cmd\git.exe" -C $R rev-parse --short=8 HEAD).Trim()
$gitDirty = [bool](& "$R\tools\git\cmd\git.exe" -C $R status --porcelain -- deploy/ltc)
$buildId = (Get-Date -Format 'yyyy-MM-dd') + ' ' + $gitHead + $(if ($gitDirty) { '+' } else { '' }) + $(if ($TestMods.Count -gt 0) { ' test' } else { '' })
Edit-Text 'init.lua' 'g_app.setOrganizationName("lunarisot");' ('g_app.setOrganizationName("lunarisot");' + "`nLUNARIS_VERSION = `"$Version`"`nLUNARIS_BUILD = `"$buildId`"`nLUNARIS_CHANNEL = `"$Channel`"")
Edit-Regex 'modules\client_background\background.lua' '(?s)clientVersionLabel:setText\(g_app\.getName\(\).*?g_app\.getBuildArch\(\)\)' "clientVersionLabel:setText('Lunaris Client ' .. LUNARIS_VERSION .. ', build ' .. LUNARIS_BUILD) -- Lunaris Client (was OTClient's ""Rev 0.000 (desenv)"")"
# the bot is gone, so the mod loader must not ask for it; nor the client for the terminal
Edit-Text 'mods\client_mods\mods.otmod' "    - game_bot`n" ''
Edit-Text 'modules\client\client.otmod' "    - client_terminal`n" ''
# the interface font was a Microsoft TrueType font we leave out (three errors at every start; the client fell back to
# its default bitmap font, which is now named here)
Edit-Text 'config.ini' 'widget = verdana-bold|10|0|black' 'widget = verdana-11px-antialised'
# three condition tooltips (drunk, underwater, hungry) name another server, RubinOT (four times)
Edit-All 'modules\gamelib\player.lua' 'RubinOT' 'LunarisOT' 4
# the login screen's "Manage Account" button was too narrow for its text (it showed "nage Acco"), and grey on our blue
# top bar: our dark button (data/styles/40-lunaris.otui)
Edit-Text 'modules\client_topmenu\topmenu.lua' "            nil, openManagerAccounts)`n" "            nil, openManagerAccounts)`n        managerAccountsButton:setStyle('LunarisDarkButton') -- Lunaris Client: our button`n        managerAccountsButton:setWidth(110) -- Lunaris Client: room for the whole text`n"
# (the C++ LoginHttp request, kept alive here once, is gone: the login goes over g_http, fixes/login-tokens.diff)
# what players see of OTClient itself: a developer hint about the boosted-creature panel with OTClient's wiki, the
# store's "get coins" button and Options > Help opening OTClient's GitHub, and "Create New Account" opening an in-client
# form that talks to CipSoft's account API (our website makes accounts). (The login screen's big "OTClient Redemption"
# title is gone with deploy/ltc/fixes/login-screen-look.diff.)
$hints = @'
local default_info = {
    {
        image = "images/randomhint",
        Title = "Welcome to LunarisOT",
        description = "Say !commands in the game for the player commands, and !serverinfo for the rates and rules."
    },
    {
        image = "images/randomhint",
        Title = "Built-in Helper",
        description = "The Helper (the top bar or Ctrl+J) heals, cures, eats, trains and, while you play, attacks monsters. Every part is off until you turn it on."
    },
    {
        image = "images/randomhint",
        Title = "Events",
        description = "See what is on and what comes next in the Event Schedule on this screen, or say !events in the game."
    },
    {
        image = "images/randomhint",
        Title = "Wheel of Destiny",
        description = "From level 51, once promoted: open the Wheel of Destiny (the top bar or Ctrl+Shift+W) to spend your promotion points, socket gems and upgrade mods."
    },
}
'@
Edit-Regex 'modules\client_bottommenu\bottommenu.lua' '(?s)local default_info = \{.*?\n\}\n' ($hints.Replace("`r`n", "`n"))
# (Options > Help's two GitHub links: gone with fixes/options-lunaris.diff, its buttons open our website through Services)
Edit-Text 'modules\game_store\game_store.lua' 'WEBSITE_GETCOINS = "https://github.com/mehah/otclient",' "WEBSITE_GETCOINS = `"$WebsiteUrl/coins`","
Edit-Text 'modules\client_entergame\entergame.otui' "    @onClick: |`n      self:disable()`n      createWidgetAccount()`n" "    @onClick: g_platform.openUrl(Services.createAccount)`n"
# the first start's language picker: its title font (sans-bold-16px, cp1252 texture) draws garbled letters in 4.1
Edit-Text 'modules\client_locales\locales.otui' "LocalesMainLabel < Label`n  font: sans-bold-16px`n" "LocalesMainLabel < Label`n  font: Verdana Bold-11px`n"
# the top bar's Discord and YouTube stream counters (always 0 here, links to nowhere): hidden until LunarisOT has them
Edit-Text 'modules\client_topmenu\topmenu.otui' "    id: topLeftDiscord`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: parent.left`n    margin-left: 10`n    size: 110 32`n" "    id: topLeftDiscord`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: parent.left`n    margin-left: 10`n    size: 0 32`n    visible: false`n"
Edit-Text 'modules\client_topmenu\topmenu.otui' "    id: topLeftYoutube`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: topLeftDiscord.right`n    margin-left: 10`n    size: 100 32`n" "    id: topLeftYoutube`n    anchors.verticalCenter: parent.verticalCenter`n    anchors.left: topLeftDiscord.right`n    margin-left: 10`n    size: 0 32`n    visible: false`n"
Edit-Text 'modules\client_topmenu\topmenu.lua' "        topMenu.topLeftDiscord:setWidth(110)`n        topMenu.topLeftYoutube:setWidth(100)`n" "        topMenu.topLeftDiscord:setWidth(0)`n        topMenu.topLeftYoutube:setWidth(0)`n"
Edit-Text 'modules\client_topmenu\topmenu.lua' "        topMenu.topLeftDiscord:show()`n        topMenu.topLeftYoutube:show()`n" "        topMenu.topLeftDiscord:hide()`n        topMenu.topLeftYoutube:hide()`n"
# OTClient's engine statistics window ("Debug Info"): no developer button in the top bar for players (owner 2026-10-02);
# Ctrl+Alt+D still opens it, so support can ask for its numbers
Edit-Text 'modules\client_debug_info\debug_info.lua' "`tdebugInfoButton:setOn(false)`n`n`tdebugInfoWindow = g_ui.displayUI(`"debug_info`")" "`tdebugInfoButton:setOn(false)`n`tdebugInfoButton:hide() -- Lunaris Client: no developer button for players (Ctrl+Alt+D opens the window)`n`n`tdebugInfoWindow = g_ui.displayUI(`"debug_info`")"
# the top bar stays as wide as the login screen's bottom panels (1000, deploy/ltc/fixes/login-screen-look.diff)
Edit-Text 'modules\client_topmenu\topmenu.lua' "        topMenu:setWidth(1020)`n" "        topMenu:setWidth(1000) -- Lunaris Client: as wide as the login screen's panels`n"
# a first start fills the screen (it opened at the smallest size, 1020 x 644); a player's own choice is kept after
Edit-Text 'modules\startup\startup.lua' "g_settings.getBoolean('window-maximized', false)" "g_settings.getBoolean('window-maximized', true) -- Lunaris Client: a first start fills the screen"
# "1 Player Online" / "52 Players Online" (owner 2026-10-02: Title Case), the icon and the text in the middle of the bar
Edit-Text 'modules\client_topmenu\topmenu.lua' "topLeftOnlinePlayersLabel:setText(value .. `" `" .. tr('players online'))" "topLeftOnlinePlayersLabel:setText(tonumber(value) == 1 and tr('1 Player Online') or (value .. `" `" .. tr('Players Online')))`n    topLeftOnlinePlayersLabel:getParent():setWidth(16 + topLeftOnlinePlayersLabel:getWidth()) -- Lunaris Client"
# server windows with choices (Moon Hunts, hirelings...): OTClient cut every choice after 28 letters ("L3 Dragon Lords: 500
# kills,") in a 245-pixel window; choices keep up to 64 letters and the window grows to the widest one (up to 600 px)
$md = 'modules\game_modaldialog\modaldialog.lua'
Edit-Text $md "local MAX_CHOICE_TEXT = 28`n" "local MAX_CHOICE_TEXT = 64 -- Lunaris Client (was 28)`n"
Edit-Text $md "local function calculateAndSetWidth(ui, messageLabel, buttonsWidth, message)`n" "local function calculateAndSetWidth(ui, messageLabel, buttonsWidth, message, choicesWidth)`n"
Edit-Text $md "        MINIMUM_WIDTH_OLD or MINIMUM_WIDTH_QT)`n    if calculatedWidth > MAXIMUM_WIDTH then" "        MINIMUM_WIDTH_OLD or MINIMUM_WIDTH_QT)`n    calculatedWidth = math.max(calculatedWidth, (choicesWidth or 0) + horizontalPadding + 40) -- Lunaris Client`n    if calculatedWidth > MAXIMUM_WIDTH then"
Edit-Text $md "    local buttonsWidth = 0`n" "    local buttonsWidth = 0`n    local choicesWidth = 0 -- Lunaris Client: the widest choice`n"
Edit-Text $md "                choiceWidget.choiceIndex = i`n" "                choiceWidget.choiceIndex = i`n                choicesWidth = math.max(choicesWidth, choiceWidget:getTextSize().width, #displayName * 7) -- (text size is 0 before layout: ~7 px a letter)`n"
Edit-Text $md "    calculateAndSetWidth(ui, messageLabel, buttonsWidth, message)`n" "    calculateAndSetWidth(ui, messageLabel, buttonsWidth, message, choicesWidth)`n"
Edit-Text $md "    controllerModal:findWidget('#choiceList'):setWidth(ui:getWidth() * 0.9) -- html not work `"Width:100%`"`n" "    controllerModal:findWidget('#choiceList'):setWidth(ui:getWidth() * 0.9) -- html not work `"Width:100%`"`n    local list = controllerModal:findWidget('#choiceList') -- Lunaris Client: each choice as wide as the list`n    for _, child in ipairs(list:getChildren()) do`n        child:setWidth(list:getWidth() - 16)`n    end`n"

# the Inspect window's "Copy information" button used a picture from that proprietary wheel art: our own copy button
Edit-Text 'modules\game_inspect\template\html\inspect.html' '--image-source: /images/game/wheel/change_preset_icon;' '--image-source: /images/lunaris/copy_button;'
# "Show Wheel" in Inspect only on your own character (the server shows no one else's wheel), opening our wheel window
$inspect = 'modules\game_inspect\inspect.lua'
Edit-Text $inspect "        btn:setIcon(isOutfit and InspectConst.CYCLOPEDIA_EQUIPMENT_ICON or InspectConst.CYCLOPEDIA_PLAYER_ICON)`n    end`nend" "        btn:setIcon(isOutfit and InspectConst.CYCLOPEDIA_EQUIPMENT_ICON or InspectConst.CYCLOPEDIA_PLAYER_ICON)`n    end`n    -- Lunaris Client: `"Show Wheel`" only on your own character (the server shows no one else's wheel)`n    local wheelButton = self:findWidget(`"#previewWheel`")`n    if wheelButton then`n        local player = g_game.getLocalPlayer()`n        wheelButton:setVisible(player ~= nil and s.creatureId == player:getId())`n    end`nend"
Edit-Text $inspect "    g_game.openWheel(s.creatureId)`nend" "    -- Lunaris Client: our own wheel window, for your own character only`n    local player = g_game.getLocalPlayer()`n    if player and s.creatureId == player:getId() and modules.game_wheel then`n        modules.game_wheel.toggle()`n    end`nend"

# 4a. nothing may use the proprietary wheel art and data left out in step 2 (a newer OTClient could point at them again)
$wheelUse = Get-ChildItem $stage -Recurse -File | Where-Object { $_.Extension -in '.lua', '.otui', '.otmod', '.html', '.css', '.json', '.otml' } |
	Select-String -Pattern '(?i)images/game/wheel/|button_skillwheeldialog|SkillwheelStringsJsonLibrary'
if ($wheelUse) { throw ("OTClient's proprietary wheel art or data is used by: " + (($wheelUse | Select-Object -First 5 | ForEach-Object { "$($_.Path.Substring($stage.Length + 1)):$($_.LineNumber)" }) -join ', ')) }
foreach ($wheelFile in 'data\images\game\wheel', 'data\images\options\button_skillwheeldialog.png', 'data\json\SkillwheelStringsJsonLibrary.json') {
	if (Test-Path "$stage\$wheelFile") { throw "OTClient's proprietary wheel file $wheelFile is in the build" }
}

# 4b. nothing a player reads may name another server (OTClient 4.1 shipped "RubinOT" in three tooltips): the build
#     stops when a new OTClient brings such a text back
$foreign = Get-ChildItem $stage -Recurse -File | Where-Object { $_.Extension -in '.lua', '.otui', '.html', '.css', '.json', '.otml' } |
	Select-String -Pattern '(?i)\b(rubinot|aurera|gunzodus|kivera)\b' | Where-Object { $_.Line -notmatch '^\s*(--|//)' -and $_.Line -notmatch 'description:\s*Preys, sponsored by' }
if ($foreign) { throw ("another server's name in the client: " + (($foreign | Select-Object -First 5 | ForEach-Object { "$($_.Path.Substring($stage.Length + 1)):$($_.LineNumber)" }) -join ', ')) }

# 4c. every property a state of our styles changes ($pressed, $disabled, $dragging...) is set by the style too, else it
#     stays after the state ends (the Helper's "Eat Any Food" kept its disabled look, D48): the build stops
& "$PSScriptRoot\check-styles.ps1" -Client $stage
if ($LASTEXITCODE -ne 0) { throw "a state of our styles changes a property the style never sets (listed above, deploy/ltc/check-styles.ps1)" }

# 4d. our client Lua uses no name that nothing defines (a function that a later `local function` defines is nil where it
#     is used above it) and has no syntax error (deploy/ltc/check-lua.ps1 with luacheck): the build stops
if (Test-Path "$R\tools\luacheck\luacheck.exe") {
	& "$PSScriptRoot\check-lua.ps1" -Client $stage
	if ($LASTEXITCODE -ne 0) { throw "our client Lua uses a name nothing defines (listed above, deploy/ltc/check-lua.ps1)" }
} else {
	Write-Warning "tools\luacheck\luacheck.exe is missing: the Lua check (step 4d) was skipped"
}

# 4e. the client's logic tests that need no client (our screen's code under LuaJIT with stand-ins; client chat 2,
#     2026-10-07: deploy\ltc\feasibility\news_fill_test.lua, the Latest News card; client chat 3: the login's address
#     check, redirect_test\secure_address_test.lua): the build stops when one fails
$luajit = "$R\tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe"
if (Test-Path $luajit) {
	# (Continue while they run: a Lua error comes on stderr, and under 'Stop' the 2>&1 that keeps it for the message
	# turned it into a stopping error instead; lesson L19, client chat 3, 2026-10-07)
	$ErrorActionPreference = 'Continue'
	$testOut = & $luajit "$PSScriptRoot\feasibility\news_fill_test.lua" "$PSScriptRoot\client\modules\client_lunaris_screen\screen.lua" 2>&1
	$testExit = $LASTEXITCODE
	# (client chat 3, 2026-10-07: the login's address check, secureAddress in the built entergame.lua; Astra 04's B-04)
	$addressOut = & $luajit "$PSScriptRoot\feasibility\redirect_test\secure_address_test.lua" "$stage\modules\client_entergame\entergame.lua" 2>&1
	$addressExit = $LASTEXITCODE
	# (client chat 3, 2026-10-07: the update feed's address check, feedKind in the built launch.lua; lesson L44's sweep)
	$feedOut = & $luajit "$PSScriptRoot\feasibility\update_feed_address_test.lua" "$stage\modules\client_launch\launch.lua" 2>&1
	$feedExit = $LASTEXITCODE
	# (client chat 3, 2026-10-07: which buttons Enter and Escape press in a server's dialog, resolveModalButtons in the built
	# modaldialog.lua; modaldialog-escape.diff, the owner's choice: Escape on the welcome does what "Let's go!" does)
	$modalOut = & $luajit "$PSScriptRoot\feasibility\modal_buttons_test.lua" "$stage\modules\game_modaldialog\modaldialog.lua" 2>&1
	$modalExit = $LASTEXITCODE
	# (chat G, 2026-10-16: how an NPC's answer shows, the talk block of the built console.lua: the console at once or part
	# by part, the text over the NPC's head at CipSoft's pace; talk-npc-window.diff, the owner's D113)
	$talkOut = & $luajit "$PSScriptRoot\feasibility\npc_talk_pacing_test.lua" "$stage\modules\game_console\console.lua" 2>&1
	$talkExit = $LASTEXITCODE
	$ErrorActionPreference = 'Stop'
	if ($testExit -ne 0) { $testOut | Select-Object -Last 15; throw 'the Latest News card test failed (listed above, deploy\ltc\feasibility\news_fill_test.lua)' }
	"logic tests: news_fill_test.lua, $(@($testOut | Where-Object { "$_" -match '^PASS' }).Count) checks passed"
	if ($addressExit -ne 0) { $addressOut | Where-Object { "$_" -match '^(FAIL|DONE)|error' }; throw 'the login address check failed (listed above, deploy\ltc\feasibility\redirect_test\secure_address_test.lua)' }
	"logic tests: secure_address_test.lua, $(@($addressOut | Where-Object { "$_" -match '^PASS' }).Count) checks passed"
	if ($feedExit -ne 0) { $feedOut | Where-Object { "$_" -match '^(FAIL|DONE|NOTE)|error' }; throw 'the update feed address check failed (listed above, deploy\ltc\feasibility\update_feed_address_test.lua)' }
	"logic tests: update_feed_address_test.lua, $(@($feedOut | Where-Object { "$_" -match '^PASS' }).Count) checks passed"
	if ($modalExit -ne 0) { $modalOut | Where-Object { "$_" -match '^(FAIL|DONE)|error' }; throw 'the dialog buttons test failed (listed above, deploy\ltc\feasibility\modal_buttons_test.lua)' }
	"logic tests: modal_buttons_test.lua, $(@($modalOut | Where-Object { "$_" -match '^PASS' }).Count) checks passed"
	if ($talkExit -ne 0) { $talkOut | Where-Object { "$_" -match '^(FAIL|DONE)|error' }; throw 'the NPC talk test failed (listed above, deploy\ltc\feasibility\npc_talk_pacing_test.lua)' }
	"logic tests: npc_talk_pacing_test.lua, $(@($talkOut | Where-Object { "$_" -match '^PASS' }).Count) checks passed"
} else {
	Write-Warning "LuaJIT is missing ($luajit): the client's logic tests (step 4e) were skipped"
}

# 5. the game files of our 15.11 client (assets, sounds): the package's files only (checked at the start; the copy
#    stops if the client's assets changed meanwhile)
New-Item -ItemType Directory -Force "$stage\data\things\1511", "$stage\data\sounds\1511" | Out-Null
Copy-ClientPackageAssets -Package $package -AssetsTo "$stage\data\things\1511" -RootTo "$stage\data\things\1511"
"assets: {0} files the catalog names, {1} map files, the catalog, assets.json and its .sha256; left out of {2}: {3} files ({4:N1} MB)" -f $package.Named, $package.Maps, $client, $package.LeftOut.Count, ($package.LeftOutBytes / 1MB)
Copy-Item "$client\sounds\*" "$stage\data\sounds\1511" -Recurse -Force

# 5a. the minimap (client chat 2, 2026-10-07; the owner: the whole map on every floor from the first login, like
#     RubinOT's client): our own static map files in place of CipSoft's 15.11 ones, made from our server map with the
#     areas not yet open left off (deploy\ltc\minimap\make-minimap.ps1, tools\minimapgen); the client draws them under
#     what the character sees (cxx c11). Nothing of CipSoft's minimap stays: for each part of the map the client takes
#     the first file by name, which could be CipSoft's
Get-ChildItem "$stage\data\things\1511" -Filter 'minimap-*.bmp.lzma' | Remove-Item -Force
$minimapArgs = @{ Out = "$tmp\minimap"; Client = $client }
if ($HiddenAreas) { $minimapArgs.HiddenAreas = $HiddenAreas }
$minimapOut = & "$PSScriptRoot\minimap\make-minimap.ps1" @minimapArgs
$minimapOut | Where-Object { $_ -match '^(custom map|open sea|hidden|wrote)' } | ForEach-Object { "minimap: $_" }
$made = @(Get-ChildItem "$tmp\minimap" -Filter 'minimap-*.bmp.lzma')
if ($made.Count -lt 100) { throw "the minimap came out with only $($made.Count) files (make-minimap.ps1)" }
Copy-Item $made.FullName "$stage\data\things\1511" -Force
"minimap: $($made.Count) files of our own map (floors 0-15) in data\things\1511"
# the game files hold exactly the package's files and our minimap: nothing the catalog doesn't name, no lunaris-* or
# *.s1tmp file (client chat 3, part A)
Assert-ClientPackageAssets -Package $package -AssetsDir "$stage\data\things\1511" -RootInAssets -Except 'minimap-*'
# 5a2. the release's check (deploy\build-bundle.ps1 gives -ReleaseList): nothing held among the game files, before any zip
if ($ReleaseList) {
	$bossSprites = "$R\tools\boss-sprites\boss-sprites.exe"
	if (-not (Test-Path $bossSprites)) { throw "$bossSprites is not built (deploy\build-bundle.ps1 builds it)" }
	if (-not $ReleaseServer) { throw '-ReleaseList needs -ReleaseServer (the release''s server appearances)' }
	$checkOut = & $bossSprites release-check -list $ReleaseList -server $ReleaseServer -assets "$stage\data\things\1511" -files $stage
	$checkExit = $LASTEXITCODE
	$checkOut | ForEach-Object { "release-check: $_" }
	if ($checkExit -ne 0) { throw "the release check found held content in the Lunaris Client's game files (listed above): no zip is made" }
	# the stamp beside the folder: these game files passed (nothing after this step writes into data\things\1511)
	"release-check: stamp $(Write-ReleaseStamp $stage $ReleaseList $ReleaseServer)"
}

# 5b. the real wheel's icons (CipSoft's art; owner D56, 2026-10-03: shipped with CipSoft's permission), unpacked from
#     the Standard Client's own resource file into the build, never into git; without it the wheel shows our own icons
$wheelIcons = 'icons-skillwheel-smallperks.png', 'icons-skillwheel-mediumperks.png', 'icons-skillwheel-largeperks.png',
	'icons-skillwheel-basicmods.png', 'icons-skillwheel-suprememods.png', 'icons-gematelier-gemvariants.png',
	'icons-gematelier-domainaffinity.png', 'icon-augmentation1-active.png', 'icon-augmentation1-inactive.png',
	'icon-augmentation2-active.png', 'icon-augmentation2-inactive.png', 'icon-fragments-lesser.png',
	'icon-fragments-greater.png', 'icon-socketed.png'
$rcc = "$client\bin\graphics_resources.rcc"
if (Test-Path $rcc) {
	# (Continue for the tool: it says what it unpacked on stderr, and under 'Stop' a caller that captures this script's
	# errors, 2>&1 or *>, turned that line into a stopping error: lesson L19, S2's report, 2026-10-07)
	$ErrorActionPreference = 'Continue'
	& "$R\tools\php\php.exe" -d memory_limit=1G "$PSScriptRoot\wheelart\cip-icons.php" $rcc --out "$stage\data\images\lunaris\wheel\cip" --flat --names ($wheelIcons -join ',')
	$iconsExit = $LASTEXITCODE
	$ErrorActionPreference = 'Stop'
	if ($iconsExit -ne 0) { throw "the wheel's icons could not be unpacked from $rcc" }
	# 5c. the Reward Wall's own pictures OTClient does not have (CipSoft's art; the owner, 2026-10-14, playtest chat B: "Yes,
	#     like the wheel"): its window frame, the day ribbon of a locked bonus and the crown after "Premium", the same way
	#     (never into git); without them the wall shows OTClient's frame, our ribbon and no crown. (Chat D, 2026-10-15, the
	#     owner's D112: the Exaltation Forge takes the same frame, CipSoft's (i), show-gui-help-grey, and its tabs' icons; without
	#     them no (i), and OTClient's tab pictures.)
	$ErrorActionPreference = 'Continue'
	& "$R\tools\php\php.exe" -d memory_limit=1G "$PSScriptRoot\wheelart\cip-icons.php" $rcc --out "$stage\data\images\lunaris\rewardwall\cip" --flat --names 'dialog-frame-borderimage.png,icon-banner-days.png,pic-premium.png,show-gui-help-grey.png,icon-fusion.png,icon-transfer.png,icon-conversion.png,icon-history.png'
	$iconsExit = $LASTEXITCODE
	$ErrorActionPreference = 'Stop'
	if ($iconsExit -ne 0) { throw "the Reward Wall's pictures could not be unpacked from $rcc" }
} else {
	Write-Warning "no $rcc : the wheel shows our own icons, the Reward Wall OTClient's frame and our ribbon"
}

# 6. licences and a short read-me
Copy-Item "$PSScriptRoot\LICENSES.txt" "$stage\LICENSES.txt" -Force

Remove-Item $tmp -Recurse -Force
$zip = "$Out\LunarisClient-$Version-windows.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
# entry names with "/" (ZipFile.CreateFromDirectory in Windows PowerShell 5.1 writes "\", which unzip tools other than
# Windows' own may not take as folders)
$zipStream = [IO.File]::Open($zip, 'Create')
$zipArchive = New-Object IO.Compression.ZipArchive($zipStream, [IO.Compression.ZipArchiveMode]::Create)
try {
	foreach ($file in Get-ChildItem $stage -Recurse -File) {
		$rel = 'LunarisClient/' + $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
		[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zipArchive, $file.FullName, $rel, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
	}
} finally {
	$zipArchive.Dispose()
	$zipStream.Dispose()
}
$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText("$zip.sha256", "$hash  $(Split-Path -Leaf $zip)`n")
"{0}  {1:N1} MB  sha256 {2}" -f (Split-Path -Leaf $zip), ((Get-Item $zip).Length / 1MB), $hash

if (-not $Android) { return }

# --- Android (deploy/ltc/ANDROID.md) ---
$jdk = "$R\tools\jdk17"
$buildTools = "$R\tools\android-sdk\build-tools\36.1.0"
$apktool = "$R\tools\apktool\apktool_3.0.3.jar"
foreach ($f in "$jdk\bin\java.exe", "$buildTools\zipalign.exe", "$buildTools\apksigner.bat", "$buildTools\aapt2.exe", $apktool) {
	if (-not (Test-Path $f)) { throw "missing $f (Android build tools, deploy/ltc/ANDROID.md)" }
}
if (-not $KeyPasswordFile) { $KeyPasswordFile = Join-Path (Split-Path -Parent $KeyStore) 'keystore-password.txt' }
foreach ($f in $KeyStore, $KeyPasswordFile) { if (-not (Test-Path $f)) { throw "missing $f (the signing key, deploy/ltc/ANDROID.md)" } }
$env:JAVA_HOME = $jdk
$env:PATH = "$jdk\bin;$env:PATH"
$atmp = "$Out\ltc-android-tmp"
if (Test-Path $atmp) { Remove-Item $atmp -Recurse -Force }
New-Item -ItemType Directory -Force $atmp | Out-Null

# runs a build tool with its output in files; stops the build when it fails
function Invoke-Tool([string]$exe, [string[]]$arguments, [string]$name) {
	$p = Start-Process -FilePath $exe -ArgumentList $arguments -RedirectStandardOutput "$atmp\$name.out" -RedirectStandardError "$atmp\$name.err" -NoNewWindow -Wait -PassThru
	if ($p.ExitCode -ne 0) {
		Get-Content "$atmp\$name.out", "$atmp\$name.err" | Select-Object -Last 20 | ForEach-Object { Write-Host $_ }
		throw "$name failed (exit $($p.ExitCode))"
	}
	return Get-Content "$atmp\$name.out"
}

# 7. the game package the app reads into memory at start (assets/data.zip): the Windows files without the program; two
#    downloads (owner, 2026-10-01): without the sounds (the recommended one: smaller, lighter on the phone's memory;
#    OTClient treats sounds as optional) and with them
function New-DataZip([string]$path, [bool]$sounds) {
	$stream = [IO.File]::Open($path, 'Create')
	$archive = New-Object IO.Compression.ZipArchive($stream, [IO.Compression.ZipArchiveMode]::Create)
	$entries = 0
	foreach ($file in Get-ChildItem $stage -Recurse -File) {
		$rel = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
		if ($rel -eq 'LunarisClient.exe' -or (-not $sounds -and $rel.StartsWith('data/sounds/'))) { continue }
		[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $rel, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
		$entries++
	}
	# the last entry: the version the files belong to (owner D57; android\LunarisStartup.smali unpacks the package again
	# when it is missing or another version's)
	$marker = $archive.CreateEntry('lunaris-version.txt')
	$writer = New-Object IO.StreamWriter ($marker.Open())
	$writer.Write("$AndroidVersionCode`n")
	$writer.Dispose()
	$entries++
	$archive.Dispose()
	$stream.Dispose()
	"data.zip ({0}): {1} files, {2:N1} MB" -f $(if ($sounds) { 'with sounds' } else { 'without sounds' }), $entries, ((Get-Item $path).Length / 1MB)
}

# 8. OTClient's release APK, opened with apktool (resources, manifest and code; the code stays OTClient's but for one
#    call at start, below)
[IO.Compression.ZipFile]::ExtractToDirectory($androidZip, "$atmp\release")
$apkDir = "$atmp\apk"
Invoke-Tool "$jdk\bin\java.exe" @('-jar', "`"$apktool`"", 'd', '-f', '--frame-path', "`"$atmp\framework`"", '-o', "`"$apkDir`"", "`"$atmp\release\app-release.apk`"") 'apktool-decode' | Out-Null
function Edit-Apk([string]$file, [string]$pattern, [string]$replacement, [int]$expected = 1) {
	$path = "$apkDir\$file"
	$text = [IO.File]::ReadAllText($path)
	$count = ([regex]::Matches($text, $pattern)).Count
	if ($count -ne $expected) { throw "Android patch for $file matched $count times (expected $expected): $pattern" }
	[IO.File]::WriteAllText($path, [regex]::Replace($text, $pattern, $replacement), (New-Object Text.UTF8Encoding $false))
}
# an updated app unpacks its new game package (owner D57): our class, called first thing in the app's start
Copy-Item "$PSScriptRoot\android\LunarisStartup.smali" "$apkDir\smali\com\otclient\LunarisStartup.smali" -Force
Edit-Apk 'smali\com\otclient\MainActivity.smali' '(\r?\n)(\s*)(invoke-super \{p0, p1\}, Lcom/google/androidgamesdk/GameActivity;->onCreate\(Landroid/os/Bundle;\)V)' '${1}${2}invoke-static {p0}, Lcom/otclient/LunarisStartup;->refreshGameData(Landroid/content/Context;)V${1}${1}${2}${3}'
# OTClient 4.1's start-up race (wheel chat, 2026-10-03): nativeInit reads a pointer the game thread sets when it starts;
# a fast start got there first and crashed (every start after the first on the emulator, Android 14's runtime app image
# making the Java side fast; the version 3 APK too). A short wait first (LunarisStartup.waitForGameThread)
Edit-Apk 'smali\com\otclient\MainActivity.smali' '(\r?\n)(\s*)(invoke-virtual \{v2\}, Lcom/otclient/AndroidManager;->nativeInit\(\)V)' '${1}${2}invoke-static {}, Lcom/otclient/LunarisStartup;->waitForGameThread()V${1}${1}${2}${3}'
# the app's name on the phone, its own package id (installs beside a stock OTClient; one id for every update), version
Edit-Apk 'res\values\strings.xml' '<string name="app_name">otclient</string>' '<string name="app_name">Lunaris Client</string>'
Edit-Apk 'AndroidManifest.xml' 'com\.github\.otclient' 'com.lunarisot.client' 4
Edit-Apk 'apktool.yml' 'versionCode: \d+(\r?\n\s*)versionName: [^\r\n]+' ("versionCode: $AndroidVersionCode`${1}versionName: $Version-lunaris-$AndroidVersionCode")
# the game package is read whole into memory: stored, not compressed again (it is mostly compressed files already)
Edit-Apk 'apktool.yml' '(doNotCompress:\r?\n)' "`${1}- assets/data.zip`n"
# our launcher icon (placeholder moon, deploy/ltc/make-placeholder-art.ps1): Android 8+ draws the adaptive icon (our
# moon on our dark blue), older phones the round picture
Get-ChildItem "$apkDir\res" -Recurse -Filter 'ic_launcher*.webp' | Remove-Item -Force
Copy-Item "$PSScriptRoot\android\res\*" "$apkDir\res" -Recurse -Force
$adaptive = "<?xml version=`"1.0`" encoding=`"utf-8`"?>`n<adaptive-icon xmlns:android=`"http://schemas.android.com/apk/res/android`">`n    <background android:drawable=`"@color/lunaris_icon_background`" />`n    <foreground android:drawable=`"@mipmap/ic_launcher_foreground`" />`n</adaptive-icon>`n"
foreach ($f in 'ic_launcher.xml', 'ic_launcher_round.xml') { [IO.File]::WriteAllText("$apkDir\res\mipmap-anydpi-v26\$f", $adaptive, (New-Object Text.UTF8Encoding $false)) }
Edit-Apk 'res\values\colors.xml' '(\r?\n)</resources>' '${1}    <color name="lunaris_icon_background">#ff0e122c</color>${1}</resources>'

# 9. per download: its game package, then build, align, sign with our key and check. One app: the same package id and
#    key, so installing one over the other switches between them and keeps the settings
$variants = @(
	@{ Sounds = $false; File = "$Out\LunarisClient-$Version-android.apk" },
	@{ Sounds = $true; File = "$Out\LunarisClient-$Version-android-sounds.apk" }
)
foreach ($variant in $variants) {
	New-DataZip "$atmp\data.zip" $variant.Sounds
	Copy-Item "$atmp\data.zip" "$apkDir\assets\data.zip" -Force
	$unsigned = "$atmp\unsigned.apk"
	$aligned = "$atmp\aligned.apk"
	$apkOut = $variant.File
	Invoke-Tool "$jdk\bin\java.exe" @('-jar', "`"$apktool`"", 'b', '--frame-path', "`"$atmp\framework`"", '-o', "`"$unsigned`"", "`"$apkDir`"") 'apktool-build' | Out-Null
	Invoke-Tool "$buildTools\zipalign.exe" @('-p', '-f', '4', "`"$unsigned`"", "`"$aligned`"") 'zipalign' | Out-Null
	if (Test-Path $apkOut) { Remove-Item $apkOut -Force }
	# (the key's password is the keystore's, PKCS12; apksigner reads a second --key-pass from the same file's next line)
	Invoke-Tool "$buildTools\apksigner.bat" @('sign', '--v4-signing-enabled', 'false', '--ks', "`"$KeyStore`"", '--ks-key-alias', 'lunarisclient', '--ks-pass', "`"file:$KeyPasswordFile`"", '--out', "`"$apkOut`"", "`"$aligned`"") 'apksigner-sign' | Out-Null
	$certs = Invoke-Tool "$buildTools\apksigner.bat" @('verify', '--verbose', '--print-certs', "`"$apkOut`"") 'apksigner-verify'
	if (-not ($certs -match 'Signer #1 certificate DN: CN=LunarisOT')) { throw "the APK is not signed with the LunarisOT key" }
	$certs | Where-Object { $_ -match '^Verified using|Signer #1 certificate (DN|SHA-256)' } | ForEach-Object { "  $_" }
	$badging = Invoke-Tool "$buildTools\aapt2.exe" @('dump', 'badging', "`"$apkOut`"") 'aapt2-badging'
	$badging | Where-Object { $_ -match "^(package|application-label|minSdkVersion|targetSdkVersion|native-code):" } | ForEach-Object { "  $_" }
	if (-not ($badging -match "package: name='com\.lunarisot\.client'") -or -not ($badging -match "application-label:'Lunaris Client'")) { throw "the APK's name or package id is wrong" }
	$hash = (Get-FileHash $apkOut -Algorithm SHA256).Hash.ToLower()
	[IO.File]::WriteAllText("$apkOut.sha256", "$hash  $(Split-Path -Leaf $apkOut)`n")
	"{0}  {1:N1} MB  sha256 {2}" -f (Split-Path -Leaf $apkOut), ((Get-Item $apkOut).Length / 1MB), $hash
}
Remove-Item $atmp -Recurse -Force
