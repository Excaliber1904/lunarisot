# The release check's stamp (the release build chat, 2026-10-08; the owner's D101; the adversarial review's H2: a players'
# client could be built, signed and packed with no release check). deploy\ltc\build-ltc.ps1 writes it beside a client
# folder once tools\boss-sprites release-check has passed on the folder's game files (data\things\1511), and
# deploy\ltc\release-update.ps1 -Channel stable and deploy\ltc\installer\make-installer.ps1 (a release Setup) refuse a
# client without one that still matches its game files: the players' feed and Setup carry only game files the release
# list let through. Dot-sourced by the three scripts.
#   <client folder>.release-check.json   {format, list, listSha256, server, serverSha256, files: {"<path>": "<sha256>"}}
#   (the paths are under data/things/1511, with "/")

function Get-ReleaseStampPath([string]$Client) {
	return ($Client.TrimEnd('\', '/') + '.release-check.json')
}

function Get-ReleaseGameFiles([string]$Client) {
	$dir = Join-Path $Client 'data\things\1511'
	if (-not (Test-Path $dir)) { throw "no game files in $Client (data\things\1511)" }
	$dir = (Resolve-Path $dir).Path
	$sha = [Security.Cryptography.SHA256]::Create()
	$map = [ordered]@{}
	foreach ($f in Get-ChildItem $dir -Recurse -File -Force | Sort-Object FullName) {
		$rel = $f.FullName.Substring($dir.Length + 1).Replace('\', '/')
		$stream = [IO.File]::OpenRead($f.FullName)
		try { $map[$rel] = ($sha.ComputeHash($stream) | ForEach-Object { $_.ToString('x2') }) -join '' } finally { $stream.Dispose() }
	}
	if ($map.Count -eq 0) { throw "no game files in $Client (data\things\1511 is empty)" }
	return $map
}

function Write-ReleaseStamp([string]$Client, [string]$List, [string]$Server) {
	$stamp = [ordered]@{
		format       = 1
		list         = $List
		listSha256   = (Get-FileHash $List -Algorithm SHA256).Hash.ToLower()
		server       = $Server
		serverSha256 = (Get-FileHash $Server -Algorithm SHA256).Hash.ToLower()
		files        = Get-ReleaseGameFiles $Client
	}
	$file = Get-ReleaseStampPath $Client
	[IO.File]::WriteAllText($file, ($stamp | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding $false))
	return $file
}

# the stamp, when it matches the client's game files file for file (none new, none changed, none gone); else it stops
function Assert-ReleaseStamp([string]$Client) {
	$file = Get-ReleaseStampPath $Client
	if (-not (Test-Path $file)) {
		throw "no release check beside $Client ($file): a players' client is built by deploy\build-bundle.ps1 (build-ltc.ps1 -ReleaseList), whose check lets no held content into its game files"
	}
	$stamp = [IO.File]::ReadAllText($file) | ConvertFrom-Json
	if ($stamp.format -ne 1 -or -not $stamp.files) { throw "$file is not a release check's stamp" }
	$was = @{}
	foreach ($p in $stamp.files.PSObject.Properties) { $was[$p.Name] = [string]$p.Value }
	$now = Get-ReleaseGameFiles $Client
	$changed = New-Object System.Collections.Generic.List[string]
	foreach ($k in $now.Keys) {
		if (-not $was.ContainsKey($k)) { $changed.Add("$k (new)") } elseif ($was[$k] -ne $now[$k]) { $changed.Add("$k (changed)") }
	}
	foreach ($k in $was.Keys) { if (-not $now.Contains($k)) { $changed.Add("$k (gone)") } }
	if ($changed.Count) {
		throw "the game files in $Client changed since the release check ($($changed.Count)): $(($changed | Select-Object -First 5) -join ', '): build it again (deploy\build-bundle.ps1)"
	}
	return $stamp
}
