# Publishes a Lunaris Client update feed from a built client (client launch chat, 2026-10-04; brief A and Security 1-9;
# design: deploy/CLIENT-LAUNCH-RESEARCH.md 1.2-1.11). Static files only, for website/files/update/:
#   <channel>/release.json   the signed envelope {format, key, payload (base64), sig (base64)}: small, never cached long
#   lists/<sha256>.json      one file list per component (core, windows, sounds): {"files":[{"p","s","h"}]}
#   objects/<sha256>         every file of the release under its SHA-256: cached for good
# The payload: channel, serial (only grows), version, label, date, required, lists (each pinned by its SHA-256 and
# size), notes (the newest 5 releases of setup/releases.json: What's New, signed with the rest).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\release-update.ps1 -Client <dir>\LunarisClient -Channel stable|test
#     [-Feed deploy\out\update] [-Version 1.0.0] [-Required] [-Baseline [-Zip]] [-Key stable-b] [-Releases setup\releases.json|none]
# -Baseline also writes the package baseline into the client folder (.lunaris-update\installed.json and the lists), so
# a zip or Setup made from it knows what it holds; -Zip then makes the players' zip from that folder (beside it:
# LunarisClient-<version>-windows.zip, its files and the baseline; security review 2026-10-04: a zip without one, unpacked
# over a newer client, left that client's newer baseline over older files). Upload order: objects, then lists, then
# <channel>/release.json last (the tool prints the list). Signs with %USERPROFILE%\LunarisOT-signing\update-keys\
# (stable: stable-a, test: test; -Key another one the client trusts: the spare taking over); never prints a key.
param(
	[Parameter(Mandatory = $true)][string]$Client,
	[Parameter(Mandatory = $true)][ValidateSet('stable', 'test')][string]$Channel,
	[string]$Feed = '',
	[string]$Version = '1.0.0',
	[switch]$Required,
	[switch]$Baseline,
	[switch]$Zip,
	[ValidatePattern('^$|^[a-z0-9]+(-[a-z0-9]+)?$')][string]$Key = '',
	[string]$Releases = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Feed) { $Feed = "$R\deploy\out\update" }
if (-not $Releases) { $Releases = "$R\setup\releases.json" }
if ($Zip -and -not $Baseline) { throw '-Zip packs the baseline too: give -Baseline with it' }
$Client = (Resolve-Path $Client).Path
$Feed = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Feed)
$keyDir = Join-Path $env:USERPROFILE 'LunarisOT-signing\update-keys'
# (after a takeover by the spare, the keys folder's stable-key.txt names the key that signs: deploy/ltc/UPDATE-KEYS.md)
$keyName = if ($Key) { $Key } elseif ($Channel -eq 'stable' -and (Test-Path (Join-Path $keyDir 'stable-key.txt'))) { (Get-Content (Join-Path $keyDir 'stable-key.txt') -Raw).Trim() } elseif ($Channel -eq 'stable') { 'stable-a' } else { 'test' }
if ($keyName -notmatch '^[a-z0-9]+(-[a-z0-9]+)?$') { throw "not a key name: $keyName" }
$utf8 = New-Object Text.UTF8Encoding $false

# --- the rules every client checks too (modules/client_launch/feed.lua): which paths an update may touch
$rootFiles = @('LunarisClient.exe', 'LunarisClientDX.exe', 'OpenAL32.dll', 'init.lua', 'lunaris_boot.lua', 'otclientrc.lua', 'cacert.pem', 'LICENSES.txt', 'THIRD-PARTY-NOTICES.txt')
$topFolders = @('data', 'modules', 'mods')
$deviceNames = '^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?$'
function Test-UpdatePath([string]$p) {
	if ($p.Length -eq 0 -or $p.Length -gt 240) { return 'length' }
	if ($p -match '[\x00-\x1f\x7f\\:*?"<>|]' -or $p -match '[^\x20-\x7e]') { return 'characters' }
	if ($p.StartsWith('/') -or $p -match '^[A-Za-z]:') { return 'absolute' }
	$parts = $p -split '/'
	foreach ($part in $parts) {
		if ($part -eq '' -or $part -eq '.' -or $part -eq '..') { return 'empty or dot segment' }
		if ($part -match $deviceNames) { return 'device name' }
		if ($part.EndsWith('.') -or $part.EndsWith(' ')) { return 'trailing dot or space' }
	}
	if ($parts.Count -eq 1) { if ($rootFiles -notcontains $p) { return 'not an update file at the root' } }
	elseif ($topFolders -notcontains $parts[0]) { return 'not under data/, modules/ or mods/' }
	return $null
}

# --- 1. the client
$exe = Join-Path $Client 'LunarisClient.exe'
if (-not (Test-Path $exe)) { throw "no LunarisClient.exe in $Client" }
$init = [IO.File]::ReadAllText((Join-Path $Client 'init.lua'))
$built = [regex]::Match($init, 'LUNARIS_CHANNEL = "([a-z]+)"').Groups[1].Value
if ($built -ne $Channel) { throw "this client was built for the '$built' channel (build-ltc.ps1 -Channel $Channel)" }
# the players' channel carries only game files the release check passed, unchanged since (the release build chat,
# 2026-10-08; the owner's D101; deploy\ltc\release-stamp.ps1)
if ($Channel -eq 'stable') {
	. "$PSScriptRoot\release-stamp.ps1"
	$stamp = Assert-ReleaseStamp $Client
	"release check: the game files are those the check passed (list sha256 $($stamp.listSha256.Substring(0, 12))...)"
}
$label = [regex]::Match($init, 'LUNARIS_BUILD = "([^"]+)"').Groups[1].Value
if ($Channel -eq 'stable' -and $label.EndsWith('+')) { throw "the build has uncommitted changes ($label): commit, build again, then release" }
$testMods = @(Get-ChildItem (Join-Path $Client 'mods') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'lunaris_*' })
if ($testMods) { throw "test mods in the client: $($testMods.Name -join ', ') (a release is built without -TestMods)" }
# the key must be one this client trusts (its keys file names them): a release signed with another would be refused by
# every client
$keysLua = [IO.File]::ReadAllText((Join-Path $Client 'modules\client_launch\keys.lua'))
$trustedHere = @([regex]::Matches($keysLua, "\['([a-z0-9-]+)'\] = \{") | ForEach-Object { $_.Groups[1].Value })
if ($trustedHere -notcontains $keyName) { throw "this client trusts $($trustedHere -join ', '), not $keyName" }

# --- 2. every managed file: path, size, SHA-256, component
$sha = [Security.Cryptography.SHA256]::Create()
$files = New-Object System.Collections.Generic.List[object]
$seen = @{}
foreach ($f in Get-ChildItem $Client -Recurse -File -Force) {
	$p = $f.FullName.Substring($Client.Length + 1).Replace('\', '/')
	if ($p -like '.lunaris-update/*' -or $p -like '*.log' -or $p -eq 'config.ini' -or $p -like 'unins000.*' -or $p -eq 'lunaris-version.txt') { continue }
	$why = Test-UpdatePath $p
	if ($why) { throw "$p cannot be in an update: $why" }
	$lower = $p.ToLowerInvariant()
	if ($seen.ContainsKey($lower)) { throw "$p and $($seen[$lower]) differ only in case" }
	$seen[$lower] = $p
	if ($f.Length -gt 64MB) { throw "$p is over 64 MiB" }
	$stream = [IO.File]::OpenRead($f.FullName)
	try { $h = ($sha.ComputeHash($stream) | ForEach-Object { $_.ToString('x2') }) -join '' } finally { $stream.Dispose() }
	$component = if ($p -in @('LunarisClient.exe', 'LunarisClientDX.exe', 'OpenAL32.dll')) { 'windows' } elseif ($p -like 'data/sounds/*') { 'sounds' } else { 'core' }
	$files.Add([pscustomobject]@{ p = $p; s = $f.Length; h = $h; c = $component; full = $f.FullName })
}
$files = @($files | Sort-Object { $_.p } -CaseSensitive)
"files: $($files.Count), $([math]::Round(($files | Measure-Object s -Sum).Sum / 1MB, 1)) MiB"

# a path whose name changes only in its case since the last release: refused (Windows sees one file, so the players'
# clients would keep it under the new name and also set it aside as dropped under the old one; security review,
# 2026-10-04). Rename it in two releases (another name first), or keep the old spelling.
$releaseFile = Join-Path $Feed "$Channel\release.json"
if (Test-Path $releaseFile) {
	$lastPayload = $utf8.GetString([Convert]::FromBase64String(([IO.File]::ReadAllText($releaseFile) | ConvertFrom-Json).payload)) | ConvertFrom-Json
	$lastPaths = @{}
	foreach ($list in $lastPayload.lists.PSObject.Properties) {
		$listFile = Join-Path $Feed "lists\$($list.Value.sha256).json"
		if (-not (Test-Path $listFile)) { throw "the last release's list $($list.Name) is not in $Feed\lists: the paths can't be compared" }
		foreach ($e in ([IO.File]::ReadAllText($listFile) | ConvertFrom-Json).files) { $lastPaths[$e.p.ToLowerInvariant()] = $e.p }
	}
	foreach ($f in $files) {
		$before = $lastPaths[$f.p.ToLowerInvariant()]
		if ($before -and $before -cne $f.p) { throw "$before is now $($f.p): only its case changed (rename it in two releases, or keep the old spelling)" }
	}
}

# --- 3. objects and lists
foreach ($d in 'objects', 'lists', $Channel) { New-Item -ItemType Directory -Force (Join-Path $Feed $d) | Out-Null }
$newObjects = 0; $newBytes = 0
foreach ($f in $files) {
	$obj = Join-Path $Feed "objects\$($f.h)"
	# (.NET's own copy: PowerShell's Copy-Item and Test-Path read "[...]" in a name as a wildcard, and 24 shop pictures
	# named like "00001[64x64x8BPP].png" were never copied)
	if (-not [IO.File]::Exists($obj)) {
		[IO.File]::Copy($f.full, $obj)
		$newObjects++; $newBytes += $f.s
	}
}
# every object of this release is there, and right (a missing or damaged one would fail every client's update)
foreach ($f in $files) {
	$obj = Join-Path $Feed "objects\$($f.h)"
	if (-not [IO.File]::Exists($obj) -or (New-Object IO.FileInfo $obj).Length -ne $f.s) { throw "the object of $($f.p) is missing or the wrong size in $Feed\objects" }
}
$lists = [ordered]@{}
foreach ($component in 'core', 'windows', 'sounds') {
	$entries = @($files | Where-Object { $_.c -eq $component } | ForEach-Object { '{"p":"' + $_.p + '","s":' + $_.s + ',"h":"' + $_.h + '"}' })
	$json = '{"files":[' + ($entries -join ',') + ']}'
	$bytes = $utf8.GetBytes($json)
	$h = ($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') }) -join ''
	[IO.File]::WriteAllBytes((Join-Path $Feed "lists\$h.json"), $bytes)
	$lists[$component] = [ordered]@{ sha256 = $h; size = $bytes.Length; count = $entries.Count }
}

# --- 4. What's New: the newest 5 releases of setup/releases.json, checked (the release stops on a violation)
$notes = $null
# (-Releases none: a test feed without notes; with notes the client shows What's New and waits for Continue)
if ($Releases -ne 'none' -and (Test-Path $Releases)) {
	$areas = @('Quests', 'NPCs', 'Monsters and Loot', 'Spells', 'Houses', 'Events', 'Client', 'Website', 'Store and VIP', 'Rankings', 'Fair Play', 'World')
	$doc = [IO.File]::ReadAllText($Releases) | ConvertFrom-Json
	if ($doc.format -ne 1) { throw "$Releases : format must be 1" }
	$ids = @{}; $keys = @{}; $prevDate = '9999-12-31'
	foreach ($rel in $doc.releases) {
		foreach ($field in 'id', 'version', 'date', 'title', 'intro') { if (-not $rel.$field) { throw "$Releases : a release without $field" } }
		if ($rel.id -notmatch '^[a-z0-9-]{3,40}$' -or $ids.ContainsKey($rel.id)) { throw "$Releases : release id '$($rel.id)' (a-z, 0-9, -, unique)" }
		$ids[$rel.id] = 1
		if ($rel.date -notmatch '^\d{4}-\d{2}-\d{2}$' -or $rel.date -gt $prevDate) { throw "$Releases : $($rel.id) date (newest first)" }
		$prevDate = $rel.date
		$count = 0
		foreach ($text in @($rel.title, $rel.intro)) { if ($text -match '<|>|&#|http' -or $text.Length -gt 200) { throw "$Releases : $($rel.id) title or intro (plain, 200 letters or fewer)" } }
		# the client draws Latin-1 (modules/client_launch/ui.lua turns curly quotes, dashes and "..." into plain ones and
		# anything else past Latin-1 into "?"): no letter it cannot show
		foreach ($text in @($rel.title, $rel.intro) + @($rel.sections | ForEach-Object { $_.items } | ForEach-Object { $_.text })) {
			# (the curly quotes, dashes and ... made from their codes: Windows PowerShell reads a script without a BOM in the
			# ANSI code page)
			$curly = @{ single = [string][char]0x2018 + [char]0x2019; double = [string][char]0x201C + [char]0x201D; dash = [string][char]0x2013 + [char]0x2014; dots = [string][char]0x2026 }
			$plain = ([string]$text) -replace "[$($curly.single)]", "'" -replace "[$($curly.double)]", '"' -replace "[$($curly.dash)]", '-' -replace $curly.dots, '...'
			if ($plain -match '[^\x20-\x7E\xA0-\xFF]') { throw "$Releases : $($rel.id) has a letter the client cannot show ('$($Matches[0])'): plain letters, Latin-1 accents at most" }
			# words players use (owner, 2026-10-04: clear, short, accurate, easy to follow without coding; deploy/PLAYER-REPORTS.md 5)
			if ($plain -match '(?i)\b(lua|nil|null|exceptions?|opcodes?|packets?|callbacks?|modules?|minidumps?|crash ?dumps?|pdb|dlls?|api|json|heap|segfaults?|asserts?|refactor\w*|regressions?)\b|\bc\+\+') {
				throw "$Releases : $($rel.id) says '$($Matches[0])', a program word: write what players saw and what is different now"
			}
			if ($plain -match '(?i)\b(various|minor|general|several|some) (bug ?)?(fixes|improvements|changes|tweaks)\b|\bbug ?fixes\b|\b(stability|performance) improvements\b') {
				throw "$Releases : $($rel.id) says '$($Matches[0])': name what got better instead"
			}
		}
		foreach ($section in $rel.sections) {
			if ($section.kind -notin @('added', 'changed', 'fixed', 'removed')) { throw "$Releases : $($rel.id) kind '$($section.kind)'" }
			foreach ($item in $section.items) {
				$count++
				if ($areas -notcontains $item.area) { throw "$Releases : $($rel.id) area '$($item.area)'" }
				if (-not $item.key -or $keys.ContainsKey("$($rel.id)/$($item.key)")) { throw "$Releases : $($rel.id) item key '$($item.key)' (unique)" }
				$keys["$($rel.id)/$($item.key)"] = 1
				if (-not $item.text -or $item.text.Length -gt 160 -or $item.text -match '<|>|&#|http') { throw "$Releases : $($rel.id)/$($item.key) text (plain, one fact, 160 letters or fewer)" }
			}
		}
		if ($count -gt 12) { throw "$Releases : $($rel.id) has $count items (12 or fewer: one phone screen)" }
		if ($rel.link -and $rel.link -notmatch '^/[A-Za-z0-9/_?=&.-]*$') { throw "$Releases : $($rel.id) link (a path on our website)" }
	}
	$newest = @($doc.releases | Select-Object -First 5)
	if ($newest.Count) { $notes = [ordered]@{ current = $newest[0].id; releases = $newest } }
}

# --- 5. the payload, its serial above the last published one
function Read-Pub([string]$name) {
	$file = Join-Path $keyDir "$name.pub.txt"
	if ($name -notmatch '^[a-z0-9]+(-[a-z0-9]+)?$' -or -not (Test-Path $file)) { return $null }
	$values = @{}; foreach ($line in Get-Content $file) { if ($line -match '^(\w+)=(.+)$') { $values[$Matches[1]] = $Matches[2] } }
	$values.modulus = [byte[]]::new(384)
	for ($i = 0; $i -lt 384; $i++) { $values.modulus[$i] = [Convert]::ToByte($values.hex.Substring($i * 2, 2), 16) }
	return $values
}
$pub = Read-Pub $keyName
if (-not $pub) { throw "no $keyName key (deploy\ltc\new-update-key.ps1 -Name $keyName)" }
function Test-Envelope($envelope, [byte[]]$modulus) {
	$params = New-Object System.Security.Cryptography.RSAParameters
	$params.Modulus = $modulus; $params.Exponent = [byte[]](1, 0, 1)
	$v = New-Object System.Security.Cryptography.RSACng
	try {
		$v.ImportParameters($params)
		return $v.VerifyData([Convert]::FromBase64String($envelope.payload), [Convert]::FromBase64String($envelope.sig), [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
	} finally { $v.Dispose() }
}
[int64]$serial = [int64](Get-Date).ToUniversalTime().ToString('yyyyMMddHHmm')
if (Test-Path $releaseFile) {
	# the release published now must check out with the key it names (any of ours: the spare signs after a takeover)
	$old = [IO.File]::ReadAllText($releaseFile) | ConvertFrom-Json
	$oldPub = Read-Pub "$($old.key)"
	if ($oldPub -and (Test-Envelope $old $oldPub.modulus)) {
		$oldSerial = [int64](($utf8.GetString([Convert]::FromBase64String($old.payload)) | ConvertFrom-Json).serial)
		if ($serial -le $oldSerial) { $serial = $oldSerial + 1 }
	} else {
		throw "$releaseFile is not signed with a key of ours ($($old.key)): check it before publishing over it"
	}
}
$payload = [ordered]@{
	channel = $Channel; serial = $serial; version = $Version; label = $label; date = (Get-Date).ToString('yyyy-MM-dd')
	required = [bool]$Required; lists = $lists
}
if ($notes) { $payload.notes = $notes }
$payloadBytes = $utf8.GetBytes(($payload | ConvertTo-Json -Depth 12 -Compress))
if ($payloadBytes.Length -gt 48KB) { throw "the payload is $($payloadBytes.Length) bytes (the clients take 64 KiB with the envelope): fewer notes" }

# --- 6. sign (the private key: DPAPI, this Windows user; never printed), then check the signature with the public half
# (a spare restored from its backup may sit in offline\)
$keyFile = Join-Path $keyDir "$keyName.key"
if (-not (Test-Path $keyFile) -and (Test-Path (Join-Path $keyDir "offline\$keyName.key"))) { $keyFile = Join-Path $keyDir "offline\$keyName.key" }
if (-not (Test-Path $keyFile)) { throw "the private half of $keyName is not on this PC (restore it: deploy\ltc\backup-update-keys.ps1 -Restore)" }
$blob = [System.Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($keyFile), [Text.Encoding]::UTF8.GetBytes("LunarisOT update key $keyName"), [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
$csp = New-Object System.Security.Cryptography.RSACryptoServiceProvider; $csp.PersistKeyInCsp = $false
$signer = New-Object System.Security.Cryptography.RSACng
try {
	$csp.ImportCspBlob($blob)
	$signer.ImportParameters($csp.ExportParameters($true))
	$sig = $signer.SignData($payloadBytes, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
} finally { [Array]::Clear($blob, 0, $blob.Length); $csp.Clear(); $signer.Dispose() }
$envelope = [ordered]@{ format = 1; key = $keyName; payload = [Convert]::ToBase64String($payloadBytes); sig = [Convert]::ToBase64String($sig) }
if (-not (Test-Envelope ([pscustomobject]$envelope) $pub.modulus)) { throw 'the new signature does not verify with the public key: nothing published' }
$envelopeJson = $envelope | ConvertTo-Json -Compress
$tmp = "$releaseFile.tmp"
[IO.File]::WriteAllText($tmp, $envelopeJson, $utf8)
Move-Item $tmp $releaseFile -Force
"release: $Channel serial $serial, label $label, key $keyName ($($pub.fingerprint)), $($files.Count) files; new objects: $newObjects ($([math]::Round($newBytes / 1MB, 1)) MiB)"
foreach ($c in $lists.Keys) { "  list $c : $($lists[$c].count) files, lists/$($lists[$c].sha256).json" }
"upload order: objects/ (new ones), lists/, then $Channel/release.json last"

# --- 7. the package baseline (what a zip or Setup made from this client holds)
if ($Baseline) {
	$base = Join-Path $Client '.lunaris-update'
	New-Item -ItemType Directory -Force (Join-Path $base 'lists') | Out-Null
	foreach ($c in $lists.Keys) { Copy-Item (Join-Path $Feed "lists\$($lists[$c].sha256).json") (Join-Path $base "lists\$($lists[$c].sha256).json") -Force }
	[IO.File]::WriteAllText((Join-Path $base 'installed.json'), ('{"format":1,"envelope":' + $envelopeJson + '}'), $utf8)
	"baseline: $base"
}

# --- 8. the players' zip: this release's files and its baseline, nothing else (a client run once leaves logs, settings
#        and update state behind)
if ($Zip) {
	$zipVersion = [regex]::Match($init, 'LUNARIS_VERSION = "([^"]+)"').Groups[1].Value
	$zipFile = Join-Path (Split-Path -Parent $Client) "LunarisClient-$zipVersion-windows.zip"
	if (Test-Path $zipFile) { Remove-Item $zipFile -Force }
	$entries = @($files | ForEach-Object { [pscustomobject]@{ rel = $_.p; full = $_.full } })
	$entries += [pscustomobject]@{ rel = '.lunaris-update/installed.json'; full = (Join-Path $Client '.lunaris-update\installed.json') }
	foreach ($c in $lists.Keys) { $entries += [pscustomobject]@{ rel = ".lunaris-update/lists/$($lists[$c].sha256).json"; full = (Join-Path $Client ".lunaris-update\lists\$($lists[$c].sha256).json") } }
	# (ZipArchive and ZipArchiveMode live in System.IO.Compression, which the FileSystem one does not load: in a fresh
	# Windows PowerShell the zip step stopped with "Unable to find type", client chat 2026-10-05)
	Add-Type -AssemblyName System.IO.Compression
	Add-Type -AssemblyName System.IO.Compression.FileSystem
	$zipStream = [IO.File]::Open($zipFile, 'Create')
	$zipArchive = New-Object IO.Compression.ZipArchive($zipStream, [IO.Compression.ZipArchiveMode]::Create)
	try {
		foreach ($e in $entries) {
			[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zipArchive, $e.full, "LunarisClient/$($e.rel)", [IO.Compression.CompressionLevel]::Optimal) | Out-Null
		}
	} finally {
		$zipArchive.Dispose()
		$zipStream.Dispose()
	}
	$zipHash = (Get-FileHash $zipFile -Algorithm SHA256).Hash.ToLower()
	[IO.File]::WriteAllText("$zipFile.sha256", "$zipHash  $(Split-Path -Leaf $zipFile)`n")
	"zip: {0}  {1:N1} MB  sha256 {2} ({3} files with the baseline)" -f (Split-Path -Leaf $zipFile), ((Get-Item $zipFile).Length / 1MB), $zipHash, $entries.Count
}
