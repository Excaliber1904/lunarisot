# Engine chat M's gold and item tests (2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A): makes the throwaway
# level-25 knight "Gold Tester" on Bot Tester 3's account (em_tester.php), logs it in as a real game client
# (pr_client.php), runs the server tests below, then removes the tester and its keys (also when a test fails), as
# playtest chat C's eq_moves.ps1 does. Canary must already run with /test enabled. Start it with Start-Process and
# output files, never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\em_gold.ps1 [-Server 2] [-Parts em01,em02]
# The parts (all by default, in this order):
#   em01  em01_add_stack (m01, finding (101)): a stack that only partly fits never loses its rest
#   em04  em04_inner_bags (m04, finding (120)): a full main backpack no longer hides its bags
#   em05  em05_store_floor (m05, the reward wall chat's finding (11)): a Store item stays in the inbox, the depot and its
#         owner's house
#   em07  em07_moved_event (m07, playtest chat C's finding (146)): the moved-item event only after a move that happened
#   em14  em14_send_back (m14, quest lane 2's finding (145)): a player who holds an arrow key against a send-back gate
#         is always sent back (the teleport guard), at three walking speeds
#   em15  em15_from_position (m15, m14's review): a gate sends a player back to the square it came from, also when the
#         player dragged its own character onto it or levitated onto it
#   em17  em17_market_refusal (m17, S2's finding (9)): the Market says "This item cannot be traded on the Market." to a
#         browse and an offer of an item it does not trade, and logs no [error]
#   em18  em18_no_weapon_stats (m18, the quality review's (15)): the Cyclopedia's character stats of a player without a
#         weapon log no [error]
#   em23  em23_shop_storage (m23, P0-D's finding (79)): an NPC's shop entry gated by a storage is not sold to a player
#         below it (a changed client's buy request)
#   em25  em25_reflect_cap (m25, engine chat K's finding (5); D110): a creature that reflects both elements of an imbued
#         hit returns at most the cap, 1% of the attacker's maximum health
#   em27  em27_teleport_send_back (m27, finding (189)): a send-back gate that is a teleport item with a destination always
#         sends a fast player back (the teleport guard), still once per step (its T2's refused teleport is allowed)
#   em09  em09_offline_exiva (m09, C4's finding (15); m11): an offline save keeps a player's Exiva settings and
#         conditions, and a relog reads the settings as they were written (run while the tester is online, and again
#         after its last logout)
#   em02  em02_change (m02, finding (110)): a payment's change is given once, what does not fit goes to the bank; then the
#         tester logs out and in again for em02_relog (the change survives the save)
param([ValidateSet(1, 2)][int]$Server = 2, [string]$Parts = 'em01,em04,em05,em07,em14,em15,em17,em18,em23,em25,em27,em09,em02')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\em-gold-$(Get-Date -Format 'yyyyMMdd-HHmmss')$(if ($Server -eq 2) { '-server2' })"
New-Item -ItemType Directory -Force $out | Out-Null
$wanted = @($Parts -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}

$busy = @(Get-CimInstance Win32_Process -Filter "Name = 'php.exe'" | Where-Object { ($_.CommandLine -like '*setup\bot.php*' -or $_.CommandLine -like '*pr_client.php*') -and (($_.CommandLine -match '\s7272(\s|$)|pr_client\.php"?\s+2\s') -eq ($Server -eq 2)) }).Count
if ($busy -gt 0) { throw "another test's bots are running on server $Server ($busy process(es))" }
if ($Server -eq 2) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\server2\setup-server2.ps1" -StartLogin
	if ($LASTEXITCODE -ne 0) { throw "server 2's login server did not start" }
	$env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login'
}
$dir = "$R\logs\pr-client-$Server"
New-Item -ItemType Directory -Force $dir | Out-Null

# one server test through run.ps1 (never piped: Start-Process with output files); its lines printed, its verdict checked;
# $allowed: the [error] lines the test causes on purpose (patterns)
function Invoke-ServerTest([string]$name, [int]$seconds, [string]$label = '', [string[]]$allowed = @()) {
	$runArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\run.ps1`"")
	if ($Server -eq 2) { $runArgs += '-Server', '2' }
	$runArgs += '-Seconds', "$seconds", $name
	$file = "$out\$name$label"
	$test = Start-Process powershell.exe -ArgumentList $runArgs -WorkingDirectory $R -RedirectStandardOutput "$file.txt" -RedirectStandardError "$file.err.txt" -WindowStyle Hidden -PassThru
	$test | Wait-Process -Timeout ($seconds + 120) -ErrorAction SilentlyContinue
	$lines = @(Get-Content "$file.txt" -ErrorAction SilentlyContinue)
	$lines | Where-Object { $_ -match "\[test $name\]" } | ForEach-Object { Write-Host ($_ -replace '^\[[^\]]+\] \[info\] ', '') }
	Check (@($lines | Where-Object { $_ -match "\[test $name\] DONE \d+ passed, 0 failed\s*$" }).Count -eq 1) "server test ${name}: DONE, 0 failed"
	$errors = @($lines | Where-Object { $_ -cmatch '\[error\]|\[critical\]|Lua Script Error' -and $_ -notmatch '\[test ' })
	$meant = @($errors | Where-Object { $line = $_; @($allowed | Where-Object { $line -match $_ }).Count -gt 0 })
	if ($meant) { Write-Host "  error lines it causes on purpose: $($meant.Count)" } # (no bracketed level here: the engine suite reads this output and fails on one)
	$errors = @($errors | Where-Object { $meant -notcontains $_ })
	Check ($errors.Count -eq 0) "no error in the server log during $name ($($errors.Count))"
	$errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $_" }
}

function Start-Client([string]$label, [int]$seconds) {
	foreach ($f in @('gold-tester.req', 'gold-tester.ack', 'gold-tester.req.tmp', 'gold-tester.ack.tmp')) {
		if (Test-Path "$dir\$f") { [IO.File]::Delete("$dir\$f") }
	}
	$client = Start-Process -FilePath $php -ArgumentList "`"$PSScriptRoot\pr_client.php`"", "$Server", "$seconds", '"@bot3:Gold Tester"' `
		-WorkingDirectory $R -RedirectStandardOutput "$out\client-$label.txt" -RedirectStandardError "$out\client-$label.err.txt" -WindowStyle Hidden -PassThru
	for ($i = 0; $i -lt 30 -and -not (Select-String -Path "$out\client-$label.txt" -Pattern 'logged in' -Quiet -ErrorAction SilentlyContinue); $i++) {
		Start-Sleep -Seconds 1
	}
	Check (Select-String -Path "$out\client-$label.txt" -Pattern 'Gold Tester: logged in' -Quiet -ErrorAction SilentlyContinue) "the tester's client logged in ($label)"
	Start-Sleep -Seconds 3 # (the client waits 2 s after its login before it reads requests)
	return $client
}

function Stop-Client($client, [string]$label) {
	$client | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
	if (-not $client.HasExited) { Stop-Process -Id $client.Id -Force }
	Write-Host "--- client ($label) ---"
	Get-Content "$out\client-$label.txt" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $_" }
}

& $php "$PSScriptRoot\em_tester.php" "--server=$Server" make
if ($LASTEXITCODE -ne 0) { throw 'the tester could not be made' }
try {
	# (the client's lifetime covers every part: 300 s ended mid-em14 once em14 and em15 were added, 2026-10-15)
	$client = Start-Client 'first' 1200
	if ($wanted -contains 'em01') {
		Invoke-ServerTest 'em01_add_stack' 60
	}
	if ($wanted -contains 'em04') {
		Invoke-ServerTest 'em04_inner_bags' 60
	}
	if ($wanted -contains 'em05') {
		Invoke-ServerTest 'em05_store_floor' 60
	}
	if ($wanted -contains 'em07') {
		Invoke-ServerTest 'em07_moved_event' 40
	}
	if ($wanted -contains 'em14') {
		# (G4 and G5 make the guard refuse a teleport each, on purpose)
		Invoke-ServerTest 'em14_send_back' 150 '' @('\[Game::internalTeleport\] - Blocked rate-limited teleport for creature Gold Tester at position')
	}
	if ($wanted -contains 'em15') {
		Invoke-ServerTest 'em15_from_position' 60
	}
	if ($wanted -contains 'em17') {
		Invoke-ServerTest 'em17_market_refusal' 30
	}
	if ($wanted -contains 'em18') {
		Invoke-ServerTest 'em18_no_weapon_stats' 20
	}
	if ($wanted -contains 'em23') {
		Invoke-ServerTest 'em23_shop_storage' 30
	}
	if ($wanted -contains 'em25') {
		Invoke-ServerTest 'em25_reflect_cap' 60
	}
	if ($wanted -contains 'em27') {
		Invoke-ServerTest 'em27_teleport_send_back' 90 '' @('\[Game::internalTeleport\] - Blocked rate-limited teleport for creature Gold Tester at position')
	}
	if ($wanted -contains 'em09') {
		Invoke-ServerTest 'em09_offline_exiva' 20 '-online' # (its second run, offline, comes after the logout)
	}
	if ($wanted -contains 'em02') {
		# (its last step logs the tester out: the save the relog checks)
		Invoke-ServerTest 'em02_change' 120
		Stop-Client $client 'first'
		Start-Sleep -Seconds 3
		$client = Start-Client 'relog' 120
		Invoke-ServerTest 'em02_relog' 40
		Stop-Client $client 'relog'
	} else {
		[IO.File]::WriteAllText("$dir\gold-tester.req", '{"n":1000000,"op":"quit"}')
		Stop-Client $client 'first'
	}
} finally {
	Start-Sleep -Seconds 5 # the tester's logout save
	if ($wanted -contains 'em09') {
		Invoke-ServerTest 'em09_offline_exiva' 20 '-offline' # (the tester offline now: the save of a player loaded offline)
	}
	# its keys through the engine first: the running server keeps them in its cache and would write them back at the
	# next save, after em_tester.php deleted their rows (orphan rows, lesson L06)
	Invoke-ServerTest 'em_tester_keys' 15
	& $php "$PSScriptRoot\em_tester.php" "--server=$Server" remove
	Check ($LASTEXITCODE -eq 0) 'the tester and its keys removed'
}
Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'VERDICT PASS'; exit 0 }
Write-Host "VERDICT FAIL ($failed)"
exit 1
