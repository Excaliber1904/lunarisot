<?php
/**
 * The "website" half of deploy/tests/p2_coins_one_step.lua (Astra 02 X-01): waits for the game test's signal
 * ("ready<round>:<account id>" in tibiaot_test_signal), then adds 100 Lunari to that account in a transaction it keeps
 * open for 1.5 s (as Payments::processEvent holds its transaction while it credits), says "locked<round>" on a second
 * connection, and commits. Two rounds, then it waits for "done". Started by deploy\tests\p2_coins_one_step.ps1.
 */
declare(strict_types=1);
$root = dirname(__DIR__, 2);
// (argument 1 = the server, 1 or 2: R1, 2026-10-16; server 2's database is lunaris_test2, its config.lua names it)
$config = (string)file_get_contents($root . (($argv[1] ?? '1') === '2' ? '/server2/config.lua' : '/server/config.lua'));
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $config, $m);
preg_match('/^mysqlDatabase\s*=\s*"([^"]*)"/m', $config, $d);
$connect = static fn(): PDO => new PDO('mysql:host=127.0.0.1;dbname=' . ($d[1] ?? 'canary'), 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$website = $connect(); // the transaction
$signals = $connect(); // autocommit: what the game test reads

$read = static function () use ($signals): string {
	try {
		return (string)$signals->query("SELECT `value` FROM `tibiaot_test_signal` WHERE `name` = 'coins'")->fetchColumn();
	} catch (PDOException) {
		return ''; // the table is not there yet
	}
};
$waitFor = static function (string $prefix, float $seconds) use ($read): ?string {
	$end = microtime(true) + $seconds;
	while (microtime(true) < $end) {
		$value = $read();
		if (str_starts_with($value, $prefix)) {
			return $value;
		}
		usleep(50000);
	}
	return null;
};

foreach ([1, 2] as $round) {
	$ready = $waitFor("ready{$round}:", 90);
	if ($ready === null) {
		echo "locker: no ready{$round} signal from the game test\n";
		exit(1);
	}
	$account = (int)substr($ready, strlen("ready{$round}:"));
	$website->beginTransaction();
	$website->exec("UPDATE `accounts` SET `coins` = `coins` + 100 WHERE `id` = {$account}");
	$signals->exec("UPDATE `tibiaot_test_signal` SET `value` = 'locked{$round}' WHERE `name` = 'coins'");
	usleep(1500000);
	$website->commit();
	echo "locker: round {$round}, +100 Lunari to account {$account} committed after 1.5 s\n";
}
// the test says "done" and drops its table right after, so a table that is gone counts as done too
$end = microtime(true) + 30;
while (microtime(true) < $end && !in_array($read(), ['done', ''], true)) {
	usleep(50000);
}
echo "locker: done\n";
