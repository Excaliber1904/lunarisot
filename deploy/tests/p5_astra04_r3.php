<?php
// Astra review 04 (the game login), round 3: the fixes, against a running login server and the real database.
//   A-12  a forget that commits while a token login (or another forget) waits for the device's row is judged by the
//         waiting request's own clock, read before it waited: the login made the forgotten device work again, a lost
//         reply's grace let the device's replaced token in after the device ended, and the owner's forget of that token
//         was taken for an ordinary one (the thief's game session lived on). Now the time is read once the row is locked.
//         The test makes the interleaving certain: a second connection holds the device's row while the request waits at
//         its lookup, then, 2 seconds later, ends the device with the forget's own statement (endDevice) and lets go.
// A throwaway account (made here, deleted at the end with its tokens and sessions) holds every case; no game login, no
// bot. "Another address" is an X-Forwarded-For header, which the login server believes from this computer only. The
// login server's log from the test's start is part of the test: no error line, and the test's own lines are there.
// Prints PASS/FAIL; exit 1 on a failure.
//   tools\php\php.exe deploy\tests\p5_astra04_r3.php            (the login server on 8088, its log in login-server\logs)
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
/** Whether a game session with this key is stored (the table keeps its SHA-256). */
function sessionStored(string $key): bool
{
	return $key !== '' && (int)db()->query("SELECT COUNT(*) n FROM account_sessions WHERE id = '" . hash('sha256', $key) . "'")->fetch()['n'] === 1;
}
/** The device rows of a token's chain (its first 32 hex digits): [count, of them still working (listed on the website)]. */
function device(string $token): array
{
	$chain = substr($token, 0, 32);
	$row = db()->query("SELECT COUNT(*) n, COALESCE(SUM(expires >= UNIX_TIMESTAMP()), 0) live FROM lunaris_login_tokens WHERE chain = '$chain'")->fetch();
	return [(int)$row['n'], (int)$row['live']];
}
/**
 * Sends $body while a second connection holds the device row whose id is $heldId (the SHA-256 of its current token).
 * Once the request's token lookup has waited 2.2 seconds for that row (so the end falls in a later second than any time
 * the request read before its lookup), the holder ends the device with endDevice's own statement (as a forget committed
 * during the wait) and lets go. Returns [the answer, whether the request was seen waiting, whether its answer came only
 * after the holder let go].
 */
function sendWhileAForgetCommits(array $body, string $from, string $heldId, string $chain): array
{
	global $url;
	$holder = newConnection();
	$waited = false;
	$after = false;
	$answer = [];
	try {
		$holder->beginTransaction();
		$holder->query("SELECT id FROM lunaris_login_tokens WHERE id = '$heldId' FOR UPDATE")->fetchAll();
		$headers = ['Content-Type: application/json'];
		if ($from !== '') {
			$headers[] = "X-Forwarded-For: $from";
		}
		$mh = curl_multi_init();
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 40,
			CURLOPT_HTTPHEADER => $headers, CURLOPT_POSTFIELDS => json_encode($body)]);
		curl_multi_add_handle($mh, $ch);
		for ($i = 0; $i < 400 && !$waited; $i++) {
			curl_multi_exec($mh, $running);
			// (the request's lookup of its token, waiting for the held row; not this query itself, whose text matches)
			$waited = (int)db()->query("SELECT COUNT(*) n FROM information_schema.PROCESSLIST WHERE INFO LIKE '%FROM `lunaris_login_tokens` t INNER JOIN%FOR UPDATE%' AND TIME_MS > 2200 AND ID <> CONNECTION_ID()")->fetch()['n'] > 0;
			usleep(20000);
		}
		curl_multi_exec($mh, $running);
		$after = $running > 0;
		// endDevice's statement (remember_tokens.go): the device ends a second before now, its row kept as the mark
		$holder->exec("UPDATE lunaris_login_tokens SET expires = LEAST(expires, UNIX_TIMESTAMP() - 1) WHERE chain = '$chain'");
		$holder->commit();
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
	return [$answer, $waited, $after];
}
$plain = 'Please log in with your password again.';
$copied = 'For your safety, your saved login on this computer was ended. Please log in with your password. If you think someone else used your account, change your password on the website.';
$thief = '198.51.100.7';
$tokens = [];
$sessionKeys = [];

// the throwaway account
$tag = bin2hex(random_bytes(4));
$email = "astrafourthree-$tag@lunarisot.invalid";
$password = 'T' . bin2hex(random_bytes(10));
db()->prepare('INSERT INTO accounts (name, password, email, creation) VALUES (?, ?, ?, UNIX_TIMESTAMP())')->execute(["astrafourthree$tag", sha1($password), $email]);
$accountId = (int)db()->lastInsertId();
try {
	// A-12, a token login: the device is forgotten while the login waits for its row. Before, the login judged the mark by
	// the time it read before waiting, took the device for working and made it work again (a new token, 30 days on)
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $t0 = (string)($j['remembertoken'] ?? '');
	check(hex64($t0), 'A-12 setup: a device token');
	[$a, $waited, $after] = sendWhileAForgetCommits(['type' => 'login', 'email' => $email, 'token' => $t0, 'remember' => true], '',
		hash('sha256', $t0), substr($t0, 0, 32));
	$tokens[] = (string)($a['remembertoken'] ?? '');
	$sessionKeys[] = (string)($a['session']['sessionkey'] ?? '');
	check($waited && $after, 'A-12: the token login waits for the device\'s row while the device is forgotten (2.2 seconds into its wait)');
	[$rows, $live] = device($t0);
	check(($a['errorCode'] ?? 0) === 32 && ($a['errorMessage'] ?? '') === $plain && !isset($a['session']) && !isset($a['remembertoken']),
		'A-12: ... then it is refused: "' . ($a['errorMessage'] ?? (isset($a['session']) ? 'a game session and a new token' : '-')) . '"');
	check($rows === 1 && $live === 0, "A-12: ... and the device stays forgotten, its mark kept ($rows rows, $live working)");

	// A-12, a lost reply's grace: the thief's address sends the token the device replaced, within its 2 minutes, while the
	// device is forgotten. Before, the grace let it in and the ended device worked again; it is a copy (owner D94)
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $owner = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $thief);
	$tokens[] = $t1 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s1 = (string)($j['session']['sessionkey'] ?? '');
	check(hex64($owner) && hex64($t1) && sessionStored($s1), "A-12 setup: the owner's token, copied, logs in from the thief's address (a new token and a game session)");
	[$a, $waited, $after] = sendWhileAForgetCommits(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $thief,
		hash('sha256', $t1), substr($owner, 0, 32));
	$tokens[] = (string)($a['remembertoken'] ?? '');
	$sessionKeys[] = (string)($a['session']['sessionkey'] ?? '');
	check($waited && $after, "A-12: the replaced token, sent again from the thief's address within its 2 minutes, waits while the device is forgotten");
	check(($a['errorCode'] ?? 0) === 32 && ($a['errorMessage'] ?? '') === $copied && !isset($a['session']),
		'A-12: ... then it is a copy: "' . ($a['errorMessage'] ?? (isset($a['session']) ? 'a game session and a new token' : '-')) . '"');
	check(!sessionStored($s1) && device($owner)[0] === 0, "A-12: ... and the thief's game session ends, the device's rows with it");

	// A-12, a forget: the owner's client forgets the replaced token while the thief's forget of the device commits. Before,
	// the owner's forget judged the mark by its own earlier time, took it for an ordinary forget, and the thief's game
	// session lived on; it is a copy (owner D94: the token it replaced, sent as a forget after the device ended)
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $owner = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $thief);
	$tokens[] = $t1 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s1 = (string)($j['session']['sessionkey'] ?? '');
	check(hex64($owner) && hex64($t1) && sessionStored($s1), 'A-12 setup: again, the thief\'s login with the owner\'s copied token');
	[$a, $waited, $after] = sendWhileAForgetCommits(['type' => 'forgettoken', 'token' => $owner], '', hash('sha256', $t1), substr($owner, 0, 32));
	check($waited && $after, "A-12: the owner's forget of the replaced token waits while the thief's forget ends the device");
	check(!sessionStored($s1) && device($owner)[0] === 0, "A-12: ... then it is a copy: the thief's game session ends, and the mark with it");
} finally {
	db()->exec("DELETE FROM account_sessions WHERE account_id = $accountId");
	db()->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
check($left === 0, 'the throwaway account is gone, its tokens with it');

// the login server's log since the start: no error line, the test's own lines there (a check that matched nothing would
// prove nothing: L50), nothing secret
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(is_file($logFile) && str_contains($log, '[INFO]') && str_contains($log, 'web-server'), "the login server's log is read, with this test's request lines ($logFile)");
$errorLines = array_filter(explode("\n", $log), static fn(string $l): bool => preg_match('/\[ERRO\]|\[ERROR\]|level=error/i', $l) === 1);
check(count($errorLines) === 0, 'no error line in the log (' . count($errorLines) . ')' . ($errorLines ? ': ' . trim((string)reset($errorLines)) : ''));
$secretSeen = str_contains($log, $email) || str_contains($log, $password);
foreach (array_merge(array_filter($tokens), array_filter($sessionKeys)) as $t) {
	$secretSeen = $secretSeen || str_contains($log, $t) || str_contains($log, substr($t, 0, 32));
}
check(!$secretSeen, 'the log holds no e-mail, password, token, device chain or session key');
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
