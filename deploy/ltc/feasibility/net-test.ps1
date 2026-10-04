# HTTPS trust and size caps against local servers (client launch chat, 2026-10-04; deploy/ltc/cxx/c2-https-trust.diff
# and c3-size-caps.diff; deploy/CLIENT-LAUNCH-RESEARCH.md 9: "our CA bundle works without the system store; the local
# self-signed listener is refused; never a plain-HTTP request; an oversized Content-Length is refused").
# Builds a test client with the net_test mod (the OTClient release's exe, or ours with -Exe), then runs it against:
#   - a small web server of our own on 127.0.0.1:18081 with scripted answers (exact and oversized bodies, a stated
#     length of 1 GB, many chunks, gzip it was not asked for, a cut answer), which logs each request's first line and
#     whether it asked for gzip;
#   - a recorder on 127.0.0.1:18082 that logs what each connection sends first (TLS or plain HTTP): OTClient's C++
#     LoginHttp must never resend a failed HTTPS login over plain HTTP;
#   - openssl s_server (portable git's) on 127.0.0.1:18443 with a certificate for "localhost" from a test CA that only
#     the test client's cacert.pem holds, and on 127.0.0.1:18444 with a self-signed one nobody trusts.
# The test CA, keys and certificates are made fresh in %TEMP% and deleted at the end (never in git, never printed).
# The release exe is the negative control: it reports its own results and the script only fails for ours.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\net-test.ps1 [-Exe C:\ltcb\bin\otclient_gl_x64.exe] [-NoBuild]
param([string]$Exe = '', [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$which = if ($Exe) { 'ours' } else { 'release' }
$settings = "lunarisclient-net$which"
$out = "$R\deploy\out\net-$which"
$client = "$out\LunarisClient"
$openssl = "$R\tools\git\mingw64\bin\openssl.exe"
if (-not (Test-Path $openssl)) { throw "missing $openssl (portable git's OpenSSL)" }

if (-not $NoBuild) {
	$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$R\deploy\ltc\build-ltc.ps1", '-Out', $out, '-SettingsName', $settings, '-TestMods', "$PSScriptRoot\net_test")
	if ($Exe) { $arguments += @('-Exe', (Resolve-Path $Exe).Path) }
	$p = Start-Process powershell.exe -ArgumentList $arguments -RedirectStandardOutput "$out.build.txt" -RedirectStandardError "$out.build.err.txt" -WindowStyle Hidden -PassThru -Wait
	if ($p.ExitCode -ne 0) { throw "building the test client failed ($out.build.txt)" }
}

$work = "$env:TEMP\lunaris-net-test"
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force "$work\www" | Out-Null
$serverLog = "$work\server.log"
$jobs = @(); $procs = @()
try {
	# 1. the test CA and the two server certificates (openssl's own output goes to files)
	$cnf = "$work\min.cnf"
	[IO.File]::WriteAllText($cnf, "[req]`ndistinguished_name = dn`nprompt = no`n[dn]`nCN = unused`n[ca]`nbasicConstraints = critical, CA:TRUE`nkeyUsage = critical, keyCertSign, cRLSign`nsubjectKeyIdentifier = hash`n[srv]`nbasicConstraints = CA:FALSE`nkeyUsage = digitalSignature, keyEncipherment`nextendedKeyUsage = serverAuth`nsubjectAltName = DNS:localhost`n", (New-Object Text.UTF8Encoding $false))
	function Invoke-OpenSsl([string[]]$arguments) {
		$q = Start-Process -FilePath $openssl -ArgumentList $arguments -WorkingDirectory $work -RedirectStandardOutput "$work\openssl.out.txt" -RedirectStandardError "$work\openssl.err.txt" -WindowStyle Hidden -PassThru -Wait
		if ($q.ExitCode -ne 0) { throw "openssl $($arguments[0]) failed: $(Get-Content "$work\openssl.err.txt" -Raw)" }
	}
	Invoke-OpenSsl @('req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', 'ca.key', '-out', 'ca.pem', '-days', '2', '-subj', '/CN=LunarisOT-Net-Test-CA', '-config', 'min.cnf', '-extensions', 'ca')
	Invoke-OpenSsl @('req', '-newkey', 'rsa:2048', '-nodes', '-keyout', 'srv.key', '-out', 'srv.csr', '-subj', '/CN=localhost', '-config', 'min.cnf')
	Invoke-OpenSsl @('x509', '-req', '-in', 'srv.csr', '-CA', 'ca.pem', '-CAkey', 'ca.key', '-CAcreateserial', '-out', 'srv.pem', '-days', '2', '-extfile', 'min.cnf', '-extensions', 'srv')
	Invoke-OpenSsl @('req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', 'self.key', '-out', 'self.pem', '-days', '2', '-subj', '/CN=localhost', '-config', 'min.cnf', '-extensions', 'srv')
	# s_server -HTTP sends a file as the whole answer, headers included; this build reads it in text mode, which turns
	# CR LF into LF (IX then never finds the headers' end), so the file has CR CR LF
	[IO.File]::WriteAllText("$work\www\ok.txt", "HTTP/1.1 200 OK`r`r`nContent-Length: 2`r`r`nConnection: close`r`r`n`r`r`nok", (New-Object Text.UTF8Encoding $false))

	# 2. the test client trusts the test CA too (its own cacert.pem only)
	$bundle = "$client\cacert.pem"
	$caText = [IO.File]::ReadAllText("$work\ca.pem")
	$original = [IO.File]::ReadAllText($bundle)
	if (-not $original.Contains($caText.Trim())) { [IO.File]::AppendAllText($bundle, "`n" + $caText) }

	# 3. the servers (loopback only: no firewall prompt)
	$server = {
		param($httpPort, $rawPort, $log, $seconds)
		$enc = [Text.Encoding]::ASCII
		$http = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, $httpPort)
		$raw = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, $rawPort)
		$http.Start(); $raw.Start()
		$zeros = New-Object byte[] (10MB)
		$ms = New-Object IO.MemoryStream
		$gz = New-Object IO.Compression.GZipStream($ms, [IO.Compression.CompressionMode]::Compress, $true)
		$gz.Write($zeros, 0, $zeros.Length); $gz.Close()
		$gzip = $ms.ToArray()
		Add-Content -LiteralPath $log 'ready'
		$end = (Get-Date).AddSeconds($seconds)
		function Send($stream, [byte[]]$bytes) { $stream.Write($bytes, 0, $bytes.Length) }
		function Text($stream, [string]$text) { Send $stream ($enc.GetBytes($text)) }
		while ((Get-Date) -lt $end) {
			if ($raw.Pending()) {
				$c = $raw.AcceptTcpClient()
				try {
					$c.ReceiveTimeout = 3000
					$s = $c.GetStream()
					$buf = New-Object byte[] 4096
					$n = 0
					try { $n = $s.Read($buf, 0, $buf.Length) } catch { }
					$first = if ($n -le 0) { 'EMPTY' } elseif ($buf[0] -eq 0x16) { 'TLS' } else { ($enc.GetString($buf, 0, $n) -split "`r`n")[0] }
					Add-Content -LiteralPath $log "raw $first"
				} catch { } finally { $c.Close() }
				continue
			}
			if (-not $http.Pending()) { Start-Sleep -Milliseconds 10; continue }
			$c = $http.AcceptTcpClient()
			try {
				$c.ReceiveTimeout = 5000; $c.SendTimeout = 5000; $c.NoDelay = $true
				$s = $c.GetStream()
				$head = ''
				$buf = New-Object byte[] 8192
				while ($head -notmatch "`r`n`r`n" -and $head.Length -lt 65536) {
					$n = $s.Read($buf, 0, $buf.Length)
					if ($n -le 0) { break }
					$head += $enc.GetString($buf, 0, $n)
				}
				$lines = $head -split "`r`n"
				$path = ($lines[0] -split ' ')[1]
				$ae = @($lines | Where-Object { $_ -match '^Accept-Encoding:' })
				Add-Content -LiteralPath $log ("http $($lines[0]) | " + $(if ($ae.Count) { $ae -join ',' } else { 'no-accept-encoding' }))
				switch ($path) {
					'/ok' { Text $s "HTTP/1.1 200 OK`r`nContent-Length: 2`r`nConnection: close`r`n`r`nok" }
					'/post' { Text $s "HTTP/1.1 200 OK`r`nContent-Type: application/json`r`nContent-Length: 11`r`nConnection: close`r`n`r`n{`"ok`":true}" }
					'/exact' { Text $s ("HTTP/1.1 200 OK`r`nContent-Length: 1000`r`nConnection: close`r`n`r`n" + ('a' * 1000)) }
					'/over' { Text $s ("HTTP/1.1 200 OK`r`nContent-Length: 1001`r`nConnection: close`r`n`r`n" + ('a' * 1001)) }
					'/big-cl' {
						# a stated 1 GB; at most 300 MB really sent (the release exe's control holds what comes)
						Text $s "HTTP/1.1 200 OK`r`nContent-Length: 1000000000`r`nConnection: close`r`n`r`n"
						$block = New-Object byte[] 65536
						for ($i = 0; $i -lt 4800; $i++) { Send $s $block }
					}
					'/chunked-small' {
						Text $s "HTTP/1.1 200 OK`r`nTransfer-Encoding: chunked`r`nConnection: close`r`n`r`n"
						for ($i = 0; $i -lt 10; $i++) { Text $s ("400`r`n" + ('b' * 1024) + "`r`n") }
						Text $s "0`r`n`r`n"
					}
					'/chunked-many' {
						Text $s "HTTP/1.1 200 OK`r`nTransfer-Encoding: chunked`r`nConnection: close`r`n`r`n"
						$chunk = $enc.GetBytes("4000`r`n" + ('c' * 16384) + "`r`n")
						for ($i = 0; $i -lt 200; $i++) { Send $s $chunk }
						Text $s "0`r`n`r`n"
					}
					'/gzip' {
						Text $s "HTTP/1.1 200 OK`r`nContent-Encoding: gzip`r`nContent-Length: $($gzip.Length)`r`nConnection: close`r`n`r`n"
						Send $s $gzip
					}
					'/short' { Text $s ("HTTP/1.1 200 OK`r`nContent-Length: 1000`r`nConnection: close`r`n`r`n" + ('d' * 10)) }
					default { Text $s "HTTP/1.1 404 Not Found`r`nContent-Length: 0`r`nConnection: close`r`n`r`n" }
				}
			} catch { } finally { $c.Close() }
		}
		$http.Stop(); $raw.Stop()
	}
	$jobs += Start-Job -ScriptBlock $server -ArgumentList 18081, 18082, $serverLog, 300
	$procs += Start-Process -FilePath $openssl -ArgumentList 's_server', '-accept', '127.0.0.1:18443', '-cert', "$work\srv.pem", '-key', "$work\srv.key", '-HTTP', '-quiet' -WorkingDirectory "$work\www" -RedirectStandardOutput "$work\s_server1.txt" -RedirectStandardError "$work\s_server1.err.txt" -WindowStyle Hidden -PassThru
	$procs += Start-Process -FilePath $openssl -ArgumentList 's_server', '-accept', '127.0.0.1:18444', '-cert', "$work\self.pem", '-key', "$work\self.key", '-HTTP', '-quiet' -WorkingDirectory "$work\www" -RedirectStandardOutput "$work\s_server2.txt" -RedirectStandardError "$work\s_server2.err.txt" -WindowStyle Hidden -PassThru
	$ready = $false
	for ($i = 0; $i -lt 100 -and -not $ready; $i++) {
		Start-Sleep -Milliseconds 200
		$ready = (Test-Path $serverLog) -and ((Get-Content $serverLog) -contains 'ready')
	}
	if (-not $ready) { throw 'the local web server did not start' }
	Start-Sleep -Seconds 1

	# 4. the plan, then the client (its memory watched: an answer that is not stopped grows it)
	$h = 'http://127.0.0.1:18081'
	$plan = @(
		@{ name = 'http_ok'; kind = 'get'; url = "$h/ok" },
		@{ name = 'post_ok'; kind = 'post'; url = "$h/post" },
		@{ name = 'cap_exact'; kind = 'get'; url = "$h/exact"; maxBytes = 1000 },
		@{ name = 'cap_over'; kind = 'get'; url = "$h/over"; maxBytes = 1000 },
		@{ name = 'cap_big_cl'; kind = 'get'; url = "$h/big-cl"; timeout = 15 },
		@{ name = 'cap_chunked_small'; kind = 'get'; url = "$h/chunked-small"; maxBytes = 20000 },
		@{ name = 'cap_chunked_many'; kind = 'get'; url = "$h/chunked-many"; maxBytes = 1048576 },
		@{ name = 'gzip'; kind = 'get'; url = "$h/gzip"; maxBytes = 1048576 },
		@{ name = 'short'; kind = 'get'; url = "$h/short"; timeout = 5 },
		@{ name = 'dl_exact'; kind = 'download'; url = "$h/exact"; maxBytes = 1000 },
		@{ name = 'dl_over'; kind = 'download'; url = "$h/over"; maxBytes = 1000 },
		@{ name = 'tls_trusted'; kind = 'get'; url = 'https://localhost:18443/ok.txt' },
		@{ name = 'tls_wrong_host'; kind = 'get'; url = 'https://127.0.0.1:18443/ok.txt' },
		@{ name = 'tls_untrusted'; kind = 'get'; url = 'https://localhost:18444/ok.txt' },
		@{ name = 'login_no_http'; kind = 'login'; host = '127.0.0.1'; path = '/login'; port = 18082; timeout = 15 },
		@{ name = 'public_google'; kind = 'get'; url = 'https://www.google.com/generate_204' },
		@{ name = 'public_cloudflare'; kind = 'get'; url = 'https://www.cloudflare.com/cdn-cgi/trace' }
	)
	[IO.File]::WriteAllText("$client\net-test-plan.json", ($plan | ConvertTo-Json -Depth 3), (New-Object Text.UTF8Encoding $false))
	$results = "$env:APPDATA\lunarisot\$settings\$settings\net-test-results.txt"
	if (Test-Path -LiteralPath $results) { Remove-Item -LiteralPath $results -Force }
	$c = Start-Process -FilePath "$client\LunarisClient.exe" -WorkingDirectory $client -PassThru
	$peak = 0
	$deadline = (Get-Date).AddMinutes(6)
	while (-not $c.HasExited -and (Get-Date) -lt $deadline) {
		try { $c.Refresh(); if ($c.PeakWorkingSet64 -gt $peak) { $peak = $c.PeakWorkingSet64 } } catch { }
		Start-Sleep -Milliseconds 100
	}
	if (-not $c.HasExited) { $c.Kill(); throw 'the client did not finish in 6 minutes' }
	$facts = @{}
	if (Test-Path -LiteralPath $results) {
		foreach ($line in [IO.File]::ReadAllLines($results)) { if ($line -match '^(\S+) (.*)$') { $facts[$Matches[1]] = $Matches[2] } }
	}
	$log = @(Get-Content $serverLog)
} finally {
	foreach ($q in $procs) { if (-not $q.HasExited) { Stop-Process -Id $q.Id -Force -ErrorAction SilentlyContinue } }
	foreach ($j in $jobs) { Stop-Job $j -ErrorAction SilentlyContinue; Remove-Job $j -Force -ErrorAction SilentlyContinue }
	if (Test-Path "$client\net-test-plan.json") { Remove-Item "$client\net-test-plan.json" -Force }
}
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue

# 5. what came back
Write-Host "net-test ($which exe), peak memory $([Math]::Round($peak / 1MB)) MB"
foreach ($step in $plan) { Write-Host ("  {0,-18} {1}" -f $step.name, $facts[$step.name]) }
Write-Host 'server log:'
$log | Where-Object { $_ -ne 'ready' } | ForEach-Object { Write-Host "  $_" }
if (-not $facts.ContainsKey('done')) { Write-Host 'FAIL: the client wrote no results'; exit 1 }
if ($which -eq 'release') { Write-Host 'net-test: the release exe is the control (no pass/fail)'; exit 0 }

$failed = 0
function Expect([string]$name, [scriptblock]$ok, [string]$what) {
	$f = $facts[$name]
	$err = if ($f -match 'err=(\S+)') { $Matches[1] } else { '?' }
	$size = if ($f -match 'size=(-?\d+)') { [int64]$Matches[1] } else { -99 }
	$ms = if ($f -match 'ms=(\d+)') { [int]$Matches[1] } else { -1 }
	$pass = & $ok $err $size $ms
	Write-Host ("{0} {1}: {2}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $name, $what)
	if (-not $pass) { $script:failed++ }
}
Expect 'http_ok' { param($e, $s) $e -eq 'none' -and $s -eq 2 } 'a plain answer arrives whole'
Expect 'post_ok' { param($e, $s) $e -eq 'none' -and $s -eq 11 } 'a POST answer arrives whole'
Expect 'cap_exact' { param($e, $s) $e -eq 'none' -and $s -eq 1000 } 'an answer of exactly its cap arrives'
Expect 'cap_over' { param($e) $e -eq 'http_error::too_large' } 'one byte over the cap is refused'
Expect 'cap_big_cl' { param($e, $s, $ms) $e -eq 'http_error::too_large' -and $ms -lt 5000 } 'a stated 1 GB is refused at once'
Expect 'cap_chunked_small' { param($e, $s) $e -eq 'none' -and $s -eq 10240 } 'a chunked answer under its cap arrives whole'
Expect 'cap_chunked_many' { param($e) $e -eq 'http_error::too_large' } 'many small chunks past the cap are refused'
Expect 'gzip' { param($e, $s) $e -ne 'none' -or $s -le 1048576 } 'gzip the client did not ask for never grows past the cap'
Expect 'short' { param($e) $e -ne 'none' } 'an answer cut short is an error'
Expect 'dl_exact' { param($e, $s) $e -eq 'none' -and $s -eq 1000 } 'a download of exactly its signed size arrives'
Expect 'dl_over' { param($e) $e -eq 'http_error::too_large' } 'a download past its signed size stops'
Expect 'tls_trusted' { param($e, $s) $e -eq 'none' -and $s -eq 2 } 'a certificate from a CA in our cacert.pem (not in Windows) is trusted'
Expect 'tls_wrong_host' { param($e) $e -ne 'none' } 'a trusted certificate for another host name is refused'
Expect 'tls_untrusted' { param($e) $e -ne 'none' } 'a self-signed certificate is refused'
Expect 'login_no_http' { param($e) $e -like 'failed:*' } 'the C++ login over HTTPS fails against a non-TLS listener'
$gzipLine = @($log | Where-Object { $_ -like 'http GET /gzip*' })
$asked = $gzipLine.Count -gt 0 -and $gzipLine[0] -notlike '*no-accept-encoding'
Write-Host ("{0} gzip_not_asked: the client asks for no gzip" -f $(if (-not $asked -and $gzipLine.Count) { 'PASS' } else { 'FAIL' }))
if ($asked -or -not $gzipLine.Count) { $failed++ }
$plain = @($log | Where-Object { $_ -like 'raw POST*' })
$tls = @($log | Where-Object { $_ -eq 'raw TLS' })
Write-Host ("{0} login_never_plain: the failed HTTPS login was not resent over plain HTTP (TLS {1}, plain {2})" -f $(if ($plain.Count -eq 0 -and $tls.Count -ge 1) { 'PASS' } else { 'FAIL' }), $tls.Count, $plain.Count)
if ($plain.Count -ne 0 -or $tls.Count -lt 1) { $failed++ }
if ($failed) { Write-Host "net-test (ours): $failed failed"; exit 1 }
Write-Host 'net-test (ours): all passed'
