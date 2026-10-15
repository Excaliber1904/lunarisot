# What a client package takes from a 15.11 client folder (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md
# part A): the files assets\catalog-content.json names, the map files the clients read by name (minimap-*,
# satellite-*, subarea-*: the Cyclopedia's map and the minimap), the catalog itself, and assets.json with its .sha256
# from the folder's root. Nothing else in assets\ ships: since a boss install (tools\boss-sprites, deploy/BOSS-SPRITES.md)
# the folder also holds CipSoft's base appearances and staticdata, which the catalog no longer names, and the tool's own
# lunaris-* files. Used by deploy\ltc\build-ltc.ps1 (the Lunaris Client) and deploy\build-bundle.ps1 (the release copy;
# its Standard Client zip until the owner's D104, 2026-10-14). Dot-source it (no param block: a dot-sourced script's parameters become the caller's variables):
#   . "$PSScriptRoot\client-assets.ps1"
#   $pkg = Get-ClientPackageAssets -Client <client folder>
#   Copy-ClientPackageAssets -Package $pkg -AssetsTo <folder> -RootTo <folder>
#   Assert-ClientPackageAssets -Package $pkg -AssetsDir <folder> [-RootInAssets] [-Except 'minimap-*']
#   New-StandardClientStage -Client <client folder> -To <folder>   (the Standard Client's zip folder: build-bundle.ps1 until
#     D104; the tests' -Old runs of an earlier commit, package-run.ps1 and release-build-run.ps1)
# The test: deploy\ltc\feasibility\package-run.ps1 (a scratch copy of the client with the tool's test install).

# the map files the clients read by name, which the catalog does not list
$ClientMapFilePattern = '^(minimap|satellite|subarea)-[^\\/]+\.bmp\.lzma$'

# what a boss install leaves while it runs, or after a crash cut it off (tools\boss-sprites writes each file as
# <name>.s1tmp first, in assets\ and in the folder's root, and holds assets\lunaris-install.lock): its texts may be half
# written then
function Get-ClientInstallLeftovers([string]$Client) {
	$found = @()
	foreach ($dir in $Client, (Join-Path $Client 'assets')) {
		$found += @(Get-ChildItem -LiteralPath $dir -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*.s1tmp' } | ForEach-Object { $_.FullName })
	}
	$lock = Join-Path $Client 'assets\lunaris-install.lock'
	if (Test-Path -LiteralPath $lock) { $found += $lock }
	return , $found
}

# the package's files of <Client>: .Assets (names in assets\), .Root (assets.json and its .sha256), .LeftOut (what stays
# behind), and the catalog's and assets.json's hashes (Copy-ClientPackageAssets checks them again after its copy). Stops
# with a line saying why when the folder can't make a whole package.
function Get-ClientPackageAssets([string]$Client) {
	if (-not (Test-Path -LiteralPath $Client -PathType Container)) { throw "no client folder at $Client" }
	$Client = (Resolve-Path -LiteralPath $Client).Path
	$assets = Join-Path $Client 'assets'
	$left = Get-ClientInstallLeftovers $Client
	if ($left.Count) {
		throw "a boss install is running in $Client, or a crash cut one off ($($left -join ', ')): wait until it ends, or run tools\boss-sprites\boss-sprites.exe recover -client $Client, then build again"
	}
	$catalogPath = Join-Path $assets 'catalog-content.json'
	$assetsJsonPath = Join-Path $Client 'assets.json'
	$shaPath = Join-Path $Client 'assets.json.sha256'
	foreach ($f in $catalogPath, $assetsJsonPath, $shaPath) {
		if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { throw "missing $f (every 15.11 client folder has it)" }
	}
	$catalogHash = (Get-FileHash -LiteralPath $catalogPath -Algorithm SHA256).Hash
	$assetsJsonHash = (Get-FileHash -LiteralPath $assetsJsonPath -Algorithm SHA256).Hash
	# CipSoft's form: the hash in lower case and a line end
	if ([IO.File]::ReadAllText($shaPath).Trim() -cne $assetsJsonHash.ToLower()) {
		throw "$shaPath does not hold assets.json's SHA-256: the folder was changed by hand, or an install did not finish"
	}

	$names = New-Object 'System.Collections.Generic.List[string]'
	$have = @{}
	# (a variable first: Windows PowerShell's ConvertFrom-Json writes a JSON array as one object)
	$catalog = Get-Content -LiteralPath $catalogPath -Raw | ConvertFrom-Json
	foreach ($entry in $catalog) {
		$file = [string]$entry.file
		if ($file -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') {
			throw "the catalog ($catalogPath) has an entry without a plain file name: type '$($entry.type)', file '$file'"
		}
		if ($file -like 'lunaris-*' -or $file -like '*.s1tmp') {
			throw "the catalog ($catalogPath) names $file, an install tool's own file: a lunaris-* or *.s1tmp file never ships"
		}
		if ($have.ContainsKey($file)) { continue }
		if (-not (Test-Path -LiteralPath (Join-Path $assets $file) -PathType Leaf)) { throw "the catalog names $file, which is not in $assets" }
		$have[$file] = $true
		$names.Add($file)
	}
	$named = $names.Count
	$maps = 0
	foreach ($f in Get-ChildItem -LiteralPath $assets -File -Force) {
		if ($f.Name -match $ClientMapFilePattern -and -not $have.ContainsKey($f.Name)) {
			$have[$f.Name] = $true
			$names.Add($f.Name)
			$maps++
		}
	}
	if (-not $have.ContainsKey('catalog-content.json')) {
		$have['catalog-content.json'] = $true
		$names.Add('catalog-content.json')
	}

	# assets.json lists the same files: CipSoft's own list of its package (a boss install keeps the two in step)
	$listed = @{}
	$assetsJson = Get-Content -LiteralPath $assetsJsonPath -Raw | ConvertFrom-Json
	foreach ($e in $assetsJson.files) {
		$local = [string]$e.localfile
		if ($local.StartsWith('assets/')) { $listed[$local.Substring(7)] = $true }
	}
	$notShipped = @($listed.Keys | Where-Object { -not $have.ContainsKey($_) } | Sort-Object)
	$notListed = @($names | Where-Object { -not $listed.ContainsKey($_) })
	if ($notShipped.Count -or $notListed.Count) {
		$why = @()
		if ($notShipped.Count) { $why += "assets.json lists $($notShipped.Count) file(s) the package leaves out ($(($notShipped | Select-Object -First 3) -join ', '))" }
		if ($notListed.Count) { $why += "the package would ship $($notListed.Count) file(s) assets.json does not list ($(($notListed | Select-Object -First 3) -join ', '))" }
		throw "the catalog and assets.json of $Client disagree: $($why -join '; ')"
	}

	$leftOut = @(Get-ChildItem -LiteralPath $assets -Force | Where-Object { -not $have.ContainsKey($_.Name) })
	return [pscustomobject]@{
		Client = $Client
		Assets = $names.ToArray()
		Named = $named
		Maps = $maps
		Root = @('assets.json', 'assets.json.sha256')
		LeftOut = @($leftOut | ForEach-Object { $_.Name })
		LeftOutBytes = [long](($leftOut | Where-Object { -not $_.PSIsContainer } | Measure-Object Length -Sum).Sum)
		CatalogHash = $catalogHash
		AssetsJsonHash = $assetsJsonHash
	}
}

# copies the package's files: assets\ into AssetsTo, assets.json and its .sha256 into RootTo. An install that ran
# meanwhile would leave a mix of two asset sets, so the source is checked again after the copy.
function Copy-ClientPackageAssets($Package, [string]$AssetsTo, [string]$RootTo) {
	# (full paths: .NET resolves a relative one against the process's folder, not PowerShell's)
	$AssetsTo = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($AssetsTo)
	$RootTo = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($RootTo)
	New-Item -ItemType Directory -Force $AssetsTo, $RootTo | Out-Null
	$assets = Join-Path $Package.Client 'assets'
	foreach ($name in $Package.Assets) { [IO.File]::Copy((Join-Path $assets $name), (Join-Path $AssetsTo $name), $true) }
	foreach ($name in $Package.Root) { [IO.File]::Copy((Join-Path $Package.Client $name), (Join-Path $RootTo $name), $true) }
	$left = Get-ClientInstallLeftovers $Package.Client
	$catalogNow = (Get-FileHash -LiteralPath (Join-Path $assets 'catalog-content.json') -Algorithm SHA256).Hash
	$assetsNow = (Get-FileHash -LiteralPath (Join-Path $Package.Client 'assets.json') -Algorithm SHA256).Hash
	if ($left.Count -or $catalogNow -ne $Package.CatalogHash -or $assetsNow -ne $Package.AssetsJsonHash) {
		throw "the assets of $($Package.Client) changed during the build (a boss install?): build again once it has ended"
	}
}

# the package's assets folder holds exactly the package's files: every one, nothing else, and no lunaris-* or *.s1tmp
# file. -RootInAssets: assets.json and its .sha256 are in the same folder (the Lunaris Client's data\things\1511);
# -Except: names another step replaced (the Lunaris Client's own minimap-* files)
function Assert-ClientPackageAssets($Package, [string]$AssetsDir, [switch]$RootInAssets, [string]$Except = '') {
	$AssetsDir = (Resolve-Path -LiteralPath $AssetsDir).Path
	$want = @{}
	foreach ($name in $Package.Assets) { if (-not $Except -or $name -notlike $Except) { $want[$name] = $true } }
	if ($RootInAssets) { foreach ($name in $Package.Root) { $want[$name] = $true } }
	$extra = @()
	$seen = @{}
	foreach ($f in Get-ChildItem -LiteralPath $AssetsDir -Recurse -Force | Where-Object { -not $_.PSIsContainer }) {
		$rel = $f.FullName.Substring($AssetsDir.Length).TrimStart('\')
		if ($f.Name -like 'lunaris-*' -or $f.Name -like '*.s1tmp') { throw "the package would ship $rel ($AssetsDir): a lunaris-* or *.s1tmp file never ships" }
		if ($Except -and $rel -like $Except) { continue }
		if ($want.ContainsKey($rel)) { $seen[$rel] = $true } else { $extra += $rel }
	}
	$missing = @($want.Keys | Where-Object { -not $seen.ContainsKey($_) } | Sort-Object)
	if ($extra.Count) { throw "the package's $AssetsDir holds $($extra.Count) file(s) the catalog does not name ($(($extra | Select-Object -First 5) -join ', '))" }
	if ($missing.Count) { throw "the package's $AssetsDir lacks $($missing.Count) file(s) of the catalog ($(($missing | Select-Object -First 5) -join ', '))" }
}

# the Standard Client's zip folder (deploy\build-bundle.ps1 then set its addresses and its game key, until D104): the
# client folder without this PC's personal files, and with only the package's assets. Never ship this PC's own client
# data: conf\clientoptions.json holds the login e-mail, hotkeys and settings; characterdata, minimap, screenshots,
# crashdump and log are personal; cache held CipSoft's news (Compendium), OTServBR's example events and old online
# numbers, read-only, so the client never replaced them with ours. A fresh client creates all of them itself. Returns the
# package.
function New-StandardClientStage([string]$Client, [string]$To) {
	$package = Get-ClientPackageAssets -Client $Client
	$Client = $package.Client
	$To = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($To)
	$personal = 'cache', 'characterdata', 'crashdump', 'log', 'minimap', 'screenshots' | ForEach-Object { "$Client\$_" }
	# (assets\ and assets.json come from the package below; robocopy's exit codes 1-7 mean success)
	robocopy $Client $To /E /NFL /NDL /NJH /NJS /NP /XF Qt6WebEngineCore.rar .gitattributes .gitignore clientoptions.json assets.json assets.json.sha256 /XD @personal "$Client\assets" | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
	Copy-ClientPackageAssets -Package $package -AssetsTo "$To\assets" -RootTo $To
	foreach ($d in 'cache', 'log') { New-Item -ItemType Directory -Force "$To\$d" | Out-Null }
	$leak = Get-ChildItem -Recurse -File -Force $To | Where-Object { $_.Name -eq 'clientoptions.json' -or $_.FullName -match '\\(characterdata|minimap|screenshots|crashdump)\\' }
	if ($leak) { throw "personal client data in the zip: $($leak[0].FullName)" }
	$tool = Get-ChildItem -Recurse -File -Force $To | Where-Object { $_.Name -like 'lunaris-*' -or $_.Name -like '*.s1tmp' }
	if ($tool) { throw "the zip would ship $($tool[0].FullName): a lunaris-* or *.s1tmp file never ships" }
	Assert-ClientPackageAssets -Package $package -AssetsDir "$To\assets"
	return $package
}
