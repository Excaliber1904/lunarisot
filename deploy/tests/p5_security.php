<?php
// Phase 5 security pass (deploy/WEBSITE-PLAN.md, section 5): the website refuses what the 2026-10-02 review found and
// keeps its protections on. Needs only the website (http://127.0.0.1:8080, PHP's built-in server with
// setup/php-router.php); nothing logs in and nothing is written to the game's tables (the login-lock check uses a
// made-up account and clears its own lock at the end). What only HTTPS on the VPS can show is listed in the tracker.
//   tools\php\php.exe deploy\tests\p5_security.php
// Helper modes (run by the test itself in a separate PHP process that loads MyAAC):
//   --helper reset-login | drop-routes-cache | random
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

// The theme switch (system/template.php, Phase 5 chat 1 finding (5)): its block alone, with switching ON and stand-ins
// for MyAAC's setting and session functions, so no setting, session or database changes. Prints the result as JSON.
//   --template-switch <$_GET as JSON, base64> <remembered template, base64, or ->
if (($argv[1] ?? '') === '--template-switch') {
	$remembered = ($argv[3] ?? '-') === '-' ? '' : (string)base64_decode((string)$argv[3]);
	$session = $remembered !== '' ? ['template' => $remembered] : [];
	function setting(string $key) { return $key === 'core.template_allow_change' ? true : 'tibiacom'; }
	function getSession(string $key) { global $session; return $session[$key] ?? false; }
	function setSession(string $key, $value): void { global $session; $session[$key] = $value; }
	define('SERVER_URL', 'http://localhost:8080/');
	$_SERVER['REQUEST_URI'] = '/';
	$_GET = json_decode((string)base64_decode((string)($argv[2] ?? '')), true) ?: [];
	$src = (string)file_get_contents($root . '/website/system/template.php');
	$a = strpos($src, "\$template_name = setting('core.template');");
	$b = strpos($src, '$themes = Plugins::getThemes();');
	if ($a === false || $b === false) {
		exit("template.php's switch block not found\n");
	}
	eval(substr($src, $a, $b - $a));
	echo json_encode(['template' => $template_name, 'session' => $session['template'] ?? null]);
	exit;
}

if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	global $cache;
	switch ($argv[2] ?? '') {
		case 'reset-login': // the login lock the test set for 127.0.0.1
			$limiter = new \MyAAC\RateLimit('failed_logins', (int)setting('core.account_login_attempts_limit'), (int)setting('core.account_login_ban_time'));
			$limiter->enabled = true;
			$limiter->load();
			$limiter->reset('127.0.0.1');
			echo "reset\n";
			break;
		case 'drop-routes-cache': // the data cache's route list, so the router's stale-cache redirect runs once
			$cache->delete('routes_final');
			echo "dropped\n";
			break;
		case 'random':
			for ($i = 0; $i < 300; $i++) {
				echo generateRandomString(30, true, false, true), "\n";
			}
			break;
		case 'captcha-expired': // a correctly signed and solved challenge that expired a minute ago
			require_once PLUGINS . 'lunaris-security/lib/Captcha.php';
			$c = \LunarisSecurity\Captcha::class;
			$nonce = bin2hex(random_bytes(16));
			$salt = bin2hex(random_bytes(16));
			$key = $c::derive($nonce, $salt, 5, $c::COST, $c::KEY_LENGTH);
			$p = ['algorithm' => $c::ALGORITHM, 'cost' => $c::COST, 'expiresAt' => time() - 60, 'keyLength' => $c::KEY_LENGTH, 'keyPrefix' => bin2hex(substr($key, 0, $c::PREFIX_BYTES)), 'nonce' => $nonce, 'salt' => $salt];
			echo base64_encode(json_encode(['challenge' => ['parameters' => $p, 'signature' => $c::sign($p)], 'solution' => ['counter' => 5, 'derivedKey' => bin2hex($key)]]));
			break;
	}
	exit;
}

$failed = 0;
function p5_check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
/** One request; never follows redirects. Returns [status, headers (lower-case names => list), body]. */
function p5_http(string $method, string $path, array $post = null, string $cookie = '', bool $rawPath = false): array
{
	$c = curl_init(SITE . $path);
	$headers = [];
	curl_setopt_array($c, [
		CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 120, CURLOPT_FOLLOWLOCATION => false,
		CURLOPT_CUSTOMREQUEST => $method, CURLOPT_PATH_AS_IS => $rawPath,
		CURLOPT_HEADERFUNCTION => function ($c, $line) use (&$headers) {
			if (str_contains($line, ':')) {
				[$k, $v] = explode(':', $line, 2);
				$headers[strtolower(trim($k))][] = trim($v);
			}
			return strlen($line);
		},
	]);
	if ($post !== null) {
		curl_setopt($c, CURLOPT_POSTFIELDS, http_build_query($post));
	}
	if ($cookie !== '') {
		curl_setopt($c, CURLOPT_COOKIE, $cookie);
	}
	$body = (string)curl_exec($c);
	$status = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE);
	curl_close($c);
	return [$status, $headers, $body];
}
function p5_helper(string $mode): string
{
	global $root;
	return (string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper ' . $mode . ' 2>&1');
}
/** A session cookie and its CSRF token, from a page with a form. */
function p5_session(string $page = '/account/create'): array
{
	[, $h, $body] = p5_http('GET', $page);
	$cookie = '';
	foreach ($h['set-cookie'] ?? [] as $set) {
		if (preg_match('/^(PHPSESSID=[^;]+)/', $set, $m)) {
			$cookie = $m[1];
		}
	}
	preg_match('/name="csrf_token" value="([0-9a-f]+)"/', $body, $t);
	return [$cookie, $t[1] ?? ''];
}
// script that would run: a tag with an event handler, or a <script> with our marker
function p5_xss_in(string $body): bool
{
	return (bool)preg_match('/<(?:script)[^>]*>\s*alert\(13\d\)|<(?:a|b|img|svg|i|u|strong|div|span|input)\b[^>]*\bon(?:error|mouseover|load|focus)\s*=\s*["\']?alert\(13\d\)/i', $body);
}
function p5_sql_error_in(string $body): bool
{
	return (bool)preg_match('/SQLSTATE|You have an error in your SQL syntax|PDOException|Uncaught |Stack trace:|Fatal error/i', $body);
}

// --- 1. Only MyAAC's entry points run as PHP (S1's second wall; nginx has the same list in install.sh) ---------------
$probe = $root . '/website/images/guilds/p5security-probe.php';
file_put_contents($probe, '<?php echo "PROBE-" . "RAN";');
try {
	[$s, , $b] = p5_http('GET', '/images/guilds/p5security-probe.php');
	p5_check($s === 404 && !str_contains($b, 'PROBE-RAN'), "a .php file planted in images/guilds answers 404 and never runs ($s)");
	[$s, , $b] = p5_http('GET', '/images/guilds/P5SECURITY-PROBE.PHP');
	p5_check($s === 404 && !str_contains($b, 'PROBE-RAN'), "the same file in capitals too ($s)");
} finally {
	@unlink($probe);
}
foreach (['/common.php', '/phpstan-bootstrap.php', '/templates/tibiacom/boxes/highscores.php', '/plugins/lunaris-rankings/lib/Highscores.php', '/plugins/lunaris-payments/lib/Payments.php', '/system/functions.php', '/install/index.php', '/config.local.php'] as $p) {
	[$s] = p5_http('GET', $p);
	p5_check($s === 404 || $s === 403, "$p is not reachable ($s)");
}
foreach (['/' => 200, '/admin/' => 200, '/changelog' => 200, '/templates/tibiacom/headline.php?t=Probe' => 200, '/tools/validate.php' => 200] as $p => $want) {
	[$s] = p5_http('GET', $p);
	p5_check($s === $want, "entry point $p still answers ($s)");
}

// --- 2. Uploaded images are saved as the type found in the file (S1) ------------------------------------------------
require_once $root . '/website/system/functions_custom.php';
$tmp = sys_get_temp_dir() . '/p5security-' . bin2hex(random_bytes(4));
$gif = base64_decode('R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7');
$png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');
$cases = [
	'shell.php: a GIF with PHP after it' => [$gif . '<?php system($_GET["c"]); ?>', 'gif'],
	'a real PNG' => [$png, 'png'],
	'plain PHP code' => ['<?php echo 1;', null],
	'an SVG with a script' => ['<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>', null],
	'an empty file' => ['', null],
];
foreach ($cases as $label => [$bytes, $want]) {
	file_put_contents($tmp, $bytes);
	$got = tibiaot_image_extension($tmp);
	p5_check($got === $want, "upload type of $label: " . var_export($got, true));
}
@unlink($tmp);
$logo = (string)file_get_contents($root . '/website/system/pages/guilds/change_logo.php');
p5_check(str_contains($logo, '$extension = tibiaot_image_extension($file[\'tmp_name\']);') && !str_contains($logo, "pathinfo(\$file['name'], PATHINFO_EXTENSION)"), 'the guild logo is saved with the detected type, never the uploaded name\'s');
$editor = (string)file_get_contents($root . '/website/admin/tools/upload_image.php');
p5_check(str_contains($editor, '$ext = tibiaot_image_extension($temp[\'tmp_name\']);'), 'the admin editor upload too');

// --- 3. XSS and SQL probes on every guest form and parameter (S2, S6, MyAAC's own pages) ---------------------------
$xss = ['<script>alert(131)</script>', '"><img src=x onerror=alert(132)>', '<a href=x onmouseover=alert(133)>zz', '<b onmouseover=alert(134)>zz</b>', "'><svg onload=alert(135)>"];
$sql = ["'", '"', "' OR '1'='1", '1 OR 1=1', "\\", "1' AND SLEEP(0) AND '1"];
$targets = [
	'/characters?name=%s', '/characters/%s', '/guilds/%s', '/index.php?subtopic=guilds&action=show&guild=%s',
	'/monsters?name=%s', '/houses?name=%s', '/events?month=%s', '/highscores/%s', '/highscores/experience/%s',
	'/highscores?list=%s', '/highscores?list[]=%s', '/highscores?vocation[]=%s', '/halloffame?tab=%s', '/halloffame?class[]=%s',
	'/events?month[]=%s', '/moonhunts?list=%s', '/spells?vocation=%s',
	'/spells?order=%s', '/online?order=%s', '/news/archive/%s', '/forum/board/%s', '/bans?page=%s', '/?subtopic=%s',
	'/account/create?account=%s&email=%s', '/account/lost?character=%s', '/%s', '/livestreams?sort=%s', '/downloads?f=%s',
];
$xssHits = $sqlHits = $serverErrors = [];
foreach ($targets as $t) {
	foreach (array_merge($xss, $sql) as $payload) {
		$path = str_replace('%s', rawurlencode($payload), $t);
		[$s, , $b] = p5_http('GET', $path);
		if (p5_xss_in($b)) {
			$xssHits[] = $path;
		}
		if (p5_sql_error_in($b)) {
			$sqlHits[] = $path;
		}
		if ($s >= 500) {
			$serverErrors[] = "$s $path";
		}
	}
}
p5_check(!$xssHits, 'no probe comes back as running script (' . count($targets) * count($xss) . ' requests)' . ($xssHits ? ': ' . implode(', ', array_slice($xssHits, 0, 5)) : ''));
p5_check(!$sqlHits, 'no SQL or PHP error text in any answer' . ($sqlHits ? ': ' . implode(', ', array_slice($sqlHits, 0, 5)) : ''));
p5_check(!$serverErrors, 'no server error (5xx) for any probe' . ($serverErrors ? ': ' . implode(', ', array_slice($serverErrors, 0, 5)) : ''));
[, , $b] = p5_http('GET', '/characters?name=' . rawurlencode('<a href=x onmouseover=alert(133)>zz'));
p5_check(str_contains($b, '&lt;a ') && !preg_match('/<[a-z][^>]*alert\(133\)/i', $b), 'the error box shows a typed tag as text');
[, , $b] = p5_http('GET', '/characters?name=' . rawurlencode('Nobody Here P5'));
p5_check(str_contains($b, '<b>Nobody Here P5</b>'), 'a plain name still shows in bold');
$twig = (string)file_get_contents($root . '/website/system/templates/error_box.html.twig');
p5_check(str_contains($twig, '{{ error|safe_message }}') && !str_contains($twig, 'striptags'), 'the error box uses the safe filter, not striptags|raw');

// Moon Hunts' jump links stay on this page (S6)
foreach (['/moonhunts' => '/moonhunts', '//evil.example/?subtopic=moonhunts' => '/moonhunts', '/?subtopic=moonhunts' => '/moonhunts'] as $path => $want) {
	[, , $b] = p5_http('GET', $path, null, '', true);
	preg_match('/data-url="([^"]*)"/', $b, $d);
	p5_check(($d[1] ?? '') === $want && !str_contains($b, 'href="//'), "Moon Hunts under $path links $want only");
}

// --- 4. The router's stale-cache redirect stays on the site (S7) ---------------------------------------------------
p5_helper('drop-routes-cache');
[$s, $h] = p5_http('GET', '//evil.example/?subtopic=rules', null, '', true);
$loc = $h['location'][0] ?? '';
p5_check($s !== 302 || (bool)preg_match('#^(/(?![/\\\\])|http://localhost:8080/)#', $loc), "a redirect after a stale route cache stays on this site ($s " . ($loc ?: 'no Location') . ')');
p5_http('GET', '/'); // rebuilds the route list

// --- 5. Forum edit form, random codes, exact comparisons (S8, S9, S10) --------------------------------------------
$edit = (string)file_get_contents($root . '/website/system/pages/forum/edit_post.php');
p5_check(str_contains($edit, "'post_topic' => htmlspecialchars(\$post_topic)") && str_contains($edit, "'post_text' => htmlspecialchars(\$text)"), 'the forum edit form escapes the topic and text for moderators too');
$fn = (string)file_get_contents($root . '/website/system/functions.php');
p5_check(str_contains($fn, '$characters[random_int(0, $characters_length)]') && !preg_match('/mt_rand\(0, \$characters_length\)/', $fn), 'generateRandomString uses random_int');
$codes = array_filter(explode("\n", p5_helper('random')));
p5_check(count($codes) === 300 && count(array_unique($codes)) === 300 && !preg_grep('/[^a-z1-9]|^.{0,29}$|^.{31,}$/', $codes), '300 codes: 30 letters/digits each, all different');
$loose = [];
foreach (['system/login.php', 'system/pages/account/login.php', 'system/pages/account/change-password.php', 'system/pages/account/change-email.php', 'system/pages/account/register.php', 'system/pages/account/register-new.php', 'system/pages/account/lost/check-code.php', 'system/pages/account/lost/email/set-new-password.php', 'system/pages/account/lost/recovery-key/step-2.php', 'system/pages/account/lost/recovery-key/step-3.php'] as $f) {
	$src = (string)file_get_contents($root . '/website/' . $f);
	// (Astra review 03, round 3, A-04: the two reset-code pages compare through tibiaot_reset_code_valid, checked below)
	if (!(str_contains($src, 'hash_equals(') || str_contains($src, 'tibiaot_reset_code_valid(')) || preg_match('/getPassword\(\)\s*[!=]=[^=]|[^=!]=\s*\$account_logged->getPassword\(\)|email_code\'\)\s*==|\$accountKey\s*==\s*\$key/', $src)) {
		$loose[] = $f;
	}
}
p5_check(!$loose, 'passwords, codes and recovery keys are compared with hash_equals in all 10 places' . ($loose ? ': ' . implode(', ', $loose) : ''));
$custom = (string)file_get_contents($root . '/website/system/functions_custom.php');
p5_check((bool)preg_match('/function tibiaot_reset_code_valid\(.*?hash_equals\(\(string\)\$row\[\'email_code\'\], \$code\)/s', $custom), '... the reset-code check (tibiaot_reset_code_valid) with hash_equals too');

// --- 6. CSRF: a form sent without its token is refused ----------------------------------------------------------
[$cookie, $token] = p5_session();
p5_check($cookie !== '' && strlen($token) >= 32, 'the sign-up page gives a session and a CSRF token');
[, , $b] = p5_http('POST', '/index.php/account/create', ['account' => 'p5security', 'email' => 'not-an-email', 'password' => 'x', 'password_confirm' => 'y', 'accept_rules' => 'true'], $cookie);
p5_check(str_contains($b, 'token is invalid'), 'sign-up without a token is refused (nothing created: the fields are invalid anyway)');
[, , $b] = p5_http('POST', '/index.php/account/manage', ['account_login' => 'p5-nobody@invalid.test', 'password_login' => 'wrong-password-1'], $cookie);
p5_check(str_contains($b, 'token is invalid'), 'a login without a token is refused');

// --- 7. Login lock: 5 wrong passwords from one address = 30 minutes; the test clears its own lock ------------------
p5_helper('reset-login');
try {
	[$cookie, $token] = p5_session('/account/manage');
	$answers = [];
	for ($i = 1; $i <= 6; $i++) {
		[, , $b] = p5_http('POST', '/index.php/account/manage', ['account_login' => 'p5-nobody@invalid.test', 'password_login' => 'wrong-password-' . $i, 'csrf_token' => $token], $cookie);
		// the words of the wording review (W-13): "The e-mail address or password is not right." / "Too many wrong passwords:
		// logging in from your connection is paused for 30 minutes."
		$answers[$i] = str_contains($b, 'logging in from your connection is paused for') ? 'locked' : (str_contains($b, 'The e-mail address or password is not right.') ? 'wrong' : 'other');
	}
	p5_check($answers[1] === 'wrong' && $answers[4] === 'wrong', 'wrong passwords 1-4 say "The e-mail address or password is not right."');
	p5_check($answers[5] === 'locked' && $answers[6] === 'locked', 'the 5th wrong password locks the address, the 6th is still locked');
} finally {
	p5_helper('reset-login');
}
[$cookie, $token] = p5_session('/account/manage');
[, , $b] = p5_http('POST', '/index.php/account/manage', ['account_login' => 'p5-nobody@invalid.test', 'password_login' => 'wrong-password-7', 'csrf_token' => $token], $cookie);
p5_check(str_contains($b, 'is not right.') && !str_contains($b, 'logging in from your connection is paused'), 'after the test the address is unlocked again');

// --- 8. Session cookie ----------------------------------------------------------------------------------------------
[, $h] = p5_http('GET', '/');
$set = implode("\n", $h['set-cookie'] ?? []);
p5_check(str_contains($set, 'PHPSESSID=') && stripos($set, 'HttpOnly') !== false && stripos($set, 'SameSite=Lax') !== false, 'the session cookie is HttpOnly and SameSite=Lax');
$common = (string)file_get_contents($root . '/website/common.php');
p5_check((bool)preg_match("/'secure'\s*=>\s*isHttps\(\)/", $common), 'the session cookie is Secure on HTTPS (checked on the VPS too: tracker)');

// --- 9. Security headers (PHP level; nginx adds them to static files and HSTS on HTTPS) --------------------------
foreach (['/', '/admin/', '/account/create', '/no-such-page-p5'] as $p) {
	[$s, $h] = p5_http('GET', $p);
	$one = static fn(string $name): string => (string)($h[$name][0] ?? '');
	$csp = $one('content-security-policy-report-only') ?: $one('content-security-policy');
	$ok = $one('x-content-type-options') === 'nosniff' && $one('x-frame-options') === 'SAMEORIGIN'
		&& $one('referrer-policy') === 'strict-origin-when-cross-origin' && str_contains($one('permissions-policy'), 'camera=()')
		&& !isset($h['x-powered-by']);
	p5_check($ok, "$p ($s): nosniff, SAMEORIGIN, Referrer-Policy, Permissions-Policy, no X-Powered-By");
	$need = ["default-src 'self'", "frame-ancestors 'self'", "object-src 'none'", "base-uri 'self'", 'https://checkout.stripe.com', 'https://www.paypal.com', "worker-src 'self'", 'report-uri /csp-report'];
	$missing = array_filter($need, static fn($n) => !str_contains($csp, $n));
	p5_check($csp !== '' && !$missing, "$p: the Content-Security-Policy is sent" . ($missing ? ' (missing: ' . implode(', ', $missing) . ')' : ''));
}
// enforced since the Phase 5 crawl (the bootstrap writes lunaris_csp_enforce; TIBIAOT_CSP_ENFORCE=false = report-only)
$enforce = str_contains((string)@file_get_contents($root . '/website/config.local.php'), "\$config['lunaris_csp_enforce'] = true;");
[, $h] = p5_http('GET', '/');
p5_check(isset($h[$enforce ? 'content-security-policy' : 'content-security-policy-report-only']) && !isset($h[$enforce ? 'content-security-policy-report-only' : 'content-security-policy']), 'the policy is ' . ($enforce ? 'enforced' : 'report-only') . ', as config.local.php says');
$log = $root . '/website/system/logs/csp-report.log';
$marker = 'p5-security-' . bin2hex(random_bytes(4));
$c = curl_init(SITE . '/csp-report');
curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_POST => true, CURLOPT_HTTPHEADER => ['Content-Type: application/csp-report'], CURLOPT_POSTFIELDS => json_encode(['csp-report' => ['document-uri' => SITE . '/', 'violated-directive' => 'img-src', 'blocked-uri' => 'https://' . $marker . '.example/x.png']])]);
curl_exec($c);
$code = curl_getinfo($c, CURLINFO_RESPONSE_CODE);
curl_close($c);
$lines = is_file($log) ? file($log, FILE_IGNORE_NEW_LINES) : [];
$found = (bool)preg_grep('/' . $marker . '/', $lines);
p5_check($code === 204 && $found, "a CSP report is answered 204 and logged in system/logs/csp-report.log ($code)");
if ($found) { // keep the log for real reports only
	$keep = array_filter($lines, static fn($l) => !str_contains($l, $marker));
	file_put_contents($log, $keep ? implode("\n", $keep) . "\n" : '');
}

// --- 10. The sign-up captcha (ALTCHA, D-W3) -------------------------------------------------------------------------
[, $h, $b] = p5_http('GET', '/captcha/challenge');
$challenge = json_decode($b, true);
$params = $challenge['parameters'] ?? [];
p5_check(($params['algorithm'] ?? '') === 'PBKDF2/SHA-256' && ($params['expiresAt'] ?? 0) > time() && strlen((string)($challenge['signature'] ?? '')) === 64 && ($h['cache-control'][0] ?? '') === 'no-store', 'GET /captcha/challenge gives a signed, unexpired PBKDF2 challenge, never cached');
$t0 = microtime(true);
$solved = null;
for ($n = 0; $n <= 20000 && $solved === null && $params; $n++) {
	$key = hash_pbkdf2('sha256', hex2bin($params['nonce']) . pack('N', $n), hex2bin($params['salt']), (int)$params['cost'], (int)$params['keyLength'], true);
	if (str_starts_with(bin2hex($key), $params['keyPrefix'])) {
		$solved = base64_encode(json_encode(['challenge' => $challenge, 'solution' => ['counter' => $n, 'derivedKey' => bin2hex($key), 'time' => 1]]));
	}
}
p5_check($solved !== null, sprintf('the challenge can be solved (counter %d, %.2f s in PHP; the browser works in parallel)', $n - 1, microtime(true) - $t0));
[$cookie, $token] = p5_session();
p5_check((bool)preg_match('/<altcha-widget challenge="\/captcha\/challenge" name="altcha"/', p5_http('GET', '/account/create')[2]), 'the sign-up form shows the robot check');
// invalid on purpose (the address and the passwords), so no account is ever created
$form = ['account' => 'p5security', 'email' => 'not-an-email', 'password' => 'abc', 'password_confirm' => 'abd', 'accept_rules' => 'true', 'csrf_token' => $token, 'save' => '1'];
// the robot check's own errors, looked for in the error box only (the sign-up hint above the form says "robot check")
$captchaError = '/Please tick the robot check|robot check did not work|robot check expired|already used/i';
$errorBox = function (string $body): string {
	// the theme's error box (templates/tibiacom/error_box.html.twig), else MyAAC's own
	$a = strpos($body, 'class="lx-alert lx-alert--error"');
	$a = $a !== false ? $a : strpos($body, 'The Following Errors Have Occurred');
	return $a === false ? '' : substr($body, $a, (strpos($body, '</div>', $a) ?: strlen($body)) - $a);
};
[, , $b] = p5_http('POST', '/index.php/account/create', $form, $cookie);
p5_check(str_contains($b, 'Please tick the robot check and wait for its check mark.'), 'a sign-up without the robot check is refused with a plain message');
[, , $b] = p5_http('POST', '/index.php/account/create', $form + ['altcha' => (string)$solved], $cookie);
p5_check($errorBox($b) !== '' && !preg_match($captchaError, $errorBox($b)), 'a solved check passes (the other, invalid fields are what is refused)');
[, , $b] = p5_http('POST', '/index.php/account/create', $form + ['altcha' => (string)$solved], $cookie);
p5_check(str_contains($b, 'already used'), 'the same solved check is refused the second time');
$bad = json_decode((string)base64_decode((string)$solved), true) ?: [];
$bad['challenge']['parameters']['cost'] = 1; // cheaper work: the signature no longer matches
[, , $b] = p5_http('POST', '/index.php/account/create', $form + ['altcha' => base64_encode(json_encode($bad))], $cookie);
p5_check(str_contains($b, 'robot check did not work'), 'a changed challenge is refused (signature)');
[, , $b] = p5_http('POST', '/index.php/account/create', $form + ['altcha' => trim(p5_helper('captcha-expired'))], $cookie);
p5_check(str_contains($b, 'robot check expired'), 'an expired challenge is refused');
$widget = $root . '/website/plugins/lunaris-security/altcha/altcha.min.js';
p5_check(is_file($widget) && hash_file('sha256', $widget) === '1ee41aa09eaab8205c5d9d230c021dafbe70d78234077b3ef89d03100e7638bc', 'the hosted widget is the approved altcha@3.2.4 file, unchanged');

// --- 11. Fields sent as arrays (name[]=x) never crash a page (a TypeError answered a blank 500) --------------------
$arrayProbes = [
	['GET', '/characters', ['name']], ['POST', '/characters', ['name']], ['GET', '/spells', ['vocation', 'vocation_id', 'order']],
	['GET', '/houses', ['name']], ['POST', '/houses', ['town', 'state', 'order', 'type']], ['GET', '/index.php', ['subtopic']],
	['GET', '/highscores', ['list', 'vocation', 'page']], ['GET', '/halloffame', ['tab', 'list']], ['GET', '/events', ['month']],
	['POST', '/account/create', ['email', 'password', 'password_confirm', 'name', 'country', 'csrf_token', 'altcha']],
	['POST', '/account/manage', ['account_login', 'password_login', 'csrf_token', 'redirect']],
];
$crashed = [];
foreach ($arrayProbes as [$method, $path, $fields]) {
	$query = implode('&', array_map(fn($f) => $f . '[]=1', $fields));
	[$status, , $b] = $method === 'GET' ? p5_http('GET', $path . '?' . $query) : p5_http('POST', $path, array_fill_keys($fields, ['1']));
	if ($status >= 500 || p5_sql_error_in($b)) {
		$crashed[] = "$method $path ($status)";
	}
}
p5_check($crashed === [], 'fields sent as arrays never crash a page (' . count($arrayProbes) . ' forms and pages)' . ($crashed ? ': ' . implode(', ', $crashed) : ''));

// --- 12. The theme switch (?template=) checks the name it is given (Phase 5 chat 1 finding (5)) --------------------
// Switching is off on our site (the bootstrap), so first that the site ignores it; then the code itself with it on.
[$s, , $b] = p5_http('GET', '/?template=kathrine');
p5_check($s === 200 && str_contains($b, 'lunaris.css'), '?template= is ignored on our site (switching off): the page keeps our theme');
$switch = static function (array $get, string $session = ''): array {
	// base64: the Windows shell would mangle quotes and backslashes in the arguments
	$args = base64_encode(json_encode($get)) . ' ' . (base64_encode($session) ?: '-');
	$out = (string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --template-switch ' . $args . ' 2>&1');
	return json_decode($out, true) ?: ['error' => trim($out)];
};
$r = $switch(['template' => 'tibiacom']);
p5_check(($r['template'] ?? '') === 'tibiacom' && ($r['session'] ?? '') === 'tibiacom', 'switching on: a plain theme name is taken and remembered');
$refused = [];
foreach (['../../system', 'a\\b', 'tibia[com]', 'x`y', 'a b', '', str_repeat('a', 65)] as $bad) {
	$r = $switch(['template' => $bad]);
	if (($r['template'] ?? '') !== 'tibiacom' || ($r['session'] ?? null) !== null) {
		$refused[] = $bad;
	}
}
p5_check($refused === [], 'switching on: a name with other characters (path, backslash, brackets, backtick, space, empty, too long) is never taken' . ($refused ? ': ' . implode(' | ', $refused) : ''));
$r = $switch(['template' => ['tibiacom']]);
p5_check(($r['template'] ?? '') === 'tibiacom' && ($r['session'] ?? null) === null && !isset($r['error']), 'switching on: ?template[]= (an array) is ignored without an error');
$r = $switch([], 'evil\\[1]');
$r2 = $switch([], 'other-theme');
p5_check(($r['template'] ?? '') === 'tibiacom' && ($r2['template'] ?? '') === 'other-theme', 'switching on: a remembered name is checked the same way (a plain one is used, a bad one ignored)');

echo $failed ? "$failed check(s) failed\n" : "all checks passed\n";
exit($failed ? 1 : 0);
