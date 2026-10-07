<?php
// Astra review 04 (the game login), round 1: the fixes, against a running login server and the real database.
//   A-01  a token used twice by a thief (T0 -> T1 -> T2), then the owner's T0: the device ends (the thief's T2 too) and
//         so do the account's game sessions, with the copied-token words
//   X-02  the e-mail with an accent and the right password is refused (the database would match it to the real one)
//   A-07  a web page's request (POST, text/plain, Origin, Sec-Fetch-Site) is refused before anything counts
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
function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		$lua = (string)file_get_contents(dirname(__DIR__, 2) . '/server/config.lua');
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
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
$copied = 'For your safety, your saved login on this computer was ended. Please log in with your password. If you think someone else used your account, change your password on the website.';

// the throwaway account
$tag = bin2hex(random_bytes(4));
$email = "astrafour-$tag@lunarisot.invalid";
$password = 'T' . bin2hex(random_bytes(10));
db()->prepare('INSERT INTO accounts (name, password, email, creation) VALUES (?, ?, ?, UNIX_TIMESTAMP())')->execute(["astrafour$tag", sha1($password), $email]);
$accountId = (int)db()->lastInsertId();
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
} finally {
	db()->exec("DELETE FROM account_sessions WHERE account_id = $accountId");
	db()->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
check($left === 0, 'the throwaway account is gone, its tokens with it');

// the login server's log since the start: no error, nothing secret (the copy's line names the account id and addresses)
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(is_file($logFile), "the login server's log is read ($logFile)");
$errors = preg_match_all('/\[ERROR\]|level=error/i', $log);
check($errors === 0, "no error line in the login server's log during the test ($errors)");
$secretSeen = str_contains($log, $email) || str_contains($log, $password);
foreach ([$t0 ?? '', $t1 ?? '', $t2 ?? ''] as $t) {
	$secretSeen = $secretSeen || ($t !== '' && (str_contains($log, $t) || str_contains($log, substr($t, 0, 32))));
}
check(!$secretSeen, 'the log holds no e-mail, password, token or device chain');
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
