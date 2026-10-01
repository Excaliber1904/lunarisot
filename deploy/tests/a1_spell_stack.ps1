# A1: spells refused "Sorry, not possible." on our Optional PvP world (see a1_spell_stack.lua for the cause).
# Runs the server test (Bot Tester 1 stands still) and, at the same time, Bot Tester 2 casting through the real client:
# exura / utani hur alone (A), on top of Bot Tester 1 (B), on a summon's square (C), then exura a second after making a
# rune (D). Canary must already run with /test enabled (run.ps1 -Restart once). Start it with Start-Process and output
# files, never piped (run.ps1 inside starts nothing new, but keep the habit):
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
	'exura', 'utani hur', 'exura', 'utani hur', '@wait 2',          # A alone             (L+2 .. L+5)
	'exura', 'utani hur', 'exura', 'utani hur', '@wait 2',          # B on Bot Tester 1   (L+8 .. L+11)
	'exura', 'utani hur', 'exura', 'utani hur', '@wait 2',          # C on a summon       (L+14 .. L+17)
	'@wait 1', 'adori blank', 'exura', '@wait 2'                    # D after a rune      (L+21, L+22)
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
$refused = @($casterLines | Where-Object { $_ -match 'cmd (exura|utani hur)\s+-> Sorry, not possible\.' }).Count
$failed = @($testLines | Where-Object { $_ -match '\] FAIL ' }).Count
$done = @($testLines | Where-Object { $_ -match '\] DONE ' }).Count
# B and C refuse 4 casts each (engine rule); A and D none
Write-Host ("'Sorry, not possible.' for exura/utani hur: {0} (expected 8: B and C only)" -f $refused)
if ($failed -eq 0 -and $done -eq 1 -and $refused -eq 8) { Write-Host 'a1_spell_stack: PASS'; exit 0 }
Write-Host "a1_spell_stack: FAIL (test failures $failed, done $done, refusals $refused)"
exit 1
