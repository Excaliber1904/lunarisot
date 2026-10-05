<?php
/**
 * The "other request" for deploy/tests/p5_payments_logic.php (Astra 02 A-16, A-22, A-23): reads a job from stdin
 * ({"database": "test_...", "sql": [...], "hold": seconds}), runs the first statement in a transaction (it takes the row
 * locks a payment event, a checkout or the game would hold), says "locked", waits, runs the rest and commits
 * ("committed"). Only test_ databases; the credentials come from website/config.local.php, never the command line.
 */
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$job = json_decode((string)stream_get_contents(STDIN), true);
$database = (string)($job['database'] ?? '');
if (!str_starts_with($database, 'test_') || empty($job['sql'])) {
	echo "refused: a test_ database and statements are needed\n";
	exit(1);
}
$config = [];
require $root . '/website/config.local.php';
$pdo = new PDO('mysql:host=' . ($config['database_host'] ?? '127.0.0.1') . ';port=' . ($config['database_port'] ?? 3306) . ';dbname=' . $database . ';charset=utf8mb4',
	(string)$config['database_user'], (string)$config['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$run = static function (string $sql) use ($pdo): void {
	if (preg_match('/^\s*SELECT\b/i', $sql)) {
		$pdo->query($sql)->fetchAll();
	} else {
		$pdo->exec($sql);
	}
};
$sql = array_values((array)$job['sql']);
$pdo->beginTransaction();
$run(array_shift($sql));
echo "locked\n";
fflush(STDOUT);
usleep((int)round((float)($job['hold'] ?? 1.5) * 1000000));
foreach ($sql as $statement) {
	$run($statement);
}
$pdo->commit();
echo "committed\n";
