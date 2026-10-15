# Engine chat M's tests of the upstream fixes it ported (2026-10-15; deploy/ENGINE-NEXT-CHAT-PROMPT.md part G), on
# SERVER 2 with its throwaway "Gold Tester" (em_tester.php; Bot Tester 3's test account) logged in as a real game client
# (pr_client.php). Canary must already run with /test enabled. Start it with Start-Process and output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\upstream_ports.ps1 [-Parts 4149,4150]
# The parts:
#   4149  00-upstream-4149 (opentibiabr/canary#4149): a VIP group rename for a group the account does not have no longer
#         brings the server down (u4149_vip_rename). On a build without it server 2 CRASHES: this runner then starts it
#         again with the exe it has (no sync) and fails the part. Announce it to the other chats when testing a build
#         without the fix.
#   4150  00-upstream-4150 (opentibiabr/canary#4150): a login on a square where 9 rats stand (u4150_crowded_setup)
#         ends in the game (the client got its own appear), and u4150_crowded_check takes the rats away.
# The tester and its keys are removed at the end (also when a part fails).
param([string]$Parts = '4149,4150')
$ErrorActionPreference = 'Stop'
$Server = 2
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$s2 = "$R\server2"
$logDir = "$R\logs\server2"
$out = "$R\logs\upstream-ports-$(Get-Date -Format 'yyyyMMdd-HHmmss')-server2"
New-Item -ItemType Directory -Force $out | Out-Null
$wanted = @($Parts -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and $_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s' }).Count
if ($busy -gt 0) { throw "another test's bots are running on server 2 ($busy process(es))" }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'
$dir = "$R\logs\pr-client-$Server"
New-Item -ItemType Directory -Force $dir | Out-Null

function Get-Canary2 { Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$s2\canary.exe" } | Select-Object -First 1 }

# one server test through run.ps1 (never piped: Start-Process with output files); its lines printed, its verdict checked
function Invoke-ServerTest([string]$name, [int]$seconds) {
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"", '-Server', '2', '-Seconds', "$seconds", $name)
	$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -WindowStyle Hidden -PassThru
	$test | Wait-Process -Timeout ($seconds + 120) -ErrorAction SilentlyContinue
	$lines = @(Get-Content "$out\$name.txt" -ErrorAction SilentlyContinue)
	$lines | Where-Object { $_ -match "\[test $name\]" } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($lines | Where-Object { $_ -match "\[test $name\] DONE \d+ passed, 0 failed\s*$" }).Count -eq 1) "server test ${name}: DONE, 0 failed"
	$errors = @($lines | Where-Object { $_ -cmatch '\[error\]|\[critical\]|Lua Script Error' -and $_ -notmatch '\[test ' })
	Check ($errors.Count -eq 0) "no error in the server log during $name ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.Substring(0, [Math]::Min(300, $_.Length)))" }
}

function Start-Client([string]$label, [int]$seconds) {
	foreach ($f in @('gold-tester.req', 'gold-tester.ack', 'gold-tester.req.tmp', 'gold-tester.ack.tmp')) {
		if (Test-Path "$dir\$f") { [IO.File]::Delete("$dir\$f") }
	}
	$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", "$seconds", '"@bot3:Gold Tester"' `
		-WorkingDirectory $R -RedirectStandardOutput "$out\client-$label.txt" -RedirectStandardError "$out\client-$label.err.txt" -WindowStyle Hidden -PassThru
	for ($i = 0; $i -lt 30 -and -not $client.HasExited -and -not (Select-String -Path "$out\client-$label.txt" -Pattern 'logged in' -Quiet -ErrorAction SilentlyContinue); $i++) {
		Start-Sleep -Seconds 1
	}
	$in = [bool](Select-String -Path "$out\client-$label.txt" -Pattern 'Gold Tester: logged in' -Quiet -ErrorAction SilentlyContinue)
	Check $in "the tester's client logged in ($label)"
	if ($in) { Start-Sleep -Seconds 3 } # (the client waits 2 s after its login before it reads requests)
	return $client
}

function Stop-Client($client, [string]$label, [bool]$quit = $true) {
	if ($quit -and -not $client.HasExited) { [IO.File]::WriteAllText("$dir\gold-tester.req", '{"n":1000000,"op":"quit"}') }
	$client | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
	if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }
	Write-Host "--- client ($label) ---"
	Get-Content "$out\client-$label.txt", "$out\client-$label.err.txt" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $_" }
}

# server 2 started again as run.ps1 does but without its -Sync (the exe it has), after a crash
function Start-Canary2 {
	if (Get-Canary2) { return }
	$env:TIBIAOT_TEST_DIR = $PSScriptRoot -replace '\\', '/'
	$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
	$log = "$logDir\canary-$stamp.log"
	Start-Process -FilePath "$s2\canary.exe" -WorkingDirectory $s2 -WindowStyle Minimized -RedirectStandardOutput $log -RedirectStandardError "$logDir\canary-$stamp.err.log" | Out-Null
	for ($t = 0; -not (Test-Path $log) -or -not (Select-String -Path $log -Pattern 'server online' -Quiet); $t++) {
		if ($t -ge 300) { throw 'server 2 did not come online within 5 minutes' }
		Start-Sleep 1
	}
	Start-Sleep 3
	Write-Host "server 2 online again ($log)"
}

if (-not (Get-Canary2)) { throw 'server 2 must be running (with /test)' }
Write-Host "server 2 exe sha256 $((Get-FileHash "$s2\canary.exe").Hash.Substring(0, 8))"
& $php "$PSScriptRoot\em_tester.php" "--server=$Server" make
if ($LASTEXITCODE -ne 0) { throw 'the tester could not be made' }
$client = $null
try {
	if ($wanted -contains '4149') {
		$client = Start-Client 'vip' 120
		Invoke-ServerTest 'u4149_vip_rename' 20
		$alive = [bool](Get-Canary2)
		Check $alive 'server 2 still runs after the rename of an unknown VIP group'
		Stop-Client $client 'vip' $alive
		$client = $null
		if (-not $alive) { Start-Canary2 }
		Start-Sleep -Seconds 5 # the tester's logout save
	}
	if ($wanted -contains '4150') {
		Invoke-ServerTest 'u4150_crowded_setup' 20
		$client = Start-Client 'crowded' 120
		Invoke-ServerTest 'u4150_crowded_check' 20
		Stop-Client $client 'crowded'
		$client = $null
	}
} finally {
	if ($client) { Stop-Client $client 'last' }
	Start-Sleep -Seconds 5 # the tester's logout save
	if (Get-Canary2) {
		# its keys through the engine first (lesson L06), then the character
		Invoke-ServerTest 'em_tester_keys' 15
	} else {
		Check $false 'server 2 runs for the cleanup'
	}
	& $php "$PSScriptRoot\em_tester.php" "--server=$Server" remove
	Check ($LASTEXITCODE -eq 0) 'the tester and its keys removed'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
