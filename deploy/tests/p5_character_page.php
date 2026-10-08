<?php
// The character page (deploy/WEBSITE-PLAN.md "Polish" Part 3, system/pages/characters.php, system/templates/
// characters.html.twig, plugins/lunaris-site/lib/Wardrobe.php and Privacy.php): the header card (the outfit in its own
// framed box, drawn on the mount the character rides, "Mount: X" or "No Mount", the ten equipment slots in the client's
// layout with the item's name or "Empty", name, level, vocation, residence, online state), the tabs (General,
// Equipment, Outfits and Mounts with its count, Skills, Deaths, Records, Characters; every section in the HTML, so the
// page works without JavaScript), outfits and mounts checked against the game's own storage and XML files, MyAAC's
// hooks still in place (the VIP and Founder rows), and the D50 switches that hide a character's equipment, outfits,
// mounts or skills (D96, 2026-10-07) from others, each on its own (Account Management): a guest then sees "Private" in
// that place and nothing of it, the owner everything and a note; hidden skills are not even read (one query fewer),
// and the highscores still list the character. The form is posted as a browser posts it (what it showed included): a
// second tab's older form and a save that waits on a second database connection holding the row keep the other
// switches (L02); a guest, a GET, a wrong token, an old form, arrays and a posted account id change nothing. The
// switches are set and put back through the website (their own table, myaac_lunaris_privacy); nothing of the game is
// written. Needs the website (http://127.0.0.1:8080), the database, setup/bot-accounts.local.sql (Bot Tester 3's
// account) and setup/accounts.local.sql (the admin, who sees MyAAC's query count).
//   tools\php\php.exe deploy\tests\p5_character_page.php
// Helper mode (run by the test itself in a separate PHP process that loads MyAAC):
//   --helper outfit-url   tibiaot_outfit_url() with and without a mount, as JSON
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	if (($argv[2] ?? '') === 'magic-row') {
		// a guest's view of the character page with MyAAC's option characters.magic_level on, for this render only (it is
		// off on our site): General's Magic Level row, the Skills tab
		defined('BASE_URL') || define('BASE_URL', 'http://localhost:8080/');
		$twig_loader->prependPath(TEMPLATES . 'tibiacom');
		$config['characters']['magic_level'] = true;
		$config['characters']['skills'] = true;
		$twig->addGlobal('config', $config); // as index.php does
		$logged = false;
		$_REQUEST['name'] = (string)($argv[3] ?? '');
		ob_start();
		require SYSTEM . 'pages/characters.php';
		$html = (string)ob_get_clean();
		echo json_encode(['magicRow' => str_contains($html, '<th scope="row">Magic Level</th>'), 'skillsList' => str_contains($html, '<ul class="lx-char__skills">'),
			'private' => str_contains($html, "The player keeps this character's skills private.")]);
		exit;
	}
	echo json_encode(['plain' => tibiaot_outfit_url(128, 3, 78, 69, 58, 76), 'trim' => tibiaot_outfit_url(128, 3, 78, 69, 58, 76, true),
		'mount' => tibiaot_outfit_url(128, 3, 78, 69, 58, 76, false, 1727)]);
	exit;
}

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
final class Browser
{
	private string $jar;

	public function __construct(string $name)
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-char-' . $name . '-' . getmypid() . '.txt';
		@unlink($this->jar);
	}

	public function request(string $method, string $url, array $form = [], bool $follow = true): array
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => $follow, CURLOPT_TIMEOUT => 60, CURLOPT_HEADER => !$follow]);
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

	/** A POST started but not waited for (curl_multi): the caller runs it to the end with finish(). */
	public function start(string $url, array $form): array
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => false,
			CURLOPT_TIMEOUT => 60, CURLOPT_HEADER => true, CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
		$mh = curl_multi_init();
		curl_multi_add_handle($mh, $ch);
		curl_multi_exec($mh, $running);
		return [$mh, $ch];
	}

	public function finish(array $started): string
	{
		[$mh, $ch] = $started;
		do {
			curl_multi_exec($mh, $running);
			if ($running) {
				curl_multi_select($mh, 0.2);
			}
		} while ($running);
		$body = (string)curl_multi_getcontent($ch);
		curl_multi_remove_handle($mh, $ch);
		curl_close($ch);
		curl_multi_close($mh);
		return $body;
	}

	public function login(string $email, string $password): bool
	{
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->get(SITE . '/account/manage')['body'], $m);
		$this->request('POST', SITE . '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $m[1] ?? '']);
		return str_contains($this->get(SITE . '/account/manage')['body'], 'Lunari and VIP');
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}
}
/** The attributes of every <$tag> in the server's data/XML/$file. */
function xmlRows(string $file, string $tag): array
{
	$doc = new DOMDocument();
	$doc->load(dirname(__DIR__, 2) . '/server/data/XML/' . $file, LIBXML_NONET);
	$rows = [];
	foreach ($doc->getElementsByTagName($tag) as $node) {
		$a = [];
		foreach ($node->attributes as $attr) {
			$a[strtolower($attr->name)] = $attr->value;
		}
		$rows[] = $a;
	}
	return $rows;
}
$e = static fn(string $s): string => htmlspecialchars($s, ENT_QUOTES);
$pdo = db();

// --- a character with mounts and the most outfits in the game's storage (public, not deleted) -------------------------
$pick = $pdo->query("SELECT p.`id`, p.`name`, p.`sex`, p.`level`, p.`account_id` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id`
	LEFT JOIN `player_storage` s ON s.`player_id` = p.`id` AND (s.`key` BETWEEN 10001001 AND 10001500 OR s.`key` BETWEEN 10002001 AND 10002010)
	WHERE p.`group_id` < 4 AND a.`type` < 4 AND p.`deletion` = 0 GROUP BY p.`id`
	ORDER BY SUM(s.`key` BETWEEN 10002001 AND 10002010 AND s.`value` <> 0) > 0 DESC, COUNT(s.`key`) DESC, p.`id` LIMIT 1")->fetch();
if (!check((bool)$pick, 'a public character to look at: ' . ($pick['name'] ?? 'none'))) {
	exit(1);
}
$web = new Browser('guest');
$page = $web->get(SITE . '/characters/' . rawurlencode($pick['name']));
$body = $page['body'];
check($page['status'] === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $body), "GET /characters/{$pick['name']}: {$page['status']}, no PHP messages");
$card = (string)strstr((string)strstr($body, '<section class="lx-char__card"'), '</section>', true);
check($card !== '' && preg_match('~<div class="lx-char__frame">\s*<img class="lx-char__figure" src="~', $card) === 1, 'the header card: the outfit in its own framed box');
check(str_contains($card, '<h2 class="lx-char__name">' . $e($pick['name']) . '</h2>') && str_contains($card, 'Level <b>' . (int)$pick['level'] . '</b>') && preg_match('~<p class="lx-char__state[^"]*"><span class="lx-char__dot" aria-hidden="true"></span>(Online|Offline)</p>~', $card) === 1 && str_contains($card, '<dt>Residence</dt>'), 'the card: name, level and vocation, online state, residence');

// the ten slots, in the client's order, each with its item from player_items or "Empty"
$items = $pdo->query('SELECT `pid`, `itemtype` FROM `player_items` WHERE `player_id` = ' . (int)$pick['id'] . ' AND `pid` BETWEEN 1 AND 10')->fetchAll(PDO::FETCH_KEY_PAIR);
$order = [2 => 'Amulet', 1 => 'Helmet', 3 => 'Backpack', 6 => 'Left Hand', 4 => 'Armor', 5 => 'Right Hand', 9 => 'Ring', 7 => 'Legs', 10 => 'Ammunition', 8 => 'Boots'];
preg_match_all('~<li class="lx-tile lx-char__slot( lx-tile--empty)?" title="([^":]+): ([^"]+)">\s*<img src="[^"]*?(\d+)\.png"~', $card, $slots, PREG_SET_ORDER);
$ok = count($slots) === 10;
$i = 0;
foreach ($order as $pid => $label) {
	$slot = $slots[$i++] ?? null;
	$item = (int)($items[$pid] ?? 0);
	$ok = $ok && $slot !== null && $slot[2] === $label && ($item > 0 ? ($slot[1] === '' && (int)$slot[4] === $item && $slot[3] !== 'Empty') : ($slot[1] !== '' && $slot[3] === 'Empty'));
}
check($ok, 'ten equipment slots in the client\'s layout (' . count(array_filter($items)) . ' with an item, the rest "Empty"), names on hover');

// outfits and mounts from the game's storage
$outfits = [];
foreach (xmlRows('outfits.xml', 'outfit') as $o) {
	$outfits[(int)($o['looktype'] ?? 0)] = $o;
}
$mounts = [];
foreach (xmlRows('mounts.xml', 'mount') as $m) {
	$mounts[(int)$m['id']] = $m;
}
$storage = $pdo->query('SELECT `key`, `value` FROM `player_storage` WHERE `player_id` = ' . (int)$pick['id'] . ' AND (`key` BETWEEN 10001001 AND 10001500 OR `key` BETWEEN 10002001 AND 10002011)')->fetchAll(PDO::FETCH_KEY_PAIR);
$owned = [];
foreach ($storage as $key => $value) {
	if ($key <= 10001500) {
		$look = ((int)$value >> 16) & 0xFFFF;
		$o = $outfits[$look] ?? null;
		if ($o && (int)$o['type'] === (int)$pick['sex'] && ($o['enabled'] ?? 'yes') !== 'no') {
			$owned[$look] = ($owned[$look] ?? 0) | ((int)$value & 3);
		}
	}
}
$shownOutfits = array_filter($owned, static fn($addons, $look) => ($outfits[$look]['unlocked'] ?? 'no') !== 'yes' || $addons > 0, ARRAY_FILTER_USE_BOTH);
$ownedMounts = [];
for ($k = 0; $k < 10; $k++) {
	$bits = (int)($storage[10002001 + $k] ?? 0);
	for ($b = 0; $b < 31; $b++) {
		if ($bits & (1 << $b) && isset($mounts[$k * 31 + $b + 1])) {
			$ownedMounts[] = $mounts[$k * 31 + $b + 1]['name'];
		}
	}
}
$free = count(array_filter($outfits, static fn($o) => (int)$o['type'] === (int)$pick['sex'] && ($o['unlocked'] ?? 'no') === 'yes' && ($o['enabled'] ?? 'yes') !== 'no'));
$tab = (string)strstr((string)strstr($body, '<section class="lx-tabs__panel" id="outfits"'), '</section>', true);
$missing = array_filter($shownOutfits, static fn($addons, $look) => !str_contains($tab, '<b>' . $e($outfits[$look]['name']) . '</b>'), ARRAY_FILTER_USE_BOTH);
check($tab !== '' && !$missing && str_contains($tab, 'Outfits <span class="lx-badge">' . count($shownOutfits) . '</span>'), 'Outfits: the ' . count($shownOutfits) . ' earned or bought ones from the storage (starting outfits without addons not listed)');
check(str_contains($tab, "Every character also has the $free starting outfits."), "and one line for the $free starting outfits (outfits.xml unlocked=\"yes\")");
$missing = array_filter($ownedMounts, static fn($name) => !str_contains($tab, '<b>' . $e($name) . '</b>'));
check(!$missing && str_contains($tab, 'Mounts <span class="lx-badge">' . count($ownedMounts) . '</span>'), 'Mounts: the ' . count($ownedMounts) . ' the storage holds (' . implode(', ', array_slice($ownedMounts, 0, 4)) . (count($ownedMounts) > 4 ? ', ...' : '') . ')');
$total = count($shownOutfits) + count($ownedMounts);
check(str_contains($body, 'data-tab="outfits"><img src="images/items/2856.png" width="32" height="32" alt=""/>Outfits and Mounts<small>' . $total . '</small>'), "the tab shows their number ($total)");
/** The mount a character rides (storage 10002011, else kv_store player.<id>.last-mount), if it owns it; else null. */
$ridingOf = static function (int $playerId, array $storage, array $owned) use ($pdo, $mounts): ?array {
	$riding = (int)($storage[10002011] ?? 0);
	if ($riding <= 0) {
		$kv = $pdo->query('SELECT `value` FROM `kv_store` WHERE `key_name` = ' . $pdo->quote('player.' . $playerId . '.last-mount'))->fetchColumn();
		if ($kv !== false && strlen($kv) > 1 && ord($kv[0]) === 0x10) {
			$riding = (ord($kv[1]) & 0x7F) | (strlen($kv) > 2 && (ord($kv[1]) & 0x80) ? (ord($kv[2]) & 0x7F) << 7 : 0);
		}
	}
	return isset($mounts[$riding]) && in_array($mounts[$riding]['name'], $owned, true) ? $mounts[$riding] : null;
};
$rides = $ridingOf((int)$pick['id'], $storage, $ownedMounts);
check(str_contains($card, $rides !== null ? '<span>Mount</span><b>' . $e($rides['name']) . '</b>' : '<span>Mount</span><b>No Mount</b>'), 'under the picture: ' . ($rides !== null ? "Mount: {$rides['name']}" : 'No Mount'));
// a character that rides: its picture is drawn on that mount
$rider = $pdo->query("SELECT p.`id`, p.`name` FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` JOIN `player_storage` s ON s.`player_id` = p.`id` AND s.`key` = 10002011 AND s.`value` > 0
	WHERE p.`group_id` < 4 AND a.`type` < 4 AND p.`deletion` = 0 LIMIT 1")->fetch();
if ($rider) {
	$riderStorage = $pdo->query('SELECT `key`, `value` FROM `player_storage` WHERE `player_id` = ' . (int)$rider['id'] . ' AND `key` BETWEEN 10002001 AND 10002011')->fetchAll(PDO::FETCH_KEY_PAIR);
	$riderMounts = [];
	for ($k = 0; $k < 10; $k++) {
		for ($b = 0; $b < 31; $b++) {
			if ((int)($riderStorage[10002001 + $k] ?? 0) & (1 << $b) && isset($mounts[$k * 31 + $b + 1])) {
				$riderMounts[] = $mounts[$k * 31 + $b + 1]['name'];
			}
		}
	}
	$mount = $ridingOf((int)$rider['id'], $riderStorage, $riderMounts);
	$riderCard = (string)strstr((string)strstr($web->get(SITE . '/characters/' . rawurlencode($rider['name']))['body'], '<section class="lx-char__card"'), '</section>', true);
	preg_match('~<img class="lx-char__figure" src="([^"]+)"~', $riderCard, $fig);
	$clientId = (int)($mount['clientid'] ?? 0);
	check($mount !== null && str_contains($riderCard, '<span>Mount</span><b>' . $e($mount['name']) . '</b>') && preg_match('~(mount=' . $clientId . '\b|-m' . $clientId . '[-.])~', html_entity_decode($fig[1] ?? '')) === 1, "{$rider['name']} rides the " . ($mount['name'] ?? '?') . ": named under the picture, and the picture is drawn on it (look $clientId)");
}

// every tab, and every section in the HTML (the page works without JavaScript)
foreach (['general' => 'General', 'equipment' => 'Equipment', 'outfits' => 'Outfits and Mounts', 'skills' => 'Skills', 'deaths' => 'Deaths', 'records' => 'Records', 'characters' => 'Characters'] as $id => $label) {
	check(preg_match('~data-tab="' . $id . '"><img src="images/items/\d+\.png" width="32" height="32" alt=""/>' . preg_quote($label, '~') . '~', $body) === 1 && str_contains($body, '<section class="lx-tabs__panel" id="' . $id . '"'), "the tab \"$label\" and its section");
}
$deaths = (int)$pdo->query('SELECT COUNT(*) FROM `player_deaths` WHERE `player_id` = ' . (int)$pick['id'])->fetchColumn();
check(str_contains($body, '>Deaths<small>') && ($deaths > 0 || str_contains($body, 'No deaths yet.')), 'deaths: ' . ($deaths > 0 ? "$deaths in the game's table" : '"No deaths yet."'));
check(!preg_match('~signature~i', $body), 'no signature pictures (MyAAC option off)');

// MyAAC's hooks keep their places: the VIP and Founder rows in General, for an account that has them
$founder = $pdo->query("SELECT p.`name` FROM `players` p JOIN `lunaris_founders` f ON f.`account_id` = p.`account_id` AND f.`revoked` = 0 WHERE p.`deletion` = 0 AND p.`group_id` < 4 LIMIT 1")->fetchColumn();
if ($founder !== false) {
	$general = (string)strstr((string)strstr($web->get(SITE . '/characters/' . rawurlencode((string)$founder))['body'], '<section class="lx-tabs__panel" id="general"'), '</section>', true);
	check(preg_match('~<tr><th scope="row">Founder</th><td><b>[A-Za-z ]+ Founder</b> of ~', $general) === 1, "the Founder row (hook) is in the General table ($founder)");
}

// tibiaot_outfit_url(): the old calls keep their address; a mount adds itself
$urls = json_decode((string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper outfit-url 2>&1'), true);
check(is_array($urls) && !str_contains($urls['plain'], 'mount') && !preg_match('~-m\d~', $urls['plain']) && $urls['plain'] !== $urls['mount'] && (str_contains($urls['mount'], 'mount=1727') || str_contains($urls['mount'], '-m1727')), 'tibiaot_outfit_url(): without a mount as before, with one it names it');

// --- the D50 privacy switches (equipment, outfits, mounts) and D96's skills, each on its own, through the website as the
// account's owner sets them: the form posted as a browser posts it (what it showed, the ticked boxes); a guest's view of
// each, and nothing hidden reaches the page ------------------------------------------------------------------------------
preg_match('/password: (\S+)/', (string)@file_get_contents($root . '/setup/bot-accounts.local.sql'), $m);
$bot = $pdo->query("SELECT `id`, `account_id` FROM `players` WHERE `name` = 'Bot Tester 3'")->fetch();
$owner = new Browser('bot3');
if ($bot && check($owner->login('@bot3', $m[1] ?? ''), 'the account of Bot Tester 3 logs in')) {
	$account = (int)$bot['account_id'];
	$parts = ['equipment', 'outfits', 'mounts', 'skills'];
	/** The Character Page form on Account Management now: its hidden fields (the token, what it shows) as a browser sends them. */
	$form = static function () use ($owner): array {
		$box = (string)strstr((string)strstr($owner->get(SITE . '/account/manage')['body'], '<form class="lx-privacy"'), '</form>', true);
		$fields = [];
		preg_match_all('~<input\b([^>]*)>~', $box, $inputs);
		foreach ($inputs[1] as $attrs) {
			if (preg_match('~\btype="hidden"~', $attrs) && preg_match('~\bname="([^"]+)"~', $attrs, $n) && preg_match('~\bvalue="([^"]*)"~', $attrs, $v)) {
				$fields[$n[1]] = html_entity_decode($v[1]);
			}
		}
		return $fields;
	};
	/** Posts a form read by $form() with these boxes ticked (unticked boxes are not sent, as in a browser). */
	$send = static function (array $fields, array $tick) use ($owner): array {
		foreach ($tick as $part) {
			$fields['hide_' . $part] = '1';
		}
		return $owner->request('POST', SITE . '/character-privacy', $fields, false);
	};
	$post = static fn(array $tick): array => $send($form(), $tick);
	$manage = $owner->get(SITE . '/account/manage')['body'];
	$box = (string)strstr((string)strstr($manage, '<form class="lx-privacy"'), '</form>', true);
	check(str_contains($manage, '<a name="Character+Page"></a>') && preg_match('~<form class="lx-privacy" action="[^"]*/character-privacy" method="post">~', $manage) === 1
		&& count(array_filter($parts, static fn($p) => str_contains($box, 'name="hide_' . $p . '"') && str_contains($box, 'name="shown_' . $p . '"'))) === 4,
		'Account Management has the box "Character Page" with four switches, each with what the form shows: equipment, outfits, mounts, skills');
	check(str_contains($box, '<b>Hide Skills</b><small>Their skills and magic level (the highscores still list them)</small>'), 'the skills switch reads "Hide Skills", with a plain line on what it hides and what stays (the highscores)');
	/** The stored switches, e.g. "1,0,0,0" (equipment, outfits, mounts, skills); '' without a row. */
	$stored = static function () use ($pdo, $account): string {
		$row = $pdo->query('SELECT `hide_equipment`, `hide_outfits`, `hide_mounts`, `hide_skills` FROM `myaac_lunaris_privacy` WHERE `account_id` = ' . $account)->fetch(PDO::FETCH_NUM);
		return $row ? implode(',', array_map('intval', $row)) : '';
	};
	$others = static fn(): string => json_encode($pdo->query('SELECT * FROM `myaac_lunaris_privacy` WHERE `account_id` <> ' . $account . ' ORDER BY `account_id`')->fetchAll(PDO::FETCH_NUM));
	$had = (int)$pdo->query("SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'myaac_lunaris_privacy'")->fetchColumn() > 0 ? $stored() : '';
	$guest = static fn(): string => (new Browser('guest-' . uniqid()))->get(SITE . '/characters/' . rawurlencode('Bot Tester 3'))['body'];
	$figure = static fn(string $html): string => preg_match('~<img class="lx-char__figure" src="([^"]+)"~', $html, $f) ? html_entity_decode($f[1]) : '';
	$cardOf = static fn(string $html): string => (string)strstr((string)strstr($html, '<section class="lx-char__card"'), '</section>', true);
	$skillsOf = static fn(string $html): string => preg_match('~<section class="lx-tabs__panel" id="skills".*?</section>~s', $html, $s) ? $s[0] : '';
	$generalOf = static fn(string $html): string => preg_match('~<section class="lx-tabs__panel" id="general".*?</section>~s', $html, $s) ? $s[0] : '';
	$othersBefore = $others();
	// back as it was, on every exit path (also a fatal error or an exit: CLAUDE.md section 4), once
	$restored = false;
	$restore = static function () use (&$restored, $pdo, $account, $had): void {
		if ($restored) {
			return;
		}
		$restored = true;
		if ($had === '') {
			$pdo->exec('DELETE FROM `myaac_lunaris_privacy` WHERE `account_id` = ' . $account);
		} else {
			[$e1, $o1, $m1, $s1] = array_map('intval', explode(',', $had));
			$pdo->exec("UPDATE `myaac_lunaris_privacy` SET `hide_equipment` = $e1, `hide_outfits` = $o1, `hide_mounts` = $m1, `hide_skills` = $s1 WHERE `account_id` = $account");
		}
		$pdo->exec("DELETE FROM `myaac_account_actions` WHERE `account_id` = $account AND `action` LIKE 'Character pages: %' AND `date` >= UNIX_TIMESTAMP() - 1800");
	};
	register_shutdown_function($restore);
	try {
		// the parts as a guest sees them while shown, to check that a hidden part leaves nothing of itself behind
		$post([]);
		$open = $guest();
		preg_match_all('~<li class="lx-tile lx-char__slot[^"]*" title="([^"]+)"~', $open, $openSlots);
		preg_match_all('~<li><img src="images/items/\d+\.png" width="32" height="32" alt=""/><span>([^<]+)</span><b>(\d+)</b></li>~', $skillsOf($open), $openSkills, PREG_SET_ORDER);
		// General's Magic Level row is MyAAC's option characters.magic_level (off on our site: the Skills tab has it)
		$magicRow = str_contains($generalOf($open), '<th scope="row">Magic Level</th>');
		check(count($openSkills) === 8, 'shown: the Skills tab lists ' . count($openSkills) . ' skills (magic level and the seven); General\'s Magic Level row: ' . ($magicRow ? 'on' : 'off (MyAAC option)'));

		$saved = $post(['equipment']);
		check($saved['status'] === 303 && preg_match('~Location: [^\r\n]*account/manage#Character\+Page~i', $saved['body']) === 1, 'saving goes back to Account Management (303)');
		check($stored() === '1,0,0,0', 'only the switch that was ticked is stored (equipment: ' . $stored() . ')');
		$view = $guest();
		$card = $cardOf($view);
		check(str_contains($card, '<div class="lx-char__gear lx-char__gear--private" role="img" aria-label="Equipment: private">') && str_contains($card, '<p class="lx-char__lock"><b>Private</b></p>')
			&& !str_contains($view, '<li class="lx-tile lx-char__slot') && !str_contains($view, 'class="lx-char__items"'), 'equipment hidden: the slots are empty under a "Private" seal, no item reaches the page');
		check(preg_match('~data-tab="equipment"><img [^>]+/>Equipment<small class="lx-tabs__private" title="Private">~', $view) === 1 && str_contains($view, "The player keeps this character's equipment private."), 'equipment hidden: the tab shows a lock and the note in its place');
		check(str_contains($view, 'Outfits <span class="lx-badge">') && str_contains($view, 'Mounts <span class="lx-badge">') && str_contains($view, '<ul class="lx-char__skills">') && !str_contains($view, 'Only you can see'), 'equipment hidden: outfits, mounts and skills still shown, no owner note for a guest');

		$post(['outfits']);
		check($stored() === '0,1,0,0', 'outfits alone stored (' . $stored() . ')');
		$view = $guest();
		preg_match('~<section class="lx-tabs__panel" id="outfits".*?</section>~s', $view, $wardrobe);
		$wardrobe = $wardrobe[0] ?? '';
		check(str_contains($wardrobe, "The player keeps this character's outfits private.") && !str_contains($wardrobe, 'Outfits <span class="lx-badge">') && !str_contains($wardrobe, 'starting outfits')
			&& !preg_match('~<small>(Both Addons|First Addon|Second Addon|No Addons)</small>~', $wardrobe), 'outfits hidden: a note instead of the list, no count, no outfit names');
		check(str_contains($wardrobe, 'Mounts <span class="lx-badge">') && str_contains($view, '<li class="lx-tile lx-char__slot'), 'outfits hidden: mounts and equipment still shown');

		$post(['mounts']);
		check($stored() === '0,0,1,0', 'mounts alone stored (' . $stored() . ')');
		$view = $guest();
		preg_match('~<section class="lx-tabs__panel" id="outfits".*?</section>~s', $view, $wardrobe);
		$wardrobe = $wardrobe[0] ?? '';
		check(str_contains($cardOf($view), '<p class="lx-char__mount lx-char__private"><span>Mount</span><b>Private</b></p>') && !preg_match('~(mount=|-m\d)~', $figure($view)) && !str_contains($view, ' riding '),
			'mounts hidden: "Mount: Private" under the picture, drawn without a mount');
		check(str_contains($wardrobe, "The player keeps this character's mounts private.") && !str_contains($wardrobe, 'Mounts <span class="lx-badge">') && !str_contains($wardrobe, '<small>Riding</small>')
			&& str_contains($wardrobe, 'Outfits <span class="lx-badge">'), 'mounts hidden: a note instead of the list; outfits still shown');

		// D96: the skills
		$post(['skills']);
		check($stored() === '0,0,0,1', 'skills alone stored (' . $stored() . ')');
		$view = $guest();
		$skills = $skillsOf($view);
		$leaked = array_filter($openSkills, static fn($s) => str_contains($view, '<span>' . $s[1] . '</span><b>' . $s[2] . '</b>'));
		check(preg_match('~data-tab="skills"><img [^>]+/>Skills<small class="lx-tabs__private" title="Private">~', $view) === 1 && str_contains($skills, "The player keeps this character's skills private.")
			&& !str_contains($view, 'lx-char__skills') && !$leaked, 'skills hidden: the tab shows a lock and the note in its place, no skill or value reaches the page');
		check(!str_contains($generalOf($view), 'Magic Level'), 'skills hidden: no Magic Level row in General' . ($magicRow ? ' (shown before)' : ' (the option is off on the site)'));
		// with MyAAC's Magic Level option on (one render inside MyAAC, the site's setting untouched)
		$withRow = json_decode((string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper magic-row "Bot Tester 3" 2>&1'), true);
		check(is_array($withRow) && $withRow['magicRow'] === false && $withRow['skillsList'] === false && $withRow['private'] === true, 'skills hidden, with MyAAC\'s Magic Level option on: still no Magic Level row in General (' . json_encode($withRow) . ')');
		check(str_contains($view, '<li class="lx-tile lx-char__slot') && str_contains($view, 'Outfits <span class="lx-badge">') && str_contains($view, 'Mounts <span class="lx-badge">') && !str_contains($view, 'Only you can see'),
			'skills hidden: equipment, outfits and mounts still shown, no owner note for a guest');
		$ownerView = $owner->get(SITE . '/characters/' . rawurlencode('Bot Tester 3'))['body'];
		check(str_contains($ownerView, '<ul class="lx-char__skills">') && str_contains($generalOf($ownerView), '<th scope="row">Magic Level</th>') === $magicRow && str_contains($ownerView, "Only you can see this character's skills.") && !str_contains($ownerView, 'lx-tabs__private'),
			'skills hidden: the owner still sees them, with a note');
		$signature = $web->get(SITE . '/' . rawurlencode('Bot Tester 3') . '.png');
		check(!str_starts_with($signature['body'], "\x89PNG"), 'skills hidden: the signature picture (it draws skills) serves no image (' . $signature['status'] . ': ' . substr(strip_tags($signature['body']), 0, 60) . ')');
		// the highscores still list the character (the owner's decision, as in the real game)
		$web->get(SITE . '/highscores?list=sword');
		$position = (int)$pdo->query("SELECT `position` FROM `lunaris_highscores` WHERE `list` = 'sword' AND `player_id` = " . (int)$bot['id'])->fetchColumn();
		$listed = $position > 0 && str_contains($web->get(SITE . '/highscores?list=sword&page=' . (int)ceil($position / 50))['body'], '>Bot Tester 3<');
		check($listed, 'skills hidden: the highscores still list Bot Tester 3 (sword fighting, place ' . $position . ')');
		// one query fewer: hidden skills are never read (MyAAC counts the queries for a super admin, who is not the owner)
		$admin = new Browser('admin');
		preg_match('/email: @admin\s+password: (\S+)/', (string)@file_get_contents($root . '/setup/accounts.local.sql'), $am);
		if (check($admin->login('@admin', $am[1] ?? ''), 'the admin logs in (to read MyAAC\'s query count)')) {
			$queries = static function () use ($admin): int {
				$admin->get(SITE . '/characters/' . rawurlencode('Bot Tester 3')); // warm MyAAC's caches first
				return preg_match('~<!-- Queries done: (\d+) -->~', $admin->get(SITE . '/characters/' . rawurlencode('Bot Tester 3'))['body'], $q) ? (int)$q[1] : -1;
			};
			$hiddenQueries = $queries();
			$adminView = $admin->get(SITE . '/characters/' . rawurlencode('Bot Tester 3'))['body'];
			$post([]);
			$shownQueries = $queries();
			check($hiddenQueries > 0 && $shownQueries > 0 && $hiddenQueries < $shownQueries && !str_contains($adminView, 'lx-char__skills'),
				"the query count: $hiddenQueries with the skills hidden, $shownQueries shown (the skills query skipped); the admin's view of the page hides them too (the admin panel still shows them)");
		}

		$post(['equipment', 'outfits', 'mounts', 'skills']);
		check($stored() === '1,1,1,1', 'all four stored (' . $stored() . ')');
		$view = $guest();
		$leaks = array_filter($openSlots[1] ?? [], static fn($title) => !str_ends_with($title, ': Empty') && str_contains($view, $title));
		check(preg_match_all('~<small class="lx-tabs__private" title="Private">~', $view) === 3 && substr_count($view, 'class="lx-private"') === 4 && !$leaks, 'all hidden: three tabs locked, four notes, none of the items shown before is on the page');
		$forged = $owner->request('POST', SITE . '/character-privacy', ['csrf_token' => str_repeat('0', 32)] + array_diff_key($form(), ['csrf_token' => 1]), false);
		check(!str_contains($forged['body'], '303 See Other') && !str_contains($forged['body'], 'Location:') && $stored() === '1,1,1,1', 'a post without the right token changes nothing');
		$ownerView = $owner->get(SITE . '/characters/' . rawurlencode('Bot Tester 3'))['body'];
		check(str_contains($ownerView, '<li class="lx-tile lx-char__slot') && str_contains($ownerView, "Only you can see this character's equipment, outfits, mounts and skills.") && !str_contains($ownerView, 'class="lx-private"') && !str_contains($ownerView, 'lx-tabs__private'),
			'all hidden: the owner still sees everything, with a note naming what is hidden');

		$post([]);
		$after = $guest();
		check($stored() === '0,0,0,0' && str_contains($after, '<li class="lx-tile lx-char__slot') && str_contains($after, '<ul class="lx-char__skills">') && !str_contains($after, 'class="lx-private"') && !str_contains($after, '<b>Private</b>'), 'shown again: a guest sees everything');
		$withRow = json_decode((string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper magic-row "Bot Tester 3" 2>&1'), true);
		check(is_array($withRow) && $withRow['magicRow'] === true && $withRow['skillsList'] === true, 'shown again, with MyAAC\'s Magic Level option on: the Magic Level row is there (so its absence above means something)');

		// two tabs (L02): an older form still open in another tab changes only what was changed on it
		$tabA = $form();
		$post(['equipment']); // tab B
		$send($tabA, ['outfits']); // tab A, opened before tab B saved: outfits ticked, equipment as it showed it (shown)
		check($stored() === '1,1,0,0', 'two tabs: the older tab\'s save (outfits) keeps the equipment switch the other tab set (' . $stored() . ')');
		// twice in a row: the same form sent again changes nothing more
		$twice = $form();
		$send($twice, ['equipment', 'outfits', 'skills']);
		$send($twice, ['equipment', 'outfits', 'skills']);
		check($stored() === '1,1,0,1', 'the same form sent twice: the same result (' . $stored() . ')');

		// a race: a second database connection holds the row (another save in flight) while the page saves; both switches stay
		$post([]);
		$tabRace = $form();
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', (string)file_get_contents($root . '/server/config.lua'), $dbPass);
		$holder = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $dbPass[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]); // a second connection
		$holder->beginTransaction();
		$holder->exec('UPDATE `myaac_lunaris_privacy` SET `hide_equipment` = 1 WHERE `account_id` = ' . $account);
		$waited = false;
		try {
			$started = $owner->start(SITE . '/character-privacy', $tabRace + ['hide_outfits' => '1']);
			for ($i = 0; $i < 100 && !$waited; $i++) {
				usleep(100000);
				curl_multi_exec($started[0], $running);
				$waited = (int)$pdo->query("SELECT COUNT(*) FROM information_schema.PROCESSLIST WHERE `INFO` LIKE '%INTO `myaac_lunaris_privacy`%' AND `ID` <> CONNECTION_ID()")->fetchColumn() > 0;
			}
		} finally {
			$holder->commit();
		}
		$owner->finish($started);
		check($waited && $stored() === '1,1,0,0', 'a race: the page\'s save waited on the row another connection held, then kept that connection\'s switch (' . $stored() . ($waited ? '' : '; the page never waited') . ')');

		// what changes nothing: a guest, a GET, an old form without what it showed, arrays, an account id in the post
		$post([]);
		$stranger = new Browser('stranger');
		preg_match('~name="csrf_token" value="([a-f0-9]+)"~', $stranger->get(SITE . '/account/manage')['body'], $t);
		$guestPost = $stranger->request('POST', SITE . '/character-privacy', ['csrf_token' => $t[1] ?? '', 'shown_skills' => '0', 'hide_skills' => '1'], false);
		check($stored() === '0,0,0,0' && $guestPost['status'] === 303 && preg_match('~Location: [^\r\n]*account/manage~i', $guestPost['body']) === 1, 'a guest\'s post (not logged in) goes to the login and changes nothing');
		$owner->get(SITE . '/character-privacy?shown_skills=0&hide_skills=1');
		check($stored() === '0,0,0,0', 'a GET with the fields changes nothing (it only shows the form)');
		$fields = $form();
		$old = $owner->request('POST', SITE . '/character-privacy', ['csrf_token' => $fields['csrf_token'] ?? '', 'hide_skills' => '1'], false);
		check($stored() === '0,0,0,0' && $old['status'] === 303, 'a form without what it showed (an old page) changes nothing');
		$arrays = $owner->request('POST', SITE . '/character-privacy', ['csrf_token' => $fields['csrf_token'] ?? '', 'shown_skills' => ['0'], 'hide_skills' => '1', 'shown_mounts' => '0', 'hide_mounts' => ['1']], false);
		check($stored() === '0,0,0,0' && $arrays['status'] === 303 && !preg_match('/Warning|Notice|Fatal|Deprecated/', $arrays['body']), 'arrays instead of the fields: refused, no PHP message');
		$send($form() + ['account_id' => '1', 'account' => '1'], ['skills']);
		check($stored() === '0,0,0,1' && $others() === $othersBefore, 'an account id in the post is ignored: only the logged-in account\'s switch changed, no other account\'s row');
		$post([]);
		$unknown = $web->get(SITE . '/characters/' . rawurlencode('Nobody Here Xqz'));
		$status = $unknown['status'];
		$nobody = $unknown['body'];
		check($status === 200 && str_contains($nobody, 'does not exist') && !preg_match('/Warning:|Notice:|Fatal error|Deprecated:/', $nobody) && !str_contains($nobody, 'lx-char__skills'), 'an unknown character: "does not exist", no PHP message, no skills');
	} finally {
		$restore();
	}
	check($stored() === $had && $others() === $othersBefore, 'put back as it was (' . ($had === '' ? 'no row' : $had) . '), no other account touched');
}

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
