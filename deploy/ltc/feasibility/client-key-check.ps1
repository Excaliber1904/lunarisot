# Stops a test runner before it starts a Lunaris Client that cannot log in on this PC. Since our own game login key
# (2026-10-04, the client launch chat: engine f04, server\key.pem) a client must carry its public half in
# modules\gamelib\const.lua (OTSERV_RSA; deploy\ltc\build-ltc.ps1 writes it from server\key.pub.txt at build time). A
# client built before that, or for another key, never logs in ("RSA Decrypt Failed" in Canary's log) and a suite would
# fail minutes later without saying why (the wheel and Helper suites' clients did, VIP engine findings chat 2026-10-05).
# In a runner whose client enters the game, before anything else (dot-sourced; it throws on a mismatch, naming the build
# line that makes the client again: its folder's parent as -Out and its settings name; or the runner's own text):
#   . "$PSScriptRoot\client-key-check.ps1"
#   Assert-ClientGameKey $client
# Used by wheel-run, forge-run, helper-run, options-game-run and run.ps1. Not needed where the client never enters the
# game (login-run stops at the character list; flicker-check, launch-preview, launch-probe, update-run and takeover-run
# stay before it) or where the runner builds its client from the current sources (reports-run, rsa-test, net-test,
# exe-facts, lua-error, unicode-path, dpapi-test).
# By hand (exit code 1 on a mismatch):
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\client-key-check.ps1 -Client deploy\out\wheel\LunarisClient
# Prints only fingerprints (the first 16 hex digits of the SHA-256 of the key's hex, as deploy\new-game-key.ps1 makes
# them), never a key. No param() block: a dot-sourced script's parameters would become variables of the runner (its own
# $Client: PowerShell names ignore case), so the by-hand -Client is read from $args.

# the fingerprint of a key given as its decimal modulus (deploy\new-game-key.ps1: SHA-256 of the 256 upper-case hex digits)
function Get-GameKeyFingerprint([string]$decimal) {
	$bytes = [System.Numerics.BigInteger]::Parse($decimal).ToByteArray() # little-endian, maybe a 0 sign byte on top
	$length = $bytes.Length
	while ($length -gt 1 -and $bytes[$length - 1] -eq 0) { $length-- }
	$big = [byte[]]$bytes[0..($length - 1)]
	[Array]::Reverse($big)
	$hex = ($big | ForEach-Object { $_.ToString('X2') }) -join ''
	(([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($hex)) | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 16)
}

function Assert-ClientGameKey([string]$Client, [string]$Rebuild = '') {
	$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
	$keyFile = "$repo\server\key.pub.txt"
	if (-not (Test-Path $keyFile)) {
		Write-Warning "no $keyFile : the game key of this client is not checked (the server then has no key of its own)"
		return
	}
	$ours = @{}
	foreach ($line in Get-Content $keyFile) { if ($line -match '^(\w+)=(.+)$') { $ours[$Matches[1]] = $Matches[2].Trim() } }
	if ($ours.decimal -notmatch '^\d{300,310}$') { throw "$keyFile has no decimal= line" }
	$const = Join-Path $Client 'modules\gamelib\const.lua'
	if (-not (Test-Path $const)) { throw "no $const : not a Lunaris Client folder" }
	# OTSERV_RSA = '<digits>' (ours) or '<digits>' .. '<digits>' .. (OTClient's public OTServ key, over several lines)
	$m = [regex]::Match([IO.File]::ReadAllText($const), "OTSERV_RSA\s*=\s*('\d+'(?:\s*\.\.\s*'\d+')*)")
	if (-not $m.Success) { throw "$const : no OTSERV_RSA line" }
	$theirs = -join ([regex]::Matches($m.Groups[1].Value, '\d+') | ForEach-Object { $_.Value })
	if ($theirs -ceq $ours.decimal) {
		Write-Host "game key OK: the client carries this server's key $($ours.fingerprint)"
		return
	}
	$what = if ($theirs.StartsWith('1091201329673994292788609605089955415282375029027981291234687579')) { 'the public OTServ key every OT server shares' } else { "key $(Get-GameKeyFingerprint $theirs)" }
	if (-not $Rebuild) {
		# the build line that made this client: its folder's parent as -Out (a full path) and its settings name (init.lua's
		# compact name; a -TestMods build needs its -TestMods again)
		$settings = [regex]::Match([IO.File]::ReadAllText((Join-Path $Client 'init.lua')), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
		$Rebuild = "powershell -ExecutionPolicy Bypass -File deploy\ltc\build-ltc.ps1 -Out $(Split-Path -Parent $Client) -SettingsName $settings"
	}
	throw ("This test client carries another game key (built before our own key?): rebuild it with $Rebuild`n" +
		"  client: $Client ($what); this server: key $($ours.fingerprint) (server\key.pub.txt)")
}

if ($MyInvocation.InvocationName -ne '.' -and $args.Count -ge 2 -and $args[0] -eq '-Client') {
	try {
		Assert-ClientGameKey (Resolve-Path $args[1]).Path
	} catch {
		Write-Host $_.Exception.Message
		exit 1
	}
}
