# The players' Lunaris Client only through the release check (the release build chat, 2026-10-08; the owner's D101; the
# adversarial review's H2: build-ltc.ps1 made a stable build from client\ with no check, release-update.ps1 -Channel
# stable signed it and make-installer.ps1 packed it, as deploy/ltc/UPDATE-KEYS.md's "by hand" steps say). Checks, on
# made-up client folders in a scratch folder (nothing is built, signed or packed; no key is read):
#   - build-ltc.ps1 -Channel stable without -ReleaseList stops before it builds anything;
#   - release-update.ps1 -Channel stable stops on a client without the release check's stamp (deploy\ltc\release-stamp.ps1)
#     or whose game files changed since (one changed, one new, one gone), and goes on with a matching one (to its next
#     check: the made-up client trusts a key that exists nowhere, so nothing is ever signed);
#   - make-installer.ps1 (a release Setup) the same: no stamp, it stops; a matching one, on to its baseline check.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\release-stamp-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ltc = "$R\deploy\ltc"
$work = Join-Path $env:TEMP ("release-stamp-check-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
. "$ltc\release-stamp.ps1"

# runs a script in a fresh PowerShell; returns its exit code and its output (the thrown text included)
function Invoke-Script([string]$script, [string[]]$arguments) {
	$out = "$work\out.txt"
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"") + ($arguments | ForEach-Object { "`"$_`"" })) -RedirectStandardOutput $out -RedirectStandardError "$out.err" -NoNewWindow -PassThru
	$null = $p.Handle
	$p.WaitForExit()
	$text = ((Get-Content $out -Raw -ErrorAction SilentlyContinue) + (Get-Content "$out.err" -Raw -ErrorAction SilentlyContinue)) -replace '\s+', ' '
	return @{ Exit = $p.ExitCode; Text = $text }
}

# a made-up client folder: what release-update.ps1 and make-installer.ps1 read before they sign or pack
function New-FakeClient([string]$dir) {
	New-Item -ItemType Directory -Force "$dir\data\things\1511", "$dir\modules\client_launch" | Out-Null
	[IO.File]::WriteAllBytes("$dir\LunarisClient.exe", [byte[]](77, 90, 0, 0))
	[IO.File]::WriteAllText("$dir\init.lua", "g_app.setCompactName(`"lunarisclient`")`nLUNARIS_VERSION = `"4.1`"`nLUNARIS_BUILD = `"2026-10-08 0123abcd`"`nLUNARIS_CHANNEL = `"stable`"`n")
	# a key that exists nowhere: release-update.ps1 stops at its trust check, before it reads or signs anything
	[IO.File]::WriteAllText("$dir\modules\client_launch\keys.lua", "LunarisKeys = {`n  channel = 'stable',`n  trusted = {`n    ['nokey-x'] = { pub = '' },`n  }`n}`n")
	[IO.File]::WriteAllText("$dir\data\things\1511\catalog-content.json", '[{"type":"appearances","file":"appearances-x.dat"}]')
	[IO.File]::WriteAllText("$dir\data\things\1511\appearances-x.dat", 'appearances')
	[IO.File]::WriteAllText("$dir\data\things\1511\sprites-x.bmp.lzma", 'sprites')
}

New-Item -ItemType Directory -Force $work | Out-Null
try {
	# ---- build-ltc.ps1: a stable build needs the release list ----
	New-Item -ItemType Directory -Force "$work\emptyclient" | Out-Null
	$res = Invoke-Script "$ltc\build-ltc.ps1" @('-Out', "$work\ltc", '-LoginUrl', 'https://lunaris.test/login', '-WebsiteUrl', 'https://lunaris.test', '-Channel', 'stable', '-ClientDir', "$work\emptyclient")
	Check ($res.Exit -ne 0 -and $res.Text -match 'stable build .* -ReleaseList') "build-ltc.ps1 -Channel stable without -ReleaseList stops ($($res.Text.Substring(0, [Math]::Min(160, $res.Text.Length))))"
	Check (-not (Test-Path "$work\ltc\LunarisClient")) 'build-ltc.ps1 stopped before it made anything'
	# (a login on another computer is "stable" without -Channel)
	$res = Invoke-Script "$ltc\build-ltc.ps1" @('-Out', "$work\ltc", '-LoginUrl', 'https://lunaris.test/login', '-WebsiteUrl', 'https://lunaris.test', '-ClientDir', "$work\emptyclient")
	Check ($res.Exit -ne 0 -and $res.Text -match 'stable build .* -ReleaseList') 'build-ltc.ps1 for another computer''s login (stable by default) without -ReleaseList stops'

	# ---- release-update.ps1 -Channel stable ----
	$client = "$work\c1\LunarisClient"
	New-FakeClient $client
	$feed = "$work\feed"
	$args_ = @('-Client', $client, '-Channel', 'stable', '-Feed', $feed, '-Releases', 'none')
	$res = Invoke-Script "$ltc\release-update.ps1" $args_
	Check ($res.Exit -ne 0 -and $res.Text -match 'no release check beside') 'release-update.ps1 -Channel stable: no stamp, it stops'
	$stampFile = Write-ReleaseStamp $client "$R\deploy\release\release-list.json" "$client\data\things\1511\appearances-x.dat"
	Check ($stampFile -eq "$work\c1\LunarisClient.release-check.json") 'the stamp lies beside the client folder (not in it: never shipped)'
	$res = Invoke-Script "$ltc\release-update.ps1" $args_
	Check ($res.Exit -ne 0 -and $res.Text -match 'this client trusts nokey-x') 'release-update.ps1 -Channel stable: a matching stamp, on to its next check (the trust check; nothing signed)'
	[IO.File]::WriteAllText("$client\data\things\1511\sprites-x.bmp.lzma", 'sprites, changed')
	$res = Invoke-Script "$ltc\release-update.ps1" $args_
	Check ($res.Exit -ne 0 -and $res.Text -match 'changed since the release check \(1\): sprites-x\.bmp\.lzma \(changed\)') 'release-update.ps1: a game file changed since the check, it stops'
	[IO.File]::WriteAllText("$client\data\things\1511\sprites-x.bmp.lzma", 'sprites')
	[IO.File]::WriteAllText("$client\data\things\1511\sprites-held.bmp.lzma", 'held')
	$res = Invoke-Script "$ltc\release-update.ps1" $args_
	Check ($res.Exit -ne 0 -and $res.Text -match 'changed since the release check \(1\): sprites-held\.bmp\.lzma \(new\)') 'release-update.ps1: a game file added since the check, it stops'
	[IO.File]::Delete("$client\data\things\1511\sprites-held.bmp.lzma")
	[IO.File]::Delete("$client\data\things\1511\sprites-x.bmp.lzma")
	$res = Invoke-Script "$ltc\release-update.ps1" $args_
	Check ($res.Exit -ne 0 -and $res.Text -match 'changed since the release check \(1\): sprites-x\.bmp\.lzma \(gone\)') 'release-update.ps1: a game file gone since the check, it stops'
	Check (-not (Test-Path $feed)) 'release-update.ps1 wrote no feed'
	# the test channel needs no stamp (the owner's copy and the test builds: a key players never trust)
	[IO.File]::WriteAllText("$client\init.lua", ([IO.File]::ReadAllText("$client\init.lua") -replace 'LUNARIS_CHANNEL = "stable"', 'LUNARIS_CHANNEL = "test"'))
	[IO.File]::Delete($stampFile)
	$res = Invoke-Script "$ltc\release-update.ps1" @('-Client', $client, '-Channel', 'test', '-Feed', $feed, '-Releases', 'none')
	Check ($res.Exit -ne 0 -and $res.Text -match 'this client trusts nokey-x' -and $res.Text -notmatch 'release check') 'release-update.ps1 -Channel test: no stamp needed (on to the trust check)'

	# ---- make-installer.ps1, a release Setup ----
	$client = "$work\c2\LunarisClient"
	New-FakeClient $client
	$res = Invoke-Script "$ltc\installer\make-installer.ps1" @('-Client', $client, '-Out', "$work\setup")
	Check ($res.Exit -ne 0 -and $res.Text -match 'no release check beside') 'make-installer.ps1 (a release Setup): no stamp, it stops'
	Write-ReleaseStamp $client "$R\deploy\release\release-list.json" "$client\data\things\1511\appearances-x.dat" | Out-Null
	$res = Invoke-Script "$ltc\installer\make-installer.ps1" @('-Client', $client, '-Out', "$work\setup")
	Check ($res.Exit -ne 0 -and $res.Text -match 'no baseline in') 'make-installer.ps1: a matching stamp, on to its baseline check'
	[IO.File]::WriteAllText("$client\data\things\1511\appearances-x.dat", 'appearances, changed')
	$res = Invoke-Script "$ltc\installer\make-installer.ps1" @('-Client', $client, '-Out', "$work\setup")
	Check ($res.Exit -ne 0 -and $res.Text -match 'changed since the release check') 'make-installer.ps1: a game file changed since the check, it stops'
	Check (-not (Test-Path "$work\setup\LunarisOT-Setup.exe")) 'make-installer.ps1 made no Setup'
} finally {
	if (Test-Path $work) { cmd /c rmdir /s /q "`"$work`"" }
}
if ($failed) { Write-Host "release-stamp-check: $failed failed"; exit 1 }
Write-Host 'release-stamp-check: all passed'
