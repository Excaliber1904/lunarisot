<?php
// The throwaway testers of engine chat M's runners (2026-10-14): "Gold Tester" (deploy/tests/em_gold.ps1, on Bot Tester
// 3's test account) and "Trade Tester" (deploy/tests/em_trade.ps1, on Bot Tester 4's), level-25 knights made from their
// bot's players row with no items and an empty bank (the test gives each what its cases need), and removed again with
// everything that belongs to them: the players row, whose tables follow it by their foreign keys, and the kv_store
// keys, which have none (lesson L06; the runners remove them through the engine first, em_tester_keys.lua). The same as
// playtest chat C's deploy/tests/eq_tester.php, with their own names, so they never meet. Only these two names; only a
// test server's test accounts; never run while the character is online.
//   tools\php\php.exe deploy\tests\em_tester.php [--server=2] [--name="Trade Tester"] make|remove
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$server = 1;
$mode = '';
$name = 'Gold Tester';
foreach (array_slice($argv, 1) as $a) {
	if (preg_match('/^--server=([12])$/', $a, $sm)) {
		$server = (int)$sm[1];
	} elseif (preg_match('/^--name=(.+)$/', $a, $nm)) {
		$name = $nm[1];
	} else {
		$mode = $a;
	}
}
// (the bot whose account and row each tester is made from)
$SOURCES = ['Gold Tester' => 'Bot Tester 3', 'Trade Tester' => 'Bot Tester 4'];
if (!in_array($mode, ['make', 'remove'], true) || !isset($SOURCES[$name])) {
	fwrite(STDERR, "usage: em_tester.php [--server=2] [--name=\"Gold Tester\"|\"Trade Tester\"] make|remove\n");
	exit(2);
}
$config = (string)file_get_contents($server === 2 ? "$R/server2/config.lua" : "$R/server/config.lua");
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $config, $m);
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);

define('NAME', $name);
define('SOURCE', $SOURCES[$name]);

function one(PDO $pdo, string $sql, array $args = []): ?array
{
	$q = $pdo->prepare($sql);
	$q->execute($args);
	$row = $q->fetch();
	return $row === false ? null : $row;
}

function remove(PDO $pdo): int
{
	$row = one($pdo, 'SELECT `id` FROM `players` WHERE `name` = ?', [NAME]);
	if (!$row) {
		return 0;
	}
	$id = (int)$row['id'];
	if (one($pdo, 'SELECT 1 FROM `players_online` WHERE `player_id` = ?', [$id])) {
		throw new RuntimeException(NAME . ' is online: not removed');
	}
	$pdo->beginTransaction();
	$kv = $pdo->prepare('DELETE FROM `kv_store` WHERE `key_name` LIKE ?');
	$kv->execute(["player.$id.%"]);
	$pdo->prepare('DELETE FROM `players` WHERE `id` = ?')->execute([$id]);
	$pdo->commit();
	return $kv->rowCount() + 1;
}

if ($mode === 'remove') {
	$n = remove($pdo);
	echo $n > 0 ? NAME . " removed ($n rows with its keys)\n" : NAME . " was not there\n";
	exit(0);
}

// make (a leftover of an earlier run goes first)
remove($pdo);
$source = one($pdo, 'SELECT `id`, `account_id` FROM `players` WHERE `name` = ?', [SOURCE]);
if (!$source) {
	fwrite(STDERR, SOURCE . " is missing\n");
	exit(1);
}
// level 25 knight: experience, health, mana and capacity by the 15.11 formulas (health 185 + 15 a level past 8, mana
// 90 + 5, capacity 470 + 25 oz); group 1, a normal player; no gold in the bank
$override = [
	'name' => NAME, 'group_id' => 1, 'level' => 25, 'vocation' => 4, 'experience' => 204800,
	'health' => 440, 'healthmax' => 440, 'mana' => 175, 'manamax' => 175, 'cap' => 895, 'soul' => 100,
	'maglevel' => 2, 'manaspent' => 0, 'onlinetime' => 0, 'balance' => 0, 'deletion' => 0,
	// (the last login is Bot Tester 3's: a character that never logged in would meet the first-login scripts)
];
$columns = array_column($pdo->query('SHOW COLUMNS FROM `players`')->fetchAll(), 'Field');
$names = [];
$exprs = [];
$args = [];
foreach ($columns as $c) {
	if ($c === 'id') {
		continue;
	}
	$names[] = "`$c`";
	if (array_key_exists($c, $override)) {
		$exprs[] = '?';
		$args[] = $override[$c];
	} else {
		$exprs[] = "`$c`";
	}
}
$args[] = (int)$source['id'];
$pdo->prepare('INSERT INTO `players` (' . implode(', ', $names) . ') SELECT ' . implode(', ', $exprs) . ' FROM `players` WHERE `id` = ?')->execute($args);
$made = one($pdo, 'SELECT `id`, `level`, `vocation`, `group_id`, `account_id`, `balance` FROM `players` WHERE `name` = ?', [NAME]);
if (!$made || (int)$made['level'] !== 25 || (int)$made['group_id'] !== 1 || (int)$made['account_id'] !== (int)$source['account_id'] || (int)$made['balance'] !== 0) {
	fwrite(STDERR, NAME . " was not made\n");
	exit(1);
}
echo NAME . " made (level 25, knight, on " . SOURCE . "'s account)\n";
