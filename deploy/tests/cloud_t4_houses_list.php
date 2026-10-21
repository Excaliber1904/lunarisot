<?php
// Cloud T4-07 (2026-10-17): the Houses list makes no query per rented house. houses.php has every owner's name from
// one query, then built each "Rented by" link with getPlayerLink(), which loads the character again by name: one
// query per rented house on every view of /houses, which opens on Thais's list (the B-04 class, fixed on the online
// list in 5ebfa4f2). Runs the real page with the PHP CLI on the SQLite stand-in; getPlayerLink is a stand-in that
// counts its calls and gives MyAAC's link: no server.
//   php deploy/tests/cloud_t4_houses_list.php [houses.php to test]
//   (or CLOUD_T4_HOUSES=<path>); base: git show 1ce50bcf:website/system/pages/houses.php

require __DIR__ . '/cloud_t4_lib.php';

$page = cloud_t4_path(1, 'CLOUD_T4_HOUSES', 'website/system/pages/houses.php');
define('MYAAC', true);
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
function generateLink($url, $name, $blank = false): string
{
	return '<a href="' . $url . '"' . ($blank ? ' target="_blank"' : '') . '>' . $name . '</a>';
}
function escapeHtml(string $html): string
{
	return htmlspecialchars($html, ENT_QUOTES, 'UTF-8');
}
/** MyAAC's getPlayerLink(): a character loaded by its name (a query), then the link. */
function getPlayerLink($name, $generate = true): string
{
	global $db, $lookups;
	$lookups++;
	$row = $db->query('SELECT `name` FROM `players` WHERE `name` = ' . $db->quote($name))->fetch();
	if (!$row) {
		return '(error)';
	}
	$url = BASE_URL . 'characters/' . urlencode($row['name']);
	return $generate ? generateLink($url, $row['name']) : $url;
}
function getHouseLink($name, $generate = true): string
{
	return BASE_URL . 'houses/' . urlencode($name);
}

$config = ['lua' => ['houseRentPeriod' => 'weekly'], 'towns' => [1 => 'Venore', 2 => 'Thais']];
$twig = new class {
	public array $vars = [];
	public function display(string $template, array $vars = []): void
	{
		$this->vars = $vars;
	}
};
$db = new CloudT4Db();
$db->exec('CREATE TABLE `houses` (`id` INTEGER PRIMARY KEY, `owner` INT, `paid` INT, `name` VARCHAR(255), `rent` INT, `town_id` INT, `size` INT, `beds` INT, `guildid` INT)');
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `account_id` INT)');
$db->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY)');
$db->exec('INSERT INTO `accounts` VALUES (1)');
for ($i = 1; $i <= 60; $i++) {
	$owner = $i <= 40 ? 100 + $i : 0;
	if ($owner) {
		$db->exec("INSERT INTO `players` VALUES ($owner, 'Owner " . chr(64 + ($i % 26) + 1) . chr(97 + intdiv($i, 26)) . "', 1)");
	}
	$db->exec("INSERT INTO `houses` VALUES ($i, $owner, 0, 'Thais Street $i', 1000, 2, 20, 1, 0)");
}

$_REQUEST = $_GET = $_POST = [];
ob_start();
(static function () use ($page, $db, $twig, $config) {
	require $page;
})();
ob_end_clean();
$houses = $twig->vars['houses'] ?? [];
cloud_t4_check(count($houses) === 60, 'the first view lists Thais\'s 60 houses (' . count($houses) . ')');
cloud_t4_check($lookups === 0, 'no character loaded again per rented house (' . $lookups . ' lookups)');
$first = $houses[0]['rentedBy'] ?? '';
cloud_t4_check($first === 'Rented by <a href="https://lunarisot.example/characters/Owner+Ba">Owner Ba</a>', 'the owner\'s link as before: ' . $first);
cloud_t4_check(count(array_filter($houses, static fn($h) => $h['rentedBy'] === 'Free')) === 20, '20 free houses');

cloud_t4_done('cloud_t4_houses_list');
