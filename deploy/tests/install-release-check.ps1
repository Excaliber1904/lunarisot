# Checks deploy/linux/install.sh's block "the release's server files" (the release build chat, 2026-10-07; the owner's
# D101) with the portable Git bash: held files an earlier bundle shipped are moved out, OTServBR's own custom map is
# turned off, no host value turns toggleMapCustom off (deploy/tests/install-release-check.sh); shellcheck on both.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-release-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-install-release"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Write-Lf "$R\deploy\tests\install-release-check.sh" "$work\check.sh"
$failed = 0
& "$R\tools\shellcheck\shellcheck.exe" "$work\install.sh"
if ($LASTEXITCODE -ne 0) { Write-Host "FAIL shellcheck: install.sh"; $failed++ } else { Write-Host "PASS shellcheck: install.sh" }
& "$R\tools\shellcheck\shellcheck.exe" -x "$work\check.sh"
if ($LASTEXITCODE -ne 0) { Write-Host "FAIL shellcheck: install-release-check.sh"; $failed++ } else { Write-Host "PASS shellcheck: install-release-check.sh" }
Push-Location $work
try {
	& "$R\tools\git\bin\bash.exe" check.sh install.sh
	if ($LASTEXITCODE -ne 0) { $failed++ }
} finally { Pop-Location }
if ($failed) { Write-Host "FAILED"; exit 1 }
