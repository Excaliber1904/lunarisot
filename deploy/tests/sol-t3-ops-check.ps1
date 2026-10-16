# Runs Sol T3's offline checks of the VPS scripts in the portable Git bash, with stand-ins and scratch folders only (no
# database, service, port or network): each deploy/tests/sol_t3_*.sh is given the script it checks. In tools-suite.ps1.
# Brought in by the Sol steward chat for T3 (2026-10-16; deploy/reviews/sol/t3-verdicts-r1.md).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\sol-t3-ops-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$checks = [ordered]@{
	# T3-01: restore.sh replaces the database only when nothing else can write (stops, cron's jobs, a service running
	# again, one restore at a time), an unfinished restore and signals included (about a minute: it sends real signals)
	'sol_t3_restore_services.sh' = 'deploy\linux\restore.sh'
	# T3-03: the uploaded pictures in their own archive, here and off-site; one backup at a time, none of a half-restored
	# database
	'sol_t3_backup_uploads.sh' = 'deploy\linux\backup.sh'
	# T3-02: install.sh's website update reads both file lists whole and stops on a failed scan, the site untouched
	'sol_t3_website_hashes.sh' = 'deploy\linux\install.sh'
}
$work = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-sol-t3'
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
$env:TMPDIR = $work -replace '\\', '/'
$failed = 0
foreach ($test in $checks.Keys) {
	Write-Lf "$R\deploy\tests\$test" "$work\$test"
	Push-Location $work
	try {
		$out = & "$R\tools\git\bin\bash.exe" $test ((Join-Path $R $checks[$test]) -replace '\\', '/')
		$code = $LASTEXITCODE
	} finally { Pop-Location }
	$out | ForEach-Object { Write-Host $_ }
	$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
	$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
	if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "FAIL $test ($passes passed, $fails failed, exit $code)"; $failed++ }
}
if ($failed) { Write-Host "sol-t3-ops-check: $failed failed"; exit 1 }
Write-Host 'sol-t3-ops-check: all passed'
