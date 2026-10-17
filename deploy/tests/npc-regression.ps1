# The shared NPC tests every NPC change must keep green (N1-N5, deploy/LAUNCH-PLAN.md "NPC completeness"): the audit's
# npc001-npc023, the live shop windows against CipSoft's data (n1_shops_live + tools/npc-shops.php --received), the
# spawns (n2_spawns), the parts of a long answer in one moment as the clients get them (pa1_talk, pa1_carlos; D113), the
# Quest Log message after the NPC's line (pa3_questlog), a refused greeting and a keyword's question (pa5_greet_gates),
# Hector, Grizzly Adams and Walter, the royal guards and every N3 city test so far.
# Bot tests run one per run.ps1 call (they share "Bot Tester 1"). Never pipe this script's output (run.ps1 hangs):
# start it with Start-Process and output files. Results: logs\npc-regression-<stamp>\, summary on screen.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\npc-regression.ps1 [-Restart] [-Only npc0xx,n1_shops_live,n2_spawns,...,n3,clients] [-Server 2]
# -Only runs just the named parts (labels as in the summary; n3 = every N3 city test; clients = the Lunaris Client's
# NPC talk, on server 2 only).
# -Server 2: on the second test server (each run.ps1 call gets -Server 2; quest lane 2, P0-C2, 2026-10-07)
param([switch]$Restart, [string[]]$Only = @(), [ValidateSet(1, 2)][int]$Server = 1)
# (powershell -File passes "a,b" as one word)
$Only = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out = "$R\logs\npc-regression-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$php = "$R\tools\php\php.exe"

function Test-Wanted([string]$label) {
	return $Only.Count -eq 0 -or $Only -contains $label -or ($label -like 'n3_*' -and $Only -contains 'n3') -or ($label -like 'a2_*' -and $Only -contains 'a2')
}

function Invoke-Test([string]$label, [string[]]$arguments) {
	if (-not (Test-Wanted $label)) { return }
	$p = Start-Process powershell.exe -ArgumentList (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$PSScriptRoot\run.ps1", '-Server', [string]$Server) + $arguments) `
		-RedirectStandardOutput "$out\$label.txt" -RedirectStandardError "$out\$label.err.txt" -WindowStyle Hidden -PassThru
	$p | Wait-Process
	$text = Get-Content "$out\$label.txt"
	$done = $text | Select-String '\] DONE '
	$fails = $text | Select-String '\] FAIL '
	foreach ($d in $done) { Write-Host ("{0,-22} {1}" -f $label, ($d.Line -replace '^.*\[test ([^\]]+)\] DONE', '$1:')) }
	foreach ($f in $fails) { Write-Host ("  " + ($f.Line -replace '^\[[^\]]+\] \[info\] ', '')) }
	if (-not $done) { Write-Host ("{0,-22} no result (see {1})" -f $label, "$out\$label.txt") }
}

$npcTests = Get-ChildItem "$PSScriptRoot\npc0*.lua" | ForEach-Object { $_.BaseName }
Invoke-Test 'npc0xx' (@($(if ($Restart) { '-Restart' }), '-Bots', '1', '-Seconds', '300') + $npcTests | Where-Object { $_ })
if (Test-Wanted 'n1_shops_live') {
	$env:TIBIAOT_BOT_SHOPS = "$out\shops-received.txt"
	Invoke-Test 'n1_shops_live' @('-Bots', '1', '-Seconds', '900', 'n1_shops_live')
	$env:TIBIAOT_BOT_SHOPS = $null
	& $php "$R\tools\npc-shops.php" $R --received "$out\shops-received.txt" *> "$out\shops-compare.txt"
	Write-Host ("{0,-22} {1}" -f 'npc-shops --received', ((Get-Content "$out\shops-compare.txt" | Select-Object -Last 3) -join ' / '))
}
# A1 (playtest chat A, 2026-10-14; owner D107; chat G, D113): the parts of a long answer as the server sends them (the
# test's own checks) and as two clients get them, in one moment, the first as mode 10 and the others as mode 11
# (setup/bot.php TIBIAOT_BOT_TALK, deploy/tests/pa1_talk_check.php)
if (Test-Wanted 'pa1_talk') {
	$env:TIBIAOT_BOT_TALK = "$out\pa1-talk.jsonl"
	Invoke-Test 'pa1_talk' @('-Bots', '1', '-Seconds', '45', 'pa1_talk')
	$env:TIBIAOT_BOT_TALK = $null
	& $php "$PSScriptRoot\pa1_talk_check.php" "$out\pa1-talk.jsonl" "$out\pa1_talk.txt" *> "$out\pa1-talk-check.txt"
	Write-Host ("{0,-22} {1}" -f 'pa1_talk (clients)', ((Get-Content "$out\pa1-talk-check.txt" | Select-Object -Last 1) -join ''))
	Get-Content "$out\pa1-talk-check.txt" | Select-String '^FAIL ' | ForEach-Object { Write-Host ("  " + $_.Line) }
}
# A1: Carlos (Rookgaard's tutorial) ends the talk only after his last part (he cut his own three-part answer)
Invoke-Test 'pa1_carlos' @('-Bots', '1', '-Seconds', '45', 'pa1_carlos')
# A3 (playtest chat A, 2026-10-14): "Your questlog has been updated." after the NPC's line that moved the quest (The
# Curse Spreads' start, a middle step and its end), on the server and at the client (deploy/tests/pa3_questlog_check.php)
if (Test-Wanted 'pa3_questlog') {
	$env:TIBIAOT_BOT_TALK = "$out\pa3-questlog.jsonl"
	Invoke-Test 'pa3_questlog' @('-Bots', '1', '-Seconds', '90', 'pa3_questlog')
	$env:TIBIAOT_BOT_TALK = $null
	& $php "$PSScriptRoot\pa3_questlog_check.php" "$out\pa3-questlog.jsonl" "$out\pa3_questlog.txt" *> "$out\pa3-questlog-check.txt"
	Write-Host ("{0,-22} {1}" -f 'pa3_questlog (clients)', ((Get-Content "$out\pa3-questlog-check.txt" | Select-Object -Last 1) -join ''))
	Get-Content "$out\pa3-questlog-check.txt" | Select-String '^FAIL ' | ForEach-Object { Write-Host ("  " + $_.Line) }
}
# A5 (playtest chat A, 2026-10-15; chat N1's two traps): a refused greeting starts no talk, an NPC's own greeting keeps
# its line and its talk, a keyword's open question ends at a word no keyword takes (deploy/tests/pa5_greet_gates.lua)
Invoke-Test 'pa5_greet_gates' @('-Bots', '1', '-Seconds', '150', 'pa5_greet_gates')
foreach ($t in 'n2_spawns', 'p3_hector_flow', 'p4_grizzly_data', 'p4_grizzly_flow', 'p4_walter_flow', 'pp1_royal_guards') {
	Invoke-Test $t @('-Bots', '1', '-Seconds', '360', $t)
}
# A2 (2026-10-01): guards, officers and others answering swearing (a2 = all three)
foreach ($t in @(@('a2_guards', 200), @('a2_officers', 220), @('a2_remarks', 180))) {
	Invoke-Test $t[0] @('-Bots', '1', '-Seconds', [string]$t[1], $t[0])
}
# G1 and G3 (chat G, D113, 2026-10-16): the Lunaris Client gets an answer's parts in one moment, and its NPC Dialog
# Window works as a player uses it (npc-window-run.ps1, real keys and clicks; deploy\ltc\feasibility\
# npc-talk-run.ps1: a test build plays "Talk Tester" beside Daniel Steelsoul). The client scripts play on SERVER 2 with
# test builds of their own (each script's header says how to build one): run with -Server 2, or -Only clients
if (Test-Wanted 'clients') {
	if ($Server -ne 2) {
		Write-Host ("{0,-22} not run: the client scripts play on server 2 (-Server 2, or -Only clients -Server 2)" -f 'clients')
	} else {
		foreach ($c in @('npc-talk-run', 'npc-window-run')) {
			$p = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\feasibility\$c.ps1" `
				-RedirectStandardOutput "$out\$c.txt" -RedirectStandardError "$out\$c.err.txt" -WindowStyle Hidden -PassThru
			$p | Wait-Process
			$verdict = Get-Content "$out\$c.txt" -ErrorAction SilentlyContinue | Select-String '^VERDICT' | Select-Object -Last 1
			Write-Host ("{0,-22} {1}" -f $c, $(if ($verdict) { $verdict.Line } else { "no verdict (see $out\$c.txt)" }))
			Get-Content "$out\$c.txt" -ErrorAction SilentlyContinue | Select-String '^FAIL |\] FAIL ' | ForEach-Object { Write-Host ("  " + $_.Line) }
		}
	}
}
foreach ($t in Get-ChildItem "$PSScriptRoot\n3_*.lua" | Where-Object { $_.BaseName -ne 'n3_lib' } | ForEach-Object { $_.BaseName }) {
	# -Seconds is the bot's whole session: ~100 s to log in and start the test, then 1.2 s a line and ~2.4 s to place the
	# bot beside each NPC (n3_lib.lua); a test that runs past it loses its bot ("Bot Tester 1 stayed online" fails)
	$lines = (Select-String -Path "$PSScriptRoot\$t.lua" -Pattern '^\s*\{ "').Count
	$npcs = (Select-String -Path "$PSScriptRoot\$t.lua" -Pattern 'npc = ').Count
	Invoke-Test $t @('-Bots', '1', '-Seconds', [string][int]($lines * 1.3 + $npcs * 3 + 150), $t)
}
Write-Host "Results in $out"
