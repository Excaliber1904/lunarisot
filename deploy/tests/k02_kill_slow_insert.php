<?php
// Engine chat K (2026-10-07): the second database connection of deploy/tests/k02_lost_connection.lua (engine-suite.ps1
// starts it before that test). It waits until Canary's INSERT of the test key "lunaris-k02-test.slow" sleeps in the test
// trigger, then cuts that connection once (KILL CONNECTION): the server rolls the player's save transaction back, and
// Canary reconnects (MYSQL_OPT_RECONNECT) and runs the rest of the save on the new connection, outside any transaction.
// While a trigger sleeps, the process list shows the trigger's statement, not the INSERT (measured on MariaDB 11.4,
// 2026-10-07: INFO "DO SLEEP(...)", STATE "User sleep"), so it looks for the test trigger's own "DO SLEEP(4.002)".
// Server 2's database only (server2\config.lua; the password is read, never printed). It kills nothing else: only a
// connection to that database sleeping in that statement.
//   tools\php\php.exe deploy\tests\k02_kill_slow_insert.php [seconds to wait, default 120]
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$wait = (int)($argv[1] ?? 120);
$config = (string)file_get_contents("$R/server2/config.lua");
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $setting('mysqlPass', ''), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
if ($pdo->query('SELECT DATABASE()')->fetchColumn() !== 'lunaris_test2') {
	fwrite(STDERR, "not server 2's database: nothing done\n");
	exit(2);
}
$find = $pdo->prepare("SELECT `ID`, `TIME_MS` FROM `information_schema`.`PROCESSLIST` WHERE `DB` = DATABASE() AND `ID` <> CONNECTION_ID() AND `INFO` = 'DO SLEEP(4.002)' AND `STATE` = 'User sleep' AND `TIME_MS` >= 500 LIMIT 1");
$until = microtime(true) + $wait;
while (microtime(true) < $until) {
	$find->execute();
	$row = $find->fetch(PDO::FETCH_ASSOC);
	$find->closeCursor();
	if ($row) {
		$pdo->exec('KILL CONNECTION ' . (int)$row['ID']);
		printf("killed connection %d (its INSERT of the slow test key had run %d ms) at %s\n", (int)$row['ID'], (int)$row['TIME_MS'], date('H:i:s'));
		exit(0);
	}
	usleep(100000);
}
echo "no INSERT of the slow test key seen within $wait s: nothing killed\n";
exit(1);
