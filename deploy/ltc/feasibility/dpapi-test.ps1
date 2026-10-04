# Windows' DPAPI for the Remember Me token (client launch chat, 2026-10-04; deploy/ltc/cxx/c4-dpapi.diff;
# deploy/CLIENT-LAUNCH-RESEARCH.md 9: "DPAPI round trip; copying the file to another user fails"). Builds a test client
# with our exe and the dpapi_test mod, runs it and checks its round trips, then checks the protected sample it wrote:
# a DPAPI blob in user scope (not the machine's), bound to one of this Windows user's own master keys (the file
# %APPDATA%\Microsoft\Protect\<SID>\<GUID> exists; only its name is looked at), opened here with the client's entropy
# and refused without it. Another user or PC has neither that key nor its password, so a copy of the settings is
# useless there (Microsoft's DPAPI design; making a second Windows account to show it is not ours to do).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\dpapi-test.ps1 -Exe C:\ltcb\bin\otclient_gl_x64.exe [-NoBuild]
param([Parameter(Mandatory = $true)][string]$Exe, [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$settings = 'lunarisclient-dpapi'
$out = "$R\deploy\out\dpapi-test"
$client = "$out\LunarisClient"
if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\dpapi_test", '-Exe', (Resolve-Path $Exe).Path)
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}
$results = "$env:APPDATA\lunarisot\$settings\$settings\dpapi-results.txt"
if (Test-Path -LiteralPath $results) { Remove-Item -LiteralPath $results -Force }
$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
if (-not $c.WaitForExit(120000)) { $c.Kill(); throw 'the client did not finish in 2 minutes' }
$facts = @{}
if (Test-Path -LiteralPath $results) {
	foreach ($line in [IO.File]::ReadAllLines($results)) { if ($line -match '^(\S+) (.*)$') { $facts[$Matches[1]] = $Matches[2] } }
}
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
Check ($facts['done'] -eq '1') 'the client ran the test and closed'
Check ($facts['api'] -eq 'present') 'g_crypt.protect and g_crypt.unprotect exist (our exe)'
foreach ($name in 'sealedIsBase64', 'sealedHidesToken', 'roundTrip', 'twiceDiffers', 'empty', 'binary', 'long', 'tampered', 'garbage', 'nothing', 'notDpapi') {
	Check ($facts[$name] -eq 'true') "$name"
}
# the sample: a DPAPI blob (version, provider GUID, master key version, master key GUID, flags, ...)
$blob = [Convert]::FromBase64String($facts['sample'])
$provider = [Guid]::new([byte[]]$blob[4..19])
$masterKey = [Guid]::new([byte[]]$blob[24..39])
$flags = [BitConverter]::ToUInt32($blob, 40)
Check ($provider -eq [Guid]'df9d8cd0-1501-11d1-8c7a-00c04fc297eb') "a DPAPI blob (provider $provider)"
Check (($flags -band 4) -eq 0) ('user scope, not the machine''s (flags 0x{0:X})' -f $flags)
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
Check (Test-Path -LiteralPath "$env:APPDATA\Microsoft\Protect\$sid\$masterKey") "bound to this user's own master key ($masterKey)"
$entropy = [Text.Encoding]::ASCII.GetBytes('LunarisOT device')
$opened = [Text.Encoding]::ASCII.GetString([Security.Cryptography.ProtectedData]::Unprotect($blob, $entropy, [Security.Cryptography.DataProtectionScope]::CurrentUser))
Check ($opened -eq ('0123456789abcdef' * 4)) 'this user opens it with the client''s entropy'
$refused = $false
try { [void][Security.Cryptography.ProtectedData]::Unprotect($blob, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser) } catch { $refused = $true }
Check $refused 'without the entropy it is refused'
if ($failed) { Write-Host "dpapi-test: $failed failed"; exit 1 }
Write-Host 'dpapi-test: all passed'
