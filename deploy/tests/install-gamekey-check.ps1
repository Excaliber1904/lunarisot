# Checks deploy/linux/install.sh's "Game login key" step (deploy/tests/install-gamekey-check.sh, in the portable Git
# bash with its openssl; client launch chat, 2026-10-04). Gives it Canary's shipped OTServ key.pem (from
# _downloads\canary-src.zip, the public key every OT server shares; never printed) and a python3 stand-in (PHP), then
# checks the decimal it wrote against .NET's BigInteger.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-gamekey-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-install-gamekey"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Write-Lf "$R\deploy\tests\install-gamekey-check.sh" "$work\check.sh"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead("$R\_downloads\canary-src.zip")
try {
	$entry = $zip.Entries | Where-Object { $_.FullName -match '^[^/]+/key\.pem$' } | Select-Object -First 1
	if (-not $entry) { throw 'no key.pem in canary-src.zip' }
	[IO.Compression.ZipFileExtensions]::ExtractToFile($entry, "$work\otserv-key.pem", $true)
} finally { $zip.Dispose() }
# python3 -c '... int(hex, 16)' stand-in: the hex in $3 as a decimal (PHP, digit by digit)
$php = ("$R\tools\php\php.exe" -replace '\\', '/') -replace '^([A-Za-z]):', '/$1'
[IO.File]::WriteAllText("$work\hex2dec.php", '<?php $d = array_map("hexdec", str_split($argv[1])); $out = ""; while ($d) { $q = []; $rem = 0; foreach ($d as $x) { $cur = $rem * 16 + $x; $n = intdiv($cur, 10); $rem = $cur % 10; if ($q || $n) { $q[] = $n; } } $out = $rem . $out; $d = $q; } echo $out === "" ? "0" : $out, "\n";', (New-Object Text.UTF8Encoding $false))
[IO.File]::WriteAllText("$work\py.sh", "#!/usr/bin/env bash`n# python3 -c '<code>' <hex>: only the hex-to-decimal call install.sh makes`nexec '$php' hex2dec.php `"`$3`"`n", (New-Object Text.UTF8Encoding $false))
Push-Location $work
try {
	$out = & "$R\tools\git\bin\bash.exe" check.sh install.sh otserv-key.pem ./py.sh
	$code = $LASTEXITCODE
} finally { Pop-Location; [IO.File]::Delete("$work\otserv-key.pem") }
$out | Where-Object { $_ -notlike 'decimal-check *' } | ForEach-Object { Write-Host $_ }
$fails = @($out | Where-Object { $_ -like 'FAIL *' }).Count
$passes = @($out | Where-Object { $_ -like 'PASS *' }).Count
# the decimal install.sh wrote for the Lunaris Client is the modulus's value
Add-Type -AssemblyName System.Numerics
$dc = ($out | Where-Object { $_ -like 'decimal-check *' } | Select-Object -First 1) -split ' '
$ok = $false
if ($dc.Count -eq 3) { $ok = ([System.Numerics.BigInteger]::Parse('0' + $dc[1], 'AllowHexSpecifier')).ToString() -eq $dc[2] }
Write-Host ("{0} key.pub.txt's decimal is the modulus's value (checked with .NET BigInteger)" -f $(if ($ok) { 'PASS' } else { 'FAIL' }))
if ($ok) { $passes++ } else { $fails++ }
if ($code -ne 0 -or $fails -gt 0 -or $passes -eq 0) { Write-Host "install-gamekey-check: $passes passed, $fails failed (exit $code)"; exit 1 }
Write-Host "install-gamekey-check: $passes passed"
