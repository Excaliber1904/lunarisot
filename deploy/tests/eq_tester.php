<?php
// The throwaway "Equip Tester" of deploy/tests/eq_moves.ps1 (playtest chat C, 2026-10-14): a level-25 knight on Bot
// Tester 3's test account, made from Bot Tester 3's players row (no items: the test gives them) and removed again with
// everything that belongs to it (the players row, whose tables follow it by their foreign keys, and its kv_store keys,
// which have none: lesson L06), as deploy/tests/pr12_tester.php does for its tester. A normal player (group 1): GOD wears
// anything (`ignoreweaponcheck`, server/data/XML/groups.xml), so only a normal character shows the refused equips. Only a
// test server's test account; never run while the character is online.
//   tools\php\php.exe deploy\tests\eq_tester.php [--server=2] make|remove
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$server = 1;
$mode = '';
foreach (array_slice($argv, 1) as $a) {
	if (preg_match('/^--server=([12])$/', $a, $sm)) {
		$server = (int)$sm[1];
	} else {
		$mode = $a;
	}
}
if (!in_array($mode, ['make', 'remove'], true)) {
	fwrite(STDERR, "usage: eq_tester.php [--server=2] make|remove\n");
	exit(2);
}
$config = (string)file_get_contents($server === 2 ? "$R/server2/config.lua" : "$R/server/config.lua");
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $config, $m);
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);

const NAME = 'Equip Tester';
const SOURCE = 'Bot Tester 3';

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
// 90 + 5, capacity 470 + 25 oz); group 1, a normal player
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
$made = one($pdo, 'SELECT `id`, `level`, `vocation`, `group_id`, `account_id` FROM `players` WHERE `name` = ?', [NAME]);
if (!$made || (int)$made['level'] !== 25 || (int)$made['group_id'] !== 1 || (int)$made['account_id'] !== (int)$source['account_id']) {
	fwrite(STDERR, NAME . " was not made\n");
	exit(1);
}
echo NAME . " made (level 25, knight, on " . SOURCE . "'s account)\n";
