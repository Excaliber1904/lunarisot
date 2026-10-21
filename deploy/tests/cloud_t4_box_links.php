<?php
// Cloud T4-07's sweep (2026-10-17): the right column's Top 5 box makes no query per character. Highscores::box()
// (website/plugins/lunaris-rankings/lib/Highscores.php), shown on every page but the highscores pages, built each
// link with getPlayerLink($name, false), which loads the character again by name: five queries on every page view.
// Runs the real class on the SQLite stand-in; getPlayerLink is a stand-in that counts its calls and gives MyAAC's
// address. PHP CLI only.
//   php deploy/tests/cloud_t4_box_links.php [Highscores.php to test]
//   (or CLOUD_T4_HIGHSCORES=<path>); base: git show 1ce50bcf:website/plugins/lunaris-rankings/lib/Highscores.php

require __DIR__ . '/cloud_t4_lib.php';

$highscores = cloud_t4_path(1, 'CLOUD_T4_HIGHSCORES', 'website/plugins/lunaris-rankings/lib/Highscores.php');
define('BASE_URL', 'https://lunarisot.example/');

$lookups = 0;
function setting(string $key)
{
	return ['core.friendly_urls' => true][$key] ?? null;
}
function getLink($page, $action = null): string
{
	return BASE_URL . (setting('core.friendly_urls') ? '' : 'index.php/') . $page . ($action ? '/' . $action : '');
}
/** MyAAC's getPlayerLink(): the character loaded by its name (a query), then its address. */
function getPlayerLink($name, $generate = true): string
{
	global $db, $lookups;
	$lookups++;
	$row = $db->query('SELECT `name` FROM `players` WHERE `name` = ' . $db->quote($name))->fetch();
	$url = BASE_URL . 'characters/' . urlencode((string)($row['name'] ?? ''));
	return $generate ? '<a href="' . $url . '">' . $name . '</a>' : $url;
}
function tibiaot_outfit_url(int $type, int $addons = 0, int $head = 0, int $body = 0, int $legs = 0, int $feet = 0): string
{
	return '/outfit?id=' . $type;
}
require $highscores;

$db = new CloudT4Db();
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `level` INT, `vocation` INT, `experience` INT, `group_id` INT, `account_id` INT,
	`looktype` INT DEFAULT 128, `lookhead` INT DEFAULT 0, `lookbody` INT DEFAULT 0, `looklegs` INT DEFAULT 0, `lookfeet` INT DEFAULT 0, `lookaddons` INT DEFAULT 0)');
for ($i = 1; $i <= 8; $i++) {
	$db->exec("INSERT INTO `players` (`id`, `name`, `level`, `vocation`, `experience`, `group_id`, `account_id`) VALUES ($i, 'Knight Number " . chr(64 + $i) . "', " . (100 + $i) . ", 8, " . (1000000 * $i) . ", 1, $i)");
}
// (the website stability 2 chat, 2026-10-21: the lists leave out staff accounts, S-02: the accounts table, all players')
$db->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY, `type` INT)');
$db->exec('INSERT INTO `accounts` (`id`, `type`) VALUES (1, 1), (2, 1), (3, 1), (4, 1), (5, 1), (6, 1), (7, 1), (8, 1)');
\LunarisRankings\Highscores::box(5); // builds the snapshot
$lookups = 0;
$top = \LunarisRankings\Highscores::box(5);
cloud_t4_check(count($top) === 5, 'the box lists 5 characters');
cloud_t4_check($lookups === 0, 'no character loaded again for its link (' . $lookups . ' lookups)');
cloud_t4_check(($top[0]['link'] ?? '') === 'https://lunarisot.example/characters/Knight+Number+H', 'the link as MyAAC builds it: ' . ($top[0]['link'] ?? ''));

cloud_t4_done('cloud_t4_box_links');
