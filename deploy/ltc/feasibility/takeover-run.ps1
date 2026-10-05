# The spare key taking over, with our own tools (security review, 2026-10-04: the takeover was possible in a client,
# but not with the release tools). On the test channel, with a throwaway spare "test-b" made for the run and deleted
# after it:
#   1. a client built to trust test and test-b (build-ltc.ps1 -Trust), its baseline signed with test
#   2. the takeover: the same client built to trust test-b alone, released with -Key test-b (release-update.ps1); the
#      first client takes it (its update check, a restart) and now trusts test-b alone
#   3. a release signed with the old key (test) afterwards: that client refuses it
# The feed is served on its own port by PHP's built-in server (not the update suite's 8099).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\takeover-run.ps1 -Exe C:\ltcb\bin\otclient_gl_x64.exe
param([Parameter(Mandatory = $true)][string]$Exe, [int]$Port = 8097)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$ltc = "$R\deploy\ltc"
$work = "$R\deploy\out\takeover-test"
$feed = "$work\feed"
$client = "$work\client\LunarisClient"
$settings = 'lunarisclient-takeover'
$keyDir = Join-Path $env:USERPROFILE 'LunarisOT-signing\update-keys'
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Invoke-Tool([string]$script, [string[]]$arguments, [string]$name) {
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script) + $arguments) -RedirectStandardOutput "$work\$name.txt" -RedirectStandardError "$work\$name.err.txt" -WindowStyle Hidden -PassThru
	$null = $p.Handle
	$p.WaitForExit()
	if ($p.ExitCode -ne 0) { Get-Content "$work\$name.txt", "$work\$name.err.txt" -ErrorAction SilentlyContinue | Select-Object -Last 8 | ForEach-Object { Write-Host "  $_" }; throw "$name failed" }
}
function Get-Trusted([string]$folder) {
	return @([regex]::Matches([IO.File]::ReadAllText("$folder\modules\client_launch\keys.lua"), "\['([a-z0-9-]+)'\] = \{") | ForEach-Object { $_.Groups[1].Value })
}
function Get-InstalledKey {
	$inst = [IO.File]::ReadAllText("$client\.lunaris-update\installed.json") | ConvertFrom-Json
	return $inst.envelope.key
}
# the client: started, left to check and update (a restart included), then closed; its log back
function Invoke-Client([int]$seconds = 25) {
	$log = "$client\$settings.log"
	if (Test-Path $log) { Remove-Item $log -Force }
	$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
	Start-Sleep -Seconds $seconds
	# (after a restart the running client is another process: every one of this folder goes)
	Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$client\LunarisClient.exe" } | ForEach-Object { [void]$_.CloseMainWindow(); if (-not $_.WaitForExit(8000)) { $_.Kill() } }
	$text = ''
	foreach ($f in "$client\$settings.previous.log", $log) { if (Test-Path $f) { $text += [IO.File]::ReadAllText($f) } }
	return $text
}

if (Test-Path "$keyDir\test-b.key") { throw 'a test-b key exists already: a run left it (delete test-b.key and test-b.pub.txt in the keys folder)' }
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force $work, $feed | Out-Null
$server = $null
try {
	# the throwaway spare
	Invoke-Tool "$ltc\new-update-key.ps1" @('-Name', 'test-b') 'key'
	$url = "http://127.0.0.1:$Port/"
	# 1. the client trusting test and test-b, baselined with a release signed by test
	Invoke-Tool "$ltc\build-ltc.ps1" @('-Out', "$work\client", '-SettingsName', $settings, '-Channel', 'test', '-UpdateUrl', $url, '-Trust', 'test,test-b', '-Exe', $Exe) 'build-1'
	Check ((Compare-Object (Get-Trusted $client) @('test', 'test-b')) -eq $null) "1: the client trusts test and test-b ($((Get-Trusted $client) -join ', '))"
	Invoke-Tool "$ltc\release-update.ps1" @('-Client', $client, '-Channel', 'test', '-Feed', $feed, '-Baseline', '-Releases', 'none') 'release-1'
	Check ((Get-InstalledKey) -eq 'test') '1: its baseline is signed with test'
	# (a copy of this version, which trusts test: step 3 signs an old-key release from it)
	& robocopy $client "$work\old\LunarisClient" /E /NFL /NDL /NJH /NJS /NP | Out-Null
	$server = Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList '-S', "127.0.0.1:$Port", '-t', "`"$feed`"" -WindowStyle Hidden -PassThru -RedirectStandardOutput "$work\php.out.txt" -RedirectStandardError "$work\php.err.txt"
	Start-Sleep -Seconds 1
	# 2. the takeover: the next version trusts test-b alone and is signed with test-b
	Invoke-Tool "$ltc\build-ltc.ps1" @('-Out', "$work\next", '-SettingsName', $settings, '-Channel', 'test', '-UpdateUrl', $url, '-Trust', 'test-b', '-Exe', $Exe) 'build-2'
	Check ((Compare-Object (Get-Trusted "$work\next\LunarisClient") @('test-b')) -eq $null) '2: the next version trusts test-b alone'
	Invoke-Tool "$ltc\release-update.ps1" @('-Client', "$work\next\LunarisClient", '-Channel', 'test', '-Feed', $feed, '-Key', 'test-b', '-Releases', 'none') 'release-2'
	$release = [IO.File]::ReadAllText("$feed\test\release.json") | ConvertFrom-Json
	Check ($release.key -eq 'test-b') '2: the feed''s release is signed with test-b (release-update.ps1 -Key)'
	$log = Invoke-Client 30
	Check ((Get-InstalledKey) -eq 'test-b' -and ((Compare-Object (Get-Trusted $client) @('test-b')) -eq $null)) '2: the client took it: its release is signed with test-b and it trusts test-b alone now'
	Check ($log.Contains('modules loaded')) '2: and it plays'
	# 3. a release signed with the old key afterwards (made from the old version, which trusts it): refused
	Invoke-Tool "$ltc\release-update.ps1" @('-Client', "$work\old\LunarisClient", '-Channel', 'test', '-Feed', $feed, '-Key', 'test', '-Releases', 'none') 'release-3'
	$log = Invoke-Client 20
	Check ($log.Contains('signed with a key this client does not trust (test)')) '3: a release signed with the old key is refused'
	Check ((Get-InstalledKey) -eq 'test-b') '3: nothing changed (its release is still the one signed with test-b)'
	# the tools' own checks: a release signed with a key the client does not trust is refused before it is published
	$p = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$ltc\release-update.ps1", '-Client', $client, '-Channel', 'test', '-Feed', "$work\feed-x", '-Key', 'test' -RedirectStandardOutput "$work\release-x.txt" -RedirectStandardError "$work\release-x.err.txt" -WindowStyle Hidden -PassThru
	$null = $p.Handle; $p.WaitForExit()
	Check ($p.ExitCode -ne 0 -and ((Get-Content "$work\release-x.err.txt", "$work\release-x.txt" -Raw -ErrorAction SilentlyContinue) -join '').Contains('this client trusts test-b, not test')) 'the release step refuses a key the client does not trust'
} finally {
	if ($server -and -not $server.HasExited) { $server.Kill() }
	Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$work\*" } | Stop-Process -Force
	# the throwaway spare goes
	foreach ($f in "$keyDir\test-b.key", "$keyDir\test-b.pub.txt") { if (Test-Path $f) { Remove-Item $f -Force } }
	Get-ChildItem $keyDir -Filter 'test-b.key.old-*' -ErrorAction SilentlyContinue | Remove-Item -Force
}
if ($failed) { Write-Host "takeover-run: $failed failed"; exit 1 }
Write-Host 'takeover-run: all passed'
