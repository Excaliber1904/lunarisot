# Engine chat M, m16 (2026-10-15): runs deploy\tests\em16_login_logs.php against SERVER 2 (it must run) and gives its
# verdict as the engine suite reads one. Run it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em16_login_logs.ps1
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
& "$R\tools\php\php.exe" "$PSScriptRoot\em16_login_logs.php"
$code = $LASTEXITCODE
Write-Host $(if ($code -eq 0) { 'VERDICT PASS' } else { "VERDICT FAIL (exit $code)" })
exit $code
