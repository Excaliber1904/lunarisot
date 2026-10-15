<?php
// Engine chat M (2026-10-14, m12): the second database connection of deploy/tests/em12_lost_connection.lua (started by
// deploy/tests/em_kv_held.ps1 -LostConnection just before that test), as engine chat K's k02_kill_slow_insert.php does for
// k02's. It waits until Canary's save sleeps in the test trigger on Gold Tester's players row (its statement
// "DO SLEEP(4.004)" in the process list), then cuts that connection once (KILL CONNECTION): the server rolls the save's
// transaction back. Server 2's database only (lunaris_test2).
//   tools\php\php.exe deploy\tests\em12_kill_slow_save.php [seconds to wait, default 120]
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
$find = $pdo->prepare("SELECT `ID`, `TIME_MS` FROM `information_schema`.`PROCESSLIST` WHERE `DB` = DATABASE() AND `ID` <> CONNECTION_ID() AND `INFO` = 'DO SLEEP(4.004)' AND `STATE` = 'User sleep' AND `TIME_MS` >= 500 LIMIT 1");
$until = microtime(true) + $wait;
while (microtime(true) < $until) {
	$find->execute();
	$row = $find->fetch(PDO::FETCH_ASSOC);
	$find->closeCursor();
	if ($row) {
		$pdo->exec('KILL CONNECTION ' . (int)$row['ID']);
		printf("killed connection %d (its save had slept %d ms in the test trigger) at %s\n", (int)$row['ID'], (int)$row['TIME_MS'], date('H:i:s'));
		exit(0);
	}
	usleep(100000);
}
echo "no save sleeping in the test trigger seen within $wait s: nothing killed\n";
exit(1);
