# Checks the nginx site that deploy/linux/install.sh writes (runs install.sh's own write_nginx with the portable Git
# bash): for HTTP, HTTPS and HTTPS with an admin allow-list. PHP only at MyAAC's entry points (the same list as the
# local router setup/php-router.php), the security headers with PHP's copies hidden, HSTS only on HTTPS, the redirect
# and the certificate check path, the rate limits and the admin list. nginx's own `nginx -t` runs on the VPS
# (install.sh stops when it fails).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\install-nginx-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([IO.Path]::GetTempPath()) "lunaris-install-nginx"
New-Item -ItemType Directory -Force $work | Out-Null
function Write-Lf([string]$src, [string]$dst) {
	$text = [IO.File]::ReadAllText($src) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($dst, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $false))
}
Write-Lf "$R\deploy\linux\install.sh" "$work\install.sh"
Write-Lf "$R\deploy\tests\install-nginx-check.sh" "$work\check.sh"
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }

[IO.File]::WriteAllText("$work\admin-allow.txt", "`t`tallow 203.0.113.7;`n`t`tallow 198.51.100.0/24;`n`t`tdeny all;", (New-Object Text.UTF8Encoding $false))
# what "Cloudflare" answers in the last case (made-up ranges: 10 IPv4, 5 IPv6, and a junk line that must be dropped)
$cfTest = @(1..10 | ForEach-Object { "192.0.$_.0/24" }) + @(1..5 | ForEach-Object { "2001:db8:$($_)::/48" }) + @('<html>not a range</html>')
[IO.File]::WriteAllText("$work\cf-list.txt", ($cfTest -join "`n") + "`n", (New-Object Text.UTF8Encoding $false))
$cases = [ordered]@{
	'http' = @('no')
	'https' = @('yes')
	'https-admin' = @('yes', 'admin-allow.txt')
	'https-cf' = @('yes', '-', 'cf-list.txt')
}
$sites = @{}
Push-Location $work
try {
	foreach ($name in $cases.Keys) {
		& "$R\tools\git\bin\bash.exe" check.sh install.sh "site-$name.conf" @($cases[$name])
		if ($LASTEXITCODE -ne 0) { throw "write_nginx failed for $name ($LASTEXITCODE)" }
		$sites[$name] = [IO.File]::ReadAllText("$work\site-$name.conf")
	}
} finally { Pop-Location }

$router = [IO.File]::ReadAllText("$R\setup\php-router.php")
$routerList = [regex]::Match($router, "TIBIAOT_PHP_ENTRY_POINTS = '#\^/\((.*?)\)\$#'").Groups[1].Value
foreach ($name in $sites.Keys) {
	$s = $sites[$name]
	Check (($s.ToCharArray() | Where-Object { $_ -eq '{' }).Count -eq ($s.ToCharArray() | Where-Object { $_ -eq '}' }).Count) "${name}: braces balanced"
	Check (-not ($s -match '\$\{|\$php|\$listen|\$tls_lines|\$hsts|\$acme|\$redirect_server|\$default_server|\$CF_REAL_IP|\$ADMIN_ALLOW')) "${name}: no shell variable left in the file"
	# the visitor's real address behind Cloudflare, only from Cloudflare's ranges (overnight chat, 2026-10-04)
	$realFrom = @([regex]::Matches($s, '(?m)^set_real_ip_from (\S+);$') | ForEach-Object { $_.Groups[1].Value })
	Check ($s.Contains("`nreal_ip_header CF-Connecting-IP;`n") -and $realFrom.Count -gt 0 -and -not $s.Contains('set_real_ip_from 0.0.0.0') -and -not ($realFrom -match '<|>')) "${name}: the real address comes from CF-Connecting-IP, only from listed ranges ($($realFrom.Count))"
	# any other host name goes to the site's own name (Phase 5 finding (20))
	$scheme = if ($name -eq 'http') { 'http' } else { 'https' }
	Check ([regex]::IsMatch($s, 'server \{\s*listen 80 default_server;\s*listen \[::\]:80 default_server;\s*server_name _;\s*server_tokens off;\s*access_log /var/log/nginx/access\.log tibiaot;\s*return 301 ' + $scheme + '://play\.example\.com\$request_uri;\s*\}')) "${name}: other host names on port 80 are redirected to ${scheme}://play.example.com"
	Check ($s.Contains('$request_uri') -and $s.Contains('$binary_remote_addr') -and $s.Contains('try_files $uri $uri/ /index.php?$query_string;')) "${name}: nginx's own variables kept"
	Check (([regex]::Matches($s, 'fastcgi_pass unix:/run/php/php8\.3-fpm\.sock;')).Count -eq 2 -and ([regex]::Matches($s, 'fastcgi_hide_header X-Powered-By;')).Count -eq 2 -and ([regex]::Matches($s, 'fastcgi_hide_header X-Frame-Options;')).Count -eq 2) "${name}: PHP in two places only (site, admin), PHP's header copies hidden"
	Check (([regex]::Matches($s, 'location ~ \\\.php\$ \{ return 404; \}')).Count -eq 2) "${name}: any other .php answers 404 (site and admin)"
	$entry = [regex]::Match($s, 'location ~ \^/\((index\\\.php\|tools.*?)\)\$ \{').Groups[1].Value
	$routerSite = ($routerList -split '\|admin/index\\\.php\|admin/tools/\[a-z_\]\+\\\.php') -join ''
	Check ($entry -ne '' -and $entry -eq $routerSite) "${name}: the PHP entry points match setup/php-router.php"
	Check ($s.Contains('add_header X-Content-Type-Options "nosniff" always;') -and $s.Contains('add_header X-Frame-Options "SAMEORIGIN" always;') -and $s.Contains('add_header Referrer-Policy "strict-origin-when-cross-origin" always;') -and $s.Contains('add_header Permissions-Policy')) "${name}: security headers on everything nginx sends"
	# the Lunaris Client's update feed (client launch chat, 2026-10-04): served as files although its release and lists
	# are .json (a ^~ prefix: nginx tries no regex location after it, so the rule that hides .json can't reach them), the
	# release never kept, the rest kept for good, and no add_header in it (that would drop the security headers above)
	$feed = [regex]::Match($s, '(?s)location \^~ /files/update/ \{(.*?)\n\t\}').Groups[1].Value
	Check ($feed.Contains('expires max;') -and $feed.Contains('try_files $uri =404;') -and $feed.Contains('location ~ /release\.json$ { expires epoch; try_files $uri =404; }') -and -not $feed.Contains('add_header') -and $s.IndexOf('location ^~ /files/update/') -gt 0) "${name}: the update feed's files are served (its .json too), the release never kept"
	Check ($s.Contains('limit_req_zone $tibiaot_login_key zone=tibiaot_login') -and $s.Contains('limit_req zone=tibiaot_login burst=') -and $s.Contains('limit_req zone=tibiaot_create burst=') -and $s.Contains('limit_req zone=tibiaot_captcha burst=') -and $s.Contains('limit_req zone=tibiaot_admin burst=') -and $s.Contains('"~^POST:/(index\.php/)?account/create"') -and $s.Contains('limit_req zone=tibiaot_outfit burst=') -and $s.Contains('"~^/outfit" $binary_remote_addr;') -and $s.Contains('limit_req zone=tibiaot_names burst=') -and $s.Contains('"~^/(index\.php/)?suggest-name" $binary_remote_addr;')) "${name}: rate limits for login, sign-up, captcha, admin, outfit drawing and name ideas (POSTs only for the account pages)"
	Check ($s.Contains('location ^~ /.well-known/acme-challenge/ { root /var/www/letsencrypt;')) "${name}: the certificate check path is served"
	Check ($s.Contains('location = /login.php {') -and $s.Contains('proxy_pass http://127.0.0.1:8088/login.php;')) "${name}: the game client login still goes to the login server"
	# client launch chat (2026-10-04): an outer limit, small bodies, and refusals as HTTP 200 (another status made the
	# clients' C++ login retry over plain HTTP)
	$loginBlock = [regex]::Match($s, '(?s)location = /login\.php \{(.*?)\n\t\}').Groups[1].Value
	Check ($s.Contains('limit_req_zone $binary_remote_addr zone=tibiaot_gamelogin:10m rate=120r/m;') -and $loginBlock.Contains('limit_req zone=tibiaot_gamelogin burst=40 nodelay;') -and $loginBlock.Contains('client_max_body_size 16k;') -and $loginBlock.Contains('error_page 413 429 = @tibiaot_login_busy;')) "${name}: /login.php has its own limit and body cap"
	Check ([regex]::IsMatch($s, 'location @tibiaot_login_busy \{\s*default_type application/json;\s*return 200 ''\{"errorCode":30,"errorMessage":"Too many requests from your connection\. Please wait a moment, then try again\."\}'';\s*\}')) "${name}: a refused game login is answered as HTTP 200 in the login error format"
	# the website polish (2026-10-02): the theme's text files compressed, its pictures, fonts and styles cached a week
	Check ($s.Contains('gzip on;') -and $s.Contains('gzip_types text/css application/javascript text/javascript image/svg+xml text/plain;')) "${name}: CSS, scripts and SVG compressed"
	Check ([regex]::IsMatch($s, 'location ~\* \^/\(images/\(lunaris\|items\|monsters\|outfits\|store\|payments\)\|templates/\[a-z0-9_-\]\+\)/\.\+\\\.\(png\|gif\|jpe\?g\|webp\|svg\|ico\|ttf\|css\)\$ \{\s*expires 7d;\s*try_files \$uri =404;\s*\}') -and -not $s.Contains('images/guilds')) "${name}: the site's pictures, fonts and styles cached a week (not uploaded guild logos)"
	# the access log keeps no password-reset or e-mail code and no payment token (client launch chat's findings (18))
	$logFormat = $s.IndexOf('log_format tibiaot ')
	$servers = @([regex]::Matches($s, '(?s)server \{(.*?)\n\}') | Where-Object { -not $_.Value.Contains('ssl_reject_handshake on;') })
	Check ($logFormat -ge 0 -and $logFormat -lt $s.IndexOf('server {') -and $s.Contains('"$request_method $tibiaot_log_uri $server_protocol"') -and $s.Contains('"$tibiaot_log_referer"') -and -not $s.Contains('$request "')) "${name}: the log format (before the first server) logs the cleaned address and referrer, never the raw request line"
	Check ($servers.Count -ge 2 -and @($servers | Where-Object { -not $_.Value.Contains('access_log /var/log/nginx/access.log tibiaot;') }).Count -eq 0) "${name}: every server that answers requests logs in that format ($($servers.Count))"
}
# what the two maps do, on sample requests (nginx regexes are PCRE; .NET reads these the same way)
$https = $sites['https']
$mapRules = { param([string]$mapName)
	$body = [regex]::Match($https, '(?s)map \$\S+ \$' + $mapName + ' \{(.*?)\n\}').Groups[1].Value
	@([regex]::Matches($body, '"~(.*?)" "(.*?)";') | ForEach-Object { , @($_.Groups[1].Value, $_.Groups[2].Value) })
}
$apply = { param($rules, [string]$value)
	foreach ($rule in $rules) {
		$m = [regex]::Match($value, $rule[0])
		if ($m.Success) { return [regex]::Replace($rule[1], '\$([a-z_]+)', { param($v) $m.Groups[$v.Groups[1].Value].Value }) }
	}
	return $value
}
$uriRules = & $mapRules 'tibiaot_log_uri'
$refRules = & $mapRules 'tibiaot_log_referer'
$samples = [ordered]@{
	'/account/lost/check-code?code=5f2a9c&character=Bot+Tester+3' = '/account/lost/check-code?(hidden)'
	'/index.php/account/lost/check-code?code=5f2a9c' = '/index.php/account/lost/check-code?(hidden)'
	'/account/confirm-email/9b7c1d2e3f' = '/account/confirm-email/(hidden)'
	'/coins/return?order=LX-1&session_id=cs_test_1' = '/coins/return?(hidden)'
	'/?subtopic=lostaccount&action=checkcode&code=5f2a9c' = '/?subtopic=lostaccount&(hidden)'
	# the sign-up's live checks (Astra review 03, A-02): passwords from an old cached page, e-mail addresses
	'/tools/validate.php?password=Secret12&password_confirm=Secret12&uid=0.5' = '/tools/validate.php?(hidden)'
	'/tools/validate.php?email=player%40example.com&uid=0.5' = '/tools/validate.php?(hidden)'
	'/account/manage' = '/account/manage'
	'/highscores?list=experience&page=2' = '/highscores?list=experience&page=2'
}
foreach ($in in $samples.Keys) {
	$out = & $apply $uriRules $in
	Check ($out -eq $samples[$in]) "the log writes $in as $out"
}
$refSamples = [ordered]@{
	'https://play.example.com/account/lost/check-code?code=5f2a9c&character=X' = 'https://play.example.com/account/lost/check-code?(hidden)'
	'https://play.example.com/account/confirm-email/9b7c1d2e3f' = 'https://play.example.com/account/confirm-email/(hidden)'
	'https://www.google.com/search?q=lunarisot' = 'https://www.google.com/search?(hidden)'
	'https://play.example.com/news' = 'https://play.example.com/news'
}
foreach ($in in $refSamples.Keys) {
	$out = & $apply $refRules $in
	Check ($out -eq $refSamples[$in]) "the log writes the referrer $in as $out"
}
Check (-not $sites['http'].Contains('Strict-Transport-Security') -and $sites['http'].Contains('listen 80;') -and -not $sites['http'].Contains('listen 443')) 'http: no HSTS, plain HTTP site'
# Cloudflare's list: the known copy when Cloudflare can't be read, its answer (junk dropped) when it can
$known = @([regex]::Matches($sites['https'], '(?m)^set_real_ip_from (\S+);$') | ForEach-Object { $_.Groups[1].Value })
$installText = [IO.File]::ReadAllText("$R\deploy\linux\install.sh")
$copy = @([regex]::Match($installText, '(?s)CF_IPS_KNOWN=\((.*?)\)').Groups[1].Value -split '\s+' | Where-Object { $_ })
Check ($known.Count -eq 22 -and $copy.Count -eq 22 -and (@(Compare-Object $known $copy).Count -eq 0) -and $known -contains '173.245.48.0/20' -and $known -contains '2c0f:f248::/32') "Cloudflare not reachable: the known copy of its 15 IPv4 and 7 IPv6 ranges is used ($($known.Count))"
$fresh = @([regex]::Matches($sites['https-cf'], '(?m)^set_real_ip_from (\S+);$') | ForEach-Object { $_.Groups[1].Value })
Check ($fresh.Count -eq 15 -and $fresh -contains '192.0.10.0/24' -and $fresh -contains '2001:db8:5::/48' -and -not ($fresh -contains '173.245.48.0/20')) "Cloudflare reachable: its current list is used, a junk line dropped ($($fresh.Count))"
foreach ($name in 'https', 'https-admin', 'https-cf') {
	Check ([regex]::IsMatch($sites[$name], 'server \{\s*listen 443 ssl http2 default_server;\s*listen \[::\]:443 ssl http2 default_server;\s*server_name _;\s*server_tokens off;\s*ssl_reject_handshake on;\s*\}')) "${name}: unknown names over TLS are refused (no certificate shown)"
}
foreach ($name in 'https', 'https-admin') {
	$s = $sites[$name]
	Check ($s.Contains('listen 443 ssl http2;') -and $s.Contains('ssl_certificate /etc/letsencrypt/live/play.example.com/fullchain.pem;') -and $s.Contains('add_header Strict-Transport-Security "max-age=31536000" always;')) "${name}: HTTPS with HSTS"
	Check ([regex]::IsMatch($s, 'server \{\s*listen 80;\s*listen \[::\]:80;\s*server_name play\.example\.com;\s*server_tokens off;\s*access_log /var/log/nginx/access\.log tibiaot;\s*location \^~ /\.well-known/acme-challenge/[^\n]*\n\s*location / \{ return 301 https://\$host\$request_uri; \}')) "${name}: HTTP only redirects (and answers the certificate check)"
}
Check (-not $sites['https'].Contains('deny all;')) 'no admin list: /admin open (rate-limited)'
Check ([regex]::IsMatch($sites['https-admin'], 'location \^~ /admin \{\s*allow 203\.0\.113\.7;\s*allow 198\.51\.100\.0/24;\s*deny all;\s*limit_req zone=tibiaot_admin')) 'admin list: only the listed addresses reach /admin'
$install = [IO.File]::ReadAllText("$R\deploy\linux\install.sh")
Check ($install.Contains('certbot certonly --webroot -w /var/www/letsencrypt') -and -not $install.Contains('certbot --nginx')) 'certbot fetches the certificate by webroot and never edits nginx'
Check ($install.Contains('--admin-ip) ADMIN_IPS=') -and $install.Contains('ADMIN_IPS_FILE=/etc/tibiaot/admin-ips')) '--admin-ip is an option and is remembered for later runs'

if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'install.sh writes the nginx site as intended'
