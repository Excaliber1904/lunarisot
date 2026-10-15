<?php
// Engine chat M, m16 (part D1: Astra 04 round 3's X-07, lesson L17; deploy/ENGINE-NEXT-CHAT-PROMPT.md): Canary logged an
// [error] for a game login whose session had ended or expired, a normal refusal after Log Out Everywhere, a password
// change or 24 hours on the character list. Against server 2 (game port 7272, database lunaris_test2) and its log:
//   S1: a game login with a session that no account has (one that ended): refused, and Canary's line "Couldn't load
//       account (login from IP [127.0.0.1], key ...)" (f03's) is a warning, not an [error];
//   S2: a game login with an expired session (a row of account_sessions made for the test on Bot Tester 3's account,
//       its time passed; no character is touched): refused, and "Session expired for account[...]" is a warning;
//   S2b (m16's review): the same session alive, and a character the account does not have (one renamed or deleted
//       while the client still lists it): refused, and "Failed to get character: [...]" is a warning;
//   S3: no [error] line in Canary's log meanwhile (run it alone on server 2: any chat's [error] fails it).
// The test's session row is deleted at the end (and at the start, if a run stopped before).
//   tools\php\php.exe deploy\tests\em16_login_logs.php
declare(strict_types=1);
$R = dirname(__DIR__, 2);
require "$R/setup/tibia-protocol.php";

$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$failed++;
	}
}

$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
if ($pdo->query('SELECT DATABASE()')->fetchColumn() !== 'lunaris_test2') {
	fwrite(STDERR, "not server 2's database: nothing done\n");
	exit(2);
}

// server 2's log (deploy\tests\run.ps1 and the engine chats' starts write logs\server2\canary-<stamp>.log): what it
// gains from here on
$logs = array_filter(glob("$R/logs/server2/canary-*.log") ?: [], fn($f) => !str_ends_with($f, '.err.log'));
usort($logs, fn($a, $b) => filemtime($b) <=> filemtime($a));
$log = $logs[0] ?? '';
if ($log === '') {
	fwrite(STDERR, "no log of server 2 in logs\\server2\n");
	exit(2);
}
clearstatcache();
$from = filesize($log);
$newLines = function () use ($log, &$from): array {
	clearstatcache();
	$text = (string)file_get_contents($log, false, null, $from);
	return array_values(array_filter(preg_split('/\r?\n/', $text), fn($l) => $l !== ''));
};
$lineWith = fn(array $lines, string $needle) => array_values(array_filter($lines, fn($l) => str_contains($l, $needle)))[0] ?? '';

$account = (int)$pdo->query("SELECT `account_id` FROM `players` WHERE `name` = 'Bot Tester 3'")->fetchColumn();
$key = 'lunaris-m16-expired-session-key';
$session = hash('sha256', $key);
$drop = $pdo->prepare('DELETE FROM `account_sessions` WHERE `id` = ?');
$drop->execute([$session]);
$server2 = TibiaGameClient::keyPath("$R/server2");

try {
	// S1: a session no account has
	$c = new TibiaGameClient('127.0.0.1', 7272, $server2);
	$in = $c->loginWithSession('lunaris-m16-no-such-session-' . bin2hex(random_bytes(6)), 'Gold Tester');
	$c->close();
	check(!$in, 'S1: a game login with a session no account has is refused');
	usleep(500000);
	$lines = $newLines();
	$line = $lineWith($lines, "Couldn't load account (login from IP [127.0.0.1], key ");
	check($line !== '' && str_contains($line, '[warning]'), 'S1: Canary logs it as a warning: ' . ($line !== '' ? substr($line, 0, 140) : '(no line)'));

	// S2: an expired session of an account
	check($account > 0, "S2: Bot Tester 3's account ($account)");
	$pdo->prepare('INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)')->execute([$session, $account, time() - 60]);
	$c = new TibiaGameClient('127.0.0.1', 7272, $server2);
	$in = $c->loginWithSession($key, 'Gold Tester');
	$c->close();
	check(!$in, 'S2: a game login with an expired session is refused');
	usleep(500000);
	$lines = $newLines();
	$line = $lineWith($lines, "Session expired for account[$account]");
	check($line !== '' && str_contains($line, '[warning]'), 'S2: Canary logs it as a warning: ' . ($line !== '' ? substr($line, 0, 140) : '(no line)'));

	// S2b: a live session and a character the account does not have (renamed or deleted while the client still listed
	// it): refused, and "Failed to get character" (account_repository_db.cpp) is a warning
	$drop->execute([$session]);
	$pdo->prepare('INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)')->execute([$session, $account, time() + 600]);
	$c = new TibiaGameClient('127.0.0.1', 7272, $server2);
	$in = $c->loginWithSession($key, 'Lunaris Em Nobody');
	$c->close();
	check(!$in, 'S2b: a game login naming a character the account does not have is refused');
	usleep(500000);
	$lines = $newLines();
	$line = $lineWith($lines, "Failed to get character: [Lunaris Em Nobody] from account: [$account]");
	check($line !== '' && str_contains($line, '[warning]'), 'S2b: Canary logs it as a warning: ' . ($line !== '' ? substr($line, 0, 140) : '(no line)'));

	// S3: no [error] line meanwhile
	$errors = array_values(array_filter($lines, fn($l) => preg_match('/\[(error|critical)\]/', $l) === 1));
	// (no bracketed level in this line's own words: the engine suite reads this output and fails on one)
	check(!$errors, 'S3: no error or critical line in Canary\'s log meanwhile (' . count($errors) . ($errors ? ': ' . substr($errors[0], 0, 140) : '') . ')');
} finally {
	$drop->execute([$session]);
	check((int)$pdo->query("SELECT COUNT(*) FROM `account_sessions` WHERE `id` = " . $pdo->quote($session))->fetchColumn() === 0, "the test's session row is gone");
}
exit($failed ? 1 : 0);
