# Spells come with the level (owner, 2026-10-01; toggleLearnSpells = false), its three parts in one run (R1, the beta
# readiness chat, 2026-10-16; RUNNER-GROUPING.md section 10): pp2_spells_setup makes Bot Tester 1 a level 25 druid that
# learnt no spell from anybody; the bot then casts through the real client (setup/bot.php): exura gran and utani hur
# work (no "You need to learn this spell first."), exura gran mas res and exura ico are refused (level, vocation);
# pp2_spells_restore puts the bot back, also when a step failed. systems-suite.ps1 runs it on server 2.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\pp2_spells.ps1 [-Server 2]
# Like every wrapper that runs run.ps1: start it with Start-Process and output files, never through a pipe.
param([ValidateSet(1, 2)][int]$Server = 1)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
. "$PSScriptRoot\run-lease.ps1"
$lease = Enter-RunLease -Server $Server -Root $R
$out = "$R\logs\pp2-spells-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$failed = 0
try {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 1 -Seconds 20 pp2_spells_setup
	Start-Sleep 4 # (the bot logs out and saves as a druid)
	$botPassword = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	$botArgs = @("`"$R\setup\bot.php`"", '@bot1', $botPassword, '"Bot Tester 1"', 20, '"exura gran;utani hur;exura gran mas res;exura ico"')
	if ($Server -eq 2) { $botArgs += '127.0.0.1', '7272'; $env:TIBIAOT_LOGIN_URL = 'http://127.0.0.1:8188/login' }
	$env:TIBIAOT_BOT_STILL = '1'
	$cast = Start-Process -FilePath $php -ArgumentList $botArgs -RedirectStandardOutput "$out\cast.txt" -RedirectStandardError "$out\cast.err.txt" -WindowStyle Hidden -PassThru
	$botPassword = $null
	$cast | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue
	$lines = @(Get-Content "$out\cast.txt" -ErrorAction SilentlyContinue)
	$lines | ForEach-Object { Write-Host "  bot: $_" }
	foreach ($spell in 'exura gran', 'utani hur') {
		$line = @($lines | Where-Object { $_ -match "cmd $([regex]::Escape($spell))\s+->" }) | Select-Object -First 1
		# (a cast that works may answer nothing: utani hur's haste; bot.php prints a line only for a message)
		$ok = -not $line -or $line -notmatch 'learn this spell|Sorry, not possible|not have enough level|vocation cannot'
		if (-not $ok) { $failed++ }
		Write-Host ("{0} {1} works for the level 25 druid ({2})" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $spell, $line)
	}
	foreach ($spell in 'exura gran mas res', 'exura ico') {
		$line = @($lines | Where-Object { $_ -match "cmd $([regex]::Escape($spell))\s+->" }) | Select-Object -First 1
		$ok = $line -and $line -notmatch 'learn this spell' -and $line -match '->\s*\S'
		if (-not $ok) { $failed++ }
		Write-Host ("{0} {1} is refused for level or vocation, not for learning ({2})" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $spell, $line)
	}
} finally {
	Start-Sleep 4 # (the bot logs out and saves)
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Server $Server -Bots 1 -Seconds 20 pp2_spells_restore
}
Exit-RunLease $lease
if ($failed) { Write-Host "pp2_spells: FAIL ($failed)"; exit 1 }
Write-Host 'pp2_spells: PASS'
