# The website suites that read only: no bot logs in, nothing in the game is written (QUALITY-STANDARDS.md section 5 had
# no runner for the website suites; a check went stale for two days unseen: p5_trust_pages' refund rule, fixed
# 2026-10-07). Each runs on its own, one after another, its output kept in logs\website-suite\<run>\<name>.txt (a folder
# per run, so a failure's output stays: lesson L13); a suite fails on a non-zero exit. Needs the website on
# http://127.0.0.1:8080 and the database. About 3 minutes.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\website-suite.ps1 [-Only p5_trust_pages,p5_landing_page] [-WithBots]
# -WithBots adds the suites below that log in with a test account and put back what they set (agree the account with
# the other chats first: they share it). Others that log in, write test rows or start their own servers are not here
# (deploy/QUALITY-REVIEW-CHAT-PROMPT.md section 9.1): run those by hand, one at a time.
param([string[]]$Only = @(), [switch]$WithBots)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\website-suite\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
# name = what it covers (every one reads only)
$suites = [ordered]@{
	'p5_trust_pages' = 'Terms, Refunds, Privacy, Where Your Money Goes against the code'
	'p5_vip_loyalty_claims' = 'what every page and the marketing say VIP gives and how loyalty grows (D78, 2026-10-07)'
	'p5_landing_page' = 'the home page'
	'p5_support_page' = 'Support, the FAQ, Our Team'
	'p5_rules_page' = 'the Server Rules against the code'
	'p5_server_info_page' = 'Server Info'
	'p5_shop_pages' = 'Buy Lunari, VIP & Loyalty, Founder Packs (guest view)'
	'p5_changelog_page' = 'the changelog'
	'p3_events_page' = 'the Event Schedule and the Today box (the boosted pair)'
	'p3_client_hints' = 'the client hints service'
	'p5_privacy_schema' = 'the character pages'' privacy table and saves, on a scratch database it makes and drops'
	# (the quality backlog chat, 2026-10-15)
	'qb_spells_page' = 'the Spells page with an unknown, a malformed and a real vocation: no warning in the website''s log'
	'qb_log_action_calls' = 'every history line through tibiaot_log_action() (a check of the sources)'
	'qb_db_table_cache' = 'MyAAC keeps a missing table''s "no" a minute, then asks again (a scratch database it makes and drops)'
}
if ($WithBots) {
	$suites['p5_character_page'] = 'the character page and its privacy switches (Bot Tester 3''s account, the admin''s query count; all put back)'
	$suites['p5_death_lists'] = 'the death lists name a player''s summon "of" its master (three made-up deaths of Bot Tester 3, removed; MyAAC''s cache cleared)'
	$suites['p5_game_logins'] = 'Game Logins, Log Out Everywhere and every password page, held game logins and a failing history line (Bot Tester 3''s account and test rows, all put back; a trigger on the history table for a few seconds; about 2 minutes)'
}
$only = @($Only | ForEach-Object { $_ -split '[,\s]+' } | Where-Object { $_ })
$failed = @()
foreach ($name in $suites.Keys) {
	if ($only.Count -and $only -notcontains $name) { continue }
	$file = "$R\deploy\tests\$name.php"
	if (-not (Test-Path $file)) { Write-Host "MISSING $name"; $failed += $name; continue }
	$p = Start-Process $php -ArgumentList @($file) -RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err.txt" -NoNewWindow -Wait -PassThru
	$lines = @(Get-Content "$out\$name.txt" -ErrorAction SilentlyContinue)
	$fails = @($lines | Where-Object { $_ -match '^FAIL' })
	if ($p.ExitCode -ne 0 -or $fails.Count) {
		$failed += $name
		Write-Host ("FAIL {0} (exit {1}): {2}" -f $name, $p.ExitCode, $suites[$name])
		$fails | ForEach-Object { Write-Host "     $_" }
	} else {
		Write-Host ("ok   {0}: {1}" -f $name, ($lines | Select-Object -Last 1))
	}
}
Write-Host "the runs' output: $out"
if ($failed.Count) { Write-Host "FAILED: $($failed -join ', ')"; exit 1 }
Write-Host 'Website suites (read only): all passed'
