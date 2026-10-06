<?php
// Phase 3 (#2): the login screen's players online ("cacheinfo") and Compendium ("news"), answered by the login server
// (deploy/login-server-overrides/src/database/client_services.go). Adds a player and a GOD to players_online and a
// visible and a hidden website news post for a moment, then checks what the client gets. Needs the local stack.
// Since 2026-10-06 (client chat) also a player character on a staff account (type 4+), on a throwaway account
// ('@p3staff', removed at the end): the website never counts it as online, nor may the login server (it did).
//   tools\php\php.exe deploy\tests\p3_login_screen.php
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
function ask(string $type): array
{
	$ctx = stream_context_create(['http' => ['method' => 'POST', 'header' => "Content-Type: application/json\r\n", 'content' => json_encode(['type' => $type]), 'timeout' => 10, 'ignore_errors' => true]]);
	$body = @file_get_contents('http://127.0.0.1:8088/login.php', false, $ctx);
	return is_string($body) ? (json_decode($body, true) ?? []) : [];
}

$lua = file_get_contents(dirname(__DIR__, 2) . '/server/config.lua');
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);

$player = $db->query("SELECT p.id FROM players p INNER JOIN accounts a ON a.id = p.account_id WHERE p.group_id = 1 AND a.type < 4 AND p.id NOT IN (SELECT player_id FROM players_online) LIMIT 1")->fetchColumn();
$god = $db->query("SELECT id FROM players WHERE group_id >= 4 AND id NOT IN (SELECT player_id FROM players_online) LIMIT 1")->fetchColumn();
$added = [];
$news = [];
// the throwaway staff account (a leftover of a run that was stopped goes first; its character goes with it)
$db->exec("DELETE FROM accounts WHERE email = '@p3staff'");
$staffAccount = null;
try {
	$db->exec("INSERT INTO accounts (name, email, password, type, premdays, lastday, creation, created, email_verified, vip_until) VALUES ('p3staffsample', '@p3staff', '', 4, 0, 0, UNIX_TIMESTAMP(), UNIX_TIMESTAMP(), 1, 0)");
	$staffAccount = (int)$db->lastInsertId();
	$db->exec("INSERT INTO players (name, group_id, account_id, level, vocation, health, healthmax, experience, looktype, mana, manamax, town_id, posx, posy, posz, conditions, cap, sex, created) VALUES ('P3 Staff Sample', 1, $staffAccount, 8, 0, 185, 185, 4200, 128, 90, 90, 8, 0, 0, 7, '', 470, 1, UNIX_TIMESTAMP())");
	$staffPlayer = (int)$db->lastInsertId();

	$before = ask('cacheinfo');
	check(isset($before['playersonline'], $before['twitchstreams'], $before['twitchviewer'], $before['gamingyoutubestreams'], $before['gamingyoutubeviewer'], $before['lastupdatetimestamp']), 'cacheinfo has every field of the client\'s onlinenumbers.json');
	foreach ([$player, $god, $staffPlayer] as $id) {
		if ($id) {
			$db->exec("INSERT INTO players_online (player_id) VALUES (" . (int)$id . ")");
			$added[] = (int)$id;
		}
	}
	$after = ask('cacheinfo');
	check($player && $god && $staffPlayer && $after['playersonline'] === $before['playersonline'] + 1, "players online {$before['playersonline']} -> {$after['playersonline']} with a player, a GOD and a player character on a staff account more (only the player counted)");

	$now = time();
	$ins = $db->prepare("INSERT INTO myaac_news (title, body, type, date, category, player_id, hide) VALUES (?, ?, ?, ?, 1, 0, ?)");
	$ins->execute(['p3 test: visible', '<p>Visible <b>post</b>.</p>', 1, $now, 0]);
	$news[] = (int)$db->lastInsertId();
	$ins->execute(['p3 test: hidden', 'Hidden.', 1, $now, 1]);
	$news[] = (int)$db->lastInsertId();
	$ins->execute(['p3 test: ticker', 'Ticker.', 2, $now, 0]);
	$news[] = (int)$db->lastInsertId();

	$compendium = ask('news');
	$byHeadline = [];
	foreach ($compendium['gamenews'] ?? [] as $entry) {
		$byHeadline[$entry['headline']] = $entry;
	}
	check(isset($compendium['gamenews'], $compendium['isreturner'], $compendium['maxeditdate'], $compendium['showrewardnews'], $compendium['lastupdatetimestamp']), 'news has every field of the client\'s compendium.json');
	$visible = $byHeadline['p3 test: visible'] ?? null;
	check($visible !== null && $visible['message'] === '<p>Visible <b>post</b>.</p>' && $visible['category'] === 'USEFUL INFO' && $visible['type'] === 'REGULAR' && $visible['isread'] === false && $visible['publishdate'] === $now, 'a visible news post is in the Compendium, unread, with its HTML');
	check(!isset($byHeadline['p3 test: hidden']) && !isset($byHeadline['p3 test: ticker']), 'hidden posts and news tickers are not');
	check(($compendium['gamenews'][0]['headline'] ?? '') === 'p3 test: visible' && $compendium['maxeditdate'] >= $now, 'newest first, maxeditdate follows the newest post');
	$keys = array_keys($visible ?? []);
	sort($keys);
	check($keys === ['campaignid', 'category', 'groupheaderid', 'headline', 'id', 'isread', 'message', 'publishdate', 'type', 'unlocklevel'], 'each entry has exactly the fields of a real Compendium entry');
	$viewed = ask('newsviewed');
	check($viewed === [] , 'newsviewed is answered without an error');
} finally {
	foreach ($added as $id) {
		$db->exec("DELETE FROM players_online WHERE player_id = $id");
	}
	if ($news) {
		$db->exec('DELETE FROM myaac_news WHERE id IN (' . implode(',', $news) . ')');
	}
	if ($staffAccount) {
		$db->exec("DELETE FROM accounts WHERE id = $staffAccount AND email = '@p3staff'");
	}
	check((int)$db->query("SELECT COUNT(*) FROM players WHERE name = 'P3 Staff Sample'")->fetchColumn() === 0, 'the throwaway staff account and its character are gone again');
}

echo $failed ? "$failed check(s) failed\n" : "The login screen services are correct\n";
exit($failed ? 1 : 0);
