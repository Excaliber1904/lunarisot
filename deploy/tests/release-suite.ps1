# The release build's tests (the release build chat, 2026-10-07; the owner's D101; CLAUDE.md 4: every test in a runner):
#   powershell -ExecutionPolicy Bypass -File deploy\tests\release-suite.ps1 [-Quick] [-Live]
#   1. tools\boss-sprites' Go tests (release, release-check, and the rest of the tool; offline, GOPROXY=off);
#   2. deploy\tests\release_datapack_test.php: the release's server files, their check and the minimap's areas;
#   3. deploy\tests\install-release-check.ps1: install.sh moves held files out on a re-run, turns custom maps on;
#   4. deploy\tests\release-stamp-check.ps1: the players' Lunaris Client only through the release check (build-ltc.ps1,
#      release-update.ps1 -Channel stable, make-installer.ps1);
#   4b. deploy\tests\p4_downloads_page.php: the website's Downloads page offers the Lunaris Client only, with its real
#      size and checksum (playtest chat B, 2026-10-14: D104); needs the website, writes probe files into website\files\
#      and removes them;
#   5. deploy\tests\release-build-run.ps1: the whole bundle and the client package from scratch copies (several
#      minutes; -Quick leaves it out);
#   6. -Live (and not -Quick): the release server and a release client on it, from step 5's kept output: release-server-
#      run.ps1 -Setup, -Start, -Test (deploy\tests\rel_release_server.lua), release-client-run.ps1 (the Market, the
#      Cyclopedia, a hunt in the Hall of Phases), then -Drop. It makes and drops the scratch database lunaris_test_release
#      and uses ports 7371/7372, 8388/9390: ask the owner first (CLAUDE.md 2: a database), and tell the busy chats.
# Their mutation checks (tools\boss-sprites\mutation-check.php, deploy\release\mutation-check.php) run after a check or
# its test changes: they take longer and are not part of this suite. Exit code 1 on a failure.
param([switch]$Quick, [switch]$Live)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$failed = 0
function Report([string]$name, [int]$code) {
	if ($code -ne 0) { Write-Host "FAIL $name"; $script:failed++ } else { Write-Host "PASS $name" }
}
# a script in a fresh PowerShell, its output straight to this console (never through a pipe: the release server's Canary
# would inherit it, release-server-run.ps1); its exit code
function Invoke-Ps([string]$script, [string[]]$arguments = @()) {
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"") + ($arguments | ForEach-Object { "`"$_`"" })) -NoNewWindow -PassThru
	# (Windows PowerShell gives no ExitCode unless the process handle was taken while it ran)
	$null = $p.Handle
	$p.WaitForExit()
	return $p.ExitCode
}
$saved = @{}
foreach ($name in 'GOPATH', 'GOCACHE', 'GOPROXY', 'GOFLAGS', 'GOTOOLCHAIN') { $saved[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
$env:GOPATH = "$R\tools\gopath"; $env:GOCACHE = "$R\tools\gocache"; $env:GOPROXY = 'off'; $env:GOFLAGS = '-mod=mod'; $env:GOTOOLCHAIN = 'local'
Push-Location "$R\tools\boss-sprites"
try {
	& "$R\tools\go\bin\go.exe" test -count=1 ./...
	Report 'tools\boss-sprites go test' $LASTEXITCODE
} finally {
	Pop-Location
	foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name, $saved[$name], 'Process') }
}
& "$R\tools\php\php.exe" "$R\deploy\tests\release_datapack_test.php"
Report 'deploy\tests\release_datapack_test.php' $LASTEXITCODE
Report 'deploy\tests\install-release-check.ps1' (Invoke-Ps "$R\deploy\tests\install-release-check.ps1")
Report 'deploy\tests\release-stamp-check.ps1' (Invoke-Ps "$R\deploy\tests\release-stamp-check.ps1")
& "$R\tools\php\php.exe" "$R\deploy\tests\p4_downloads_page.php"
Report 'deploy\tests\p4_downloads_page.php' $LASTEXITCODE
if (-not $Quick) {
	$runArgs = if ($Live) { @('-Keep') } else { @() }
	$code = Invoke-Ps "$R\deploy\tests\release-build-run.ps1" $runArgs
	Report 'deploy\tests\release-build-run.ps1' $code
	if ($Live -and $code -eq 0) {
		$run = "$R\deploy\out\release-chat\run"
		$bundle = "$run\x\bundle\tibiaot-bundle"
		$files = @(Get-ChildItem "$run\tree\deploy\out" -Directory -Filter 'build-*' | Sort-Object Name | Select-Object -Last 1 | ForEach-Object { "$($_.FullName)\release" })
		$server = "$R\deploy\tests\release-server-run.ps1"
		try {
			Report 'release-server-run.ps1 -Setup' (Invoke-Ps $server @('-Setup', '-Bundle', $bundle))
			Report 'release-server-run.ps1 -Start' (Invoke-Ps $server @('-Start'))
			Report 'release-server-run.ps1 -Test' (Invoke-Ps $server @('-Test'))
			Report 'release-client-run.ps1' (Invoke-Ps "$R\deploy\tests\release-client-run.ps1" @('-ReleaseFiles', $files[0], '-Rebuild'))
		} finally {
			Report 'release-server-run.ps1 -Drop' (Invoke-Ps $server @('-Drop'))
		}
	}
}
if ($failed) { Write-Host "release-suite: $failed failed"; exit 1 }
Write-Host 'release-suite: all passed'
