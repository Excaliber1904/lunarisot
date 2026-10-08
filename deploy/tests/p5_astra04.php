<?php
// Astra review 04 (the game login), round 1: the fixes, against a running login server and the real database.
//   A-01  a token used twice by a thief (T0 -> T1 -> T2), then the owner's T0: the device ends (the thief's T2 too) and
//         so do the account's game sessions, with the copied-token words
//   X-02  the e-mail with an accent and the right password is refused (the database would match it to the real one)
//   A-07  a web page's request (POST, text/plain, Sec-Fetch-Site) is refused before anything counts; the Lunaris
//         Client's own request (its HTTP library adds an Origin of the server's own address) is answered
//   A-02  a token login held at its session insert while Log Out Everywhere ends its device keeps no session: since
//         round 2 (A-11) the logout waits for the login's one commit, then ends both (needs X-03's index on
//         account_sessions.account_id, which the login server makes at its start)
//   X-03  with that index, an open DELETE of one account's sessions holds up no session insert outside that account's
//         part of the index (only the gaps right beside it stay locked; the probe uses account 0); a scratch copy of the
//         table shows it without the index too (every insert held), and the index statement's 2-second limit
// A throwaway account (made here, deleted at the end with its tokens and sessions) holds every case; no game login, no
// bot. The login server's log from the test's start is part of the test: no error line, no e-mail, password or token.
// Prints PASS/FAIL; exit 1 on a failure.
//   tools\php\php.exe deploy\tests\p5_astra04.php            (the login server on 8088, its log in login-server\logs)
//   another one (a test copy): set TIBIAOT_LOGIN_URL=http://127.0.0.1:8288/login and TIBIAOT_LOGIN_LOG=<its log> first
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$url = (string)getenv('TIBIAOT_LOGIN_URL') ?: 'http://127.0.0.1:8088/login';
$logFile = (string)getenv('TIBIAOT_LOGIN_LOG') ?: "$root/login-server/logs/login-server.txt";
clearstatcache();
$logFrom = is_file($logFile) ? (int)filesize($logFile) : 0;
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
function newConnection(): PDO
{
	$lua = (string)file_get_contents(dirname(__DIR__, 2) . '/server/config.lua');
	preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
	return new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
}
function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		$pdo = newConnection();
	}
	return $pdo;
}
/** POSTs to the login server: [HTTP status, decoded answer]. A busy answer (code 30) is waited out. */
function post($body, array $headers = ['Content-Type: application/json']): array
{
	global $url;
	$text = is_string($body) ? $body : json_encode($body);
	for ($try = 0; $try < 20; $try++) {
		$ctx = stream_context_create(['http' => ['method' => 'POST', 'timeout' => 15, 'ignore_errors' => true,
			'header' => implode("\r\n", $headers) . "\r\n", 'content' => $text]]);
		$reply = @file_get_contents($url, false, $ctx);
		$status = isset($http_response_header[0]) && preg_match('/\s(\d{3})\s/', $http_response_header[0], $m) ? (int)$m[1] : 0;
		$json = json_decode((string)$reply, true);
		if (is_array($json) && ($json['errorCode'] ?? null) === 30) {
			usleep(600000);
			continue;
		}
		return [$status, is_array($json) ? $json : []];
	}
	return [0, []];
}
function sessions(int $accountId): int
{
	return (int)db()->query("SELECT COUNT(*) n FROM account_sessions WHERE account_id = $accountId")->fetch()['n'];
}
/** Whether $table has an index that starts with account_id (what the login server looks for). */
function accountIndex(string $table): bool
{
	return (int)db()->query("SELECT COUNT(*) n FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '$table' AND COLUMN_NAME = 'account_id' AND SEQ_IN_INDEX = 1")->fetch()['n'] > 0;
}
/**
 * X-03's probe: a second connection deletes one account's rows of $table and keeps its transaction open (as the copy
 * check does until it commits); a third inserts a row of account 0, waiting at most 1 second for a lock. Returns
 * [inserted, seconds, MariaDB's error code].
 */
function probe(string $table, int $deleteAccount, string $insertId): array
{
	$holder = newConnection();
	$other = newConnection();
	$other->exec('SET SESSION innodb_lock_wait_timeout = 1');
	$holder->beginTransaction();
	try {
		$holder->exec("DELETE FROM `$table` WHERE account_id = $deleteAccount");
		$start = microtime(true);
		try {
			$other->exec("INSERT INTO `$table` (id, account_id, expires) VALUES ('$insertId', 0, " . (time() + 60) . ')');
			return [true, microtime(true) - $start, 0];
		} catch (PDOException $e) {
			return [false, microtime(true) - $start, (int)($e->errorInfo[1] ?? 0)];
		}
	} finally {
		$holder->rollBack();
	}
}
$copied = 'For your safety, your saved login on this computer was ended. Please log in with your password. If you think someone else used your account, change your password on the website.';

// the throwaway account
$tag = bin2hex(random_bytes(4));
$email = "astrafour-$tag@lunarisot.invalid";
$password = 'T' . bin2hex(random_bytes(10));
db()->prepare('INSERT INTO accounts (name, password, email, creation) VALUES (?, ?, ?, UNIX_TIMESTAMP())')->execute(["astrafour$tag", sha1($password), $email]);
$accountId = (int)db()->lastInsertId();
// X-03's scratch table, and its two rows of account 0 in the real table (the second keeps the first, the probe's, away
// from the throwaway account's range): all removed at the end
$scratch = "lunaris_x03_$tag";
$liveRows = ['0000' . bin2hex(random_bytes(30)), 'ffff' . bin2hex(random_bytes(30))];
try {
	// A-01: two rotations, then the first token
	[, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$t0 = (string)($j['remembertoken'] ?? '');
	[, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t0, 'remember' => true]);
	$t1 = (string)($j['remembertoken'] ?? '');
	[, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t1, 'remember' => true]);
	$t2 = (string)($j['remembertoken'] ?? '');
	check(preg_match('/^[0-9a-f]{64}$/', $t0) === 1 && $t1 !== '' && $t2 !== '' && $t2 !== $t1, 'A-01 setup: a device token, used twice (T0 -> T1 -> T2)');
	check(sessions($accountId) >= 2, 'A-01 setup: the account has game sessions (' . sessions($accountId) . ')');
	[, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t0, 'remember' => true]);
	check(($j['errorCode'] ?? 0) === 32 && ($j['errorMessage'] ?? '') === $copied, 'A-01: the first token after two replacements is a copy: "' . ($j['errorMessage'] ?? '') . '"');
	[, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t2, 'remember' => true]);
	check(($j['errorCode'] ?? 0) === 32 && !isset($j['session']), "A-01: ... and the thief's newest token ends with its device");
	check(sessions($accountId) === 0, "A-01: ... and every game session of the account ends (" . sessions($accountId) . ' left)');

	// X-02: the account's e-mail with one accent (the database matches it to the real one, the limits did not)
	$accented = 'á' . substr($email, 1);
	[, $j] = post(['type' => 'login', 'email' => $accented, 'password' => $password]);
	check(!isset($j['session']) && ($j['errorCode'] ?? 0) === 3, 'X-02: the e-mail with an accent and the right password is refused as a wrong e-mail or password (code ' . ($j['errorCode'] ?? '-') . ')');
	[, $j] = post(['type' => 'login', 'email' => " $email ", 'password' => $password]);
	check(isset($j['session']), 'X-02: the plain e-mail with spaces around it logs in');

	// A-07: what a hostile page's fetch sends (POST, text/plain, another site's Origin): refused before anything counts
	[, $j] = post(['type' => 'login', 'email' => $email, 'password' => 'a-guess'],
		['Content-Type: text/plain;charset=UTF-8', 'Origin: https://evil.example', 'Sec-Fetch-Site: cross-site', 'Sec-Fetch-Mode: no-cors']);
	check(($j['errorCode'] ?? 0) === 33, "A-07: a web page's request is refused before the password check (code " . ($j['errorCode'] ?? '-') . ', 3 = it reached the check)');
	// ... and the Lunaris Client's own request, with the headers its HTTP library writes (IXHttpClient.cpp adds Accept,
	// User-Agent and an Origin of the request's own address): the first A-07 build refused it, and every client login
	// with it (rolled back 2026-10-07)
	$origin = (string)preg_replace('~^(https?://[^/]+).*$~', '$1', $url);
	$origin .= preg_match('~:\d+$~', $origin) ? '' : (str_starts_with($origin, 'https') ? ':443' : ':80');
	[, $j] = post(['type' => 'cacheinfo'], ['Content-Type: application/json', 'Accept: */*', 'Connection: close', 'User-Agent: Mozilla/5.0', "Origin: $origin"]);
	check(!isset($j['errorCode']) && isset($j['playersonline']), "A-07: the Lunaris Client's request (Origin $origin) is answered (" . (isset($j['errorCode']) ? 'code ' . $j['errorCode'] : 'players online ' . ($j['playersonline'] ?? '-')) . ')');
	// ... and an older browser's (no Sec-Fetch-Site, only the page's Origin) is refused too
	[, $j] = post(['type' => 'login', 'email' => $email, 'password' => 'a-guess'], ['Content-Type: text/plain;charset=UTF-8', 'Origin: https://evil.example']);
	check(($j['errorCode'] ?? 0) === 33, "A-07: an older browser's request (another site's Origin, no Sec-Fetch-Site) is refused too (code " . ($j['errorCode'] ?? '-') . ')');

	// A-02: a token login in flight while Log Out Everywhere ends its device keeps no game session. Since round 2's A-11
	// the login stores its session in its token's transaction, which holds the device's row: Log Out Everywhere
	// (GameLogins::endAll: the devices, then the sessions) waits for that commit, then ends the device and the new
	// session. A second connection holds the login at its session insert (a lock on the account's range of
	// account_sessions: it needs X-03's index, without which it would hold every account's inserts); a third, async,
	// starts Log Out Everywhere meanwhile; then the second lets go.
	[, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$ta = (string)($j['remembertoken'] ?? '');
	$hasIndex = (int)db()->query("SELECT COUNT(*) n FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'account_sessions' AND INDEX_NAME = 'account_sessions_account'")->fetch()['n'] > 0;
	check($ta !== '' && $hasIndex, 'A-02 setup: a device token, and account_sessions has its index by account (X-03)');
	if ($ta !== '' && $hasIndex) {
		$holder = newConnection();
		$lua = (string)file_get_contents("$root/server/config.lua");
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
		$logout = new mysqli('127.0.0.1', 'canary', $m[1] ?? '', 'canary');
		$logoutSent = false;
		try {
			$holder->beginTransaction();
			$holder->query("SELECT id FROM account_sessions FORCE INDEX (account_sessions_account) WHERE account_id = $accountId FOR UPDATE")->fetchAll();
			$mh = curl_multi_init();
			$ch = curl_init($url);
			curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 20,
				CURLOPT_HTTPHEADER => ['Content-Type: application/json'],
				CURLOPT_POSTFIELDS => json_encode(['type' => 'login', 'email' => $email, 'token' => $ta, 'remember' => true])]);
			curl_multi_add_handle($mh, $ch);
			// until this login waits at its session insert (an insert takes milliseconds)
			$held = false;
			for ($i = 0; $i < 150 && !$held; $i++) {
				curl_multi_exec($mh, $running);
				$held = (int)db()->query("SELECT COUNT(*) n FROM information_schema.PROCESSLIST WHERE INFO LIKE '%INSERT INTO `account_sessions`%' AND TIME_MS > 300")->fetch()['n'] > 0;
				usleep(20000);
			}
			check($held, 'A-02: the token login waits at its session insert, held by a second connection');
			// Log Out Everywhere's first statement, as GameLogins::endAll sends it: it waits for the login's device row
			$logout->query("DELETE FROM `lunaris_login_tokens` WHERE `account_id` = $accountId", MYSQLI_ASYNC);
			$logoutSent = true;
			$waiting = false;
			for ($i = 0; $i < 50 && !$waiting; $i++) {
				curl_multi_exec($mh, $running);
				$waiting = (int)db()->query("SELECT COUNT(*) n FROM information_schema.PROCESSLIST WHERE INFO LIKE 'DELETE FROM `lunaris_login_tokens` WHERE `account_id` = $accountId' AND TIME_MS > 300")->fetch()['n'] > 0;
				usleep(20000);
			}
			check($waiting, "A-02: Log Out Everywhere's delete of the devices waits for the login's transaction (A-11: the new token and the session in one commit)");
			$holder->rollBack();
			// (the login commits, then the devices go; its answer comes after its commit)
			$reads = $errors = $rejects = [$logout];
			mysqli::poll($reads, $errors, $rejects, 15);
			$logout->reap_async_query();
			$logoutSent = false;
			do {
				curl_multi_exec($mh, $running);
				curl_multi_select($mh, 0.1);
			} while ($running > 0);
			$answer = json_decode((string)curl_multi_getcontent($ch), true) ?: [];
			curl_multi_remove_handle($mh, $ch);
			curl_multi_close($mh);
			$key = (string)($answer['session']['sessionkey'] ?? '');
			$made = $key !== '' && (int)db()->query("SELECT COUNT(*) n FROM account_sessions WHERE id = '" . hash('sha256', $key) . "'")->fetch()['n'] === 1;
			$devicesLeft = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
			check($made && $devicesLeft === 0, "A-02: the login made its session first (one commit with its new token), and the logout's delete, which waited for it, then ended the device ("
				. ($key !== '' ? 'a session' : 'code ' . ($answer['errorCode'] ?? '-')) . ", $devicesLeft devices left)");
			// Log Out Everywhere's second statement then ends that session
			$logout->query("DELETE FROM `account_sessions` WHERE `account_id` = $accountId");
			check(sessions($accountId) === 0, "A-02: ... and the logout's delete of the sessions ends it: none is left (" . sessions($accountId) . ')');
		} finally {
			// (never left holding a lock: the clean-up below would wait for it)
			if ($holder->inTransaction()) {
				$holder->rollBack();
			}
			if ($logoutSent) {
				$reads = $errors = $rejects = [$logout];
				mysqli::poll($reads, $errors, $rejects, 15);
				$logout->reap_async_query();
			}
			$logout->close();
		}
	}

	// X-03: a DELETE of one account's game sessions, held open (the copy check's transaction until it commits), holds up
	// no login of an account outside its part of the index (its next-key locks still cover the gaps right beside it, so
	// the probe inserts for account 0, kept apart by a row of its own). A scratch copy of the table shows both sides:
	// without the index (every database before this fix) another account's session insert waits for it; with the
	// index, made by the login server's own statement, it doesn't. That statement gives up after 2 seconds on a busy
	// table. Then the real table.
	db()->exec("CREATE TABLE `$scratch` LIKE account_sessions");
	foreach (db()->query("SELECT DISTINCT INDEX_NAME FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '$scratch' AND INDEX_NAME <> 'PRIMARY'")->fetchAll(PDO::FETCH_COLUMN) as $index) {
		db()->exec("DROP INDEX `$index` ON `$scratch`");
	}
	// 50 accounts with 4 sessions each (as many as the real table holds), and account 0's row that keeps the probe apart
	$values = ["('ffff" . bin2hex(random_bytes(30)) . "', 0, " . (time() + 60) . ')'];
	for ($n = 1; $n <= 200; $n++) {
		$values[] = "('" . bin2hex(random_bytes(32)) . "', " . (int)ceil($n / 4) . ', ' . (time() + 60) . ')';
	}
	db()->exec("INSERT INTO `$scratch` (id, account_id, expires) VALUES " . implode(', ', $values));
	db()->query("ANALYZE TABLE `$scratch`")->fetchAll();
	check(!accountIndex($scratch), 'X-03 setup: a scratch copy of account_sessions as Canary makes it (no index by account)');
	[$ok, $secs, $code] = probe($scratch, 5, '0000' . bin2hex(random_bytes(30)));
	check(!$ok && $code === 1205, 'X-03: without the index, an open DELETE of one account holds up another account\'s session insert (' . round($secs, 1) . " s, code $code)");
	// the login server's own statement (remember_tokens.go), for the scratch table
	$go = (string)preg_replace('/"\s*\+\s*"/', '', (string)file_get_contents("$root/deploy/login-server-overrides/src/database/remember_tokens.go"));
	$found = preg_match('/"(SET STATEMENT lock_wait_timeout = \d+ FOR CREATE INDEX IF NOT EXISTS `account_sessions_account` ON `account_sessions` [^"]+)"/', $go, $m) === 1;
	check($found, "X-03: the login server's statement for the index, read from its source");
	$statement = str_replace('ON `account_sessions`', "ON `$scratch`", $m[1] ?? 'SELECT 1');
	$reader = newConnection();
	$reader->beginTransaction();
	$reader->query("SELECT COUNT(*) FROM `$scratch`")->fetchAll();
	$start = microtime(true);
	$code = 0;
	try {
		db()->exec($statement);
	} catch (PDOException $e) {
		$code = (int)($e->errorInfo[1] ?? 0);
	}
	$secs = microtime(true) - $start;
	$reader->rollBack();
	check($code === 1205 && $secs < 4 && !accountIndex($scratch), 'X-03: while a transaction holds the table, the statement gives up (' . round($secs, 1) . " s, code $code) and changes nothing");
	db()->exec($statement);
	db()->exec($statement);
	$plan = db()->query("EXPLAIN DELETE FROM `$scratch` WHERE account_id = 5")->fetch();
	check(accountIndex($scratch) && ($plan['key'] ?? '') === 'account_sessions_account', 'X-03: then it makes the index (twice is harmless), and a DELETE of one account uses it (' . ($plan['type'] ?? '-') . ', ' . ($plan['key'] ?? 'no key') . ')');
	[$ok, $secs, $code] = probe($scratch, 5, '0000' . bin2hex(random_bytes(30)));
	check($ok && $secs < 0.5, 'X-03: with the index, the other account\'s session insert goes through at once (' . round($secs, 2) . " s, code $code)");
	// the real table, as the login server left it at its start
	$plan = db()->query("EXPLAIN DELETE FROM account_sessions WHERE account_id = $accountId")->fetch();
	check(accountIndex('account_sessions') && ($plan['key'] ?? '') === 'account_sessions_account', 'X-03: account_sessions has the index, and a DELETE of one account uses it (' . ($plan['type'] ?? '-') . ', ' . ($plan['key'] ?? 'no key') . ')');
	db()->exec("INSERT INTO account_sessions (id, account_id, expires) VALUES ('{$liveRows[1]}', 0, " . (time() + 60) . "), ('" . bin2hex(random_bytes(32)) . "', $accountId, " . (time() + 60) . ')');
	[$ok, $secs, $code] = probe('account_sessions', $accountId, $liveRows[0]);
	check($ok && $secs < 0.5, 'X-03: live, an open DELETE of the throwaway account\'s sessions holds up no insert outside its part of the index (account 0; ' . round($secs, 2) . " s, code $code)");
} finally {
	db()->exec("DELETE FROM account_sessions WHERE account_id = $accountId OR id IN ('" . implode("', '", $liveRows) . "')");
	db()->exec("DROP TABLE IF EXISTS `$scratch`");
	db()->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
check($left === 0, 'the throwaway account is gone, its tokens with it');

// the login server's log since the start: no error, nothing secret (the copy's line names the account id and addresses)
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(is_file($logFile), "the login server's log is read ($logFile)");
// (Astra 04 round 2: the login server writes its level in four letters, "[ERRO]", which this check never matched; the
// test's own requests leave "[INFO]" lines in that format, so a format the pattern can't read shows as a failure)
$errors = preg_match_all('/\[ERRO\]|\[ERROR\]|level=error/i', $log);
check(preg_match('/\[INFO\] \[200\] \[web-server\]/', $log) === 1, "the login server's log is in the format this check reads ([INFO] lines of the test's requests)");
check($errors === 0, "no error line in the login server's log during the test ($errors)");
$secretSeen = str_contains($log, $email) || str_contains($log, $password);
foreach ([$t0 ?? '', $t1 ?? '', $t2 ?? ''] as $t) {
	$secretSeen = $secretSeen || ($t !== '' && (str_contains($log, $t) || str_contains($log, substr($t, 0, 32))));
}
check(!$secretSeen, 'the log holds no e-mail, password, token or device chain');
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
