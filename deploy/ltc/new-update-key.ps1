# Makes a signing key for the Lunaris Client's updates (client launch chat, 2026-10-04; brief Security 1-2): RSA-3072,
# e = 65537, PKCS#1 v1.5 with SHA-256, made with Windows' own .NET (no download). The release step signs every update
# feed with it on this PC; the clients check the signature before they trust anything (a hacked website or VPS cannot
# push an update).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\new-update-key.ps1 -Name stable-a|stable-b|stable-c|...|test [-Offline] [-Replace]
# The keys:
#   stable-a  signs the players' updates (stays on this PC)
#   stable-b  the spare: its public half is in every client; its private half goes OFFLINE (a USB stick, with
#             deploy\ltc\backup-update-keys.ps1), and replaces stable-a by a signed update if stable-a is ever lost
#   stable-c  (and on) the next spare once stable-b has taken over (-Offline: its private half goes to offline\ too).
#             The takeover: restore stable-b (backup-update-keys.ps1 -Restore -Name stable-b), make stable-c -Offline,
#             build with -Trust stable-b,stable-c, release with -Key stable-b (release-update.ps1); deploy/ltc/
#             UPDATE-KEYS.md has the steps
#   test      signs the test channel (the owner's copy and our test builds); players' clients never trust it
# Writes, in %USERPROFILE%\LunarisOT-signing\update-keys\ (never in git, never on the VPS or the website):
#   <name>.key       the private key, protected with Windows' DPAPI for this Windows user (useless anywhere else; the
#                    backup script makes the portable, passphrase-protected copy); stable-b's goes to offline\
#   <name>.pub.txt   the public half: hex=, decimal=, fingerprint= (the clients' keys file is built from these)
# Prints only the fingerprint, never the key.
param([Parameter(Mandatory = $true)][ValidatePattern('^(stable-[a-z]|test(-[a-z])?)$')][string]$Name, [switch]$Replace, [switch]$Offline)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
Add-Type -AssemblyName System.Numerics
$dir = Join-Path $env:USERPROFILE 'LunarisOT-signing\update-keys'
$Offline = $Offline -or $Name -eq 'stable-b'
$keyDir = if ($Offline) { Join-Path $dir 'offline' } else { $dir }
New-Item -ItemType Directory -Force $keyDir | Out-Null
$keyFile = Join-Path $keyDir "$Name.key"
$pubFile = Join-Path $dir "$Name.pub.txt"
if (((Test-Path $keyFile) -or (Test-Path $pubFile)) -and -not $Replace) {
	throw "$Name exists already (-Replace makes a new one: every client that trusts the old key must get a signed update with the new public half first)"
}

$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider(3072)
$rsa.PersistKeyInCsp = $false
try {
	$k = $rsa.ExportParameters($true)
	if ($k.Modulus.Length -ne 384 -or $k.Modulus[0] -lt 0x80) { throw 'not a 3072-bit modulus' }
	if ([BitConverter]::ToString($k.Exponent) -ne '01-00-01') { throw 'the exponent is not 65537' }
	# a self-check before anything is written: sign and verify a message the way the release step and the clients do
	$probe = [Text.Encoding]::UTF8.GetBytes("LunarisOT update key self-check $Name")
	$cng = New-Object System.Security.Cryptography.RSACng
	try {
		$cng.ImportParameters($k)
		$sig = $cng.SignData($probe, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
		if ($sig.Length -ne 384 -or -not $cng.VerifyData($probe, $sig, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)) {
			throw 'the new key failed its sign-and-verify check'
		}
	} finally { $cng.Dispose() }

	$hex = ($k.Modulus | ForEach-Object { $_.ToString('X2') }) -join ''
	$le = [byte[]]$k.Modulus.Clone()
	[Array]::Reverse($le)
	$dec = (New-Object System.Numerics.BigInteger (, [byte[]]($le + [byte]0))).ToString()
	$fp = (([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($hex)) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 16)

	# the private key: the CSP blob, protected with DPAPI (this Windows user only) and a name-bound entropy
	$blob = $rsa.ExportCspBlob($true)
	$entropy = [Text.Encoding]::UTF8.GetBytes("LunarisOT update key $Name")
	$protected = [System.Security.Cryptography.ProtectedData]::Protect($blob, $entropy, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
	[Array]::Clear($blob, 0, $blob.Length)
	if (Test-Path $keyFile) { Copy-Item $keyFile ("$keyFile.old-" + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
	[IO.File]::WriteAllBytes($keyFile, $protected)
	& icacls $keyFile /inheritance:r /grant:r "${env:USERNAME}:(R,W)" | Out-Null
	if ($LASTEXITCODE -ne 0) { throw "icacls failed on $keyFile" }
	[IO.File]::WriteAllText($pubFile, "name=$Name`nhex=$hex`ndecimal=$dec`nfingerprint=$fp`n", [Text.Encoding]::ASCII)
	$where = if ($Offline) { ' (the private half is in update-keys\offline: move it to a USB stick with deploy\ltc\backup-update-keys.ps1, then delete it here)' } else { '' }
	"Made update signing key $Name, fingerprint $fp$where"
} finally {
	$rsa.Clear()
}
