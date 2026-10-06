<?php
// Astra review 03, round 2 (deploy/reviews/astra/03-website-accounts-verdicts-r2.md): one section per finding. Needs the
// website (http://127.0.0.1:8080, PHP's built-in server with setup/php-router.php) and its database, like p5_astra03.php.
// It logs in with Bot Tester 6's account (@bot6; no other website test runs with it at the same time) and plays two
// requests against a second database connection that holds a row lock for a moment, so a page is caught between reading
// a row and writing it back (the order Astra describes, made certain). Every row and file the test changes is put back,
// even when a check fails. Let it finish: a run stopped from outside can't clean up (the next run starts by putting
// Bot Tester 6's account back as the seed file makes it and removing a left test guild).
//   tools\php\php.exe deploy\tests\p5_astra03_r2.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

// Helper mode, run by the test itself in a separate PHP process that loads MyAAC:
//   --helper store-code <account id> <e-mail> <code>
if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	define('SERVER_URL', 'http://localhost:8080');
	define('BASE_URL', SERVER_URL . '/');
	define('ADMIN_URL', BASE_URL . 'admin/');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	switch ($argv[2] ?? '') {
		case 'store-code':
			echo tibiaot_store_reset_code((int)($argv[3] ?? 0), (string)($argv[4] ?? ''), (string)($argv[5] ?? '')) ? 'stored' : 'refused';
			break;
		case 'player-save': // <player id> <bank> <sword>: what the admin's player editor does, with the game saving meanwhile
			$p = new OTS_Player();
			$p->load((int)$argv[3]);
			$db->exec('UPDATE `players` SET `level` = `level` + 1 WHERE `id` = ' . (int)$argv[3]); // the game, after the load
			$p->setBalance((int)$argv[4]);
			$p->setSkill(POT::SKILL_SWORD, (int)$argv[5]);
			$p->save();
			echo 'saved';
			break;
	}
	exit;
}

// --cache-race <folder> writer|reader <seconds>: MyAAC's File cache alone (never the site's cache folder). The writer
// stores a 2 MB value again and again (all "A", then all "B"); the reader fetches it and counts values that are neither.
if (($argv[1] ?? '') === '--cache-race') {
	if (!function_exists('ensureFolderExists')) {
		function ensureFolderExists($dir): void { if (!is_dir($dir)) { mkdir($dir, 0777, true); } }
		function ensureIndexExists($dir): void { $f = rtrim($dir, '/') . '/index.html'; if (!file_exists($f)) { touch($f); } }
	}
	require $root . '/website/system/src/Cache/File.php';
	$cache = new \MyAAC\Cache\File('race_', rtrim((string)$argv[2], '/\\') . '/');
	$size = 2 * 1024 * 1024;
	$end = microtime(true) + (float)($argv[4] ?? 3);
	$r = ['writes' => 0, 'reads' => 0, 'misses' => 0, 'cut' => 0];
	while (microtime(true) < $end) {
		if ($argv[3] === 'writer') {
			$cache->set('race', str_repeat($r['writes'] % 2 ? 'B' : 'A', $size), 60);
			$r['writes']++;
		} else {
			$value = '';
			if (!$cache->fetch('race', $value)) {
				$r['misses']++;
				continue;
			}
			$r['reads']++;
			if (strlen($value) !== $size || ($value[0] !== 'A' && $value[0] !== 'B') || $value[$size - 1] !== $value[0]) {
				$r['cut']++;
			}
		}
	}
	echo json_encode($r);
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

final class Browser
{
	private string $jar;
	public string $location = '';
	public int $status = 0;
	private $multi = null;
	private $pending = null;

	public function __construct()
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-astra03r2-' . getmypid() . '-' . bin2hex(random_bytes(3)) . '.txt';
		@unlink($this->jar);
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}

	private function handle(string $method, string $path, array $form, array $headers)
	{
		$this->location = '';
		$ch = curl_init(SITE . $path);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar,
			CURLOPT_FOLLOWLOCATION => false, CURLOPT_TIMEOUT => 90, CURLOPT_HTTPHEADER => $headers,
			CURLOPT_HEADERFUNCTION => function ($ch, string $header): int {
				if (stripos($header, 'Location:') === 0) {
					$this->location = trim(substr($header, 9));
				}
				return strlen($header);
			}]);
		if ($method === 'POST') {
			curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
		}
		return $ch;
	}

	/** One request (redirects are not followed: the site's own links name localhost, not 127.0.0.1). */
	public function request(string $method, string $path, array $form = [], array $headers = []): string
	{
		$ch = $this->handle($method, $path, $form, $headers);
		$body = (string)curl_exec($ch);
		$this->status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return $body;
	}

	/** Starts a request without waiting for its answer; pump() moves it on, finish() returns the page. */
	public function begin(string $method, string $path, array $form = []): void
	{
		$this->multi = curl_multi_init();
		$this->pending = $this->handle($method, $path, $form, []);
		curl_multi_add_handle($this->multi, $this->pending);
		$this->pump();
	}

	/** True while the started request runs. */
	public function pump(): bool
	{
		if ($this->multi === null) {
			return false;
		}
		curl_multi_exec($this->multi, $running);
		if ($running > 0) {
			curl_multi_select($this->multi, 0.05);
		}
		return $running > 0;
	}

	public function finish(float $timeout = 90.0): string
	{
		$end = microtime(true) + $timeout;
		while ($this->pump() && microtime(true) < $end) {
		}
		$body = (string)curl_multi_getcontent($this->pending);
		$this->status = (int)curl_getinfo($this->pending, CURLINFO_RESPONSE_CODE);
		curl_multi_remove_handle($this->multi, $this->pending);
		curl_close($this->pending);
		curl_multi_close($this->multi);
		$this->multi = $this->pending = null;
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
$connect = static fn(): PDO => new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306) . ';dbname=' . $site['database_name'] . ';charset=utf8mb4',
	(string)$site['database_user'], (string)$site['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$live = $connect();
$hold = $connect(); // the second connection: the other session (or the game server) that changes a row meanwhile
unset($site);
preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$botPassword = $m[1] ?? '';
$idOf = static function (string $email) use ($live): int {
	$st = $live->prepare('SELECT `id` FROM `accounts` WHERE `email` = ?');
	$st->execute([$email]);
	return (int)$st->fetchColumn();
};
$bot = $idOf('@bot6');
$character = (string)$live->query("SELECT `name` FROM `players` WHERE `account_id` = $bot ORDER BY `id` LIMIT 1")->fetchColumn();
$charId = (int)$live->query("SELECT `id` FROM `players` WHERE `account_id` = $bot ORDER BY `id` LIMIT 1")->fetchColumn();
$leaderId = (int)$live->query('SELECT `id` FROM `players` WHERE `account_id` = ' . $idOf('@bot7') . ' ORDER BY `id` LIMIT 1')->fetchColumn();
if (!check($botPassword !== '' && $bot > 0 && $charId > 0 && $leaderId > 0, "Bot Tester 6's account (@bot6, $character) and a character of @bot7 exist")) {
	echo "$passed passed, $failed failed\n";
	exit(1);
}
// what the test may change on the account and the character, put back at the end
$columns = ['web_flags', 'password', 'email', 'email_new', 'email_new_time', 'email_code', 'email_code_time', 'email_next', 'key'];
foreach ($columns as $i => $c) {
	if (!$live->query('SHOW COLUMNS FROM `accounts` LIKE ' . $live->quote($c))->fetch()) {
		unset($columns[$i]);
	}
}
$snapshot = $live->query('SELECT `' . implode('`, `', $columns) . "` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
$seeded = ['web_flags' => 0, 'password' => sha1($botPassword), 'email' => '@bot6', 'email_new' => '', 'email_new_time' => 0, 'email_code' => '', 'email_code_time' => 0];
if (array_intersect_key($snapshot, $seeded) != $seeded) {
	echo "NOTE: Bot Tester 6's account was not as the seed file makes it (an interrupted run?): put back first\n";
	$snapshot = $seeded + $snapshot;
	$live->prepare('UPDATE `accounts` SET `' . implode('` = ?, `', array_keys($snapshot)) . "` = ? WHERE `id` = ?")->execute(array_merge(array_values($snapshot), [$bot]));
}
foreach ($live->query("SELECT `id` FROM `guilds` WHERE `name` LIKE 'Astra Probe %'")->fetchAll(PDO::FETCH_COLUMN) as $leftover) {
	foreach (['guild_invites', 'guild_membership', 'guild_ranks'] as $table) {
		$live->exec("DELETE FROM `$table` WHERE `guild_id` = " . (int)$leftover);
	}
	$live->exec('DELETE FROM `guilds` WHERE `id` = ' . (int)$leftover);
	echo "NOTE: removed a test guild an interrupted run left ($leftover)\n";
}
foreach ($live->query("SELECT `id` FROM `players` WHERE `account_id` = $bot AND `name` LIKE 'Astra Probe %'")->fetchAll(PDO::FETCH_COLUMN) as $leftover) {
	$live->exec('DELETE FROM `players` WHERE `id` = ' . (int)$leftover);
	echo "NOTE: removed a test character an interrupted run left ($leftover)\n";
}
$actionsBefore = (int)$live->query('SELECT COALESCE(MAX(`id`), 0) FROM `myaac_account_actions`')->fetchColumn();
$planted = []; // files the test made
register_shutdown_function(static function () use ($live, $hold, $bot, $snapshot, $actionsBefore, &$planted): void {
	if ($hold->inTransaction()) {
		$hold->rollBack();
	}
	$live->prepare('UPDATE `accounts` SET `' . implode('` = ?, `', array_keys($snapshot)) . "` = ? WHERE `id` = ?")->execute(array_merge(array_values($snapshot), [$bot]));
	$live->exec("DELETE FROM `myaac_account_actions` WHERE `account_id` = $bot AND `id` > $actionsBefore");
	foreach ($planted as $file) {
		@unlink($file);
	}
	echo "Bot Tester 6's account put back; test files removed.\n";
});

// compiled templates only (auto_reload is off); the data cache stays
foreach (glob("$root/website/system/cache/twig/*", GLOB_ONLYDIR) ?: [] as $dir) {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	}
	@rmdir($dir);
}

/**
 * Waits until the website's request is held by the other connection's row lock (it shows in the process list with a
 * statement starting with one of $statements), or has finished. True when it was held.
 */
$heldAt = static function (Browser $page, array $statements, float $timeout = 20.0) use ($live): bool {
	$end = microtime(true) + $timeout;
	while (microtime(true) < $end) {
		if (!$page->pump()) {
			return false;
		}
		foreach ($live->query("SELECT `INFO` FROM `information_schema`.`PROCESSLIST` WHERE `COMMAND` = 'Query' AND `INFO` IS NOT NULL AND `ID` <> CONNECTION_ID()")->fetchAll(PDO::FETCH_COLUMN) as $info) {
			foreach ($statements as $start) {
				if (stripos(ltrim((string)$info), $start) === 0) { // (Eloquent writes lower case)
					return true;
				}
			}
		}
		usleep(30000);
	}
	return false;
};

$player = new Browser();
check($player->logIn('@bot6', $botPassword), 'Bot Tester 6 logs in on the website');
$random = static fn(): string => ucfirst(substr(str_shuffle('abcdefghijklmnopqrstuvwxyz'), 0, 7));

// ---- A-07: a page writes back only what it changed, never a whole row it read before ----
// (1) The character's row: accepting a guild invite saved the whole players row as the request read it, bank balance
// included. The game writes that row when the player logs out; a logout during the request (the gold withdrawn, the
// bank 0) was undone by the website's older copy: the gold twice. Here the "game" sets the bank to 0 while the page
// runs; the page must leave it at 0. The character: a copy of Bot Tester 6 with a name the guild pages take (letters
// and spaces only), on the same account, never online, removed at the end.
$probeName = 'Astra Probe ' . $random();
$copy = (string)$live->query("SELECT GROUP_CONCAT(CONCAT('`', `COLUMN_NAME`, '`') ORDER BY `ORDINAL_POSITION`) FROM `information_schema`.`COLUMNS`
	WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'players' AND `COLUMN_NAME` NOT IN ('id', 'name')")->fetchColumn();
$live->prepare("INSERT INTO `players` (`name`, $copy) SELECT ?, $copy FROM `players` WHERE `id` = ?")->execute([$probeName, $charId]);
$probeId = (int)$live->lastInsertId();
$guildName = 'Astra Probe ' . $random();
$live->prepare('INSERT INTO `guilds` (`name`, `ownerid`, `creationdata`) VALUES (?, ?, ?)')->execute([$guildName, $leaderId, time()]);
$guildId = (int)$live->lastInsertId();
register_shutdown_function(static function () use ($live, $guildId, $probeId): void {
	foreach (['guild_invites', 'guild_membership', 'guild_ranks'] as $table) {
		$live->exec("DELETE FROM `$table` WHERE `guild_id` = $guildId");
	}
	$live->exec("DELETE FROM `guilds` WHERE `id` = $guildId");
	$live->exec("DELETE FROM `players` WHERE `id` = $probeId");
	echo "The test guild and the test character removed.\n";
});
$live->prepare('INSERT INTO `guild_invites` (`player_id`, `guild_id`, `date`) VALUES (?, ?, ?)')->execute([$probeId, $guildId, time()]);
$live->exec("UPDATE `players` SET `balance` = 1000000 WHERE `id` = $probeId"); // the bank as the game last saved it
$token = $player->token('/account/manage');
$hold->beginTransaction();
$hold->exec("UPDATE `players` SET `balance` = 0 WHERE `id` = $probeId"); // the game's logout save: the gold now in the backpack
$player->begin('POST', '/guilds?' . http_build_query(['action' => 'accept_invite', 'guild' => $guildName]), ['todo' => 'save', 'name' => $probeName, 'csrf_token' => $token]);
$held = $heldAt($player, ['INSERT INTO `guild_membership`']); // the page's own statement (the game updates players too)
$hold->commit();
$page = $player->finish();
$bank = (int)$live->query("SELECT `balance` FROM `players` WHERE `id` = $probeId")->fetchColumn();
$joined = (int)$live->query("SELECT `guild_id` FROM `guild_membership` WHERE `player_id` = $probeId")->fetchColumn();
check($joined === $guildId && str_contains($page, 'has been added to guild'), "A-07: $probeName accepts the invite on the website (" . ($held ? 'the page waited for the game\'s save' : 'the page did not wait') . ')');
check($bank === 0, "A-07: the game's save during the request stays: bank 0 (" . ($bank === 0 ? 'kept' : 'the website wrote ' . number_format($bank) . ' back') . ')');
// what the website does change is still written: a column and a skill, and nothing the game wrote after the load
$before = $live->query("SELECT `level`, `experience`, `skill_club` FROM `players` WHERE `id` = $probeId")->fetch(PDO::FETCH_ASSOC);
$out = trim(helper("player-save $probeId 4321 77"));
$after = $live->query("SELECT `balance`, `skill_sword`, `level`, `experience`, `skill_club` FROM `players` WHERE `id` = $probeId")->fetch(PDO::FETCH_ASSOC);
check($out === 'saved' && (int)$after['balance'] === 4321 && (int)$after['skill_sword'] === 77 && (int)$after['level'] === (int)$before['level'] + 1
	&& $after['experience'] === $before['experience'] && $after['skill_club'] === $before['skill_club'],
	"A-07: a change the website makes (the bank, a skill: the admin's player editor) is still written, and the game's change after the load stays ($out)");

// (2) The account's row: confirming a new e-mail address saved the whole accounts row as the request read it, so a new
// password set meanwhile in another session (or a reset) was undone. Here the password changes while the page runs.
$newEmail = 'astra03r2-' . bin2hex(random_bytes(3)) . '@example.com';
$live->prepare('UPDATE `accounts` SET `email_new` = ?, `email_new_time` = ? WHERE `id` = ?')->execute([$newEmail, time() - 60, $bot]);
$token = $player->token('/account/manage');
$p1 = sha1('Astra03r2-' . bin2hex(random_bytes(6)));
$hold->beginTransaction();
$hold->prepare('UPDATE `accounts` SET `password` = ? WHERE `id` = ?')->execute([$p1, $bot]); // another session's new password
$player->begin('POST', '/account/email', ['changeemailsave' => 1, 'csrf_token' => $token]);
$held = $heldAt($player, ['UPDATE `accounts` SET `email` =', 'UPDATE `accounts` SET `email_new`']); // the page's own statements
$hold->commit();
$page = $player->finish();
$row = $live->query("SELECT `email`, `password` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
check($row['email'] === $newEmail && str_contains($page, 'E-mail Address Changed'), 'A-07: the e-mail change is confirmed (' . ($held ? 'the page waited for the other session' : 'the page did not wait') . ')');
check($row['password'] === $p1, 'A-07: the password set meanwhile stays (' . ($row['password'] === $snapshot['password'] ? 'the old password was written back' : 'changed') . ')');
// the seed state again for the next sections (a new session: the old one held the old password)
$live->prepare('UPDATE `accounts` SET `email` = ?, `password` = ?, `email_new` = \'\', `email_new_time` = 0 WHERE `id` = ?')->execute(['@bot6', $snapshot['password'], $bot]);

// ---- A-08: the recovery key never goes into an address: the Back buttons carry it in their form ----
/** The page's forms: [action, [hidden name => value]]. */
$forms = static function (string $page): array {
	preg_match_all('~<form\b[^>]*\baction="([^"]*)"[^>]*>(.*?)</form>~s', $page, $f, PREG_SET_ORDER);
	$out = [];
	foreach ($f as $one) {
		preg_match_all('~<input type="hidden" name="([^"]+)" value="([^"]*)"~i', $one[2], $h, PREG_SET_ORDER);
		$out[] = [html_entity_decode($one[1]), array_column(array_map(static fn($x) => [$x[1], html_entity_decode($x[2])], $h), 1, 0)];
	}
	return $out;
};
$key = strtoupper(bin2hex(random_bytes(10)));
$live->prepare('UPDATE `accounts` SET `key` = ? WHERE `id` = ?')->execute([$key, $bot]);
$guest = new Browser();
$token = $guest->token('/account/manage');
$keyInAddress = static fn(array $form): bool => str_contains($form[0], $key) || (bool)preg_match('/[?&]key=/i', $form[0]);
$page = $guest->request('POST', '/account/lost/recovery-key/step-2', ['nick' => $character, 'key' => $key, 'csrf_token' => $token]);
$step2 = $forms($page);
check(str_contains($page, 'name="password_repeat"') && $step2 && !array_filter($step2, $keyInAddress), 'A-08: the right key opens the new-password form, and no form on the page puts the key in an address');
$back = array_values(array_filter($step2, static fn(array $f): bool => str_contains($f[0], 'account/lost/step-1')));
check(count($back) === 1 && ($back[0][1]['key'] ?? '') === $key, "A-08: step 2's Back button returns to step 1 with the key in its form");
if ($back) {
	$path = '/' . ltrim((string)preg_replace('~^https?://[^/]+~', '', $back[0][0]), '/');
	$page = $guest->request('POST', $path, $back[0][1]);
	check(str_contains($page, 'value="' . $key . '"') && !array_filter($forms($page), $keyInAddress), '... where the key is filled in again (and still in no address)');
}
$page = $guest->request('POST', '/account/lost/recovery-key/step-3', ['nick' => $character, 'key' => $key, 'password' => 'Astra03pass1', 'password_repeat' => 'Astra03pass2', 'email' => 'astra03r2@example.com', 'csrf_token' => $token]);
$step3 = $forms($page);
$back = array_values(array_filter($step3, static fn(array $f): bool => str_contains($f[0], 'recovery-key/step-2')));
check(str_contains(html_entity_decode($page, ENT_QUOTES), "The two passwords don't match.") && count($back) === 1 && !$keyInAddress($back[0]) && ($back[0][1]['key'] ?? '') === $key,
	"A-08: step 3's Back button (passwords that don't match) has the key in its form, not in its address");
if ($back) {
	$path = '/' . ltrim((string)preg_replace('~^https?://[^/]+~', '', $back[0][0]), '/');
	$page = $guest->request('POST', $path, $back[0][1]);
	check(str_contains($page, 'name="password_repeat"'), '... and takes the player back to the new-password form');
}
$page = $guest->request('GET', '/account/lost/recovery-key/step-2?' . http_build_query(['nick' => $character, 'key' => $key]));
check(!str_contains($page, 'name="password_repeat"') && str_contains($page, 'That recovery key is not right.'), 'A-08: a key in the address is not taken (so no link with a key works)');
$live->prepare('UPDATE `accounts` SET `key` = ? WHERE `id` = ?')->execute([$snapshot['key'] ?? '', $bot]);

// ---- A-04 (correction): the reset code is stored before the e-mail goes out, only while the address is the one mailed ----
$codeOf = static fn(): array => $live->query("SELECT `email_code`, `email_code_time`, `email_next` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
$code = bin2hex(random_bytes(15));
$out = trim(helper("store-code $bot " . escapeshellarg('@bot6') . " $code"));
$row = $codeOf();
check($out === 'stored' && $row['email_code'] === $code && abs((int)$row['email_code_time'] - time()) <= 5, "A-04: a code is stored with its send time while the address is the one it goes to ($out)");
$live->prepare('UPDATE `accounts` SET `email` = ? WHERE `id` = ?')->execute(['astra03r2-moved@example.com', $bot]); // a new address confirmed meanwhile
$late = bin2hex(random_bytes(15));
$out = trim(helper("store-code $bot " . escapeshellarg('@bot6') . " $late"));
check($out === 'refused' && $codeOf()['email_code'] !== $late, "A-04: once the address has changed, no code is stored for the old one ($out)");
$live->prepare('UPDATE `accounts` SET `email` = ?, `email_code` = \'\', `email_code_time` = 0, `email_next` = 0 WHERE `id` = ?')->execute(['@bot6', $bot]);
$src = (string)file_get_contents("$root/website/system/pages/account/lost/email/send-code.php");
$storeAt = strpos($src, 'tibiaot_store_reset_code(');
$mailAt = strpos($src, '_mail($email');
check($storeAt !== false && $mailAt !== false && $storeAt < $mailAt && !str_contains($src, "setCustomField('email_code'"), 'A-04: send-code.php stores the code before the e-mail goes out (and nowhere after it)');
// the page itself, on the path this test site can take (mail is off): the stored code ends again
$guest = new Browser();
$page = $guest->request('POST', '/account/lost/email/send-code', ['nick' => $character, 'email' => '@bot6', 'csrf_token' => $guest->token('/account/manage')]);
$row = $codeOf();
check(str_contains($page, 'We could not send the e-mail right now.') && $row['email_code'] === '' && (int)$row['email_next'] > time() && (int)$row['email_next'] <= time() + 61,
	'A-04: when the e-mail can\'t go out (mail is off here), the code it carried ends and the next try waits a minute');
$live->prepare('UPDATE `accounts` SET `email_next` = 0 WHERE `id` = ?')->execute([$bot]);

// ---- A-09: the server-data reload runs only from its page's button (a POST with the page's token) ----
// (as a Super Admin; the reload itself takes minutes and is never run here: each request below is refused before it)
$live->prepare('UPDATE `accounts` SET `web_flags` = 3 WHERE `id` = ?')->execute([$bot]);
$body = $player->request('GET', '/admin/tools/reload_data.php');
check($player->status === 405 && trim($body) === 'Use the Reload button in Admin > Server Data.', "A-09: a link (GET) to the reload is refused, even for a Super Admin ({$player->status})");
$body = $player->request('POST', '/admin/tools/reload_data.php');
check(str_contains($body, 'token is invalid'), 'A-09: a POST without the token is refused');
$body = $player->request('POST', '/admin/tools/reload_data.php', [], ['X-CSRF-Token: 0123456789abcdef']);
check(str_contains($body, 'token is invalid'), '... and one with a wrong token');
$page = $player->request('GET', '/admin/?p=data');
$js = (string)file_get_contents("$root/website/tools/installer.js");
check((bool)preg_match("~performInstall\('[^']*tools/reload_data\.php', '[0-9a-f]{32,}'\)~", $page) && str_contains($js, "type: token ? 'post' : 'get'") && str_contains($js, "headers: token ? {'X-CSRF-Token': token} : {}"),
	'A-09: the Server Data page\'s button sends a POST with the page\'s token (the installer keeps its GET)');
$live->prepare('UPDATE `accounts` SET `web_flags` = ? WHERE `id` = ?')->execute([(int)$snapshot['web_flags'], $bot]);

// ---- B-10: a reader of the File cache never gets half a value (the VPS's PHP has no APCu: "auto" is the File cache) ----
$raceDir = sys_get_temp_dir() . '/lunaris-astra03r2-cache-' . getmypid();
@mkdir($raceDir);
$runRace = static function (float $seconds) use ($raceDir): array {
	$pipes = [];
	$procs = [];
	foreach (['writer', 'reader'] as $role) {
		$procs[$role] = proc_open('"' . PHP_BINARY . '" "' . __FILE__ . '" --cache-race "' . $raceDir . '" ' . $role . ' ' . $seconds, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $p);
		$pipes[$role] = $p;
	}
	$out = [];
	foreach ($procs as $role => $proc) {
		$out[$role] = json_decode((string)stream_get_contents($pipes[$role][1]), true) ?: ['error' => trim((string)stream_get_contents($pipes[$role][2]))];
		fclose($pipes[$role][1]);
		fclose($pipes[$role][2]);
		proc_close($proc);
	}
	return $out;
};
$race = $runRace(4.0);
$w = $race['writer'];
$r = $race['reader'];
check(($w['writes'] ?? 0) > 20 && ($r['reads'] ?? 0) > 20 && ($r['cut'] ?? -1) === 0,
	'B-10: while a 2 MB entry is written over and over, every read is the whole value (' . ($w['writes'] ?? '?') . ' writes, ' . ($r['reads'] ?? '?') . ' reads, ' . ($r['cut'] ?? '?') . ' cut off' . (isset($r['error']) ? ': ' . $r['error'] : '') . ')');
$left = array_values(array_filter(scandir($raceDir) ?: [], static fn(string $f): bool => !in_array($f, ['.', '..', 'index.html'], true)));
$entry = $raceDir . '/race_' . sha1('race');
check(count($left) === 1 && is_file($entry) && filemtime($entry) > time() + 30, 'B-10: one entry stays, with its expiry (no temporary files left: ' . implode(', ', $left) . ')');
array_map('unlink', glob($raceDir . '/*') ?: []);
@rmdir($raceDir);

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
