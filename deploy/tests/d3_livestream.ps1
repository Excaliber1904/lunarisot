# Part D (2026-10-01): livestreams end to end. Runs the server test d3_livestream.lua (Bot Tester 1 streams) and, at
# its phases (logs/livestream-phase.txt), checks what a viewer meets outside the game:
#   - the login server: e-mail @livestream lists the streamer while it streams, and answers "nobody" before and after;
#   - the website /livestreams: the streamer listed, "Free to watch" then "Password", gone after the stream;
#   - real viewers (setup/bot.php logging in as @livestream, standing still): one joins the open stream (and is kicked
#     when the password is set), a wrong password is refused, the right one watches and leaves cleanly; one with the
#     Lunaris Client's kind of client is refused with the words for a stream from another client (f05, 2026-10-14).
# Canary must already run with /test enabled (run.ps1 -Restart once). Start it with Start-Process and output files,
# never piped:
#   powershell -ExecutionPolicy Bypass -File deploy\tests\d3_livestream.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$out = "$R\logs\d3-livestream-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $out | Out-Null
$phaseFile = "$R\logs\livestream-phase.txt"
if (Test-Path $phaseFile) { [IO.File]::Delete($phaseFile) }
$failed = 0
function Check([bool]$ok, [string]$what) {
	if (-not $ok) { $script:failed++ }
	Write-Host ("{0} {1}" -f $(if ($ok) { 'PASS' } else { 'FAIL' }), $what)
}
function Login-Viewer([string]$password) {
	$body = @{ type = 'login'; email = '@livestream'; password = $password } | ConvertTo-Json
	return Invoke-RestMethod -Uri 'http://127.0.0.1:8088/login' -Method Post -Body $body -ContentType 'application/json'
}
function Wait-Phase([string]$name, [int]$seconds) {
	$until = (Get-Date).AddSeconds($seconds)
	while ((Get-Date) -lt $until) {
		if ((Test-Path $phaseFile) -and ((Get-Content $phaseFile -Raw).Trim() -eq $name)) { return $true }
		Start-Sleep -Milliseconds 500
	}
	return $false
}
function Page() {
	return (Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:8080/livestreams' -TimeoutSec 30).Content
}
function Start-Viewer([string]$label, [string]$password, [int]$seconds, [switch]$Lunaris) {
	$env:TIBIAOT_BOT_STILL = '1'
	# (-Lunaris: the viewer logs in as the Lunaris Client's kind of client, setup/tibia-protocol.php's TIBIAOT_BOT_OTCR)
	$env:TIBIAOT_BOT_OTCR = $(if ($Lunaris) { '1' } else { $null })
	try {
		return Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", '@livestream', $password, '"Bot Tester 1"', "$seconds" `
			-WorkingDirectory $R -RedirectStandardOutput "$out\$label.txt" -RedirectStandardError "$out\$label.err.txt" -WindowStyle Hidden -PassThru
	} finally {
		$env:TIBIAOT_BOT_OTCR = $null
	}
}

$before = Login-Viewer 'watch'
Check ([int]$before.errorCode -eq 3) "login server before the stream: nobody to watch (error $($before.errorCode): $($before.errorMessage))"

$test = Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$R\deploy\tests\run.ps1`"", '-Bots', '1', '-Seconds', '150', 'd3_livestream' `
	-WorkingDirectory $R -RedirectStandardOutput "$out\test.txt" -RedirectStandardError "$out\test.err.txt" -WindowStyle Hidden -PassThru

Check (Wait-Phase 'open' 120) 'the stream opens (phase "open")'
$open = Login-Viewer 'watch'
$names = @($open.playdata.characters | ForEach-Object { $_.name })
Check ($names -contains 'Bot Tester 1') "login server while streaming: @livestream lists Bot Tester 1 ($($names -join ', '))"
$html = Page
Check ($html.Contains('Bot Tester 1') -and $html.Contains('Free to Watch')) 'website /livestreams: Bot Tester 1, Free to Watch'
Check ($html.Contains('Standard Client') -or $html.Contains('Lunaris Client')) 'website: says which client to watch with'
$v1 = Start-Viewer 'viewer1' 'watch' 60

$passwordPhase = Wait-Phase 'password' 90
Check $passwordPhase 'the stream gets a password (phase "password")'
$html = Page
Check ($html.Contains('Bot Tester 1') -and $html -match 'ls-badge">Password') 'website: the stream now shows Password'
$v2 = Start-Viewer 'viewer2' 'nope' 10
$v2 | Wait-Process -Timeout 40 -ErrorAction SilentlyContinue
# Canary's connection guard (Ban::acceptConnection) refuses, for 3 s and without a word, an address's 6th connection
# within 5-second gaps that comes half a second or less after the one before: every client here is 127.0.0.1, and
# viewer 3 right behind viewer 2 was cut off at connect (client launch chat, 2026-10-04). A pause breaks the run
Start-Sleep -Seconds 6
$v3 = Start-Viewer 'viewer3' 'secret' 15
# (the livestream viewer chat, 2026-10-14, f05) a viewer with the Lunaris Client's kind of client can't read this stream
# (the streamer, a bot, logs in as the Standard Client's kind): it is refused, with the words for a stream from another
# client. The same pause before it (the connection guard)
Start-Sleep -Seconds 6
$v4 = Start-Viewer 'viewer4' 'secret' 10 -Lunaris

Check (Wait-Phase 'done' 120) 'the test ends (phase "done")'
$test | Wait-Process -Timeout 200 -ErrorAction SilentlyContinue
foreach ($v in @($v1, $v3, $v4)) { $v | Wait-Process -Timeout 60 -ErrorAction SilentlyContinue }

$testLines = Get-Content "$out\test.txt"
$testLines | Where-Object { $_ -match '\[test d3_livestream\]' } | ForEach-Object { Write-Host $_ }
Check (@($testLines | Where-Object { $_ -match '\] DONE .* 0 failed' }).Count -eq 1) 'server test d3_livestream: DONE, 0 failed'
$v1Lines = Get-Content "$out\viewer1.txt"; $v2Lines = Get-Content "$out\viewer2.txt"; $v3Lines = Get-Content "$out\viewer3.txt"
Write-Host '--- viewers ---'; $v1Lines + $v2Lines + $v3Lines | ForEach-Object { Write-Host $_ }
Check (-not ($v1Lines -match 'REFUSED') -and ($v1Lines -match 'FAIL after \d+s: .*connection closed')) 'viewer 1 (open stream) watched, then was disconnected by the password'
Check ($v2Lines -match 'REFUSED: Incorrect password') 'viewer 2 (wrong password): refused'
Check ($v3Lines -match '^Bot Tester 1\s+OK') 'viewer 3 (right password): watched and left cleanly'
$v4Text = [string](Get-Content "$out\viewer4.txt" -Raw -ErrorAction SilentlyContinue)
Write-Host ($v4Text.Trim() -replace '\r?\n', ' / ')
Check ($v4Text -match 'REFUSED: Stream Unavailable\r?\n\r?\nThis stream was started in\r?\nanother game client, so it\r?\ncan''t be shown here\.') 'viewer 4 (the Lunaris Client''s kind on a stream from the other kind): refused, told why'

$after = Login-Viewer 'watch'
Check ([int]$after.errorCode -eq 3) "login server after the stream: nobody to watch again (error $($after.errorCode))"
$html = Page
Check ($html.Contains('Nobody is streaming right now.')) 'website after the stream: nobody listed'

Write-Host "Results in $out"
if ($failed -eq 0) { Write-Host 'd3_livestream: PASS'; exit 0 }
Write-Host "d3_livestream: FAIL ($failed)"
exit 1
