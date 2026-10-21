<?php
// Cloud T4-05 (2026-10-17): a highscores rebuild that fails keeps the last snapshot. The lists are snapshots rebuilt
// at most every 10 minutes by the first visitor after that (Highscores::meta), and the right column's Top 5 box asks
// for the experience list on every page. Two faults: a source query that failed for any reason (a lost connection, a
// statement killed) read as an empty list, so the rebuild wiped the list for 10 minutes (and the box on every page);
// a rebuild that threw (a deadlock on the insert) left meta() and the box, a blank page on the whole site, tried again
// by every request. Runs the real Highscores class on a SQLite stand-in that fails chosen statements: no server.
//   php deploy/tests/cloud_t4_highscores_failure.php [Highscores.php to test]
//   (or CLOUD_T4_HIGHSCORES=<path>); base: git show 1ce50bcf:website/plugins/lunaris-rankings/lib/Highscores.php

require __DIR__ . '/cloud_t4_lib.php';

$highscores = cloud_t4_path(1, 'CLOUD_T4_HIGHSCORES', 'website/plugins/lunaris-rankings/lib/Highscores.php');

function getPlayerLink(string $name, bool $generate = true): string
{
	return '/characters/' . rawurlencode($name);
}
function getLink($page, $action = null): string
{
	return '/' . $page;
}
function tibiaot_outfit_url(int $type, int $addons = 0, int $head = 0, int $body = 0, int $legs = 0, int $feet = 0): string
{
	return '/outfit?id=' . $type;
}
require $highscores;

use LunarisRankings\Highscores;

$db = new CloudT4Db();
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `level` INT, `vocation` INT, `experience` INT, `group_id` INT, `account_id` INT,
	`looktype` INT DEFAULT 128, `lookhead` INT DEFAULT 0, `lookbody` INT DEFAULT 0, `looklegs` INT DEFAULT 0, `lookfeet` INT DEFAULT 0, `lookaddons` INT DEFAULT 0)');
$db->exec("INSERT INTO `players` (`id`, `name`, `level`, `vocation`, `experience`, `group_id`, `account_id`) VALUES
	(1, 'Aldo', 300, 8, 440000000, 1, 1), (2, 'Bera', 250, 5, 255000000, 1, 2), (3, 'Cyro', 200, 6, 130000000, 1, 3)");
// (the website stability 2 chat, 2026-10-21: the lists leave out staff accounts, S-02: the accounts table, all players')
$db->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY, `type` INT)');
$db->exec('INSERT INTO `accounts` VALUES (1, 1), (2, 1), (3, 1)');
$box = static function (): array {
	try {
		return ['top' => array_column(Highscores::box(5), 'name'), 'error' => null];
	} catch (Throwable $e) {
		return ['top' => [], 'error' => $e->getMessage()];
	}
};
$age = static fn() => $db->exec('UPDATE `lunaris_highscores_meta` SET `built_at` = `built_at` - ' . (Highscores::TTL + 60));

$r = $box();
cloud_t4_check($r['top'] === ['Aldo', 'Bera', 'Cyro'], 'the Top 5 box from a first snapshot: ' . implode(', ', $r['top']));

// 1. the snapshot is due again and the source read fails (MariaDB 2006, the server went away)
$age();
$db->failOn = ['/p\.`experience` AS `v`, 0 AS `t` FROM `players` p WHERE /' => 2006]; // (the website stability 2 chat: the source's own start, its end has the accounts' rule since S-02)
$r = $box();
cloud_t4_check($r['error'] === null && $r['top'] === ['Aldo', 'Bera', 'Cyro'], 'a failed source read keeps the last snapshot (box: ' . ($r['error'] ?? implode(', ', $r['top']) ?: 'empty') . ')');
cloud_t4_check(Highscores::count('experience', null) === 3, 'the list still has its 3 characters (' . Highscores::count('experience', null) . ')');
$tries = $db->failures;
$box();
$box();
cloud_t4_check($db->failures === $tries, 'the next page views do not try the rebuild again before 10 minutes (' . ($db->failures - $tries) . ' more tries)');

// 2. due again; this time the rebuild's insert fails (MariaDB 1213, a deadlock)
$db->failOn = ['/^INSERT INTO `lunaris_highscores` \(/' => 1213];
$age();
$r = $box();
cloud_t4_check($r['error'] === null, 'a rebuild that throws is no error on the page (' . ($r['error'] ?? 'none') . ')');
cloud_t4_check($r['top'] === ['Aldo', 'Bera', 'Cyro'], 'and the box still shows the last snapshot: ' . (implode(', ', $r['top']) ?: 'empty'));
$tries = $db->failures;
$box();
cloud_t4_check($db->failures === $tries, 'not tried again by the next page view (' . ($db->failures - $tries) . ' more tries)');

// 2b. due again; the rebuild fails and so does the write that delays the next try (MariaDB 1205, a lock wait)
$db->failOn = [];
$age();
$db->failOn = ['/^INSERT INTO `lunaris_highscores` \(/' => 1213, '/^UPDATE `lunaris_highscores_meta`/' => 1205];
$r = $box();
cloud_t4_check($r['error'] === null && $r['top'] === ['Aldo', 'Bera', 'Cyro'], 'a failed rebuild whose fallback write fails too is still no error on the page (' . ($r['error'] ?? implode(', ', $r['top'])) . ')');

// 3. a list whose table the game has not made yet is still simply empty (MariaDB 1146)
$db->failOn = ['/JOIN `lunaris_hunts_players`/' => 1146];
try {
	$meta = Highscores::meta('moonmarks', time());
	cloud_t4_check((int)$meta['total'] === 0 && Highscores::count('moonmarks', null) === 0, 'a list whose table is not made yet is empty, no error');
} catch (Throwable $e) {
	cloud_t4_check(false, 'a list whose table is not made yet is empty, no error (' . $e->getMessage() . ')');
}

// 4. once the database answers again, the next rebuild after 10 minutes takes the new values
$db->failOn = [];
$db->exec("UPDATE `players` SET `experience` = 999000000, `level` = 400 WHERE `id` = 3");
$age();
$r = $box();
cloud_t4_check($r['top'] === ['Cyro', 'Aldo', 'Bera'], 'the next rebuild works again: ' . implode(', ', $r['top']));

cloud_t4_done('cloud_t4_highscores_failure');
