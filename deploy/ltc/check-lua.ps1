# Checks our client Lua with luacheck (tools\luacheck, v1.2.0, MIT; owner-approved 2026-10-03) for names used but never
# defined (W113). That is the mistake behind two Helper bugs: a function that a later `local function` defines is a nil
# global wherever it is used above that line, and it only fails when that code runs. Syntax errors are reported too.
# OTClient's own globals are collected from a built client's Lua (every `function name(` and `name =` at the top
# level) plus the exe's bound names (g_*, UI* classes), so only names nobody defines are reported.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\check-lua.ps1 [-Client deploy\out\LunarisClient] [-Path <file or folder>]
# Exit 1 when something is found.
param([string]$Client = '', [string]$Path = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$luacheck = "$R\tools\luacheck\luacheck.exe"
if (-not (Test-Path $luacheck)) { throw "missing $luacheck (luacheck v1.2.0, github.com/lunarmodules/luacheck)" }
$root = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\LunarisClient" }
$targets = @(if ($Path) { (Resolve-Path $Path).Path } else { "$R\deploy\ltc\client" })

# every global the client defines in Lua: top-level `function a(`, `function a.b(` (a is a table defined elsewhere) and
# `a = ...` / `a, b = ...` at the start of a line (module files run at the top level, so these are globals)
$names = New-Object 'System.Collections.Generic.HashSet[string]'
$files = @(Get-ChildItem $root -Recurse -File -Filter *.lua) + @(Get-ChildItem "$R\deploy\ltc\client" -Recurse -File -Filter *.lua)
foreach ($file in $files) {
	foreach ($line in [IO.File]::ReadAllLines($file.FullName)) {
		if ($line -match '^function\s+([A-Za-z_][A-Za-z0-9_]*)') { [void]$names.Add($Matches[1]) }
		elseif ($line -match '^([A-Za-z_][A-Za-z0-9_]*(\s*,\s*[A-Za-z_][A-Za-z0-9_]*)*)\s*=[^=]') {
			foreach ($n in ($Matches[1] -split ',')) { [void]$names.Add($n.Trim()) }
		}
	}
}
# the names the exe binds for Lua: g_* singletons and UI* classes, plus the other classes and helpers it registers
$exe = Get-ChildItem $root -Filter *.exe | Select-Object -First 1
$text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($exe.FullName))
foreach ($m in [regex]::Matches($text, '\b(g_[a-z]+|UI[A-Z][A-Za-z]+)\b')) { [void]$names.Add($m.Value) }
foreach ($n in 'ProtocolGame', 'Protocol', 'ProtocolLogin', 'ProtocolHttp', 'OutputMessage', 'InputMessage', 'ThingType', 'Item',
	'Creature', 'Player', 'LocalPlayer', 'Monster', 'Npc', 'Container', 'Tile', 'Thing', 'Effect', 'Missile', 'AnimatedText',
	'StaticText', 'Outfit', 'Light', 'House', 'Town', 'Event', 'ScheduledEvent', 'Shader', 'ParticleEffect', 'Server', 'Connection',
	'Module', 'Config', 'HttpLogin', 'LoginHttp', 'jit', 'bit') { [void]$names.Add($n) }
foreach ($n in 'self', 'arg', '_G', '_ENV') { [void]$names.Remove($n) }

$config = Join-Path ([IO.Path]::GetTempPath()) "lunaris-luacheckrc-$PID.lua"
try {
	# pass 1: every name the client's Lua or ours sets as a global anywhere, also inside functions (W111), counts as
	# defined (e.g. a global set by one function and read by another, nil until then by design)
	[IO.File]::WriteAllText($config, "std = `"luajit`"`n", (New-Object Text.UTF8Encoding $false))
	$set = & $luacheck "$root\modules" $targets --config $config --only 111 --codes --no-color --formatter plain 2>&1
	foreach ($m in [regex]::Matches(($set -join "`n"), "\(W111\) setting non-standard global variable '([^']+)'")) { [void]$names.Add($m.Groups[1].Value) }
	$list = ($names | Sort-Object | ForEach-Object { '"' + $_ + '"' }) -join ', '
	[IO.File]::WriteAllText($config, "std = `"luajit`"`nread_globals = { $list }`n", (New-Object Text.UTF8Encoding $false))
	# pass 2, W113: a name read but defined nowhere; syntax errors always show
	$out = & $luacheck $targets --config $config --only 113 --codes --no-color --formatter plain 2>&1
	$code = $LASTEXITCODE
} finally {
	Remove-Item $config -Force -ErrorAction SilentlyContinue
}
$found = @($out | Where-Object { $_ -match ':\d+:\d+:' })
# a client folder whose name is not plain ASCII (C:\Users\Usuário\...): Lua's io.open and OTClient's
# g_resources.*InWorkDir reads miss its files (deploy/ltc/feasibility/unicode-path.ps1); our code goes through LunarisFS
# (lunaris_boot.lua, whose io fallback is for other systems)
if (-not $Path) {
	foreach ($hit in Get-ChildItem "$R\deploy\ltc\client" -Recurse -File -Filter *.lua | Where-Object { $_.Name -ne 'lunaris_boot.lua' } |
		Select-String -Pattern 'io\.open\s*\(|io\.lines\s*\(|g_resources\.(fileSha256InWorkDir|readFileContentsFromWorkDir|fileExistsInWorkDir)') {
		$found += "$($hit.Path.Replace("$R\", '')):$($hit.LineNumber):1: (U) not Unicode-safe, use LunarisFS: $($hit.Line.Trim())"
	}
}
if ($found.Count -gt 0) {
	$found | ForEach-Object { $_.Replace("$R\", '') }
	"$($found.Count) problem(s) (W113: used but defined nowhere; E: syntax), $($names.Count) known globals"
	exit 1
}
if ($code -gt 1) { $out; throw "luacheck failed (exit $code)" }
"lua: no undefined names or syntax errors in $($targets -join ', ') ($($names.Count) known globals)"
