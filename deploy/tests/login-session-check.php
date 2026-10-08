<?php
// The game login in session mode and the Lunaris Client's "Remember Me on This Device" (client launch chat, 2026-10-04;
// brief Security 11-12, owner D74), against the running login server (http://127.0.0.1:8088/login) and Canary:
//   1. refusals are HTTP 200 in the login error format (unreadable JSON, a body over 8 KiB, a wrong password);
//   2. the session is a random key, never "e-mail\npassword"; a bot enters the game with it; the world says Optional PvP;
//   3. tokens: a login that asks for one gets one; a login with it gets the next; the one before still works for 2
//      minutes from the same address, and used after that it ends the device; a password change ends it; "forgettoken"
//      ends it; an account keeps at most 10 working devices (an ended one stays a day as its mark, D94);
//   4. failed logins: from the 5th the account waits, even with the right password; the login server's log has a line
//      per failure with the address, never the e-mail, the password or a token.
// A throwaway account (made here, deleted at the end with its tokens and sessions) holds the token and failure cases;
// Bot Tester 9 enters the game. Prints PASS/FAIL; exit 1 on a failure.
//   tools\php\php.exe deploy\tests\login-session-check.php
declare(strict_types=1);
$root = dirname(__DIR__, 2);
require $root . '/setup/tibia-protocol.php';
$url = (string)getenv('TIBIAOT_LOGIN_URL') ?: 'http://127.0.0.1:8088/login';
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
/** POSTs to the login server; [HTTP status, decoded answer]. A busy answer (code 30) is waited out. */
function post($body): array
{
	global $url;
	$text = is_string($body) ? $body : json_encode($body);
	for ($try = 0; $try < 20; $try++) {
		$ctx = stream_context_create(['http' => ['method' => 'POST', 'timeout' => 10, 'ignore_errors' => true,
			'header' => "Content-Type: application/json\r\n", 'content' => $text]]);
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
$hex64 = '/^[0-9a-f]{64}$/';

// (another login server's log, e.g. a test copy's: TIBIAOT_LOGIN_LOG, with TIBIAOT_LOGIN_URL)
$logFile = (string)getenv('TIBIAOT_LOGIN_LOG') ?: "$root/login-server/logs/login-server.txt";
clearstatcache();
$logFrom = is_file($logFile) ? (int)filesize($logFile) : 0;

// the throwaway account
$tag = bin2hex(random_bytes(4));
$email = "tokentest-$tag@lunarisot.invalid";
$password = 'T' . bin2hex(random_bytes(10));
db()->prepare('INSERT INTO accounts (name, password, email, creation) VALUES (?, ?, ?, UNIX_TIMESTAMP())')->execute(["tokentest$tag", sha1($password), $email]);
$accountId = (int)db()->lastInsertId();
$tokens = [];
try {
	// 1. refusals are HTTP 200
	[$status, $j] = post('{not json');
	check($status === 200 && ($j['errorCode'] ?? 0) === 33, "unreadable JSON: HTTP 200, code 33 (got $status, " . ($j['errorCode'] ?? '-') . ')');
	[$status, $j] = post(json_encode(['type' => 'login', 'email' => $email, 'password' => str_repeat('a', 9000)]));
	check($status === 200 && ($j['errorCode'] ?? 0) === 33, "a body over 8 KiB: HTTP 200, code 33 (got $status, " . ($j['errorCode'] ?? '-') . ')');
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => 'wrong-password']);
	check($status === 200 && ($j['errorCode'] ?? 0) === 3, 'a wrong password: HTTP 200, code 3');

	// 2. the session, the world
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$session = (string)($j['session']['sessionkey'] ?? '');
	check(preg_match($hex64, $session) === 1 && !str_contains($session, $password), 'session mode: the session is a random key, never the password');
	check((int)($j['playdata']['worlds'][0]['pvptype'] ?? -1) === 1, 'the world is Optional PvP (pvptype 1)');
	$t1 = (string)($j['remembertoken'] ?? '');
	$tokens[] = $t1;
	check(preg_match($hex64, $t1) === 1, 'Remember Me: the login that asks gets a device token');
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password]);
	check(!isset($j['remembertoken']) && isset($j['session']), 'a login that does not ask gets none');
	$row = db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId AND id = '" . hash('sha256', $t1) . "'")->fetch();
	check((int)$row['n'] === 1 && (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE id = '$t1'")->fetch()['n'] === 0, 'the server keeps only the SHA-256 of the token');

	// 3. tokens
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t1, 'remember' => true]);
	$t2 = (string)($j['remembertoken'] ?? '');
	$tokens[] = $t2;
	check(isset($j['session']) && preg_match($hex64, $t2) === 1 && $t2 !== $t1, 'a login with the token works and gives the next one');
	[$status, $j] = post(['type' => 'login', 'email' => strtoupper($email), 'token' => $t1, 'remember' => true]);
	$t3 = (string)($j['remembertoken'] ?? '');
	$tokens[] = $t3;
	check(isset($j['session']) && preg_match($hex64, $t3) === 1 && $t3 !== $t2, 'the token before still works within 2 minutes from the same address (a lost reply)');
	[$status, $j] = post(['type' => 'login', 'email' => 'someone.else@lunarisot.invalid', 'token' => $t3, 'remember' => true]);
	check(($j['errorCode'] ?? 0) === 32, 'a token offered with another e-mail is refused');
	db()->exec("UPDATE lunaris_login_tokens SET previous_until = UNIX_TIMESTAMP() - 1 WHERE account_id = $accountId");
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t1, 'remember' => true]);
	// (a replaced token used after its grace looks copied: the copied-token words since the security review of
	// 2026-10-04; this check still expected the plain ones, Astra 03 round 2's findings, item 2)
	$copiedWords = 'For your safety, your saved login on this computer was ended. Please log in with your password. If you think someone else used your account, change your password on the website.';
	check($status === 200 && ($j['errorCode'] ?? 0) === 32 && ($j['errorMessage'] ?? '') === $copiedWords, 'after the grace the replaced token is refused as a copy: "' . ($j['errorMessage'] ?? '') . '"');
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t3, 'remember' => true]);
	check(($j['errorCode'] ?? 0) === 32, '... and the device ended: its newest token is refused too (a copied token)');

	[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$t4 = (string)($j['remembertoken'] ?? '');
	$tokens[] = $t4;
	db()->prepare('UPDATE accounts SET password = ? WHERE id = ?')->execute([sha1($password . 'x'), $accountId]);
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t4, 'remember' => true]);
	check(preg_match($hex64, $t4) === 1 && ($j['errorCode'] ?? 0) === 32, 'a password change ends the token');
	db()->prepare('UPDATE accounts SET password = ? WHERE id = ?')->execute([sha1($password), $accountId]);

	[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
	$t5 = (string)($j['remembertoken'] ?? '');
	$tokens[] = $t5;
	[$status, $j] = post(['type' => 'forgettoken', 'token' => $t5]);
	check($status === 200, '"forgettoken" is answered (HTTP 200)');
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'token' => $t5, 'remember' => true]);
	check(($j['errorCode'] ?? 0) === 32, 'a forgotten device is refused');

	for ($i = 0; $i < 11; $i++) {
		[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password, 'remember' => true]);
		$tokens[] = (string)($j['remembertoken'] ?? '');
	}
	// (D94, refined 2026-10-08, Astra 04 B-10: marks never count toward the 10, and the device the 11th login ended keeps
	// its mark beside the password change's and the forget's: 10 working, 13 rows)
	$working = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId AND expires >= UNIX_TIMESTAMP()")->fetch()['n'];
	$rows = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
	check($working === 10 && $rows === 13, "an account keeps at most 10 working devices, an ended one as its mark ($working working, $rows rows)");

	// 4. failed logins
	$codes = [];
	for ($i = 1; $i <= 5; $i++) {
		[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => "wrong-$i"]);
		$codes[] = $j['errorCode'] ?? 0;
	}
	check($codes === [3, 3, 3, 3, 31], 'four wrong passwords are refused, the 5th starts a wait (' . implode(',', $codes) . ')');
	[$status, $j] = post(['type' => 'login', 'email' => $email, 'password' => $password]);
	check($status === 200 && ($j['errorCode'] ?? 0) === 31 && str_contains((string)($j['errorMessage'] ?? ''), 'Please wait 1 minute'), 'while it waits, even the right password is refused: "' . ($j['errorMessage'] ?? '') . '"');
} finally {
	db()->exec("DELETE FROM account_sessions WHERE account_id = $accountId");
	db()->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)db()->query("SELECT COUNT(*) n FROM lunaris_login_tokens WHERE account_id = $accountId")->fetch()['n'];
check($left === 0, 'the throwaway account is gone, its tokens with it (foreign key)');

// the login server's log: the failures by address, nothing secret
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(preg_match_all('/Failed login from \[127\.0\.0\.1\]: /', $log) >= 5, 'the log has a line per failed login, by address');
// (Astra 04 round 2, the sweep of X-05: this test read the log but never looked for error lines; the login server writes
// its level in four letters, "[ERRO]", and the test's own requests leave "[INFO]" lines in that format)
check(preg_match('/\[INFO\] \[200\] \[web-server\]/', $log) === 1, "the login server's log is in the format this check reads ([INFO] lines of the test's requests)");
$errors = preg_match_all('/\[ERRO\]|\[ERROR\]|level=error/i', $log);
check($errors === 0, "no error line in the login server's log during the test ($errors)");
$secretSeen = str_contains($log, $email) || str_contains($log, $password);
foreach (array_filter($tokens) as $t) {
	$secretSeen = $secretSeen || str_contains($log, $t);
}
check(!$secretSeen, 'the log holds no e-mail, password or token');

// a bot in the game with the session (Bot Tester 9)
$botPassword = preg_match('/password: (\S+)/', (string)file_get_contents("$root/setup/bot-accounts.local.sql"), $m) ? $m[1] : '';
$bot = new TibiaGameClient('127.0.0.1', 7172, TibiaGameClient::keyPath("$root/server"));
$in = false;
try {
	$in = $bot->login('@bot9', $botPassword, 'Bot Tester 9');
} catch (RuntimeException $e) {
	$bot->refusal = $e->getMessage();
}
check($in, 'a bot enters the game with its session' . ($in ? '' : ': ' . $bot->refusal));
if ($in) {
	$block = (string)$bot->lastRsaPlain;
	$sessionLen = unpack('v', substr($block, 18, 2))[1];
	$sent = substr($block, 20, $sessionLen);
	check(preg_match($hex64, $sent) === 1 && !str_contains($block, $botPassword), 'the game login carries the session key only, never the password');
	try {
		$bot->logout();
		usleep(500000);
	} catch (RuntimeException $e) {
	}
}
$bot->close();
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
