# Makes one of our wheel fixes to Canary's source as deploy\canary\fixes\<name>.diff (applied by build-canary.ps1 in
# name order to a copy of server\src, which itself is never edited), the same way every time:
#   1. make-fix.ps1 -Start -Name a01-some-fix -Files src\game\game.cpp,src\creatures\players\components\wheel\player_wheel.cpp
#      (builds the base: the release with the fixes that sort before this one; work copies in <Work>\base and <Work>\new;
#      a fix that exists already is applied to the new copies, its files added to the list, so it can be changed further)
#   2. edit the files under <Work>\new
#   3. make-fix.ps1 -Name a01-some-fix   (writes fixes\a01-some-fix.diff, checks that it applies to the base, then that
#      every fix still applies in name order)
# The diff holds only the edited files, with paths as in the stage (src/...). Names: lower-case letters, digits and -,
# numbers zero-padded (b02 before b10: the order is the build's Sort-Object Name). A fix of lines another fix already
# changes must sort after it. Plan and names: deploy/WHEEL-ENGINE-PLAN.md.
param(
	[switch]$Start,
	[string]$Files = '',
	[string]$Name = '',
	[string]$Work = "$env:TEMP\canary-fix"
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$baseOut = "$R\deploy\out\canary-fixbase"
$Stage = "$baseOut\canary"
$git = "$R\tools\git\cmd\git.exe"
if ($Name -and $Name -notmatch '^[a-z0-9-]+$') { throw '-Name: lower-case letters, digits and - only' }

# git apply in a folder that is not a repository (GIT_CEILING_DIRECTORIES: never one above it)
function Invoke-Apply([string]$Dir, [string[]]$GitArgs) {
	$env:GIT_CEILING_DIRECTORIES = Split-Path $Dir
	Push-Location $Dir
	try {
		& $git -c core.autocrlf=false apply --whitespace=nowarn @GitArgs | Out-Host
		return $LASTEXITCODE
	} finally {
		Pop-Location
		Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue
	}
}

if ($Start) {
	$existing = if ($Name) { "$PSScriptRoot\fixes\$Name.diff" } else { '' }
	$fileList = @(($Files -split ',') | ForEach-Object { $_.Trim().Replace('/', '\') } | Where-Object { $_ })
	if ($existing -and (Test-Path $existing)) {
		foreach ($m in [regex]::Matches([IO.File]::ReadAllText($existing), '(?m)^diff --git a/(\S+) b/')) { $fileList += $m.Groups[1].Value.Replace('/', '\') }
	} else { $existing = '' }
	$fileList = @($fileList | Select-Object -Unique)
	if (-not $fileList) { throw '-Files src\...,src\... (the files to change)' }
	# the base: only the fixes the build applies before this one (with no -Name: all of them, the new fix sorts last);
	# fixes still under work count (-WithUncommitted: the build names them)
	$buildArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\build-canary.ps1", '-Out', $baseOut, '-StageOnly', '-WithUncommitted')
	if ($Name) { $buildArgs += @('-Until', $Name) }
	& powershell @buildArgs
	if ($LASTEXITCODE -ne 0) { throw 'building the fix base failed' }
	if (Test-Path $Work) { Remove-Item $Work -Recurse -Force }
	foreach ($rel in $fileList) {
		if (-not (Test-Path "$Stage\$rel")) { throw "not in the stage: $rel" }
		foreach ($side in 'base', 'new') {
			New-Item -ItemType Directory -Force (Split-Path "$Work\$side\$rel") | Out-Null
			Copy-Item "$Stage\$rel" "$Work\$side\$rel"
		}
	}
	if ($existing) {
		if ((Invoke-Apply "$Work\new" @($existing)) -ne 0) { throw "$existing does not apply to the new base" }
		"work copies in $Work\new with $Name applied (originals without it in $Work\base)"
	} else {
		"work copies in $Work\new (originals in $Work\base)"
	}
	return
}

if (-not $Name) { throw '-Name <fix> (or -Start to begin one)' }
if (-not (Test-Path "$Work\base")) { throw 'no work copies: run with -Start first' }
# --no-index compares the two folders; the headers name base/... and new/..., which become a/... and b/... (the output
# goes through a file and is read as UTF-8)
$raw = "$env:TEMP\canary-fix-$PID.diff.tmp" # (one of its own: another chat's make-fix may run meanwhile)
$p = Start-Process -FilePath $git -ArgumentList '-c', 'core.autocrlf=false', 'diff', '--no-index', '--no-color', 'base', 'new' -WorkingDirectory $Work -RedirectStandardOutput $raw -NoNewWindow -Wait -PassThru
if ($p.ExitCode -gt 1) { throw 'git diff failed' }
$diff = [IO.File]::ReadAllText($raw, (New-Object Text.UTF8Encoding $false))
Remove-Item $raw -Force
if (-not $diff.Trim()) { throw 'nothing changed under new\' }
$text = (($diff -split "`n" | ForEach-Object {
	$_ -replace '^diff --git a/base/(\S+) b/new/(\S+)$', 'diff --git a/$1 b/$2' -replace '^--- a/base/', '--- a/' -replace '^\+\+\+ b/new/', '+++ b/'
}) -join "`n").TrimEnd("`n") + "`n"
$out = "$PSScriptRoot\fixes\$Name.diff"
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
[IO.File]::WriteAllText($out, $text, (New-Object Text.UTF8Encoding $false))
# it must apply to the originals it was made against
$check = "$env:TEMP\canary-fix-check-$PID"
if (Test-Path $check) { Remove-Item $check -Recurse -Force }
Copy-Item "$Work\base" $check -Recurse
try {
	if ((Invoke-Apply $check @('--check', $out)) -ne 0) { throw "$out does not apply to the originals" }
} finally {
	Remove-Item $check -Recurse -Force
}
# and every fix must still apply in name order (a fix sorting before others may change their context; this one is not
# committed yet: -WithUncommitted)
& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\build-canary.ps1" -Out $baseOut -StageOnly -WithUncommitted
if ($LASTEXITCODE -ne 0) { throw "the fixes no longer apply in order after $Name (see above)" }
"written $out ($((Get-Item $out).Length) bytes), applies to the originals and in order with the other fixes"
