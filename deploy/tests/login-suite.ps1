# The login server's live checks, in one run (Astra review 04: a test no runner calls stops protecting us; the Go tests
# run in deploy\build-login-server.ps1). Against the login server at -LoginUrl: by default the shared one on 8088; a
# test copy with -LoginUrl http://127.0.0.1:8288/login (its own .env, the same database).
#   p5_astra04.php            the round-1 fixes of Astra review 04 (a throwaway account; no game login)
#   login-session-check.php   sessions, tokens, refusals and failed logins; at the end Bot Tester 9 enters server 1's game
#                             with its session: announce the run to the chats using server 1 (CLAUDE.md section 2)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\login-suite.ps1 [-LoginUrl <url>]
param([string]$LoginUrl = 'http://127.0.0.1:8088/login')
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$results = @()
$env:TIBIAOT_LOGIN_URL = $LoginUrl
try {
	foreach ($test in 'p5_astra04.php', 'login-session-check.php') {
		Write-Host "=== $test"
		& $php "$R\deploy\tests\$test"
		$results += [pscustomobject]@{ Test = $test; Exit = $LASTEXITCODE }
	}
} finally {
	Remove-Item Env:TIBIAOT_LOGIN_URL -ErrorAction SilentlyContinue
}
Write-Host ''
$results | ForEach-Object { Write-Host ("{0,-28} {1}" -f $_.Test, $(if ($_.Exit -eq 0) { 'passed' } else { "FAILED (exit $($_.Exit))" })) }
if ($results | Where-Object { $_.Exit -ne 0 }) { exit 1 }
