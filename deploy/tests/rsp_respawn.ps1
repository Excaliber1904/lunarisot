# Respawn as in real Tibia (playtest chat C, part C3, 2026-10-14, owner D106): runs deploy\tests\rsp_respawn.lua on
# SERVER 2 with rateSpawn = 2 and the throwaway "Equip Tester" (eq_tester.php: a level-25 knight on Bot Tester 3's test
# account, played by a scripted real client, removed again at the end). It RESTARTS SERVER 2 TWICE (announce it to the
# other chats first): first with rateSpawn = 2 in server2\config.lua, its only change; then with the file's own bytes
# put back (checked by their hash, also when the test fails; setup-server2.ps1 -Sync would remake it from server 1's
# anyway). The second start also clears the test's spawns, which Canary keeps until a restart. Server 2 keeps its exe:
# to test a build, put it in server2\canary.exe first (never run.ps1's -Restart or setup-server2.ps1 -Sync: they copy
# server 1's). Start it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\rsp_respawn.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$s2 = "$R\server2"
$config = "$s2\config.lua"
$out = "$R\logs\server2\rsp-respawn-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }
function Stop-Canary2 {
	$c = Get-Canary2
	if ($c) {
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$R\scripts\send-ctrl-c.ps1" -ProcessId $c.Id
		$c | Wait-Process -Timeout 180 -ErrorAction SilentlyContinue
		if (Get-Process -Id $c.Id -ErrorAction SilentlyContinue) { throw 'server 2 did not stop within 3 minutes' }
		Write-Host "server 2 stopped (saved) at $(Get-Date -Format HH:mm:ss)"
	}
}
# starts server 2 on its own exe and config with /test enabled (as run.ps1 does, without its -Sync); returns its log
function Start-Canary2 {
	if (Get-Canary2) { throw 'server 2 is already running' }
	$env:TIBIAOT_TEST_DIR = "$R\deploy\tests" -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$R\logs\server2\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$R\logs\server2\canary-$stamp.err.log" | Out-Null
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Write-Host "server 2 online at $(Get-Date -Format HH:mm:ss) (exe $((Get-FileHash "$s2\canary.exe" -Algorithm SHA256).Hash.Substring(0, 8)), $log)"
	return $log
}

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and ($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') }).Count
if ($busy -gt 0) { throw "another test's bots are running on server 2 ($busy process(es))" }
# server2\config.lua: only its "rateSpawn = 1" line changes, byte for byte (the file is never printed: it holds passwords)
$latin1 = [Text.Encoding]::GetEncoding(28591)
$original = [IO.File]::ReadAllBytes($config)
$originalHash = (Get-FileHash $config -Algorithm SHA256).Hash
$text = $latin1.GetString($original)
$rateLine = '(?m)^rateSpawn = 1(?=\r?$)'
if ([regex]::Matches($text, $rateLine).Count -ne 1) { throw "server2\config.lua does not hold one line 'rateSpawn = 1'" }

$log = $null
$testerMade = $false
try {
	Stop-Canary2
	[IO.File]::WriteAllBytes($config, $latin1.GetBytes([regex]::Replace($text, $rateLine, 'rateSpawn = 2')))
	$log = Start-Canary2
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
	$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'

	& $php "$PSScriptRoot\eq_tester.php" --server=2 make
	if ($LASTEXITCODE -ne 0) { throw 'the tester could not be made' }
	$testerMade = $true
	try {
		$dir = "$R\logs\pr-client-2"
		New-Item -ItemType Directory -Force $dir | Out-Null
		# (an earlier test's last request, a "quit", would log the client out at once)
		foreach ($f in @('equip-tester.req', 'equip-tester.ack', 'equip-tester.req.tmp', 'equip-tester.ack.tmp')) {
			if (Test-Path "$dir\$f") { [IO.File]::Delete("$dir\$f") }
		}
		$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", '2', '120', '"@bot3:Equip Tester"' `
			-WorkingDirectory $R -RedirectStandardOutput "$out\client.txt" -RedirectStandardError "$out\client.err.txt" -WindowStyle Hidden -PassThru
		# (a server that has just started takes a while for the first login)
		for ($t = 0; -not (Select-String -Path "$out\client.txt" -Pattern ': logged in' -Quiet -ErrorAction SilentlyContinue); $t++) {
			if ($t -ge 60 -or $client.HasExited) { throw 'the tester did not log in within a minute' }
			Start-Sleep 1
		}
		Start-Sleep -Seconds 2
		$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Seconds', '75', 'rsp_respawn')
		$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\test.txt" -RedirectStandardError "$out\test.err.txt" -WindowStyle Hidden -PassThru
		$test | Wait-Process -Timeout 200 -ErrorAction SilentlyContinue
		$testLines = @(Get-Content "$out\test.txt")
		$testLines | Where-Object { $_ -match '\[test rsp_respawn\]' } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
		Check (@($testLines | Where-Object { $_ -match '\] \[test rsp_respawn\] DONE \d+ passed, 0 failed\s*$' }).Count -eq 1) 'server test rsp_respawn: DONE, 0 failed'
	} finally {
		if ($client -and -not $client.HasExited) {
			# the client logs out on its own request (pr_client.php's "quit"), so the character is saved and offline
			[IO.File]::WriteAllText("$dir\equip-tester.req.tmp", '{"n":1,"op":"quit"}')
			Move-Item -Force "$dir\equip-tester.req.tmp" "$dir\equip-tester.req"
			$client | Wait-Process -Timeout 15 -ErrorAction SilentlyContinue
			if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }
		}
	}
	# the log of this start: the list loaded, every type found, and no error
	$logLines = @(Get-Content $log)
	Check (@($logLines | Where-Object { $_ -match '\[SpawnBlocking\] \d+ monster types wait' }).Count -eq 1) ('the list loaded at the start: ' + (@($logLines | Where-Object { $_ -match '\[SpawnBlocking\]' }) -join ' | '))
	$errors = @($logLines | Where-Object { $_ -cmatch '\[error\]|\[critical\]|Lua Script Error|\[SpawnBlocking\] not found' })
	Check ($errors.Count -eq 0) "no error in server 2's log of this start ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
} finally {
	# the config's bytes first (Canary reads it only at a start, so this is safe while it runs, and holds even if the
	# stop fails); the tester is removed with server 2 stopped: a running server's key cache would write its keys back at
	# the next save (lesson L06, 2026-10-14)
	[IO.File]::WriteAllBytes($config, $original)
	Check ((Get-FileHash $config -Algorithm SHA256).Hash -eq $originalHash) "server2\config.lua as it was (its hash)"
	Stop-Canary2
	if ($testerMade) {
		& $php "$PSScriptRoot\eq_tester.php" --server=2 remove
		Check ($LASTEXITCODE -eq 0) 'the tester and its keys removed (server 2 stopped)'
	}
	$null = Start-Canary2
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'rsp_respawn: PASS'; Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "rsp_respawn: FAIL ($failed)"
Write-Host "VERDICT FAIL ($failed)"
exit 1
