<?php
// The quality backlog chat (2026-10-15, part E3; the website wording review's (30)): MyAAC's answers to "does this table
// (column) exist?" are kept in its cache between requests; a "no" is now kept a minute, then asked again (it was kept for
// good, so a table the game makes after the site first asked stayed "missing" until the cache was cleared). On a scratch
// database `test_lunaris_tablecache` (made and dropped here), with a stand-in for MyAAC's cache that keeps what each
// request saved: each "request" is a new OTS_DB_MySQL, dropped at its end (its destructor saves the answers). Runs on
// website/system/libs/pot/OTS_DB_MySQL.php as it is (every check passes) and on the file before the fix (the "[kept]"
// checks fail there).
//   tools\php\php.exe deploy\tests\qb_db_table_cache.php
declare(strict_types=1);
const SCRATCH = 'test_lunaris_tablecache';
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$before = '28d1127a';

if (($argv[1] ?? '') !== '--run') {
	// the driver: the file as it is, then the file before the fix, each in its own PHP process
	$git = "$root/tools/git/cmd/git.exe";
	$old = sys_get_temp_dir() . '/qb_db_table_cache_before_' . getmypid() . '.php';
	exec('"' . $git . '" -C "' . $root . '" show ' . $before . ':website/system/libs/pot/OTS_DB_MySQL.php', $lines, $code);
	file_put_contents($old, implode("\n", $lines) . "\n");
	$failed = 0;
	foreach (['now' => "$root/website/system/libs/pot/OTS_DB_MySQL.php", 'before the fix' => $old] as $label => $file) {
		$out = [];
		exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --run "' . $file . '" 2>&1', $out);
		foreach ($out as $line) {
			if (!preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
				echo "  $line\n";
				continue;
			}
			$ok = $m[1] === 'PASS';
			$expectOk = $label === 'now' || !str_starts_with($m[2], '[kept]');
			$good = $ok === $expectOk;
			$failed += $good ? 0 : 1;
			echo ($good ? 'PASS ' : 'FAIL ') . "$label: " . ($expectOk ? '' : '(fails before the fix) ') . $m[2] . PHP_EOL;
		}
	}
	@unlink($old);
	echo PHP_EOL . ($failed === 0 ? 'VERDICT PASS' : "VERDICT FAIL ($failed)") . PHP_EOL;
	exit($failed === 0 ? 0 : 1);
}

// --run <OTS_DB_MySQL.php>: one run on that file
$classFile = $argv[2];
function check(bool $ok, string $what): void
{
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
define('MYAAC', true);

$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
if ((string)$site['database_name'] === SCRATCH) {
	exit("refusing: the scratch database must not be the live one\n");
}
$server = new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306) . ';charset=utf8mb4',
	(string)$site['database_user'], (string)$site['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
$server->exec('CREATE DATABASE `' . SCRATCH . '` CHARACTER SET utf8mb4');
$server->exec('CREATE TABLE `' . SCRATCH . '`.`qb_there` (`id` INT NOT NULL PRIMARY KEY)');
register_shutdown_function(static function () use ($server): void {
	$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
});

// what MyAAC's functions give the class
$config = ['database_host' => $site['database_host'] ?? '127.0.0.1', 'database_name' => SCRATCH, 'env' => 'prod', 'enable_debugbar' => false];
function config($key)
{
	global $config;
	return $config[$key] ?? null;
}
function getBoolean($v): bool
{
	return $v === true || $v === 'true' || $v === 1 || $v === '1';
}
// a stand-in for MyAAC's cache: what one request saved, the next one reads
eval('namespace MyAAC\Cache; class Cache { public static array $store = []; private static ?Cache $i = null;
	public static function getInstance(): Cache { return self::$i ??= new Cache(); }
	public function enabled(): bool { return true; }
	public function fetch($key, &$var): bool { if (!array_key_exists($key, self::$store)) { return false; } $var = self::$store[$key]; return true; }
	public function set($key, $var, $ttl = 0): void { self::$store[$key] = $var; }
	public function delete($key): void { unset(self::$store[$key]); } }');
require $root . '/website/system/libs/pot/IOTS_DB.php';
require $root . '/website/system/libs/pot/OTS_DB_PDOQuery.php';
require $root . '/website/system/libs/pot/OTS_Base_DB.php';
require $classFile;

$params = ['host' => $config['database_host'], 'database' => SCRATCH, 'user' => (string)$site['database_user'], 'password' => (string)$site['database_password']];
unset($site);
$request = function (callable $fn) use ($params) {
	$db = new OTS_DB_MySQL($params);
	$result = $fn($db);
	$db = null; // (the end of the request: the destructor saves the answers)
	return $result;
};
// a minute later: the times kept with the answers are moved back (the stand-in's clock)
$minuteLater = function (): void {
	if (isset(MyAAC\Cache\Cache::$store['database_missing'])) {
		$missing = unserialize(MyAAC\Cache\Cache::$store['database_missing']);
		foreach ($missing as $key => $since) {
			$missing[$key] = $since - 61;
		}
		MyAAC\Cache\Cache::$store['database_missing'] = serialize($missing);
	}
};

check($request(fn($db) => $db->hasTable('qb_there')) === true && $request(fn($db) => $db->hasTable('qb_later')) === false, 'a table that is there: yes; one that is not: no');
$server->exec('CREATE TABLE `' . SCRATCH . '`.`qb_later` (`id` INT NOT NULL PRIMARY KEY)');
check($request(fn($db) => $db->hasTable('qb_later')) === false, 'within the minute the "no" is kept (no query on every request)');
$minuteLater();
check($request(fn($db) => $db->hasTable('qb_later')) === true, '[kept] a table made after the first "no": seen a minute later');
check($request(fn($db) => $db->hasTable('qb_there')) === true, 'a "yes" is still kept');
check($request(fn($db) => $db->hasColumn('qb_later', 'name')) === false, 'a column that is not there: no');
$server->exec('ALTER TABLE `' . SCRATCH . '`.`qb_later` ADD COLUMN `name` VARCHAR(10) NOT NULL DEFAULT \'\'');
$minuteLater();
check($request(fn($db) => $db->hasColumn('qb_later', 'name')) === true, '[kept] a column added after the first "no": seen a minute later');
echo "DONE\n";
