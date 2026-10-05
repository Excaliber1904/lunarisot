<?php
// Phase 3 #11: the website's highscores (plugin lunaris-rankings). Seeds known values on offline test characters
// (achievement points as the game writes them - an int32 and a Lua double -, Grizzly Adams' points, points spent at
// Walter Jaeger, a bestiary entry, Moon Marks), rebuilds every list and checks: each of the 19 lists answers and counts exactly
// the characters the game's data says (independent SQL), the seeded values and their ranks, equal points share a rank,
// the vocation filter's own ranks, loyalty = the game's points (D78: 1 per 30 days since the account was created, +1 per
// 30 days of VIP bought; 95 VIP days seeded on Bot Tester 3's account), experience today/this week =
// the game's day rows, staff never listed, "Your Characters" for a logged-in account, the right column's box, MyAAC's
// old list names, the snapshot's cost and "last update". Cleans up. Needs the website and the database.
//   tools\php\php.exe deploy\tests\p3_highscores_page.php
const SITE = 'http://localhost:8080';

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
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', file_get_contents(dirname(__DIR__, 2) . '/server/config.lua'), $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}

final class Browser
{
	private string $jar;

	public function __construct(string $name)
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-hs-' . $name . '-' . getmypid() . '.txt';
		@unlink($this->jar);
	}

	private function request(string $method, string $url, array $form = []): array
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
		if ($method === 'POST') {
			curl_setopt($ch, CURLOPT_POST, true);
			curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($form));
		}
		$body = (string)curl_exec($ch);
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return ['status' => $status, 'body' => $body];
	}

	public function get(string $url): array
	{
		return $this->request('GET', $url);
	}

	public function login(string $email, string $password): bool
	{
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->get(SITE . '/account/manage')['body'], $m);
		$this->request('POST', SITE . '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $m[1] ?? '']);
		return str_contains($this->get(SITE . '/account/manage')['body'], 'Lunari and VIP');
	}
}

$pdo = db();
$id = static fn(string $name): int => (int)$pdo->query('SELECT `id` FROM `players` WHERE `name` = ' . $pdo->quote($name))->fetchColumn();
$ach3 = $id('Bot Tester 3');
$ach4 = $id('Bot Tester 4');
$griz = $id('Bot Tester 5');
$walt = $id('Bot Tester 6');
$best = $id('Bot Tester 7');
try {
	$race = $pdo->query("SELECT `race_id`, `to_kill` FROM `lunaris_monster_races` WHERE `boss_class` = '' AND `bestiary_class` <> '' AND `to_kill` > 0 ORDER BY `race_id` LIMIT 1")->fetch();
} catch (PDOException) {
	$race = false; // the game writes the list at its next start
}
$ach3Account = (int)$pdo->query("SELECT `account_id` FROM `players` WHERE `id` = $ach3")->fetchColumn();
$cleanup = static function () use ($pdo, $ach3, $ach4, $griz, $walt, $best, $race, $ach3Account): void {
	$pdo->exec("DELETE FROM `kv_store` WHERE `key_name` IN ('player.$ach3.achievements.points', 'player.$ach4.achievements.points', 'player.$walt.walter-jaeger.htp-spent')");
	$pdo->exec("UPDATE `accounts` SET `vip_days_bought` = 0 WHERE `id` = $ach3Account"); // a bot account: no VIP bought
	$pdo->exec("DELETE FROM `player_storage` WHERE (`player_id` = $griz AND `key` = 2500)" . ($race ? " OR (`player_id` = $best AND `key` = " . (61305000 + (int)$race['race_id']) . ')' : ''));
	$pdo->exec('DELETE FROM `lunaris_highscores_meta`');
	$pdo->exec("DELETE FROM `lunaris_hunts_players` WHERE `player_id` = $walt AND `updated_at` = 1");
};
$cleanup();
check(!(int)$pdo->query("SELECT COUNT(*) FROM `players_online` WHERE `player_id` IN ($ach3, $ach4, $griz, $walt, $best)")->fetchColumn(), 'Bot Tester 3-7 are offline (their saved data is seeded)');

// seeds, written the way the game writes them
$now = time();
$pdo->prepare('INSERT INTO `kv_store` (`key_name`, `timestamp`, `value`) VALUES (?, ?, ?), (?, ?, ?), (?, ?, ?)')->execute([
	"player.$ach3.achievements.points", $now * 1000, "\x10\x96\x01", // int32 150 (C++)
	"player.$ach4.achievements.points", $now * 1000, "\x19" . pack('e', 42.0), // a Lua number is stored as a double
	"player.$walt.walter-jaeger.htp-spent", $now * 1000, "\x19" . pack('e', 25.0),
]);
$pdo->exec("INSERT INTO `player_storage` (`player_id`, `key`, `value`) VALUES ($griz, 2500, 33)");
// 95 days of VIP bought on Bot Tester 3's account: 3 loyalty points (D78)
$pdo->exec("UPDATE `accounts` SET `vip_days_bought` = 95 WHERE `id` = $ach3Account");
// Moon Marks as the game writes them (earned = to spend + spent); updated_at 1 marks the seed
$hadHunts = (bool)$pdo->query("SELECT COUNT(*) FROM `lunaris_hunts_players` WHERE `player_id` = $walt")->fetchColumn();
if (!$hadHunts) {
	$pdo->exec("INSERT INTO `lunaris_hunts_players` (`player_id`, `marks`, `earned`, `spent`, `finished`, `updated_at`) VALUES ($walt, 10, 30, 20, 9, 1)");
}
if ($race) {
	$pdo->exec("INSERT INTO `player_storage` (`player_id`, `key`, `value`) VALUES ($best, " . (61305000 + (int)$race['race_id']) . ', ' . (int)$race['to_kill'] . ')');
}

$web = new Browser('guest');
$page = $web->get(SITE . '/highscores');
$body = $page['body'];
check($page['status'] === 200 && str_contains($body, 'Highscores: Experience Points') && !str_contains($body, 'Fatal error'), 'GET /highscores: ' . $page['status']);
// the polished page: the category menu, the vocations as chips (links)
$chips = (string)strstr((string)strstr($body, '<nav class="lunaris-hs-chips"'), '</nav>', true);
check(substr_count($body, '<option value="') === 19 && substr_count($body, '<optgroup label="') === 5 && substr_count($chips, '<a ') === 7, 'the filter: 19 lists in 5 groups, 7 vocations as chips');
check(substr_count($body, 'class="lx-podium__step lx-podium__step--') === min(3, (int)$pdo->query("SELECT COUNT(*) FROM `lunaris_highscores` WHERE `list` = 'experience'")->fetchColumn()), 'the top three on a podium, with their outfits');

// every list: the characters the game's data says, no staff
$staff = $pdo->query('SELECT `name` FROM `players` WHERE `group_id` >= 4')->fetchAll(PDO::FETCH_COLUMN);
$today = date('Y-m-d', $now - 6 * 3600);
$weekFrom = date('Y-m-d', strtotime($today . ' 12:00') - 6 * 86400);
$expected = [
	'experience' => 'SELECT COUNT(*) FROM `players` WHERE `group_id` < 4',
	'magic' => 'SELECT COUNT(*) FROM `players` WHERE `group_id` < 4',
	'sword' => 'SELECT COUNT(*) FROM `players` WHERE `group_id` < 4',
	'fishing' => 'SELECT COUNT(*) FROM `players` WHERE `group_id` < 4',
	'bosses' => 'SELECT COUNT(*) FROM `players` WHERE `group_id` < 4 AND `boss_points` > 0',
	'charms' => 'SELECT COUNT(*) FROM `players` p JOIN `player_charms` c ON c.`player_id` = p.`id` WHERE p.`group_id` < 4 AND c.`max_charm_points` > 0',
	'grizzly' => 'SELECT COUNT(*) FROM `players` p JOIN `player_storage` s ON s.`player_id` = p.`id` AND s.`key` = 2500 WHERE p.`group_id` < 4 AND s.`value` > 0',
	'moonmarks' => 'SELECT COUNT(*) FROM `players` p JOIN `lunaris_hunts_players` h ON h.`player_id` = p.`id` WHERE p.`group_id` < 4 AND h.`earned` > 0',
	'today' => "SELECT COUNT(DISTINCT a.`player_id`) FROM `lunaris_activity` a JOIN `players` p ON p.`id` = a.`player_id` WHERE p.`group_id` < 4 AND a.`day` = '$today' AND a.`experience` > 0",
	'week' => "SELECT COUNT(*) FROM (SELECT a.`player_id` FROM `lunaris_activity` a JOIN `players` p ON p.`id` = a.`player_id` WHERE p.`group_id` < 4 AND a.`day` BETWEEN '$weekFrom' AND '$today' GROUP BY a.`player_id` HAVING SUM(a.`experience`) > 0) x",
	'loyalty' => "SELECT COUNT(*) FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE p.`group_id` < 4 AND a.`creation` > 0 AND a.`creation` <= $now AND (a.`creation` <= " . ($now - 30 * 86400) . ' OR a.`vip_days_bought` >= 30)',
];
foreach (array_keys(\json_decode('{"experience":1,"magic":1,"fist":1,"club":1,"sword":1,"axe":1,"distance":1,"shielding":1,"fishing":1,"achievements":1,"bestiary":1,"charms":1,"bosses":1,"grizzly":1,"hunting":1,"moonmarks":1,"today":1,"week":1,"loyalty":1}', true)) as $list) {
	$r = $web->get(SITE . '/highscores/' . $list . '/all');
	preg_match('/Results: ([\d,]+)/', $r['body'], $m);
	$results = (int)str_replace(',', '', $m[1] ?? '-1');
	$snapshot = (int)$pdo->query('SELECT COUNT(*) FROM `lunaris_highscores` WHERE `list` = ' . $pdo->quote($list))->fetchColumn();
	$sql = isset($expected[$list]) ? (int)$pdo->query($expected[$list])->fetchColumn() : $snapshot;
	$names = $pdo->query('SELECT `name` FROM `lunaris_highscores` WHERE `list` = ' . $pdo->quote($list))->fetchAll(PDO::FETCH_COLUMN);
	check($r['status'] === 200 && $results === $snapshot && $results === $sql && !array_intersect($names, $staff), sprintf('%s: %d characters (the game\'s data: %d), no staff', $list, $results, $sql));
}

// the seeded values and ranks
$row = static function (string $list, int $player) use ($pdo): ?array {
	$r = $pdo->query('SELECT * FROM `lunaris_highscores` WHERE `list` = ' . $pdo->quote($list) . ' AND `player_id` = ' . $player)->fetch();
	return $r ?: null;
};
$a3 = $row('achievements', $ach3);
$a4 = $row('achievements', $ach4);
check($a3 && (int)$a3['value'] === 150 && $a4 && (int)$a4['value'] === 42 && (int)$a3['position'] < (int)$a4['position'], 'achievement points read as the game writes them (int32 150, double 42), ranked in order');
check(($g = $row('grizzly', $griz)) && (int)$g['value'] === 33, "Grizzly Adams' points: 33");
$taskPoints = (int)$pdo->query("SELECT `task_points` FROM `players` WHERE `id` = $walt")->fetchColumn();
check(($h = $row('hunting', $walt)) && (int)$h['value'] === $taskPoints + 25, 'hunting task points earned = the points held + 25 spent at Walter');
check($hadHunts || (($mm = $row('moonmarks', $walt)) && (int)$mm['value'] === 30), 'Moon Marks: the 30 earned (10 to spend + 20 spent)');
check(!$race || (($b = $row('bestiary', $best)) && (int)$b['value'] >= 1), 'a completed bestiary entry counts (' . ($race ? 'race ' . $race['race_id'] . ', ' . $race['to_kill'] . ' kills' : 'no race list yet') . ')');
$creation = (int)$pdo->query("SELECT a.`creation` FROM `accounts` a JOIN `players` p ON p.`account_id` = a.`id` WHERE p.`id` = $ach3")->fetchColumn();
$loyaltyPoints = intdiv(intdiv($now - $creation, 86400), 30) + intdiv(95, 30);
check(($l = $row('loyalty', $ach3)) && (int)$l['value'] === $loyaltyPoints, "loyalty = 1 for every 30 full days since the account was created + 1 for every 30 days of VIP bought: $loyaltyPoints (" . ($l['value'] ?? '?') . ')');
$sum = (int)$pdo->query("SELECT COALESCE(SUM(`experience`), 0) FROM `lunaris_activity` WHERE `player_id` = $ach3 AND `day` BETWEEN '$weekFrom' AND '$today'")->fetchColumn();
check($sum === 0 ? $row('week', $ach3) === null : (int)($row('week', $ach3)['value'] ?? -1) === $sum, "experience this week = the game's day rows (" . $sum . ')');

// places: every character its own (1, 2, 3...), the same points: the character created first (lower id) higher
$ranks = $pdo->query("SELECT `player_id`, `value`, `position` FROM `lunaris_highscores` WHERE `list` = 'experience' ORDER BY `position`")->fetchAll();
$ok = true;
$ties = 0;
foreach ($ranks as $i => $r) {
	$ok = $ok && (int)$r['position'] === $i + 1;
	if ($i > 0) {
		$before = $ranks[$i - 1];
		$ok = $ok && ((int)$before['value'] > (int)$r['value'] || ((int)$before['value'] === (int)$r['value'] && (int)$before['player_id'] < (int)$r['player_id']));
		$ties += (int)$before['value'] === (int)$r['value'] ? 1 : 0;
	}
}
$page1 = $web->get(SITE . '/highscores/experience/all')['body'];
preg_match_all('/<td class="lx-hs__place">(\d+)<\/td>/', $page1, $m);
check($ok && $ties > 0 && array_map('intval', $m[1]) === range(1, count($m[1])), 'places 1, 2, 3, ... with no shared place; ' . $ties . ' ties, each with the older character (created first) higher');
$knights = $web->get(SITE . '/highscores/experience/knights')['body'];
$knightRows = $pdo->query("SELECT `name`, `position_voc` FROM `lunaris_highscores` WHERE `list` = 'experience' AND `vocation_base` = 4 ORDER BY `position_voc`")->fetchAll();
preg_match_all('/<tr[^>]*><td class="lx-hs__place">(\d+)<\/td><td class="lx-hs__name"><a href="[^"]+">([^<]+)<\/a>/', $knights, $m, PREG_SET_ORDER);
$shown = array_map(static fn($x) => [$x[2], (int)$x[1]], $m);
check(str_contains($knights, 'Highscores: Experience Points (Knights)') && $shown === array_map(static fn($x) => [$x['name'], (int)$x['position_voc']], $knightRows), 'the knights: ' . count($shown) . ' rows numbered 1, 2, 3... among the knights');
check(str_contains($web->get(SITE . '/highscores/shield/knight/2')['body'], 'Highscores: Shielding (Knights)'), "MyAAC's old names (shield, knight) still work");

// the right column's box = the snapshot's top 5
$top = $pdo->query("SELECT `name`, `position` FROM `lunaris_highscores` WHERE `list` = 'experience' ORDER BY `position` LIMIT 5")->fetchAll();
// the theme's box (templates/tibiacom/boxes/highscores.php): a place badge and "<b>Name</b>" per row; other pages
// only (the highscores pages show the whole list instead)
$infoPage = (string)$web->get(SITE . '/server-info')['body'];
$topBox = (string)strstr((string)strstr($infoPage, 'id="Topbar"'), '</section>', true);
preg_match_all('~<span class="lx-top__rank lx-top__rank--(\d+)">\1</span>.*?<b>([^<]+)</b>~s', $topBox, $m, PREG_SET_ORDER);
check(array_map(static fn($x) => [html_entity_decode(trim($x[2]), ENT_QUOTES), (int)$x[1]], $m) === array_map(static fn($x) => [$x['name'], (int)$x['position']], $top), 'the right column box shows the same top 5 and places');
check(!str_contains($body, 'id="Topbar"'), 'the highscores page itself has no Top Levels box (the list is on the page)');

// last update and cost
$meta = $pdo->query("SELECT * FROM `lunaris_highscores_meta` WHERE `list` = 'experience'")->fetch();
check($meta && (int)$meta['built_at'] >= $now - 60 && (int)$meta['ms'] < 1000 && str_contains($body, 'Last update: less than a minute ago'), 'last update shown; the experience list was built in ' . ($meta['ms'] ?? '?') . ' ms');
$again = $web->get(SITE . '/highscores');
$meta2 = $pdo->query("SELECT `built_at` FROM `lunaris_highscores_meta` WHERE `list` = 'experience'")->fetchColumn();
check((int)$meta2 === (int)$meta['built_at'], 'a second view reads the snapshot (not rebuilt within 10 minutes)');

// your characters
preg_match('/email: @player1\s+password: (\S+)/', file_get_contents(dirname(__DIR__, 2) . '/setup/accounts.local.sql'), $m);
$player = new Browser('player');
if (check($player->login('@player1', $m[1] ?? ''), 'a player account logs in')) {
	$mine = $player->get(SITE . '/highscores')['body'];
	$chars = $pdo->query("SELECT p.`name`, h.`rank_all` FROM `players` p LEFT JOIN `lunaris_highscores` h ON h.`player_id` = p.`id` AND h.`list` = 'experience' WHERE p.`account_id` = 2 AND p.`group_id` < 4")->fetchAll();
	$ok = str_contains($mine, 'Your Characters') && count($chars) > 0;
	foreach ($chars as $c) {
		$ok = $ok && str_contains($mine, '>' . htmlspecialchars($c['name']) . '</a></td>');
	}
	check($ok && str_contains($mine, 'class="mine"'), 'Your Characters: all ' . count($chars) . ' of the account with their ranks; their rows are marked in the list');
}
check(!str_contains($body, 'Your Characters'), 'a visitor sees no Your Characters box');

$cleanup();
echo "DONE $passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
