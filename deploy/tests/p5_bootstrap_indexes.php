<?php
// The installer (setup/myaac-bootstrap.php, ensure_canary_myaac_columns) adds an index on player_deaths.time: the
// Discord bridge reads the last hour's deaths every minute and Last Kills sorts by time (Canary's schema has none;
// overnight chat, 2026-10-04). On a scratch database `test_lunaris_bootstrap` (players and player_deaths copied EMPTY
// from the live database's layout; made and dropped here; the live database is only read): the statement makes the
// index, a second run (install.sh runs the installer on every install) changes nothing, and a time query uses it.
//   tools\php\php.exe deploy\tests\p5_bootstrap_indexes.php
const SCRATCH = 'test_lunaris_bootstrap';
$root = dirname(__DIR__, 2);
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

$boot = (string)file_get_contents($root . '/setup/myaac-bootstrap.php');
preg_match('/function ensure_canary_myaac_columns\(PDO \$pdo\): void\s*\{(.*?)\n\}/s', $boot, $m);
$sql = 'ALTER TABLE `player_deaths` ADD INDEX IF NOT EXISTS `time` (`time`)';
check(isset($m[1]) && str_contains($m[1], $sql), 'the installer adds the index in ensure_canary_myaac_columns (run on every install)');

$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
$live = (string)$site['database_name'];
if ($live === SCRATCH) {
	exit("refusing: the scratch database must not be the live one\n");
}
$pdo = new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306) . ';charset=utf8mb4',
	(string)$site['database_user'], (string)$site['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
unset($site);
$pdo->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
$pdo->exec('CREATE DATABASE `' . SCRATCH . '` CHARACTER SET utf8mb4');
register_shutdown_function(static function () use ($pdo): void {
	$pdo->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
	echo 'Scratch database ' . SCRATCH . " dropped.\n";
});
$pdo->exec('CREATE TABLE `' . SCRATCH . "`.`players` LIKE `{$live}`.`players`");
$pdo->exec('CREATE TABLE `' . SCRATCH . "`.`player_deaths` LIKE `{$live}`.`player_deaths`");
$pdo->exec('USE `' . SCRATCH . '`');
$indexes = static fn(): array => array_values(array_unique(array_column($pdo->query('SHOW INDEX FROM `player_deaths`')->fetchAll(PDO::FETCH_ASSOC), 'Key_name')));
$hadTime = in_array('time', $indexes(), true);
echo '  (the live table ' . ($hadTime ? 'already has' : 'has no') . " index on time)\n";
$pdo->exec($sql);
check(in_array('time', $indexes(), true), 'the statement adds the index `time`');
$before = $indexes();
$ok = true;
try {
	$pdo->exec($sql);
} catch (PDOException) {
	$ok = false;
}
check($ok && $indexes() === $before, 'a second run changes nothing and fails nothing');
$plan = $pdo->query('EXPLAIN SELECT * FROM `player_deaths` WHERE `time` > 1700000000 ORDER BY `time` LIMIT 10')->fetch(PDO::FETCH_ASSOC);
check(str_contains((string)($plan['possible_keys'] ?? ''), 'time') || ($plan['key'] ?? '') === 'time', 'a query by time can use it (' . ($plan['possible_keys'] ?? 'none') . ')');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
