<?php
// The quality backlog chat (2026-10-15, part A): the throwaway database of deploy/tests/qb_rent_crash.ps1,
// `test_lunaris_rent_<run>` (MariaDB lets every user make databases named test_*; one per run). Server 2's tables
// (lunaris_test2) without their rows and its server_config rows (the database version: Canary runs no migration), then
// one account, two characters made from Bot Tester 3's row (no password, an empty bank but the test's) and two houses
// from server 2's list, each owned by one of them. Server 2's database itself is only read.
//   make <db>                         the database, prints "ids <account> <p1> <p2> <p3> <h1> <h2> <h3> <h4>"
//   due <db> <h1>                     the house's rent row (if the table is there) due now
//   owner <db> <house> <player>       the house's owner in the houses row (a transfer applied at a start)
//   inactive <db> <p2>                the character last seen 8 days ago
//   lock <db> <p1>                    the "website": holds the character's row, waits until the game's charge waits
//                                     for it (PROCESSLIST), then adds 777 gold and commits; prints SEEN or NOT SEEN
//   state <db> <p1> <p2> <p3> <h1> <h2>   the balances, the rent rows, the second character's inbox coins, owners
//   drop <db>
//   tools\php\php.exe deploy\tests\qb_rent_crash_db.php <command> test_lunaris_rent_<run> [...]
declare(strict_types=1);

$R = dirname(__DIR__, 2);
[$cmd, $db] = [$argv[1] ?? '', $argv[2] ?? ''];
$args = array_map('intval', array_slice($argv, 3));
if (!preg_match('/^test_lunaris_rent_\w{1,20}$/', $db)) {
	fwrite(STDERR, "usage: qb_rent_crash_db.php make|due|inactive|lock|state|drop test_lunaris_rent_<run> [...]\n");
	exit(2);
}
$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$connect = fn() => new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$pdo = $connect();
if ($pdo->query('SELECT DATABASE()')->fetchColumn() !== 'lunaris_test2') {
	fwrite(STDERR, "not server 2's database: nothing done\n");
	exit(2);
}
$hasRentTable = fn(): bool => (bool)$pdo->query("SELECT COUNT(*) FROM `information_schema`.`TABLES` WHERE `TABLE_SCHEMA` = " . $pdo->quote($db) . " AND `TABLE_NAME` = 'lunaris_house_rent'")->fetchColumn();
const COIN = 3043; // the crystal coins the probe puts on the second house's floor

switch ($cmd) {
	case 'make':
		$pdo->exec("DROP DATABASE IF EXISTS `$db`"); // (left by a run that stopped before its end)
		$pdo->exec("CREATE DATABASE `$db` CHARACTER SET utf8mb4");
		$tables = $pdo->query("SELECT `TABLE_NAME` FROM `information_schema`.`TABLES` WHERE `TABLE_SCHEMA` = 'lunaris_test2' AND `TABLE_TYPE` = 'BASE TABLE'")->fetchAll(PDO::FETCH_COLUMN);
		foreach ($tables as $table) {
			if (!preg_match('/^\w+$/', $table)) {
				throw new RuntimeException("unexpected table name in lunaris_test2: $table");
			}
			if ($table === 'lunaris_house_rent') {
				continue; // (the file under test makes it, or not)
			}
			$pdo->exec("CREATE TABLE `$db`.`$table` LIKE `lunaris_test2`.`$table`");
		}
		$pdo->exec("INSERT INTO `$db`.`server_config` SELECT * FROM `lunaris_test2`.`server_config`");
		$source = $pdo->query("SELECT `id`, `account_id` FROM `lunaris_test2`.`players` WHERE `name` = 'Bot Tester 3'")->fetch();
		if (!$source) {
			throw new RuntimeException('Bot Tester 3 is missing on server 2');
		}
		// the account: its row with no password and nothing to log in with
		$acols = array_column($pdo->query("SHOW COLUMNS FROM `lunaris_test2`.`accounts`")->fetchAll(), 'Field');
		$aexpr = array_map(fn($c) => match ($c) { 'name' => "'qbrenttest'", 'email' => "'qbrent@test.invalid'", 'password' => "''", default => "`$c`" }, $acols);
		$pdo->exec("INSERT INTO `$db`.`accounts` (`" . implode('`, `', $acols) . "`) SELECT " . implode(', ', $aexpr) . " FROM `lunaris_test2`.`accounts` WHERE `id` = " . (int)$source['account_id']);
		$pcols = array_values(array_filter(array_column($pdo->query("SHOW COLUMNS FROM `lunaris_test2`.`players`")->fetchAll(), 'Field'), fn($c) => $c !== 'id'));
		$ids = [];
		foreach (['Rent Tester One', 'Rent Tester Two', 'Rent Tester Three'] as $name) {
			$pexpr = array_map(fn($c) => match ($c) { 'name' => $pdo->quote($name), 'balance' => '1000000', 'lastlogin' => 'UNIX_TIMESTAMP() - 86400', 'lastlogout' => 'UNIX_TIMESTAMP() - 86400', 'deletion' => '0', default => "`$c`" }, $pcols);
			$pdo->exec("INSERT INTO `$db`.`players` (`" . implode('`, `', $pcols) . "`) SELECT " . implode(', ', $pexpr) . " FROM `lunaris_test2`.`players` WHERE `id` = " . (int)$source['id']);
			$ids[] = (int)$pdo->query("SELECT `id` FROM `$db`.`players` WHERE `name` = " . $pdo->quote($name))->fetchColumn();
		}
		// two houses of the main map (the first two of its house list that are not halls), each owned by one of them
		$xml = (string)file_get_contents("$R/server/data-otservbr-global/world/otservbr-house.xml");
		$houses = [];
		preg_match_all('/<house [^>]+>/', $xml, $tags);
		foreach ($tags[0] as $tag) {
			preg_match('/houseid="(\d+)"/', $tag, $hid);
			preg_match('/name="([^"]*)"/', $tag, $hname);
			preg_match('/size="(\d+)"/', $tag, $hsize);
			preg_match('/townid="(\d+)"/', $tag, $htown);
			if ($hid && (int)($hsize[1] ?? 0) > 4 && stripos($hname[1] ?? '', 'hall') === false) {
				$houses[] = [(int)$hid[1], (int)($htown[1] ?? 0), (int)$hsize[1]];
			}
			if (count($houses) === 4) {
				break;
			}
		}
		if (count($houses) !== 4) {
			throw new RuntimeException('the main map lists fewer than four houses');
		}
		// h1 the first character's, h2 the second's, h3 the first's (transferred to the third after A), h4 nobody's (the
		// third's after A, its state carried over from the key-value store)
		foreach ([0 => $ids[0], 1 => $ids[1], 2 => $ids[0], 3 => 0] as $i => $owner) {
			[$hid, $town, $size] = $houses[$i];
			$state = $owner > 0 ? 2 : 0;
			$pdo->exec("INSERT INTO `$db`.`houses` (`id`, `owner`, `new_owner`, `paid`, `warnings`, `name`, `rent`, `town_id`, `size`, `beds`, `state`) VALUES ($hid, $owner, -1, 0, 0, 'Rent Test House', 0, $town, $size, 0, $state)");
		}
		printf("ids %d %d %d %d %d %d %d %d\n", (int)$source['account_id'], $ids[0], $ids[1], $ids[2], $houses[0][0], $houses[1][0], $houses[2][0], $houses[3][0]);
		break;
	case 'due':
		if ($hasRentTable()) {
			$n = $pdo->exec("UPDATE `$db`.`lunaris_house_rent` SET `paid_until` = UNIX_TIMESTAMP() - 1 WHERE `house_id` = " . $args[0]);
			echo "rent row due: $n\n";
		} else {
			echo "no rent table (the file keeps its state elsewhere)\n";
		}
		break;
	case 'owner':
		// (as a transfer or an auction applied at the start: the houses row's owner)
		$pdo->exec("UPDATE `$db`.`houses` SET `owner` = {$args[1]}, `state` = 2 WHERE `id` = {$args[0]}");
		echo "house {$args[0]} owned by {$args[1]}\n";
		break;
	case 'inactive':
		$pdo->exec("UPDATE `$db`.`players` SET `lastlogin` = UNIX_TIMESTAMP() - 8 * 86400 WHERE `id` = " . $args[0]);
		echo "last login 8 days ago\n";
		break;
	case 'lock':
		// The row stays held until the game's charge waits for it. Any other statement of the game that waits (the
		// start-up's own UPDATEs and DELETEs over every character) is let through: the row is let go and taken again.
		$website = $connect();
		$website->exec("USE `$db`");
		$mine = [(int)$website->query('SELECT CONNECTION_ID()')->fetchColumn(), (int)$pdo->query('SELECT CONNECTION_ID()')->fetchColumn()];
		$take = function () use ($website, $args): void {
			$website->beginTransaction();
			$website->query("SELECT `balance` FROM `players` WHERE `id` = {$args[0]} FOR UPDATE")->fetchColumn();
		};
		$take();
		echo "locked " . date('H:i:s') . "\n";
		$seen = false;
		$letThrough = 0;
		$waiting = []; // statement text => polls in a row it was there
		$end = microtime(true) + 240;
		while (microtime(true) < $end && !$seen) {
			$now = [];
			foreach ($pdo->query("SELECT `ID`, `INFO` FROM `information_schema`.`PROCESSLIST` WHERE `DB` = " . $pdo->quote($db) . " AND `INFO` IS NOT NULL AND `COMMAND` = 'Query'")->fetchAll() as $row) {
				if (in_array((int)$row['ID'], $mine, true)) {
					continue;
				}
				$info = (string)$row['INFO'];
				if (str_contains($info, '`balance` - ')) {
					$seen = true;
					break;
				}
				$now[$info] = ($waiting[$info] ?? 0) + 1;
			}
			$waiting = $now;
			if (!$seen && max([0, ...array_values($waiting)]) >= 3) {
				$website->commit(); // (a statement that waited 0.3 s for the row: let it through)
				$letThrough++;
				usleep(200000);
				$take();
				$waiting = [];
			}
			usleep(100000);
		}
		usleep(1500000); // (the charge waits a little longer, as behind a real website request)
		$website->exec("UPDATE `players` SET `balance` = `balance` + 777 WHERE `id` = {$args[0]}");
		$website->commit();
		echo ($seen ? 'SEEN' : 'NOT SEEN') . " the game's charge waiting for the row ($letThrough other statement(s) let through); +777 committed " . date('H:i:s') . "\n";
		break;
	case 'state':
		[$p1, $p2, $p3, $h1, $h2] = $args;
		$bal = fn(int $id) => (int)$pdo->query("SELECT `balance` FROM `$db`.`players` WHERE `id` = $id")->fetchColumn();
		$owner = fn(int $id) => (int)$pdo->query("SELECT `owner` FROM `$db`.`houses` WHERE `id` = $id")->fetchColumn();
		$coins = (int)$pdo->query("SELECT COALESCE(SUM(`count`), 0) FROM `$db`.`player_inboxitems` WHERE `player_id` = $p2 AND `itemtype` = " . COIN)->fetchColumn();
		$rent = [];
		if ($hasRentTable()) {
			foreach ($pdo->query("SELECT `house_id`, `owner`, `paid_until` - UNIX_TIMESTAMP() AS `left`, `warnings` FROM `$db`.`lunaris_house_rent` ORDER BY `house_id`")->fetchAll() as $r) {
				$rent[] = "$r[house_id]:owner $r[owner],left $r[left]s,warnings $r[warnings]";
			}
		}
		printf("state p1_balance=%d p2_balance=%d p3_balance=%d h1_owner=%d h2_owner=%d p2_inbox_coins=%d rent=[%s]\n", $bal($p1), $bal($p2), $bal($p3), $owner($h1), $owner($h2), $coins, implode('; ', $rent));
		break;
	case 'drop':
		$pdo->exec("DROP DATABASE IF EXISTS `$db`");
		echo "dropped $db\n";
		break;
	default:
		fwrite(STDERR, "usage: qb_rent_crash_db.php make|due|inactive|lock|state|drop test_lunaris_rent_<run> [...]\n");
		exit(2);
}
