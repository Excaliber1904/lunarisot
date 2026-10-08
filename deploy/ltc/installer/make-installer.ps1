# Builds the Lunaris Client's Setup (deploy/ltc/installer/LunarisOT.iss, Inno Setup 6.7.3 in tools\innosetup) from a
# built client folder (client launch chat, 2026-10-04; brief E; owner D74: one per-user Setup.exe, signed with D72).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\installer\make-installer.ps1 [-Client <folder>] [-Test] [-Out <folder>]
# A release Setup packs the release client only (settings name lunarisclient, a committed build without test mods); a
# test Setup (-Test) packs a test build only and installs as "LunarisOT Test" in its own folder with its own id, so it
# never touches a real install or the players' settings. The icon is our moon (data/images/clienticon.png), made into
# lunarisot.ico here the first time. Output: <Out>\LunarisOT[-Test]-Setup.exe, its SHA-256 and Inno's log.
param([string]$Client = '', [switch]$Test, [string]$Out = '')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
if (-not $Client) { $Client = "$R\deploy\out\LunarisClient\LunarisClient" }
if (-not $Out) { $Out = "$R\deploy\out\installer" }
$Client = (Resolve-Path $Client).Path
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
if (-not (Test-Path "$Client\LunarisClient.exe")) { throw "no Lunaris Client at $Client" }
$init = [IO.File]::ReadAllText("$Client\init.lua")
$compact = [regex]::Match($init, 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
$version = [regex]::Match($init, 'LUNARIS_VERSION = "([^"]*)"').Groups[1].Value
$build = [regex]::Match($init, 'LUNARIS_BUILD = "([^"]*)"').Groups[1].Value
if (-not $compact) { throw "no settings name in $Client\init.lua" }
if ($Test) {
	if ($compact -eq 'lunarisclient') { throw '-Test packs a test build only (build-ltc.ps1 -SettingsName ...): this one uses the players'' settings' }
} else {
	if ($compact -ne 'lunarisclient') { throw "a release Setup packs the release client (settings name lunarisclient, not $compact)" }
	if ($build -match '\+' -or $build -match ' test') { throw "a release Setup packs a committed build without test mods (this one is '$build')" }
	# only game files the release check passed, unchanged since (the release build chat, 2026-10-08; the owner's D101;
	# deploy\ltc\release-stamp.ps1)
	. "$R\deploy\ltc\release-stamp.ps1"
	$stamp = Assert-ReleaseStamp $Client
	"release check: the game files are those the check passed (list sha256 $($stamp.listSha256.Substring(0, 12))...)"
}
# the package's baseline (release-update.ps1 -Baseline): what this Setup holds, so the first update check after it knows
# (security review, 2026-10-04: a Setup without one, over a newer install, left that install's newer baseline over
# older files). Each file of the baseline's lists must be in the folder, with its size and SHA-256.
$baseline = "$Client\.lunaris-update\installed.json"
if (Test-Path $baseline) {
	$payload = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(([IO.File]::ReadAllText($baseline) | ConvertFrom-Json).envelope.payload)) | ConvertFrom-Json
	$sha = [Security.Cryptography.SHA256]::Create()
	$checked = 0
	foreach ($list in $payload.lists.PSObject.Properties) {
		$listFile = "$Client\.lunaris-update\lists\$($list.Value.sha256).json"
		if (-not (Test-Path $listFile)) { throw "the baseline's list $($list.Name) is missing: run release-update.ps1 -Baseline on this folder again" }
		foreach ($e in ([IO.File]::ReadAllText($listFile) | ConvertFrom-Json).files) {
			$file = Join-Path $Client ($e.p -replace '/', '\')
			if (-not [IO.File]::Exists($file) -or (New-Object IO.FileInfo $file).Length -ne $e.s) { throw "$($e.p) is not the baseline's (missing or another size): run release-update.ps1 -Baseline on this folder again" }
			$stream = [IO.File]::OpenRead($file)
			try { $h = ($sha.ComputeHash($stream) | ForEach-Object { $_.ToString('x2') }) -join '' } finally { $stream.Dispose() }
			if ($h -ne $e.h) { throw "$($e.p) is not the baseline's (another SHA-256): run release-update.ps1 -Baseline on this folder again" }
			$checked++
		}
	}
	"baseline: serial $($payload.serial), $checked files as listed"
} elseif ($Test) {
	Write-Warning 'no baseline in this test client (release-update.ps1 -Baseline): the installed copy compares every file at its first update check'
} else {
	throw "no baseline in $Client (release-update.ps1 -Channel stable -Baseline): a release Setup must carry it"
}

# our moon as the Setup's icon (make-icon.ps1, the first time)
$ico = "$PSScriptRoot\lunarisot.ico"
if (-not (Test-Path $ico)) { & "$PSScriptRoot\make-icon.ps1" -Out $ico }

New-Item -ItemType Directory -Force $Out | Out-Null
$iscc = "$R\tools\innosetup\ISCC.exe"
if (-not (Test-Path $iscc)) { throw "missing $iscc (Inno Setup 6.7.3)" }
$appVersion = "$version ($build)"
$arguments = @('/Q', "/DSourceDir=$Client", "/DAppVersion=$appVersion", "/DOutputDir=$Out", "/DSettingsName=$compact")
if ($Test) { $arguments += '/DTest' }
$arguments += "$PSScriptRoot\LunarisOT.iss"
$log = "$Out\inno.log"
$p = Start-Process -FilePath $iscc -ArgumentList ($arguments | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -RedirectStandardOutput $log -RedirectStandardError "$log.err" -NoNewWindow -Wait -PassThru
if ($p.ExitCode -ne 0) { Get-Content $log, "$log.err" -ErrorAction SilentlyContinue | Select-Object -Last 20; throw "Inno Setup failed (exit $($p.ExitCode), $log)" }
$setup = "$Out\$(if ($Test) { 'LunarisOT-Test-Setup' } else { 'LunarisOT-Setup' }).exe"
$sha = (Get-FileHash $setup -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText("$setup.sha256", "$sha  $(Split-Path -Leaf $setup)`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1:N1} MB, sha256 {2} (version {3})" -f $setup, ((Get-Item $setup).Length / 1MB), $sha, $appVersion
