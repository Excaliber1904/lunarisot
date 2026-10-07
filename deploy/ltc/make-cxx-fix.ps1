# Makes one of our C++ fixes to OTClient 4.1's source as deploy\ltc\cxx\<name>.diff (applied by build-otc.ps1, in name
# order, to a copy of the pinned source), the same way every time (D73; one PATCHES row, tracker line and test each):
#   1. make-cxx-fix.ps1 -Start -Files src\framework\x.cpp,src\framework\y.h   (work copies: the pinned source with the
#      fixes already there, in <Work>\base and <Work>\new)
#   2. edit the files under <Work>\new
#   3. make-cxx-fix.ps1 -Name c1-some-fix   (writes cxx\c1-some-fix.diff and checks that it applies to the base)
# A new fix of a file another fix already changes must come after it in number order (c1, c2 ... c10: build-otc.ps1
# applies them by the number after the c, never by name, where c10 came before c1).
param([switch]$Start, [string]$Files = '', [string]$Name = '', [string]$Work = "$env:TEMP\lunaris-cxx-fix")
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$source = "$R\otclient\4.1\source"
$git = "$R\tools\git\cmd\git.exe"

if ($Start) {
	$fileList = @(($Files -split ',') | ForEach-Object { $_.Trim().Replace('/', '\') } | Where-Object { $_ })
	if (-not $fileList) { throw '-Files src\...,src\... (the files to change)' }
	if (Test-Path $Work) { Remove-Item $Work -Recurse -Force }
	foreach ($rel in $fileList) {
		if (-not (Test-Path "$source\$rel")) { throw "not in the source: $rel" }
		foreach ($side in 'base', 'new') {
			New-Item -ItemType Directory -Force (Split-Path "$Work\$side\$rel") | Out-Null
			Copy-Item "$source\$rel" "$Work\$side\$rel"
		}
	}
	# the fixes already there go into both copies (a new fix sorts after them): each diff that changes one of these files,
	# limited to them (git apply leaves the others out)
	$wanted = @($fileList | ForEach-Object { $_.Replace('\', '/') })
	$includes = @($wanted | ForEach-Object { "--include=$_" })
	$env:GIT_CEILING_DIRECTORIES = $Work
	try {
		foreach ($side in 'base', 'new') {
			Push-Location "$Work\$side"
			try {
				# (in number order, as build-otc.ps1 applies them)
				foreach ($diff in Get-ChildItem "$PSScriptRoot\cxx" -Filter *.diff -ErrorAction SilentlyContinue | Sort-Object { if ($_.BaseName -match '^c(\d+)-') { [int]$Matches[1] } else { [int]::MaxValue } }, Name) {
					$touched = @(Select-String -LiteralPath $diff.FullName -Pattern '^diff --git a/(\S+) ' | ForEach-Object { $_.Matches[0].Groups[1].Value })
					if (-not @($touched | Where-Object { $wanted -contains $_ }).Count) { continue }
					& $git -c core.autocrlf=false apply @includes --whitespace=nowarn $diff.FullName
					if ($LASTEXITCODE -ne 0) { throw "$($diff.Name) does not apply to the work copies" }
				}
			} finally { Pop-Location }
		}
	} finally { Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue }
	"work copies in $Work\new (originals in $Work\base)"
	return
}

if ($Name -notmatch '^[a-z0-9-]+$') { throw '-Name: lower-case letters, digits and - only' }
if (-not (Test-Path "$Work\base")) { throw 'no work copies: run with -Start first' }
$raw = "$env:TEMP\lunaris-cxx-fix.diff.tmp"
$p = Start-Process -FilePath $git -ArgumentList '-c', 'core.autocrlf=false', 'diff', '--no-index', '--no-color', 'base', 'new' -WorkingDirectory $Work -RedirectStandardOutput $raw -NoNewWindow -Wait -PassThru
if ($p.ExitCode -gt 1) { throw 'git diff failed' }
$diff = [IO.File]::ReadAllText($raw, (New-Object Text.UTF8Encoding $false))
Remove-Item $raw -Force
if (-not $diff.Trim()) { throw 'nothing changed under new\' }
$text = (($diff -split "`n" | ForEach-Object {
	$_ -replace '^diff --git a/base/(\S+) b/new/(\S+)$', 'diff --git a/$1 b/$2' -replace '^--- a/base/', '--- a/' -replace '^\+\+\+ b/new/', '+++ b/'
}) -join "`n").TrimEnd("`n") + "`n"
$out = "$PSScriptRoot\cxx\$Name.diff"
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
[IO.File]::WriteAllText($out, $text, (New-Object Text.UTF8Encoding $false))
$check = "$env:TEMP\lunaris-cxx-fix-check"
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
