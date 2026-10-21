<?php
// The website stability 2 chat (2026-10-21; owner D119; cloud T4-15): a deposit into a guild's bank that the game saves while
// the website deletes the guild is never lost. QUALITY-STANDARDS.md 3.4: a second database connection holds the
// guild's row in an open transaction (the game's save of the balance, as IOGuild::saveGuild writes it, not yet committed); the real delete_guild() (read from the file)
// runs in a child process and waits on that row; the test sees the child's own DELETE waiting in PROCESSLIST, commits
// the deposit, and reads what the child did. The guild must still be there with its gold. Before D119 the function
// took the ranks and members first, then deleted the row once the deposit had committed: the gold was gone.
// A scratch database `test_lunaris_ws2` (made and dropped here; the live tables are never read or written), with the
// guild tables' foreign keys as server/schema.sql has them. Needs MariaDB only (the website's account,
// website/config.local.php, never printed). About 5 seconds.
//   tools\php\php.exe deploy\tests\ws2_guild_delete_race.php [functions.php to test]   (or WS2_FUNCTIONS=<path>)
declare(strict_types=1);

const WS2_DB = 'test_lunaris_ws2';
$root = dirname(__DIR__, 2);

/** MyAAC's OTS_DB_MySQL::hasTable() and hasColumn(), which the code before D119 asks. */
class Ws2Db extends PDO
{
	public function hasTable(string $table): bool
	{
		$stmt = $this->prepare('SELECT COUNT(*) FROM `information_schema`.`tables` WHERE `table_schema` = DATABASE() AND `table_name` = ?');
		$stmt->execute([$table]);
		return (int)$stmt->fetchColumn() > 0;
	}

	public function hasColumn(string $table, string $column): bool
	{
		$stmt = $this->prepare('SELECT COUNT(*) FROM `information_schema`.`columns` WHERE `table_schema` = DATABASE() AND `table_name` = ? AND `column_name` = ?');
		$stmt->execute([$table, $column]);
		return (int)$stmt->fetchColumn() > 0;
	}
}

/** A connection to the database server (no database) or to the scratch one. */
function ws2_pdo(?string $db): PDO
{
	global $root;
	$config = [];
	require $root . '/website/config.local.php';
	$pdo = new Ws2Db('mysql:host=' . $config['database_host'] . ';port=' . (($config['database_port'] ?? '') ?: '3306') . ';charset=utf8mb4' . ($db ? ';dbname=' . $db : ''), $config['database_user'], $config['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	return $pdo;
}

// ------------------------------------------------------------------------------------------------- the child: one call
if (($argv[1] ?? '') === '--child') {
	require __DIR__ . '/ws2_lib.php';
	if (!ws2_load_delete_guild($argv[2])) {
		echo json_encode(['error' => 'no delete_guild() in the file']);
		exit(0);
	}
	$db = ws2_pdo(WS2_DB);
	$refused = null;
	try {
		$ok = delete_guild((int)$argv[3], $refused);
		echo json_encode(['ok' => $ok, 'refused' => $refused]);
	} catch (Throwable $e) {
		echo json_encode(['error' => $e->getMessage()]);
	}
	exit(0);
}

// --------------------------------------------------------------------------------------------------------- the test
$functions = $argv[1] ?? (getenv('WS2_FUNCTIONS') ?: $root . '/website/system/functions.php');
if (!is_file($functions)) {
	fwrite(STDERR, "no such file: $functions\n");
	exit(2);
}
$functions = realpath($functions);
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

$server = ws2_pdo(null);
$child = null;
register_shutdown_function(static function () use (&$child): void {
	if (is_resource($child)) {
		proc_terminate($child);
	}
	try {
		ws2_pdo(null)->exec('DROP DATABASE IF EXISTS `' . WS2_DB . '`');
		echo '(scratch database ' . WS2_DB . " dropped)\n";
	} catch (Throwable $e) {
		echo 'could not drop ' . WS2_DB . ': ' . $e->getMessage() . "\n";
	}
});
$server->exec('DROP DATABASE IF EXISTS `' . WS2_DB . '`');
$server->exec('CREATE DATABASE `' . WS2_DB . '` CHARACTER SET utf8mb4');
$db = ws2_pdo(WS2_DB);
foreach ([
	'CREATE TABLE `players` (`id` INT NOT NULL PRIMARY KEY, `name` VARCHAR(255) NOT NULL, `deletion` BIGINT NOT NULL DEFAULT 0) ENGINE=InnoDB',
	'CREATE TABLE `players_online` (`player_id` INT NOT NULL PRIMARY KEY, FOREIGN KEY (`player_id`) REFERENCES `players` (`id`) ON DELETE CASCADE) ENGINE=InnoDB',
	'CREATE TABLE `guilds` (`id` INT NOT NULL PRIMARY KEY, `name` VARCHAR(255) NOT NULL, `ownerid` INT NOT NULL, `balance` BIGINT UNSIGNED NOT NULL DEFAULT 0, FOREIGN KEY (`ownerid`) REFERENCES `players` (`id`) ON DELETE CASCADE) ENGINE=InnoDB',
	'CREATE TABLE `guild_ranks` (`id` INT NOT NULL PRIMARY KEY, `guild_id` INT NOT NULL, `name` VARCHAR(255) NOT NULL, `level` INT NOT NULL, INDEX (`guild_id`), FOREIGN KEY (`guild_id`) REFERENCES `guilds` (`id`) ON DELETE CASCADE) ENGINE=InnoDB',
	'CREATE TABLE `guild_membership` (`player_id` INT NOT NULL PRIMARY KEY, `guild_id` INT NOT NULL, `rank_id` INT NOT NULL, `nick` VARCHAR(15) NOT NULL DEFAULT \'\', INDEX (`guild_id`), INDEX (`rank_id`), FOREIGN KEY (`player_id`) REFERENCES `players` (`id`) ON DELETE CASCADE, FOREIGN KEY (`guild_id`) REFERENCES `guilds` (`id`) ON DELETE CASCADE, FOREIGN KEY (`rank_id`) REFERENCES `guild_ranks` (`id`) ON DELETE CASCADE) ENGINE=InnoDB',
	'CREATE TABLE `guild_invites` (`player_id` INT NOT NULL, `guild_id` INT NOT NULL, `date` INT NOT NULL DEFAULT 0, PRIMARY KEY (`player_id`, `guild_id`), INDEX (`guild_id`), FOREIGN KEY (`player_id`) REFERENCES `players` (`id`) ON DELETE CASCADE, FOREIGN KEY (`guild_id`) REFERENCES `guilds` (`id`) ON DELETE CASCADE) ENGINE=InnoDB',
	"INSERT INTO `players` (`id`, `name`) VALUES (1, 'Leader Tester'), (2, 'Member Tester')",
	"INSERT INTO `guilds` VALUES (1, 'Race Guild', 1, 0)",
	"INSERT INTO `guild_ranks` VALUES (1, 1, 'The Leader', 3), (2, 1, 'A Member', 1)",
	"INSERT INTO `guild_membership` VALUES (1, 1, 1, ''), (2, 1, 2, '')",
] as $sql) {
	$db->exec($sql);
}

// the other side: the game saving the guild's balance after a deposit of 100 gold, as IOGuild::saveGuild writes it (the
// value it holds in memory, not a sum), not yet committed
$other = ws2_pdo(WS2_DB);
$other->beginTransaction();
$other->exec('UPDATE `guilds` SET `balance` = 100 WHERE `id` = 1');

// the website: delete_guild(1) in a child process, which waits on the row
$child = proc_open([PHP_BINARY, __FILE__, '--child', $functions, '1'], [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
$waiting = false;
for ($i = 0; $i < 100 && !$waiting; $i++) {
	usleep(100000);
	$stmt = $server->prepare("SELECT COUNT(*) FROM `information_schema`.`PROCESSLIST` WHERE `DB` = ? AND LOWER(`INFO`) LIKE 'delete from `guilds`%'");
	$stmt->execute([WS2_DB]);
	$waiting = (int)$stmt->fetchColumn() > 0;
}
check($waiting, "the website's own DELETE of the guild waits on the uncommitted deposit");
$other->commit();
$out = stream_get_contents($pipes[1]);
$err = trim((string)stream_get_contents($pipes[2]));
proc_close($child);
$child = null;
if ($err !== '') {
	echo $err . PHP_EOL;
}
$result = json_decode((string)$out, true) ?: ['error' => 'no answer: ' . $out];

$row = $db->query('SELECT `balance` FROM `guilds` WHERE `id` = 1')->fetch();
$members = (int)$db->query('SELECT COUNT(*) FROM `guild_membership` WHERE `guild_id` = 1')->fetchColumn();
check($row !== false && (int)$row['balance'] === 100 && $members === 2, 'after the deposit committed, the guild is still there with its 100 gold and both members (' . ($row === false ? 'the guild is gone' : 'balance ' . $row['balance'] . ', members ' . $members) . ')');
check(($result['ok'] ?? null) === false && ($result['refused'] ?? null) === "Withdraw the guild's gold first.", 'the website refused, naming the gold: ' . json_encode($result));

echo "ws2_guild_delete_race: $passed passed, $failed failed" . PHP_EOL;
exit($failed ? 1 : 0);
