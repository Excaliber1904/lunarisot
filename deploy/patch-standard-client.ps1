# Puts LunarisOT's own game-login key into the Standard Client (CipSoft's 15.11 client in our package; client launch
# chat, 2026-10-04, brief Security 10). Its bin\client.exe holds the game key as one NUL-terminated string of 256
# upper-case hex digits; our package's copy holds the public OTServ key every OT server shares. This replaces it, in
# place and at the same length, with ours (key.pub.txt's hex= line, from deploy\new-game-key.ps1 or the VPS).
#   powershell -ExecutionPolicy Bypass -File deploy\patch-standard-client.ps1 -Exe client\bin\client.exe -KeyFile server\key.pub.txt
#   ... -Restore     puts the OTServ key back (the original stays beside it as client.exe.otkey)
# Refuses unless exactly one known key is found (the OTServ key, or any earlier key of ours); checks the result.
# CipSoft's signature on this exe is already broken by our package's other patches, so nothing is lost.
param([Parameter(Mandatory = $true)][string]$Exe, [string]$KeyFile = '', [switch]$Restore)
$ErrorActionPreference = 'Stop'
$OT = '9B646903B45B07AC956568D87353BD7165139DD7940703B03E6DD079399661B4A837AA60561D7CCB9452FA0080594909882AB5BCA58A1A1B35F8B1059B72B1212611C6152AD3DBB3CFBEE7ADC142A75D3D75971509C321C5C24A5BD51FD460F01B4E15BEB0DE1930528A5D3F15C1E3CBF5C401D6777E10ACAAB33DBE8D5B7FF5'
$Exe = (Resolve-Path $Exe).Path
if ($Restore) {
	$new = $OT
} else {
	if (-not $KeyFile) { throw '-KeyFile <key.pub.txt> is needed (or -Restore)' }
	$new = ((Get-Content $KeyFile) | Where-Object { $_ -like 'hex=*' } | Select-Object -First 1) -replace '^hex=', ''
}
if ($new -cnotmatch '^[0-9A-F]{256}$') { throw 'the key must be 256 upper-case hex digits (a 1024-bit modulus)' }

$bytes = [IO.File]::ReadAllBytes($Exe)
# one character per byte, so an index is a file offset
$text = [Text.Encoding]::GetEncoding(28591).GetString($bytes)
# the key field: 256 upper-case hex digits with a NUL on each side
$hits = [regex]::Matches($text, "(?<=\x00)[0-9A-F]{256}(?=\x00)")
if ($hits.Count -ne 1) { throw "client.exe: expected exactly one 256-digit key field, found $($hits.Count)" }
$at = $hits[0].Index
$old = $hits[0].Value
if ($old -ceq $new) { "client.exe already holds this key (offset 0x{0:X})" -f $at; return }
if ($old -cne $OT -and -not $Restore -and $old -cne $new) { Write-Warning ("replacing an earlier non-OTServ key at 0x{0:X}" -f $at) }
$original = "$Exe.otkey"
if (-not (Test-Path $original) -and $old -ceq $OT) { Copy-Item $Exe $original }
[Array]::Copy([Text.Encoding]::ASCII.GetBytes($new), 0, $bytes, $at, 256)
[IO.File]::WriteAllBytes($Exe, $bytes)
$check = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($Exe), $at, 256)
if ($check -cne $new) { throw 'the key did not go in' }
"client.exe: the game key at 0x{0:X} is now {1}" -f $at, $(if ($Restore) { 'the OTServ key again' } else { 'ours' })
