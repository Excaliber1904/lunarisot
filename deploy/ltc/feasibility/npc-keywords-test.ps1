# An NPC's keywords over its head (playtest chat B, part B4, 2026-10-14; deploy/ltc/cxx/c14-npc-keyword-colors.diff and
# deploy/ltc/fixes/npc-text-keywords.diff): CipSoft's 15.11 client draws an NPC's {keyword} over its head without the
# braces and in the keyword blue (the owner's picture: Willard's "trade"); the Lunaris Client drew it all in the NPC's
# cyan. Builds a test client with our exe and the npc_keywords_test mod, runs it (no server) and reads its checks.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\npc-keywords-test.ps1 -Exe C:\ltcb\bin\otclient_gl_x64.exe [-NoBuild] [-Out <folder>]
param([Parameter(Mandatory = $true)][string]$Exe, [switch]$NoBuild, [string]$Out = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$settings = 'lunarisclient-npckeywords'
$out = if ($Out) { $Out } else { "$R\deploy\out\npc-keywords" }
$client = "$out\LunarisClient"
if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\npc_keywords_test", '-Exe', (Resolve-Path $Exe).Path)
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}
$results = "$env:APPDATA\lunarisot\$settings\$settings\npc-keywords-results.txt"
if (Test-Path -LiteralPath $results) { Remove-Item -LiteralPath $results -Force }
$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
if (-not $c.WaitForExit(120000)) { $c.Kill(); throw 'the client did not finish in 2 minutes' }
$failed = 0
$passed = 0
$done = $false
if (Test-Path -LiteralPath $results) {
	foreach ($line in [IO.File]::ReadAllLines($results)) {
		if ($line -match '^check (\S+) (PASS|FAIL) ?(.*)$') {
			Write-Host "$($Matches[2]) $($Matches[1]) $($Matches[3])"
			if ($Matches[2] -eq 'PASS') { $passed++ } else { $failed++ }
		} elseif ($line -eq 'done 1') {
			$done = $true
		}
	}
}
if (-not $done) { Write-Host 'FAIL the client ran the test and closed'; $failed++ }
if ($passed -eq 0 -and $failed -eq 0) { Write-Host 'FAIL no check ran'; $failed++ }
if ($failed) { Write-Host "npc-keywords-test: $failed failed, $passed passed"; exit 1 }
Write-Host "npc-keywords-test: all $passed passed"
