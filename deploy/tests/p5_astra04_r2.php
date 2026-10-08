<?php
// Astra review 04 (the game login), round 2: the fixes, against a running login server and the real database.
//   A-11  a token login whose game session can't be stored (a second connection holds the account's part of
//         account_sessions longer than the login may wait) leaves the device the token it sent: that token logs in
//         afterwards, from another address too. Before, the new token was committed first, so the device held a token
//         the client never got, and the one it sent, from elsewhere, was taken for a copy
// A throwaway account (made here, deleted at the end with its tokens and sessions) holds every case; no game login, no
// bot. "Another address" is an X-Forwarded-For header, which the login server believes from this computer only. The
// login server's log from the test's start is part of the test: no error line but A-11's own, nothing secret.
// Prints PASS/FAIL; exit 1 on a failure.
//   tools\php\php.exe deploy\tests\p5_astra04_r2.php            (the login server on 8088, its log in login-server\logs)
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
/** POSTs to the login server, from $from (an X-Forwarded-For address) or this computer: the decoded answer. A busy
 * answer (code 30) is waited out. */
function post(array $body, string $from = ''): array
{
	global $url;
	$headers = ['Content-Type: application/json'];
	if ($from !== '') {
		$headers[] = "X-Forwarded-For: $from";
	}
	for ($try = 0; $try < 20; $try++) {
		$ctx = stream_context_create(['http' => ['method' => 'POST', 'timeout' => 30, 'ignore_errors' => true,
			'header' => implode("\r\n", $headers) . "\r\n", 'content' => json_encode($body)]]);
		$json = json_decode((string)@file_get_contents($url, false, $ctx), true);
		if (is_array($json) && ($json['errorCode'] ?? null) === 30) {
			usleep(600000);
			continue;
		}
		return is_array($json) ? $json : [];
	}
	return [];
}
function hex64(mixed $v): bool
{
	return is_string($v) && preg_match('/^[0-9a-f]{64}$/', $v) === 1;
}
/** Waits until no session insert is running (a held one ends when its holder lets go); at most 20 seconds. */
function waitForInserts(): void
{
	for ($i = 0; $i < 100; $i++) {
		if ((int)db()->query("SELECT COUNT(*) n FROM information_schema.PROCESSLIST WHERE INFO LIKE '%INSERT INTO `account_sessions`%'")->fetch()['n'] === 0) {
			return;
		}
		usleep(200000);
	}
}
$tokens = [];
$sessionKeys = [];

// the throwaway account
$tag = bin2hex(random_bytes(4));
$email = "astrafourtwo-$tag@lunarisot.invalid";
$password = 'T' . bin2hex(random_bytes(10));
db()->prepare('INSERT INTO accounts (name, password, email, creation) VALUES (?, ?, ?, UNIX_TIMESTAMP())')->execute(["astrafourtwo$tag", sha1($password), $email]);
$accountId = (int)db()->lastInsertId();
$answer = null;
try {
	// A-11: the game session can't be stored while a second connection holds the account's part of account_sessions
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $t0 = (string)($j['remembertoken'] ?? '');
	check(hex64($t0), 'A-11 setup: a device token');
	$holder = newConnection();
	try {
		$holder->beginTransaction();
		$holder->query("SELECT id FROM account_sessions FORCE INDEX (account_sessions_account) WHERE account_id = $accountId FOR UPDATE")->fetchAll();
		$mh = curl_multi_init();
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 40,
			CURLOPT_HTTPHEADER => ['Content-Type: application/json'],
			CURLOPT_POSTFIELDS => json_encode(['type' => 'login', 'email' => $email, 'token' => $t0, 'remember' => true])]);
		curl_multi_add_handle($mh, $ch);
		$held = false;
		for ($i = 0; $i < 400 && !$held; $i++) {
			curl_multi_exec($mh, $running);
			$held = (int)db()->query("SELECT COUNT(*) n FROM information_schema.PROCESSLIST WHERE INFO LIKE '%INSERT INTO `account_sessions`%' AND TIME_MS > 300")->fetch()['n'] > 0;
			usleep(20000);
		}
		check($held, "A-11: the token login waits at its game session's insert, held by a second connection");
		// (held until the login gives up and answers: 3 seconds on the build before, the login's 10 now)
		$start = microtime(true);
		do {
			curl_multi_exec($mh, $running);
			curl_multi_select($mh, 0.1);
		} while ($running > 0 && microtime(true) - $start < 40);
		$answer = json_decode((string)curl_multi_getcontent($ch), true) ?: [];
		curl_multi_remove_handle($mh, $ch);
		curl_multi_close($mh);
	} finally {
		if ($holder->inTransaction()) {
			$holder->rollBack();
		}
		$holder = null;
	}
	check(!isset($answer['session']) && !isset($answer['remembertoken']) && ($answer['errorCode'] ?? 0) === 2005,
		'A-11: the login answers that its game session could not be stored (code ' . ($answer['errorCode'] ?? '-') . '), with no session and no new token');
	waitForInserts();
	$current = (string)db()->query("SELECT id FROM lunaris_login_tokens WHERE chain = '" . substr($t0, 0, 32) . "'")->fetchColumn();
	check($current === hash('sha256', $t0), 'A-11: the device still has the token it sent: the new one was rolled back with the session');
	// the client's next try with that token, from another address (or more than 2 minutes later): before, a copy
	$j = post(['type' => 'login', 'email' => $email, 'token' => $t0, 'remember' => true], '198.51.100.21');
	$tokens[] = (string)($j['remembertoken'] ?? '');
	check(isset($j['session']) && hex64($j['remembertoken'] ?? null),
		'A-11: ... so it logs in afterwards, from another address too (' . (isset($j['session']) ? 'a session and a new token' : 'code ' . ($j['errorCode'] ?? '-') . ': ' . ($j['errorMessage'] ?? '')) . ')');
} finally {
	db()->exec("DELETE FROM account_sessions WHERE account_id = $accountId");
	db()->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
check($left === 0, 'the throwaway account is gone, its tokens with it');

// the login server's log since the start: no error but A-11's own (its session could not be stored), nothing secret
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(is_file($logFile), "the login server's log is read ($logFile)");
// (the login server writes its level in four letters, "[ERRO]": A-11's own line proves the pattern finds an error line)
$errorLines = array_filter(explode("\n", $log), static fn(string $l): bool => preg_match('/\[ERRO\]|\[ERROR\]|level=error/i', $l) === 1);
$others = array_filter($errorLines, static fn(string $l): bool => !str_contains($l, 'SESSION_CREATE_FAILED'));
check(count($errorLines) >= 1 && count($others) === 0, 'the log\'s error lines are A-11\'s own only (' . count($errorLines) . ' error lines, ' . count($others) . ' others)');
$secretSeen = str_contains($log, $email) || str_contains($log, $password);
foreach (array_merge(array_filter($tokens), array_filter($sessionKeys)) as $t) {
	$secretSeen = $secretSeen || str_contains($log, $t) || str_contains($log, substr($t, 0, 32));
}
check(!$secretSeen, 'the log holds no e-mail, password, token, device chain or session key');
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
