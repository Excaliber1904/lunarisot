# Checks that deploy/linux/install.sh applies deploy/config-settings.lua correctly: runs install.sh's own settings
# code (with the portable Git bash) on Canary's stock config.lua.dist, then compares the result with the settings.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-settings-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-install-settings"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Write-Lf "$R\deploy\config-settings.lua" "$work\config-settings.lua"
Write-Lf "$R\deploy\tests\install-settings-check.sh" "$work\check.sh"
Copy-Item "$R\server\config.lua.dist" "$work\config.lua.dist"
Remove-Item "$work\config.lua" -ErrorAction SilentlyContinue

Push-Location $work
try {
	& "$R\tools\git\bin\bash.exe" check.sh install.sh config-settings.lua config.lua.dist config.lua
	if ($LASTEXITCODE -ne 0) { throw "install.sh settings code failed ($LASTEXITCODE)" }
} finally { Pop-Location }

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\deploy\apply-config.ps1" -Check -Config "$work\config.lua" -LoginEnv "$work\no-env"
if ($LASTEXITCODE -ne 0) { Write-Host "FAIL install.sh result differs from config-settings.lua"; exit 1 }
Write-Host "PASS install.sh applies every setting of config-settings.lua to a stock config.lua.dist"
