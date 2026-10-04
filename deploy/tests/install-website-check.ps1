# Checks the website step of deploy/linux/install.sh on a re-run (runs install.sh's own sync block with the portable
# Git bash on test folders, deploy/tests/install-website-check.sh): new and changed files arrive, files the bundle
# dropped move to the backup folder, what lives only on the server (config.local.php, files/, drawn outfits, uploads,
# logs, sessions, the install lock) is never touched, the owner's links in config.ini are kept, MyAAC's file caches are
# cleared, and a second run changes nothing.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-website-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-install-website"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Write-Lf "$R\deploy\tests\install-website-check.sh" "$work\check.sh"
Push-Location $work
try {
	$out = & "$R\tools\git\bin\bash.exe" check.sh install.sh
	$code = $LASTEXITCODE
} finally { Pop-Location }
$out | ForEach-Object { Write-Host $_ }
$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "install-website-check: $passes passed, $fails failed (exit $code)"; exit 1 }
Write-Host "install-website-check: $passes passed"
