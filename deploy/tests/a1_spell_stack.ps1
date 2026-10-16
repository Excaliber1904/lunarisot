# A1: spells on a shared square on our Optional PvP world (see a1_spell_stack.lua; since engine diff i08, 2026-10-05, as
# Tibia). Runs the server test (Bot Tester 1 stands still) and, at the same time, Bot Tester 2 casting through the real
# client: exura, utani hur and Mass Healing alone (A); on top of Bot Tester 1 (B) exura and utani hur work, Terra
# Strike, Mass Healing and Heal Friend are refused unpaid; exura and utani hur on a summon's square (C); exura a second
# after making a rune (D). Canary must already run with /test enabled (run.ps1 -Restart once). Start it with
# Start-Process and output files, never piped (run.ps1 inside starts nothing new, but keep the habit):
#   powershell -ExecutionPolicy Bypass -File deploy\tests\a1_spell_stack.ps1 [-Server 2]
# (-Server 2: R1, the beta readiness chat, 2026-10-16; engine-suite.ps1 runs it there: Bot Tester 2 casts on server 2's
# game port through its login server on 8188)
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\a1-spell-stack-$stamp"
New-Item -ItemType Directory -Force $out | Out-Null
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
# (R1, 2026-10-16: the casting bot is put back: its casts raised its magic level, the test moved it, "adori blank" made a
# blank rune (3147); read with the bot offline, written back once it has left the game)
$config = [IO.File]::ReadAllText($(if ($Server -eq 2) { "$R\server2\config.lua" } else { "$R\server\config.lua" }))
$database = [regex]::Match($config, '(?m)^mysqlDatabase\s*=\s*"([^"]*)"').Groups[1].Value
function Invoke-Sql([string]$query) {
	$env:MYSQL_PWD = [regex]::Match($config, '(?m)^mysqlPass\s*=\s*"([^"]*)"').Groups[1].Value
	try { $o = & "$R\mariadb\bin\mariadb.exe" -h 127.0.0.1 -u canary $database --batch --skip-column-names -e $query } finally { $env:MYSQL_PWD = $null }
	if ($LASTEXITCODE -ne 0) { throw "SQL failed: $query" }
	$o
}
function Wait-CasterOffline {
	for ($t = 0; $t -lt 60 -and [int](Invoke-Sql "SELECT COUNT(*) FROM players_online o JOIN players p ON p.id = o.player_id WHERE p.name = 'Bot Tester 2'") -gt 0; $t++) { Start-Sleep 1 }
	Start-Sleep 2 # (the logout's save)
}
Wait-CasterOffline
$casterRow = (Invoke-Sql "SELECT id, maglevel, manaspent, posx, posy, posz FROM players WHERE name = 'Bot Tester 2'") -split "`t"
$anchorRow = (Invoke-Sql "SELECT id, posx, posy, posz FROM players WHERE name = 'Bot Tester 1'") -split "`t" # (the test places it too)
$runesBefore = @(Invoke-Sql "SELECT pid, sid, count, HEX(attributes) FROM player_items WHERE player_id = $($casterRow[0]) AND itemtype = 3147 ORDER BY sid")

$test = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Server', $Server, '-Bots', '1', '-Seconds', '60', 'a1_spell_stack' `
	-WorkingDirectory $R -RedirectStandardOutput "$out\test.txt" -RedirectStandardError "$out\test.err.txt" -WindowStyle Hidden -PassThru
# the god starts the test about 7 s later; the test waits for the casting bot's login and times its phases from it
Start-Sleep 11
$casts = @(
	'exura', 'utani hur', 'exura gran mas res', '@wait 4',                                # A alone           (L+2 .. L+4)
	'exura', 'utani hur', 'exori tera', 'exura gran mas res', 'exura sio x', '@wait 4',   # B on Bot Tester 1 (L+9 .. L+13)
	'exura', 'utani hur', '@wait 3',                                                      # C on a summon     (L+18, L+19)
	'adori blank', 'exura', '@wait 2'                                                     # D after a rune    (L+23, L+24)
) -join ';'
$env:TIBIAOT_BOT_STILL = '1'
$casterArgs = @("`"$R\setup\bot.php`"", '@bot2', $botPassword, '"Bot Tester 2"', '34', "`"$casts`"")
if ($Server -eq 2) { $casterArgs += '127.0.0.1', '7272'; $env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login' }
$caster = Start-Process -FilePath $php -ArgumentList $casterArgs `
	-WorkingDirectory $R -RedirectStandardOutput "$out\caster.txt" -RedirectStandardError "$out\caster.err.txt" -WindowStyle Hidden -PassThru
$caster | Wait-Process -Timeout 90 -ErrorAction SilentlyContinue
$test | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue

# the casting bot back as it was: magic level, mana spent, its square; the blank rune it made taken out of its stack
Wait-CasterOffline
Invoke-Sql "UPDATE players SET maglevel = $($casterRow[1]), manaspent = $($casterRow[2]), posx = $($casterRow[3]), posy = $($casterRow[4]), posz = $($casterRow[5]) WHERE id = $($casterRow[0])" | Out-Null
for ($t2 = 0; $t2 -lt 30 -and [int](Invoke-Sql "SELECT COUNT(*) FROM players_online WHERE player_id = $($anchorRow[0])") -gt 0; $t2++) { Start-Sleep 1 }
Invoke-Sql "UPDATE players SET posx = $($anchorRow[1]), posy = $($anchorRow[2]), posz = $($anchorRow[3]) WHERE id = $($anchorRow[0])" | Out-Null
$runesAfter = @(Invoke-Sql "SELECT pid, sid, count, HEX(attributes) FROM player_items WHERE player_id = $($casterRow[0]) AND itemtype = 3147 ORDER BY sid")
$counts = { param($rows) @($rows | Where-Object { $_ } | ForEach-Object { [int](($_ -split "`t")[2]) }) }
$before = & $counts $runesBefore
$after = & $counts $runesAfter
# (the save renumbers the rows: the stacks are compared by their counts in order; one rune more is one stack grown by
# one, or a new stack of one, everything else as before)
if (($after -join '|') -ne ($before -join '|')) {
	$fix = $null
	if ($after.Count -eq $before.Count) {
		$diff = @(0..($after.Count - 1) | Where-Object { $after[$_] -ne $before[$_] })
		if ($diff.Count -eq 1 -and $after[$diff[0]] -eq $before[$diff[0]] + 1) { $fix = $runesAfter[$diff[0]] -split "`t" }
	} elseif ($after.Count -eq $before.Count + 1) {
		$rest =@(0..($after.Count - 1) | Where-Object { $after[$_] -eq 1 } | Where-Object { $i = $_; ((@(0..($after.Count - 1) | Where-Object { $_ -ne $i } | ForEach-Object { $after[$_] })) -join '|') -eq ($before -join '|') })
		if ($rest.Count -ge 1) { $fix = $runesAfter[$rest[0]] -split "`t" }
	}
	if ($fix -and [int]$fix[2] -eq 1) {
		Invoke-Sql "DELETE FROM player_items WHERE player_id = $($casterRow[0]) AND pid = $($fix[0]) AND sid = $($fix[1]) AND itemtype = 3147 AND count = 1" | Out-Null
	} elseif ($fix) {
		# (a stack keeps its count in its attributes too: attribute 15, one byte)
		$n = [int]$fix[2]
		Invoke-Sql "UPDATE player_items SET count = $($n - 1), attributes = IF(attributes = UNHEX('0F$('{0:X2}' -f $n)'), UNHEX('0F$('{0:X2}' -f ($n - 1))'), attributes) WHERE player_id = $($casterRow[0]) AND pid = $($fix[0]) AND sid = $($fix[1]) AND itemtype = 3147 AND count = $n" | Out-Null
	}
}
# (counts and attributes as before; pid and sid are the save's own)
$sig = { param($rows) @($rows | Where-Object { $_ } | ForEach-Object { $p = $_ -split "`t"; "$($p[2]):$($p[3])" }) }
$runeBack = ((& $sig @(Invoke-Sql "SELECT pid, sid, count, HEX(attributes) FROM player_items WHERE player_id = $($casterRow[0]) AND itemtype = 3147 ORDER BY sid")) -join '|') -eq ((& $sig $runesBefore) -join '|')
$casterBack = ((Invoke-Sql "SELECT maglevel, manaspent, posx, posy, posz FROM players WHERE id = $($casterRow[0])") -split "`t") -join ',' -eq ($casterRow[1..5] -join ',') -and ((Invoke-Sql "SELECT posx, posy, posz FROM players WHERE id = $($anchorRow[0])") -split "`t") -join ',' -eq ($anchorRow[1..3] -join ',')

$testLines = Get-Content "$out\test.txt"
$casterLines = Get-Content "$out\caster.txt"
$testLines | ForEach-Object { Write-Host $_ }
Write-Host '--- casting bot (Bot Tester 2) ---'
$casterLines | ForEach-Object { Write-Host $_ }
$refusedHeals = @($casterLines | Where-Object { $_ -match 'cmd (exura|utani hur)\s+-> Sorry, not possible\.' }).Count
$refusedB = @($casterLines | Where-Object { $_ -match 'cmd (exori tera|exura gran mas res|exura sio x)\s+-> Sorry, not possible\.' }).Count
$failed = @($testLines | Where-Object { $_ -match '\] FAIL ' }).Count
$done = @($testLines | Where-Object { $_ -match '\] DONE ' }).Count
# as Tibia (i08): exura and utani hur are never refused; on Bot Tester 1 (B) Terra Strike, Mass Healing and Heal Friend
# are (Mass Healing alone in A works)
Write-Host ("'Sorry, not possible.' for exura/utani hur: {0} (expected 0); for Terra Strike, Mass Healing, Heal Friend on Bot Tester 1: {1} (expected 3)" -f $refusedHeals, $refusedB)
Write-Host ("Bot Tester 2 put back (magic level, mana spent, square) and Bot Tester 1 on its square: {0}; its blank runes as before: {1}" -f $casterBack, $runeBack)
if ($failed -eq 0 -and $done -eq 1 -and $refusedHeals -eq 0 -and $refusedB -eq 3 -and $casterBack -and $runeBack) { Write-Host 'a1_spell_stack: PASS'; exit 0 }
Write-Host "a1_spell_stack: FAIL (test failures $failed, done $done, refusals of heals $refusedHeals, of the B three $refusedB, caster put back $casterBack, runes $runeBack)"
exit 1
