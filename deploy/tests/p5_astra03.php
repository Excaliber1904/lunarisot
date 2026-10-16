<?php
// Astra review 03 (deploy/reviews/astra/03-website-accounts-verdicts.md): the website's account and admin fixes, one
// section per finding. Needs the website (http://127.0.0.1:8080, PHP's built-in server with setup/php-router.php) and
// its database. Admin pages are opened with Bot Tester 6's account (@bot6, setup/bot-accounts.local.sql: no other
// website test logs in with it); the test raises its website flags only for the checks that need them and puts them
// back at the end, even when a check fails (and its password right after the one real reset). Every file and row the
// test adds is removed again. Compiled Twig templates are dropped first (the site runs with auto_reload off), never the
// data cache (login locks, status). Let it finish: a run stopped from outside can't clean up (the next run then starts
// by putting the account back as the seed file makes it and removing a left test guild).
//   tools\php\php.exe deploy\tests\p5_astra03.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

// Helper modes, run by the test itself in a separate PHP process that loads MyAAC:
//   --helper end-reset-code <account id> | reset-mail
if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	// the site's address (common.php sets these only for web requests; the e-mail's links need them)
	define('SERVER_URL', 'http://localhost:8080');
	define('BASE_URL', SERVER_URL . '/');
	define('ADMIN_URL', BASE_URL . 'admin/');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	switch ($argv[2] ?? '') {
		case 'end-reset-code':
			tibiaot_end_reset_code((int)($argv[3] ?? 0));
			echo "done\n";
			break;
		case 'reset-mail': // the lost-account e-mail as players get it
			$account = new OTS_Account();
			echo $twig->render('mail.account.lost.code.html.twig', ['newCode' => 'abc123', 'account' => $account, 'nick' => 'Bot Tester 6', 'hours' => TIBIAOT_RESET_CODE_HOURS]);
			break;
		case 'limiter': // MyAAC's login lock on made-up addresses (never 127.0.0.1, which other tests log in from)
			global $cache;
			$max = (int)setting('core.account_login_attempts_limit');
			$ttl = (int)setting('core.account_login_ban_time');
			$fresh = static function () use ($max, $ttl): \MyAAC\RateLimit {
				$l = new \MyAAC\RateLimit('failed_logins', $max, $ttl);
				$l->enabled = true;
				$l->load();
				return $l;
			};
			$blob = static function () use ($cache): array {
				$tmp = '';
				return $cache->fetch('failed_logins', $tmp) ? (unserialize($tmp) ?: []) : [];
			};
			$put = static function (array $data) use ($cache, $ttl): void {
				$cache->set('failed_logins', serialize($data), $ttl * 60);
			};
			[$ip, $other, $old] = ['198.51.100.23', '203.0.113.9', '198.51.100.77'];
			$clean = static function () use ($fresh, $ip, $other, $old): void {
				foreach ([$ip, $other, $old] as $a) {
					$fresh()->reset($a);
				}
			};
			$clean();
			$r = ['max' => $max, 'ttl' => $ttl];
			for ($i = 1; $i <= $max; $i++) {
				$fresh()->increment($ip);
			}
			$r['locked'] = $fresh()->exceeded($ip);
			$data = $blob();
			$data[$ip]['last'] = time() - 600; // locked ten minutes ago
			$put($data);
			$l = $fresh();
			$l->increment($ip); // a try while locked (login.php counts every refused login)
			$r['last_kept'] = ($blob()[$ip]['last'] ?? 0) === $data[$ip]['last'];
			$r['minutes_after_10'] = $fresh()->minutesLeft($ip);
			$data = $blob();
			$data[$ip]['last'] = time() - $ttl * 60 + 30;
			$put($data);
			$l = $fresh();
			$r['locked_30s_before_end'] = $l->exceeded($ip);
			$r['minutes_30s_before_end'] = $l->minutesLeft($ip);
			$data = $blob();
			$data[$ip]['last'] = time() - $ttl * 60 - 1;
			$put($data);
			$r['locked_after_end'] = $fresh()->exceeded($ip);
			// load() cleaning an expired address keeps the others
			$data = $blob();
			$data[$other] = ['attempts' => 3, 'last' => time() - 60];
			$data[$old] = ['attempts' => 2, 'last' => time() - $ttl * 60 - 5];
			$put($data);
			$fresh(); // only load()
			$after = $blob();
			$r['other_kept'] = ($after[$other]['attempts'] ?? 0) === 3;
			$r['old_dropped'] = !isset($after[$old]);
			$clean();
			echo json_encode($r);
			break;
		case 'player-link': // MyAAC's own link for a character (what the online list showed before B-04)
			echo getPlayerLink((string)($argv[3] ?? ''));
			break;
		case 'create-cap': // the Create Character page's note for a full account (the template's first block only)
			$src = (string)file_get_contents(SYSTEM . 'templates/account.characters.create.html.twig');
			$block = substr($src, 0, strpos($src, '{% endif %}', strpos($src, 'characters_per_account')) + strlen('{% endif %}'));
			$full = new class {
				public function getPlayersList($withDeleted = true): array
				{
					return array_fill(0, (int)setting('core.characters_per_account'), 1);
				}
			};
			$twig->addGlobal('config', $config);
			echo $twig->createTemplate($block)->render(['account_logged' => $full]);
			break;
	}
	exit;
}
// --status-probe <state file>: system/status.php alone, with stand-ins for MyAAC's settings, cache and status rows and a
// game server that never answers, so the live site's status cache and rows are never touched. Counts the probes.
if (($argv[1] ?? '') === '--status-probe') {
	define('MYAAC', true);
	$stateFile = (string)($argv[2] ?? '');
	$GLOBALS['probes'] = 0;
	$GLOBALS['rowWrites'] = 0;
	function setting(string $key)
	{
		return ['core.status_enabled' => true, 'core.status_ip' => '', 'core.status_port' => 7171, 'core.status_interval' => 60, 'core.status_timeout' => 1.0, 'core.online_afk' => false][$key] ?? null;
	}
	function registerDatabaseConfig($name, $value): void { $GLOBALS['rowWrites']++; }
	function updateDatabaseConfig($name, $value): void { $GLOBALS['rowWrites']++; }
	function fetchDatabaseConfig($name, &$value): bool { return true; }
	final class OTS_ServerInfo
	{
		public function __construct($ip, $port) {}
		public function setTimeout($seconds): void {}
		public function status() { $GLOBALS['probes']++; return false; } // down
	}
	eval('namespace MyAAC\Models; final class Config { public static function where(...$a) { return new class { public function get() { return null; } }; } }');
	$cache = new class($stateFile) {
		public function __construct(private string $file) {}
		public function enabled(): bool { return true; }
		public function fetch(string $key, &$var): bool
		{
			$all = is_file($this->file) ? (json_decode((string)file_get_contents($this->file), true) ?: []) : [];
			if (!isset($all[$key])) {
				return false;
			}
			$var = $all[$key];
			return true;
		}
		public function set(string $key, $var, int $ttl = 0): void
		{
			$all = is_file($this->file) ? (json_decode((string)file_get_contents($this->file), true) ?: []) : [];
			$all[$key] = $var;
			file_put_contents($this->file, json_encode($all));
		}
	};
	$config = ['lua' => ['ip' => '127.0.0.1', 'statusProtocolPort' => 7171, 'statusTimeout' => 5000]];
	$db = null;
	require $root . '/website/system/status.php';
	echo json_encode(['probes' => $GLOBALS['probes'], 'rowWrites' => $GLOBALS['rowWrites'], 'online' => $status['online'], 'lastAttempt' => $status['lastAttempt'] ?? null]);
	exit;
}

function helper(string $args): string
{
	return (string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper ' . $args . ' 2>&1');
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
// script that would run: a tag with an event handler, or a <script> with our marker (as in p5_security.php)
function xss_in(string $body): bool
{
	return (bool)preg_match('/<(?:script)[^>]*>\s*alert\(13\d\)|<(?:a|b|img|svg|i|u|strong|div|span|input)\b[^>]*\bon(?:error|mouseover|load|focus)\s*=\s*["\']?alert\(13\d\)/i', $body);
}

final class Browser
{
	private string $jar;
	public string $location = '';
	public int $status = 0;

	public function __construct()
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-astra03-' . getmypid() . '-' . bin2hex(random_bytes(3)) . '.txt';
		@unlink($this->jar);
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}

	/** One request (redirects are not followed: the site's own links name localhost, not 127.0.0.1). */
	public function request(string $method, string $path, array $form = [], array $headers = []): string
	{
		$this->location = '';
		$ch = curl_init(SITE . $path);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar,
			CURLOPT_FOLLOWLOCATION => false, CURLOPT_TIMEOUT => 60, CURLOPT_HTTPHEADER => $headers,
			CURLOPT_HEADERFUNCTION => function ($ch, string $header): int {
				if (stripos($header, 'Location:') === 0) {
					$this->location = trim(substr($header, 9));
				}
				return strlen($header);
			}]);
		if ($method === 'POST') {
			curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
		}
		$body = (string)curl_exec($ch);
		$this->status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return $body;
	}

	public function token(string $path): string
	{
		return preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->request('GET', $path), $m) ? $m[1] : '';
	}

	public function logIn(string $email, string $password): bool
	{
		$this->request('POST', '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $this->token('/account/manage')]);
		return str_contains($this->request('GET', '/account/manage'), 'Lunari and VIP');
	}
}

// ---- the site's database, Bot Tester 6's account ----
$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
$live = new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306) . ';dbname=' . $site['database_name'] . ';charset=utf8mb4',
	(string)$site['database_user'], (string)$site['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$serverPath = rtrim(str_replace('\\', '/', (string)$site['server_path']), '/') . '/';
unset($site);
preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$botPassword = $m[1] ?? '';
$st = $live->prepare('SELECT `id` FROM `accounts` WHERE `email` = ?');
$st->execute(['@bot6']);
$bot = (int)$st->fetchColumn();
if (!check($botPassword !== '' && $bot > 0, "Bot Tester 6's account (@bot6) and the bot password exist")) {
	echo "$passed passed, $failed failed\n";
	exit(1);
}
// what the test may touch on the account, put back at the end (the password and salt only in case a refused reset
// went through after all)
$columns = ['web_flags', 'password', 'email_code', 'email_code_time'];
if ($live->query("SHOW COLUMNS FROM `accounts` LIKE 'salt'")->fetch()) {
	$columns[] = 'salt';
}
$snapshot = $live->query('SELECT `' . implode('`, `', $columns) . "` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
// A run stopped from outside (e.g. its output cut short with Select-Object -First) can't clean up. Start from the state
// every bot account has (the seed file's password, no website flags, no reset code), never from what such a run left.
$seeded = ['web_flags' => 0, 'password' => sha1($botPassword), 'email_code' => '', 'email_code_time' => 0];
if (array_intersect_key($snapshot, $seeded) != $seeded) {
	echo "NOTE: Bot Tester 6's account was not as the seed file makes it (an interrupted run?): put back first\n";
	$snapshot = $seeded + $snapshot;
	$live->prepare('UPDATE `accounts` SET `' . implode('` = ?, `', array_keys($snapshot)) . "` = ? WHERE `id` = ?")->execute(array_merge(array_values($snapshot), [$bot]));
}
foreach ($live->query("SELECT `id` FROM `guilds` WHERE `name` LIKE 'Astra Probe %'")->fetchAll(PDO::FETCH_COLUMN) as $leftover) {
	foreach (['guild_membership', 'guild_ranks'] as $table) {
		$live->exec("DELETE FROM `$table` WHERE `guild_id` = " . (int)$leftover);
	}
	$live->exec('DELETE FROM `guilds` WHERE `id` = ' . (int)$leftover);
	echo "NOTE: removed a test guild an interrupted run left ($leftover)\n";
}
$actionsBefore = (int)$live->query('SELECT COALESCE(MAX(`id`), 0) FROM `myaac_account_actions`')->fetchColumn(); // the test's history lines go again
$planted = []; // files the test made
register_shutdown_function(static function () use ($live, $bot, $snapshot, $actionsBefore, &$planted): void {
	$live->prepare('UPDATE `accounts` SET `' . implode('` = ?, `', array_keys($snapshot)) . "` = ? WHERE `id` = ?")->execute(array_merge(array_values($snapshot), [$bot]));
	$live->exec("DELETE FROM `myaac_account_actions` WHERE `account_id` = $bot AND `id` > $actionsBefore");
	foreach ($planted as $file) {
		@unlink($file);
	}
	echo "Bot Tester 6's website flags, password and reset code put back; test files removed.\n";
});
$setFlags = static function (int $flags) use ($live, $bot): void {
	$live->prepare('UPDATE `accounts` SET `web_flags` = ? WHERE `id` = ?')->execute([$flags, $bot]);
};

// compiled templates only (auto_reload is off); the data cache stays
foreach (glob("$root/website/system/cache/twig/*", GLOB_ONLYDIR) ?: [] as $dir) {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	}
	@rmdir($dir);
}

$admin = new Browser();
check($admin->logIn('@bot6', $botPassword), 'Bot Tester 6 logs in on the website');

// ---- A-01: what the log and report viewer shows is text, never HTML ----
// the collector: a report's tags never stand in the log
$log = "$root/website/system/logs/csp-report.log";
$marker = 'astra03-' . bin2hex(random_bytes(4));
$c = curl_init(SITE . '/csp-report');
curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_POST => true, CURLOPT_HTTPHEADER => ['Content-Type: application/csp-report'],
	CURLOPT_POSTFIELDS => json_encode(['csp-report' => ['document-uri' => SITE . '/', 'violated-directive' => 'img-src', 'blocked-uri' => '<img src=x onerror=alert(131)>' . $marker]])]);
curl_exec($c);
$code = curl_getinfo($c, CURLINFO_RESPONSE_CODE);
curl_close($c);
$lines = is_file($log) ? file($log, FILE_IGNORE_NEW_LINES) : [];
$ours = array_values(preg_grep('/' . $marker . '/', $lines));
// the tag as JSON escapes (built here: a backslash-u written into this file by a tool can turn into the character itself)
$escaped = substr(json_encode('<img src=x onerror=alert(131)>', JSON_UNESCAPED_SLASHES | JSON_HEX_TAG), 1, -1);
check($code === 204 && count($ours) === 1 && str_contains($escaped, 'u003C') && str_contains($ours[0], $escaped) && !str_contains($ours[0], '<'),
	"A-01: a CSP report with a tag is logged with <, > as JSON escapes ($code)");
check(json_decode($ours[0] ?? '', true)['report']['blocked-uri'] === '<img src=x onerror=alert(131)>' . $marker, '... and the line is still the same JSON (decodes to what was sent)');
if ($ours) { // keep the log for real reports only
	$keep = array_filter($lines, static fn($l) => !str_contains($l, $marker));
	file_put_contents($log, $keep ? implode("\n", $keep) . "\n" : '');
}

// the viewer, as a Super Admin: a website log and a player's report from the game, both holding tags
$setFlags(3);
$probeLog = 'p5-astra03-' . bin2hex(random_bytes(3)) . '.log';
$planted[] = "$root/website/system/logs/$probeLog";
file_put_contents("$root/website/system/logs/$probeLog", "first line\n<img src=x onerror=alert(132)>\n<script>alert(133)</script>\nlast line & more\n");
$page = $admin->request('GET', '/admin/?p=logs&file=' . rawurlencode($probeLog));
check(str_contains($page, '&lt;img src=x onerror=alert(132)&gt;') && str_contains($page, '&lt;script&gt;alert(133)&lt;/script&gt;') && !xss_in($page),
	'A-01: Admin > Logs shows a log line with tags as text (escaped), nothing runs');
check((bool)preg_match('~<pre[^>]*>first line\n&lt;img src=x onerror=alert\(132\)&gt;\n&lt;script&gt;alert\(133\)&lt;/script&gt;\nlast line &amp; more\n</pre>~', $page),
	'... in a <pre>, line by line, & escaped too');
$reportDir = $serverPath . 'data/reports/players';
$probeReport = 'P5_Astra03-' . bin2hex(random_bytes(3)) . '-1.txt';
if (is_dir($reportDir)) {
	$planted[] = "$reportDir/$probeReport";
	file_put_contents("$reportDir/$probeReport", "------------------------------\nReported by: P5 Astra\nComment: <b onmouseover=alert(134)>zz</b>\n");
	$page = $admin->request('GET', '/admin/?p=reports&file=' . rawurlencode('players/' . $probeReport));
	check(str_contains($page, 'Comment: &lt;b onmouseover=alert(134)&gt;zz&lt;/b&gt;') && !xss_in($page),
		"A-01: Admin > Reports shows a player's report from the game as text too");
} else {
	check(false, "A-01: the server's report folder exists ($reportDir)");
}
$view = (string)file_get_contents("$root/website/system/templates/admin.logs.view.html.twig");
check(!preg_match('/content\s*\|\s*raw/', $view) && str_contains($view, '{{ content }}</pre>'), 'A-01: the viewer template escapes (no |raw)');
foreach (['admin/pages/logs.php', 'admin/pages/reports.php'] as $f) {
	check(!str_contains((string)file_get_contents("$root/website/$f"), 'nl2br('), "A-01: $f no longer turns the text into HTML (nl2br)");
}

// ---- X-01: the viewer opens only files inside its folders ----
$secretShown = static fn(string $page): bool => (bool)preg_match('/database_password|\$config\[|serverName\s*=|mysqlPass/i', $page);
foreach (['logs' => ['../../config.local.php', '..\\..\\config.local.php', '../../../server/config.lua'], 'reports' => ['../../config.lua', '../../../website/config.local.php']] as $viewer => $names) {
	foreach ($names as $name) {
		$page = $admin->request('GET', "/admin/?p=$viewer&file=" . rawurlencode($name));
		check(str_contains($page, 'Invalid file name specified.') && !$secretShown($page), "X-01: Admin > " . ucfirst($viewer) . " refuses $name (no file shown)");
	}
}

// ---- A-02: the sign-up's password check never puts the password in an address ----
$guest = new Browser();
$answer = static fn(string $body): array => json_decode($body, true) ?: ['raw' => substr($body, 0, 200)];
$a = $answer($guest->request('POST', '/tools/validate.php', ['password' => 'abc1', 'password_confirm' => 'abc1']));
check(($a['error'] ?? '') === 'Your password needs 8 to 29 characters.', 'A-02: the live check answers a short password sent by POST');
$a = $answer($guest->request('POST', '/tools/validate.php', ['password' => 'Astra03pass', 'password_confirm' => 'Astra03pasz']));
check(($a['error'] ?? '') === "The two passwords don't match.", '... and two different ones');
$a = $answer($guest->request('POST', '/tools/validate.php', ['password' => 'Astra03pass', 'password_confirm' => 'Astra03pass']));
check(isset($a['success']), '... and a good pair');
$a = $answer($guest->request('GET', '/tools/validate.php?' . http_build_query(['password' => 'Astra03pass', 'password_confirm' => 'Astra03pass', 'uid' => '0.5'])));
check(($a['error'] ?? '') === 'Error: no input specified.', 'A-02: passwords in the address are no longer read');
$guest->request('POST', '/tools/validate.php', ['password' => ['x'], 'password_confirm' => ['y']]);
check($guest->status === 200, 'A-02: passwords sent as arrays are refused without an error page (' . $guest->status . ')');
$js = (string)file_get_contents("$root/website/system/templates/account.create.js.html.twig");
check(!preg_match('/getJSON\("tools\/validate\.php",\s*\{\s*password/', $js) && (bool)preg_match('/\$\.post\("tools\/validate\.php",\s*\{\s*password: password, password_confirm: password_confirm \},.*?\'json\'/s', $js),
	'A-02: the sign-up page sends the password check by POST and reads the answer as JSON');
$install = (string)file_get_contents("$root/deploy/linux/install.sh");
check(str_contains($install, '"~^(?<tibiaot_log_tool>/tools/validate\.php)\?" "\$tibiaot_log_tool?(hidden)";'), "A-02: nginx logs /tools/validate.php without its query (install-nginx-check.ps1 checks the map)");

// ---- A-03: plain Admin (a GM) opens only Anti-Bot, Economy and Hall of Fame; the rest needs Super Admin ----
$heading = static fn(string $page): string => preg_match('~<h3 class="m-0 text-dark">(.*?)<small> - Admin Panel</small></h3>~', $page, $h) ? $h[1] : '';
$note = 'That page is for the owner (Super Admin) only.';
$setFlags(1); // FLAG_ADMIN only
foreach (['antibot' => 'Anti-Bot', 'economy' => 'Economy', 'halloffame' => 'Hall of Fame'] as $p => $title) {
	$page = $admin->request('GET', "/admin/?p=$p");
	check($heading($page) === $title && !str_contains($page, $note), "A-03: plain Admin opens $title");
}
$page = $admin->request('GET', '/admin/');
check($heading($page) === 'Anti-Bot' && !str_contains($page, $note), 'A-03: plain Admin\'s start page is Anti-Bot (no note)');
$owner = ['accounts', 'players', 'plugins', 'settings&plugin=core', 'mass_account', 'mass_teleport', 'logs', 'reports', 'payments', 'data', 'notepad', 'visitors', 'news', 'pages', 'menus', 'mailer', 'changelog', 'phpinfo', 'version', 'open_source', 'dashboard&x=1', 'plugins/lunaris-payments/admin-pages/payments.php'];
$leaked = [];
foreach ($owner as $p) {
	$page = $admin->request('GET', '/admin/?p=' . $p);
	if (!($heading($page) === 'Anti-Bot' && (str_contains($page, $note) || str_starts_with($p, 'dashboard')))) {
		$leaked[] = $p . ' (' . ($heading($page) ?: $admin->status) . ')';
	}
}
check(!$leaked, 'A-03: plain Admin gets Anti-Bot and the note instead of ' . count($owner) . ' owner pages' . ($leaked ? ': ' . implode(', ', $leaked) : ''));
$page = $admin->request('POST', "/admin/?p=accounts&id=$bot", ['save' => 'yes', 'web_flags' => '3', 'csrf_token' => $admin->token('/account/manage')]);
$flagsNow = (int)$live->query("SELECT `web_flags` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
check($heading($page) === 'Anti-Bot' && !str_contains($page, 'name="web_flags"') && !str_contains($page, 'Account saved') && $flagsNow === 1,
	"A-03: plain Admin's account-editor POST (web_flags 3, Astra's trigger) never reaches the editor; the flags stay 1 ($flagsNow)");
// the side menu (the right-hand info panel's Version and Open Source links lead to the note too: checked above)
$sideMenu = static fn(string $page): string => preg_match('~<ul class="nav nav-pills nav-sidebar.*?</nav>~s', $page, $s) ? $s[0] : '';
$page = $admin->request('GET', '/admin/?p=antibot');
preg_match_all('~href="\?p=([^"&]+)~', $sideMenu($page), $links);
$menu = array_values(array_unique($links[1]));
check(in_array('antibot', $menu, true) && in_array('economy', $menu, true) && in_array('halloffame', $menu, true) && !array_diff($menu, ['antibot', 'economy', 'halloffame']),
	'A-03: plain Admin\'s side menu lists only Anti-Bot, Economy and Hall of Fame (' . implode(', ', $menu) . ')');
// the top bar (admin-bar.html.twig, in the panel and on the site): no New, Plugins or Clear Cache for plain Admin
$bar = static function (string $page): string {
	$a = strpos($page, '<div id="ma-admin-bar">');
	$b = $a === false ? false : strpos($page, 'Logout</a>', $a);
	return ($a === false || $b === false) ? '' : substr($page, $a, $b - $a);
};
$ownerBits = ['?p=plugins"', 'name="clear_cache"', '?p=news&action=new"'];
$adminBar = $bar($page);
$siteBar = $bar($admin->request('GET', '/news'));
check($adminBar !== '' && $siteBar !== '' && !array_filter($ownerBits, static fn(string $s): bool => str_contains($adminBar, $s) || str_contains($siteBar, $s)) && str_contains($adminBar, 'Hello, '),
	'A-03: plain Admin\'s top bar (admin panel and site) shows no New, Plugins or Clear Cache');
$body = $admin->request('POST', '/admin/tools/settings_save.php?plugin=core', ['csrf_token' => $admin->token('/account/manage')]);
check($admin->status === 500 && str_contains($body, 'Please login again.'), 'A-03: plain Admin can\'t save settings (admin/tools/settings_save.php)');
$body = $admin->request('GET', '/admin/tools/phpinfo.php');
check(trim($body) === 'Access denied.', 'A-03: ... nor see phpinfo');
$body = $admin->request('POST', '/admin/tools/upload_image.php');
check(trim($body) === 'Access denied.', '... nor upload editor pictures');
$reload = (string)file_get_contents("$root/website/admin/tools/reload_data.php");
check(str_contains($reload, "if (!superAdmin())") && !str_contains($reload, "if (!admin())"), '... nor reload the server data (admin/tools/reload_data.php: Super Admin only; not run here)');

$setFlags(3); // Super Admin keeps everything
$page = $admin->request('GET', '/admin/?p=accounts');
check($heading($page) === 'Account editor' && str_contains($page, 'acc_datatable') && !str_contains($page, $note), 'A-03: Super Admin opens the account editor');
$page = $admin->request('GET', "/admin/?p=accounts&id=$bot");
check(str_contains($page, 'name="web_flags"'), '... and an account in it');
$page = $admin->request('GET', '/admin/');
preg_match_all('~href="\?p=([^"&]+)~', $sideMenu($page), $links);
check($heading($page) === 'Dashboard' && count(array_intersect(['accounts', 'players', 'logs', 'antibot'], $links[1])) === 4, 'A-03: Super Admin\'s start page is the dashboard, with the whole menu');
$ownerBar = $bar($page);
check(!array_filter($ownerBits, static fn(string $s): bool => !str_contains($ownerBar, $s)), '... and the whole top bar (New, Plugins, Clear Cache)');
$body = $admin->request('POST', '/admin/tools/settings_save.php?plugin=core', ['csrf_token' => $admin->token('/account/manage')]);
check(str_contains($body, 'Please enter settings.'), 'A-03: Super Admin passes the settings tool\'s check (nothing sent, nothing saved)');

$setFlags(0); // a player account: the login box
$page = $admin->request('GET', '/admin/?p=antibot');
check($heading($page) !== 'Anti-Bot' && !str_contains($page, 'lunaris_bot_flags'), 'A-03: an account without website flags gets no admin page');

// ---- A-04: a password-reset code works 24 hours, and a new password or e-mail address ends it ----
$character = (string)$live->query("SELECT `name` FROM `players` WHERE `account_id` = $bot ORDER BY `id` LIMIT 1")->fetchColumn();
$setCode = static function (string $code, int $sent) use ($live, $bot): void {
	$live->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ? WHERE `id` = ?')->execute([$code, $sent, $bot]);
};
$checkCode = static fn(string $code): string => (new Browser())->request('GET', '/account/lost/check-code?' . http_build_query(['code' => $code, 'character' => $character]));
$form = 'Choose a new password and type it twice.';
$refused = 'That code is not right, or it has expired.';
$code = bin2hex(random_bytes(15));
$setCode($code, time() - 60);
$page = $checkCode($code);
check($character !== '' && str_contains($page, $form) && !str_contains($page, $refused), "A-04: a code sent a minute ago opens the new-password form ($character)");
$setCode($code, time() - 24 * 3600 + 120);
check(str_contains($checkCode($code), $form), '... and one sent 23 h 58 min ago');
$setCode($code, time() - 24 * 3600 - 60);
$page = $checkCode($code);
check(str_contains($page, $refused) && !str_contains($page, $form), 'A-04: a code sent 24 h 1 min ago is refused');
$setCode($code, 0);
$page = $checkCode($code);
check(str_contains($page, $refused) && !str_contains($page, $form), 'A-04: a code without a send time (from before the fix) is refused');
$setCode($code, time() - 25 * 3600);
$hashBefore = (string)$live->query("SELECT `password` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
$reset = new Browser();
$page = $reset->request('POST', '/account/lost/email/set-new-password', ['code' => $code, 'character' => $character, 'password' => 'Astra03new1', 'password_repeat' => 'Astra03new1', 'csrf_token' => $reset->token('/account/manage')]);
$hashAfter = (string)$live->query("SELECT `password` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
check(str_contains($page, $refused) && $hashAfter === $hashBefore, 'A-04: an expired code can\'t set a password either (the password stays)');
$setCode($code, time());
$out = trim(helper("end-reset-code $bot"));
$left = $live->query("SELECT `email_code`, `email_code_time` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
check($out === 'done' && $left['email_code'] === '' && !str_contains($checkCode($code), $form), "A-04: tibiaot_end_reset_code ends an unused code ($out)");
$fn = (string)file_get_contents("$root/website/system/functions_custom.php");
// (R1, 2026-10-16: the function returns whether every game login ended since 029c1328, and step-3.php writes its line through tibiaot_log_action() since dbc0f0d0; both checks read the old shapes)
check((bool)preg_match('/function tibiaot_end_game_logins\(int \$accountId, string \$where\): (void|bool)\s*\{\s*tibiaot_end_reset_code\(\$accountId\);/', $fn),
	'A-04: every new password ends it (tibiaot_end_game_logins: Change Password, both lost-account resets, the admin panel)');
$sources = [
	// (round 3, A-11: the confirm is one conditional update; the code ends when it went through)
	'system/pages/account/change-email.php' => "if (\$confirm->rowCount() === 1) {\n\t\t\t\ttibiaot_end_reset_code((int)\$account_logged->getId());",
	'admin/pages/accounts.php' => "tibiaot_end_reset_code((int)\$account->getId());",
	// (round 2, A-04: the code and its send time are stored first, by tibiaot_store_reset_code; p5_astra03_r2.php)
	'system/pages/account/lost/email/send-code.php' => "if(!tibiaot_store_reset_code((int)\$account->getId(), (string)\$email, \$newCode)) {",
	'system/pages/account/lost/email/send-code.php ' => "'hours' => TIBIAOT_RESET_CODE_HOURS,", // (a space: the same file twice)
	// (round 3, A-04: the code and its age in one read; p5_astra03_r3.php)
	'system/pages/account/lost/check-code.php' => "if(tibiaot_reset_code_valid((int)\$account->getId(), is_string(\$code) ? \$code : '')) {",
	'system/pages/account/lost/email/set-new-password.php' => "if(tibiaot_reset_code_valid((int)\$account->getId(), is_string(\$code) ? \$code : '')) {",
];
foreach ($sources as $file => $needle) {
	$what = str_contains($needle, 'reset_code_valid') ? 'checks the age' : (str_contains($needle, 'store_reset_code') ? 'stores the send time' : (str_contains($needle, 'hours') ? 'tells the e-mail how long the link works' : 'ends the code on a new e-mail address'));
	check(str_contains((string)file_get_contents("$root/website/" . trim($file)), $needle), 'A-04: ' . trim($file) . " $what");
}
$mail = helper('reset-mail');
check(str_contains($mail, '<p>The link works for 24 hours.</p>') && str_contains($mail, 'code=abc123'), 'A-04: the e-mail says the link works for 24 hours');
$boot = (string)file_get_contents("$root/setup/myaac-bootstrap.php");
check(str_contains($boot, "add_column_if_missing(\$pdo, 'accounts', 'email_code_time', \"INT(11) NOT NULL DEFAULT 0 AFTER `email_code`\");"), 'A-04: the bootstrap adds accounts.email_code_time (the VPS gets it from install.sh)');

// ---- A-05: guild ranks and nicks change only through their forms (POST with the token), never through a link ----
$setFlags(0); // a player
$charId = (int)$live->query("SELECT `id` FROM `players` WHERE `account_id` = $bot ORDER BY `id` LIMIT 1")->fetchColumn();
$guildName = 'Astra Probe ' . ucfirst(substr(str_shuffle('abcdefghijklmnopqrstuvwxyz'), 0, 6));
$live->prepare('INSERT INTO `guilds` (`name`, `ownerid`, `creationdata`) VALUES (?, ?, ?)')->execute([$guildName, $charId, time()]);
$guildId = (int)$live->lastInsertId();
register_shutdown_function(static function () use ($live, $guildId): void {
	$live->exec("DELETE FROM `guild_membership` WHERE `guild_id` = $guildId");
	$live->exec("DELETE FROM `guild_ranks` WHERE `guild_id` = $guildId");
	$live->exec("DELETE FROM `guilds` WHERE `id` = $guildId");
	echo "The test guild removed.\n";
});
$ranks = $live->query("SELECT `id`, `name`, `level` FROM `guild_ranks` WHERE `guild_id` = $guildId ORDER BY `level` DESC")->fetchAll(PDO::FETCH_ASSOC);
$member = end($ranks);
$levelOf = static fn(int $rank): int => (int)$live->query("SELECT `level` FROM `guild_ranks` WHERE `id` = $rank")->fetchColumn();
if (check(count($ranks) === 3 && (int)$member['level'] === 1, "A-05: a test guild with its three ranks ($guildName; Canary's trigger made the ranks)")) {
	$link = '/guilds?' . http_build_query(['action' => 'save_ranks', 'guild' => $guildName, $member['id'] . '_name' => $member['name'], $member['id'] . '_level' => 3]);
	$page = $admin->request('GET', $link);
	check($levelOf((int)$member['id']) === 1 && str_contains($page, 'Please change the ranks with the form in the Guild Manager.'),
		'A-05: a link with the rank fields (Astra\'s trigger), opened by the guild owner, changes nothing');
	$fields = ['csrf_token' => $admin->token('/guilds?' . http_build_query(['action' => 'manager', 'guild' => $guildName]))];
	foreach ($ranks as $r) {
		$fields[$r['id'] . '_name'] = $r['name'];
		$fields[$r['id'] . '_level'] = (int)$r['id'] === (int)$member['id'] ? 2 : (int)$r['level'];
	}
	$admin->request('POST', '/guilds?' . http_build_query(['action' => 'save_ranks', 'guild' => $guildName]), $fields);
	check($levelOf((int)$member['id']) === 2, 'A-05: the Guild Manager\'s form (a POST with its token) still saves the ranks');
	unset($fields['csrf_token']);
	$fields[$member['id'] . '_level'] = 3;
	$admin->request('POST', '/guilds?' . http_build_query(['action' => 'save_ranks', 'guild' => $guildName]), $fields);
	check($levelOf((int)$member['id']) === 2, '... and a POST without the token is refused');
	$online = (bool)$live->query("SELECT 1 FROM `players_online` WHERE `player_id` = $charId")->fetchColumn();
	if ($online) {
		echo "(skipped the nick checks: $character is online in the game)\n";
	} else {
		$live->prepare('INSERT INTO `guild_membership` (`player_id`, `guild_id`, `rank_id`, `nick`) VALUES (?, ?, ?, ?)')->execute([$charId, $guildId, (int)$ranks[0]['id'], 'Probe Nick']);
		$nick = static fn(): string => (string)$live->query("SELECT `nick` FROM `guild_membership` WHERE `player_id` = $charId")->fetchColumn();
		$page = $admin->request('GET', '/guilds?' . http_build_query(['action' => 'change_nick', 'name' => $character, 'guild' => $guildName]));
		check($nick() === 'Probe Nick' && str_contains($page, 'Please change the nick with the form on the guild page.'), 'A-05: a link to change_nick no longer clears the nick');
		$admin->request('POST', '/guilds?' . http_build_query(['action' => 'change_nick', 'name' => $character, 'guild' => $guildName]),
			['nick' => 'Moonwatch', 'csrf_token' => $admin->token('/guilds/' . rawurlencode($guildName))]);
		check($nick() === 'Moonwatch', 'A-05: the nick form (a POST with its token) still changes it');
		$live->exec("DELETE FROM `guild_membership` WHERE `player_id` = $charId AND `guild_id` = $guildId");
	}

	// ---- B-06: each rank's Delete button sends its own form (a form inside the Save All form was dropped) ----
	$manager = $admin->request('GET', '/guilds?' . http_build_query(['action' => 'manager', 'guild' => $guildName]));
	$saveAt = strpos($manager, 'action=save_ranks');
	$saveStart = $saveAt === false ? false : strrpos(substr($manager, 0, $saveAt), '<form');
	$saveEnd = $saveStart === false ? false : strpos($manager, '</form>', $saveStart);
	$saveForm = ($saveStart !== false && $saveEnd !== false) ? substr($manager, $saveStart, $saveEnd - $saveStart) : '';
	check($saveForm !== '' && substr_count($saveForm, '<form') === 1 && str_contains($saveForm, 'name="' . $member['id'] . '_name"'), 'B-06: no form inside the Save All form (which still holds the rank names)');
	$bad = [];
	foreach ($ranks as $r) {
		$id = (int)$r['id'];
		$own = preg_match('~<form id="delete-rank-' . $id . '" action="[^"]*action=delete_rank" method="post">\s*<input type="hidden" name="csrf_token" value="[0-9a-f]+"\s*/?>\s*<input type="hidden" name="rankid" value="' . $id . '" />\s*</form>~', $manager, $f, PREG_OFFSET_CAPTURE);
		if (!str_contains($saveForm, '<input type="submit" value="Delete" form="delete-rank-' . $id . '" />') || !$own || $f[0][1] < $saveEnd) {
			$bad[] = $id;
		}
	}
	check(!$bad, 'B-06: every rank\'s Delete button names its own form (after the Save All form, with the rank and the token)' . ($bad ? ': not for ' . implode(', ', $bad) : ''));
	$admin->request('POST', '/guilds?' . http_build_query(['guild' => $guildName, 'action' => 'delete_rank']), ['rankid' => (int)$member['id'], 'csrf_token' => $admin->token('/guilds?' . http_build_query(['action' => 'manager', 'guild' => $guildName]))]);
	check(!(bool)$live->query('SELECT 1 FROM `guild_ranks` WHERE `id` = ' . (int)$member['id'])->fetchColumn(), 'B-06: that form deletes its rank');
}

// ---- A-06: the texts say when a deleted character's place is free (the game removes it after the server save) ----
$save = substr((string)(preg_match('/^\s*globalServerSaveTime\s*=\s*"([^"]+)"/m', (string)file_get_contents($serverPath . 'config.lua'), $s) ? $s[1] : '06:00'), 0, 5);
$note = helper('create-cap');
check(str_contains($note, "A deleted character keeps its place until the next server save ($save US Eastern): delete one, then make the new one after the save.") && !str_contains($note, 'Delete one before you make a new one'),
	"A-06: the Create Character page's note for a full account says when a deleted character's place is free ($save US Eastern)");
$create = (string)file_get_contents("$root/website/system/src/CreateCharacter.php");
check(str_contains($create, "A deleted character keeps its place until the next server save (' . substr((string)(configLua('globalServerSaveTime') ?? '06:00'), 0, 5) . ' US Eastern): delete one, then make the new one after the save.'"),
	'A-06: ... and so does the refusal when a full account makes a character (CreateCharacter.php)');
$delete = (string)file_get_contents("$root/website/system/pages/account/characters/delete.php");
check(str_contains($delete, "Its name and its place on your account are free again after the next server save (' . substr((string)(configLua('globalServerSaveTime') ?? '06:00'), 0, 5) . ' US Eastern).'"),
	'A-06: the deletion\'s message says the name and the place are free after the next server save');
$init = (string)file_get_contents($serverPath . 'data/scripts/globalevents/server_initialization.lua');
check(str_contains($init, 'DELETE FROM `players` WHERE `deletion` != 0 AND `deletion` < "') && (bool)preg_match('/^\s*globalServerSaveShutdown\s*=\s*true/m', (string)file_get_contents($serverPath . 'config.lua')),
	'A-06: what the texts promise: the game deletes them at every start, and the server save restarts it (globalServerSaveShutdown)');

// ---- B-01: both password resets go into the account's history; the password-changed e-mail is on ----
$code = bin2hex(random_bytes(15));
$setCode($code, time());
$reset = new Browser();
$page = $reset->request('POST', '/account/lost/email/set-new-password', ['code' => $code, 'character' => $character, 'password' => 'Astra03new2', 'password_repeat' => 'Astra03new2', 'csrf_token' => $reset->token('/account/manage')]);
$line = (string)$live->query("SELECT `action` FROM `myaac_account_actions` WHERE `account_id` = $bot AND `id` > $actionsBefore ORDER BY `id` DESC LIMIT 1")->fetchColumn();
check(str_contains($page, 'Your password has been changed.') && $line === 'Password reset with the link from the e-mail.', "B-01: a reset with the e-mail link writes the account's history line ($line)");
check(!str_contains($line, 'Astra03new2') && !str_contains($line, $code), '... with no password and no code in it');
// the bot account's password back at once (it is shared, and the test's admin browser holds the old one in its session)
$live->prepare('UPDATE `accounts` SET `password` = ?' . (isset($snapshot['salt']) ? ', `salt` = ?' : '') . ' WHERE `id` = ?')
	->execute(array_merge([$snapshot['password']], isset($snapshot['salt']) ? [$snapshot['salt']] : [], [$bot]));
$step3 = (string)file_get_contents("$root/website/system/pages/account/lost/recovery-key/step-3.php");
check(str_contains($step3, "tibiaot_log_action(\$account, 'Password and e-mail address changed with the recovery key.');"), 'B-01: a reset with the recovery key writes one too (step-3.php; not run here: it changes the login e-mail)');
$boot = (string)file_get_contents("$root/setup/myaac-bootstrap.php");
$on = (string)$live->query("SELECT `value` FROM `myaac_settings` WHERE `name` = 'core' AND `key` = 'mail_send_when_change_password'")->fetchColumn();
check(str_contains($boot, "'mail_send_when_change_password' => 'true',") && $on === 'true', "B-01: the password-changed e-mail is on in the bootstrap and on this site ($on; it goes out once mail is on)");

// ---- B-02: a login lock ends on time; tries while locked don't move it on ----
$out = helper('limiter');
$r = json_decode($out, true) ?: ['error' => trim($out)];
check(($r['locked'] ?? false) === true, "B-02: {$r['max']} wrong passwords lock an address (a made-up one, never 127.0.0.1)");
check(($r['last_kept'] ?? false) === true && ($r['minutes_after_10'] ?? 0) === $r['ttl'] - 10, 'B-02: a try while locked keeps the lock\'s end (ten minutes in: ' . ($r['minutes_after_10'] ?? '?') . ' minutes left)');
check(($r['locked_30s_before_end'] ?? false) === true && ($r['minutes_30s_before_end'] ?? 0) === 1, '... 30 seconds before the end: still locked, "1 minute" left');
check(($r['locked_after_end'] ?? true) === false, "... and at {$r['ttl']} minutes after the try that set it, it is over");
check(($r['other_kept'] ?? false) === true && ($r['old_dropped'] ?? false) === true, 'B-02: cleaning an expired address keeps the other addresses\' counts (load() saved an empty list before)');
$loginSrc = (string)file_get_contents("$root/website/system/pages/account/login.php");
check(str_contains($loginSrc, "'Too many wrong passwords: logging in from your connection is paused for ' . \$minutesLeft . ' minute' . (\$minutesLeft === 1 ? '' : 's')"),
	'B-02: the message says the minutes still left (p5_security.php checks the lock itself)');

// ---- B-03: while the game server is down, an offline answer is kept 10 seconds ----
$state = sys_get_temp_dir() . '/lunaris-astra03-status-' . bin2hex(random_bytes(4)) . '.json';
$planted[] = $state;
$probe = static function () use ($state): array {
	$out = (string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --status-probe "' . $state . '" 2>&1');
	return json_decode($out, true) ?: ['error' => trim($out)];
};
$first = $probe();
check(($first['probes'] ?? -1) === 1 && ($first['online'] ?? true) === false && ($first['lastAttempt'] ?? 0) >= time() - 5, 'B-03: a page view finds the server down (one probe) and remembers when it tried' . (isset($first['error']) ? ': ' . $first['error'] : ''));
$second = $probe();
check(($second['probes'] ?? -1) === 0 && ($second['rowWrites'] ?? -1) === 0 && ($second['online'] ?? true) === false, 'B-03: the next page view within 10 seconds shows "offline" without probing or writing the status rows again');
$saved = json_decode((string)file_get_contents($state), true);
$cached = unserialize($saved['status']);
$cached['lastAttempt'] = time() - 11;
$saved['status'] = serialize($cached);
file_put_contents($state, json_encode($saved));
$third = $probe();
check(($third['probes'] ?? -1) === 1, 'B-03: after 10 seconds it probes again');

// ---- B-04: the online list doesn't load every character again ----
$setFlags(3); // Super Admin: the page ends with MyAAC's "Queries done" note
$onlinePage = static function () use ($admin): array {
	$page = $admin->request('GET', '/online');
	preg_match('/<!-- Queries done: (\d+) -->/', $page, $q);
	preg_match_all('~<td class="lx-online__name">(<a href="[^"]*">[^<]*</a>)~', $page, $rows);
	return [(int)($q[1] ?? -1), $rows[1]];
};
$pick = $live->query("SELECT p.`id`, p.`name` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE a.`email` IN ('@bot6', '@bot7', '@bot9')
	AND p.`group_id` < 4 AND a.`type` < 4 AND p.`id` NOT IN (SELECT `player_id` FROM `players_online`) ORDER BY p.`id` LIMIT 3")->fetchAll(PDO::FETCH_ASSOC);
$madeOnline = [];
register_shutdown_function(static function () use ($live, &$madeOnline): void {
	foreach ($madeOnline as $id) {
		$live->exec("DELETE FROM `players_online` WHERE `player_id` = " . (int)$id);
	}
});
[$q1, $rows1] = $onlinePage();
foreach ($pick as $p) {
	$live->prepare('INSERT IGNORE INTO `players_online` (`player_id`) VALUES (?)')->execute([(int)$p['id']]);
	$madeOnline[] = (int)$p['id'];
}
[$q2, $rows2] = $onlinePage();
foreach ($madeOnline as $id) {
	$live->exec("DELETE FROM `players_online` WHERE `player_id` = $id");
}
$madeOnline = [];
$n = count($pick);
// (give or take one: a cache that refreshes between the two views adds or saves a query; one per player was the bug)
check($n > 0 && $q1 > 0 && count($rows2) === count($rows1) + $n && abs($q2 - $q1) <= 1,
	"B-04: $n more players online, the same number of queries for the online list ($q1 -> $q2; " . count($rows1) . ' -> ' . count($rows2) . ' rows)');
$ours = array_values(array_filter($rows2, static fn(string $a): bool => str_contains($a, '>' . $pick[0]['name'] . '<')));
$theirs = trim(helper('player-link ' . escapeshellarg($pick[0]['name'] ?? '')));
check(count($ours) === 1 && $ours[0] === $theirs, 'B-04: the link is the one getPlayerLink() made (' . ($ours[0] ?? 'none') . ')');
$setFlags(0);

// ---- B-07: the automatic return after login runs under the Content-Security-Policy ----
$page = $admin->request('GET', '/account/manage?' . http_build_query(['redirect' => 'http://localhost:8080/news']));
// (Twig's js escaping writes the address's ":" and "/" as escapes)
check(str_contains($page, 'setTimeout(automaticRedirect, 1000);') && !preg_match('/setTimeout\s*\(\s*["\']/', $page) && (bool)preg_match('~window\.location = "http[^"]*localhost[^"]*8080[^"]*news";~', $page),
	'B-07: the return page after login passes the function, not code in a string (which the CSP blocks)');
$csp = '';
$ch = curl_init(SITE . '/');
curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_HEADERFUNCTION => static function ($ch, string $h) use (&$csp): int {
	if (stripos($h, 'Content-Security-Policy') === 0) {
		$csp .= $h;
	}
	return strlen($h);
}]);
curl_exec($ch);
curl_close($ch);
check(str_contains($csp, "script-src 'self' 'unsafe-inline'") && !str_contains($csp, 'unsafe-eval'), "... the policy allows no code in strings ('unsafe-eval'), which is why the string form never ran");

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
