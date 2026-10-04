# Checks engine fix f04 (client launch chat, 2026-10-04): Canary stops at start-up when its game login key is missing
# or broken, instead of running on the public OTServ key every OT server shares. Runs our built canary.exe (the build
# folder's, never server\canary.exe, so nothing mistakes it for the running server) in a throwaway folder with a
# minimal config.lua whose database is a closed port: it can reach neither our database nor our ports.
#   1. no key.pem          -> stops with the game key message, before the database
#   2. a broken key.pem    -> the same
#   3. a good key (made here by new-game-key.ps1, thrown away after) -> passes the key and stops at the database
#   powershell -ExecutionPolicy Bypass -File deploy\tests\gamekey-startup-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$exe = "$R\deploy\out\canary-build\canary\build\windows-release\bin\canary.exe"
if (-not (Test-Path $exe)) { throw "no built Canary at $exe (deploy\canary\build-canary.ps1)" }
$work = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-gamekey-startup'
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force $work | Out-Null
$failed = 0
function Check([bool]$ok, [string]$text) {
	if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ }
}
# port 9 (discard) is closed here: a start that got past the key could not reach any database
[IO.File]::WriteAllText("$work\config.lua", "mysqlHost = `"127.0.0.1`"`nmysqlPort = 9`nmysqlUser = `"gamekey_check`"`nmysqlPass = `"`"`nmysqlDatabase = `"gamekey_check`"`nmysqlSock = `"`"`n", (New-Object Text.UTF8Encoding $false))
[IO.File]::WriteAllText("$work\stdin.txt", '')
# -StopAt: stop the throwaway server once its log shows this text (after a failed database connection Canary tries to
# save on its way out, each query 10 times a second apart: minutes)
function Start-Canary([string]$name, [string]$StopAt = '') {
	$out = "$work\$name.out.txt"
	$p = Start-Process -FilePath $exe -WorkingDirectory $work -WindowStyle Hidden -PassThru `
		-RedirectStandardOutput $out -RedirectStandardError "$work\$name.err.txt" -RedirectStandardInput "$work\stdin.txt"
	$null = $p.Handle # (without it Windows PowerShell never learns the exit code)
	$read = { [string]((Get-Content $out -Raw -ErrorAction SilentlyContinue) + (Get-Content "$work\$name.err.txt" -Raw -ErrorAction SilentlyContinue)) }
	for ($t = 0; $t -lt 600 -and -not $p.HasExited; $t++) {
		if ($StopAt -and (& $read).Contains($StopAt)) { break }
		Start-Sleep -Milliseconds 100
	}
	$code = $null
	if ($p.HasExited) { $code = $p.ExitCode } else { $p.Kill(); $p.WaitForExit(); if (-not $StopAt) { Write-Host "  (${name}: still running after 60 s, stopped)" } }
	return [pscustomobject]@{ Code = $code; Text = (& $read) }
}
$message = 'The game login key key.pem is missing or not a 1024-bit RSA key'
try {
	$a = Start-Canary 'no-key'
	Check ($a.Text.Contains($message)) 'no key.pem: Canary stops with the game key message'
	Check ($null -ne $a.Code -and $a.Code -ne 0 -and -not $a.Text.Contains('Establishing database connection')) "... before the database, and exits with a failure (exit $($a.Code))"
	Check (-not ($a.Text -match 'standard rsa key|default key')) '... and never falls back to the OTServ key'

	[IO.File]::WriteAllText("$work\key.pem", "-----BEGIN RSA PRIVATE KEY-----`nbm90IGEga2V5`n-----END RSA PRIVATE KEY-----`n")
	$b = Start-Canary 'broken-key'
	Check ($b.Text.Contains($message)) 'a broken key.pem: Canary stops with the game key message'
	Check ($null -ne $b.Code -and $b.Code -ne 0 -and -not $b.Text.Contains('Establishing database connection')) "... before the database, and exits with a failure (exit $($b.Code))"
	Remove-Item "$work\key.pem" -Force

	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\deploy\new-game-key.ps1" -Out $work | Out-Null
	if ($LASTEXITCODE -ne 0 -or -not (Test-Path "$work\key.pem")) { throw 'new-game-key.ps1 failed' }
	$c = Start-Canary 'good-key' -StopAt 'Failed to connect to database'
	Check (-not $c.Text.Contains($message) -and $c.Text.Contains('Establishing database connection')) 'a good key: Canary passes the key and goes on to the database'
	Check ($c.Text.Contains('Failed to connect to database')) '... where the closed port stops it (the check never touches a real database)'
} finally {
	Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
if ($failed) { Write-Host "gamekey-startup-check: $failed failed"; exit 1 }
Write-Host 'gamekey-startup-check: all passed'
