# Builds our own Lunaris Client exe (owner D73, 2026-10-04: "Approved, built after the updater ships"; brief "C++, engine
# and server", D65): OTClient 4.1's own source (otclient\4.1\source, pinned at tag 4.1 = dd5641492a71, never edited
# here) with our C++ fixes, deploy\ltc\cxx\*.diff, applied in number order (c1, c2 ... c10) to a copy; built as the release was (CI run
# 31901416394: vc18\otclient.sln, Visual Studio 2026 v145, triplet x64-windows-static-release, static CRT).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\build-otc.ps1 [-NoFixes] [-StageOnly] [-Configuration OpenGL|DirectX]
# Output: <Out>\bin\otclient_<gl|dx>_x64.exe, its PDB and its SHA-256 (+ build.log). Every released PDB is kept.
# Tools (deploy/CLIENT-LAUNCH-RESEARCH.md 8.3): Visual Studio 2026 Build Tools in C:\VS2026BuildTools (its VsDevCmd.bat
# sets up this process only); our own vcpkg at Canary's baseline in tools\vcpkg; every vcpkg download, binary and
# registry cache in tools\vcpkg-cache (vcpkg fetches the libraries' sources and Perl, NASM, jom and Python itself,
# each checked against the SHA-512 its port pins). Nothing is set for the user or the machine.
# The stage is C:\ltcb (a short path: ANGLE's build tree is deep and Windows paths stop at 260 letters).
#   -NoFixes      the release's source as it is (step one: proven equal to the release exe before any fix): no fixes,
#                 no icon or version, OpenAL Soft static as in the release
#   -StageOnly    copy and apply the diffs only
#   -Version      the exe's version (Properties > Details): a.b.c.d, default the build's date (2026.10.4.0)
# With the fixes the output also holds OpenAL32.dll (OpenAL Soft, LGPL, as a DLL: our vcpkg triplet overlay
# deploy\ltc\vcpkg-triplets; D74, D-16) and THIRD-PARTY-NOTICES.txt (every library's licence, from vcpkg's copyright
# files, plus cacert.pem's); build-ltc.ps1 -Exe ships both beside the exe.
param(
	[string]$Out = 'C:\ltcb',
	[ValidateSet('OpenGL', 'DirectX')]
	[string]$Configuration = 'OpenGL',
	[switch]$NoFixes,
	[switch]$StageOnly,
	[string]$Version = ''
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$source = "$R\otclient\4.1\source"
$pin = 'dd5641492a71e966b96b8a91398b44bb3df67d88'
$git = "$R\tools\git\cmd\git.exe"
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
$stage = "$Out\src"

# 0. the source is the pinned release, untouched
$head = (& $git -C $source rev-parse HEAD).Trim()
if ($head -ne $pin) { throw "otclient\4.1\source is at $head, not the 4.1 tag $pin" }
if (& $git -C $source status --porcelain) { throw 'otclient\4.1\source has local changes: our fixes go in deploy\ltc\cxx, never there' }

# 1. the release's source and build files (robocopy /MIR puts back any file a diff changed last time)
New-Item -ItemType Directory -Force $stage | Out-Null
foreach ($dir in 'src', 'cmake', 'vc18', 'overlay-ports') {
	# (the build's own folders in vc18 stay: vcpkg's trees and MSBuild's objects, so a fix rebuilds only what it touches)
	& robocopy "$source\$dir" "$stage\$dir" /MIR /XD .vcpkg-buildtrees .vcpkg-packages x64 /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "copying $dir failed (robocopy $LASTEXITCODE)" }
}
foreach ($file in 'CMakeLists.txt', 'CMakePresets.json', 'vcpkg.json', 'vcpkg-configuration.json') {
	Copy-Item "$source\$file" "$stage\$file" -Force
}

# 2. our fixes, in number order: each must apply, and once in, undo cleanly
$applied = @()
if (-not $NoFixes) {
	$env:GIT_CEILING_DIRECTORIES = $Out # the stage is not a git repository: never look for one above it
	Push-Location $stage
	try {
		# (in number order, c1, c2 ... c10: PowerShell's name order ignores the hyphen and put c10 and c11 before c1, while
		# make-cxx-fix.ps1 makes each new fix on top of the ones it numbers after; client chat 2, 2026-10-07)
		foreach ($diff in Get-ChildItem "$PSScriptRoot\cxx" -Filter *.diff -ErrorAction SilentlyContinue | Sort-Object { if ($_.BaseName -match '^c(\d+)-') { [int]$Matches[1] } else { [int]::MaxValue } }, Name) {
			& $git -c core.autocrlf=false apply --check --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "fix $($diff.Name) no longer applies" }
			& $git -c core.autocrlf=false apply --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "fix $($diff.Name) failed" }
			& $git -c core.autocrlf=false apply --reverse --check --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "fix $($diff.Name) did not go in" }
			$applied += $diff.BaseName
		}
	} finally {
		Pop-Location
		Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue
	}
}
"fixes applied: $($applied.Count)$(if ($applied) { ' (' + ($applied -join ', ') + ')' })"
# 2b. what c5-exe-resources.diff's otcicon.rc reads: our moon icon and the version
if ($applied -contains 'c5-exe-resources') {
	if (-not (Test-Path "$PSScriptRoot\installer\lunarisot.ico")) { & "$PSScriptRoot\installer\make-icon.ps1" | Out-Null }
	Copy-Item "$PSScriptRoot\installer\lunarisot.ico" "$stage\src\lunarisot.ico" -Force
	if (-not $Version) { $Version = (Get-Date -Format 'yyyy.M.d') + '.0' }
	if ($Version -notmatch '^(\d{1,5})\.(\d{1,5})\.(\d{1,5})\.(\d{1,5})$') { throw '-Version: a.b.c.d (numbers up to 65535)' }
	$parts = @($Matches[1], $Matches[2], $Matches[3], $Matches[4])
	[IO.File]::WriteAllText("$stage\src\lunaris_version.h", "// written by deploy/ltc/build-otc.ps1`n#define LUNARIS_FILEVERSION $($parts -join ',')`n#define LUNARIS_VERSION_TEXT `"$Version`"`n", (New-Object Text.UTF8Encoding $false))
	"version: $Version"
}
# 2c. every staged source file that differs from the last good build's gets a fresh date. robocopy puts an original back
#     with its old date, and MSBuild's kept objects look newer, so a fix taken out (or made smaller) stayed compiled in
#     (security review, 2026-10-04). The last good build's hashes: src-hashes.txt beside the stage (written in step 5).
$hashFile = "$Out\src-hashes.txt"
$lastHashes = @{}
if (Test-Path $hashFile) {
	foreach ($line in [IO.File]::ReadAllLines($hashFile)) { $tab = $line.IndexOf("`t"); if ($tab -gt 0) { $lastHashes[$line.Substring(0, $tab)] = $line.Substring($tab + 1) } }
}
$hasher = [Security.Cryptography.SHA256]::Create()
$stamp = Get-Date
$srcHashes = New-Object Collections.Generic.List[string]
$changed = 0
foreach ($f in Get-ChildItem "$stage\src" -Recurse -File) {
	$rel = $f.FullName.Substring($stage.Length + 1)
	$stream = [IO.File]::OpenRead($f.FullName)
	try { $h = [BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-', '') } finally { $stream.Dispose() }
	if ($lastHashes[$rel] -ne $h) { $f.LastWriteTime = $stamp; $changed++ }
	$srcHashes.Add("$rel`t$h")
}
"sources changed since the last good build: $changed$(if (-not $lastHashes.Count) { ' (no record yet: all of them)' })"
if ($StageOnly) {
	"stage in $stage"
	return
}

# 3. the compiler's environment (VsDevCmd for x64, captured once into this process), then our own vcpkg and caches
$vsdev = 'C:\VS2026BuildTools\Common7\Tools\VsDevCmd.bat'
if (-not (Test-Path $vsdev)) { throw "missing $vsdev (Visual Studio 2026 Build Tools: deploy\ltc\install-build-tools.ps1)" }
$envDump = & $env:ComSpec /c "`"$vsdev`" -arch=x64 -host_arch=x64 -no_logo >nul && set"
foreach ($line in $envDump) {
	if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
}
if (-not (Get-Command msbuild.exe -ErrorAction SilentlyContinue)) { throw 'msbuild.exe is not on PATH after VsDevCmd.bat' }
$cache = "$R\tools\vcpkg-cache"
foreach ($d in 'downloads', 'archives', 'registries') { New-Item -ItemType Directory -Force "$cache\$d" | Out-Null }
$env:VCPKG_ROOT = "$R\tools\vcpkg"
$env:VCPKG_DOWNLOADS = "$cache\downloads"
$env:VCPKG_DEFAULT_BINARY_CACHE = "$cache\archives"
$env:X_VCPKG_REGISTRIES_CACHE = "$cache\registries"
$env:VCPKG_DISABLE_METRICS = '1'
$env:VCPKG_VISUAL_STUDIO_PATH = 'C:\VS2026BuildTools'
# OpenAL Soft as a DLL (not for -NoFixes: that build stays the release's). MSBuild runs vcpkg only when vcpkg.json
# changed (its stamp file), so a change of triplet removes the stamp: vcpkg then builds what the triplet changes
$overlay = if ($NoFixes) { '' } else { "$PSScriptRoot\vcpkg-triplets" }
# (both ways vcpkg takes it: its environment variable, and MSBuild's VcpkgAdditionalInstallOptions below)
if ($overlay) { $env:VCPKG_OVERLAY_TRIPLETS = $overlay } else { Remove-Item Env:\VCPKG_OVERLAY_TRIPLETS -ErrorAction SilentlyContinue }
$tripletKey = if ($overlay) { (Get-FileHash "$overlay\x64-windows-static-release.cmake" -Algorithm SHA256).Hash } else { 'vcpkg' }
$tripletNote = "$stage\vcpkg_installed\lunaris-triplet.txt"
if ((Test-Path "$stage\vcpkg_installed") -and -not ((Test-Path $tripletNote) -and (Get-Content $tripletNote -Raw).Trim() -eq $tripletKey)) {
	Get-ChildItem "$stage\vcpkg_installed" -Recurse -Depth 1 -Force -Filter '.msbuildstamp-*' | Remove-Item -Force
	"triplet changed: vcpkg runs again"
}
if (-not (Test-Path "$env:VCPKG_ROOT\vcpkg.exe")) { throw "missing $env:VCPKG_ROOT\vcpkg.exe" }

# 4. the build (the first time vcpkg builds every library, a long step: about 30-60 minutes)
$log = "$Out\build.log"
"--- build $(Get-Date -Format s), $Configuration, fixes: $($applied -join ', ')" | Out-File $log -Append -Encoding utf8
# (cmd does the redirection: Windows PowerShell turns a native program's error lines into errors)
$overlayOption = if ($overlay) { " `"/p:VcpkgAdditionalInstallOptions=--overlay-triplets=$overlay`"" } else { '' }
& $env:ComSpec /c "msbuild `"$stage\vc18\otclient.sln`" /m /nologo /v:minimal /p:Configuration=$Configuration /p:Platform=x64 `"/p:VcpkgRoot=$env:VCPKG_ROOT`"$overlayOption >> `"$log`" 2>&1"
if ($LASTEXITCODE -ne 0) { throw "build failed (see $log)" }
$name = if ($Configuration -eq 'DirectX') { 'otclient_dx_x64' } else { 'otclient_gl_x64' }
$exe = "$stage\$name.exe"
if (-not (Test-Path $exe)) { throw "no exe at $exe" }

# 5. the exe, its PDB and SHA-256 beside the stage
$bin = "$Out\bin"
New-Item -ItemType Directory -Force $bin | Out-Null
Copy-Item $exe "$bin\$name.exe" -Force
if (Test-Path "$stage\$name.pdb") { Copy-Item "$stage\$name.pdb" "$bin\$name.pdb" -Force }
# 5a. no Windows account name of this PC in the files players get: the libraries vcpkg builds under the user folder
#     (OpenSSL's built-in folders and the source names in its error texts, OpenAL's debug path) put "\Users\<name>\"
#     into the exe and the DLL, so every player's copy named the owner's account (2026-10-04). Each letter of the name
#     becomes "x", in place (nothing in the file moves; the PDB still matches: it is found by its GUID)
function Hide-AccountName([string]$path) {
	$account = Split-Path -Leaf $env:USERPROFILE
	if ($account.Length -lt 2) { return 0 }
	$bytes = [IO.File]::ReadAllBytes($path)
	$latin1 = [Text.Encoding]::GetEncoding(28591)
	$text = $latin1.GetString($bytes) # one character per byte: a match's index is its byte offset
	$hidden = 0
	foreach ($wide in $false, $true) {
		$escaped = [regex]::Escape($account)
		$pattern = if ($wide) { '[\\/]\x00Users[\\/]\x00(' + (($account.ToCharArray() | ForEach-Object { [regex]::Escape([string]$_) + '\x00' }) -join '') + ')[\\/]\x00' } else { "[\\/]Users[\\/]($escaped)[\\/]" }
		if ($wide) { $pattern = $pattern.Replace('Users', 'U\x00s\x00e\x00r\x00s\x00') }
		foreach ($m in [regex]::Matches($text, $pattern, 'IgnoreCase')) {
			$g = $m.Groups[1]
			for ($i = 0; $i -lt $g.Length; $i += $(if ($wide) { 2 } else { 1 })) { $bytes[$g.Index + $i] = 0x78 }
			$hidden++
		}
	}
	if ($hidden) { [IO.File]::WriteAllBytes($path, $bytes) }
	return $hidden
}
"account name hidden: $(Hide-AccountName "$bin\$name.exe") place(s) in $name.exe"
$sha = (Get-FileHash "$bin\$name.exe" -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText("$bin\$name.sha256", "$sha  $name.exe`n", (New-Object Text.UTF8Encoding $false))
[IO.File]::WriteAllText("$bin\$name.fixes.txt", (($applied -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
# (what this good build compiled: the next one gives every file that differs a fresh date, step 2c)
[IO.File]::WriteAllLines($hashFile, $srcHashes, (New-Object Text.UTF8Encoding $false))

# 5b. every build's exe and PDB kept by the PDB's identity (its GUID and age), for crash reports: a report names the
#     identity of the exe that crashed (c6-crash-reports.diff) and deploy\ltc\reports.ps1 turns its frames into function
#     names with this copy. %USERPROFILE%\LunarisOT-symbols (not in git: about 200 MB a build; back it up with the keys)
function Get-PdbId([string]$path) {
	$bytes = [IO.File]::ReadAllBytes($path)
	$pe = [BitConverter]::ToInt32($bytes, 0x3C)
	$sections = [BitConverter]::ToUInt16($bytes, $pe + 6)
	$optional = $pe + 24
	$optionalSize = [BitConverter]::ToUInt16($bytes, $pe + 20)
	$debugRva = [BitConverter]::ToUInt32($bytes, $optional + 112 + 6 * 8) # PE32+: the debug directory is data directory 6
	$debugSize = [BitConverter]::ToUInt32($bytes, $optional + 112 + 6 * 8 + 4)
	$debugOffset = $null
	for ($s = 0; $s -lt $sections; $s++) {
		$h = $optional + $optionalSize + 40 * $s
		$va = [BitConverter]::ToUInt32($bytes, $h + 12); $rawSize = [BitConverter]::ToUInt32($bytes, $h + 16); $raw = [BitConverter]::ToUInt32($bytes, $h + 20)
		if ($debugRva -ge $va -and $debugRva -lt $va + $rawSize) { $debugOffset = $raw + ($debugRva - $va) }
	}
	if ($null -eq $debugOffset) { return $null }
	for ($e = 0; $e -lt $debugSize / 28; $e++) {
		$d = $debugOffset + 28 * $e
		if ([BitConverter]::ToUInt32($bytes, $d + 12) -ne 2) { continue } # IMAGE_DEBUG_TYPE_CODEVIEW
		$cv = [BitConverter]::ToUInt32($bytes, $d + 24) # PointerToRawData
		if ([Text.Encoding]::ASCII.GetString($bytes, $cv, 4) -ne 'RSDS') { continue }
		$guid = New-Object Guid (, [byte[]]$bytes[($cv + 4)..($cv + 19)])
		$age = [BitConverter]::ToUInt32($bytes, $cv + 20)
		return ($guid.ToString('N').ToUpperInvariant() + ('{0:X}' -f $age))
	}
	return $null
}
$pdbId = Get-PdbId "$bin\$name.exe"
if ($pdbId -and (Test-Path "$bin\$name.pdb")) {
	$keep = Join-Path $env:USERPROFILE "LunarisOT-symbols\$pdbId"
	New-Item -ItemType Directory -Force $keep | Out-Null
	Copy-Item "$bin\$name.exe", "$bin\$name.pdb" $keep -Force
	[IO.File]::AppendAllText((Join-Path $env:USERPROFILE 'LunarisOT-symbols\builds.tsv'), "$(Get-Date -Format s)`t$pdbId`t$sha`t$($applied -join ',')`n")
	"symbols kept: $keep"
}

# 6. OpenAL32.dll and THIRD-PARTY-NOTICES.txt (not for -NoFixes)
foreach ($old in "$bin\OpenAL32.dll", "$bin\THIRD-PARTY-NOTICES.txt") { if (Test-Path $old) { Remove-Item $old -Force } }
if (-not $NoFixes) {
	if (-not (Test-Path "$stage\OpenAL32.dll")) { throw "no OpenAL32.dll beside the exe (the triplet overlay builds OpenAL Soft as a DLL)" }
	Copy-Item "$stage\OpenAL32.dll" "$bin\OpenAL32.dll" -Force
	"account name hidden: $(Hide-AccountName "$bin\OpenAL32.dll") place(s) in OpenAL32.dll"
	$installed = @(Get-ChildItem "$stage\vcpkg_installed" -Recurse -Directory -Filter 'x64-windows-static-release' -ErrorAction SilentlyContinue | Where-Object { Test-Path "$($_.FullName)\share" })[0].FullName
	$info = Join-Path (Split-Path $installed) 'vcpkg\info'
	$versions = @{}
	foreach ($f in Get-ChildItem $info -Filter '*_x64-windows-static-release.list') {
		if ($f.Name -match '^(.+?)_(.+)_x64-windows-static-release\.list$') { $versions[$Matches[1]] = $Matches[2] }
	}
	$ports = @(Get-ChildItem "$installed\share" -Directory | Where-Object { Test-Path "$($_.FullName)\copyright" } | Sort-Object Name)
	$openal = $versions['openal-soft']
	$text = New-Object Text.StringBuilder
	[void]$text.Append("Lunaris Client: third-party notices`n`n")
	[void]$text.Append("The Lunaris Client is LunarisOT's own build of OTClient (MIT licence: see LICENSES.txt). It contains the`nlibraries below, each under its own licence; their full texts follow.`n`n")
	[void]$text.Append("OpenAL Soft $openal (sound) is licensed under the GNU Library General Public License, version 2 or later. It is`nthe separate file OpenAL32.dll beside LunarisClient.exe, built from OpenAL Soft's source as vcpkg packages it`n(https://github.com/kcat/openal-soft, https://github.com/microsoft/vcpkg port openal-soft). You may replace it with`nyour own build of OpenAL Soft.`n`n")
	[void]$text.Append("cacert.pem holds Mozilla's root certificates as the curl project publishes them`n(https://curl.se/docs/caextract.html), under the Mozilla Public License 2.0 (https://mozilla.org/MPL/2.0/).`n`n")
	[void]$text.Append("Libraries (name and version):`n")
	foreach ($p in $ports) { [void]$text.Append("  $($p.Name) $($versions[$p.Name])`n") }
	foreach ($p in $ports) {
		[void]$text.Append("`n`n==== $($p.Name) $($versions[$p.Name]) ====`n`n")
		[void]$text.Append(([IO.File]::ReadAllText("$($p.FullName)\copyright") -replace "`r`n", "`n").TrimEnd() + "`n")
	}
	[IO.File]::WriteAllText("$bin\THIRD-PARTY-NOTICES.txt", $text.ToString(), (New-Object Text.UTF8Encoding $false))
	"notices: $($ports.Count) libraries, OpenAL Soft $openal as OpenAL32.dll"
}
# (vcpkg's tree now matches the triplet: the next build runs vcpkg only if the triplet or vcpkg.json changes)
New-Item -ItemType Directory -Force "$stage\vcpkg_installed" | Out-Null
[IO.File]::WriteAllText($tripletNote, $tripletKey)
"built {0} ({1:N1} MB, sha256 {2})" -f "$bin\$name.exe", ((Get-Item "$bin\$name.exe").Length / 1MB), $sha
