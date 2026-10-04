# Makes LunarisOT's own game-login key (client launch chat, 2026-10-04; brief Security 10): a 1024-bit RSA key (the
# size the 15.11 protocol and Canary need), e = 65537, made with Windows' own .NET (no download). Canary's key.pem was
# the public OTServ key every OT server shares, so anyone holding it could read a recorded game login.
#   powershell -ExecutionPolicy Bypass -File deploy\new-game-key.ps1 [-Out server] [-Replace]
# Writes, in -Out (default server\, git-ignored):
#   key.pem      the private key, PKCS#1 PEM (what Canary reads), readable by this Windows user only
#   key.pub.pem  the public half, SPKI PEM (the PHP test tools read it)
#   key.pub.txt  the public half for the clients: hex= (the Standard Client), decimal= (the Lunaris Client), fingerprint=
# -Replace keeps the old key.pem beside it as key.pem.old-<time> (every client built for the old key stops entering the
# game). Prints only the fingerprint, never the key. The VPS makes its own key at install (deploy/linux/install.sh).
param([string]$Out = '', [switch]$Replace)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
if (-not $Out) { $Out = "$R\server" }
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
Add-Type -AssemblyName System.Numerics

function DerLen([int]$n) {
	if ($n -lt 128) { return , [byte[]]@($n) }
	if ($n -lt 256) { return , [byte[]]@(0x81, $n) }
	return , [byte[]]@(0x82, ($n -shr 8), ($n -band 0xFF))
}
function DerTlv([byte]$tag, [byte[]]$v) { return , [byte[]](@($tag) + (DerLen $v.Length) + $v) }
# an unsigned big-endian integer as DER: leading zeros dropped, a 0 byte added when the top bit is set
function DerInt([byte[]]$be) {
	$i = 0
	while ($i -lt $be.Length - 1 -and $be[$i] -eq 0) { $i++ }
	$v = [byte[]]$be[$i..($be.Length - 1)]
	if ($v[0] -ge 0x80) { $v = [byte[]](@(0) + $v) }
	return (DerTlv 0x02 $v)
}
function Pem([string]$label, [byte[]]$der) {
	$b = [Convert]::ToBase64String($der)
	$lines = for ($i = 0; $i -lt $b.Length; $i += 64) { $b.Substring($i, [Math]::Min(64, $b.Length - $i)) }
	return "-----BEGIN $label-----`n" + ($lines -join "`n") + "`n-----END $label-----`n"
}

$keyPath = Join-Path $Out 'key.pem'
if ((Test-Path $keyPath) -and -not $Replace) { throw "$keyPath exists (-Replace: every client built for the old key stops entering the game)" }

$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider(1024)
$rsa.PersistKeyInCsp = $false
try {
	$k = $rsa.ExportParameters($true)
	if ($k.Modulus.Length -ne 128 -or $k.Modulus[0] -lt 0x80) { throw 'not a 1024-bit modulus' }
	if ([BitConverter]::ToString($k.Exponent) -ne '01-00-01') { throw 'the exponent is not 65537' }
	# PKCS#1 RSAPrivateKey: version, n, e, d, p, q, d mod (p-1), d mod (q-1), q^-1 mod p
	$body = [byte[]]@()
	foreach ($x in @([byte[]]@(0), $k.Modulus, $k.Exponent, $k.D, $k.P, $k.Q, $k.DP, $k.DQ, $k.InverseQ)) { $body += (DerInt $x) }
	$private = DerTlv 0x30 $body
	# SubjectPublicKeyInfo: rsaEncryption, then the RSAPublicKey (n, e) as a BIT STRING
	$rsaPub = DerTlv 0x30 ([byte[]]((DerInt $k.Modulus) + (DerInt $k.Exponent)))
	$algId = [byte[]](0x30, 0x0D, 0x06, 0x09, 0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x01, 0x01, 0x05, 0x00)
	$spki = DerTlv 0x30 ([byte[]]($algId + (DerTlv 0x03 ([byte[]](@(0) + $rsaPub)))))
	$hex = ($k.Modulus | ForEach-Object { $_.ToString('X2') }) -join ''
	$le = [byte[]]$k.Modulus.Clone()
	[Array]::Reverse($le)
	$dec = (New-Object System.Numerics.BigInteger (, [byte[]]($le + [byte]0))).ToString()
	$fp = (([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($hex)) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 16)
	# a self-check before anything is written: a raw RSA round trip as Canary and the clients do it (no padding)
	$n = New-Object System.Numerics.BigInteger (, [byte[]]($le + [byte]0))
	$dle = [byte[]]$k.D.Clone(); [Array]::Reverse($dle)
	$d = New-Object System.Numerics.BigInteger (, [byte[]]($dle + [byte]0))
	$m = [System.Numerics.BigInteger]::Parse('123456789012345678901234567890')
	$c = [System.Numerics.BigInteger]::ModPow($m, 65537, $n)
	if ([System.Numerics.BigInteger]::ModPow($c, $d, $n) -ne $m) { throw 'the new key failed its round-trip check' }

	New-Item -ItemType Directory -Force $Out | Out-Null
	if (Test-Path $keyPath) { Copy-Item $keyPath ("$keyPath.old-" + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
	[IO.File]::WriteAllText($keyPath, (Pem 'RSA PRIVATE KEY' $private), [Text.Encoding]::ASCII)
	# only this Windows user may read the private key (Canary runs as this user)
	& icacls $keyPath /inheritance:r /grant:r "${env:USERNAME}:(R,W)" | Out-Null
	if ($LASTEXITCODE -ne 0) { throw "icacls failed on $keyPath" }
	[IO.File]::WriteAllText((Join-Path $Out 'key.pub.pem'), (Pem 'PUBLIC KEY' $spki), [Text.Encoding]::ASCII)
	[IO.File]::WriteAllText((Join-Path $Out 'key.pub.txt'), "hex=$hex`ndecimal=$dec`nfingerprint=$fp`n", [Text.Encoding]::ASCII)
	"New game key, fingerprint $fp. Restart Canary, then give the clients its public half: deploy\patch-standard-client.ps1 (the Standard Client) and deploy\ltc\build-ltc.ps1 (the Lunaris Client; a local build reads server\key.pub.txt)."
} finally {
	$rsa.Clear()
}
