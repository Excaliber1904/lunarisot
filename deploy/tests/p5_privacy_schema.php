<?php
// The character pages' privacy table (website/plugins/lunaris-site/lib/Privacy.php) is made by the installer only
// (Privacy::migrate in setup/myaac-bootstrap.php), never on a page view (overnight chat, 2026-10-04; the same rule as
// the payment tables, Phase 5 chat 1 finding (8)). On a scratch database `test_lunaris_privacy` (made and dropped
// here; the live database is not touched): without the table nothing reads as hidden and a save says false (nothing
// is created); migrate() makes it, upgrades an old one-switch table (hide_looks) to the three switches as they were,
// and can run again; a save then works. Plus the sources: no page migrates, the installer does.
//   tools\php\php.exe deploy\tests\p5_privacy_schema.php
const SCRATCH = 'test_lunaris_privacy';
$root = dirname(__DIR__, 2);
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

define('MYAAC', true);
require $root . '/website/plugins/lunaris-site/lib/Privacy.php';
use LunarisSite\Privacy;

$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
if ((string)$site['database_name'] === SCRATCH) {
	exit("refusing: the scratch database must not be the live one\n");
}
$connect = static fn(string $database = '') => new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306)
	. ($database !== '' ? ';dbname=' . $database : '') . ';charset=utf8mb4', (string)$site['database_user'], (string)$site['database_password'],
	[PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]); // as MyAAC's own connection (OTS.php)
$server = $connect();
unset($site);
$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
$server->exec('CREATE DATABASE `' . SCRATCH . '` CHARACTER SET utf8mb4');
register_shutdown_function(static function () use ($server): void {
	$GLOBALS['db'] = null;
	$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
	echo 'Scratch database ' . SCRATCH . " dropped.\n";
});
$db = $connect(SCRATCH); // Privacy reads the global $db, as on the website
$tables = static fn(): array => $GLOBALS['db']->query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN);
$columns = static fn(): array => array_column($GLOBALS['db']->query('SHOW COLUMNS FROM `' . Privacy::TABLE . '`')->fetchAll(PDO::FETCH_ASSOC), 'Field');
$none = ['equipment' => false, 'outfits' => false, 'mounts' => false];

// --- before the installer
check(Privacy::hidden(5) === $none, 'no table yet: nothing reads as hidden (nobody can have saved anything)');
check(Privacy::setHidden(5, ['equipment' => true]) === false, 'no table yet: a save says false (the page shows "being updated")');
check($tables() === [], 'a page view made no table');

// --- an old table from before the three switches, then the installer
$db->exec('CREATE TABLE `' . Privacy::TABLE . '` (`account_id` INT UNSIGNED NOT NULL PRIMARY KEY, `hide_looks` TINYINT(1) NOT NULL DEFAULT 0, `updated_at` INT UNSIGNED NOT NULL DEFAULT 0)');
$db->exec('INSERT INTO `' . Privacy::TABLE . '` VALUES (7, 1, 1), (9, 0, 1)');
check(Privacy::hidden(7) === $none, 'an old one-switch table: still nothing reads as hidden until the installer runs (no error)');
Privacy::migrate();
$cols = $columns();
sort($cols);
check($cols === ['account_id', 'hide_equipment', 'hide_mounts', 'hide_outfits', 'updated_at'], 'migrate() turns hide_looks into the three switches: ' . implode(', ', $cols));
check(Privacy::hidden(7) === ['equipment' => true, 'outfits' => true, 'mounts' => true] && Privacy::hidden(9) === $none, '... set as they were (one account hid all, one nothing)');
$ok = true;
$before = $columns();
try {
	Privacy::migrate(); // install.sh runs the installer on every install
} catch (Throwable $e) {
	$ok = false;
}
check($ok && $columns() === $before && Privacy::hidden(7) === ['equipment' => true, 'outfits' => true, 'mounts' => true], 'a second migrate() changes nothing and fails nothing');
check(Privacy::setHidden(8, ['mounts' => true]) === true && Privacy::hidden(8) === ['equipment' => false, 'outfits' => false, 'mounts' => true], 'after the installer a save works');

// --- a fresh install: the table made from nothing
$db->exec('DROP TABLE `' . Privacy::TABLE . '`');
Privacy::migrate();
$cols = $columns();
sort($cols);
check($cols === ['account_id', 'hide_equipment', 'hide_mounts', 'hide_outfits', 'updated_at'], 'a fresh install: migrate() makes the table with the three switches');

// --- the sources
$lib = (string)file_get_contents($root . '/website/plugins/lunaris-site/lib/Privacy.php');
check(!str_contains($lib, 'ensureSchema') && !preg_match('/function (hidden|setHidden)\b(?:(?!function ).)*CREATE TABLE/s', $lib), 'reading and saving never create or alter the table');
$boot = (string)file_get_contents($root . '/setup/myaac-bootstrap.php');
check(str_contains($boot, '\LunarisSite\Privacy::migrate();'), 'the installer (setup/myaac-bootstrap.php) makes it');
$page = (string)file_get_contents($root . '/website/plugins/lunaris-site/pages/character-privacy.php');
check(str_contains($page, 'if (!\LunarisSite\Privacy::setHidden(') && str_contains($page, 'is being updated'), 'the setting page says "being updated" when a save fails');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
