<?php
// Astra review 04 (the game login), round 2: the fixes, against a running login server and the real database.
//   A-11  a token login whose game session can't be stored (a second connection holds the account's part of
//         account_sessions longer than the login may wait) leaves the device the token it sent: that token logs in
//         afterwards, from another address too. Before, the new token was committed first, so the device held a token
//         the client never got, and the one it sent, from elsewhere, was taken for a copy
//   A-08  (owner D94) a thief's login with the owner's token from another address, then Forget This Device with the token
//         it got: the device ends but keeps its mark; its last token is refused without wiping the mark; the owner's
//         token is then a copy, and the thief's game session ends (with the device's last address in the log)
//   D94   (the owner, 2026-10-07) the owner's old token is a copy as a forget too, and sent again within its 2 minutes from
//         the thief's address; an older token of a device still in use, as a forget too; a lost answer's token, forgotten
//         while the device still works, ends the device and that lost answer's own game login (refined by the owner,
//         2026-10-08, Astra 04 B-10; it ended only the device); the player's own Forget This Device logs nothing else out;
//         at 10 working devices the least recently used ends and keeps its mark, and marks never count (B-10; the oldest
//         rows went, a mark first)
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
$plain = 'Please log in with your password again.';
$copied = 'For your safety, your saved login on this computer was ended. Please log in with your password. If you think someone else used your account, change your password on the website.';
$thief = '198.51.100.7';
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
		$waitedMs = 0;
		for ($i = 0; $i < 400 && !$held; $i++) {
			curl_multi_exec($mh, $running);
			$waitedMs = (int)db()->query("SELECT COALESCE(MAX(TIME_MS), 0) t FROM information_schema.PROCESSLIST WHERE INFO LIKE '%INSERT INTO `account_sessions`%'")->fetch()['t'];
			$held = $waitedMs > 300;
			usleep(20000);
		}
		check($held, "A-11: the token login waits at its game session's insert, held by a second connection");
		// (held until the insert gives up on its own 3-second lock wait and the login answers; Astra 04 round 3, B-11: the
		// time is measured from the insert's start, so a lost limit, the login's 10 seconds, fails here)
		$start = microtime(true) - $waitedMs / 1000;
		do {
			curl_multi_exec($mh, $running);
			curl_multi_select($mh, 0.1);
		} while ($running > 0 && microtime(true) - $start < 40);
		$gaveUp = microtime(true) - $start;
		check($gaveUp >= 2.5 && $gaveUp < 6, sprintf("A-11: the held insert gives up on its own 3-second lock wait (the login answered %.1f s after it began waiting)", $gaveUp));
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

	// A-08 (D94): the thief's login with the owner's token, then Forget This Device with the token it got
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $owner = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $thief);
	$tokens[] = $t1 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s1 = (string)($j['session']['sessionkey'] ?? '');
	check(hex64($owner) && hex64($t1) && sessionStored($s1), "A-08 setup: the owner's token, copied, logs in from another address: the thief gets a new token and a game session");
	post(['type' => 'forgettoken', 'token' => $t1], $thief);
	[$rows, $live] = device($owner);
	check($live === 0, 'D94: Forget This Device ends the device: the website lists it no more');
	check($rows === 1, "D94: ... and its row stays as the device's mark");
	check(sessionStored($s1), "A-08 setup: the thief's game session is still there after the forget");
	$j = post(['type' => 'login', 'email' => $email, 'token' => $t1, 'remember' => true], $thief);
	[$rows] = device($owner);
	check(($j['errorCode'] ?? 0) === 32 && ($j['errorMessage'] ?? '') === $plain && !isset($j['session']),
		'D94: the forgotten device\'s last token is refused: "' . ($j['errorMessage'] ?? '') . '"');
	check($rows === 1, '... and that leaves its mark where it was');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true]);
	check(($j['errorCode'] ?? 0) === 32 && ($j['errorMessage'] ?? '') === $copied,
		'A-08: the owner\'s token after the thief\'s forget is a copy: "' . ($j['errorMessage'] ?? '') . '"');
	check(!sessionStored($s1), "A-08: ... and the thief's game session ends");
	[$rows] = device($owner);
	check($rows === 0, '... and the mark goes with it');

	// D94 (the owner, 2026-10-07: "count it"): the owner's client sends its old token as a forget too (the password typed,
	// Remember Me unticked, Forget This Device): after the thief's forget, that is a copy as well
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $owner = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $thief);
	$tokens[] = $t1 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s1 = (string)($j['session']['sessionkey'] ?? '');
	post(['type' => 'forgettoken', 'token' => $t1], $thief);
	post(['type' => 'forgettoken', 'token' => $owner]);
	check(hex64($t1) && sessionStored($s1) === false && device($owner)[0] === 0,
		"D94: after the thief's forget, the owner's old token sent as a forget ends the thief's game session and the mark");
	// ... and sent again within its 2 minutes from the thief's own address (a shared one): no lost reply's grace then
	$shared = '198.51.100.9';
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $owner = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $shared);
	$tokens[] = $t1 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s1 = (string)($j['session']['sessionkey'] ?? '');
	post(['type' => 'forgettoken', 'token' => $t1], $shared);
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $shared);
	check(($j['errorCode'] ?? 0) === 32 && ($j['errorMessage'] ?? '') === $copied && !sessionStored($s1),
		"D94: ... and the owner's token sent again from the thief's address within its 2 minutes is a copy (\"" . ($j['errorMessage'] ?? '') . '")');
	// ... and an older token of a device still in use (two uses since it), sent as a forget: a copy, as at a login (A-01)
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $owner = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $owner, 'remember' => true], $thief);
	$tokens[] = $t1 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s1 = (string)($j['session']['sessionkey'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $t1, 'remember' => true], $thief);
	$tokens[] = $t2 = (string)($j['remembertoken'] ?? '');
	$sessionKeys[] = $s2 = (string)($j['session']['sessionkey'] ?? '');
	check(hex64($t2) && sessionStored($s1) && sessionStored($s2), 'D94 setup: the copied token used twice by the thief (two game sessions)');
	post(['type' => 'forgettoken', 'token' => $owner]);
	check(!sessionStored($s1) && !sessionStored($s2) && device($owner)[0] === 0,
		"D94: ... and the owner's token sent as a forget then ends the device and both of the thief's game sessions");
	// a lost answer (the client sent its token and never heard back, so it forgets that token at its next sign-in): the
	// token it replaced, sent as a forget while the device still works, ends the device and the game login the lost
	// answer carried (nobody got it: D94 refined, B-10), no sign of a copy
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password]);
	$sessionKeys[] = $other = (string)($j['session']['sessionkey'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $sent = (string)($j['remembertoken'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'token' => $sent, 'remember' => true]);
	$tokens[] = (string)($j['remembertoken'] ?? ''); // (the answer that never arrived)
	$sessionKeys[] = $lost = (string)($j['session']['sessionkey'] ?? '');
	post(['type' => 'forgettoken', 'token' => $sent]);
	[$rows, $live] = device($sent);
	check(sessionStored($other) && !sessionStored($lost) && $rows === 1 && $live === 0,
		'D94 (B-10): a lost answer\'s token, forgotten while the device still works, ends the device and the game login that answer carried: the other game logins stay');

	// D94: the player's own Forget This Device logs nothing else out
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password]);
	$sessionKeys[] = $other = (string)($j['session']['sessionkey'] ?? '');
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $mine = (string)($j['remembertoken'] ?? '');
	post(['type' => 'forgettoken', 'token' => $mine]);
	$j = post(['type' => 'login', 'email' => $email, 'token' => $mine, 'remember' => true]);
	check(sessionStored($other) && hex64($mine) && ($j['errorCode'] ?? 0) === 32 && ($j['errorMessage'] ?? '') === $plain,
		'D94: the player\'s own Forget This Device logs nothing else out: another game login stays, and the device\'s token is refused calmly');

	// D94 (refined by the owner, 2026-10-08, Astra 04 B-10): at 10 working devices the least recently used ends and keeps
	// its mark; a mark never counts (before, the oldest rows went, an ended device's mark first)
	db()->exec("DELETE FROM lunaris_login_tokens WHERE account_id = $accountId");
	$made = [];
	for ($i = 0; $i < 10; $i++) {
		$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
		$tokens[] = $made[] = (string)($j['remembertoken'] ?? '');
		// (each a second apart: the devices' last uses differ, so the order is known)
		usleep(1100000);
	}
	post(['type' => 'forgettoken', 'token' => $made[9]]);
	// (the mark is there first: on a build that deletes a forgotten device, nothing would be left to take)
	[$rows, $live] = device($made[9]);
	check($rows === 1 && $live === 0, 'D94 setup: 10 devices, the newest forgotten: its mark stays (1 row, none working)');
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = $newest = (string)($j['remembertoken'] ?? '');
	$kept = 0;
	foreach (array_slice($made, 0, 9) as $t) {
		$kept += device($t)[1];
	}
	$all = db()->query("SELECT COUNT(*) n, COALESCE(SUM(expires >= UNIX_TIMESTAMP()), 0) live FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch();
	check(count(array_filter($made, 'hex64')) === 10 && hex64($newest) && $kept === 9 && device($made[9]) === [1, 0] && (int)$all['n'] === 11 && (int)$all['live'] === 10,
		"D94 (B-10): the 11th device leaves the forgotten one's mark (a mark never counts): the other 9 and the new one work ($kept of 9 kept, {$all['live']} of {$all['n']} rows working)");
	usleep(1100000);
	$j = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$tokens[] = (string)($j['remembertoken'] ?? '');
	$all = db()->query("SELECT COUNT(*) n, COALESCE(SUM(expires >= UNIX_TIMESTAMP()), 0) live FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch();
	check(device($made[0]) === [1, 0] && device($made[1])[1] === 1 && (int)$all['n'] === 12 && (int)$all['live'] === 10,
		"D94 (B-10): a 12th ends the least recently used device, which keeps its mark too ({$all['live']} of {$all['n']} rows working)");
} finally {
	db()->exec("DELETE FROM account_sessions WHERE account_id = $accountId");
	db()->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
check($left === 0, 'the throwaway account is gone, its tokens with it');

// the login server's log since the start: no error but A-11's own (its session could not be stored), the copy's evidence,
// nothing secret
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(is_file($logFile), "the login server's log is read ($logFile)");
// (the login server writes its level in four letters, "[ERRO]": A-11's own line proves the pattern finds an error line)
$errorLines = array_filter(explode("\n", $log), static fn(string $l): bool => preg_match('/\[ERRO\]|\[ERROR\]|level=error/i', $l) === 1);
$others = array_filter($errorLines, static fn(string $l): bool => !str_contains($l, 'SESSION_CREATE_FAILED'));
check(count($errorLines) >= 1 && count($others) === 0, 'the log\'s error lines are A-11\'s own only (' . count($errorLines) . ' error lines, ' . count($others) . ' others)');
check(str_contains($log, "it was last used from [$thief]"), "A-08: the copy's line names the address the device was last used from (the thief's)");
$secretSeen = str_contains($log, $email) || str_contains($log, $password);
foreach (array_merge(array_filter($tokens), array_filter($sessionKeys)) as $t) {
	$secretSeen = $secretSeen || str_contains($log, $t) || str_contains($log, substr($t, 0, 32));
}
check(!$secretSeen, 'the log holds no e-mail, password, token, device chain or session key');
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
