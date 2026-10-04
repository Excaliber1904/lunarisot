# Checks deploy/linux/backup.sh and restore.sh without a database (deploy/tests/backup-restore-check.sh runs both with
# stand-ins for mariadb-dump, mariadb, systemctl and rclone in the portable Git bash): the dump check, the secrets
# archive, 14 days, the encrypted off-site copy, the refusals, the real restore's steps and its failure path.
# The restore drill on the real database: deploy/tests/restore-drill.ps1.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\backup-restore-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-backup-restore"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\backup.sh" "$work\backup.sh"
Write-Lf "$R\deploy\linux\restore.sh" "$work\restore.sh"
Write-Lf "$R\deploy\tests\backup-restore-check.sh" "$work\check.sh"
Push-Location $work
try {
	$out = & "$R\tools\git\bin\bash.exe" check.sh backup.sh restore.sh
	$code = $LASTEXITCODE
} finally { Pop-Location }
$out | ForEach-Object { Write-Host $_ }
$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "backup-restore-check: $passes passed, $fails failed (exit $code)"; exit 1 }
Write-Host "backup-restore-check: $passes passed"
