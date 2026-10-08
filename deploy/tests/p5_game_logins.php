<?php
// Game logins on Account Management and on every password change (client launch chat's request, 2026-10-04, after
// 4273bf89: session logins and "Remember Me on This Device"; website/plugins/lunaris-site/lib/GameLogins.php).
// 1. The library on a scratch database `test_lunaris_gamelogins` (made and dropped here): missing tables show nothing
//    and end nothing without an error; addresses shown in part; expired rows not counted but still deleted; a deadlock
//    or lock wait is tried again, and one that stays is reported (Astra review 04).
// 2. The live site with Bot Tester 3's account (@bot3, setup/bot-accounts.local.sql) and Bot Tester 2's as the account
//    that must stay untouched: test rows put in both tables; the Game Logins box (counts, addresses in part, nothing
//    secret); Log Out Everywhere refused without the token, then both tables emptied for bot3 only, a note shown once
//    and a line in the account's logs; MyAAC's Change Password and the lost-account reset by e-mail code end them too,
//    and say so when a second connection holds the game logins past the three tries (Astra review 04, round 2, A-09),
//    also when the account's history line fails too (round 3, A-15: a trigger refuses Bot Tester 3's lines for a moment;
//    Log Out Everywhere's note as well).
//    Bot Tester 3's password, e-mail code (and salt) are put back directly at the end, even when a check fails, and
//    the lines the test adds to its account's logs are removed. A run that was stopped before that (killed) is put back
//    at the next run's start, from what it wrote down first.
// 3. The sources: every place that saves a new password for an existing account ends the game logins.
// Needs the website on port 8080.
//   tools\php\php.exe deploy\tests\p5_game_logins.php
const SITE = 'http://127.0.0.1:8080';
const SCRATCH = 'test_lunaris_gamelogins';
$root = dirname(__DIR__, 2);

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

// ---- 1. the library on a scratch database ----
define('MYAAC', true);
function log_append(string $file, string $line): void
{
	$GLOBALS['logged_lines'][] = "$file: $line";
}
require $root . '/website/plugins/lunaris-site/lib/GameLogins.php';
use LunarisSite\GameLogins;

$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
if ((string)$site['database_name'] === SCRATCH) {
	exit("refusing: the scratch database must not be the live one\n");
}
$connect = static fn(string $database = '') => new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306)
	. ($database !== '' ? ';dbname=' . $database : '') . ';charset=utf8mb4', (string)$site['database_user'], (string)$site['database_password'],
	[PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$live = $connect((string)$site['database_name']);
$server = $connect();
unset($site);
// one run at a time: two runs share Bot Tester 3 and the scratch database. MariaDB frees the lock when a run's
// connection ends, even a killed one's, so a journal found while holding it belongs to a run that is gone (below)
if ((int)$live->query("SELECT GET_LOCK('p5_game_logins', 0)")->fetchColumn() !== 1) {
	echo "Another p5_game_logins run is going on: try again when it ends.\n";
	exit(1);
}
// (A-15's trigger statements below wait at most 5 seconds for the history table: one that waited would hold every
// account's history lines behind it on this shared database, L35)
$live->exec('SET SESSION lock_wait_timeout = 5');
$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
$server->exec('CREATE DATABASE `' . SCRATCH . '` CHARACTER SET utf8mb4');
$db = $connect(SCRATCH);
$GLOBALS['logged_lines'] = [];

check(GameLogins::devices(7) === [] && GameLogins::sessions(7) === 0, 'missing tables: no devices, no sessions');
check(GameLogins::endAll(7) === ['devices' => 0, 'sessions' => 0] && $GLOBALS['logged_lines'] === [], 'missing tables: Log Out Everywhere ends nothing and logs nothing');

$db->exec('CREATE TABLE `account_sessions` (`id` VARCHAR(191) NOT NULL, `account_id` INTEGER UNSIGNED NOT NULL, `expires` BIGINT UNSIGNED NOT NULL, PRIMARY KEY (`id`))');
$db->exec('CREATE TABLE `lunaris_login_tokens` (`id` CHAR(64) NOT NULL, `account_id` INT UNSIGNED NOT NULL, `chain` CHAR(32) NOT NULL, `previous_id` CHAR(64) NULL,'
	. ' `previous_until` INT UNSIGNED NOT NULL DEFAULT 0, `previous_ip` VARCHAR(45) NOT NULL DEFAULT \'\', `salt` CHAR(32) NOT NULL, `password_check` CHAR(64) NOT NULL,'
	. ' `created` INT UNSIGNED NOT NULL, `last_used` INT UNSIGNED NOT NULL, `expires` INT UNSIGNED NOT NULL, `last_ip` VARCHAR(45) NOT NULL DEFAULT \'\', PRIMARY KEY (`id`))');
$now = time();
$device = static function (PDO $pdo, int $account, int $lastUsed, int $expires, string $ip, ?string $id = null): string {
	$id ??= hash('sha256', random_bytes(16));
	$pdo->prepare('INSERT INTO `lunaris_login_tokens` (`id`, `account_id`, `chain`, `salt`, `password_check`, `created`, `last_used`, `expires`, `last_ip`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)')
		->execute([$id, $account, bin2hex(random_bytes(16)), bin2hex(random_bytes(16)), hash('sha256', 'test'), $lastUsed - 3600, $lastUsed, $expires, $ip]);
	return $id;
};
$session = static function (PDO $pdo, int $account, int $expires, ?string $id = null): string {
	$id ??= hash('sha256', random_bytes(16));
	$pdo->prepare('INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)')->execute([$id, $account, $expires]);
	return $id;
};
$device($db, 7, $now - 7200, $now + 86400, '203.0.113.57');
$device($db, 7, $now - 60, $now + 86400, '2001:db8:85a3::8a2e:370:7334');
$device($db, 7, $now - 99999, $now - 10, '198.51.100.9'); // expired
$device($db, 8, $now - 60, $now + 86400, '192.0.2.1');
$session($db, 7, $now + 3600);
$session($db, 7, $now - 5); // expired
$session($db, 8, $now + 3600);
$list = GameLogins::devices(7);
check(count($list) === 2 && $list[0]['address'] === '2001:db8:85a3:x' && $list[1]['address'] === '203.0.113.x', 'devices: the two still working, most recently used first, addresses shown in part');
check(GameLogins::sessions(7) === 1, 'sessions: the expired one not counted');
check(GameLogins::endAll(7) === ['devices' => 2, 'sessions' => 1], 'Log Out Everywhere says what still worked');
$left = static fn(PDO $pdo, string $table, int $account): int => (int)$pdo->query("SELECT COUNT(*) FROM `$table` WHERE `account_id` = $account")->fetchColumn();
check($left($db, 'lunaris_login_tokens', 7) === 0 && $left($db, 'account_sessions', 7) === 0, '... and deletes every row of the account, expired ones too');
check($left($db, 'lunaris_login_tokens', 8) === 1 && $left($db, 'account_sessions', 8) === 1, 'another account is untouched');
check(GameLogins::maskAddress('') === 'unknown' && GameLogins::maskAddress('not an address') === 'unknown' && GameLogins::maskAddress('10.0.0.1') === '10.0.0.x'
	&& GameLogins::maskAddress('::1') === '0:0:0:x', 'maskAddress: empty, rubbish, IPv4, IPv6');
// the wording review's words (W-17): "remembered devices forgotten", "game logins ended"
check(GameLogins::doneText(['devices' => 1, 'sessions' => 2]) === 'Logged out everywhere: 1 remembered device forgotten and 2 game logins ended.'
	&& GameLogins::doneText(['devices' => 2, 'sessions' => 1]) === 'Logged out everywhere: 2 remembered devices forgotten and 1 game login ended.'
	&& GameLogins::doneText([]) === 'Logged out everywhere: 0 remembered devices forgotten and 0 game logins ended.', 'the done note: singular and plural');

// Astra review 04 (A-02's review): the device's delete can meet a game login replacing that device's token at the same
// moment and be the one MariaDB rolls back (a deadlock, 1213; or a lock wait, 1205). It used to be logged and ignored, so
// the device and that login's new session survived "Log Out Everywhere" while the page said both ended. A stand-in
// database answers the first deletes of the devices with such an error.
final class FlakyDb
{
	public function __construct(private PDO $pdo, public int $fails, private int $code, private string $table = 'lunaris_login_tokens')
	{
	}

	public function exec(string $sql): int|false
	{
		if ($this->fails > 0 && str_contains($sql, $this->table)) {
			$this->fails--;
			$error = new PDOException("SQLSTATE[40001]: Serialization failure: {$this->code} Deadlock found when trying to get lock");
			$error->errorInfo = ['40001', $this->code, 'Deadlock found when trying to get lock'];
			throw $error;
		}
		return $this->pdo->exec($sql);
	}

	public function query(string $sql): PDOStatement|false
	{
		return $this->pdo->query($sql);
	}
}
$real = $db;
$device($real, 7, $now - 60, $now + 86400, '203.0.113.58');
$session($real, 7, $now + 3600);
$db = new FlakyDb($real, 2, 1213);
$ended = GameLogins::endAll(7);
$db = $real;
check(!isset($ended['failed']) && $left($real, 'lunaris_login_tokens', 7) === 0 && $left($real, 'account_sessions', 7) === 0,
	'a deadlock with a game login is tried again: the device and the session end');
$device($real, 7, $now - 60, $now + 86400, '203.0.113.59');
$db = new FlakyDb($real, 3, 1205);
$ended = GameLogins::endAll(7);
$db = $real;
check(($ended['failed'] ?? false) === true && $left($real, 'lunaris_login_tokens', 7) === 1, 'a lock that does not go away is reported, not hidden');
check(GameLogins::doneText($ended) === 'Log Out Everywhere could not finish just now. Please try again.', '... in plain words: try again');
$real->exec('DELETE FROM `lunaris_login_tokens` WHERE `account_id` = 7');
$session($real, 7, $now + 3600);
$db = new FlakyDb($real, 3, 1205, 'account_sessions');
$ended = GameLogins::endAll(7);
$db = $real;
check(($ended['failed'] ?? false) === true && $left($real, 'account_sessions', 7) === 1, '... and so is one on the game logins');
$real->exec('DELETE FROM `account_sessions` WHERE `account_id` = 7');
$real = null;
$db = null;
$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
echo 'Scratch database ' . SCRATCH . " dropped.\n";

// ---- 2. the live site ----
final class Browser
{
	private string $jar;

	public function __construct()
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-gamelogins-' . getmypid() . '.txt';
		@unlink($this->jar);
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}

	/** Where the last request without following redirects was sent (its Location header). */
	public string $location = '';

	public function request(string $method, string $url, array $form = [], bool $follow = true): string
	{
		$this->location = '';
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => $follow, CURLOPT_TIMEOUT => 60,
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
		curl_close($ch);
		return $body;
	}

	public function token(string $url): string
	{
		return preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->request('GET', $url), $m) ? $m[1] : '';
	}
}

preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$password = $m[1] ?? '';
$accountOf = static function (string $character) use ($live): int {
	$st = $live->prepare('SELECT `account_id` FROM `players` WHERE `name` = ?');
	$st->execute([$character]);
	return (int)$st->fetchColumn();
};
$bot3 = $accountOf('Bot Tester 3');
$bot2 = $accountOf('Bot Tester 2');
$hasSalt = (bool)$live->query("SHOW COLUMNS FROM `accounts` LIKE 'salt'")->fetch();
$hasTables = (bool)$live->query("SHOW TABLES LIKE 'lunaris_login_tokens'")->fetch() && (bool)$live->query("SHOW TABLES LIKE 'account_sessions'")->fetch();
if (!check($password !== '' && $bot3 > 0 && $bot2 > 0 && $bot3 !== $bot2 && $hasTables, 'Bot Tester 3 and 2 have accounts; both tables exist (the login server made its table)')) {
	echo "$passed passed, $failed failed\n";
	exit(1);
}
// A run stopped before its clean-up (a test piped into Select-Object -First is killed at once) left its rows in both
// tables, and the next run counted them (Astra 04 verify chat, 2026-10-07). So each run writes down what it changes
// before it changes it, and the next run (one at a time: the lock at the top) puts that back first: the rows deleted,
// Bot Tester 3's password set from setup/bot-accounts.local.sql and its e-mail code cleared, its log lines removed.
$journal = sys_get_temp_dir() . '/p5_game_logins.journal.json';
$stopped = is_file($journal) ? json_decode((string)file_get_contents($journal), true) : null;
if (is_array($stopped)) {
	foreach (['lunaris_login_tokens', 'account_sessions'] as $table) {
		foreach ((array)($stopped['rows'][$table] ?? []) as $id) {
			$live->prepare("DELETE FROM `$table` WHERE `id` = ?")->execute([(string)$id]);
		}
	}
	if (!empty($stopped['password'])) {
		$live->prepare('UPDATE `accounts` SET `password` = ?, `email_code` = \'\', `email_code_time` = 0 WHERE `id` = ?')->execute([sha1($password), $bot3]);
	}
	if (!empty($stopped['key'])) {
		// (A-15's recovery-key case runs only on an account without one)
		$live->exec("UPDATE `accounts` SET `key` = '' WHERE `id` = $bot3");
	}
	// (only that run's own lines: Bot Tester 3's, written during its run, which never takes 10 minutes)
	$live->exec("DELETE FROM `myaac_account_actions` WHERE `account_id` = $bot3 AND `id` > " . (int)($stopped['actionsBefore'] ?? PHP_INT_MAX)
		. ' AND `date` <= ' . ((int)($stopped['started'] ?? 0) + 600));
	echo 'A run stopped before its clean-up left rows' . (!empty($stopped['password']) ? " and Bot Tester 3's password changed" : '') . ": put back first.\n";
}
@unlink($journal);
// email_code_time: when the reset code was sent (Astra review 03, A-04: a code works 24 hours)
$snapshot = $live->query('SELECT `password`, `email_code`, `email_code_time`, `key`' . ($hasSalt ? ', `salt`' : '') . " FROM `accounts` WHERE `id` = $bot3")->fetch(PDO::FETCH_ASSOC);
$ours = ['lunaris_login_tokens' => [], 'account_sessions' => []];
$actionsBefore = (int)$live->query('SELECT COALESCE(MAX(`id`), 0) FROM `myaac_account_actions`')->fetchColumn(); // the test's log lines go again
$passwordTouched = false;
$keyTouched = false;
$startedAt = time();
$writeDown = static function () use ($journal, &$ours, &$passwordTouched, &$keyTouched, $actionsBefore, $startedAt): void {
	file_put_contents($journal, json_encode(['rows' => $ours, 'password' => $passwordTouched, 'key' => $keyTouched, 'actionsBefore' => $actionsBefore, 'started' => $startedAt]));
};
register_shutdown_function(static function () use ($live, $bot3, $snapshot, &$ours, $hasSalt, $actionsBefore, $journal): void {
	// (the trigger first: a statement below that waits for a row a stopped run left held must not keep it there)
	$live->exec('DROP TRIGGER IF EXISTS `p5_game_logins_audit_fails`'); // (A-15's, below)
	$st = $live->prepare('UPDATE `accounts` SET `password` = ?, `email_code` = ?, `email_code_time` = ?, `key` = ?' . ($hasSalt ? ', `salt` = ?' : '') . ' WHERE `id` = ?');
	$st->execute(array_merge([$snapshot['password'], $snapshot['email_code'], $snapshot['email_code_time'], $snapshot['key']], $hasSalt ? [$snapshot['salt']] : [], [$bot3]));
	foreach ($ours as $table => $ids) {
		foreach ($ids as $id) {
			$live->prepare("DELETE FROM `$table` WHERE `id` = ?")->execute([$id]);
		}
	}
	$live->exec("DELETE FROM `myaac_account_actions` WHERE `account_id` = $bot3 AND `id` > $actionsBefore");
	@unlink($journal);
	echo "Bot Tester 3's password, e-mail code and recovery key put back; test rows and log lines removed.\n";
});
// (a run killed while A-15's trigger was there left it: it refuses only Bot Tester 3's history lines, and goes now)
$live->exec('DROP TRIGGER IF EXISTS `p5_game_logins_audit_fails`');
$now = time();
$seed = static function () use ($live, $bot3, $bot2, $device, $session, &$ours, $now, $writeDown): void {
	// (the ids are written down before their rows exist, so a run killed in between leaves no row the next one can't find)
	$t = [];
	$s = [];
	for ($i = 0; $i < 3; $i++) {
		$ours['lunaris_login_tokens'][] = $t[] = hash('sha256', random_bytes(16));
		$ours['account_sessions'][] = $s[] = hash('sha256', random_bytes(16));
	}
	$writeDown();
	$device($live, $bot3, $now - 120, $now + 86400, '203.0.113.57', $t[0]);
	$device($live, $bot3, $now - 99999, $now - 10, '198.51.100.9', $t[1]); // expired
	$device($live, $bot2, $now - 60, $now + 86400, '192.0.2.1', $t[2]);
	$session($live, $bot3, $now + 3600, $s[0]);
	$session($live, $bot3, $now + 7200, $s[1]);
	$session($live, $bot2, $now + 3600, $s[2]);
};
$count = static fn(string $table, int $account): int => (int)$live->query("SELECT COUNT(*) FROM `$table` WHERE `account_id` = $account")->fetchColumn();
$open = static fn(int $account): int => (int)$live->query("SELECT COUNT(*) FROM `account_sessions` WHERE `account_id` = $account AND `expires` >= " . time())->fetchColumn();
$bot2Before = static fn(): array => [$count('lunaris_login_tokens', $bot2), $count('account_sessions', $bot2)];

$seed();
$bot2Rows = $bot2Before();
$browser = new Browser();
$browser->request('POST', SITE . '/account/manage', ['account_login' => '@bot3', 'password_login' => $password, 'csrf_token' => $browser->token(SITE . '/account/manage')]);
$page = $browser->request('GET', SITE . '/account/manage');
check(str_contains($page, 'Lunari and VIP'), 'Bot Tester 3\'s account logs in');
check(str_contains($page, 'Game Logins') && str_contains($page, 'id="game-logins"') && strpos($page, 'Game Logins') < strpos($page, 'Character Page'),
	'Account Management shows the Game Logins box (before Character Page)');
check(str_contains($page, 'Remembered Devices: 1<'), 'one remembered device (the expired one not counted)');
check(str_contains($page, 'Recent Game Logins: ' . $open($bot3) . '<'), 'the open game login sessions counted as "Recent Game Logins" (' . $open($bot3) . ')');
check(str_contains($page, 'from 203.0.113.x') && !str_contains($page, '203.0.113.57') && !str_contains($page, '198.51.100'), 'the address shown in part; the expired device not listed');
$secret = $live->query("SELECT `id`, `chain`, `salt`, `password_check` FROM `lunaris_login_tokens` WHERE `account_id` = $bot3")->fetch(PDO::FETCH_ASSOC);
check(!str_contains($page, $secret['id']) && !str_contains($page, $secret['chain']) && !str_contains($page, $secret['salt']) && !str_contains($page, $secret['password_check']),
	'no token id, chain, salt or check on the page');
check(preg_match('~<form class="lx-gamelogins__form" action="[^"]*/game-logins" method="post"><input type="hidden" name="csrf_token"~', $page) === 1
	&& str_contains($page, '>Log Out Everywhere</button>') && str_contains($page, 'Characters already in the game stay until they log out.'),
	'Log Out Everywhere is a form with the token, explained in plain words');

$refused = $browser->request('POST', SITE . '/game-logins', []);
check(str_contains($refused, 'token is invalid') && $count('lunaris_login_tokens', $bot3) >= 2 && $open($bot3) >= 2, 'a POST without the token is refused and ends nothing');
$browser->request('POST', SITE . '/game-logins', ['csrf_token' => str_repeat('0', 32)]);
check($count('lunaris_login_tokens', $bot3) >= 2, 'a POST with a wrong token ends nothing');
$sessionsBefore = $open($bot3);
// the site's own links name its configured address (localhost here), so the redirect is checked, not followed
$browser->request('POST', SITE . '/game-logins', ['csrf_token' => $browser->token(SITE . '/account/manage')], false);
check(str_ends_with($browser->location, '/account/manage#Game+Logins'), 'Log Out Everywhere goes back to Account Management, to the box (' . $browser->location . ')');
$after = $browser->request('GET', SITE . '/account/manage');
check($count('lunaris_login_tokens', $bot3) === 0 && $count('account_sessions', $bot3) === 0, 'Log Out Everywhere empties both tables for the account (expired rows too)');
check($bot2Before() === $bot2Rows, 'Bot Tester 2\'s devices and sessions are untouched');
$note = 'Logged out everywhere: 1 remembered device forgotten and ' . $sessionsBefore . ' game login' . ($sessionsBefore === 1 ? '' : 's') . ' ended.';
check(str_contains($after, 'Lunari and VIP') && str_contains($after, 'lx-alert--success') && str_contains($after, $note), "back on Account Management with the note \"$note\"");
check(str_contains($after, 'Remembered Devices: 0<') && str_contains($after, 'Recent Game Logins: 0<') && !str_contains($after, '>Log Out Everywhere</button>'),
	'afterwards: nothing left, so no button');
check(!str_contains($browser->request('GET', SITE . '/account/manage'), 'lx-alert--success'), 'the note shows only once');
$logged = $live->query("SELECT `action` FROM `myaac_account_actions` WHERE `account_id` = $bot3 ORDER BY `date` DESC, `id` DESC LIMIT 1")->fetchColumn();
check($logged === $note, 'the account\'s logs note it');

// Log Out Everywhere while a game login holds the account's devices (here a second connection): each try gives up
// after 3 seconds, so the page answers in about 10 and says it could not finish (Astra 04: a lock wait was 50 seconds a
// try, past the page's time)
$seed();
$holder = $connect((string)$live->query('SELECT DATABASE()')->fetchColumn());
$holder->beginTransaction();
$holder->query("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = $bot3 FOR UPDATE")->fetchAll();
$token = $browser->token(SITE . '/account/manage');
$start = microtime(true);
$browser->request('POST', SITE . '/game-logins', ['csrf_token' => $token], false);
$took = microtime(true) - $start;
$holder->rollBack();
$holder = null;
$held = $browser->request('GET', SITE . '/account/manage');
check($took < 15 && str_contains($held, 'lx-alert--error') && str_contains($held, 'Log Out Everywhere could not finish just now. Please try again.'),
	'a held device: the page gives up in ' . round($took, 1) . ' s and says it could not finish');
check($count('lunaris_login_tokens', $bot3) === 2, '... and the devices it could not end are still there, as it says');

// MyAAC's Change Password
$seed();
$bot2Rows = $bot2Before();
$newPassword = 'Lx' . bin2hex(random_bytes(5)) . '7';
$passwordTouched = true;
$writeDown();
$done = $browser->request('POST', SITE . '/account/change-password', ['old_password' => $password, 'new_password' => $newPassword,
	'new_password_confirm' => $newPassword, 'csrf_token' => $browser->token(SITE . '/account/change-password')]);
check(str_contains($done, 'Your password is changed. Every remembered device and game login was logged out.'), 'Change Password works (and says what it ended: wording review W-16 (c))');
check(!str_contains($done, $newPassword), '... and its page never shows the new password');
check($count('lunaris_login_tokens', $bot3) === 0 && $count('account_sessions', $bot3) === 0 && $bot2Before() === $bot2Rows,
	'... and ends every remembered device and game login session of the account (only)');

// Astra review 04, round 2 (A-09): a password change while the account's game logins are held (here by a second
// connection), so their delete can't finish in its three tries: the password is changed, and the page says what it could
// not end and where to finish it. It used to say everything was logged out, while a 24-hour game login stayed. The hold
// goes by the sessions' index by account only (made by the login server, Astra 04 X-03): without it a hold would lock
// every account's game logins on this shared server for 10 seconds, so the run stops instead
$hasSessionIndex = (int)$live->query("SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'account_sessions' AND INDEX_NAME = 'account_sessions_account'")->fetchColumn() > 0;
if (!check($hasSessionIndex, 'account_sessions has its index by account (the holds below lock only Bot Tester 3\'s part of it)')) {
	echo "$passed passed, $failed failed\n";
	exit(1);
}
$holdSessions = static function () use ($connect, $live, $bot3): PDO {
	$holder = $connect((string)$live->query('SELECT DATABASE()')->fetchColumn());
	$holder->beginTransaction();
	$holder->query("SELECT `id` FROM `account_sessions` FORCE INDEX (`account_sessions_account`) WHERE `account_id` = $bot3 FOR UPDATE")->fetchAll();
	return $holder;
};
$seed();
$holder = $holdSessions();
$heldPassword = 'Lx' . bin2hex(random_bytes(5)) . '9';
$token = $browser->token(SITE . '/account/change-password');
$done = $browser->request('POST', SITE . '/account/change-password', ['old_password' => $newPassword, 'new_password' => $heldPassword,
	'new_password_confirm' => $heldPassword, 'csrf_token' => $token]);
$holder->rollBack();
$holder = null;
check(str_contains($done, 'Your password is changed. We could not log out every remembered device and game login just now. Please use Log Out Everywhere in Game Logins on')
	&& !str_contains($done, 'Every remembered device and game login was logged out.'), 'held game logins: Change Password says it could not log them all out, and where to finish it');
check($count('lunaris_login_tokens', $bot3) === 0 && $count('account_sessions', $bot3) === 2, '... as it says: the devices ended, the two game logins it could not end are still there');
$browser->request('POST', SITE . '/account/logout', ['csrf_token' => $browser->token(SITE . '/account/manage')]);

// the lost-account reset by e-mail code
$seed();
$bot2Rows = $bot2Before();
$code = bin2hex(random_bytes(16));
$live->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ? WHERE `id` = ?')->execute([$code, time(), $bot3]); // sent just now
$reset = new Browser();
$resetPassword = 'Lx' . bin2hex(random_bytes(5)) . '8';
$finish = $reset->request('POST', SITE . '/account/lost/email/set-new-password', ['code' => $code, 'character' => 'Bot Tester 3',
	'password' => $resetPassword, 'password_repeat' => $resetPassword, 'csrf_token' => $reset->token(SITE . '/account/manage')]);
$hash = (string)$live->query("SELECT `password` FROM `accounts` WHERE `id` = $bot3")->fetchColumn();
check($hash !== (string)$snapshot['password'] && !str_contains($finish, 'Wrong code'), 'the lost-account reset by e-mail code sets a new password');
check(str_contains($finish, 'Your password has been changed.') && !str_contains($finish, $resetPassword), '... and its page says so without showing the password');
check($count('lunaris_login_tokens', $bot3) === 0 && $count('account_sessions', $bot3) === 0 && $bot2Before() === $bot2Rows,
	'... and ends every remembered device and game login session of the account (only)');
// ... and with its game logins held (A-09): the page says to finish it after logging in
$seed();
$code = bin2hex(random_bytes(16));
$live->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ? WHERE `id` = ?')->execute([$code, time(), $bot3]);
$holder = $holdSessions();
$reset = new Browser();
$heldReset = 'Lx' . bin2hex(random_bytes(5)) . '6';
$finish = $reset->request('POST', SITE . '/account/lost/email/set-new-password', ['code' => $code, 'character' => 'Bot Tester 3',
	'password' => $heldReset, 'password_repeat' => $heldReset, 'csrf_token' => $reset->token(SITE . '/account/manage')]);
$holder->rollBack();
$holder = null;
check(str_contains($finish, 'Your password has been changed.') && str_contains($finish, 'We could not log out every remembered device and game login just now. After you log in, please use Log Out Everywhere in Game Logins on'),
	'held game logins during the reset by e-mail code: the page says to finish it after logging in');
check($count('lunaris_login_tokens', $bot3) === 0 && $count('account_sessions', $bot3) === 2, '... as it says: the two game logins it could not end are still there');

// Astra review 04, round 3 (A-15): the account's history line (MyAAC's logAction, one insert) fails too, after the game
// logins could not all be ended: each page still says so and where to finish it. Before, the insert's error ended the
// page (PHP's error page): the new password was saved, and the warning never shown; Log Out Everywhere lost its "could
// not finish" note the same way (the sweep). The insert fails by a trigger that refuses Bot Tester 3's history lines only,
// dropped right after each case (and by the shutdown function, and at the next run's start)
$auditFails = static function (bool $on) use ($live, $bot3): void {
	$live->exec('DROP TRIGGER IF EXISTS `p5_game_logins_audit_fails`');
	if ($on) {
		$live->exec("CREATE TRIGGER `p5_game_logins_audit_fails` BEFORE INSERT ON `myaac_account_actions` FOR EACH ROW BEGIN IF NEW.`account_id` = $bot3 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'p5_game_logins: the history line fails (Astra 04 A-15)'; END IF; END");
	}
};
$historyLines = static fn(): int => (int)$live->query("SELECT COUNT(*) FROM `myaac_account_actions` WHERE `account_id` = $bot3 AND `id` > $actionsBefore")->fetchColumn();
$errorLog = "$root/website/system/logs/error.log";
$errorLogLines = static function () use ($errorLog): int {
	clearstatcache();
	return is_file($errorLog) ? substr_count((string)file_get_contents($errorLog), 'its history line was left out') : 0;
};
// (Change Password's own login: the browser logged out after the held change above, whose password the account has now)
$browser->request('POST', SITE . '/account/manage', ['account_login' => '@bot3', 'password_login' => $heldReset, 'csrf_token' => $browser->token(SITE . '/account/manage')]);
check(str_contains($browser->request('GET', SITE . '/account/manage'), 'Lunari and VIP'), 'A-15 setup: Bot Tester 3 logs in again (its password from the last reset)');
$seed();
$linesBefore = $historyLines();
$logBefore = $errorLogLines();
$holder = $holdSessions();
$auditFails(true);
$auditPassword = 'Lx' . bin2hex(random_bytes(5)) . '5';
try {
	$done = $browser->request('POST', SITE . '/account/change-password', ['old_password' => $heldReset, 'new_password' => $auditPassword,
		'new_password_confirm' => $auditPassword, 'csrf_token' => $browser->token(SITE . '/account/change-password')]);
} finally {
	$auditFails(false);
	$holder->rollBack();
	$holder = null;
}
check(str_contains($done, 'Your password is changed. We could not log out every remembered device and game login just now. Please use Log Out Everywhere in Game Logins on'),
	'A-15: the game logins held and the history line failing: Change Password still says what it could not log out, and where to finish it');
check($historyLines() === $linesBefore && $errorLogLines() === $logBefore + 1, '... the history line left out, and the error log says so (once)');
// (logged in with the new password: on pages that died before keeping it in the session, the browser was logged out, and
// the cases below would fail for that reason alone; the A-15 review)
$browser->request('POST', SITE . '/account/manage', ['account_login' => '@bot3', 'password_login' => $auditPassword, 'csrf_token' => $browser->token(SITE . '/account/manage')]);
check(str_contains($browser->request('GET', SITE . '/account/manage'), 'Lunari and VIP'), 'A-15: Bot Tester 3 logs in with the password Change Password set');
// the recovery key (the A-15 review's Medium: the key is stored first and shown only once, after the history line): a
// failing history line still shows the key, the one stored
$keyTouched = true;
$writeDown();
$live->exec("UPDATE `accounts` SET `key` = '' WHERE `id` = $bot3");
$auditFails(true);
try {
	$shown = $browser->request('POST', SITE . '/account/register', ['reg_password' => $auditPassword, 'registeraccountsave' => '1',
		'csrf_token' => $browser->token(SITE . '/account/register')]);
} finally {
	$auditFails(false);
}
$storedKey = (string)$live->query("SELECT `key` FROM `accounts` WHERE `id` = $bot3")->fetchColumn();
check($storedKey !== '' && str_contains($shown, 'Your Recovery Key') && str_contains($shown, '<b>' . $storedKey . '</b>'),
	'A-15\'s review: a failing history line still shows the new recovery key, the one stored');
// Log Out Everywhere (the sweep): a held device and a failing history line still bring back the "could not finish" note
$seed();
$holder = $connect((string)$live->query('SELECT DATABASE()')->fetchColumn());
$holder->beginTransaction();
$holder->query("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = $bot3 FOR UPDATE")->fetchAll();
$auditFails(true);
try {
	$token = $browser->token(SITE . '/account/manage');
	$browser->request('POST', SITE . '/game-logins', ['csrf_token' => $token], false);
} finally {
	$auditFails(false);
	$holder->rollBack();
	$holder = null;
}
$held = $browser->request('GET', SITE . '/account/manage');
check(str_contains($held, 'lx-alert--error') && str_contains($held, 'Log Out Everywhere could not finish just now. Please try again.'),
	'A-15\'s sweep: a held device and a failing history line: Log Out Everywhere still says it could not finish');
$browser->request('POST', SITE . '/account/logout', ['csrf_token' => $browser->token(SITE . '/account/manage')]);
// the reset by e-mail code
$seed();
$code = bin2hex(random_bytes(16));
$live->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ? WHERE `id` = ?')->execute([$code, time(), $bot3]);
$holder = $holdSessions();
$auditFails(true);
$reset = new Browser();
$auditReset = 'Lx' . bin2hex(random_bytes(5)) . '4';
try {
	$finish = $reset->request('POST', SITE . '/account/lost/email/set-new-password', ['code' => $code, 'character' => 'Bot Tester 3',
		'password' => $auditReset, 'password_repeat' => $auditReset, 'csrf_token' => $reset->token(SITE . '/account/manage')]);
} finally {
	$auditFails(false);
	$holder->rollBack();
	$holder = null;
}
check(str_contains($finish, 'Your password has been changed.') && str_contains($finish, 'We could not log out every remembered device and game login just now. After you log in, please use Log Out Everywhere in Game Logins on'),
	'A-15: the same during the reset by e-mail code: the page still says to finish it after logging in');

// ---- 3. the sources ----
$sites = [
	'system/pages/account/change-password.php' => "tibiaot_end_game_logins((int)\$account_logged->getId(), 'change password')",
	'system/pages/account/lost/email/set-new-password.php' => "tibiaot_end_game_logins((int)\$account->getId(), 'lost account by e-mail')",
	'system/pages/account/lost/recovery-key/step-3.php' => "tibiaot_end_game_logins((int)\$account->getId(), 'lost account by recovery key')",
	'admin/pages/accounts.php' => "tibiaot_end_game_logins((int)\$account->getId(), 'admin panel')",
];
foreach ($sites as $file => $call) {
	$src = (string)file_get_contents("$root/website/$file");
	$set = strpos($src, '->setPassword(');
	$end = strpos($src, $call);
	check($set !== false && $end !== false && $end > $set && substr_count(substr($src, $set, $end - $set), "\n") <= 12, "$file ends the game logins right after the new password is saved");
}
// every other place that saves a password: the sign-up (a new account), the class itself and the web installer (its admin
// account; locked after the first install, and the VPS never runs it: setup/myaac-bootstrap.php)
$others = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$root/website", FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
	$path = str_replace('\\', '/', substr($f->getPathname(), strlen("$root/website/")));
	if (str_ends_with($path, '.php') && !str_starts_with($path, 'vendor/') && !str_starts_with($path, 'system/cache/') && !isset($sites[$path])
		&& str_contains((string)file_get_contents($f->getPathname()), '->setPassword(')) {
		$others[] = $path;
	}
}
sort($others);
check($others === ['install/steps/7-finish.php', 'system/libs/pot/OTS_Account.php', 'system/pages/account/create.php'],
	'no other page saves a password (only the sign-up, the class and the locked installer: ' . implode(', ', $others) . ')');
$helper = (string)file_get_contents("$root/website/system/functions_custom.php");
check(str_contains($helper, 'function tibiaot_end_game_logins(int $accountId, string $where): bool') && str_contains($helper, 'return \LunarisSite\GameLogins::endAfterPasswordChange'),
	'the helper (functions_custom.php) calls the library, which never stops a password change, and says whether everything ended');
// (A-09) every page that saves a new password says when the game logins could not all be ended
$says = [
	'system/pages/account/change-password.php' => ['$gameLoginsEnded = tibiaot_end_game_logins(', 'tibiaot_game_logins_not_ended(true)'],
	'system/pages/account/lost/email/set-new-password.php' => ['$gameLoginsEnded = tibiaot_end_game_logins(', 'tibiaot_game_logins_not_ended(false)'],
	'system/pages/account/lost/recovery-key/step-3.php' => ['$gameLoginsEnded = tibiaot_end_game_logins(', 'tibiaot_game_logins_not_ended(false)'],
	'admin/pages/accounts.php' => ['!tibiaot_end_game_logins(', 'could not all be logged out'],
];
foreach ($says as $file => [$kept, $said]) {
	$src = (string)file_get_contents("$root/website/$file");
	check(str_contains($src, $kept) && str_contains($src, $said), "$file says when the game logins could not all be ended");
}
// (round 2, our X-04) Change Password ends the game logins before it writes its log line: a database error there skipped
// the logout and kept the new password
$src = (string)file_get_contents("$root/website/system/pages/account/change-password.php");
$end = strpos($src, 'tibiaot_end_game_logins((int)$account_logged->getId()');
$log = strpos($src, "tibiaot_log_action(\$account_logged, 'Account password changed.')");
check($end !== false && $log !== false && $end < $log, 'Change Password ends the game logins before its log line, as the resets do');
// (round 3, A-15) the four pages write their history line through the helper that never stops the page (the recovery-key
// reset has no live case here: tracker), and the helper catches only database errors
$lines = [
	'system/pages/account/change-password.php' => "tibiaot_log_action(\$account_logged, 'Account password changed.')",
	'system/pages/account/lost/email/set-new-password.php' => "tibiaot_log_action(\$account, 'Password reset with the link from the e-mail.')",
	'system/pages/account/lost/recovery-key/step-3.php' => "tibiaot_log_action(\$account, 'Password and e-mail address changed with the recovery key.')",
	'plugins/lunaris-site/pages/game-logins.php' => 'tibiaot_log_action($account_logged, \LunarisSite\GameLogins::doneText($lunarisEnded))',
	'system/pages/account/register.php' => "tibiaot_log_action(\$account_logged, 'Generated recovery key.')",
];
foreach ($lines as $file => $call) {
	$src = (string)file_get_contents("$root/website/$file");
	check(str_contains($src, $call) && !str_contains($src, '->logAction('), "$file writes its history line with tibiaot_log_action (A-15)");
}
check(preg_match('/function tibiaot_log_action\(OTS_Account \$account, string \$action\): void\s*\{\s*global \$db;\s*try \{\s*\$account->logAction\(\$action\);\s*\} catch \(\\\\PDOException \$e\) \{\s*if \(\$db instanceof \\\\PDO && \$db->inTransaction\(\)\) \{\s*throw \$e;/', $helper) === 1,
	'tibiaot_log_action catches only the insert\'s database error (PDOException), and never inside a transaction');
// (A-15's trigger: never left behind)
check((int)$live->query("SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE() AND TRIGGER_NAME = 'p5_game_logins_audit_fails'")->fetchColumn() === 0,
	'the test\'s trigger is gone');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
