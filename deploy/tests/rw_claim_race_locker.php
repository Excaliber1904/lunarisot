<?php
/**
 * The second connection of deploy/tests/rw_claim_race.lua (the reward wall chat, 2026-10-07; CLAUDE.md section 4, races):
 * waits for the game test's signal ("ready:<player id>" in tibiaot_test_signal, row 'rwclaim'), then holds that
 * player's player_storage rows (SELECT ... FOR UPDATE in an open transaction), says "locked", watches PROCESSLIST for the
 * game's own save statement on that player waiting behind the lock, commits after 1.5 s and says "released:<1 if it saw
 * the save wait, else 0>". Then waits for "done". Server 2's database (server2\config.lua). Started by
 * deploy\tests\rw_claim_race.ps1.
 */
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$config = (string)file_get_contents($root . '/server2/config.lua');
$get = static function (string $key) use ($config): string {
	return preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $m) ? $m[1] : '';
};
$dsn = 'mysql:host=127.0.0.1;dbname=' . $get('mysqlDatabase');
$connect = static fn(): PDO => new PDO($dsn, $get('mysqlUser'), $get('mysqlPass'), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$locker = $connect(); // the transaction that holds the rows
$signals = $connect(); // autocommit: what the game test reads, and PROCESSLIST

$read = static function () use ($signals): string {
	try {
		return (string)$signals->query("SELECT `value` FROM `tibiaot_test_signal` WHERE `name` = 'rwclaim'")->fetchColumn();
	} catch (PDOException) {
		return '';
	}
};
$say = static function (string $value) use ($signals): void {
	$signals->prepare("UPDATE `tibiaot_test_signal` SET `value` = ? WHERE `name` = 'rwclaim'")->execute([$value]);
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

$ready = $waitFor('ready:', 120);
if ($ready === null) {
	echo "locker: no ready signal from the game test\n";
	exit(1);
}
$player = (int)substr($ready, strlen('ready:'));
$lockerId = (int)$locker->query('SELECT CONNECTION_ID()')->fetchColumn();
$locker->beginTransaction();
$rows = $locker->query("SELECT COUNT(*) FROM (SELECT `key` FROM `player_storage` WHERE `player_id` = {$player} FOR UPDATE) AS `held`")->fetchColumn();
$say('locked');
$lockedAt = microtime(true);
$sawWait = 0;
$waiting = '';
while (microtime(true) - $lockedAt < 1.5) {
	$q = $signals->prepare("SELECT `INFO`, `TIME_MS` FROM `information_schema`.`PROCESSLIST` WHERE `ID` <> ? AND `ID` <> CONNECTION_ID() AND `INFO` LIKE ? AND `TIME_MS` > 0");
	$q->execute([$lockerId, '%player_storage%' . $player . '%']);
	foreach ($q->fetchAll(PDO::FETCH_NUM) as [$info, $ms]) {
		$sawWait = 1;
		$waiting = substr((string)$info, 0, 80) . ' (' . (int)$ms . ' ms)';
	}
	usleep(20000);
}
$locker->commit();
$say('released:' . $sawWait);
echo "locker: held {$rows} storage rows of player {$player} for 1.5 s; the game's save waited behind them: " . ($sawWait ? "yes, {$waiting}" : 'no') . "\n";
$end = microtime(true) + 60;
while (microtime(true) < $end && !in_array($read(), ['done', ''], true)) {
	usleep(50000);
}
echo "locker: done\n";
