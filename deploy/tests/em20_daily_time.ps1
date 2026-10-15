# Engine chat M, m20 (part D6): compiles deploy\tests\em20_daily_time.cpp against the build stage's
# src\lua\global\daily_time.hpp (deploy\out\canary-build\canary\src: run deploy\canary\build-canary.ps1 first, or
# -Src <a stage's src>) with the owner's Visual Studio Build Tools (VsDevCmd, this process only, as build-canary.ps1
# does) and runs it with the time zone stubbed to US Eastern. No server, no database. Prints the test's lines and its
# VERDICT; exit 0 on PASS.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em20_daily_time.ps1 [-Src <stage src>]
param([string]$Src = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Src) { $Src = "$R\deploy\out\canary-build\canary\src" }
if (-not (Test-Path "$Src\lua\global\daily_time.hpp")) { Write-Host "VERDICT FAIL (no $Src\lua\global\daily_time.hpp: build the stage first)"; exit 1 }
$vsdev = 'C:\CrystalBuildTools\Common7\Tools\VsDevCmd.bat'
if (-not (Test-Path $vsdev)) { Write-Host "VERDICT FAIL (missing $vsdev)"; exit 1 }
$work = Join-Path $env:TEMP "em20-daily-time-$PID"
New-Item -ItemType Directory -Force $work | Out-Null
try {
	$envDump = & $env:ComSpec /c "`"$vsdev`" -arch=x64 -host_arch=x64 -no_logo >nul && set"
	foreach ($line in $envDump) {
		if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
	}
	# (cmd does the redirection: Windows PowerShell turns a native program's error lines into errors)
	& $env:ComSpec /c "cl /nologo /EHsc /std:c++20 /W4 /I`"$Src`" `"$PSScriptRoot\em20_daily_time.cpp`" /Fo`"$work\\`" /Fe`"$work\em20.exe`" > `"$work\cl.txt`" 2>&1"
	if ($LASTEXITCODE -ne 0) {
		Get-Content "$work\cl.txt" | ForEach-Object { Write-Host "  $_" }
		Write-Host 'VERDICT FAIL (it did not compile)'
		exit 1
	}
	& "$work\em20.exe" | ForEach-Object { Write-Host $_ }
	exit $LASTEXITCODE
} finally {
	Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
