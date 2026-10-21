# The website suites that read only: no bot logs in, nothing in the game is written (QUALITY-STANDARDS.md section 5 had
# no runner for the website suites; a check went stale for two days unseen: p5_trust_pages' refund rule, fixed
# 2026-10-07). Each runs on its own, one after another, its output kept in logs\website-suite\<run>\<name>.txt (a folder
# per run, so a failure's output stays: lesson L13); a suite fails on a non-zero exit. Needs the website on
# http://127.0.0.1:8080 and the database. About 3 minutes (4 with -WithBots, 1 more with -WithWrites: measured 2026-10-16).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\website-suite.ps1 [-Only p5_trust_pages,p5_landing_page] [-WithBots] [-WithWrites]
# -WithBots adds the suites below that log in with a test account and put back what they set (agree the account with
# the other chats first: they share it). A suite that starts its own stand-in server checks its port is free first.
# -WithWrites adds the suites that seed test rows into the live tables (server 1's database) and remove them, one at a
# time after the others (R1, the beta readiness chat, 2026-10-16; RUNNER-GROUPING.md section 7): tell the chats on
# server 1 first, since p3_client_highscores logs "Test Sorcerer" into server 1 and p5_bans_page wants no other chat in
# the game's tables meanwhile (deploy/QUALITY-REVIEW-CHAT-PROMPT.md section 9.1).
param([string[]]$Only = @(), [switch]$WithBots, [switch]$WithWrites)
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
	# (R1, the beta readiness chat, 2026-10-16: RUNNER-GROUPING.md sections 4 and 5; each was in no runner)
	'p5_security' = 'the website refuses what the 2026-10-02 review found and keeps its protections (nothing logs in, nothing is written)'
	'pp5_creature_pages' = 'every creature page: no PHP error, its picture, spot values from the game (reads only)'
	'p5_bootstrap_indexes' = 'the installer adds the history table''s index (a scratch database it makes and drops)'
	'p5_payments_logic' = 'the payments plugin: webhooks, every coin, refunds and disputes (a scratch database and its own Stripe stand-in on 8097, refused when busy; a second connection holds row locks)'
	'p5_discord_bridge' = 'the Discord bridge end to end (a scratch database and its own Discord stand-in on 8098, refused when busy; about a minute)'
	# (the website stability 2 chat, 2026-10-21; owner D119)
	'ws2_pages_off' = 'the forum and the gallery answer Page Not Found by every address that reaches them (GETs only)'
	'ws2_guild_delete_race' ='a guild is never deleted while the game saves gold into its bank (a scratch database it makes and drops; a second connection holds the row)'
}
if ($WithBots) {
	$suites['p5_character_page'] = 'the character page and its privacy switches (Bot Tester 3''s account, the admin''s query count; all put back)'
	$suites['p5_death_lists'] = 'the death lists name a player''s summon "of" its master (three made-up deaths of Bot Tester 3, removed; MyAAC''s cache cleared)'
	# (R1, 2026-10-16: RUNNER-GROUPING.md section 6, and p5_payments_schema from section 15 once it refused a busy port)
	$suites['p5_logout'] = 'log out only by POST with the page''s own token (Bot Tester 3''s account, logging in only)'
	$suites['p5_name_ideas'] = '"Suggest a Name" ideas pass the live name check, vary, follow the Sex picked (Bot Tester 3''s account, logging in only)'
	$suites['p5_name_rules'] = 'the name rules: no staff-like names, vulgar names refused, taken names said (Bot Tester 3''s account, logging in only)'
	$suites['p5_vip_loyalty_page'] = 'the /vip page''s numbers against the game''s code (@player1 with 95 VIP days, put back at the end)'
	$suites['p5_payments_schema'] = 'the payment pages while the tables are behind (a scratch database, its own web server on 8096, refused when busy; Bot Tester 3''s account logs in there)'
	$suites['p5_game_logins'] ='Game Logins, Log Out Everywhere and every password page, held game logins and a failing history line (Bot Tester 3''s account and test rows, all put back; a trigger on the history table for a few seconds; about 2 minutes)'
}
if ($WithWrites) {
	$suites['p3_antibot_page'] = 'Admin > Anti-Bot (seeds flags, hunting days, a report and a GM check for Bot Tester 2 and a test IP, then cleans up)'
	$suites['p3_economy_page'] = 'Admin > Economy (seeds made-up snapshots dated 2031, removed)'
	$suites['p3_halloffame_page'] = 'the Hall of Fame (seeds made-up records dated 2031, removed)'
	$suites['p3_highscores_page'] = 'the highscores (seeds known values on Bot Testers 3-7, then cleans up)'
	$suites['p3_moon_hunts_page'] = 'Moon Hunts on the website (seeds Moon Marks on Bot Testers 3-5, then cleans up)'
	$suites['p5_bans_page'] = 'the public Bans list never shows a payment lock (account_bans rows for @bot7 and @bot8, removed)'
	$suites['p5_astra03'] = 'Astra review 03: the account and admin fixes (Bot Tester 6''s account, its website flags put back)'
	$suites['p5_astra03_r2'] = 'Astra review 03, round 2 (Bot Tester 6; a second connection holds a row lock)'
	$suites['p5_astra03_r3'] = 'Astra review 03, round 3 (Bot Tester 6; a second connection changes or locks rows)'
	$suites['p3_client_highscores'] = 'the client''s Cyclopedia Highscores and the website agree ("Test Sorcerer" logs into server 1)'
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
Write-Host $(if ($WithWrites) { 'Website suites (with test rows): all passed' } else { 'Website suites: all passed' })
