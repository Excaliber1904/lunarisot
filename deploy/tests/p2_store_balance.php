<?php
/**
 * Lunari bought on the website while the character is online, with the in-game store open (owner report 2026-09-28:
 * the coins showed up but the store would not buy anything). Plays the 15.11 client at the protocol level:
 *   1. "Bot Tester 10" logs in and opens the store (the client learns its balance, 0)
 *   2. a Stripe sandbox purchase on the website (p2_payments.php pay stripe) adds 790 Lunari
 *   3. within about 20 s the game sends the new balance to the client (0xDF) and says the Lunari arrived
 *      (data/scripts/globalevents/tibiaot_store_balance.lua)
 *   4. the client buys a Prey Wildcard with the real buy packet (0xFC) and the server confirms (0xFE)
 * Needs Canary, the website and the payment mock (run through deploy\tests\p2_payments.ps1).
 */
declare(strict_types=1);
$root = dirname(__DIR__, 2);
require $root . '/setup/tibia-protocol.php';

$passed = 0;
$failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? '  ok   ' : '  FAIL ') . $what . PHP_EOL;
}

/** @return array{coins: int, transferable: int}|null the last coin balance (0xDF) in a message */
function balanceIn(string $m): ?array
{
	$found = null;
	$offset = 0;
	while (($pos = strpos($m, "\xDF\x01", $offset)) !== false && strlen($m) >= $pos + 14) {
		$v = unpack('V2', substr($m, $pos + 2, 8));
		$found = ['coins' => $v[1], 'transferable' => $v[2]];
		$offset = $pos + 1;
	}
	return $found;
}

/** Reads until $until returns true for a message (answering pings), or the time is up. */
function waitFor(TibiaGameClient $c, float $seconds, callable $until): ?string
{
	$end = microtime(true) + $seconds;
	while (microtime(true) < $end) {
		$m = $c->readMessage(0.5);
		if ($m === null) {
			continue;
		}
		if ($m === "\x1D") {
			$c->pingBack();
			continue;
		}
		if ($until($m)) {
			return $m;
		}
	}
	return null;
}

$lua = file_get_contents($root . '/server/config.lua');
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=canary', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$db->exec("UPDATE players SET prey_wildcard = 0 WHERE name = 'Bot Tester 10'");
$coins = (int)$db->query('SELECT coins FROM accounts WHERE id = 110')->fetchColumn();

preg_match('/password: (\S+)/', file_get_contents($root . '/setup/bot-accounts.local.sql'), $pw);
$client = new TibiaGameClient('127.0.0.1', 7172, TibiaGameClient::keyPath($root . '/server'));
if (!$client->login('@bot10', $pw[1], 'Bot Tester 10')) {
	exit("login failed\n");
}
$client->drain();

$client->send("\xFA"); // open the store
$m = waitFor($client, 3, fn($m) => balanceIn($m) !== null);
check($m !== null && balanceIn($m)['coins'] === $coins, "the store opens with the balance {$coins}");

// the offer list tells the client which coins pay for each offer (offer id u32, count u16, price u32, coin type u8):
// Canary sent 1 (transferable only) for every offer, so the client refused non-transferable coins itself
$client->send("\xFB\x02" . pack('v', strlen('Useful Things')) . 'Useful Things'); // open the category
$wildcard = pack('V', 1) . pack('v', 1) . pack('V', 10); // offer 1: one Prey Wildcard for 10 coins
$m = waitFor($client, 3, fn($m) => str_contains($m, $wildcard));
$coinType = $m === null ? null : ord($m[strpos($m, $wildcard) + strlen($wildcard)]);
check($coinType === 0, 'the client is told the Prey Wildcard takes any Tibia Coins (coin type ' . var_export($coinType, true) . ', 1 = transferable only)');

// the website purchase, while the character is online with the store open
passthru('"' . PHP_BINARY . '" "' . __DIR__ . '/p2_payments.php" pay stripe', $exit);
check($exit === 0, 'Stripe sandbox purchase on the website (+790 Lunari)');

$announced = false;
$m = waitFor($client, 35, function ($m) use ($coins, &$announced) {
	$announced = $announced || str_contains($m, '790 Lunari arrived from the website');
	return (balanceIn($m)['coins'] ?? -1) === $coins + 790;
});
check($m !== null, 'the client gets the new balance (' . ($coins + 790) . ') without reopening the store');
if (!$announced) {
	waitFor($client, 2, function ($m) use (&$announced) {
		$announced = $announced || str_contains($m, '790 Lunari arrived from the website');
		return $announced;
	});
}
check($announced, 'the character is told "790 Lunari arrived from the website"');

$client->send("\xFC" . pack('V', 1) . "\x00"); // buy offer 1: one Prey Wildcard, 10 coins
$m = waitFor($client, 5, fn($m) => str_contains($m, 'You have purchased Prey Wildcard') || $m[0] === "\xE0");
check($m !== null && str_contains($m, 'You have purchased Prey Wildcard'), 'the real buy packet spends the website Lunari: ' . ($m === null ? 'no answer' : preg_replace('/[^\x20-\x7E]+/', ' ', substr($m, 1, 80))));
check((int)$db->query('SELECT coins FROM accounts WHERE id = 110')->fetchColumn() === $coins + 780, 'balance after the purchase: ' . ($coins + 780));

$client->logout();
$client->close();
echo "{$passed} passed, {$failed} failed\n";
exit($failed > 0 ? 1 : 0);
