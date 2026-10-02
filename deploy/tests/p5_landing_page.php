<?php
// Phase 5 landing sections (deploy/WEBSITE-PLAN.md D-W8, website/plugins/lunaris-site): on the home page, above the
// news and in this order, the launch box, Join in 3 steps, the four pillars, At a glance and the Founder packs. The
// countdown aims at 2026-12-12T05:00:00Z (Saturday 12 December 2026, 00:00 US Eastern, the Founder packs' end too),
// after the launch the box shows the players online without staff (checked against our own read-only query), and
// there is no Discord link while the invite is not set. GET requests and one SELECT only; nothing is written.
// Needs the website (http://127.0.0.1:8080) and the database.
//   tools\php\php.exe deploy\tests\p5_landing_page.php
// Helper mode (run by the test itself in a separate PHP process that loads MyAAC):
//   --helper after-launch   the launch box one minute after the launch, and the count it uses, as JSON
const SITE = 'http://127.0.0.1:8080';
const LAUNCH = '2026-12-12T05:00:00Z';
$root = dirname(__DIR__, 2);

if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	defined('BASE_URL') || define('BASE_URL', 'http://localhost:8080/'); // not set on the command line; only links use it
	require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
	$count = \LunarisSite\Site::onlineCount();
	echo json_encode(['count' => $count, 'html' => \LunarisSite\Landing::launchBox(\LunarisSite\Landing::launch() + 60, $count, '', false)]);
	exit;
}

$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
/** GET; never follows redirects. @return array{0: int, 1: string} */
function get(string $path): array
{
	$c = curl_init(SITE . $path);
	curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_FOLLOWLOCATION => false]);
	$body = (string)curl_exec($c);
	$status = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE);
	curl_close($c);
	return [$status, $body];
}
function text(string $html): string
{
	$html = (string)preg_replace('~<(script|style)\b.*?</\1>~is', ' ', $html);
	return trim((string)preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
}
function db(): PDO
{
	static $pdo = null;
	if ($pdo === null) {
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', (string)file_get_contents(dirname(__DIR__, 2) . '/server/config.lua'), $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
	}
	return $pdo;
}

// --- the home page ---------------------------------------------------------------------------------------------------
$requested = time();
[$status, $body] = get('/');
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $body), "the home page answers 200 without PHP errors ($status)");
/** An element with everything in it (balanced <div>s), from the given start tag. */
function element(string $body, string $startTag): string
{
	$start = strpos($body, $startTag);
	if ($start === false) {
		return '';
	}
	preg_match_all('~<div\b|</div>~i', $body, $tags, PREG_OFFSET_CAPTURE, $start);
	$depth = 0;
	foreach ($tags[0] as [$tag, $at]) {
		$depth += $tag === '</div>' ? -1 : 1;
		if ($depth === 0) {
			return substr($body, $start, $at + 6 - $start);
		}
	}
	return substr($body, $start);
}
$land = element($body, '<div class="land" id="land">');
check($land !== '', 'the landing sections are on the home page');
$beforeLaunch = $requested < strtotime(LAUNCH);

// the order: launch box, steps, pillars, at a glance, Founder packs (while sold), then the news
$order = ['land-launch', 'land-steps', 'land-pillars', 'land-glance'];
if ($beforeLaunch) {
	$order[] = 'land-founder';
}
$positions = array_map(static fn(string $id) => strpos($body, 'id="' . $id . '"'), $order);
$inOrder = !in_array(false, $positions, true);
for ($i = 1; $inOrder && $i < count($positions); $i++) {
	$inOrder = $positions[$i] > $positions[$i - 1];
}
check($inOrder, 'the sections come in order: ' . implode(', ', $order));
$news = db()->query("SELECT `title` FROM `myaac_news` WHERE `type` = 1 AND `hide` != 1 ORDER BY `date` DESC LIMIT 1")->fetchColumn();
if ($news !== false) {
	$newsAt = strpos($body, htmlspecialchars((string)$news, ENT_QUOTES), (int)end($positions));
	check($newsAt !== false && $newsAt > max($positions), 'the latest news ("' . $news . '") follows the landing sections');
}

// the countdown
$utc = new DateTimeImmutable(LAUNCH);
$eastern = $utc->setTimezone(new DateTimeZone('America/New_York'));
check($eastern->format('Y-m-d H:i l') === '2026-12-12 00:00 Saturday', 'the launch ' . LAUNCH . ' is Saturday 12 December 2026, 00:00 US Eastern');
check(str_contains($land, 'data-launch="' . LAUNCH . '"') && str_contains($land, '<time datetime="' . LAUNCH . '">'), 'the countdown and the date aim at exactly ' . LAUNCH);
$offers = (static function (string $file) {
	define('MYAAC', true); // offers.php is a MyAAC file (read only here)
	return require $file;
})($root . '/website/plugins/lunaris-payments/lib/offers.php');
check((new DateTimeImmutable($offers['founder']['until'], new DateTimeZone('America/New_York')))->getTimestamp() === $utc->getTimestamp(), 'the Founder packs are sold until the same moment (offers.php ' . $offers['founder']['until'] . ' US Eastern)');
if ($beforeLaunch) {
	preg_match_all('~<b data-unit="([dhms])">(\d+)</b>~', $land, $cells, PREG_SET_ORDER);
	$shown = [];
	foreach ($cells as [, $unit, $value]) {
		$shown[$unit] = (int)$value;
	}
	$left = ($shown['d'] ?? 0) * 86400 + ($shown['h'] ?? 0) * 3600 + ($shown['m'] ?? 0) * 60 + ($shown['s'] ?? 0);
	check(count($shown) === 4 && abs($left - (strtotime(LAUNCH) - $requested)) <= 5, "the countdown shows the time left as the page is made ({$shown['d']}d {$shown['h']}h {$shown['m']}m {$shown['s']}s)");
	check(str_contains($land, 'class="land-launch__local" hidden') && str_contains($body, 'Intl.DateTimeFormat'), "the visitor's own time is added under it (script)");
	check(str_contains(text($land), 'Saturday, December 12, 2026, 00:00 US Eastern'), 'the date in US Eastern for visitors without JavaScript');
	check(!str_contains($land, 'data-online='), 'no online count before the launch');
}
check((bool)preg_match('~class="lx-btn lx-btn--gold" href="[^"]*account/create">Create Account</a>~', $land), 'a gold "Create Account" button');

// Discord: one place (the template's config.ini social_discord), no button while it is not set
$ini = (string)file_get_contents($root . '/website/templates/tibiacom/config.ini');
$invite = preg_match('/^social_discord\s*=\s*"([^"]*)"/m', $ini, $d) ? trim($d[1]) : '';
if ($invite === '') {
	check(!preg_match('~discord\.(gg|com)~i', $land) && !str_contains($land, 'Join our Discord'), 'no Discord link while the invite is not set (config.ini social_discord is empty)');
} else {
	check(str_contains($land, 'href="' . htmlspecialchars($invite, ENT_QUOTES) . '"') && str_contains($land, 'Join our Discord'), 'the Discord button uses the invite from config.ini');
}

// after the launch: players online, staff not counted
$after = json_decode((string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper after-launch 2>&1'), true);
$sql = 'SELECT COUNT(*) FROM `players_online` `o` JOIN `players` `p` ON `p`.`id` = `o`.`player_id` JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id`';
$public = (int)db()->query($sql . ' WHERE `p`.`group_id` < 4 AND `a`.`type` < 4')->fetchColumn();
$all = (int)db()->query($sql)->fetchColumn();
$shownOnline = is_array($after) && preg_match('~<b data-online="(\d+)">([\d,]+)</b> Players? Online~', (string)$after['html'], $o) ? (int)$o[1] : -1;
check($shownOnline === $public && (int)($after['count'] ?? -1) === $public, "after the launch the box shows $shownOnline online now = $public by our own query without staff ($all with staff)");
check(is_array($after) && str_contains((string)$after['html'], 'land-launch--open') && !str_contains((string)$after['html'], 'data-unit='), 'after the launch the countdown is gone');

// steps, pillars and their proofs, at a glance from SERVER-INFO.md, the Founder packs
check(substr_count($land, '<li class="lx-step">') === 3, 'Join in 3 steps has 3 steps');
preg_match_all('~<a class="land-pillar__proof" href="([^"]+)"~', $land, $proofs);
check(count($proofs[1]) === 4, 'four pillars, each with a link to its proof');
[, $info] = get('/server-info');
foreach ($proofs[1] as $href) {
	$fragment = (string)parse_url($href, PHP_URL_FRAGMENT);
	check($fragment === '' || str_contains($info, 'id="' . $fragment . '"'), "the proof link $href leads to a section that exists");
}
$md = (string)preg_replace('/<!--.*?-->/s', '', (string)file_get_contents($root . '/deploy/SERVER-INFO.md'));
preg_match('/^## At a glance\s*$(.*?)^## /msi', $md, $glance);
preg_match_all('/^\|\s*([^|]+?)\s*\|/m', $glance[1] ?? '', $labels);
$labels = array_values(array_filter(array_map(static fn($l) => trim(str_replace(['**', '`'], '', $l)), $labels[1]), static fn($l) => $l !== '' && !preg_match('/^-+$/', $l)));
$landText = text($land);
foreach (array_slice($labels, 0, 6) as $label) {
	check(str_contains($landText, $label), "At a glance shows \"$label\" from SERVER-INFO.md");
}
if ($beforeLaunch) {
	foreach ($offers['founder']['packs'] as $pack) {
		check(str_contains($landText, $pack['name']) && str_contains($landText, '$' . number_format($pack['cents'] / 100, 2)), "the Founder packs show {$pack['name']} at $" . number_format($pack['cents'] / 100, 2));
	}
	check(str_contains($land, 'Best Value') && str_contains($land, 'founder"'), 'the Full Moon is marked "Best value", with a link to the Founder packs');
}

// hygiene: in-page links, our own classes
check(!preg_match('/href="#/', $land), 'no bare #anchor links');
preg_match_all('/class="([^"]+)"/', $land, $c);
preg_match_all('/class="([^"]+)"/', (string)file_get_contents($root . '/website/templates/tibiacom/tables.headline.html.twig'), $t);
$allowed = preg_split('/\s+/', trim((string)preg_replace('/\{[{%].*?[%}]\}/', ' ', implode(' ', $t[1]))));
$foreign = array_filter(array_unique(preg_split('/\s+/', trim(implode(' ', $c[1])))), static fn($cl) => $cl !== '' && !preg_match('/^(land|lx-|site-)/', $cl) && !in_array($cl, $allowed, true));
check(!$foreign, 'the landing uses only land-/lx-/site- classes and the template\'s box' . ($foreign ? ': ' . implode(', ', $foreign) : ''));

// only on the news page
[$s, $b] = get('/news/archive');
check($s === 200 && !str_contains($b, 'id="land-launch"'), "the news archive still works and has no landing ($s)");
check(!str_contains($info, 'id="land-launch"'), 'other pages have no landing (server-info)');

echo $failed ? "$failed check(s) failed\n" : "all checks passed\n";
exit($failed ? 1 : 0);
