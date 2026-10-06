# A1: spells on a shared square on our Optional PvP world (see a1_spell_stack.lua; since engine diff i08, 2026-10-05, as
# Tibia). Runs the server test (Bot Tester 1 stands still) and, at the same time, Bot Tester 2 casting through the real
# client: exura, utani hur and Mass Healing alone (A); on top of Bot Tester 1 (B) exura and utani hur work, Terra
# Strike, Mass Healing and Heal Friend are refused unpaid; exura and utani hur on a summon's square (C); exura a second
# after making a rune (D). Canary must already run with /test enabled (run.ps1 -Restart once). Start it with
# Start-Process and output files, never piped (run.ps1 inside starts nothing new, but keep the habit):
#   powershell -ExecutionPolicy Bypass -File deploy\tests\a1_spell_stack.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = "$R\logs\a1-spell-stack-$stamp"
New-Item -ItemType Directory -Force $out | Out-Null
$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value

$test = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Bots', '1', '-Seconds', '60', 'a1_spell_stack' `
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
$caster = Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", '@bot2', $botPassword, '"Bot Tester 2"', '34', "`"$casts`"" `
	-WorkingDirectory $R -RedirectStandardOutput "$out\caster.txt" -RedirectStandardError "$out\caster.err.txt" -WindowStyle Hidden -PassThru
$caster | Wait-Process -Timeout 90 -ErrorAction SilentlyContinue
$test | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue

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
if ($failed -eq 0 -and $done -eq 1 -and $refusedHeals -eq 0 -and $refusedB -eq 3) { Write-Host 'a1_spell_stack: PASS'; exit 0 }
Write-Host "a1_spell_stack: FAIL (test failures $failed, done $done, refusals of heals $refusedHeals, of the B three $refusedB)"
exit 1
