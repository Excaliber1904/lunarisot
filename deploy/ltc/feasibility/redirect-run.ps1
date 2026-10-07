# A login never follows a redirect (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md part C; Astra 04's
# B-04): a test build of the Lunaris Client signs in, with a made-up e-mail and password, to a local redirector that
# answers 301, 302, 307 or 308 with the address of a catcher on another port (redirect_test\redirector.php and
# catcher.php on PHP's built-in server, in this run's own folder); the catcher notes whatever reaches it. Our exe since
# c12 follows no redirect: nothing reaches the catcher, and the client says why in plain words. OTClient's own behaviour
# (the exe before c12) sends the e-mail and password on to the catcher, over plain http, for each of the four codes.
# Remember Me too: a device kept for the redirector's /login/token/307 (it answers a sign-in with the password and
# Remember Me with a made-up token), then a sign-in by that token, the next one (the token never sent again: it ends
# with a forget, and the player is told why) and Forget This Device, each answered with a 307: no token goes on. Also a
# GET through g_http (every request, not only the login) and a sign-in to a plain-http address that is not this
# computer: refused before anything is sent. First, the address check on its own (redirect_test\secure_address_test.lua
# with LuaJIT: user parts and look-alike addresses too), and build-ltc.ps1 refusing such a login address before it
# builds. No sign-in to the login server (the client's own start asks it for the news, as always), no game server, no
# real account.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\redirect-run.ps1 -Client <test build folder>
#     [-RedirectPort 8095] [-CatcherPort 8096]
param([Parameter(Mandatory = $true)][string]$Client, [int]$RedirectPort = 8095, [int]$CatcherPort = 8096)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = (Resolve-Path $Client).Path
$exe = "$client\LunarisClient.exe"
if (-not (Test-Path $exe)) { throw "no Lunaris Client at $client" }
if (Get-Process LunarisClient -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe }) { throw "this client is already running: $exe" }
$compact = [regex]::Match([IO.File]::ReadAllText("$client\init.lua"), 'g_app\.setCompactName\("([^"]+)"\)').Groups[1].Value
if (-not $compact -or $compact -eq 'lunarisclient') { throw 'a test build only (build-ltc.ps1 -SettingsName ...): this one shares the players'' settings' }
foreach ($port in $RedirectPort, $CatcherPort) {
	$probe = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback, $port)
	try { $probe.Start() } catch { throw "port $port is in use: choose others (-RedirectPort, -CatcherPort)" } finally { $probe.Stop() }
}
$work = "$R\logs\redirect-run\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
New-Item -ItemType Directory -Force $work | Out-Null
$mod = "$client\mods\lunaris_redirect_test"
$logFile = "$client\$compact.log"
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
function Pick([int]$count) {
	$b = New-Object byte[] $count
	$rng.GetBytes($b)
	return -join ($b | ForEach-Object { 'abcdefghijkmnopqrstuvwxyz23456789'[$_ % 33] })
}
$marker = "redirect-$(Pick 10)@lunarisot.test"
$password = "made-up-$(Pick 12)"
$far = 'http://192.0.2.1:9/login' # (TEST-NET-1: never this computer, never reachable)
$codes = 301, 302, 307, 308

$servers = @()
$otc = $null
try {
	# the login's address check on its own: secure_address_test.lua with LuaJIT, on this build's entergame.lua
	$luajit = "$R\tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe"
	$addressLines = @(& $luajit "$PSScriptRoot\redirect_test\secure_address_test.lua" "$client\modules\client_entergame\entergame.lua")
	$addressExit = $LASTEXITCODE
	$addressLines | Where-Object { $_ -match '^FAIL' } | ForEach-Object { Write-Host "  address: $_" }
	Check ($addressExit -eq 0) "the address check: https, or plain http to this computer only ($(@($addressLines | Where-Object { $_ -match '^DONE' })[0]))"
	# build-ltc.ps1 refuses such a login address too, before it builds anything (each case's output kept apart; a build
	# that did not stop is ended with everything it started)
	$i = 0
	foreach ($bad in 'http://192.0.2.1:9/login', 'http://127.0.0.1:80@evil.example/login', 'https://lunarisot.com#@evil.example/login.php', 'http://127.1:8088/login') {
		$i++
		$build = Start-Process -FilePath powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1",
			'-Out', "$work\build-check", '-LoginUrl', $bad, '-SettingsName', 'lunarisclient-buildcheck') `
			-RedirectStandardOutput "$work\build-check-$i.out" -RedirectStandardError "$work\build-check-$i.err" -NoNewWindow -PassThru
		$null = $build.Handle
		$stopped = $build.WaitForExit(30000)
		if (-not $stopped) {
			& taskkill.exe /PID $build.Id /T /F | Out-Null
			$null = $build.WaitForExit(10000)
		}
		$said = @(Get-Content "$work\build-check-$i.err" -ErrorAction SilentlyContinue | Where-Object { $_ -match '-LoginUrl must' })[0]
		Check ($stopped -and $build.ExitCode -ne 0 -and $said -and -not (Test-Path "$work\build-check")) "build-ltc.ps1 refuses $bad before it builds ($said)"
		if (Test-Path "$work\build-check") { Remove-Item "$work\build-check" -Recurse -Force }
	}

	Copy-Item "$PSScriptRoot\redirect_test\redirector.php", "$PSScriptRoot\redirect_test\catcher.php", "$PSScriptRoot\redirect_test\carried.php" $work
	$env:REDIRECT_CATCHER = "http://127.0.0.1:$CatcherPort"
	$env:REDIRECT_MARKER = $marker
	try {
		foreach ($s in @(@($RedirectPort, 'redirector.php'), @($CatcherPort, 'catcher.php'))) {
			$servers += Start-Process -FilePath "$R\tools\php\php.exe" -ArgumentList '-S', "127.0.0.1:$($s[0])", $s[1] -WorkingDirectory $work `
				-RedirectStandardOutput "$work\php-$($s[0]).out" -RedirectStandardError "$work\php-$($s[0]).err" -WindowStyle Hidden -PassThru
		}
	} finally {
		Remove-Item Env:REDIRECT_CATCHER, Env:REDIRECT_MARKER -ErrorAction SilentlyContinue
	}
	# both servers answer before the client starts (a catcher that never started would hide a followed redirect)
	foreach ($port in $RedirectPort, $CatcherPort) {
		$up = $false
		for ($try = 0; $try -lt 50 -and -not $up; $try++) {
			$probe = New-Object Net.Sockets.TcpClient
			try { $probe.Connect([Net.IPAddress]::Loopback, $port); $up = $true } catch { Start-Sleep -Milliseconds 100 } finally { $probe.Close() }
		}
		if (-not $up) { throw "the test server on port $port did not start ($work\php-$port.err)" }
	}

	if (Test-Path $mod) { Remove-Item $mod -Recurse -Force }
	New-Item -ItemType Directory -Force $mod | Out-Null
	Copy-Item "$PSScriptRoot\redirect_test\*.lua", "$PSScriptRoot\redirect_test\*.otmod" $mod
	[IO.File]::WriteAllText("$mod\targets.txt", "http://127.0.0.1:$RedirectPort`n$marker`n$password`n$far`n", (New-Object Text.UTF8Encoding $false))
	$settingsRoot = Join-Path $env:APPDATA "lunarisot\$compact"
	if (Test-Path $settingsRoot) { Remove-Item $settingsRoot -Recurse -Force }
	Remove-Item "$client\.lunaris-update\sessions.lua", $logFile -Force -ErrorAction SilentlyContinue

	$otc = Start-Process -FilePath $exe -WorkingDirectory $client -PassThru
	$null = $otc.Handle
	$deadline = (Get-Date).AddSeconds(300)
	$lines = @()
	while ((Get-Date) -lt $deadline -and -not $otc.HasExited) {
		Start-Sleep -Milliseconds 300
		if (Test-Path $logFile) {
			$fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite')
			try { $lines = @((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
		}
		if ($lines -match '\[REDIRECT\] DONE') { break }
	}
	$results = @($lines | Where-Object { $_ -match '\[REDIRECT\]' } | ForEach-Object { $_ -replace '^.*\[REDIRECT\] ', '' })
	$results | ForEach-Object { Write-Host "  client: $_" }
	Check ($results -contains 'DONE') 'the client ran every case'
	$hitsA = @(Get-Content "$work\hits-a.log" -ErrorAction SilentlyContinue)
	$hitsB = @(Get-Content "$work\hits-b.log" -ErrorAction SilentlyContinue)
	$hitsA | ForEach-Object { Write-Host "  redirector: $_" }
	$hitsB | ForEach-Object { Write-Host "  catcher: $_" }
	foreach ($code in $codes) {
		$line = @($results | Where-Object { $_ -like "login $code *" })[0]
		Check (@($hitsA | Where-Object { $_ -like "POST /login/$code *" }).Count -eq 1) "$code`: the sign-in reached the redirector"
		$caught = @($hitsB | Where-Object { $_ -like "* /caught/login/$code *" })
		Check ($caught.Count -eq 0) "$code`: nothing went on to the catcher ($(if ($caught.Count) { $caught -join '; ' } else { 'none' }))"
		Check ($line -like '*box: The login server tried to send your sign-in to another address*') "$code`: the client says why ($line)"
	}
	# Remember Me: two devices kept (sign-ins with the password), the token sign-in, the forget that ends its token at the
	# next sign-in and Forget This Device's: each reached the redirector and went no further
	Check (@($hitsA | Where-Object { $_ -like 'POST /login/token/307 * password' }).Count -eq 2) 'Remember Me: two sign-ins with the password kept a device each'
	$setup = @($results | Where-Object { $_ -like 'token setup *' })[0]
	Check ($setup -like 'token setup remembered=1 *') "Remember Me: a device kept for the redirector's address ($setup)"
	Check (@($hitsA | Where-Object { $_ -like 'POST /login/token/307 * token' }).Count -eq 1) 'Remember Me: the sign-in by token reached the redirector once'
	$token = @($results | Where-Object { $_ -like 'token 307 *' })[0]
	Check ($token -like 'token 307 posts=1 remembered=1 box: The login server tried to send your sign-in to another address*') "Remember Me: the client says why ($token)"
	$again = @($results | Where-Object { $_ -like 'token again *' })[0]
	Check ($again -like 'token again posts=1 err=http_redirect_refused::307 remembered=0 box: Last time, the login server tried to send your sign-in to another address. For your safety, please enter your password.') "Remember Me: the next sign-in sends no token, ends it with a forget and says why ($again)"
	$setup2 = @($results | Where-Object { $_ -like 'token setup2 *' })[0]
	Check ($setup2 -like 'token setup2 remembered=1 *') "Forget This Device: a new device kept ($setup2)"
	$forget = @($results | Where-Object { $_ -like 'forget 307 *' })[0]
	Check ($forget -like 'forget 307 posts=1 err=http_redirect_refused::307 remembered=0') "Forget This Device: refused as a redirect, the device gone here ($forget)"
	Check (@($hitsA | Where-Object { $_ -like 'POST /login/token/307 * forget' }).Count -eq 2) 'Remember Me and Forget This Device: both forgets reached the redirector'
	$caughtToken = @($hitsB | Where-Object { $_ -like '* /caught/login/token/*' })
	Check ($caughtToken.Count -eq 0) "Remember Me and Forget: no token went on to the catcher ($(if ($caughtToken.Count) { $caughtToken -join '; ' } else { 'none' }))"
	$getLine = @($results | Where-Object { $_ -like 'get 301 *' })[0]
	Check ($getLine -eq 'get 301 err=http_redirect_refused::301' -and @($hitsA | Where-Object { $_ -like 'GET /get/301 *' }).Count -eq 1 -and
		@($hitsB | Where-Object { $_ -like '* /caught/get/*' }).Count -eq 0) "a GET through g_http follows no redirect either ($getLine)"
	$farLine = @($results | Where-Object { $_ -like 'far *' })[0]
	Check ($farLine -like '*posts=0 box: This client sends your login only over a secure connection*') "a plain-http address that is not this computer gets nothing ($farLine)"
	# (the log read again once the client has closed: errors at its exit count too)
	[void]$otc.CloseMainWindow()
	if (-not $otc.WaitForExit(15000)) { Stop-Process -Id $otc.Id -Force -ErrorAction SilentlyContinue }
	$fs = [IO.File]::Open($logFile, 'Open', 'Read', 'ReadWrite')
	try { $lines = @((New-Object IO.StreamReader($fs)).ReadToEnd() -split "`r?`n") } finally { $fs.Dispose() }
	$errors = @($lines | Where-Object { $_ -cmatch '\[error\]|LUA ERROR|ERROR:|stack traceback|attempt to (call|index|compare|perform)' })
	$errors | Select-Object -First 8 | ForEach-Object { Write-Host "  log: $_" }
	Check ($errors.Count -eq 0) "the client's log has no Lua error, its exit included ($($errors.Count))"
} catch {
	Write-Host "FAIL the run stopped: $_"
	$failed++
} finally {
	if ($otc -and -not $otc.HasExited) {
		[void]$otc.CloseMainWindow()
		if (-not $otc.WaitForExit(15000)) { Stop-Process -Id $otc.Id -Force -ErrorAction SilentlyContinue }
	}
	foreach ($s in $servers) { if (-not $s.HasExited) { Stop-Process -Id $s.Id -Force -ErrorAction SilentlyContinue } }
	Copy-Item $logFile "$work\client.log" -Force -ErrorAction SilentlyContinue
	Remove-Item $mod -Recurse -Force -ErrorAction SilentlyContinue
	Remove-Item "$client\.lunaris-update\sessions.lua" -Force -ErrorAction SilentlyContinue
}
Write-Host "evidence: $work"
if ($failed) { Write-Host "VERDICT FAIL: $failed check(s) failed"; exit 1 }
Write-Host 'VERDICT PASS'
