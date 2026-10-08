<?php
// The Lunaris Client's "daily reward ready" list (the login server's Lunaris block, `dailyrewardready`) against the
// game's rule (the reward wall chat, 2026-10-07; owner D98 (2)): a character's reward is taken while its mark (storage
// 13412) is at or after the reward day's start, the scheduled server save by the clock
// (data/modules/scripts/daily_reward/daily_reward.lua, DailyReward.isRewardTaken). The list compared the mark with the
// later of that and the time the save stored (global storage 14110, five minutes after the scheduled one), so every
// character that had claimed showed as ready after the 06:05 save.
// A throwaway account (made here, deleted at the end with its characters, storages and sessions) with five throwaway
// characters that never enter the game: no mark, yesterday's start, a second before today's start, today's start (the
// game's mark), and 06:05:07 (a mark of the rule before). The day's start is worked out by MariaDB in this machine's
// time zone, apart from the login server and the game. 14110 is not touched. The login server's log from the test's
// start is part of the test: no error line, nothing secret.
// Prints PASS/FAIL; exit 1 on a failure.
//   tools\php\php.exe deploy\tests\rw_login_ready.php            (the login server on 8088, its log in login-server\logs)
//   another one (a test copy): set TIBIAOT_LOGIN_URL=http://127.0.0.1:8288/login and TIBIAOT_LOGIN_LOG=<its log> first
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$url = (string)getenv('TIBIAOT_LOGIN_URL') ?: 'http://127.0.0.1:8088/login';
$logFile = (string)getenv('TIBIAOT_LOGIN_LOG') ?: "$root/login-server/logs/login-server.txt";
clearstatcache();
$logFrom = is_file($logFile) ? (int)filesize($logFile) : 0;
$failed = 0;
$checks = 0;
function check(bool $ok, string $text): bool
{
	global $failed, $checks;
	$checks++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
	return $ok;
}
$lua = (string)file_get_contents("$root/server/config.lua");
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$saveTime = preg_match('/^globalServerSaveTime\s*=\s*"(\d{1,2}:\d{2}(?::\d{2})?)"/m', $lua, $sm) ? $sm[1] : '06:00:00';
if (substr_count($saveTime, ':') === 1) {
	$saveTime .= ':00';
}

// the reward day's start: today's save by the clock, or yesterday's while today's is ahead
$q = $db->prepare('SELECT UNIX_TIMESTAMP(IF(NOW() >= TIMESTAMP(CURDATE(), ?), TIMESTAMP(CURDATE(), ?), TIMESTAMP(CURDATE() - INTERVAL 1 DAY, ?))) AS s, @@session.time_zone AS zone');
$q->execute([$saveTime, $saveTime, $saveTime]);
$row = $q->fetch();
$start = (int)$row['s'];
check($start > time() - 25 * 3600 && $start <= time(), "the day began at the save time ($saveTime) within the last 25 hours (MariaDB's zone: {$row['zone']})");
$stored = $db->query('SELECT `value` FROM `global_storage` WHERE `key` = 14110')->fetchColumn();
echo '(the stored save time, 14110, is ' . ($stored === false ? 'not set' : ((int)$stored - $start) . ' s after the day\'s start') . ")\n";

// the throwaway account and its characters
$tag = '';
for ($i = 0; $i < 5; $i++) {
	$tag .= chr(random_int(97, 122));
}
$email = "rwready-$tag@lunarisot.invalid";
$password = 'T' . bin2hex(random_bytes(10));
$db->prepare('INSERT INTO accounts (name, password, email, creation) VALUES (?, ?, ?, UNIX_TIMESTAMP())')->execute(["rwready$tag", sha1($password), $email]);
$accountId = (int)$db->lastInsertId();
$Tag = ucfirst($tag);
$cases = [
	// name => [the mark or null, ready?, what it is]
	"Rwready $Tag Nomark" => [null, true, 'no claim yet'],
	"Rwready $Tag Yesterday" => [$start - 86400, true, "yesterday's claim (yesterday's start)"],
	"Rwready $Tag Justbefore" => [$start - 1, true, 'a mark a second before the day\'s start'],
	"Rwready $Tag Today" => [$start, false, "today's claim (the game's mark: the day's start)"],
	"Rwready $Tag Oldmark" => [$start + 307, false, "today's claim under the rule before (the save's stored time, 06:05:07)"],
];
$ids = [];
try {
	foreach ($cases as $name => [$mark]) {
		$db->prepare('INSERT INTO `players` (`name`, `account_id`, `conditions`) VALUES (?, ?, ?)')->execute([$name, $accountId, '']);
		$ids[$name] = (int)$db->lastInsertId();
		if ($mark !== null) {
			$db->prepare('INSERT INTO `player_storage` (`player_id`, `key`, `value`) VALUES (?, 13412, ?)')->execute([$ids[$name], $mark]);
		}
	}
	$ctx = stream_context_create(['http' => ['method' => 'POST', 'timeout' => 30, 'ignore_errors' => true,
		'header' => "Content-Type: application/json\r\n",
		'content' => json_encode(['type' => 'login', 'email' => $email, 'password' => $password, 'client' => 'lunaris'])]]);
	$answer = json_decode((string)@file_get_contents($url, false, $ctx), true);
	$ready = is_array($answer) ? ($answer['lunaris']['dailyrewardready'] ?? null) : null;
	if (check(is_array($ready), 'the Lunaris Client\'s login answer has its daily reward list (' . (is_array($answer) ? 'error ' . json_encode($answer['errorCode'] ?? null) : 'no answer') . ')')) {
		foreach ($cases as $name => [, $want, $what]) {
			$listed = in_array($name, $ready, true);
			check($listed === $want, ($want ? 'ready: ' : 'not ready: ') . $what . ($listed === $want ? '' : ($listed ? ' (listed as ready)' : ' (not listed)')));
		}
		check(count($ready) === 3, 'the list has the three ready characters and no other (' . count($ready) . ')');
	}
} finally {
	if ($ids) {
		$in = implode(',', $ids);
		$db->exec("DELETE FROM player_storage WHERE player_id IN ($in)");
		$db->exec("DELETE FROM players WHERE id IN ($in) AND account_id = $accountId");
	}
	$db->exec("DELETE FROM account_sessions WHERE account_id = $accountId");
	$db->exec("DELETE FROM lunaris_login_tokens WHERE account_id = $accountId");
	$db->exec("DELETE FROM accounts WHERE id = $accountId");
}
$left = (int)$db->query("SELECT (SELECT COUNT(*) FROM players WHERE account_id = $accountId) + (SELECT COUNT(*) FROM accounts WHERE id = $accountId) + (SELECT COUNT(*) FROM account_sessions WHERE account_id = $accountId)")->fetchColumn();
check($left === 0, 'the throwaway account is gone, its characters and sessions with it');

// the login server's log since the start: no error line, nothing secret
usleep(300000);
clearstatcache();
$log = is_file($logFile) ? (string)file_get_contents($logFile, false, null, $logFrom) : '';
check(is_file($logFile), "the login server's log is read ($logFile)");
$errorLines = array_filter(explode("\n", $log), static fn(string $l): bool => preg_match('/\[ERRO\]|\[ERROR\]|level=error/i', $l) === 1);
check(count($errorLines) === 0, 'no error line in the login server\'s log (' . count($errorLines) . ')');
check(!str_contains($log, $email) && !str_contains($log, $password), 'the log holds no e-mail or password');
// (every check ran: a list that never came would skip the characters' checks)
check($checks === 12, "all 13 checks ran ($checks before this one)");
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
