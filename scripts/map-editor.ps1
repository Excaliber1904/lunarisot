# Starts Canary's Map Editor v4.0 set up for our files (Q0 quest foundation chat, 2026-10-05; owner D-QC3, D-QC4).
# The editor lives in tools\rme-4.0\ (git-ignored: freeware EULA, local use only, never redistributed; where it came
# from: tools\rme-4.0\SOURCES.txt). Its settings are rme.cfg beside its exe (used because the editor is started from
# its own folder); this script sets the keys below there and leaves the rest (the editor rewrites the file on exit):
#   client assets      client\ (package.json + assets\, 15.11.c9d1cf)
#   monsters, NPCs     server\data-otservbr-global\monster and \npc (Canary Lua files, only read)
#   screenshots        logs\rme-screens\ (also minimap exports)
#   update check       off (no implicit downloads)
# Item names in the editor come from its own data\items\items.xml (ours lacks the fluid names 1-20 it uses); item ids
# come from our client, so they match the server. Check a name against server\data\items\items.xml when in doubt.
#   powershell -ExecutionPolicy Bypass -File scripts\map-editor.ps1                    the editor (welcome screen)
#   powershell -ExecutionPolicy Bypass -File scripts\map-editor.ps1 -Map <file.otbm>   a map, e.g. world\custom\lunaris-*.otbm
#   powershell -ExecutionPolicy Bypass -File scripts\map-editor.ps1 -MainMap           the main map, READ ONLY: a copy in
#        logs\rme-main-map\ (refreshed when the real one changes, files marked read-only), so a save can never touch the
#        real one (D-QC3: the main map is never edited; new areas are separate files in world\custom\). It takes ~6 GB of memory.
#   -At 32369,32241,7   with -Map or -MainMap: the view opens centred there (default: the middle of the map, often empty)
#   -SetupOnly   write the settings only
param([string]$Map, [switch]$MainMap, [string]$At, [switch]$SetupOnly)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$dir = "$R\tools\rme-4.0\canary-map-editor-v4.0-windows"
$exe = "$dir\canary-map-editor-x64.exe"
if (-not (Test-Path $exe)) {
	throw ("The map editor is not installed ($exe). It is Canary's Map Editor v4.0: " +
		'https://github.com/opentibiabr/remeres-map-editor/releases/download/v4.0/canary-map-editor-v4.0-windows.zip ' +
		'(130,211,626 bytes, sha256 3B237C1ABE32B5FF2286E29FB1DB97AF3FD1B18DF44EC99D49AD6854D825245B), unpacked into ' +
		'tools\rme-4.0\. Ask the owner before downloading it.')
}
$fwd = { param($p) $p -replace '\\', '/' }

# rme.cfg (wxFileConfig): keys before the first [section] are the root ones; values are written as they are (forward
# slashes, so nothing needs escaping)
function Set-EditorSettings([string]$path, [object[]]$set) {
	$sections = [ordered]@{ '' = [ordered]@{} }
	$cur = ''
	if (Test-Path $path) {
		foreach ($line in [IO.File]::ReadAllLines($path)) {
			if ($line -match '^\s*\[(.*)\]\s*$') { $cur = $Matches[1]; if (-not $sections.Contains($cur)) { $sections[$cur] = [ordered]@{} } }
			elseif ($line -match '^([^=]+?)=(.*)$') { $sections[$cur][$Matches[1].Trim()] = $Matches[2] }
		}
	}
	$changed = $false
	foreach ($s in $set) {
		if (-not $sections.Contains($s[0])) { $sections[$s[0]] = [ordered]@{} }
		if ($sections[$s[0]][$s[1]] -cne $s[2]) { $sections[$s[0]][$s[1]] = $s[2]; $changed = $true }
	}
	if (-not $changed) { return }
	$out = New-Object System.Text.StringBuilder
	foreach ($name in $sections.Keys) {
		if ($name -ne '') { [void]$out.Append("[$name]`r`n") }
		foreach ($k in $sections[$name].Keys) { [void]$out.Append("$k=$($sections[$name][$k])`r`n") }
	}
	[IO.File]::WriteAllText($path, $out.ToString(), (New-Object System.Text.UTF8Encoding $false))
}

$clientDir = "$R\client"
$version = [regex]::Match([IO.File]::ReadAllText("$clientDir\package.json"), '"version"\s*:\s*"([^"]+)"').Groups[1].Value
if (-not $version -or -not (Test-Path "$clientDir\assets\catalog-content.json")) { throw "client\ has no package.json version or assets\catalog-content.json" }
$screens = "$R\logs\rme-screens"
New-Item -ItemType Directory -Force $screens | Out-Null
$datapack = "$R\server\data-otservbr-global"
Set-EditorSettings "$dir\rme.cfg" @(
	, @('', 'USE_UPDATER', '0')
	, @('', 'GOTO_WEBSITE_ON_BOOT', '0')
	, @('Version', 'ASSETS_DATA_DIRS', ('[{"id":"' + $version + '","path":"' + (& $fwd $clientDir) + '"}]'))
	, @('Creatures', 'MONSTERS_LUA_DIRECTORY', (& $fwd "$datapack\monster"))
	, @('Creatures', 'NPCS_LUA_DIRECTORY', (& $fwd "$datapack\npc"))
	, @('Graphics', 'SCREENSHOT_DIRECTORY', ((& $fwd $screens) + '/'))
	, @('Graphics', 'SCREENSHOT_FORMAT', 'png')
	, @('Graphics', 'MINIMAP_EXPORT_DIR', ((& $fwd $screens) + '/'))
)
Write-Host "Map editor settings: client $version, creatures from server\data-otservbr-global, screenshots in logs\rme-screens"
if ($SetupOnly) { return }

if ($MainMap) {
	# the main map and the files its header names (spawns, houses, NPCs, zones), copied and marked read-only
	$copy = "$R\logs\rme-main-map"
	New-Item -ItemType Directory -Force $copy | Out-Null
	foreach ($f in @(Get-Item "$datapack\world\otservbr.otbm") + @(Get-ChildItem "$datapack\world" -Filter 'otservbr-*.xml')) {
		$to = Join-Path $copy $f.Name
		$old = Get-Item $to -ErrorAction SilentlyContinue
		if ($old -and $old.Length -eq $f.Length -and $old.LastWriteTimeUtc -eq $f.LastWriteTimeUtc) { continue }
		if ($old) { $old.IsReadOnly = $false }
		Copy-Item $f.FullName $to -Force
		(Get-Item $to).IsReadOnly = $true
	}
	$Map = "$copy\otservbr.otbm"
	$free = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB
	if ($free -lt 8) { Write-Host ("Only {0:N1} GB of memory free: the main map takes about 6 GB in the editor" -f $free) -ForegroundColor Yellow }
	Write-Host "Opening a read-only copy of the main map: $Map (never save it; new areas go in world\custom\)"
}
$start = @{ FilePath = $exe; WorkingDirectory = $dir; PassThru = $true } # from its own folder, so rme.cfg is used (not the registry)
if ($Map) {
	$Map = (Resolve-Path $Map).Path
	if ((Split-Path $Map -Leaf) -ieq 'otservbr.otbm' -and $Map -notlike "$R\logs\rme-main-map\*") { throw 'Use -MainMap: the real main map is never opened in the editor (D-QC3)' }
	$start.ArgumentList = '"' + $Map + '"' # the editor takes exactly one argument, the map
	if ($At) {
		# the editor centres a map on its "recently edited" position when the file matches
		if ($At -notmatch '^\s*(\d+)\D+(\d+)\D+(\d+)\s*$') { throw "-At needs x,y,z (e.g. 32369,32241,7), not '$At'" }
		Set-EditorSettings "$dir\rme.cfg" @(
			, @('', 'RECENT_EDITED_MAP_PATH', (& $fwd $Map))
			, @('', 'RECENT_EDITED_MAP_POSITION', (@($Matches[1], $Matches[2], $Matches[3]) -join ':'))
		)
	}
} elseif ($At) { throw '-At needs -Map or -MainMap' }
$p = Start-Process @start
Write-Host "Map editor started (process $($p.Id))"
