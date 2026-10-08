<?php
// The website's death lists name a player's summon as tibia.com does (the reward wall chat, 2026-10-08; owner D98 (3)):
// "a fire elemental of <Master>" (player_deaths.killed_by_summon / mostdamage_by_summon, written by the game's death
// script, data/scripts/creaturescripts/player/death.lua, which adds the columns at its start; setup/myaac-bootstrap.php
// adds them too). The character page's Deaths tab (system/pages/characters.php) and Last Kills
// (system/pages/last-kills.php) through tibiaot_death_killer (system/functions_custom.php): a summon's last hit and most
// damage "(soloed)"; a summon's last hit and its master's own most damage as two killers (the code before compared the
// names only and said "(soloed)"); a creature's name escaped. Three made-up death rows of Bot Tester 3 in the local
// database (canary), removed on every path, and the website's cache cleared after them; the columns added as the game
// adds them (a schema change of the shared database where they are missing: tell the busy chats before such a first
// run). A guest's view; nothing else is written. Needs the website (http://127.0.0.1:8080) and the database. The
// Discord bridge's line: p5_discord_bridge.
//   tools\php\php.exe deploy\tests\p5_death_lists.php
const SITE = 'http://127.0.0.1:8080';

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}
function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', (string)file_get_contents(dirname(__DIR__, 2) . '/server/config.lua'), $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}
function page(string $path): string
{
	$ch = curl_init(SITE . $path);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
	$body = (string)curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return $status === 200 ? $body : '';
}

$victim = db()->query("SELECT `id`, `name` FROM `players` WHERE `name` = 'Bot Tester 3'")->fetch();
$master = db()->query("SELECT `name` FROM `players` WHERE `name` = 'Bot Tester 1'")->fetch();
if (!check($victim !== false && $master !== false, 'Bot Tester 3 and Bot Tester 1 are in the local database')) {
	exit(1);
}
$id = (int)$victim['id'];
// (the columns as the game's death script adds them at its start; then MyAAC's cache cleared as a deploy does, which
// now also drops MyAAC's hour-long cache of the database's columns, and Last Kills' two minutes)
db()->exec("ALTER TABLE `player_deaths` ADD COLUMN IF NOT EXISTS `killed_by_summon` VARCHAR(255) NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS `mostdamage_by_summon` VARCHAR(255) NOT NULL DEFAULT ''");
function clearWebsiteCache(): void
{
	exec('"' . PHP_BINARY . '" "' . dirname(__DIR__, 2) . '/setup/myaac-clear-cache.php"', $out, $code);
	check($code === 0, 'MyAAC\'s cache cleared (setup/myaac-clear-cache.php)');
}
// (three made-up rows, a little in the future so they are the newest; this test's own, removed by their times)
$t0 = time() + 3600;
$rows = [
	[$t0, 'Bot Tester 1', 1, 'Bot Tester 1', 1, 'a fire elemental', 'a fire elemental'],
	[$t0 + 1, 'Bot Tester 1', 1, 'Bot Tester 1', 1, 'a fire elemental', ''],
	[$t0 + 2, 'a <b>dragon</b> lord', 0, 'a <b>dragon</b> lord', 0, '', ''],
];
try {
	$insert = db()->prepare("INSERT INTO `player_deaths` (`player_id`, `time`, `level`, `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `unjustified`, `mostdamage_unjustified`, `participants`, `killed_by_summon`, `mostdamage_by_summon`) VALUES (?, ?, 8, ?, ?, ?, ?, 0, 0, '', ?, ?)");
	foreach ($rows as $r) {
		$insert->execute([$id, $r[0], $r[1], $r[2], $r[3], $r[4], $r[5], $r[6]]);
	}
	clearWebsiteCache();
	$link = '#<a href="[^"]*/characters/Bot\+Tester\+1"[^>]*>Bot Tester 1</a>#';

	// the character page's Deaths tab (the newest first)
	$html = page('/characters/' . rawurlencode($victim['name']));
	check($html !== '', 'the character page opens');
	$deaths = [];
	if (preg_match_all('#Killed at level 8 by (.*?)</span></li>#s', $html, $m)) {
		$deaths = array_slice($m[1], 0, 3);
	}
	$third = $deaths[0] ?? '';
	$second = $deaths[1] ?? '';
	$first = $deaths[2] ?? '';
	check(str_starts_with($first, 'a fire elemental of ') && preg_match($link, $first) === 1 && str_contains($first, '(soloed)') && substr_count($first, 'Bot Tester 1') === 1,
		'a summon\'s last hit and most damage: "a fire elemental of Bot Tester 1 (soloed)" (' . strip_tags($first) . ')');
	check(str_starts_with($second, 'a fire elemental of ') && str_contains($second, ' and by ') && substr_count($second, '>Bot Tester 1</a>') === 2 && !str_contains($second, '(soloed)'),
		'a summon\'s last hit and its master\'s own most damage: two killers, not "(soloed)" (' . strip_tags($second) . ')');
	check(str_contains($third, 'a &lt;b&gt;dragon&lt;/b&gt; lord') && !str_contains($third, '<b>dragon</b>'), 'a creature\'s name is escaped (' . $third . ')');

	// Last Kills (the newest first)
	$html = page('/last-kills');
	$kills = [];
	if (preg_match_all('#Bot Tester 3</a> was killed at level <strong>8</strong> by (.*?)\.\s*</#s', $html, $m)) {
		$kills = array_slice($m[1], 0, 3);
	}
	check(str_starts_with($kills[1] ?? '', 'a fire elemental of ') && preg_match($link, $kills[1] ?? '') === 1, 'Last Kills: "was killed at level 8 by a fire elemental of Bot Tester 1" (' . strip_tags($kills[1] ?? '') . ')');
	check(str_contains($kills[0] ?? '', 'a &lt;b&gt;dragon&lt;/b&gt; lord'), 'Last Kills: a creature\'s name is escaped (' . ($kills[0] ?? '') . ')');
} finally {
	$delete = db()->prepare('DELETE FROM `player_deaths` WHERE `player_id` = ? AND `time` BETWEEN ? AND ?');
	$delete->execute([$id, $t0, $t0 + 2]);
	$left = db()->prepare('SELECT COUNT(*) FROM `player_deaths` WHERE `player_id` = ? AND `time` BETWEEN ? AND ?');
	$left->execute([$id, $t0, $t0 + 2]);
	check((int)$left->fetchColumn() === 0, 'the test\'s death rows are gone');
	// (and from Last Kills' two-minute cache, which this test's own visit filled with them)
	clearWebsiteCache();
}
echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
exit($failed ? 1 : 0);
