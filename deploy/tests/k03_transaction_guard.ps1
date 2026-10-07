# The test of `k03-transaction-guard` (engine chat K, 2026-10-07; LAUNCH-PLAN finding (62)), no server needed: compiles
# Canary's real src/database/database.cpp (and database.hpp) from a build stage against the stand-ins in
# deploy\tests\k03_transaction_guard\fakes, with the owner's Visual Studio Build Tools (C:\CrystalBuildTools, used as
# deploy\canary\build-canary.ps1 uses them) and our vcpkg's fmt headers, then runs each case in its own process.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\k03_transaction_guard.ps1 [-Src <stage>\src]
# -Src: the source to test (default: the build stage with every fix, deploy\out\canary-build\canary\src). The code
# before k03: build-canary.ps1 -Out deploy\out\k-engine\stage-before-k03 -StageOnly -Until k03-transaction-guard, then
# -Src deploy\out\k-engine\stage-before-k03\canary\src (there "begin-throws", "other-exception" and "commit-fails" fail).
# Exit code: the number of failed cases.
param([string]$Src = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Src) { $Src = "$R\deploy\out\canary-build\canary\src" }
$Src = (Resolve-Path $Src).Path
if (-not (Test-Path "$Src\database\database.cpp")) { throw "no src\database\database.cpp under $Src" }
$here = "$PSScriptRoot\k03_transaction_guard"
$fmt = "$R\tools\vcpkg\packages\fmt_x64-windows-static-release\include"
$out = "$R\deploy\out\k-engine\k03-test-$((Get-FileHash "$Src\database\database.hpp").Hash.Substring(0, 8))"
New-Item -ItemType Directory -Force $out | Out-Null

# the compiler's environment (VsDevCmd prints a harmless "vswhere" line on stderr here: sent to nul)
$vsdev = 'C:\CrystalBuildTools\Common7\Tools\VsDevCmd.bat'
if (-not (Test-Path $vsdev)) { throw "missing $vsdev (Visual Studio Build Tools 2022)" }
$envDump = & $env:ComSpec /c "`"$vsdev`" -arch=x64 -host_arch=x64 -no_logo >nul 2>nul && set"
foreach ($line in $envDump) {
	if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
}
if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) { throw 'cl.exe is not on PATH after VsDevCmd.bat' }

$exe = "$out\k03_transaction_guard.exe"
$compile = "cl /nologo /std:c++20 /utf-8 /EHsc /MT /O2 /W3 /DFMT_HEADER_ONLY /I`"$here\fakes`" /I`"$Src`" /I`"$fmt`" `"$here\k03_transaction_guard.cpp`" `"$Src\database\database.cpp`" /Fo`"$out\\`" /Fe`"$exe`" > `"$out\compile.log`" 2>&1"
& $env:ComSpec /c $compile
if ($LASTEXITCODE -ne 0) { Get-Content "$out\compile.log" | Select-Object -Last 30; throw 'the harness did not compile (see above)' }
Write-Host "compiled against $Src (database.hpp $((Get-FileHash "$Src\database\database.hpp").Hash.Substring(0, 8)))"

$failed = 0
foreach ($case in 'normal', 'held', 'std-exception', 'rollback-on-failure', 'commit-fails', 'begin-throws', 'other-exception') {
	$lines = & $exe $case
	$code = $LASTEXITCODE
	Write-Host ("{0} {1}" -f $(if ($code -eq 0) { 'PASS' } else { 'FAIL' }), $case)
	$lines | ForEach-Object { Write-Host "   $_" }
	if ($code -ne 0) { $failed++ }
}
Write-Host $(if ($failed) { "VERDICT FAIL ($failed of 7 cases)" } else { 'VERDICT PASS (7 cases)' })
exit $failed
