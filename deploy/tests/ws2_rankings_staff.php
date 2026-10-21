<?php
// The website stability 2 chat (2026-10-21; cloud T4's question 4, S-02): the rankings leave out staff characters and
// every character on a staff account, as tibiaot_public_player_sql() (system/functions_custom.php) says the highscores
// do and the page tells players ("Not Listed: Staff characters"). Highscores::source() and MoonHunts::top() left out
// staff groups only: a normal character on the owner's staff account (type 4+) was listed. Runs the real classes on
// the SQLite stand-in (cloud_t4_lib.php). PHP CLI only (pdo_sqlite: tools-suite.ps1 passes -d extension=pdo_sqlite).
//   php -d extension=pdo_sqlite deploy/tests/ws2_rankings_staff.php [Highscores.php] [MoonHunts.php]

require __DIR__ . '/cloud_t4_lib.php';

$root = cloud_t4_root();
$highscores = cloud_t4_path(1, 'WS2_HIGHSCORES', 'website/plugins/lunaris-rankings/lib/Highscores.php');
$moonHunts = cloud_t4_path(2, 'WS2_MOONHUNTS', 'website/plugins/lunaris-rankings/lib/MoonHunts.php');
function configLua(string $key)
{
	return $key === 'globalServerSaveTime' ? '06:00:00' : null;
}
require $root . '/website/system/functions_custom.php';
require $highscores;
require $moonHunts;

$db = new CloudT4Db();
$db->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY, `type` INT, `creation` INT DEFAULT 0, `vip_days_bought` INT DEFAULT 0)');
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `level` INT, `vocation` INT, `experience` INT, `maglevel` INT, `manaspent` INT, `boss_points` INT, `group_id` INT, `account_id` INT)');
$db->exec('CREATE TABLE `lunaris_hunts_players` (`player_id` INT, `earned` INT, `finished` INT)');
$db->exec('CREATE TABLE `player_charms` (`player_id` INT, `max_charm_points` INT)');
// a player, a second player, a character in the gamemaster group, and a normal character on a staff account (type 5)
$db->exec('INSERT INTO `accounts` (`id`, `type`) VALUES (1, 1), (2, 1), (3, 1), (9, 5)');
$db->exec("INSERT INTO `players` VALUES (1, 'Aldo', 300, 8, 440000000, 10, 0, 50, 1, 1), (2, 'Bera', 250, 5, 255000000, 60, 0, 40, 1, 2),
	(3, 'Gamemaster Sample', 900, 4, 999000000, 99, 0, 99, 4, 3), (4, 'Owner Hunter', 800, 4, 900000000, 90, 0, 90, 1, 9)");
$db->exec('INSERT INTO `lunaris_hunts_players` VALUES (1, 100, 1), (2, 80, 1), (3, 999, 1), (4, 900, 1)');
$db->exec('INSERT INTO `player_charms` VALUES (1, 10), (2, 8), (3, 99), (4, 90)');

foreach (['experience', 'magic', 'bosses', 'moonmarks', 'charms'] as $list) {
	$names = array_column(\LunarisRankings\Highscores::source($list, time()), 1);
	sort($names);
	cloud_t4_check($names === ['Aldo', 'Bera'], "the $list list leaves out the gamemaster and the staff account's character: " . implode(', ', $names));
}
$top = array_column(\LunarisRankings\MoonHunts::top(10), 'name');
cloud_t4_check($top === ['Aldo', 'Bera'], "Moon Hunts' top leaves them out too: " . implode(', ', $top));

cloud_t4_done('ws2_rankings_staff');
