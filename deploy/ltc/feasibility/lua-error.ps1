# The forge crash class (client launch chat, 2026-10-04; deploy/ltc/cxx/c1-lua-error-outside-catch.diff;
# deploy/FORGE-ENGINE-AUDIT.md C1): builds a test client with the lua_error mod (the OTClient release's exe, or ours with
# -Exe), which makes 20,000 Lua calls into C++ that throw. Ours must answer each with a Lua error and close normally;
# the release exe is the control (it raised the error inside a C++ catch block: heap corruption, 0xC0000374).
# A crash dump Windows writes for the control's process is deleted (only that process's).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\lua-error.ps1 [-Exe C:\ltcb\bin\otclient_gl_x64.exe] [-NoBuild]
param([string]$Exe = '', [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$which = if ($Exe) { 'ours' } else { 'release' }
$settings = "lunarisclient-luaerror$which"
$out = "$R\deploy\out\luaerror-$which"
$client = "$out\LunarisClient"
if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\lua_error")
	if ($Exe) { $arguments += @('-Exe', (Resolve-Path $Exe).Path) }
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}
$results = "$env:APPDATA\lunarisot\$settings\$settings\lua-error-results.txt"
if (Test-Path -LiteralPath $results) { Remove-Item -LiteralPath $results -Force }
$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
if (-not $c.WaitForExit(180000)) { $c.Kill(); throw 'the client did not finish in 3 minutes' }
$code = $c.ExitCode
$dump = "$env:LOCALAPPDATA\CrashDumps\LunarisClient.exe.$($c.Id).dmp"
Start-Sleep -Seconds 3
if (Test-Path -LiteralPath $dump) { Remove-Item -LiteralPath $dump -Force; $dumped = $true } else { $dumped = $false }
$facts = @{}
if (Test-Path -LiteralPath $results) {
	foreach ($line in [IO.File]::ReadAllLines($results)) { if ($line -match '^(\S+) (.*)$') { $facts[$Matches[1]] = $Matches[2] } }
}
Write-Host ("lua-error ({0} exe): exit code 0x{1:X8}, crash dump {2}, calls {3}, caught {4}" -f $which, $code, $(if ($dumped) { 'written (deleted)' } else { 'none' }), $facts['calls'], $facts['caught'])
if ($facts['sample']) { Write-Host "  the error Lua got: $($facts['sample'])" }
if ($which -eq 'release') { Write-Host 'lua-error: the release exe is the control (no pass/fail)'; exit 0 }
$ok = $code -eq 0 -and $facts['done'] -eq '1' -and $facts['caught'] -eq $facts['calls']
Write-Host $(if ($ok) { 'lua-error (ours): PASS (every call returned its error, the client closed normally)' } else { 'lua-error (ours): FAIL' })
if (-not $ok) { exit 1 }
