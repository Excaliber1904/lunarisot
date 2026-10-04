# Checks deploy/linux/install.sh's hardening (deploy/tests/install-hardening-check.sh, in the portable Git bash): who
# owns what after install.sh's ownership block (replayed with recording stand-ins for chown and chmod), the firewall,
# fail2ban, security updates, needrestart, MariaDB, the services' users and sandboxing, SSH left alone.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-hardening-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-install-hardening"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Write-Lf "$R\deploy\tests\install-hardening-check.sh" "$work\check.sh"
Push-Location $work
try {
	$out = & "$R\tools\git\bin\bash.exe" check.sh install.sh
	$code = $LASTEXITCODE
} finally { Pop-Location }
$out | ForEach-Object { Write-Host $_ }
$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "install-hardening-check: $passes passed, $fails failed (exit $code)"; exit 1 }
Write-Host "install-hardening-check: $passes passed"
