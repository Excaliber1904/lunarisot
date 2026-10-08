# The login server's live checks, in one run (Astra review 04: a test no runner calls stops protecting us; the Go tests
# run in deploy\build-login-server.ps1). Against the login server at -LoginUrl: by default the shared one on 8088; a
# test copy with -LoginUrl http://127.0.0.1:8288/login (its own .env, the same database) and -LoginLog <its log>.
#   p5_astra04.php                   the round-1 fixes of Astra review 04 (a throwaway account; no game login)
#   p5_astra04_r2.php                its round-2 fixes: a session that fails leaves the token, a forgotten device's mark
#                                    (owner D94); a throwaway account, no game login, about 40 seconds
#   p5_astra04_r3.php                its round-3 fixes: a forget that commits while a token login or another forget waits
#                                    for the device's row (A-12); D94 refined (B-10): the forget of a replaced token ends
#                                    the game session its replacement made, marks out of the 10 and at most 20; a
#                                    throwaway account, no game login, about 35 seconds
#   login-session-check.php          sessions, tokens, refusals and failed logins; at the end Bot Tester 9 enters server 1's
#                                    game with its session: announce the run to the chats using server 1 (CLAUDE.md 2)
#   rw_login_ready.php               the Lunaris Client's "daily reward ready" list against the game's reward day (the
#                                    reward wall chat, 2026-10-07); a throwaway account, no game login
#   login-server-listener-check.ps1  -Exe (default the installed one) in a throwaway folder on test ports: it ends when
#                                    one of its servers can't listen
#   powershell -ExecutionPolicy Bypass -File deploy\tests\login-suite.ps1 [-LoginUrl <url>] [-LoginLog <file>] [-Exe <exe>]
param([string]$LoginUrl = 'http://127.0.0.1:8088/login', [string]$LoginLog = '', [string]$Exe = '')
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$results = @()
$env:TIBIAOT_LOGIN_URL = $LoginUrl
if ($LoginLog) { $env:TIBIAOT_LOGIN_LOG = $LoginLog }
try {
	foreach ($test in 'p5_astra04.php', 'p5_astra04_r2.php', 'p5_astra04_r3.php', 'login-session-check.php', 'rw_login_ready.php') {
		Write-Host "=== $test"
		& $php "$R\deploy\tests\$test"
		$results += [pscustomobject]@{ Test = $test; Exit = $LASTEXITCODE }
	}
} finally {
	Remove-Item Env:TIBIAOT_LOGIN_URL, Env:TIBIAOT_LOGIN_LOG -ErrorAction SilentlyContinue
}
Write-Host '=== login-server-listener-check.ps1'
$listenerArgs = @{}
if ($Exe) { $listenerArgs.Exe = $Exe }
& "$R\deploy\tests\login-server-listener-check.ps1" @listenerArgs
$results += [pscustomobject]@{ Test = 'login-server-listener-check.ps1'; Exit = $LASTEXITCODE }
Write-Host ''
$results | ForEach-Object { Write-Host ("{0,-32} {1}" -f $_.Test, $(if ($_.Exit -eq 0) { 'passed' } else { "FAILED (exit $($_.Exit))" })) }
if ($results | Where-Object { $_.Exit -ne 0 }) { exit 1 }
