<?php
// The character pages' privacy table (website/plugins/lunaris-site/lib/Privacy.php) is made by the installer only
// (Privacy::migrate in setup/myaac-bootstrap.php), never on a page view (overnight chat, 2026-10-04; the same rule as
// the payment tables, Phase 5 chat 1 finding (8)). On a scratch database `test_lunaris_privacy` (made and dropped
// here; the live database is not touched): without the table nothing reads as hidden and a save says false (nothing
// is created); migrate() makes it, upgrades an old one-switch table (hide_looks) to the three switches as they were,
// adds the skills switch (D96, 2026-10-07) to a three-switch table with every value kept, and can run again; a save
// then works. A save writes only the switches it is given (L02: two tabs never undo each other), and the form's post
// gives only what the player changed (Privacy::changesFrom). Plus the sources: no page migrates, the installer does.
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
$none = ['equipment' => false, 'outfits' => false, 'mounts' => false, 'skills' => false];
$looks = ['equipment' => true, 'outfits' => true, 'mounts' => true, 'skills' => false];
$all = ['account_id', 'hide_equipment', 'hide_mounts', 'hide_outfits', 'hide_skills', 'updated_at'];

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
check($cols === $all, 'migrate() turns hide_looks into the three looks switches, plus skills: ' . implode(', ', $cols));
check(Privacy::hidden(7) === $looks && Privacy::hidden(9) === $none, '... set as they were (one account hid all its looks, one nothing); skills shown (hide_looks never covered them)');
$ok = true;
$before = $columns();
try {
	Privacy::migrate(); // install.sh runs the installer on every install
} catch (Throwable $e) {
	$ok = false;
}
check($ok && $columns() === $before && Privacy::hidden(7) === $looks, 'a second migrate() changes nothing and fails nothing');
check(Privacy::setHidden(8, ['mounts' => true]) === true && Privacy::hidden(8) === ['equipment' => false, 'outfits' => false, 'mounts' => true, 'skills' => false], 'after the installer a save works');

// --- a table from before the skills switch (D50's three), then the installer (D96)
$db->exec('DROP TABLE `' . Privacy::TABLE . '`');
$db->exec('CREATE TABLE `' . Privacy::TABLE . '` (`account_id` INT UNSIGNED NOT NULL PRIMARY KEY, `hide_equipment` TINYINT(1) NOT NULL DEFAULT 0, `hide_outfits` TINYINT(1) NOT NULL DEFAULT 0, `hide_mounts` TINYINT(1) NOT NULL DEFAULT 0, `updated_at` INT UNSIGNED NOT NULL DEFAULT 0)');
$db->exec('INSERT INTO `' . Privacy::TABLE . '` VALUES (11, 1, 0, 1, 1)');
check(Privacy::hidden(11) === ['equipment' => true, 'outfits' => false, 'mounts' => true, 'skills' => false], 'a three-switch table before the installer: the three still read as saved, skills shown');
check(Privacy::setHidden(11, ['skills' => true]) === false && Privacy::setHidden(11, ['outfits' => true]) === true && Privacy::hidden(11) === ['equipment' => true, 'outfits' => true, 'mounts' => true, 'skills' => false],
	'... a skills save says false ("being updated"), the other switches still save');
Privacy::migrate();
$cols = $columns();
sort($cols);
check($cols === $all && Privacy::hidden(11) === ['equipment' => true, 'outfits' => true, 'mounts' => true, 'skills' => false], 'migrate() adds hide_skills (shown) and keeps every value: ' . implode(', ', $cols));

// --- a save writes only the switches it is given (L02; two tabs, two quick saves)
$db->exec('UPDATE `' . Privacy::TABLE . '` SET `hide_equipment` = 0, `hide_outfits` = 0, `hide_mounts` = 0 WHERE `account_id` = 11');
$db->exec('UPDATE `' . Privacy::TABLE . '` SET `hide_equipment` = 1 WHERE `account_id` = 11'); // another tab's save
check(Privacy::setHidden(11, ['skills' => true]) === true && Privacy::hidden(11) === ['equipment' => true, 'outfits' => false, 'mounts' => false, 'skills' => true], 'a skills save keeps the equipment switch another save set');
check(Privacy::setHidden(12, ['skills' => true]) === true && Privacy::hidden(12) === ['equipment' => false, 'outfits' => false, 'mounts' => false, 'skills' => true], 'an account without a row gets one, the rest shown');
check(Privacy::setHidden(11, []) === true && Privacy::setHidden(11, ['nothing' => true]) === true && Privacy::hidden(11) === ['equipment' => true, 'outfits' => false, 'mounts' => false, 'skills' => true], 'no change, or an unknown part: nothing written');
// what a posted form changed: only a part the form showed ("shown_<part>"), and only when the box differs from it
$changes = Privacy::changesFrom(['shown_equipment' => '0', 'shown_outfits' => '1', 'hide_outfits' => '1', 'shown_mounts' => '1', 'shown_skills' => '0', 'hide_skills' => '1']);
check($changes === ['mounts' => false, 'skills' => true], 'changesFrom: only the boxes the player changed (mounts unticked, skills ticked): ' . json_encode($changes));
check(Privacy::changesFrom(['hide_equipment' => '1', 'hide_skills' => '1']) === [], 'changesFrom: a form without what it showed changes nothing (an old page, a forged post)');
check(Privacy::changesFrom(['shown_skills' => ['0'], 'hide_skills' => '1', 'shown_mounts' => '0', 'hide_mounts' => ['1'], 'shown_outfits' => '2', 'hide_outfits' => '1']) === [],
	'changesFrom: arrays and other values are refused, no warning');

// --- a fresh install: the table made from nothing
$db->exec('DROP TABLE `' . Privacy::TABLE . '`');
Privacy::migrate();
$cols = $columns();
sort($cols);
check($cols === $all, 'a fresh install: migrate() makes the table with the four switches');

// --- the sources
$lib = (string)file_get_contents($root . '/website/plugins/lunaris-site/lib/Privacy.php');
check(!str_contains($lib, 'ensureSchema') && !preg_match('/function (hidden|setHidden|changesFrom|form)\b(?:(?!function ).)*(CREATE|ALTER) TABLE/s', $lib), 'reading and saving never create or alter the table');
$boot = (string)file_get_contents($root . '/setup/myaac-bootstrap.php');
check(str_contains($boot, '\LunarisSite\Privacy::migrate();'), 'the installer (setup/myaac-bootstrap.php) makes it');
$page = (string)file_get_contents($root . '/website/plugins/lunaris-site/pages/character-privacy.php');
check(str_contains($page, 'if (!\LunarisSite\Privacy::setHidden(') && str_contains($page, 'is being updated'), 'the setting page says "being updated" when a save fails');
check(str_contains($page, '\LunarisSite\Privacy::changesFrom($_POST)') && !preg_match('/\$_(POST|REQUEST|GET)\[[\'"]account/', $page), 'the setting page saves only what the form changed, for the logged-in account (nothing posted names one)');
// the signature picture draws skills (off on our site, setup/myaac-bootstrap.php): hidden skills give none, before its cache
$signature = (string)file_get_contents($root . '/website/tools/signature/index.php');
$guard = strpos($signature, "\LunarisSite\Privacy::hidden((int)\$player->getAccountId())['skills']");
check($guard !== false && $guard < (int)strpos($signature, '$cached = SIGNATURES_CACHE') && $guard > (int)strpos($signature, 'if(!$player->isLoaded())'), 'a signature picture (it draws skills) is refused for hidden skills, before its cache is read');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
