# Builds our Canary game server for Windows (D54, D55): Canary v3.6.1's own source (server\src as released, never
# edited here) with our wheel fixes, deploy\canary\fixes\*.diff, applied in name order to a copy. Plan:
# deploy/WHEEL-ENGINE-PLAN.md. "No engine C++" still holds for anything that is not the wheel.
#   powershell -ExecutionPolicy Bypass -File deploy\canary\build-canary.ps1 [-NoFixes] [-StageOnly [-Until <fix>]]
#     [-WithUncommitted] [-Install]
# Output: deploy\out\canary-build\canary\build\windows-release\bin\canary.exe (+ build.log beside the stage).
# Tools (deploy/WHEEL-ENGINE-PLAN.md section 3): the owner's Visual Studio Build Tools 2022 at C:\CrystalBuildTools,
# used and never changed (its VsDevCmd.bat sets up this process only); our own vcpkg at Canary's baseline in
# tools\vcpkg; every vcpkg download, binary and registry cache in tools\vcpkg-cache. Nothing is written outside our
# repository, and the exe is built into the build folder (TOGGLE_BIN_FOLDER), never over the running server.
#   -NoFixes     the release as it is (a toolchain check)
#   -StageOnly   copy and apply the diffs only (the base deploy\canary\make-fix.ps1 works against); -Until <name>:
#                only the diffs that sort before that name
#   -WithUncommitted  also a diff that is not as committed (new, changed, staged, renamed or deleted: git status), each
#                named in the output; without it such a diff stops the build before anything is copied. For a test
#                build of a fix under work (make-fix.ps1 uses it), never one to install: -Install refuses it
#   -Install     put the built exe in server\canary.exe (Canary must be stopped); the official one is kept once as
#                server\canary-official-3.6.1.exe and deploy\canary\use-official.ps1 puts it back
param(
	[string]$Out = '',
	[switch]$NoFixes,
	[switch]$StageOnly,
	[string]$Until = '',
	[switch]$WithUncommitted,
	[switch]$Install
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Out) { $Out = "$R\deploy\out\canary-build" }
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
$stage = "$Out\canary"
$git = "$R\tools\git\cmd\git.exe"
$officialSha = '323bd60b82950893a31b8ef37c5f3122dbe2414f6017373edc34a19274d8b9b0' # Canary v3.6.1's release canary.exe

# 0. the diffs as committed (engine chat M, part E: it built every .diff in the folder, another chat's unfinished one
#    too, the livestream viewer chat's finding (8)). A diff is a *.diff file directly in deploy\canary\fixes, whatever
#    its letter case. The folder's state is read here and again after step 2; the diffs built are copies taken here.
function Get-FixesState {
	# (--no-optional-locks: the build takes no lock on the shared index, where another chat's git add would then fail)
	$lines = @(& $git -C $R --no-optional-locks status --porcelain=v1 --untracked-files=all -- deploy/canary/fixes)
	if ($LASTEXITCODE -ne 0) { throw 'git status of deploy\canary\fixes failed' }
	$names = @()
	foreach ($line in $lines) {
		# ("XY path", a rename "XY old -> new", a path with spaces in quotes)
		foreach ($path in ($line.Substring(3) -split ' -> ')) {
			if ($path.Trim('"') -match '^deploy/canary/fixes/([^/]+)\.diff$' -and -not ($Until -and $Matches[1] -ge $Until)) {
				$names += "$($Matches[1]) ($($line.Substring(0, 2).Trim()))"
			}
		}
	}
	return , $names
}
$notCommitted = @()
if (-not $NoFixes) {
	$notCommitted = Get-FixesState
	if ($notCommitted -and -not $WithUncommitted) {
		throw "not committed in deploy\canary\fixes: $($notCommitted -join ', '). Commit them first, or make a test build with -WithUncommitted"
	}
	if ($notCommitted -and $Install) { throw "-Install with a diff not committed ($($notCommitted -join ', ')): never install such a build" }
}
New-Item -ItemType Directory -Force $stage | Out-Null
# the copy of the diffs the stage carries (written at the end of step 2) goes first: a run that fails or is stopped
# before that leaves none, so deploy/tests/p4_wheel_data.lua never reads a half-patched stage as a whole one
$appliedDir = "$stage\applied-fixes"
if (Test-Path $appliedDir) { Remove-Item $appliedDir -Recurse -Force }
$used = "$Out\fixes-used"
if (Test-Path $used) { Remove-Item $used -Recurse -Force }
New-Item -ItemType Directory -Force $used | Out-Null
$fixes = @()
if (-not $NoFixes) {
	foreach ($diff in Get-ChildItem "$PSScriptRoot\fixes" -Filter *.diff -File -ErrorAction SilentlyContinue | Sort-Object Name) {
		if ($Until -and $diff.BaseName -ge $Until) { break }
		Copy-Item -LiteralPath $diff.FullName "$used\$($diff.Name)"
		$fixes += Get-Item -LiteralPath "$used\$($diff.Name)"
	}
}

# 1. the release's source and build files. robocopy /MIR puts back every file a diff changed last time and removes the
#    files a diff added. A file it writes gets the time of this build: with the release's own time, a file put back
#    when its diff was taken out was older than the build's objects and not compiled again (engine chat K's finding
#    (8)). After step 2, or when the build fails, a file whose text is as it was before this build gets its old time
#    back, so only what changed is compiled again (the rule of deploy\linux\build-canary.sh). Engine chat M, part E.
$buildTime = Get-Date
$before = @{} # a stage file this build writes or removes: @(its SHA256, its LastWriteTimeUtc) before
function Save-Before([string]$path) {
	if (-not $before.ContainsKey($path) -and (Test-Path -LiteralPath $path -PathType Leaf)) {
		$before[$path] = @((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash, (Get-Item -LiteralPath $path).LastWriteTimeUtc)
	}
}
function Set-FileTime([string]$path, [datetime]$utc) {
	$item = Get-Item -LiteralPath $path
	if ($item.IsReadOnly) { $item.IsReadOnly = $false }
	$item.LastWriteTimeUtc = $utc
}
# robocopy's file lines (/FP /NS, no headers): "<tab> <class><tab>...<tab><path>": the source's path for a file it
# copies, the stage's for one it removes (*EXTRA File)
function Get-RobocopyFiles([string[]]$lines, [string]$from, [string]$to) {
	foreach ($line in $lines) {
		$fields = $line.Split("`t")
		if ($fields.Count -lt 3) { continue }
		$path = $fields[$fields.Count - 1].Trim()
		if ($fields[1].Contains('*EXTRA')) {
			if ($path.StartsWith("$to\", [StringComparison]::OrdinalIgnoreCase)) { [pscustomobject]@{ Stage = $path; Copied = $false } }
		} elseif ($path.StartsWith("$from\", [StringComparison]::OrdinalIgnoreCase)) {
			[pscustomobject]@{ Stage = "$to\" + $path.Substring($from.Length + 1); Copied = $true }
		}
	}
}
$applied = @()
$kept = 0
$healed = 0
try {
	foreach ($dir in 'src', 'cmake', 'tests') { # (CMakeLists.txt adds tests\ always; its targets only with CANARY_BUILD_TESTS)
		$from = "$R\server\$dir"
		$to = "$stage\$dir"
		# (first, a stage file that still has its release file's own time was put back by a copy that never got its stamp,
		# a build cut or failed in its copy, or the build script before part E: it gets the build's time, so what it
		# changes is compiled again; the review of part E)
		if (Test-Path -LiteralPath $to) {
			foreach ($source in Get-ChildItem -LiteralPath $from -Recurse -File -Force) {
				$copy = Get-Item -LiteralPath ($to + $source.FullName.Substring($from.Length)) -ErrorAction SilentlyContinue
				if ($copy -and $copy.LastWriteTimeUtc -eq $source.LastWriteTimeUtc) {
					Set-FileTime $copy.FullName $buildTime.ToUniversalTime()
					$healed++
				}
			}
		}
		# (a dry run, /L, without /NDL: what it will write or remove, recorded before it does, the files of a folder it
		# removes too)
		$plan = @(& robocopy $from $to /MIR /L /FP /NS /NJH /NJS /NP /R:1 /W:1)
		if ($LASTEXITCODE -ge 8) { throw "listing server\$dir failed (robocopy $LASTEXITCODE)" }
		foreach ($line in $plan) {
			$fields = $line.Split("`t")
			if ($fields.Count -ge 3 -and $fields[1].Contains('*EXTRA Dir')) {
				$extraDir = $fields[$fields.Count - 1].Trim()
				if ($extraDir.StartsWith("$to\", [StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $extraDir)) {
					foreach ($file in Get-ChildItem -LiteralPath $extraDir -Recurse -File -Force) { Save-Before $file.FullName }
				}
			}
		}
		foreach ($f in Get-RobocopyFiles $plan $from $to) { Save-Before $f.Stage }
		$done = @()
		try {
			$done = @(& robocopy $from $to /MIR /FP /NS /NDL /NJH /NJS /NP /R:1 /W:1)
			$code = $LASTEXITCODE
		} finally {
			# (the files it wrote get the build's time even when it failed; a copy cut before its end is healed at the next
			# build)
			foreach ($f in Get-RobocopyFiles $done $from $to) {
				if ($f.Copied -and (Test-Path -LiteralPath $f.Stage -PathType Leaf)) { Set-FileTime $f.Stage $buildTime.ToUniversalTime() }
			}
		}
		if ($code -ge 8) { throw "copying server\$dir failed (robocopy $code)" }
	}
	foreach ($file in 'CMakeLists.txt', 'CMakePresets.json', 'vcpkg.json', 'vcpkg-configuration.json') {
		# (copied only when its text differs, then with the time of this build, as the folders' files; one still with the
		# release's own time gets the build's)
		$target = "$stage\$file"
		$source = Get-Item -LiteralPath "$R\server\$file"
		if (-not (Test-Path -LiteralPath $target) -or (Get-FileHash -LiteralPath $target).Hash -ne (Get-FileHash -LiteralPath $source.FullName).Hash) {
			Save-Before $target
			Copy-Item -LiteralPath $source.FullName $target -Force
			Set-FileTime $target $buildTime.ToUniversalTime()
		} elseif ((Get-Item -LiteralPath $target).LastWriteTimeUtc -eq $source.LastWriteTimeUtc) {
			Set-FileTime $target $buildTime.ToUniversalTime()
			$healed++
		}
	}

	# 2. our fixes, in name order: each must apply, and once in, undo cleanly (a newer Canary that has a fix already makes
	#    the build stop here: then delete that diff)
	if (-not $NoFixes) {
		$env:GIT_CEILING_DIRECTORIES = $Out # the stage is not a git repository: never look for one above it
		Push-Location $stage
		try {
			$ErrorActionPreference = 'Continue'
			$inRepo = & $git rev-parse --is-inside-work-tree 2>$null
			$ErrorActionPreference = 'Stop'
			if ($inRepo -eq 'true') { throw "the stage $stage is inside a git repository: git apply would skip the fixes" }
			foreach ($diff in $fixes) {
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
		# (a diff added or changed in the folder meanwhile was not built: the build says so and records nothing)
		$now = Get-FixesState
		if (($now -join '|') -ne ($notCommitted -join '|')) { throw "deploy\canary\fixes changed during the build (not committed now: $(if ($now) { $now -join ', ' } else { 'none' })): build again" }
	}
} finally {
	# a file whose text is as it was before this build gets its old time back (step 1), after a failure too: its bytes
	# are those it had then, so its time says nothing new
	foreach ($path in @($before.Keys)) {
		try {
			if ((Test-Path -LiteralPath $path -PathType Leaf) -and (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $before[$path][0]) {
				Set-FileTime $path $before[$path][1]
				$kept++
			}
		} catch {
			Write-Warning "could not give $path its time back: $($_.Exception.Message)"
		}
	}
}
"fixes applied: $($applied.Count)$(if ($applied) { ' (' + ($applied -join ', ') + ')' })"
if ($notCommitted) { "NOT COMMITTED (-WithUncommitted): $($notCommitted -join ', ')" }
"stage files the copy wrote over or removed: $($before.Count); back as they were, with their time kept: $kept; given the build's time for still having the release's: $healed"
# a copy of the diffs the stage carries: deploy/tests/p4_wheel_data.lua reads the client's wheel data from this
# stage and checks first that it carries exactly the fixes in deploy\canary\fixes
New-Item -ItemType Directory -Force $appliedDir | Out-Null
foreach ($name in $applied) { Copy-Item -LiteralPath "$used\$name.diff" "$appliedDir\$name.diff" }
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
"--- build $(Get-Date -Format s), fixes: $($applied -join ', ')$(if ($notCommitted) { "; not committed: $($notCommitted -join ', ')" })" | Out-File $log -Append -Encoding utf8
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
$fixesText = ($applied -join "`n") + "`n" + $(if ($notCommitted) { "# not committed (-WithUncommitted): $($notCommitted -join ', ')`n" } else { '' })
[IO.File]::WriteAllText("$Out\canary.fixes.txt", $fixesText, (New-Object Text.UTF8Encoding $false))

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
