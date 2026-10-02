# Makes one of our own fixes to OTClient's files as deploy\ltc\fixes\<name>.diff (applied by build-ltc.ps1 step 2c,
# after the upstream fixes and in name order), the same way every time:
#   1. make-fix.ps1 -Start -Files modules\x\y.lua,modules\a\b.otui   (builds the base: OTClient's files with the
#      upstream fixes and the fixes already there, before our overlay and text patches; work copies in <Work>\base
#      and <Work>\new)
#   2. edit the files under <Work>\new
#   3. make-fix.ps1 -Name some-fix   (writes fixes\some-fix.diff and checks that it applies to the base)
# The diff holds only the edited files, with paths as in the client (modules/...). A new fix of a file another fix
# already changes must sort after it (the build applies them in name order and stops when one does not fit).
param(
	[switch]$Start,
	[string]$Files = '',
	[string]$Name = '',
	[string]$Stage = '',
	[string]$Work = "$env:TEMP\lunaris-fix"
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Stage) { $Stage = "$R\deploy\out\fixbase\LunarisClient" }
$git = "$R\tools\git\cmd\git.exe"

if ($Start) {
	# -Name of a fix that exists: change it further. The base is built without it, and it is applied to the work copies
	$existing = if ($Name) { "$PSScriptRoot\fixes\$Name.diff" } else { '' }
	$fileList = @(($Files -split ',') | ForEach-Object { $_.Trim().Replace('/', '\') } | Where-Object { $_ })
	if ($existing -and (Test-Path $existing)) {
		foreach ($m in [regex]::Matches([IO.File]::ReadAllText($existing), '(?m)^diff --git a/(\S+) b/')) { $fileList += $m.Groups[1].Value.Replace('/', '\') }
	} else { $existing = '' }
	$fileList = @($fileList | Select-Object -Unique)
	if (-not $fileList) { throw '-Files modules\...,modules\... (the files to change)' }
	if ($Stage -eq "$R\deploy\out\fixbase\LunarisClient") {
		# the base holds only the fixes the build applies before this one (name order): set aside it and the later ones
		$parkDir = "$env:TEMP\lunaris-fix-parked"
		if (Test-Path $parkDir) { Remove-Item $parkDir -Recurse -Force }
		New-Item -ItemType Directory -Force $parkDir | Out-Null
		$parked = @()
		if ($existing) {
			# (the same order as build-ltc.ps1: Sort-Object Name)
			$ordered = @(Get-ChildItem "$PSScriptRoot\fixes" -Filter *.diff | Sort-Object Name)
			$from = [array]::IndexOf(@($ordered | ForEach-Object Name), "$Name.diff")
			$parked = @($ordered[$from..($ordered.Count - 1)])
			foreach ($p in $parked) { Move-Item $p.FullName "$parkDir\$($p.Name)" -Force }
		}
		try {
			& powershell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\build-ltc.ps1" -Out "$R\deploy\out\fixbase" -FixBase
			if ($LASTEXITCODE -ne 0) { throw 'building the fix base failed' }
		} finally {
			foreach ($p in $parked) { Move-Item "$parkDir\$($p.Name)" "$PSScriptRoot\fixes\$($p.Name)" -Force }
		}
	}
	if (Test-Path $Work) { Remove-Item $Work -Recurse -Force }
	foreach ($rel in $fileList) {
		if (-not (Test-Path "$Stage\$rel")) { throw "not in the stage: $rel" }
		foreach ($side in 'base', 'new') {
			New-Item -ItemType Directory -Force (Split-Path "$Work\$side\$rel") | Out-Null
			Copy-Item "$Stage\$rel" "$Work\$side\$rel"
		}
	}
	if ($existing) {
		$env:GIT_CEILING_DIRECTORIES = $Work
		Push-Location "$Work\new"
		try {
			& $git -c core.autocrlf=false apply --whitespace=nowarn $existing
			if ($LASTEXITCODE -ne 0) { throw "$existing does not apply to the new base" }
		} finally {
			Pop-Location
			Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue
		}
		"work copies in $Work\new with $Name applied (originals without it in $Work\base)"
	} else {
		"work copies in $Work\new (originals in $Work\base)"
	}
	return
}

if ($Name -notmatch '^[a-z0-9-]+$') { throw '-Name: lower-case letters, digits and - only' }
if (-not (Test-Path "$Work\base")) { throw "no work copies: run with -Start first" }
# --no-index compares the two folders; the headers name base/... and new/..., which become a/... and b/... (the output
# goes through a file and is read as UTF-8, so letters outside ASCII in the Lua survive)
$raw = "$env:TEMP\lunaris-fix.diff.tmp"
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
# it must apply to the stage's originals
$check = "$env:TEMP\lunaris-fix-check"
if (Test-Path $check) { Remove-Item $check -Recurse -Force }
Copy-Item "$Work\base" $check -Recurse
$env:GIT_CEILING_DIRECTORIES = Split-Path $check
Push-Location $check
try {
	& $git -c core.autocrlf=false apply --check --whitespace=nowarn $out
	if ($LASTEXITCODE -ne 0) { throw "$out does not apply to the originals" }
} finally {
	Pop-Location
	Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue
	Remove-Item $check -Recurse -Force
}
"written $out ($((Get-Item $out).Length) bytes), applies to the originals"
