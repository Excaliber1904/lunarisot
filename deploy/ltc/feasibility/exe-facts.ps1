# Our own Lunaris Client exe against the OTClient release's (client launch chat, 2026-10-04; D73; deploy/CLIENT-LAUNCH-
# RESEARCH.md 8.3, "prove the unchanged build first"): two test builds with the exe_facts mod, one with the release exe
# and one with ours (build-ltc.ps1 -Exe), each started -Runs times; their "[FACTS]" lines (version strings, graphics,
# every game feature at 15.11, LuaJIT) must match, and the start-up time to the login screen is compared.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\exe-facts.ps1 -Exe C:\ltcb\bin\otclient_gl_x64.exe [-Runs 3]
param([Parameter(Mandatory = $true)][string]$Exe, [int]$Runs = 3)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$Exe = (Resolve-Path $Exe).Path
$results = @{}
foreach ($which in 'release', 'ours') {
	$out = "$R\deploy\out\exe-$which"
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', "lunarisclient-exe$which", '-TestMods', "$PSScriptRoot\exe_facts")
	if ($which -eq 'ours') { $arguments += @('-Exe', $Exe) }
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the $which client failed ($out.build.txt)" }
	$client = "$out\LunarisClient"
	$log = "$client\lunarisclient-exe$which.log"
	$results[$which] = @()
	for ($run = 1; $run -le $Runs; $run++) {
		if (Test-Path $log) { Remove-Item $log -Force }
		$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
		if (-not $c.WaitForExit(60000)) { $c.Kill(); throw "the $which client did not finish in 60 s" }
		$facts = @{}
		foreach ($line in (Get-Content $log)) {
			if ($line -match '\[FACTS\] (\S+) ?(.*)$') { $facts[$Matches[1]] = $Matches[2] }
		}
		if (-not $facts.ContainsKey('done')) { throw "the $which client logged no facts (run $run)" }
		$errors = @(Get-Content $log | Where-Object { $_ -match '\[error\]|ERROR:|attempt to' -and $_ -notmatch 'Invalid thing type client id 0' })
		$facts['logErrors'] = $errors.Count
		$results[$which] += $facts
	}
}
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
$a = $results['release'][0]; $b = $results['ours'][0]
foreach ($key in 'version', 'buildRevision', 'buildType', 'buildArch', 'os', 'platformType', 'graphics', 'clientVersion', 'protocolVersion', 'features', 'luajit', 'audio') {
	Check ($a[$key] -eq $b[$key]) "$key the same: $($b[$key])$(if ($a[$key] -ne $b[$key]) { ' (release: ' + $a[$key] + ')' })"
}
# (OpenAL Soft: inside the release exe; ours loads OpenAL32.dll from its own folder, never another one on the PC)
Write-Host "OpenAL: release $($a['openal']); ours $($b['openal'])"
if ($b['openal'] -and $b['openal'] -ne 'none (inside the exe)') { Check ($b['openal'] -eq 'beside the exe') "ours loads OpenAL32.dll from its own folder ($($b['openal']))" }
foreach ($which in 'release', 'ours') {
	$times = @($results[$which] | ForEach-Object { [int]$_['loginScreenMs'] })
	$errs = 0
	foreach ($f in $results[$which]) { $errs += [int]$f['logErrors'] }
	Write-Host ("{0}: start-up to the login screen {1} ms (median of {2}), log errors {3}" -f $which, (($times | Sort-Object)[[int][Math]::Floor($times.Count / 2)]), $times.Count, $errs)
	Check ($errs -eq 0) "$which`: no client errors"
}
if ($failed) { Write-Host "exe-facts: $failed failed"; exit 1 }
Write-Host 'exe-facts: all the same'
