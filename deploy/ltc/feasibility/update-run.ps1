# The self-update's launch suite (client launch chat, 2026-10-04; brief Security 1-9 and 19): a test build of the
# Lunaris Client against a local feed, every case an attacker or a bad connection could bring. Each case prepares the
# feed (or the client's folder), starts the client, lets it run, closes it and reads its log and files:
#   none       the feed down: one calm line, the installed version plays
#   forged     a payload changed after signing: refused
#   untrusted  signed with a key this build does not trust, and a trusted name with another key's signature: refused
#   older      a correctly signed release with a lower serial: refused (no going back to an old version)
#   big        an answer over 64 KiB: refused before it is read as JSON
#   garbage    an HTML error page: refused
#   paths      lists with "..", absolute, drive, device, trailing-dot and unknown root paths: refused, nothing written
#   swapped    a file in the feed that is not the signed one: refused after three tries, nothing replaced
#   update     the same release with the right file: applied
#   resume     a half-written staged file from a cut-off download: downloaded again, applied
#   repair     Repair Files: a damaged and a missing file fetched from the feed and put back; a second run finds all right
#   mapfile    a release that changes one minimap file (a new name): the new one fetched, the old one dropped
#   stalemap   a minimap file no signed list names (a zip unpacked over an older folder), named to sort first: removed at
#              the next start, every listed map file kept (client chat 3, 2026-10-07; the client takes the first by name)
#   stall      a download that goes quiet: stopped after 20 s without progress and tried again; the update applies
#   powercut   a journal left half-swapped (the client stopped mid-swap): finished at the next start, before anything
#   lock       a start that stopped during the last check: this check is skipped once
#   spare      a release signed with the build's second trusted key is taken (the spare key taking over; two keys in
#              one session is also what showed OpenSSL's shared RSA table: rsa.lua, feasibility/rsa-test.ps1)
#   required   a required release that cannot install: the client stops with the Downloads page, plays nothing
# Signs test releases with the "test" key (players' clients never trust it) and throwaway keys; never prints a key.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\update-run.ps1 -Client deploy\out\update-test\LunarisClient
#     [-Feed deploy\out\update-test-feed] [-Port 8099] [-Only none,forged,...]
# The client must be a test build for this feed (build-ltc.ps1 -Channel test -UpdateUrl http://127.0.0.1:8099/) with a
# baseline (release-update.ps1 -Baseline -Releases none: with notes, What's New waits for Continue); the feed holds its
# release.
param([Parameter(Mandatory = $true)][string]$Client, [string]$Feed = '', [int]$Port = 8099, [string[]]$Only = @())
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if (-not $Feed) { $Feed = "$R\deploy\out\update-test-feed" }
$Client = (Resolve-Path $Client).Path
$Feed = (Resolve-Path $Feed).Path
$Only = @($Only | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$exe = "$Client\LunarisClient.exe"
$init = [IO.File]::ReadAllText("$Client\init.lua")
$compact = [regex]::Match($init, 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if ($compact -eq 'lunarisclient') { throw 'a test build only' }
if ($init -notmatch "update = `"http://127\.0\.0\.1:$Port/`"") { throw "the client's feed is not http://127.0.0.1:$Port/" }
$logFile = "$Client\$compact.log"
$utf8 = New-Object Text.UTF8Encoding $false
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Want([string]$name) { return $Only.Count -eq 0 -or $Only -contains $name }

# --- the feed server (PHP's built-in one, static files; its router makes one object go quiet when the feed's
#     stall.txt names it: the first bytes, then nothing for 30 s)
function Test-Feed { try { (Invoke-WebRequest -UseBasicParsing "http://127.0.0.1:$Port/test/release.json" -TimeoutSec 3).StatusCode -eq 200 } catch { $false } }
$server = $null
$router = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-feed-router.php'
[IO.File]::WriteAllText($router, @'
<?php
$uri = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$flag = $_SERVER['DOCUMENT_ROOT'] . '/stall.txt';
if (is_file($flag) && trim(file_get_contents($flag)) === $uri && is_file($_SERVER['DOCUMENT_ROOT'] . $uri)) {
	unlink($flag);
	$data = file_get_contents($_SERVER['DOCUMENT_ROOT'] . $uri);
	header('Content-Type: application/octet-stream');
	header('Content-Length: ' . strlen($data));
	while (ob_get_level() > 0) { ob_end_flush(); }
	echo substr($data, 0, 64);
	flush();
	set_time_limit(0);
	sleep(30);
	exit;
}
return false;
'@, (New-Object Text.UTF8Encoding $false))
function Start-Feed {
	if (Test-Feed) { return }
	$script:server = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList '-S', "127.0.0.1:$Port", '-t', "`"$Feed`"", "`"$router`"" -WindowStyle Hidden -PassThru `
		-RedirectStandardOutput "$R\logs\update-feed.out.txt" -RedirectStandardError "$R\logs\update-feed.err.txt"
	for ($i = 0; $i -lt 20 -and -not (Test-Feed); $i++) { Start-Sleep -Milliseconds 250 }
}
function Stop-Feed {
	# only the server this suite started (another one on the port: the suite refuses to start, see below)
	if ($script:server -and -not $script:server.HasExited) { Stop-Process -Id $script:server.Id -Force; $script:server.WaitForExit() }
	$script:server = $null
	for ($i = 0; $i -lt 20 -and (Test-Feed); $i++) { Start-Sleep -Milliseconds 250 }
}

# --- signing (the test key from %USERPROFILE%\LunarisOT-signing\update-keys, or a throwaway key)
$keyDir = Join-Path $env:USERPROFILE 'LunarisOT-signing\update-keys'
function Get-TestSigner {
	$blob = [System.Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes("$keyDir\test.key"), [Text.Encoding]::UTF8.GetBytes('LunarisOT update key test'), [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
	$csp = New-Object System.Security.Cryptography.RSACryptoServiceProvider; $csp.PersistKeyInCsp = $false
	$csp.ImportCspBlob($blob); [Array]::Clear($blob, 0, $blob.Length)
	$rsa = New-Object System.Security.Cryptography.RSACng; $rsa.ImportParameters($csp.ExportParameters($true)); $csp.Clear()
	return $rsa
}
function New-Envelope([byte[]]$payload, $rsa, [string]$keyName) {
	$sig = $rsa.SignData($payload, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
	return ([ordered]@{ format = 1; key = $keyName; payload = [Convert]::ToBase64String($payload); sig = [Convert]::ToBase64String($sig) } | ConvertTo-Json -Compress)
}
$testSigner = Get-TestSigner
$throwaway = New-Object System.Security.Cryptography.RSACng(3072)

# --- the client
function Read-Log([string]$path = $logFile) {
	if (-not (Test-Path $path)) { return '' }
	$fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
	try { return (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
}
function Get-InstalledSerial {
	$t = [IO.File]::ReadAllText("$Client\.lunaris-update\installed.json") | ConvertFrom-Json
	return [int64](($utf8.GetString([Convert]::FromBase64String($t.envelope.payload)) | ConvertFrom-Json).serial)
}
# starts the client, lets it run, closes it; returns its log (the client writes info lines when it closes)
function Invoke-Client([int]$seconds = 12) {
	Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | ForEach-Object { $_.Kill(); $_.WaitForExit() }
	$p = Start-Process -FilePath $exe -WorkingDirectory $Client -PassThru
	Start-Sleep -Seconds $seconds
	# (an update's restart starts a new process from the same exe: close whichever runs)
	foreach ($q in @(Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe })) {
		[void]$q.CloseMainWindow()
		if (-not $q.WaitForExit(10000)) { $q.Kill(); $q.WaitForExit() }
	}
	Start-Sleep -Milliseconds 300
	return Read-Log
}
function Get-Release { return [IO.File]::ReadAllText("$Feed\test\release.json") }
function Set-Release([string]$text) { [IO.File]::WriteAllText("$Feed\test\release.json", $text, $utf8) }
function Get-Payload([string]$releaseText) { return ($utf8.GetString([Convert]::FromBase64String(($releaseText | ConvertFrom-Json).payload)) | ConvertFrom-Json) }
function Get-Files { $r = @{}; foreach ($f in Get-ChildItem $Client -Recurse -File -Force | Where-Object { $_.FullName -notlike '*\.lunaris-update\*' -and $_.Extension -ne '.log' }) { $r[$f.FullName] = $f.Length }; return $r }
function Same-Files($a, $b) { if ($a.Count -ne $b.Count) { return $false }; foreach ($k in $a.Keys) { if ($b[$k] -ne $a[$k]) { return $false } }; return $true }

# no What's New in the suite (a release without notes)
$noNotes = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-no-notes.json'
if (Test-Path $noNotes) { Remove-Item $noNotes }

if (Test-Feed) { throw "something already answers on port ${Port}: stop it first (the suite starts its own feed server)" }
Start-Feed
$good = $null
# (from here on a stop still ends the feed server: the finally below)
try {
	$good = Get-Release
	$goodPayload = Get-Payload $good
	if (-not (Test-Path "$Client\.lunaris-update\installed.json")) { throw "the client has no baseline: give it the feed's baseline first (release-update.ps1 -Baseline)" }
	if ((Get-InstalledSerial) -ne [int64]$goodPayload.serial) { throw "the client is not at the feed's release (client $(Get-InstalledSerial), feed $($goodPayload.serial)): give it the feed's baseline first" }
	$baseSerial = Get-InstalledSerial
	"suite: client at serial $baseSerial, feed http://127.0.0.1:$Port/"

	if (Want 'none') {
		Stop-Feed
		$before = Get-Files
		$log = Invoke-Client 14
		Check ($log.Contains('no answer from the update feed') -and $log.Contains('modules loaded')) 'none: the feed down: one calm line, then the client loads'
		Check ((Same-Files $before (Get-Files)) -and (Get-InstalledSerial) -eq $baseSerial) 'none: nothing changed'
		Start-Feed
	}

	if (Want 'forged') {
		$env = $good | ConvertFrom-Json
		$payload = $utf8.GetString([Convert]::FromBase64String($env.payload)).Replace("`"serial`":$baseSerial", "`"serial`":$($baseSerial + 5)")
		$env.payload = [Convert]::ToBase64String($utf8.GetBytes($payload))
		Set-Release ($env | ConvertTo-Json -Compress)
		$log = Invoke-Client
		Check ($log.Contains('the signature does not check out') -and $log.Contains('modules loaded') -and (Get-InstalledSerial) -eq $baseSerial) 'forged: a payload changed after signing is refused'
		Set-Release $good
	}

	if (Want 'untrusted') {
		$bytes = $utf8.GetBytes(($goodPayload | ConvertTo-Json -Depth 12 -Compress).Replace("`"serial`":$baseSerial", "`"serial`":$($baseSerial + 6)"))
		Set-Release (New-Envelope $bytes $throwaway 'stable-a')
		$log = Invoke-Client
		Check ($log.Contains('a key this client does not trust (stable-a)') -and (Get-InstalledSerial) -eq $baseSerial) 'untrusted: a key this build does not trust is refused'
		Set-Release (New-Envelope $bytes $throwaway 'test')
		$log = Invoke-Client
		Check ($log.Contains('the signature does not check out') -and (Get-InstalledSerial) -eq $baseSerial) 'untrusted: the trusted name with another key''s signature is refused'
		Set-Release $good
	}

	if (Want 'older') {
		$bytes = $utf8.GetBytes(($goodPayload | ConvertTo-Json -Depth 12 -Compress).Replace("`"serial`":$baseSerial", "`"serial`":$($baseSerial - 1)"))
		Set-Release (New-Envelope $bytes $testSigner 'test')
		$log = Invoke-Client
		Check ($log.Contains('an older release than this client') -and (Get-InstalledSerial) -eq $baseSerial) 'older: a signed release with a lower serial is refused'
		Set-Release $good
	}

	if (Want 'big') {
		Set-Release ('{"format":1,"pad":"' + ('x' * 70000) + '"}')
		$log = Invoke-Client
		# (our own exe stops it while it downloads, at the cap the feed asks for: c3-size-caps.diff; the release exe's
		# answer is refused by its size after the download)
		$stopped = $log.Contains('an answer too big to be a release') -or $log.Contains('http_error::too_large')
		Check ($stopped -and $log.Contains('modules loaded')) 'big: an answer over 64 KiB is refused'
		Set-Release $good
	}

	if (Want 'garbage') {
		Set-Release '<!DOCTYPE html><html><head><title>502 Bad Gateway</title></head><body>Bad gateway</body></html>'
		$log = Invoke-Client
		Check ($log.Contains('not a release (an error page?)') -and $log.Contains('modules loaded')) 'garbage: an HTML error page is refused'
		Set-Release $good
	}

	if (Want 'paths') {
		$i = 0
		foreach ($bad in @('../evil.txt', 'modules/../../evil.txt', 'C:/Windows/evil.txt', '/etc/evil', 'data/CON.txt', 'data/evil.txt.', 'evil.exe', 'data\evil.txt', 'modules/x/../evil.lua')) {
			$i++
			$list = '{"files":[{"p":"' + $bad.Replace('\', '\\') + '","s":4,"h":"' + ('a' * 64) + '"}]}'
			$lb = $utf8.GetBytes($list)
			$lh = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($lb) | ForEach-Object { $_.ToString('x2') }) -join ''
			[IO.File]::WriteAllBytes("$Feed\lists\$lh.json", $lb)
			$p = $goodPayload | ConvertTo-Json -Depth 12 | ConvertFrom-Json
			$p.serial = $baseSerial + 10 + $i
			$p.lists = [pscustomobject]@{ core = [pscustomobject]@{ sha256 = $lh; size = $lb.Length; count = 1 } }
			Set-Release (New-Envelope ($utf8.GetBytes(($p | ConvertTo-Json -Depth 12 -Compress))) $testSigner 'test')
			$log = Invoke-Client 10
			Check ($log.Contains('a path an update may not touch') -and -not (Test-Path "$Client\evil.exe") -and -not (Test-Path "$Client\data\evil.txt") -and (Get-InstalledSerial) -eq $baseSerial) "paths: '$bad' refused, nothing written"
		}
		Set-Release $good
	}

	# a real release D: one mods file changes
	$coreList = [IO.File]::ReadAllText("$Feed\lists\$($goodPayload.lists.core.sha256).json") | ConvertFrom-Json
	$target = @($coreList.files | Where-Object { $_.p -like 'mods/client_mods/*' } | Select-Object -First 1)[0]
	$newBytes = $utf8.GetBytes(([IO.File]::ReadAllText("$Client\$($target.p.Replace('/', '\'))")) + "`n-- update suite D`n")
	$newHash = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($newBytes) | ForEach-Object { $_.ToString('x2') }) -join ''
	foreach ($e in $coreList.files) { if ($e.p -eq $target.p) { $e.h = $newHash; $e.s = $newBytes.Length } }
	$listJson = '{"files":[' + (($coreList.files | ForEach-Object { '{"p":"' + $_.p + '","s":' + $_.s + ',"h":"' + $_.h + '"}' }) -join ',') + ']}'
	$lb = $utf8.GetBytes($listJson)
	$lh = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($lb) | ForEach-Object { $_.ToString('x2') }) -join ''
	[IO.File]::WriteAllBytes("$Feed\lists\$lh.json", $lb)
	$pD = $goodPayload | ConvertTo-Json -Depth 12 | ConvertFrom-Json
	$pD.serial = $baseSerial + 100
	$pD.lists.core.sha256 = $lh; $pD.lists.core.size = $lb.Length
	$releaseD = New-Envelope ($utf8.GetBytes(($pD | ConvertTo-Json -Depth 12 -Compress))) $testSigner 'test'
	$objD = "$Feed\objects\$newHash"
	$targetFile = "$Client\$($target.p.Replace('/', '\'))"
	$targetBefore = [IO.File]::ReadAllText($targetFile)

	if (Want 'swapped') {
		[IO.File]::WriteAllBytes($objD, $utf8.GetBytes('this is not the signed file'))
		Set-Release $releaseD
		$log = Invoke-Client 20
		Check ($log.Contains('a file is not the signed one') -and [IO.File]::ReadAllText($targetFile) -eq $targetBefore -and (Get-InstalledSerial) -eq $baseSerial) 'swapped: a file that is not the signed one is refused after three tries; nothing replaced'
		Check (-not (Test-Path "$Client\.lunaris-update\staging\$($target.p.Replace('/', '\'))")) 'swapped: the wrong file is not left in staging'
	}

	if (Want 'resume') {
		# a cut-off download left half a file in staging; the right object is in the feed now
		[IO.File]::WriteAllBytes($objD, $newBytes)
		$staged = "$Client\.lunaris-update\staging\$($target.p.Replace('/', '\'))"
		New-Item -ItemType Directory -Force (Split-Path $staged) | Out-Null
		[IO.File]::WriteAllBytes($staged, [byte[]]$newBytes[0..([math]::Floor($newBytes.Length / 2))])
		Set-Release $releaseD
		$log = Invoke-Client 14
		Check ([IO.File]::ReadAllText($targetFile).Contains('-- update suite D') -and (Get-InstalledSerial) -eq ($baseSerial + 100)) 'resume: a half-written staged file is downloaded again; the update applies'
	} elseif (Want 'update') {
		[IO.File]::WriteAllBytes($objD, $newBytes)
		Set-Release $releaseD
		$log = Invoke-Client 14
		Check ([IO.File]::ReadAllText($targetFile).Contains('-- update suite D') -and (Get-InstalledSerial) -eq ($baseSerial + 100)) 'update: the release with the right file applies'
	}

	if (Want 'repair') {
		# Repair Files against the feed (the brief's "Repair"; client launch chat, 2026-10-04): a listed file damaged and
		# another deleted; Repair Files (run by the repair_test mod as Options > Repair Files starts it) finds both,
		# fetches them, checks them against the release's signed hashes and puts them back; a second run finds every file
		# as it should be. (Neither file is one this session loaded already, so no restart is asked for.) The mod is put in
		# for this run only and taken out after: a file no release lists, which the updater and Repair Files leave alone
		# (release-update.ps1 refuses a client built with test mods)
		$mod = "$Client\mods\lunaris_repair_test"
		New-Item -ItemType Directory -Force $mod | Out-Null
		Copy-Item "$PSScriptRoot\repair_test\*" $mod
		try {
			$cur = Get-InstalledSerial
			$damaged = "$Client\mods\README.txt"
			$missing = (Get-ChildItem "$Client\data\sounds" -Recurse -Filter '*.ogg' | Sort-Object Length | Select-Object -First 1).FullName
			$hashDamaged = (Get-FileHash $damaged -Algorithm SHA256).Hash
			$hashMissing = (Get-FileHash $missing -Algorithm SHA256).Hash
			[IO.File]::WriteAllText($damaged, 'damaged by the update suite')
			Remove-Item -LiteralPath $missing
			$resultFile = "$Client\repair-test-result.txt"
			if (Test-Path $resultFile) { Remove-Item $resultFile }
			[IO.File]::WriteAllText("$Client\repair-test.txt", '2')
			$log = Invoke-Client 120
			$answers = @(if (Test-Path $resultFile) { Get-Content $resultFile })
			$back = (Test-Path -LiteralPath $missing) -and (Get-FileHash -LiteralPath $missing -Algorithm SHA256).Hash -eq $hashMissing -and (Get-FileHash $damaged -Algorithm SHA256).Hash -eq $hashDamaged
			Check ($answers.Count -ge 1 -and $answers[0] -eq 'Repaired: 2 files.' -and $back) "repair: a damaged and a missing file are fetched from the feed and put back ($($answers -join ' | '))"
			Check ($answers.Count -ge 2 -and $answers[1] -match '^All [\d,]+ files are as they should be\.$') 'repair: a second run finds every file as it should be'
			Check ((Get-InstalledSerial) -eq $cur -and -not (Test-Path "$Client\repair-test.txt") -and -not (Test-Path "$Client\.lunaris-update\journal.lua")) 'repair: the installed release is unchanged, nothing left half done, the test ran once'
		} finally {
			Remove-Item $mod -Recurse -Force
			foreach ($leftover in "$Client\repair-test.txt", "$Client\repair-test-result.txt") { if (Test-Path $leftover) { Remove-Item $leftover } }
		}
	}

	if (Want 'mapfile') {
		# a release that changes one minimap file (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md part E): a map
		# file's name carries its SHA-256, so the new one comes under a new name; the updater fetches it and drops the old one
		# (it drops what an earlier signed list put there). The new file is another part's real map file (a valid one: this
		# test build then shows that part's picture there)
		$cur = Get-InstalledSerial
		$curPayload = Get-Payload (Get-Release)
		if ([int64]$curPayload.serial -ne $cur) { throw "mapfile: the feed's release is not the client's (feed $($curPayload.serial), client $cur)" }
		$mList = [IO.File]::ReadAllText("$Feed\lists\$($curPayload.lists.core.sha256).json") | ConvertFrom-Json
		$maps = @($mList.files | Where-Object { $_.p -match '^data/things/\d+/minimap-.+-[0-9a-f]{64}\.bmp\.lzma$' })
		# (the old path and the donor's values as plain text: the list's entries are changed below. A donor with other
		# words than the old file, so a run on a client an earlier run changed still renames it)
		$oldPath = [string]$maps[0].p
		$oldHash = [string]$maps[0].h
		$donor = @($maps | Where-Object { $_.h -ne $oldHash })[0]
		$donorPath, $donorHash, $donorSize = [string]$donor.p, [string]$donor.h, [int64]$donor.s
		$newPath = $oldPath -replace '-[0-9a-f]{64}\.bmp\.lzma$', ('-' + $donorHash + '.bmp.lzma')
		if (-not (Test-Path "$Feed\objects\$donorHash")) { [IO.File]::Copy("$Client\$($donorPath.Replace('/', '\'))", "$Feed\objects\$donorHash") }
		foreach ($e in $mList.files) { if ($e.p -eq $oldPath) { $e.p = $newPath; $e.h = $donorHash; $e.s = $donorSize } }
		$mb = $utf8.GetBytes('{"files":[' + (($mList.files | ForEach-Object { '{"p":"' + $_.p + '","s":' + $_.s + ',"h":"' + $_.h + '"}' }) -join ',') + ']}')
		$mh = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($mb) | ForEach-Object { $_.ToString('x2') }) -join ''
		[IO.File]::WriteAllBytes("$Feed\lists\$mh.json", $mb)
		$pM = $curPayload | ConvertTo-Json -Depth 12 | ConvertFrom-Json
		$pM.serial = $cur + 20
		$pM.lists.core.sha256 = $mh; $pM.lists.core.size = $mb.Length
		Set-Release (New-Envelope ($utf8.GetBytes(($pM | ConvertTo-Json -Depth 12 -Compress))) $testSigner 'test')
		$log = Invoke-Client 20
		$newFile = "$Client\$($newPath.Replace('/', '\'))"
		$serialOk = (Get-InstalledSerial) -eq ($cur + 20)
		$oldGone = -not (Test-Path -LiteralPath "$Client\$($oldPath.Replace('/', '\'))")
		$newRight = (Test-Path -LiteralPath $newFile) -and (Get-FileHash -LiteralPath $newFile -Algorithm SHA256).Hash.ToLower() -eq $donorHash
		Check ($serialOk -and $oldGone -and $newRight) "mapfile: a release that changes one minimap file: the new name fetched, the old one dropped (serial $(Get-InstalledSerial), old gone $oldGone, new right $newRight)"
	}

	if (Want 'stalemap') {
		# a zip unpacked over an older folder (client chat 3, 2026-10-07; part E): a minimap file of the same part of the map
		# that no signed list of this client names, named to sort first (for each part the client takes the first file by
		# name). The client removes it at its next start, before anything draws the map; every listed map file stays
		$mapDir = (Get-ChildItem "$Client\data\things" -Directory | Select-Object -First 1).FullName
		$realMap = Get-ChildItem $mapDir -File | Where-Object { $_.Name -match '^minimap-.+-[0-9a-f]{64}\.bmp\.lzma$' } | Select-Object -First 1
		$stale = Join-Path $mapDir ($realMap.Name -replace '-[0-9a-f]{64}\.bmp\.lzma$', ('-' + ('0' * 64) + '.bmp.lzma'))
		try {
			[IO.File]::Copy($realMap.FullName, $stale, $true)
			$mapsBefore = @(Get-ChildItem $mapDir -File | Where-Object { $_.Name -match '^(minimap|satellite)-' }).Count
			$log = Invoke-Client 12
			$mapsAfter = @(Get-ChildItem $mapDir -File | Where-Object { $_.Name -match '^(minimap|satellite)-' }).Count
			Check (-not (Test-Path $stale) -and $mapsAfter -eq $mapsBefore - 1 -and $log.Contains('1 map file(s) no signed list of this client names were removed') -and
				$log.Contains('modules loaded')) "stalemap: a map file no signed list names (a zip over an older folder) is removed at the start; the $($mapsBefore - 1) listed ones stay"
		} finally {
			if (Test-Path $stale) { Remove-Item $stale -Force }
		}
	}

	if (Want 'powercut') {
		# the client stopped mid-swap: staging holds the new file, the journal says "swapping"; the feed is down, so only
		# the boot step can finish it
		Stop-Feed
		$cur = Get-InstalledSerial
		$pE = $goodPayload | ConvertTo-Json -Depth 12 | ConvertFrom-Json
		$pE.serial = $cur + 1
		$envE = New-Envelope ($utf8.GetBytes(($pE | ConvertTo-Json -Depth 12 -Compress))) $testSigner 'test'
		$eBytes = $utf8.GetBytes(([IO.File]::ReadAllText($targetFile)) + "-- power cut E`n")
		$eHash = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($eBytes) | ForEach-Object { $_.ToString('x2') }) -join ''
		$staged = "$Client\.lunaris-update\staging\$($target.p.Replace('/', '\'))"
		New-Item -ItemType Directory -Force (Split-Path $staged) | Out-Null
		[IO.File]::WriteAllBytes($staged, $eBytes)
		$installedText = '{"format":1,"envelope":' + $envE + '}'
		$q = [char]34
		$journal = "return {`n`t[${q}files${q}] = {`n`t`t{ [${q}action${q}] = ${q}replace${q}, [${q}h${q}] = $q$eHash$q, [${q}p${q}] = $q$($target.p)$q },`n`t},`n`t[${q}installed${q}] = " + ('"' + $installedText.Replace('\', '\\').Replace('"', '\"') + '"') + ",`n`t[${q}serial${q}] = $($cur + 1),`n`t[${q}state${q}] = ${q}swapping${q},`n}"
		[IO.File]::WriteAllText("$Client\.lunaris-update\journal.lua", $journal, $utf8)
		$log = Invoke-Client 14
		Check ($log.Contains('finishing an update a stop cut short') -and [IO.File]::ReadAllText($targetFile).Contains('-- power cut E') -and (Get-InstalledSerial) -eq ($cur + 1) -and -not (Test-Path "$Client\.lunaris-update\journal.lua")) 'powercut: a half-swapped update is finished at the next start, before anything loads'
		Start-Feed
		# the feed's release is older than the client now: the suite's own next release goes above it
	}

	if (Want 'stall') {
		# a download that goes quiet (security review, 2026-10-04): the feed sends the first bytes of the changed file, then
		# nothing for 30 s; the client stops it after 20 s without progress and tries again, and the update applies (the
		# first run of this case found the 20 s never came: OTClient reports progress every 100 ms, data or not). The file
		# is made big, 3 MB of OTML comment lines, so its own time limit, a second per 64 KiB, is longer than the 20 s, and
		# the feed's closing the quiet answer at 30 s comes after the retry
		$cur = Get-InstalledSerial
		$fBytes = $utf8.GetBytes(([IO.File]::ReadAllText($targetFile)) + "// stall F`n" + (('// ' + ('x' * 1021) + "`n") * 3072))
		$fHash = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($fBytes) | ForEach-Object { $_.ToString('x2') }) -join ''
		[IO.File]::WriteAllBytes("$Feed\objects\$fHash", $fBytes)
		$fList = [IO.File]::ReadAllText("$Feed\lists\$($goodPayload.lists.core.sha256).json") | ConvertFrom-Json
		foreach ($e in $fList.files) { if ($e.p -eq $target.p) { $e.h = $fHash; $e.s = $fBytes.Length } }
		$fb = $utf8.GetBytes('{"files":[' + (($fList.files | ForEach-Object { '{"p":"' + $_.p + '","s":' + $_.s + ',"h":"' + $_.h + '"}' }) -join ',') + ']}')
		$fh = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($fb) | ForEach-Object { $_.ToString('x2') }) -join ''
		[IO.File]::WriteAllBytes("$Feed\lists\$fh.json", $fb)
		$pF = $goodPayload | ConvertTo-Json -Depth 12 | ConvertFrom-Json
		$pF.serial = $cur + 7
		$pF.lists.core.sha256 = $fh; $pF.lists.core.size = $fb.Length
		Set-Release (New-Envelope ($utf8.GetBytes(($pF | ConvertTo-Json -Depth 12 -Compress))) $testSigner 'test')
		[IO.File]::WriteAllText("$Feed\stall.txt", "/objects/$fHash")
		$log = Invoke-Client 50
		# (the update's restart keeps the first session's log, the one with the retry, as <name>.previous.log)
		$log += Read-Log "$Client\$compact.previous.log"
		Check ($log.Contains('a download made no progress for 20 seconds: tried again') -and (Get-FileHash $targetFile -Algorithm SHA256).Hash.ToLower() -eq $fHash -and (Get-InstalledSerial) -eq ($cur + 7)) 'stall: a download that went quiet is stopped after 20 s and tried again; the update applies'
		if (Test-Path "$Feed\stall.txt") { Remove-Item "$Feed\stall.txt" }
	}

	if (Want 'lock') {
		[IO.File]::WriteAllText("$Client\.lunaris-update\check.lock", 'started')
		$log = Invoke-Client 10
		Check ($log.Contains('the last start stopped during an update check: skipped this time') -and -not (Test-Path "$Client\.lunaris-update\check.lock") -and $log.Contains('modules loaded')) 'lock: a start that stopped during the last check skips one check, then plays'
	}

	if (Want 'spare') {
		# the spare key taking over (brief A and Security 1: a lost or leaked key is replaced by an update signed with the
		# other): a build trusts two keys, and a release signed with the second is taken like one signed with the first.
		# This test build trusts the test key alone, so for this case its keys file also trusts the throwaway key, as
		# 'spare' (the file is put back after)
		$keysFile = "$Client\modules\client_launch\keys.lua"
		$keysBefore = [IO.File]::ReadAllText($keysFile)
		try {
			$pub = $throwaway.ExportParameters($false)
			$hex = ($pub.Modulus | ForEach-Object { $_.ToString('X2') }) -join ''
			$le = [byte[]]$pub.Modulus.Clone(); [Array]::Reverse($le)
			$dec = (New-Object System.Numerics.BigInteger (, [byte[]]($le + [byte]0))).ToString()
			if (-not $keysBefore.Contains("  trusted = {`n")) { throw "the keys file's layout changed" }
			[IO.File]::WriteAllText($keysFile, $keysBefore.Replace("  trusted = {`n", "  trusted = {`n    ['spare'] = { hex = '$hex', decimal = '$dec', fingerprint = 'update-run-spare' },`n"), $utf8)
			$cur = Get-InstalledSerial
			$payload = Get-Payload (Get-Release)
			$payload.serial = $cur + 30
			Set-Release (New-Envelope ($utf8.GetBytes(($payload | ConvertTo-Json -Depth 12 -Compress))) $throwaway 'spare')
			$log = Invoke-Client
			Check ($log.Contains('modules loaded') -and (Get-InstalledSerial) -eq ($cur + 30)) 'spare: a release signed with the second trusted key is taken (the spare key taking over)'
		} finally {
			[IO.File]::WriteAllText($keysFile, $keysBefore, $utf8)
			Set-Release $good
		}
	}

	if (Want 'required') {
		$cur = Get-InstalledSerial
		$pG = $pD | ConvertTo-Json -Depth 12 | ConvertFrom-Json
		$pG.serial = $cur + 50
		$pG.required = $true
		$gBytes = $utf8.GetBytes(([IO.File]::ReadAllText($targetFile)) + "-- required G`n")
		$gHash = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($gBytes) | ForEach-Object { $_.ToString('x2') }) -join ''
		$gList = [IO.File]::ReadAllText("$Feed\lists\$($pD.lists.core.sha256).json") | ConvertFrom-Json
		foreach ($e in $gList.files) { if ($e.p -eq $target.p) { $e.h = $gHash; $e.s = $gBytes.Length } }
		$gJson = '{"files":[' + (($gList.files | ForEach-Object { '{"p":"' + $_.p + '","s":' + $_.s + ',"h":"' + $_.h + '"}' }) -join ',') + ']}'
		$glb = $utf8.GetBytes($gJson)
		$glh = ((New-Object Security.Cryptography.SHA256Managed).ComputeHash($glb) | ForEach-Object { $_.ToString('x2') }) -join ''
		[IO.File]::WriteAllBytes("$Feed\lists\$glh.json", $glb)
		$pG.lists.core.sha256 = $glh; $pG.lists.core.size = $glb.Length
		# the object is wrong on purpose: the required update cannot install
		[IO.File]::WriteAllBytes("$Feed\objects\$gHash", $utf8.GetBytes('wrong'))
		Set-Release (New-Envelope ($utf8.GetBytes(($pG | ConvertTo-Json -Depth 12 -Compress))) $testSigner 'test')
		$log = Invoke-Client 20
		Check ($log.Contains('a required update failed') -and -not $log.Contains('modules loaded') -and (Get-InstalledSerial) -eq $cur) 'required: a required release that cannot install stops the client at the Downloads page; nothing plays'
		[IO.File]::Delete("$Feed\objects\$gHash")
	}
} finally {
	if ($good) { Set-Release $good }
	$testSigner.Dispose(); $throwaway.Dispose()
	Stop-Feed
}
if ($failed) { Write-Host "update-run: $failed failed"; exit 1 }
Write-Host 'update-run: all passed'
