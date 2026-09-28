# Applies deploy\config-settings.lua (tracked game settings, no secrets) to the local server\config.lua (git-ignored,
# holds the database password) and keeps login-server\.env SERVER_NAME equal to serverName. The VPS installer
# (deploy/linux/install.sh) applies the same file, so the live server gets exactly these values.
#
#   powershell -ExecutionPolicy Bypass -File deploy\apply-config.ps1          # apply (restart Canary afterwards)
#   powershell -ExecutionPolicy Bypass -File deploy\apply-config.ps1 -Check   # only compare; exit 1 on any difference
#
# Settings are one "key = value" per line (valid Lua); lines starting with "--" are comments. Values must fit on one
# line and must not contain | & \ or "--" (install.sh writes them with sed).
param([switch]$Check, [string]$Config, [string]$LoginEnv)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
if (-not $Config) { $Config = "$R\server\config.lua" }
if (-not $LoginEnv) { $LoginEnv = "$R\login-server\.env" }
$settingsFile = "$PSScriptRoot\config-settings.lua"
$latin1 = [Text.Encoding]::GetEncoding(28591) # byte-for-byte: config.lua has non-UTF-8 bytes in comments

function Read-Settings {
	$settings = [ordered]@{}
	$n = 0
	foreach ($line in [IO.File]::ReadAllLines($settingsFile, $latin1)) {
		$n++
		if ($line -match '^\s*(--.*)?$') { continue }
		if ($line -notmatch '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*\S)\s*$') { throw "config-settings.lua line ${n}: expected 'key = value': $line" }
		$key, $value = $Matches[1], $Matches[2]
		if ($value -match '[|&\\]' -or $value.Contains('--')) { throw "config-settings.lua line ${n}: value of $key contains | & \ or --" }
		if ($settings.Contains($key)) { throw "config-settings.lua line ${n}: $key is set twice" }
		$settings[$key] = $value
	}
	$settings
}

function Get-LuaValue([string]$line) {
	# value of a "key = value -- comment" line, without the comment (strings may contain "--")
	$v = ($line -replace '^\s*[A-Za-z_][A-Za-z0-9_]*\s*=\s*', '')
	if ($v -match '^("[^"]*")') { return $Matches[1] }
	return ($v -replace '\s*--.*$', '').Trim()
}

$settings = Read-Settings
$text = [IO.File]::ReadAllText($Config, $latin1)
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = [Collections.Generic.List[string]]($text -split "\r?\n")
if ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') { $lines.RemoveAt($lines.Count - 1) }

$differences = 0
foreach ($key in $settings.Keys) {
	$want = $settings[$key]
	$idx = -1
	for ($i = 0; $i -lt $lines.Count; $i++) {
		if ($lines[$i] -match "^$key\s*=") {
			if ($idx -ge 0) { throw "config.lua sets $key more than once (lines $($idx + 1) and $($i + 1))" }
			$idx = $i
		}
	}
	$have = if ($idx -ge 0) { Get-LuaValue $lines[$idx] } else { $null }
	if ($have -ceq $want) { continue }
	$differences++
	Write-Host ("{0,-36} {1} -> {2}" -f $key, ($(if ($null -eq $have) { '(missing)' } else { $have })), $want)
	if (-not $Check) {
		if ($idx -ge 0) { $lines[$idx] = "$key = $want" } else { $lines.Add("$key = $want") }
	}
}

# The login server refuses logins when its SERVER_NAME differs from config.lua's serverName.
$serverName = if ($settings.Contains('serverName')) { $settings['serverName'].Trim('"') } else { $null }
if ($serverName -and (Test-Path $LoginEnv)) {
	$envText = [IO.File]::ReadAllText($LoginEnv, $latin1)
	if ($envText -notmatch "(?m)^SERVER_NAME=$([regex]::Escape($serverName))\r?$") {
		$differences++
		Write-Host "login-server .env SERVER_NAME -> $serverName"
		if (-not $Check) {
			$envText = $envText -replace '(?m)^SERVER_NAME=.*?(\r?)$', "SERVER_NAME=$serverName`$1"
			[IO.File]::WriteAllText($LoginEnv, $envText, $latin1)
		}
	}
}

if ($Check) {
	if ($differences) { Write-Host "$differences setting(s) differ from deploy\config-settings.lua"; exit 1 }
	Write-Host "config.lua matches deploy\config-settings.lua ($($settings.Count) settings)"
	exit 0
}
if ($differences) {
	[IO.File]::WriteAllText($Config, ($lines -join $nl) + $nl, $latin1)
	Write-Host "Applied $differences change(s). Restart Canary (and the login server if SERVER_NAME changed)."
} else {
	Write-Host "Nothing to change ($($settings.Count) settings already applied)."
}
