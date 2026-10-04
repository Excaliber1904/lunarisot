# Builds our Canary game server for Windows (D54, D55): Canary v3.6.1's own source (server\src as released, never
# edited here) with our wheel fixes, deploy\canary\fixes\*.diff, applied in name order to a copy. Plan:
# deploy/WHEEL-ENGINE-PLAN.md. "No engine C++" still holds for anything that is not the wheel.
#   powershell -ExecutionPolicy Bypass -File deploy\canary\build-canary.ps1 [-NoFixes] [-StageOnly [-Until <fix>]] [-Install]
# Output: deploy\out\canary-build\canary\build\windows-release\bin\canary.exe (+ build.log beside the stage).
# Tools (deploy/WHEEL-ENGINE-PLAN.md section 3): the owner's Visual Studio Build Tools 2022 at C:\CrystalBuildTools,
# used and never changed (its VsDevCmd.bat sets up this process only); our own vcpkg at Canary's baseline in
# tools\vcpkg; every vcpkg download, binary and registry cache in tools\vcpkg-cache. Nothing is written outside our
# repository, and the exe is built into the build folder (TOGGLE_BIN_FOLDER), never over the running server.
#   -NoFixes     the release as it is (a toolchain check)
#   -StageOnly   copy and apply the diffs only (the base deploy\canary\make-fix.ps1 works against); -Until <name>:
#                only the diffs that sort before that name
#   -Install     put the built exe in server\canary.exe (Canary must be stopped); the official one is kept once as
#                server\canary-official-3.6.1.exe and deploy\canary\use-official.ps1 puts it back
param(
	[string]$Out = '',
	[switch]$NoFixes,
	[switch]$StageOnly,
	[string]$Until = '',
	[switch]$Install
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Out) { $Out = "$R\deploy\out\canary-build" }
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
$stage = "$Out\canary"
$git = "$R\tools\git\cmd\git.exe"
$officialSha = '323bd60b82950893a31b8ef37c5f3122dbe2414f6017373edc34a19274d8b9b0' # Canary v3.6.1's release canary.exe
New-Item -ItemType Directory -Force $stage | Out-Null
# the copy of the diffs the stage carries (written at the end of step 2) goes first: a run that fails or is stopped
# before that leaves none, so deploy/tests/p4_wheel_data.lua never reads a half-patched stage as a whole one
$appliedDir = "$stage\applied-fixes"
if (Test-Path $appliedDir) { Remove-Item $appliedDir -Recurse -Force }

# 1. the release's source and build files (robocopy /MIR puts back any file a diff changed last time, so only the
#    files a fix touches are compiled again)
foreach ($dir in 'src', 'cmake', 'tests') { # (CMakeLists.txt adds tests\ always; its targets only with CANARY_BUILD_TESTS)
	& robocopy "$R\server\$dir" "$stage\$dir" /MIR /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
	if ($LASTEXITCODE -ge 8) { throw "copying server\$dir failed (robocopy $LASTEXITCODE)" }
}
foreach ($file in 'CMakeLists.txt', 'CMakePresets.json', 'vcpkg.json', 'vcpkg-configuration.json') {
	Copy-Item "$R\server\$file" "$stage\$file" -Force
}

# 2. our fixes, in name order: each must apply, and once in, undo cleanly (a newer Canary that has a fix already makes
#    the build stop here: then delete that diff)
$applied = @()
if (-not $NoFixes) {
	$env:GIT_CEILING_DIRECTORIES = $Out # the stage is not a git repository: never look for one above it
	Push-Location $stage
	try {
		$ErrorActionPreference = 'Continue'
		$inRepo = & $git rev-parse --is-inside-work-tree 2>$null
		$ErrorActionPreference = 'Stop'
		if ($inRepo -eq 'true') { throw "the stage $stage is inside a git repository: git apply would skip the fixes" }
		foreach ($diff in Get-ChildItem "$PSScriptRoot\fixes" -Filter *.diff -ErrorAction SilentlyContinue | Sort-Object Name) {
			if ($Until -and $diff.BaseName -ge $Until) { break }
			& $git -c core.autocrlf=false apply --check --whitespace=nowarn $diff.FullName
			if ($LASTEXITCODE -ne 0) { throw "fix $($diff.Name) no longer applies: if this Canary already has it, delete the .diff, else make it again" }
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
# a copy of the diffs the stage carries: deploy/tests/p4_wheel_data.lua reads the client's wheel data from this
# stage and checks first that it carries exactly the fixes in deploy\canary\fixes
New-Item -ItemType Directory -Force $appliedDir | Out-Null
foreach ($name in $applied) { Copy-Item "$PSScriptRoot\fixes\$name.diff" "$appliedDir\$name.diff" }
if ($StageOnly) {
	"stage in $stage"
	return
}

# 3. the compiler's environment (VsDevCmd for x64, captured once into this process), then our own vcpkg and caches
$vsdev = 'C:\CrystalBuildTools\Common7\Tools\VsDevCmd.bat'
if (-not (Test-Path $vsdev)) { throw "missing $vsdev (Visual Studio Build Tools 2022)" }
$envDump = & $env:ComSpec /c "`"$vsdev`" -arch=x64 -host_arch=x64 -no_logo >nul && set"
foreach ($line in $envDump) {
	if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
}
if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) { throw 'cl.exe is not on PATH after VsDevCmd.bat' }
$cache = "$R\tools\vcpkg-cache"
foreach ($d in 'downloads', 'archives', 'registries') { New-Item -ItemType Directory -Force "$cache\$d" | Out-Null }
$env:VCPKG_ROOT = "$R\tools\vcpkg"
$env:VCPKG_DOWNLOADS = "$cache\downloads"
$env:VCPKG_DEFAULT_BINARY_CACHE = "$cache\archives"
$env:X_VCPKG_REGISTRIES_CACHE = "$cache\registries"
$env:VCPKG_DISABLE_METRICS = '1'
if (-not (Test-Path "$env:VCPKG_ROOT\vcpkg.exe")) { throw "missing $env:VCPKG_ROOT\vcpkg.exe (our vcpkg at Canary's baseline)" }

# 4. configure (the first time: vcpkg builds the libraries, a long step) and build
$log = "$Out\build.log"
"--- build $(Get-Date -Format s), fixes: $($applied -join ', ')" | Out-File $log -Append -Encoding utf8
# (cmd does the redirection: Windows PowerShell turns a native program's error lines into errors)
Push-Location $stage
try {
	# (configure again until it once completed: an interrupted one leaves a cache but no build.ninja)
	if (-not (Test-Path "$stage\build\windows-release\build.ninja")) {
		& $env:ComSpec /c "cmake --preset windows-release -DTOGGLE_BIN_FOLDER=ON -DOPTIONS_ENABLE_SCCACHE=OFF -DVCPKG_HOST_TRIPLET=x64-windows-release >> `"$log`" 2>&1"
		if ($LASTEXITCODE -ne 0) { throw "configure failed (see $log)" }
	}
	& $env:ComSpec /c "cmake --build --preset windows-release --target canary >> `"$log`" 2>&1"
	if ($LASTEXITCODE -ne 0) { throw "build failed (see $log)" }
} finally {
	Pop-Location
}
$exe = "$stage\build\windows-release\bin\canary.exe"
if (-not (Test-Path $exe)) { throw "no exe at $exe" }
$sha = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
"built {0} ({1:N1} MB, sha256 {2})" -f $exe, ((Get-Item $exe).Length / 1MB), $sha
[IO.File]::WriteAllText("$Out\canary.fixes.txt", (($applied -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))

# 5. into the server folder (Canary stopped; the official exe kept once)
if ($Install) {
	if (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server\canary.exe" }) { throw 'Canary is running: stop it first (tell the owner)' }
	$backup = "$R\server\canary-official-3.6.1.exe"
	if (-not (Test-Path $backup)) {
		if ((Get-FileHash "$R\server\canary.exe" -Algorithm SHA256).Hash.ToLower() -ne $officialSha) { throw 'server\canary.exe is not the official v3.6.1 exe and there is no backup of it' }
		Copy-Item "$R\server\canary.exe" $backup
		Copy-Item "$R\server\canary.pdb" "$R\server\canary-official-3.6.1.pdb" -ErrorAction SilentlyContinue
	}
	Copy-Item $exe "$R\server\canary.exe" -Force
	$pdb = [IO.Path]::ChangeExtension($exe, '.pdb')
	if (Test-Path $pdb) { Copy-Item $pdb "$R\server\canary.pdb" -Force }
	"installed ours as server\canary.exe (the official one is server\canary-official-3.6.1.exe)"
}
