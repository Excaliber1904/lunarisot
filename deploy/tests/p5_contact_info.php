<?php
// Every place a player sees a way to reach us (website chat 2, Part 1; deploy/OWNER-INPUTS.md; D-W14, D-W15). Each
// input has one place: the support e-mail is config.lua's ownerEmail (deploy/config-settings.lua), the Discord invite
// and the social links the template's config.ini, the reply time, the days and the team's languages Admin > Settings >
// LunarisOT Support. Every page reads them through website/plugins/lunaris-site/lib/Contact.php.
//   1. The live site as it is (http://127.0.0.1:8080): while an input is empty, every contact point shows the one
//      fallback ("our support e-mail (coming before the launch)"), no mailto: and no Discord link or channel; once the
//      owner fills it in, every point shows the link.
//   2. The inputs filled in: the test starts its own PHP web server on port 8097 whose router (this file) puts test
//      values into MyAAC's config in memory, for that process only, and checks every point shows the links and no
//      fallback. The real config files are never changed.
//   3. The sources: nothing else reads the two inputs, no old fallback words are left, OWNER-INPUTS.md names the right
//      files and lines.
// Reads only (the second server renders pages; it writes nothing of its own). Needs the website on port 8080.
//   tools\php\php.exe deploy\tests\p5_contact_info.php
const SITE = 'http://127.0.0.1:8080';
const TEST_PORT = 8097;
const TEST_EMAIL = 'help@lunaris.test';
const TEST_DISCORD = 'https://discord.gg/LunarisTest';
const TEST_YOUTUBE = 'https://www.youtube.com/@lunaris-test';
const FALLBACK = 'our support e-mail (coming before the launch)';
$root = dirname(__DIR__, 2);

// --- router mode: php -S 127.0.0.1:8097 -t website deploy/tests/p5_contact_info.php (started by the test itself) -------
if (PHP_SAPI === 'cli-server') {
	$path = rawurldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '/');
	$file = $_SERVER['DOCUMENT_ROOT'] . $path;
	if ($path !== '/' && is_file($file) && strtolower(pathinfo($file, PATHINFO_EXTENSION)) !== 'php') {
		return false; // pictures and styles as they are
	}
	$_SERVER['QUERY_STRING'] = $_SERVER['QUERY_STRING'] ?? '';
	$_SERVER['SCRIPT_FILENAME'] = $_SERVER['DOCUMENT_ROOT'] . '/index.php';
	$_SERVER['SCRIPT_NAME'] = $_SERVER['PHP_SELF'] = '/index.php';
	chdir($_SERVER['DOCUMENT_ROOT']);
	// MyAAC's own index.php, with the test values set right before it hands $config to Twig (memory only)
	$code = (string)file_get_contents('index.php');
	$anchor = "\$twig->addGlobal('config', \$config);";
	if (substr_count($code, $anchor) !== 1) {
		http_response_code(500);
		echo 'p5_contact_info: index.php changed, the test router cannot place the test values';
		return true;
	}
	$set = "\$config['lua']['ownerEmail'] = " . var_export(TEST_EMAIL, true) . "; \$config['social_discord'] = " . var_export(TEST_DISCORD, true)
		. "; \$config['social_youtube'] = " . var_export(TEST_YOUTUBE, true) . '; ';
	unset($path, $file);
	eval('?>' . str_replace($anchor, $set . $anchor, $code));
	return true;
}

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}
function get(string $url): array
{
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
	$body = (string)curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$status, $body];
}
/** The page's main column only (the status bar, menu and boxes are checked on their own). */
function main(string $html): string
{
	$start = strpos($html, '<main');
	$end = strpos($html, '</main>');
	return $start !== false && $end !== false ? substr($html, $start, $end - $start) : $html;
}
/** The top strip (status bar). */
function strip(string $html): string
{
	return preg_match('~<nav class="lx-strip".*?</nav>~s', $html, $m) ? $m[0] : '';
}
function text(string $html): string
{
	return trim((string)preg_replace('/\s+/', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES)));
}

// The contact points: page => what it offers. 'email' = the e-mail (a mailto: link, or the fallback), 'discord' = a
// Discord link that shows only with the invite, 'channels' = Discord channel names that show only with the invite.
$points = [
	'/rules' => ['email' => true, 'discord' => true, 'channels' => ['#bug-reports']],
	'/terms' => ['email' => true],
	'/refunds' => ['email' => true],
	'/privacy' => ['email' => true],
	'/account/lost' => ['email' => true],
	'/support' => ['email' => true, 'discord' => true, 'channels' => ['#help', '#bug-reports', '#open-a-ticket']],
	'/faq' => ['email' => true, 'discord' => true, 'channels' => ['#general']],
];

/**
 * Checks every contact point on one site. $email / $discord are what the site should show ('' = the input is empty).
 */
function checkSite(string $base, string $email, string $discord, string $label, array $points): void
{
	foreach ($points as $page => $what) {
		[$status, $html] = get($base . $page);
		$body = main($html);
		$plain = text($body);
		$ok = $status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $html);
		$notes = [];
		if (!empty($what['email'])) {
			if ($email === '') {
				$ok = $ok && str_contains($plain, FALLBACK) && !str_contains($body, 'mailto:');
				$notes[] = 'the fallback, no mailto:';
			} else {
				$ok = $ok && str_contains($body, 'href="mailto:' . htmlspecialchars($email) . '"') && !str_contains($plain, FALLBACK);
				$notes[] = 'mailto:' . $email;
			}
		}
		if (!empty($what['discord'])) {
			$ok = $ok && ($discord === '' ? !preg_match('~discord\.(gg|com)~', $body) : str_contains($body, 'href="' . htmlspecialchars($discord) . '"'));
			$notes[] = $discord === '' ? 'no Discord link' : 'the Discord invite';
		}
		foreach ($what['channels'] ?? [] as $channel) {
			$ok = $ok && ($discord === '' ? !str_contains($plain, $channel) : str_contains($plain, $channel));
		}
		if (!empty($what['channels'])) {
			$notes[] = ($discord === '' ? 'no ' : '') . implode(', ', $what['channels']);
		}
		check($ok, "$label $page ($status): " . implode('; ', $notes));
	}
	// on every page: the status bar's Discord button; the home page: the landing's button; the social box
	[, $home] = get($base . '/');
	$stripHtml = strip($home);
	check($stripHtml !== '' && ($discord === '' ? !str_contains($stripHtml, 'discord') : str_contains($stripHtml, 'href="' . htmlspecialchars($discord) . '"')),
		"$label the status bar: " . ($discord === '' ? 'no Discord button' : 'the Discord button'));
	$landing = main($home);
	check($discord === '' ? !str_contains($landing, 'Join Our Discord') : str_contains($landing, 'href="' . htmlspecialchars($discord) . '" target="_blank" rel="noopener">Join Our Discord'),
		"$label the home page: " . ($discord === '' ? 'no "Join Our Discord"' : '"Join Our Discord" opens the invite'));
	[, $rules] = get($base . '/rules');
	// the box says "Join Our Discord", in Title Case like the home page's button (wording review W-30)
	$social = preg_match('~<section[^>]*class="[^"]*lx-sbox[^"]*"[^>]*>(?:(?!</section>).)*Join Our Discord.*?</section>~s', $rules, $sm) ? $sm[0] : '';
	check($discord === '' ? !str_contains($rules, 'Join Our Discord') : ($social !== '' && str_contains($social, htmlspecialchars($discord))),
		"$label the social box: " . ($discord === '' ? 'no Discord link' : 'the Discord link'));
}

// --- 1. the live site, as configured ------------------------------------------------------------------------------------
$configLua = (string)@file_get_contents("$root/server/config.lua");
$liveEmail = preg_match('/^ownerEmail\s*=\s*"([^"]*)"/m', $configLua, $m) && filter_var($m[1], FILTER_VALIDATE_EMAIL) ? $m[1] : '';
$ini = (string)file_get_contents("$root/website/templates/tibiacom/config.ini");
$liveDiscord = preg_match('/^social_discord\s*=\s*"([^"]*)"/m', $ini, $m) && preg_match('~^https://(discord\.gg|(www\.)?discord\.com/invite)/[A-Za-z0-9-]{2,64}/?$~', $m[1]) ? $m[1] : '';
echo '--- the live site: e-mail ' . ($liveEmail === '' ? 'empty' : 'set') . ', Discord ' . ($liveDiscord === '' ? 'empty' : 'set') . " ---\n";
checkSite(SITE, $liveEmail, $liveDiscord, 'live:', $points);

// --- 2. the inputs filled in (memory only, a second PHP web server) ----------------------------------------------------
echo "--- the inputs filled in (test values in memory, port " . TEST_PORT . ") ---\n";
$php = PHP_BINARY;
$server = proc_open([$php, '-S', '127.0.0.1:' . TEST_PORT, '-t', "$root/website", __FILE__], [0 => ['pipe', 'r'], 1 => ['file', 'NUL', 'w'], 2 => ['file', 'NUL', 'w']], $pipes, "$root/website");
$up = false;
for ($i = 0; $i < 50 && is_resource($server); $i++) {
	usleep(200000);
	$ch = curl_init('http://127.0.0.1:' . TEST_PORT . '/terms');
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 5]);
	curl_exec($ch);
	$up = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE) === 200;
	curl_close($ch);
	if ($up) {
		break;
	}
}
if (check($up, 'the test server answers on port ' . TEST_PORT)) {
	checkSite('http://127.0.0.1:' . TEST_PORT, TEST_EMAIL, TEST_DISCORD, 'filled in:', $points);
	[, $rules] = get('http://127.0.0.1:' . TEST_PORT . '/rules');
	check(str_contains($rules, 'href="' . TEST_YOUTUBE . '"') && str_contains($rules, '>YouTube<'), 'filled in: the social box lists a social link once it is set (YouTube)');
}
if (is_resource($server)) {
	$status = proc_get_status($server);
	if (!empty($status['pid'])) {
		exec('taskkill /F /T /PID ' . (int)$status['pid'] . ' 2>NUL'); // only the server this test started
	}
	proc_close($server);
}

// --- 3. the sources ------------------------------------------------------------------------------------------------------
$readers = [];
$stale = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$root/website", FilesystemIterator::SKIP_DOTS));
$files = [];
foreach ($it as $f) {
	$p = str_replace('\\', '/', $f->getPathname());
	if (preg_match('~/website/(vendor|node_modules|system/cache|tools/ext|files|install|images)/~', $p) || !preg_match('/\.(php|twig|js)$/', $p)) {
		continue;
	}
	$files[] = $p;
}
foreach (["$root/setup/trust-pages.php"] as $p) {
	$files[] = str_replace('\\', '/', $p);
}
foreach ($files as $p) {
	$src = (string)file_get_contents($p);
	$rel = substr($p, strlen(str_replace('\\', '/', $root)) + 1);
	if ($rel !== 'website/plugins/lunaris-site/lib/Contact.php' && preg_match('/config\(\s*[\'"]social_discord|\[\s*[\'"]social_discord[\'"]\s*\]|config\.social_discord|[\'"]ownerEmail[\'"]|config\.lua\.ownerEmail|configLua\(\s*[\'"]ownerEmail/', $src)) {
		$readers[] = $rel;
	}
	if (preg_match('/shown here before the launch|published before the launch|support address on this page|the support address \(/', $src)) {
		$stale[] = $rel;
	}
}
check(!$readers, 'only plugins/lunaris-site/lib/Contact.php reads the e-mail and the Discord invite' . ($readers ? ' (also: ' . implode(', ', $readers) . ')' : ''));
check(!$stale, 'no old fallback words in the website or the trust texts ("shown here", "published before the launch", "on this page")' . ($stale ? ': ' . implode(', ', $stale) : ''));
// the pages in the database (the trust pages live there): our functions, not the old Twig lines
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $configLua, $m);
try {
	$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
	$old = [];
	foreach ($pdo->query('SELECT name, body FROM myaac_pages') as [$name, $body]) {
		if (preg_match('/config\.lua\.ownerEmail|config\.social_discord|shown here before the launch|published before the launch/', (string)$body)) {
			$old[] = $name;
		}
	}
	check(!$old, 'the pages in Admin > Pages read the inputs through lunaris_contact() / lunaris_discord()' . ($old ? ' (old lines on: ' . implode(', ', $old) . ')' : ''));
} catch (Throwable $e) {
	check(false, 'the database: ' . $e->getMessage());
}

// OWNER-INPUTS.md: every input with its place, and the lines it names are the right ones
$inputs = (string)@file_get_contents("$root/deploy/OWNER-INPUTS.md");
if (check($inputs !== '', 'deploy/OWNER-INPUTS.md exists')) {
	$settings = (string)file_get_contents("$root/deploy/config-settings.lua");
	$lines = preg_split('/\R/', $settings);
	$emailLine = array_search(true, array_map(static fn($l) => (bool)preg_match('/^ownerEmail\s*=/', $l), $lines), true);
	check($emailLine !== false && str_contains($inputs, '`deploy/config-settings.lua` line ' . ($emailLine + 1)), 'it names the e-mail\'s line: deploy/config-settings.lua line ' . ($emailLine === false ? '?' : $emailLine + 1));
	$iniLines = preg_split('/\R/', $ini);
	$ok = true;
	$named = [];
	foreach (['social_discord', 'social_youtube', 'social_tiktok', 'social_instagram', 'social_x'] as $key) {
		$n = array_search(true, array_map(static fn($l) => str_starts_with($l, $key . ' ='), $iniLines), true);
		$ok = $ok && $n !== false && str_contains($inputs, "`$key` (line " . ($n + 1) . ')');
		$named[] = "$key " . ($n === false ? '?' : $n + 1);
	}
	check($ok, 'it names config.ini\'s social lines: ' . implode(', ', $named));
	$settingsFile = (string)file_get_contents("$root/website/plugins/lunaris-site/settings.php");
	$ok = true;
	foreach (['reply_hours' => 'Reply Time (Hours)', 'support_days' => 'When We Answer', 'team_languages' => 'Team Languages'] as $key => $name) {
		$ok = $ok && str_contains($settingsFile, "'$key' =>") && str_contains($settingsFile, "'name' => '$name'") && str_contains($inputs, $name);
	}
	check($ok, 'it names the three Admin > Settings > LunarisOT Support fields as the admin page shows them');
	foreach (['support e-mail', 'Discord invite', 'social links', 'reply time', 'languages', 'site_url', 'SMTP', 'card marks'] as $row) {
		if (!str_contains(strtolower($inputs), strtolower($row))) {
			check(false, "OWNER-INPUTS.md has a row for: $row");
		}
	}
	check(true, 'OWNER-INPUTS.md has every row (e-mail, Discord, social, reply time and days, languages, domain, SMTP, card marks)');
}

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
