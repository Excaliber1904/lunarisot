# Checks deploy/linux/healthcheck.sh (deploy/tests/healthcheck-check.sh runs it in the portable Git bash against fake
# endpoints served by PHP's built-in server on ports 17171-17172 and 18081-18083, with stand-ins for mariadb-admin, df
# and systemctl and a made-up /proc): every check, "twice in a row", the game ports' grace time, one post per problem
# and recovery, a Discord outage, no posts without a webhook.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\healthcheck-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-healthcheck"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\healthcheck.sh" "$work\healthcheck.sh"
Write-Lf "$R\deploy\tests\healthcheck-check.sh" "$work\check.sh"
$php = ("$R\tools\php\php.exe" -replace '\\', '/') -replace '^([A-Za-z]):', '/$1'
Push-Location $work
try {
	$out = & "$R\tools\git\bin\bash.exe" check.sh healthcheck.sh $php
	$code = $LASTEXITCODE
} finally { Pop-Location }
$out | ForEach-Object { Write-Host $_ }
$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "healthcheck-check: $passes passed, $fails failed (exit $code)"; exit 1 }
Write-Host "healthcheck-check: $passes passed"
