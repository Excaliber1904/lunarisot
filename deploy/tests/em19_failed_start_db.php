<?php
// Engine chat M (2026-10-15, m19): the throwaway database of deploy/tests/em19_failed_start.ps1, `test_lunaris_m19_<run>`
// (MariaDB lets every user make databases named test_*; one per run, so two runs never drop each other's): server 2's
// tables (lunaris_test2) without their rows, its server_config rows (the database version: Canary then runs no
// migration) and one marker row in tile_store, the table a server save empties first. Server 2's database itself is only
// read.
//   tools\php\php.exe deploy\tests\em19_failed_start_db.php make|count|drop test_lunaris_m19_<run>
declare(strict_types=1);

$R = dirname(__DIR__, 2);
[$cmd, $db] = [$argv[1] ?? '', $argv[2] ?? ''];
if (!preg_match('/^test_lunaris_m19_\w{1,20}$/', $db)) {
	fwrite(STDERR, "usage: em19_failed_start_db.php make|count|drop test_lunaris_m19_<run>\n");
	exit(2);
}
$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
if ($pdo->query('SELECT DATABASE()')->fetchColumn() !== 'lunaris_test2') {
	fwrite(STDERR, "not server 2's database: nothing done\n");
	exit(2);
}
$rows = fn(): int => (int)$pdo->query("SELECT COUNT(*) FROM `$db`.`tile_store`")->fetchColumn();

switch ($cmd) {
	case 'make':
		$pdo->exec("DROP DATABASE IF EXISTS `$db`"); // (left by a run that stopped before its end)
		$pdo->exec("CREATE DATABASE `$db` CHARACTER SET utf8mb4");
		$tables = $pdo->query("SELECT `TABLE_NAME` FROM `information_schema`.`TABLES` WHERE `TABLE_SCHEMA` = 'lunaris_test2' AND `TABLE_TYPE` = 'BASE TABLE'")->fetchAll(PDO::FETCH_COLUMN);
		foreach ($tables as $table) {
			if (!preg_match('/^\w+$/', $table)) {
				throw new RuntimeException("unexpected table name in lunaris_test2: $table");
			}
			$pdo->exec("CREATE TABLE `$db`.`$table` LIKE `lunaris_test2`.`$table`");
		}
		$pdo->exec("INSERT INTO `$db`.`server_config` SELECT * FROM `lunaris_test2`.`server_config`");
		$pdo->exec("INSERT INTO `$db`.`tile_store` (`house_id`, `data`) VALUES (1, " . $pdo->quote('em19 marker') . ')');
		printf("made %s: %d tables, tile_store %d row(s)\n", $db, count($tables), $rows());
		break;
	case 'count':
		printf("tile_store rows: %d\n", $rows());
		break;
	case 'drop':
		$pdo->exec("DROP DATABASE IF EXISTS `$db`");
		echo "dropped $db\n";
		break;
	default:
		fwrite(STDERR, "usage: em19_failed_start_db.php make|count|drop test_lunaris_m19_<run>\n");
		exit(2);
}
