<?php
// Phase 3 #5 (D27): Moon Hunts on the website (plugin lunaris-rankings: /moonhunts, the character page's box, the
// Moon Marks highscore, the Hall of Fame's hunting goals, the menu). Seeds Moon Marks on three offline test characters
// the way the game writes them (Bot Tester 3: 2,500 earned = 300 + 2,200 spent, a running and a finished hunt; Bot
// Tester 4 and 5: 600 each, a tie: the older character first) and checks every box against the game's tables: every
// hunt and offer listed, the ranks and their unlocks, the shop's total, the top hunters in order with their rank,
// "Your Characters" for a logged-in account with the running hunts and the Marks adding up, the character page, the
// highscore list, and the Hall of Fame. Cleans up. Needs the website, the database and the game's tables.
//   tools\php\php.exe deploy\tests\p3_moon_hunts_page.php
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
		$this->jar = sys_get_temp_dir() . '/lunaris-mh-' . $name . '-' . getmypid() . '.txt';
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
$b3 = $id('Bot Tester 3');
$b4 = $id('Bot Tester 4');
$b5 = $id('Bot Tester 5');
$ids = "$b3, $b4, $b5";

try {
	$catalog = $pdo->query('SELECT * FROM `lunaris_hunts_catalog` ORDER BY `list`, `position`')->fetchAll();
	$offers = $pdo->query('SELECT * FROM `lunaris_hunts_offers` ORDER BY `position`')->fetchAll();
	$ranks = $pdo->query('SELECT * FROM `lunaris_hunts_ranks` ORDER BY `position`')->fetchAll();
} catch (PDOException) {
	$catalog = $offers = $ranks = [];
}
if (!check(count($catalog) === 64 && count($offers) === 14 && count($ranks) === 6, sprintf("the game's tables: %d hunts, %d offers, %d ranks", count($catalog), count($offers), count($ranks)))) {
	exit(1);
}
check($b3 > 0 && $b4 > $b3 && $b5 > $b4 && !(int)$pdo->query("SELECT COUNT(*) FROM `players_online` WHERE `player_id` IN ($ids)")->fetchColumn(), 'Bot Tester 3, 4, 5 exist (created in that order) and are offline');
$before = (int)$pdo->query("SELECT COUNT(*) FROM `lunaris_hunts_players` WHERE `player_id` IN ($ids)")->fetchColumn() + (int)$pdo->query("SELECT COUNT(*) FROM `lunaris_hunts_progress` WHERE `player_id` IN ($ids)")->fetchColumn();
if (!check($before === 0, 'Bot Tester 3-5 have no Moon Hunts of their own (the seeds are removed afterwards)')) {
	exit(1);
}
$cleanup = static function () use ($pdo, $ids): void {
	$pdo->exec("DELETE FROM `lunaris_hunts_players` WHERE `player_id` IN ($ids)");
	$pdo->exec("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` IN ($ids)");
	$pdo->exec("DELETE FROM `lunaris_highscores_meta` WHERE `list` = 'moonmarks'");
};

// seeds, as the game writes them
$pdo->exec("INSERT INTO `lunaris_hunts_players` (`player_id`, `marks`, `earned`, `spent`, `finished`, `first_clears`, `updated_at`) VALUES
	($b3, 300, 2500, 2200, 400, 50, UNIX_TIMESTAMP()), ($b4, 100, 600, 500, 120, 30, UNIX_TIMESTAMP()), ($b5, 600, 600, 0, 110, 30, UNIX_TIMESTAMP())");
$pdo->exec("INSERT INTO `lunaris_hunts_progress` (`player_id`, `hunt_id`, `slot`, `kills`, `base_exp`, `rest_until`, `times_done`) VALUES
	($b3, 'dragons', 1, 123, 86100, 0, 4), ($b3, 'hydras', 2, 400, 840000, 0, 2), ($b3, 'trolls', 0, 50, 1000, 0, 9)");
$pdo->exec("DELETE FROM `lunaris_highscores_meta` WHERE `list` = 'moonmarks'");

try {
	$web = new Browser('guest');
	$page = $web->get(SITE . '/moonhunts');
	$body = $page['body'];
	check($page['status'] === 200 && !preg_match('/(Fatal error|Warning:|Notice:|Deprecated:)/', $body), 'GET /moonhunts: ' . $page['status'] . ', no PHP messages');
	foreach (['Moon Hunts', 'How It Works', 'Hunter Ranks', 'Orion&#039;s Shop', 'The Hunts', 'Top Hunters'] as $box) {
		check(str_contains($body, '>' . $box . '<'), 'box: ' . html_entity_decode($box, ENT_QUOTES));
	}
	// the top: four facts with sprites, the jump bar on this page's own path (MyAAC's <base href> would send "#x" home)
	check(substr_count($body, 'class="mh-card"') === 4 && str_contains($body, '<b>64 hunts</b>') && str_contains($body, '6 lists, level 8-500+') && str_contains($body, '<b>3 at once</b>') && str_contains($body, '<b>20 h rest</b>'), 'the top: 4 fact cards (64 hunts, 6 lists from level 8-500+, 3 at once, 20 h rest)');
	check(preg_match_all('/href="\/moonhunts#(how|ranks|shop|hunts|top)"/', $body) === 5 && !preg_match('/<a href="#/', $body), 'the jump bar links this page (no bare "#" anchors)');
	check(substr_count($body, 'class="mh-step"') === 4 && substr_count($body, '<li>') >= 6, 'how it works: 4 steps and the good-to-know list');
	$missing = array_filter($catalog, static fn($h) => !str_contains($body, '<b>' . htmlspecialchars($h['name'], ENT_QUOTES) . '</b>'));
	check(!$missing, 'all 64 open hunts are listed' . ($missing ? ' (missing: ' . implode(', ', array_column($missing, 'name')) . ')' : ''));
	check(str_contains($body, '<b>Cobra Bastion</b>') && !str_contains($body, 'Nimmersatt'), 'Cobra Bastion is offered (the boat since 2026-10-01), the closed Nimmersatt\'s Dragons is not');
	$who = array_filter($catalog, static fn($h) => !str_contains($body, '<div class="who">' . htmlspecialchars(str_replace('|', ', ', $h['creatures']), ENT_QUOTES) . '</div>'));
	check(!$who && substr_count($body, 'class="mh-hunt"') === 64 && substr_count($body, '<div class="pic"><img src="images/monsters/animated/') >= 60, 'every hunt names all its creatures, with an animated creature picture');
	check(substr_count($body, 'class="mh-list"') === 6 && substr_count($body, 'data-list="') === 6 && str_contains($body, 'Level 500+ &middot; 6 hunts') && str_contains($body, 'mh-badge first" title="The first time you finish it">First time: 12'), 'six list buttons; list 6 pays 6, 12 the first time');
	$offerNames = array_filter($offers, static fn($o) => $o['kind'] !== 'addon');
	$missing = array_filter($offerNames, static fn($o) => !str_contains($body, '<b>' . htmlspecialchars($o['name'], ENT_QUOTES) . '</b>'));
	check(!$missing && substr_count($body, 'class="mh-offer"') + substr_count($body, 'class="mh-offer wide"') === 10 && substr_count($body, '<span>Addon ') === 4, 'the shop: 6 mounts, 2 outfits with their 4 addons, 2 extras');
	$total = array_sum(array_map(static fn($o) => $o['kind'] === 'wildcards' ? 0 : (int)$o['price'], $offers));
	check($total === 5550 && preg_match('/Everything together: <img[^>]+>5,550 Moon Marks/', $body) === 1 && str_contains($body, 'At most 10 a week'), 'the shop: everything together 5,550 Moon Marks; wildcards at most 10 a week');
	check(preg_match('/<b>Tracker<\/b><div class="need"><img[^>]+>50<\/div><div class="opens"><img[^>]+title="Moon Backpack"\/><img[^>]+title="Boisterous Bull"\/><\/div>/', $body) === 1, 'ranks: Tracker at 50 opens the Moon Backpack and the Boisterous Bull');
	// owner, 2026-10-02: the rank icons were "way too tiny": outfits and mounts as their figure only (trimmed), up to 48 px
	check(preg_match('#<img src="[^"]*(-t\.gif|trim=1)[^"]*" alt="" title="Boisterous Bull"/>#', $body) === 1 && str_contains($body, '.mh-rank .opens img { max-width: 48px; max-height: 48px;'), 'ranks: mounts and outfits as trimmed icons, up to 48 px');

	// top hunters: 2,500 first; 600 and 600: the older character first
	$p3 = strpos($body, '>Bot Tester 3</a>');
	$p4 = strpos($body, '>Bot Tester 4</a>');
	$p5 = strpos($body, '>Bot Tester 5</a>');
	check($p3 !== false && $p4 !== false && $p5 !== false && $p3 < $p4 && $p4 < $p5, 'top hunters: Bot Tester 3 (2,500), then 4 and 5 (600 each, the older character first)');
	check(preg_match('/>Bot Tester 3<\/a>.*?Lunar Legend.*?2,500.*?400/s', $body) === 1 && preg_match('/>Bot Tester 4<\/a>.*?Moonhunter.*?600/s', $body) === 1, 'their ranks: Lunar Legend at 2,500, Moonhunter at 600');
	check(!str_contains($body, 'Your Characters'), 'a guest sees no "Your Characters"');

	// a logged-in player: their characters right after the top, running hunts, Marks that add up
	preg_match('/password: (\S+)/', (string)@file_get_contents(dirname(__DIR__, 2) . '/setup/bot-accounts.local.sql'), $m);
	$player = new Browser('bot3');
	if (check($player->login('@bot3', $m[1] ?? ''), 'the account of Bot Tester 3 logs in')) {
		$mine = $player->get(SITE . '/moonhunts')['body'];
		// by the boxes' anchors (the jump bar names them too, in Title Case)
		$yours = strpos($mine, 'id="yours"');
		check($yours !== false && $yours > strpos($mine, 'id="top-of-page"') && $yours < strpos($mine, 'id="how"') && str_contains($mine, 'href="/moonhunts#yours"'), 'Your Characters comes right after the top, with its own jump link');
		check(preg_match('/Dragons <span class="bar"><span style="width: 30%"><\/span><\/span> 123 of 400/', $mine) === 1 && preg_match('/Hydras <span class="bar done"><span style="width: 100%"><\/span><\/span> 400 of 400 <span class="mh-badge first">claim<\/span>/', $mine) === 1, 'Your Characters: Dragons 123 of 400 (30%), Hydras done (claim)');
		check(str_contains($mine, '2,500 earned = 300 + 2,200 spent') && !str_contains($mine, 'Trolls <span'), 'the Marks add up (2,500 = 300 + 2,200); a dropped hunt is not running');
		check(preg_match('/<div class="mh-rank top you"><span class="mh-badge first">You<\/span><b>Lunar Legend<\/b>/', $mine) === 1 && substr_count($mine, 'mh-rank top you') === 1, 'the ladder marks the rank of the best character (Lunar Legend): "You"');
		$level = (int)$pdo->query('SELECT MAX(`level`) FROM `players` WHERE `account_id` = (SELECT `account_id` FROM `players` WHERE `id` = ' . $b3 . ')')->fetchColumn();
		$own = $level >= 500 ? 6 : ($level >= 300 ? 5 : ($level >= 200 ? 4 : ($level >= 100 ? 3 : ($level >= 50 ? 2 : ($level >= 8 ? 1 : 0)))));
		if ($own === 0) {
			// below list 1's level (8) no list is the account's yet: none is marked (a test character left at a lower level)
			check(substr_count($mine, 'data-mine="1"') === 0, "the account's highest level ($level) is below every list: no list is marked 'your level'");
		} else {
			check(substr_count($mine, 'data-mine="1"') === 1 && preg_match('/data-list="' . $own . '" data-mine="1"><b>List ' . $own . '<\/b>.*?Your Level<\/span>/', $mine) === 1, "the list of the account's highest level ($level: list $own) is marked 'your level' and opens first");
		}
	}

	// the character page
	$char = $web->get(SITE . '/characters/' . rawurlencode('Bot Tester 3'))['body'];
	// the polished character page (Records tab, plugins/lunaris-rankings/hooks/character.php): a section with a list
	check(preg_match('/class="lx-char__record lx-char__hunts">.*?Moon Hunts<\/h4>.*?<dt>Hunter Rank<\/dt><dd><b>Lunar Legend<\/b><\/dd>.*?2,500 earned.*?<dt>Hunts Finished<\/dt><dd>400<\/dd>/s', $char) === 1, "the character page: Moon Hunts section (Lunar Legend, 2,500 earned, 400 hunts)");
	$none = $web->get(SITE . '/characters/' . rawurlencode('Bot Tester 6'))['body'];
	check(!str_contains($none, 'lx-char__hunts'), 'a character without Moon Marks has no Moon Hunts section');

	// the highscore
	$hs = $web->get(SITE . '/highscores/moonmarks/all')['body'];
	$h3 = strpos($hs, 'Bot Tester 3');
	$h4 = strpos($hs, 'Bot Tester 4');
	$h5 = strpos($hs, 'Bot Tester 5');
	$rows = (int)$pdo->query("SELECT COUNT(*) FROM `lunaris_hunts_players` h JOIN `players` p ON p.`id` = h.`player_id` WHERE p.`group_id` < 4 AND h.`earned` > 0")->fetchColumn();
	preg_match('/Results: ([\d,]+)/', $hs, $rm);
	check(str_contains($hs, 'Highscores: Moon Marks') && $h3 !== false && $h3 < $h4 && $h4 < $h5 && (int)str_replace(',', '', $rm[1] ?? '-1') === $rows, "Highscores, Moon Marks: 3, 4, 5 in order; $rows characters as in the game's table");

	// the Hall of Fame and the menu
	$hof = $web->get(SITE . '/halloffame')['body'];
	check(str_contains($hof, 'Moon Hunts: Moonhunter') && str_contains($hof, 'Moon Hunts: Night Warden') && str_contains($hof, 'Moon Hunts: Lunar Legend') && str_contains($hof, '/moonhunts">Moon Hunts</a>'), 'the Hall of Fame lists the three ranks and links the page');
	$news = (string)$web->get(SITE . '/news')['body'];
	// the Phase 5 theme's menu (templates/tibiacom/index.php): one plain link per entry, with the entry's id
	$fame = strpos($news, 'id="submenu_halloffame"');
	$hunts = strpos($news, 'id="submenu_moonhunts"');
	check(preg_match('#<a href="[^"]*/moonhunts"[^>]*>Moon Hunts</a>#', $news) === 1 && $fame !== false && $hunts > $fame, 'the menu links Moon Hunts (Community, after the Hall of Fame)');
} finally {
	$cleanup();
}
check((int)$pdo->query("SELECT COUNT(*) FROM `lunaris_hunts_players` WHERE `player_id` IN ($ids)")->fetchColumn() === 0, 'the seeds are removed');

echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
