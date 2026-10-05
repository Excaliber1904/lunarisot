# The client in folders whose names are not plain ASCII (client launch chat, 2026-10-04). Windows user names such as
# "Usuário" put the installed client under such a folder (%LOCALAPPDATA%\Programs\LunarisOT). Builds a test client with
# the unicode_path mod (the OTClient release's exe, or ours with -Exe), copies it into three folders (plain ASCII as the
# control, "Usuário" inside Latin-1, "Łódź" outside it), runs it in each and checks every way the updater, Repair Files
# and the boot step reach the client's own files.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\unicode-path.ps1 [-Exe C:\ltcb\bin\otclient_gl_x64.exe]
param([string]$Exe = '', [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$which = if ($Exe) { 'ours' } else { 'release' }
$settings = "lunarisclient-unicode$which"
$out = "$R\deploy\out\unicode-$which"
if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\unicode_path")
	if ($Exe) { $arguments += @('-Exe', (Resolve-Path $Exe).Path) }
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}
# (the names are made from code points: Windows PowerShell reads a script without a BOM in the ANSI code page)
$folders = [ordered]@{
	'ascii'  = 'ascii'
	'latin1' = 'Usu' + [char]0x00E1 + 'rio'
	'other'  = [string][char]0x0141 + [char]0x00F3 + 'd' + [char]0x017A
}
$base = "$env:TEMP\lunaris-unicode"
# (the settings folder holds the profile's own folder: client_profiles)
$factsFile = "$env:APPDATA\lunarisot\$settings\$settings\unicode-facts.txt"
# what our code uses (LunarisFS, and OTClient's PhysFS writes), and what it must not use: OTClient's own
# g_resources.*InWorkDir reads and Lua's io.open read such a folder wrongly (shown as INFO; check-lua.ps1 keeps them out)
$expect = 'fsExists', 'fsRead', 'fsSha256', 'fsWrite', 'writeToWorkDir'
$info = 'fileExistsInWorkDir', 'fileSha256InWorkDir', 'ioOpen'
$results = [ordered]@{}
foreach ($kind in $folders.Keys) {
	$client = Join-Path (Join-Path $base $folders[$kind]) 'LunarisClient'
	if (Test-Path -LiteralPath $client) { Remove-Item -LiteralPath $client -Recurse -Force }
	New-Item -ItemType Directory -Force (Split-Path $client) | Out-Null
	Copy-Item -LiteralPath "$out\LunarisClient" -Destination $client -Recurse
	if (Test-Path -LiteralPath $factsFile) { Remove-Item -LiteralPath $factsFile -Force }
	$c = Start-Process -FilePath (Join-Path $client 'LunarisClient.exe') -WorkingDirectory $client -PassThru
	if (-not $c.WaitForExit(60000)) { $c.Kill(); throw "the client in the $kind folder did not finish in 60 s" }
	$facts = @{}
	if (Test-Path -LiteralPath $factsFile) {
		foreach ($line in [IO.File]::ReadAllLines($factsFile, [Text.Encoding]::UTF8)) {
			if ($line -match '^(\S+) ?(.*)$') { $facts[$Matches[1]] = $Matches[2] }
		}
	}
	# the client's log, where it belongs (security review 2026-10-04: OTClient's narrow path lost the letters outside
	# Latin-1, so no log was written there; our exe opens it by its Unicode path, c7-log-unicode-path.diff)
	$logPath = Join-Path $client "$settings.log"
	$facts['logWritten'] = if ((Test-Path -LiteralPath $logPath) -and (Get-Item -LiteralPath $logPath).Length -gt 0) { 'true' } else { 'false' }
	$results[$kind] = $facts
	Remove-Item -LiteralPath (Split-Path $client) -Recurse -Force
}
# (the release exe's narrow path can leave a stray folder named without those letters)
Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
$failed = 0
foreach ($kind in $results.Keys) {
	$facts = $results[$kind]
	if (-not $facts.ContainsKey('done')) { Write-Host "FAIL $kind`: the client wrote no facts"; $failed++; continue }
	Write-Host "$kind folder: $($facts['workDir'])"
	foreach ($name in $expect) {
		$ok = $facts[$name] -eq 'true'
		Write-Host ("  {0} {1} {2}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $name, $facts[$name])
		if (-not $ok) { $failed++ }
	}
	foreach ($name in $info) { Write-Host ("  INFO {0} {1}" -f $name, $facts[$name]) }
	# our exe writes its log in every folder; OTClient's release exe misses it outside Latin-1 (shown as INFO)
	if ($Exe) {
		$ok = $facts['logWritten'] -eq 'true'
		Write-Host ("  {0} logWritten {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $facts['logWritten'])
		if (-not $ok) { $failed++ }
	} else {
		Write-Host ("  INFO logWritten {0}" -f $facts['logWritten'])
	}
}
if ($failed) { Write-Host "unicode-path ($which exe): $failed failed"; exit 1 }
Write-Host "unicode-path ($which exe): all passed"
