# Backs up the Lunaris Client's update signing keys (deploy\ltc\new-update-key.ps1) into ONE portable file protected
# by a passphrase you choose (client launch chat, 2026-10-04). The keys on this PC are protected by Windows for your
# user only, so a dead PC would lose them: keep this file on a USB stick (and the passphrase in your password manager).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\backup-update-keys.ps1 -Out E:\LunarisOT-update-keys.lunbak [-RemoveOffline]
#       asks for the passphrase twice; -RemoveOffline then deletes the spares (update-keys\offline: stable-b, and any
#       newer spare such as stable-c) from this PC once the backup reads back, so their private halves exist only offline.
#       Every key in update-keys and update-keys\offline goes into the backup.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\backup-update-keys.ps1 -Restore E:\LunarisOT-update-keys.lunbak [-Name stable-a]
#       puts keys back on a PC (all, or one), protected for that PC's user again
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\backup-update-keys.ps1 -SelfTest
#       checks the backup and restore with a throwaway key in a temp folder (no real key is touched)
# The file: AES-256-CBC, HMAC-SHA256 over it, keys from PBKDF2-SHA256 (600,000 rounds) of the passphrase. Nothing is
# printed but names and fingerprints.
param([string]$Out = '', [string]$Restore = '', [string]$Name = '', [switch]$RemoveOffline, [switch]$SelfTest, [string]$KeyDir = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security
if (-not $KeyDir) { $KeyDir = Join-Path $env:USERPROFILE 'LunarisOT-signing\update-keys' }
# every key made by new-update-key.ps1 (stable-a, stable-b, a later spare such as stable-c, test), here or in offline\
$names = @(@(Get-ChildItem $KeyDir -Filter *.key -ErrorAction SilentlyContinue) + @(Get-ChildItem (Join-Path $KeyDir 'offline') -Filter *.key -ErrorAction SilentlyContinue) |
	ForEach-Object { $_.BaseName } | Where-Object { $_ -match '^(stable-[a-z]|test(-[a-z])?)$' } | Sort-Object -Unique)
$iterations = 600000

function Get-KeyFile([string]$dir, [string]$n) {
	foreach ($candidate in (Join-Path $dir "$n.key"), (Join-Path $dir "offline\$n.key")) { if (Test-Path $candidate) { return $candidate } }
	return $null
}
function Unprotect-Key([string]$file, [string]$n) {
	$entropy = [Text.Encoding]::UTF8.GetBytes("LunarisOT update key $n")
	return [System.Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($file), $entropy, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
}
function Protect-Key([byte[]]$blob, [string]$n) {
	$entropy = [Text.Encoding]::UTF8.GetBytes("LunarisOT update key $n")
	return [System.Security.Cryptography.ProtectedData]::Protect($blob, $entropy, [System.Security.Cryptography.DataProtectionScope]::CurrentUser)
}
function Get-Fingerprint([byte[]]$blob) {
	$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
	$rsa.PersistKeyInCsp = $false
	try {
		$rsa.ImportCspBlob($blob)
		$hex = ($rsa.ExportParameters($false).Modulus | ForEach-Object { $_.ToString('X2') }) -join ''
		return (([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($hex)) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 16)
	} finally { $rsa.Clear() }
}
function Derive([byte[]]$passphrase, [byte[]]$salt) {
	$kdf = New-Object System.Security.Cryptography.Rfc2898DeriveBytes($passphrase, $salt, $iterations, [System.Security.Cryptography.HashAlgorithmName]::SHA256)
	try { return , $kdf.GetBytes(64) } finally { $kdf.Dispose() }
}
function Protect-Backup([hashtable]$blobs, [byte[]]$passphrase) {
	$salt = New-Object byte[] 16; $iv = New-Object byte[] 16
	$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create(); $rng.GetBytes($salt); $rng.GetBytes($iv); $rng.Dispose()
	$keys = Derive $passphrase $salt
	$plain = [Text.Encoding]::UTF8.GetBytes((@{ keys = @($blobs.Keys | ForEach-Object { @{ name = $_; blob = [Convert]::ToBase64String($blobs[$_]) } }) } | ConvertTo-Json -Depth 4 -Compress))
	$aes = [System.Security.Cryptography.Aes]::Create()
	try {
		$aes.Key = [byte[]]$keys[0..31]; $aes.IV = $iv; $aes.Mode = 'CBC'; $aes.Padding = 'PKCS7'
		$enc = $aes.CreateEncryptor().TransformFinalBlock($plain, 0, $plain.Length)
	} finally { $aes.Dispose(); [Array]::Clear($plain, 0, $plain.Length) }
	$hmac = New-Object System.Security.Cryptography.HMACSHA256 (, [byte[]]$keys[32..63])
	$mac = $hmac.ComputeHash([byte[]]($iv + $enc)); $hmac.Dispose()
	return (@{ format = 'lunarisot-update-keys-backup-1'; kdf = 'pbkdf2-sha256'; iterations = $iterations; salt = [Convert]::ToBase64String($salt); iv = [Convert]::ToBase64String($iv); data = [Convert]::ToBase64String($enc); mac = [Convert]::ToBase64String($mac) } | ConvertTo-Json)
}
function Unprotect-Backup([string]$text, [byte[]]$passphrase) {
	$b = $text | ConvertFrom-Json
	if ($b.format -ne 'lunarisot-update-keys-backup-1') { throw 'not a LunarisOT update key backup' }
	$keys = Derive $passphrase ([Convert]::FromBase64String($b.salt))
	$iv = [Convert]::FromBase64String($b.iv); $enc = [Convert]::FromBase64String($b.data)
	$hmac = New-Object System.Security.Cryptography.HMACSHA256 (, [byte[]]$keys[32..63])
	$mac = $hmac.ComputeHash([byte[]]($iv + $enc)); $hmac.Dispose()
	if ([Convert]::ToBase64String($mac) -ne $b.mac) { throw 'wrong passphrase, or the file is damaged' }
	$aes = [System.Security.Cryptography.Aes]::Create()
	try {
		$aes.Key = [byte[]]$keys[0..31]; $aes.IV = $iv; $aes.Mode = 'CBC'; $aes.Padding = 'PKCS7'
		$plain = $aes.CreateDecryptor().TransformFinalBlock($enc, 0, $enc.Length)
	} finally { $aes.Dispose() }
	$result = @{}
	foreach ($k in ([Text.Encoding]::UTF8.GetString($plain) | ConvertFrom-Json).keys) { $result[$k.name] = [Convert]::FromBase64String($k.blob) }
	[Array]::Clear($plain, 0, $plain.Length)
	return $result
}
function Read-Passphrase([string]$prompt) {
	$secure = Read-Host -AsSecureString $prompt
	$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
	try { return [Text.Encoding]::UTF8.GetBytes([Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}

if ($SelfTest) {
	# a throwaway key, a random passphrase, a temp folder: back up, restore, compare
	$tmp = Join-Path ([IO.Path]::GetTempPath()) "lunaris-keybackup-selftest-$PID"
	New-Item -ItemType Directory -Force $tmp | Out-Null
	try {
		$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider(3072); $rsa.PersistKeyInCsp = $false
		$blob = $rsa.ExportCspBlob($true); $rsa.Clear()
		$pass = New-Object byte[] 24; $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create(); $rng.GetBytes($pass); $rng.Dispose()
		$file = Protect-Backup @{ 'test' = $blob } $pass
		$back = Unprotect-Backup $file $pass
		$same = [Convert]::ToBase64String($back['test']) -eq [Convert]::ToBase64String($blob)
		$wrongRefused = $false
		try { Unprotect-Backup $file ([Text.Encoding]::UTF8.GetBytes('wrong')) | Out-Null } catch { $wrongRefused = $_.Exception.Message -like 'wrong passphrase*' }
		$tampered = ($file | ConvertFrom-Json); $d = [Convert]::FromBase64String($tampered.data); $d[5] = $d[5] -bxor 1; $tampered.data = [Convert]::ToBase64String($d)
		$tamperRefused = $false
		try { Unprotect-Backup ($tampered | ConvertTo-Json) $pass | Out-Null } catch { $tamperRefused = $true }
		$dpapi = [Convert]::ToBase64String((Unprotect-Key ((Join-Path $tmp 'test.key') | ForEach-Object { [IO.File]::WriteAllBytes($_, (Protect-Key $blob 'test')); $_ }) 'test')) -eq [Convert]::ToBase64String($blob)
		"self-test: backup reads back $same; wrong passphrase refused $wrongRefused; a changed byte refused $tamperRefused; DPAPI round trip $dpapi"
		if (-not ($same -and $wrongRefused -and $tamperRefused -and $dpapi)) { exit 1 }
		return
	} finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

if ($Restore) {
	$pass = Read-Passphrase 'Passphrase of the backup'
	$blobs = Unprotect-Backup ([IO.File]::ReadAllText($Restore)) $pass
	[Array]::Clear($pass, 0, $pass.Length)
	New-Item -ItemType Directory -Force $KeyDir | Out-Null
	foreach ($n in $blobs.Keys) {
		if ($Name -and $n -ne $Name) { continue }
		$file = Join-Path $KeyDir "$n.key"
		if (Test-Path $file) { Copy-Item $file ("$file.old-" + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
		[IO.File]::WriteAllBytes($file, (Protect-Key $blobs[$n] $n))
		"restored $n (fingerprint $(Get-Fingerprint $blobs[$n]))"
	}
	return
}

if (-not $Out) { throw '-Out <file on a USB stick> (or -Restore <file>, or -SelfTest)' }
$blobs = @{}
foreach ($n in $names) {
	$file = Get-KeyFile $KeyDir $n
	if ($file) { $blobs[$n] = Unprotect-Key $file $n }
}
if ($blobs.Count -eq 0) { throw "no update keys in $KeyDir" }
$pass = Read-Passphrase 'A passphrase for the backup (keep it in your password manager)'
$again = Read-Passphrase 'The same passphrase again'
if ([Convert]::ToBase64String($pass) -ne [Convert]::ToBase64String($again)) { throw 'the two passphrases differ: nothing written' }
if ($pass.Length -lt 12) { throw 'use at least 12 characters: nothing written' }
$text = Protect-Backup $blobs $pass
[IO.File]::WriteAllText($Out, $text, (New-Object Text.UTF8Encoding $false))
# read it back before anything is removed
$check = Unprotect-Backup ([IO.File]::ReadAllText($Out)) $pass
[Array]::Clear($pass, 0, $pass.Length); [Array]::Clear($again, 0, $again.Length)
foreach ($n in $blobs.Keys) {
	if ([Convert]::ToBase64String($check[$n]) -ne [Convert]::ToBase64String($blobs[$n])) { throw "the backup of $n does not read back: nothing removed" }
	"backed up $n (fingerprint $(Get-Fingerprint $blobs[$n]))"
}
if ($RemoveOffline) {
	foreach ($spare in Get-ChildItem (Join-Path $KeyDir 'offline') -Filter *.key -ErrorAction SilentlyContinue) {
		if ($blobs.ContainsKey($spare.BaseName)) {
			Remove-Item $spare.FullName -Force
			"removed the spare $($spare.BaseName) from this PC: it now exists only in the backup"
		}
	}
}
"Backup written to $Out. Keep it offline; restore with -Restore."
