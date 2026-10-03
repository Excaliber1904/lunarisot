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
$cases = [ordered]@{
	'http' = @('no')
	'https' = @('yes')
	'https-admin' = @('yes', 'admin-allow.txt')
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
	Check (-not ($s -match '\$\{|\$php|\$listen|\$tls_lines|\$hsts|\$acme|\$redirect_server|\$ADMIN_ALLOW')) "${name}: no shell variable left in the file"
	Check ($s.Contains('$request_uri') -and $s.Contains('$binary_remote_addr') -and $s.Contains('try_files $uri $uri/ /index.php?$query_string;')) "${name}: nginx's own variables kept"
	Check (([regex]::Matches($s, 'fastcgi_pass unix:/run/php/php8\.3-fpm\.sock;')).Count -eq 2 -and ([regex]::Matches($s, 'fastcgi_hide_header X-Powered-By;')).Count -eq 2 -and ([regex]::Matches($s, 'fastcgi_hide_header X-Frame-Options;')).Count -eq 2) "${name}: PHP in two places only (site, admin), PHP's header copies hidden"
	Check (([regex]::Matches($s, 'location ~ \\\.php\$ \{ return 404; \}')).Count -eq 2) "${name}: any other .php answers 404 (site and admin)"
	$entry = [regex]::Match($s, 'location ~ \^/\((index\\\.php\|tools.*?)\)\$ \{').Groups[1].Value
	$routerSite = ($routerList -split '\|admin/index\\\.php\|admin/tools/\[a-z_\]\+\\\.php') -join ''
	Check ($entry -ne '' -and $entry -eq $routerSite) "${name}: the PHP entry points match setup/php-router.php"
	Check ($s.Contains('add_header X-Content-Type-Options "nosniff" always;') -and $s.Contains('add_header X-Frame-Options "SAMEORIGIN" always;') -and $s.Contains('add_header Referrer-Policy "strict-origin-when-cross-origin" always;') -and $s.Contains('add_header Permissions-Policy')) "${name}: security headers on everything nginx sends"
	Check ($s.Contains('limit_req_zone $tibiaot_login_key zone=tibiaot_login') -and $s.Contains('limit_req zone=tibiaot_login burst=') -and $s.Contains('limit_req zone=tibiaot_create burst=') -and $s.Contains('limit_req zone=tibiaot_captcha burst=') -and $s.Contains('limit_req zone=tibiaot_admin burst=') -and $s.Contains('"~^POST:/(index\.php/)?account/create"') -and $s.Contains('limit_req zone=tibiaot_outfit burst=') -and $s.Contains('"~^/outfit" $binary_remote_addr;')) "${name}: rate limits for login, sign-up, captcha, admin and outfit drawing (POSTs only for the account pages)"
	Check ($s.Contains('location ^~ /.well-known/acme-challenge/ { root /var/www/letsencrypt;')) "${name}: the certificate check path is served"
	Check ($s.Contains('location = /login.php {') -and $s.Contains('proxy_pass http://127.0.0.1:8088/login.php;')) "${name}: the game client login still goes to the login server"
	# the website polish (2026-10-02): the theme's text files compressed, its pictures, fonts and styles cached a week
	Check ($s.Contains('gzip on;') -and $s.Contains('gzip_types text/css application/javascript text/javascript image/svg+xml text/plain;')) "${name}: CSS, scripts and SVG compressed"
	Check ([regex]::IsMatch($s, 'location ~\* \^/\(images/\(lunaris\|items\|monsters\|outfits\|store\|payments\)\|templates/\[a-z0-9_-\]\+\)/\.\+\\\.\(png\|gif\|jpe\?g\|webp\|svg\|ico\|ttf\|css\)\$ \{\s*expires 7d;\s*try_files \$uri =404;\s*\}') -and -not $s.Contains('images/guilds')) "${name}: the site's pictures, fonts and styles cached a week (not uploaded guild logos)"
}
Check (-not $sites['http'].Contains('Strict-Transport-Security') -and $sites['http'].Contains('listen 80;') -and -not $sites['http'].Contains('listen 443')) 'http: no HSTS, plain HTTP site'
foreach ($name in 'https', 'https-admin') {
	$s = $sites[$name]
	Check ($s.Contains('listen 443 ssl http2;') -and $s.Contains('ssl_certificate /etc/letsencrypt/live/play.example.com/fullchain.pem;') -and $s.Contains('add_header Strict-Transport-Security "max-age=31536000" always;')) "${name}: HTTPS with HSTS"
	Check ([regex]::IsMatch($s, 'server \{\s*listen 80;\s*listen \[::\]:80;\s*server_name play\.example\.com;\s*server_tokens off;\s*location \^~ /\.well-known/acme-challenge/[^\n]*\n\s*location / \{ return 301 https://\$host\$request_uri; \}')) "${name}: HTTP only redirects (and answers the certificate check)"
}
Check (-not $sites['https'].Contains('deny all;')) 'no admin list: /admin open (rate-limited)'
Check ([regex]::IsMatch($sites['https-admin'], 'location \^~ /admin \{\s*allow 203\.0\.113\.7;\s*allow 198\.51\.100\.0/24;\s*deny all;\s*limit_req zone=tibiaot_admin')) 'admin list: only the listed addresses reach /admin'
$install = [IO.File]::ReadAllText("$R\deploy\linux\install.sh")
Check ($install.Contains('certbot certonly --webroot -w /var/www/letsencrypt') -and -not $install.Contains('certbot --nginx')) 'certbot fetches the certificate by webroot and never edits nginx'
Check ($install.Contains('--admin-ip) ADMIN_IPS=') -and $install.Contains('ADMIN_IPS_FILE=/etc/tibiaot/admin-ips')) '--admin-ip is an option and is remembered for later runs'

if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'install.sh writes the nginx site as intended'
