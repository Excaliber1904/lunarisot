# The update signature check apart from OpenSSL's shared RSA (client launch chat, 2026-10-04;
# deploy/ltc/client/modules/client_launch/rsa.lua). OTClient keeps one OpenSSL RSA object for g_crypt, and OpenSSL keeps
# the Montgomery table of the first key that object used (RSA_FLAG_CACHE_PUBLIC; RSA_set0_key never clears it). The old
# check put our 3072-bit update key into that object, so after an update check the game login's RSA came out wrong.
# This builds a test client with our exe and the rsa_test mod and runs it twice, each time with fresh .NET keys and
# signatures (two RSA-3072 keys):
#   new  LunarisRsa.verify on good and bad signatures (a flipped bit, another message, a SHA-1 block, PSS, s = n, all
#        0xff, zero, one byte short, the other key's), then the game login's RSA (g_game.setRsa, OutputMessage:encryptRsa)
#        against .NET's numbers, a later check with the second key, and the game key again: must all hold
#   old  the check as it was: shows whether the trap is still in this exe (information, not a failure)
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\rsa-test.ps1 -Exe C:\ltcb\bin\otclient_gl_x64.exe [-NoBuild]
param([Parameter(Mandatory = $true)][string]$Exe, [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$settings = 'lunarisclient-rsa'
$out = "$R\deploy\out\rsa-test"
$client = "$out\LunarisClient"
if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\rsa_test", '-Exe', (Resolve-Path $Exe).Path)
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru
	$null = $p.Handle
	$p.WaitForExit()
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}
$mod = "$client\mods\lunaris_rsa_test"
if (-not (Test-Path "$mod\rsa_test.lua")) { throw "no rsa_test mod in $client (build without -NoBuild)" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$client\LunarisClient.exe" }) { throw 'this test client is already running' }
$results = "$env:APPDATA\lunarisot\$settings\$settings\rsa-results.txt"
$utf8 = New-Object Text.UTF8Encoding $false

function Hex([byte[]]$b) { -join ($b | ForEach-Object { $_.ToString('x2') }) }
function Big([string]$hex) { [Numerics.BigInteger]::Parse('0' + $hex, [Globalization.NumberStyles]::HexNumber) }

# two fresh keys, their signatures and the cases (want: what the check must answer)
function New-Vectors([string]$step) {
	$keys = @(); $good = @(); $cases = @()
	$sha256 = [Security.Cryptography.HashAlgorithmName]::SHA256
	$pkcs1 = [Security.Cryptography.RSASignaturePadding]::Pkcs1
	foreach ($k in 1, 2) {
		$rsa = New-Object Security.Cryptography.RSACng 3072
		$nBytes = $rsa.ExportParameters($false).Modulus
		$nHex = Hex $nBytes
		$msg = [Text.Encoding]::ASCII.GetBytes("{""rsa-test"":$k,""step"":""$step"",""at"":""$(Get-Date -Format o)""}")
		$sig = $rsa.SignData($msg, $sha256, $pkcs1)
		$flipped = [byte[]]$sig.Clone(); $flipped[200] = $flipped[200] -bxor 0x04
		$keys += [pscustomobject]@{ Hex = $nHex.ToUpperInvariant(); Decimal = (Big $nHex).ToString() }
		$good += [pscustomobject]@{ Msg = (Hex $msg); Sig = (Hex $sig) }
		$cases += @(
			@("k${k}_good", $k, (Hex $msg), (Hex $sig), 'true'),
			@("k${k}_flipped_bit", $k, (Hex $msg), (Hex $flipped), 'false'),
			@("k${k}_other_message", $k, (Hex ($msg + [byte]32)), (Hex $sig), 'false'),
			@("k${k}_sha1_block", $k, (Hex $msg), (Hex $rsa.SignData($msg, [Security.Cryptography.HashAlgorithmName]::SHA1, $pkcs1)), 'false'),
			@("k${k}_pss", $k, (Hex $msg), (Hex $rsa.SignData($msg, $sha256, [Security.Cryptography.RSASignaturePadding]::Pss)), 'false'),
			@("k${k}_s_is_n", $k, (Hex $msg), $nHex, 'false'),
			@("k${k}_all_ff", $k, (Hex $msg), ('ff' * 384), 'false'),
			@("k${k}_zero", $k, (Hex $msg), ('00' * 384), 'false'),
			@("k${k}_one_byte_short", $k, (Hex $msg), (Hex $sig).Substring(2), 'false')
		)
		$rsa.Dispose()
	}
	# each key with the other key's good signature
	$cases += , @('k1_other_key', 1, $good[1].Msg, $good[1].Sig, 'false')
	$cases += , @('k2_other_key', 2, $good[0].Msg, $good[0].Sig, 'false')
	$lua = New-Object Text.StringBuilder
	[void]$lua.AppendLine("-- written by rsa-test.ps1 for one run (throwaway keys)")
	[void]$lua.AppendLine("LunarisRsaVectors = { step = '$step', keys = {")
	foreach ($key in $keys) { [void]$lua.AppendLine("  { hex = '$($key.Hex)', decimal = '$($key.Decimal)' },") }
	[void]$lua.AppendLine('}, good = {')
	foreach ($g in $good) { [void]$lua.AppendLine("  { msg = '$($g.Msg)', sig = '$($g.Sig)' },") }
	[void]$lua.AppendLine('}, cases = {')
	foreach ($c in $cases) { [void]$lua.AppendLine("  { name = '$($c[0])', key = $($c[1]), msg = '$($c[2])', sig = '$($c[3])', want = $($c[4]) },") }
	[void]$lua.AppendLine('} }')
	[IO.File]::WriteAllText("$mod\vectors.lua", $lua.ToString(), $utf8)
	return $cases
}

function Invoke-Step([string]$step) {
	$cases = New-Vectors $step
	if (Test-Path -LiteralPath $results) { Remove-Item -LiteralPath $results -Force }
	$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
	if (-not $c.WaitForExit(120000)) { $c.Kill(); throw "the client did not finish the '$step' step in 2 minutes" }
	$facts = @{}
	if (Test-Path -LiteralPath $results) {
		foreach ($line in [IO.File]::ReadAllLines($results)) { if ($line -match '^(\S+) (.*)$') { $facts[$Matches[1]] = $Matches[2] } }
	}
	return @{ Facts = $facts; Cases = $cases }
}

# the game key's answer for its test block (0x00, then 'L'), worked out by .NET
function Get-GameExpected([string]$decimal) {
	$n = [Numerics.BigInteger]::Parse($decimal)
	$size = [int][Math]::Ceiling([Numerics.BigInteger]::Log($n, 2) / 8)
	$block = Big ('00' + ('4c' * ($size - 1)))
	$e = [Numerics.BigInteger]::ModPow($block, 65537, $n)
	$hex = $e.ToString('x').TrimStart('0')
	return $hex.PadLeft($size * 2, '0')
}

$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

# --- the check as it is now
$run = Invoke-Step 'new'
$f = $run.Facts
Check ($f['done'] -eq '1') 'new: the client ran the step and closed'
if ($f['error']) { Write-Host "  error: $($f['error'])" }
Check ($f['api'] -eq 'present') 'new: LunarisRsa.verify is there'
foreach ($c in $run.Cases) {
	$got = "$($f["case_$($c[0])"])" -split ' '
	Check ($got[0] -eq $c[4]) ("new: {0} -> {1} (want {2}; {3} ms)" -f $c[0], $got[0], $c[4], $got[1])
}
$expected = Get-GameExpected $f['game_n']
Check ($f['game1'] -eq $expected) 'new: the game login''s RSA after an update check is right (.NET''s number)'
Check ($f['later'] -eq 'true') 'new: a later update check, after the game key was used, is still right'
Check ($f['game2'] -eq $expected) 'new: the game login''s RSA after that is still right'
$ms = "$($f['ms'])" -split ' '
Check ($ms.Count -eq 2 -and [int]$ms[0] -lt 2000 -and [int]$ms[1] -lt 1000) ("new: time of one check: {0} ms with a new key, {1} ms after (LuaJIT {2})" -f $ms[0], $ms[1], $f['jit'])

# --- the check as it was (information: is OpenSSL's trap still in this exe?)
$old = Invoke-Step 'old'
$o = $old.Facts
Check ($o['done'] -eq '1') 'old: the client ran the step and closed'
$oldExpected = Get-GameExpected $o['game_n']
Write-Host ("INFO old way: first update check {0}; the game login's RSA after it {1}; a second key's check {2}" -f $o['old_first'],
	$(if ($o['old_game'] -eq $oldExpected) { 'right (the trap did not show in this exe)' } elseif ("$($o['old_game'])" -like 'refused:*') { "refused ($($o['old_game']))" } else { 'WRONG (the trap is still there: the reason for rsa.lua)' }), $o['old_second'])

if ($failed) { Write-Host "rsa-test: $failed failed"; exit 1 }
Write-Host 'rsa-test: all passed'
