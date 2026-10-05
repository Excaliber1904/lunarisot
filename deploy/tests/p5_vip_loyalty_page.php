<?php
// VIP and Loyalty v2, step 3 (owner D78, 2026-10-04; deploy/VIP-LOYALTY-PLAN.md section 5): the VIP & Loyalty page
// (/vip), the character page's Loyalty row and the menus. Every number the page shows is checked against the game's code,
// worked out here on its own: the ladder and the 30 days against server/data/libs/systems/loyalty.lua (and the website's
// copy in lib/Loyalty.php), each title's months by time alone and with VIP every month, the perks against vip.lua (and the
// four of the engine against their constants in deploy/canary/fixes g02-g05, D78 step 4), Full
// Protection against blessing.lua, the price cards' loyalty points against offers.php, the launch against offers.php,
// and the worked example (what +50% shows) with the engine's own skill formula (player.cpp getLoyaltySkill,
// vocation.cpp) and data/XML/vocations.xml. Then @player1 logs in with 95 VIP days bought on its account (put back at
// the end): the "Your Loyalty" box, the ladder's "You" row and a character page's row match the account's points.
// Needs the website (http://127.0.0.1:8080) and the database.
//   tools\php\php.exe deploy\tests\p5_vip_loyalty_page.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

$failed = 0;
$passed = 0;
function check(bool $ok, string $text): bool
{
	global $failed, $passed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	return $ok;
}
/**
 * The words of some HTML: every tag a space (a table's cells and a list's terms stay apart), runs of spaces one, and no
 * space before punctuation ("<b>date</b>;" reads "date;").
 */
function text(string $html): string
{
	$html = (string)preg_replace('~<(script|style)\b.*?</\1>~is', ' ', $html);
	$words = (string)preg_replace('/\s+/u', ' ', html_entity_decode((string)preg_replace('~<[^>]*>~', ' ', $html), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
	return trim((string)preg_replace('/ ([;,.:!?)])/u', '$1', $words));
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
		$this->jar = sys_get_temp_dir() . '/lunaris-vl-' . $name . '-' . getmypid() . '.txt';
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

	public function __destruct()
	{
		@unlink($this->jar);
	}
}
/** "right away", "1 month", "15 months", "1 year", "2 years" (the page's words) */
function monthsText(int $months): string
{
	if ($months === 0) {
		return 'right away';
	}
	if ($months % 12 === 0) {
		return ($months / 12) . ($months === 12 ? ' year' : ' years');
	}
	return $months . ($months === 1 ? ' month' : ' months');
}

// ------------------------------------------------------------------------------------------------- the game's code
$lua = (string)file_get_contents($root . '/server/data/libs/systems/loyalty.lua');
preg_match('/daysPerPoint = (\d+),/', $lua, $d);
$days = (int)($d[1] ?? 0);
preg_match_all('/\{ name = "([^"]+)", points = (\d+), bonus = (\d+) \}/', $lua, $rows, PREG_SET_ORDER);
$ladder = array_map(static fn(array $r): array => [$r[1], (int)$r[2], (int)$r[3]], $rows);
check($days === 30 && count($ladder) === 11, sprintf('loyalty.lua: %d days a point, %d titles', $days, count($ladder)));
define('MYAAC', true);
require $root . '/website/plugins/lunaris-payments/lib/Loyalty.php';
check(\LunarisPayments\Loyalty::TITLES === $ladder && \LunarisPayments\Loyalty::DAYS_PER_POINT === $days, "the website's ladder (lib/Loyalty.php) is the game's, row for row");
$vip = (string)file_get_contents($root . '/server/data/libs/systems/vip.lua');
$perk = static function (string $key) use ($vip): int {
	preg_match('/^\s*' . $key . ' = (\d+)/m', $vip, $m);
	return (int)($m[1] ?? -1);
};
$blessings = (string)file_get_contents($root . '/server/data/libs/systems/blessing.lua');
preg_match('/^Blessings\.All = \{(.*?)^\}/ms', $blessings, $all);
$fullProtection = preg_match_all('/inquisition = true|type = Blessings\.Types\.ENHANCED/', $all[1] ?? '');
preg_match('/InquisitonBlessPriceMultiplier = ([\d.]+)/', $blessings, $surcharge);
$surchargePercent = (int)round(((float)($surcharge[1] ?? 0) - 1) * 100);
// the engine's perks (D78 step 4): their constants in our engine diffs (deploy/canary/fixes, built into canary.exe)
$fix = static fn(string $name): string => (string)@file_get_contents($root . '/deploy/canary/fixes/' . $name . '.diff');
preg_match('/^\+\s*constexpr double LUNARIS_VIP_PROFICIENCY_MULTIPLIER = ([\d.]+);/m', $fix('g02-vip-proficiency'), $proficiency);
$proficiencyPercent = (int)round(((float)($proficiency[1] ?? 1) - 1) * 100);
preg_match('/^\+\s*static constexpr uint32_t LUNARIS_VIP_WHEEL_COOLDOWN_PERCENT = (\d+);/m', $fix('g03-vip-wheel-cooldown'), $wheel);
$wheelPercent = 100 - (int)($wheel[1] ?? 100);
$imbuementsPause = str_contains($fix('g04-vip-imbuements'), '+	if (isInProtectionZone && player->isLunarisVip()) {');
$queueFirst = str_contains($fix('g05-vip-login-queue'), '+	return player->isLunarisVip();');
check($proficiencyPercent === 8 && $wheelPercent === 20 && $imbuementsPause && $queueFirst, sprintf('the engine diffs: weapon proficiency +%d%% (g02), Gift of Life and Avatar cooldowns -%d%% (g03), every imbuement paused in protection zones (g04: %s), VIP first in the login queue (g05: %s)',
	$proficiencyPercent, $wheelPercent, $imbuementsPause ? 'yes' : 'no', $queueFirst ? 'yes' : 'no'));
$offers = (static fn() => require $root . '/website/plugins/lunaris-payments/lib/offers.php')();
$launch = (new DateTimeImmutable($offers['founder']['until'], new DateTimeZone('America/New_York')))->format('l j F Y');

// the engine's loyalty skill (player.cpp getLoyaltySkill / getLoyaltyMagicLevel, vocation.cpp), from a skill's start
$vocations = simplexml_load_file($root . '/server/data/XML/vocations.xml');
$mult = static function (string $vocation, ?int $skill) use ($vocations): float {
	foreach ($vocations->vocation as $v) {
		if ((string)$v['name'] === $vocation) {
			if ($skill === null) {
				return (float)$v['manamultiplier'];
			}
			foreach ($v->skill as $s) {
				if ((int)$s['id'] === $skill) {
					return (float)$s['multiplier'];
				}
			}
		}
	}
	return 0.0;
};
$reqSkill = static fn(float $m, int $base, int $level): int => $level <= 10 ? 0 : (int)($base * pow($m, $level - 11));
$skillShown = static function (float $m, int $base, int $level, int $bonus) use ($reqSkill): int {
	$total = 0;
	for ($i = 10; $i <= $level; $i++) {
		$total += $reqSkill($m, $base, $i);
	}
	$extra = intdiv($total * $bonus, 100);
	$tries = 0;
	$next = $reqSkill($m, $base, $level + 1);
	while ($tries + $extra >= $next) {
		$extra -= $next - $tries;
		$level++;
		$next = $reqSkill($m, $base, $level + 1);
	}
	return $level;
};
$reqMana = static fn(float $m, int $ml): int => $ml === 0 ? 0 : (int)floor(1600 * pow($m, $ml - 1));
$mlShown = static function (float $m, int $ml, int $bonus) use ($reqMana): int {
	$total = 0;
	for ($i = 1; $i <= $ml; $i++) {
		$total += $reqMana($m, $i);
	}
	$extra = intdiv($total * $bonus, 100);
	$next = $reqMana($m, $ml + 1);
	while ($extra >= $next) {
		$extra -= $next;
		$ml++;
		$next = $reqMana($m, $ml + 1);
	}
	return $ml;
};
$byBonus = [];
foreach ($ladder as [$name, $points, $bonus]) {
	$byBonus[$bonus] = $name;
}
$top = $ladder[count($ladder) - 1];
$knight = static fn(int $bonus): int => $skillShown($mult('Elite Knight', 2), 50, 100, $bonus);
$sorcerer = static fn(int $bonus): int => $mlShown($mult('Master Sorcerer', null), 100, $bonus);

// ------------------------------------------------------------------------------------------------- the page, a visitor
$guest = new Browser('guest');
$page = $guest->get(SITE . '/vip');
$plain = text($page['body']);
check($page['status'] === 200 && str_contains($page['body'], 'VIP &amp; Loyalty') && !str_contains($page['body'], 'Fatal error'), 'GET /vip: ' . $page['status'] . ', "VIP & Loyalty"');
foreach ($ladder as [$name, $points, $bonus]) {
	$time = monthsText($points);
	$withVip = monthsText((int)ceil(max(0, $points - 1) / 2));
	$ok = (bool)preg_match('~<td><b>' . preg_quote($name, '~') . '</b></td><td class="shop-num" data-label="Points">' . $points . '</td><td data-label="Time Only">' . preg_quote($time, '~') . '</td><td data-label="With VIP Every Month">' . preg_quote($withVip, '~') . '</td><td class="shop-num shop-ladder__bonus">\+' . $bonus . '%</td>~', $page['body']);
	check($ok, "the ladder: $name, $points points, $time by time alone, $withVip with VIP every month, +$bonus%");
}
$perks = [
	'+' . $perk('expPercent') . '% Experience',
	'Exercise ' . $perk('exerciseSpeedPercent') . '% Faster',
	'+' . $perk('regenHealth') . ' Health, +' . $perk('regenMana') . ' Mana',
	'Every ' . intdiv($perk('regenTicks'), 1000) . ' seconds',
	'+' . rtrim(rtrim(number_format($perk('critChance') / 100, 2), '0'), '.') . '% Critical Hit Chance',
	'Familiar +' . $perk('familiarDamagePercent') . '% Damage',
	'Keep Your House ' . $perk('houseDays') . ' Days',
	"All {$fullProtection} blessings from Henricus, without the {$surchargePercent}% surcharge",
	'+' . $proficiencyPercent . '% Weapon Proficiency',
	'Your weapons gain proficiency ' . $proficiencyPercent . '% faster',
	'Wheel Cooldowns -' . $wheelPercent . '%',
	'Gift of Life and the Avatar spells come back ' . $wheelPercent . '% sooner',
	'Every ' . $days . ' days of VIP bought add 1 loyalty point',
];
if ($imbuementsPause) {
	$perks[] = 'Imbuements Pause in Protection Zones';
}
if ($queueFirst) {
	$perks[] = 'VIP First in the Login Queue';
}
foreach ($perks as $text) {
	check(str_contains($plain, $text), "the perk as the game has it: \"$text\"");
}
foreach ($offers['vip'] as $vipDays => $price) {
	$points = intdiv((int)$vipDays, $days);
	check(str_contains($plain, "{$vipDays} Days") && (bool)preg_match('~' . (int)$vipDays . ' Days</b>.*?\+' . $points . ' loyalty ' . ($points === 1 ? 'point' : 'points') . '<~s', $page['body']), "$vipDays days of VIP: +$points loyalty " . ($points === 1 ? 'point' : 'points'));
}
check(str_contains($plain, "Up to +{$top[2]}% on all skills at {$top[1]} points") && str_contains($plain, "1 point every {$days} days"), "the loyalty facts: 1 point every $days days, up to +{$top[2]}% at {$top[1]} points");
$example = sprintf('A knight with sword fighting 100 shows %d at +%d%%, %d at +%d%% and %d at +%d%%; a sorcerer at magic level 100 the same.',
	$knight($top[2]), $top[2], $knight(35), 35, $knight(25), 25);
check(isset($byBonus[35], $byBonus[25]) && str_contains($plain, $example) && $sorcerer($top[2]) === $knight($top[2]) && $sorcerer(35) === $knight(35) && $sorcerer(25) === $knight(25),
	"the worked example as the engine counts it (knight sword x{$mult('Elite Knight', 2)}, sorcerer mana x{$mult('Master Sorcerer', null)}): " . $example);
check(str_contains($plain, 'the highest in about ' . round($top[1] * $days / 365) . ' years'), 'Good to Know: the top title by time alone in about ' . round($top[1] * $days / 365) . ' years');
check(str_contains($plain, "At the launch, {$launch}: time and VIP from the beta don't count."), "Good to Know: loyalty starts at the launch ($launch, offers.php)");
check(str_contains($plain, 'Log in to see your own points and title here.') && !str_contains($page['body'], 'id="mine"'), 'a visitor: no Your Loyalty box, a line to log in');

// ------------------------------------------------------------------------------------------------- the menus
$menu = db()->query("SELECT `category`, `name`, `enabled` FROM `myaac_menu` WHERE `template` = 'tibiacom' AND `link` = 'vip' ORDER BY `category`")->fetchAll();
$after = (int)db()->query("SELECT `ordering` FROM `myaac_menu` WHERE `template` = 'tibiacom' AND `link` = 'server-info' AND `category` = 5")->fetchColumn();
$library = (int)db()->query("SELECT `ordering` FROM `myaac_menu` WHERE `template` = 'tibiacom' AND `link` = 'vip' AND `category` = 5")->fetchColumn();
check(count($menu) === 2 && $menu[0]['name'] === 'VIP & Loyalty' && $menu[1]['name'] === 'VIP & Loyalty' && (int)$menu[0]['enabled'] === 1 && (int)$menu[1]['enabled'] === 1 && $library === $after + 1,
	'the menu: "VIP & Loyalty" in the Library right after Server Info and in the Shop');

// ------------------------------------------------------------------------------------------------- logged in
preg_match('/email: @player1\s+password: (\S+)/', (string)file_get_contents($root . '/setup/accounts.local.sql'), $m);
$account = db()->query("SELECT `id`, `creation`, `vip_days_bought` FROM `accounts` WHERE `email` = '@player1'")->fetch();
if (!check($account !== false && isset($m[1]), '@player1 and its password (setup/accounts.local.sql)')) {
	echo "DONE $passed passed, $failed failed\n";
	exit(1);
}
$accountId = (int)$account['id'];
$savedVip = (int)$account['vip_days_bought'];
db()->prepare('UPDATE `accounts` SET `vip_days_bought` = 95 WHERE `id` = ?')->execute([$accountId]);
try {
	$now = time();
	$ageDays = intdiv($now - (int)$account['creation'], 86400);
	$timePoints = intdiv($ageDays, $days);
	$vipPoints = intdiv(95, $days);
	$points = $timePoints + $vipPoints;
	$title = null;
	$next = null;
	foreach ($ladder as $row) {
		if ($points >= $row[1]) {
			$title = $row;
		} elseif ($next === null) {
			$next = $row;
		}
	}
	$player = new Browser('player');
	if (check($player->login('@player1', $m[1]), '@player1 logs in')) {
		$mine = $player->get(SITE . '/vip')['body'];
		preg_match('~<div class="shop-anchor" id="mine">(.*?)</dl>~s', $mine, $box);
		$boxText = text($box[1] ?? '');
		$want = sprintf('Points %d From Time %d (%s) From VIP Bought %d (95 days) Title %s',
			$points, $timePoints, number_format($ageDays) . ($ageDays === 1 ? ' day' : ' days'), $vipPoints, $title ? "{$title[0]} (+{$title[2]}% on all skills)" : 'None yet');
		check(str_ends_with($boxText, $want), "Your Loyalty: $want");
		if ($next !== null) {
			$byTime = (int)$account['creation'] + ($timePoints + $next[1] - $points) * $days * 86400;
			$date = (new DateTimeImmutable('@' . $byTime))->setTimezone(new DateTimeZone('America/New_York'))->format('j M Y, H:i') . ' US Eastern';
			$line = sprintf('Next: %s (+%d%%) at %d points, %d more. By time alone on %s; VIP bought gets you there sooner.', $next[0], $next[2], $next[1], $next[1] - $points, $date);
			check(str_contains(text($mine), $line) && str_contains($mine, 'aria-valuenow="' . $points . '"') && str_contains($mine, '--shop-progress: ' . intdiv(100 * $points, $next[1]) . '%;') && str_contains(text($mine), "$points of {$next[1]} points"),
				"the next title and the progress bar: $line");
		}
		check($title === null || (bool)preg_match('~<tr class="shop-ladder__mine"><td><b>' . preg_quote($title[0], '~') . '</b> <span class="lx-badge lx-badge--gold">You</span>~', $mine), 'the ladder marks the account\'s own title' . ($title ? " ({$title[0]})" : ''));
		$character = (string)db()->query("SELECT `name` FROM `players` WHERE `account_id` = $accountId ORDER BY `id` LIMIT 1")->fetchColumn();
		$charPage = $guest->get(SITE . '/characters/' . rawurlencode($character))['body'];
		$row = $title !== null
			? sprintf('Loyalty %s (%d %s, +%d%% on all skills) What Is Loyalty?', $title[0], $points, $points === 1 ? 'point' : 'points', $title[2])
			: sprintf('Loyalty None yet (%d %s) What Is Loyalty?', $points, $points === 1 ? 'point' : 'points');
		check(str_contains(text($charPage), $row), "the character page of $character: \"$row\"");
	}
} finally {
	db()->prepare('UPDATE `accounts` SET `vip_days_bought` = ? WHERE `id` = ?')->execute([$savedVip, $accountId]);
}

echo "DONE $passed passed, $failed failed\n";
exit($failed > 0 ? 1 : 0);
