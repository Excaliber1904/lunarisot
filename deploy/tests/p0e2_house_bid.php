<?php
// P0-E2 (2026-10-05), D5 / `i06-house-bid-checks`: a house bid the server refuses stops there, and only a guild leader
// bids on a guildhall. Bot Tester 9 (a level 8 knight without a guild, its account without a bid) gets 100,000 gold in
// the bank (to pass the money check) and bids on the free Marble Guildhall (house 2877, client id 30701) through the
// Cyclopedia's packet (0xAD, type 1), as the client does. Wanted: one auction answer with the error "Guildhall" (6) and
// nothing else; the bank untouched after the logout save. Before i06 a player without a guild passed the guildhall
// check, and any refused bid was refused and then placed all the same. The balance is put back at the end.
//   tools\php\php.exe deploy\tests\p0e2_house_bid.php        (server 2; run.ps1 not running there; Bot Tester 9 offline)
declare(strict_types=1);
require dirname(__DIR__, 2) . '/setup/tibia-protocol.php';

$R = dirname(__DIR__, 2);
$HOUSE_ID = 2877;
$CLIENT_ID = 30701;
$BID = 100000;
$NAME = 'Bot Tester 9';

$cfg = file_get_contents("$R/server2/config.lua");
$get = fn($k) => preg_match('/^' . $k . '\s*=\s*"?([^"\r\n]*)"?/m', $cfg, $m) ? trim($m[1]) : '';
$pdo = new PDO('mysql:host=' . $get('mysqlHost') . ';port=' . ($get('mysqlPort') ?: 3306) . ';dbname=' . $get('mysqlDatabase'), $get('mysqlUser'), $get('mysqlPass'));
$pass = 0;
$fail = 0;
function check(bool $ok, string $text): void
{
	global $pass, $fail;
	$ok ? $pass++ : $fail++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
}

$row = $pdo->query("SELECT p.id, p.balance, p.account_id, (SELECT COUNT(*) FROM players_online o WHERE o.player_id = p.id) AS online, (SELECT COUNT(*) FROM guild_membership g WHERE g.player_id = p.id) AS guilds, a.house_bid_id FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = " . $pdo->quote($NAME))->fetch(PDO::FETCH_ASSOC);
$house = $pdo->query("SELECT owner, bidder, highest_bid, internal_bid FROM houses WHERE id = $HOUSE_ID")->fetch(PDO::FETCH_ASSOC);
if (!$row || $row['online'] != 0 || $row['guilds'] != 0 || $row['house_bid_id'] != 0 || !$house || $house['owner'] != 0 || $house['bidder'] != 0) {
	echo "FAIL setup: $NAME must be offline, without a guild and a bid; the Marble Guildhall free (" . json_encode([$row, $house]) . ")\n";
	exit(1);
}
$oldBalance = (int)$row['balance'];
$pdo->exec("UPDATE players SET balance = $BID WHERE id = " . (int)$row['id']);

$botPassword = preg_match('/password: (\S+)/', file_get_contents("$R/setup/bot-accounts.local.sql"), $m) ? $m[1] : '';
$client = new TibiaGameClient('127.0.0.1', 7272, TibiaGameClient::keyPath("$R/server"), 'http://127.0.0.1:8188/login');
$answers = [];
try {
	check($client->login('@bot9', $botPassword, $NAME), "$NAME logged in on server 2");
	$until = microtime(true) + 3;
	while (microtime(true) < $until) {
		$client->readMessage(0.5);
	}
	$client->send("\xAD\x01" . pack('V', $CLIENT_ID) . pack('P', $BID));
	$needle = "\xC3" . pack('V', $CLIENT_ID) . "\x01";
	$until = microtime(true) + 4;
	while (microtime(true) < $until) {
		$msg = $client->readMessage(0.5);
		if ($msg === null) {
			continue;
		}
		for ($at = strpos($msg, $needle); $at !== false; $at = strpos($msg, $needle, $at + 1)) {
			$next = ord($msg[$at + 6] ?? "\xFF");
			$answers[] = $next === 0 ? 'success ' . ord($msg[$at + 7] ?? "\xFF") : 'error ' . $next;
		}
	}
	$client->logout();
	sleep(2);
} finally {
	$client->close();
}
echo "auction answers: " . (implode(', ', $answers) ?: 'none') . "\n";
check($answers === ['error 6'], 'one answer, the error "only guild leaders can bid on a guildhall" (6), no success after it');
sleep(2);
$after = $pdo->query("SELECT p.balance, (SELECT COUNT(*) FROM players_online o WHERE o.player_id = p.id) AS online, a.house_bid_id FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.id = " . (int)$row['id'])->fetch(PDO::FETCH_ASSOC);
check($after['online'] == 0 && (int)$after['balance'] === $BID && (int)$after['house_bid_id'] === 0, "after the logout save: bank $after[balance] (no bid paid), the account holds no bid ($after[house_bid_id])");
$pdo->exec("UPDATE players SET balance = $oldBalance WHERE id = " . (int)$row['id']);
$back = (int)$pdo->query('SELECT balance FROM players WHERE id = ' . (int)$row['id'])->fetchColumn();
check($back === $oldBalance, "the bank balance is back to $oldBalance");
echo "DONE $pass passed, $fail failed\n";
exit($fail === 0 ? 0 : 1);
