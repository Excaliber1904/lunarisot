<?php
// The home page (deploy/WEBSITE-PLAN.md D-W8 and "Polish" Part 4, website/plugins/lunaris-site): before the launch, in
// this order, the launch box, Join in 3 steps, the four pillars, At a glance, the Founder packs and then the news
// (the newest post in full, older ones as rows, the archive); from the launch the News Ticker and the news first,
// then the steps, pillars and At a glance, with no countdown and no Founder packs. The countdown aims at
// 2026-12-12T05:00:00Z (Saturday 12 December 2026, 00:00 US Eastern, the Founder packs' end too), the online count
// leaves staff out (checked against our own read-only query), and there is no Discord link while the invite is not
// set. GET requests and SELECTs only; nothing is written.
// Needs the website (http://127.0.0.1:8080) and the database.
//   tools\php\php.exe deploy\tests\p5_landing_page.php
// Helper mode (run by the test itself in a separate PHP process that loads MyAAC):
//   --helper after-launch   the home page one minute after the launch, and the online count without staff, as JSON
const SITE = 'http://127.0.0.1:8080';
const LAUNCH = '2026-12-12T05:00:00Z';
$root = dirname(__DIR__, 2);

if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	defined('BASE_URL') || define('BASE_URL', 'http://localhost:8080/'); // not set on the command line; only links use it
	$twig_loader->prependPath(TEMPLATES . 'tibiacom'); // the template's box (tables.headline.html.twig), as on the site
	require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
	echo json_encode(['count' => \LunarisSite\Site::onlineCount(), 'html' => \LunarisSite\Landing::home(\LunarisSite\Landing::launch() + 60, false)]);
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
check($land !== '', 'the home page sections are there');
$beforeLaunch = $requested < strtotime(LAUNCH);

/** True when the sections with these ids are all in $html, in this order. */
function inOrder(string $html, array $ids): bool
{
	$at = -1;
	foreach ($ids as $id) {
		$next = strpos($html, 'id="' . $id . '"');
		if ($next === false || $next < $at) {
			return false;
		}
		$at = $next;
	}
	return true;
}
// before the launch: everything about the server first, the news last; from the launch: the ticker and the news first
$order = $beforeLaunch ? ['land-launch', 'land-steps', 'land-pillars', 'land-glance', 'land-founder', 'land-news'] : ['land-news', 'land-steps', 'land-pillars', 'land-glance'];
check(inOrder($land, $order), 'the sections come in order: ' . implode(', ', $order));
if ($beforeLaunch) {
	check(!str_contains($land, 'id="land-ticker"'), 'no News Ticker before the launch (owner, 2026-10-02: the news comes to the front after the launch)');
}
check(!str_contains($body, 'id="NewsTicker"') && !str_contains($body, 'id="FeaturedArticle"'), "MyAAC's own ticker and featured article are not printed (the home page has its own)");

// the news: the newest post in full (its title a link to its own page), up to four older ones as rows, the archive
$newest = db()->query("SELECT `id`, `title` FROM `myaac_news` WHERE `type` = 1 AND `hide` != 1 ORDER BY `date` DESC, `id` DESC LIMIT 1")->fetch(PDO::FETCH_ASSOC);
$newsCount = (int)db()->query("SELECT COUNT(*) FROM `myaac_news` WHERE `type` = 1 AND `hide` != 1")->fetchColumn();
$newsBox = element($land, '<div class="site-anchor" id="land-news">');
if ($newest) {
	$titleLink = '~<h2 class="lx-news__title"><a href="[^"]*news/archive/' . (int)$newest['id'] . '">' . preg_quote(htmlspecialchars((string)$newest['title'], ENT_QUOTES), '~') . '</a></h2>~';
	check(substr_count($newsBox, '<article class="lx-news land-post">') === 1 && preg_match($titleLink, $newsBox) === 1, 'the news: the newest post ("' . $newest['title'] . '") in full, its title a link to its own page');
	$older = min($newsCount, 5) - 1;
	check(substr_count($newsBox, 'class="land-older__row"') === $older && ($older === 0 || str_contains($newsBox, '>Older News</h3>')), "the older posts as rows: $older");
	check((bool)preg_match('~<a class="lx-btn" href="[^"]*news/archive">News Archive</a>~', $newsBox), 'a button to the News Archive');
	preg_match_all('~<time class="(?:lx-news__date|land-older__date)" datetime="[^"]+">(\d{1,2} [A-Z][a-z]{2} \d{4})</time>~', $newsBox, $dates);
	check(count($dates[1]) === min($newsCount, 5), 'dates as "1 Oct 2026": ' . implode(', ', $dates[1]));
} else {
	check(str_contains($newsBox, 'No news yet.'), 'no news yet: the box says so');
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
	// day first, like every date on the site (owner, wording review 2026-10-04, S-3)
	check(str_contains(text($land), 'Saturday, 12 December 2026, 00:00 US Eastern'), 'the date in US Eastern for visitors without JavaScript');
}
check((bool)preg_match('~class="lx-btn lx-btn--gold" href="[^"]*account/create">Create Account</a>~', $land), 'a gold "Create Account" button');

// Discord: one place (the template's config.ini social_discord), no button while it is not set
$ini = (string)file_get_contents($root . '/website/templates/tibiacom/config.ini');
$invite = preg_match('/^social_discord\s*=\s*"([^"]*)"/m', $ini, $d) ? trim($d[1]) : '';
if ($invite === '') {
	check(!preg_match('~discord\.(gg|com)~i', $land) && !str_contains($land, 'Join Our Discord'), 'no Discord link while the invite is not set (config.ini social_discord is empty)');
} elseif ($beforeLaunch) {
	check(str_contains($land, 'href="' . htmlspecialchars($invite, ENT_QUOTES) . '"') && str_contains($land, 'Join Our Discord'), 'the Discord button uses the invite from config.ini');
}

// from the launch (the home page one minute after it): the News Ticker and the news first, then the steps, pillars and
// At a glance; no countdown (and no "Is Open" box: the top strip shows the players online) and no Founder packs
$after = json_decode((string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper after-launch 2>&1'), true);
$afterHtml = is_array($after) ? (string)$after['html'] : '';
check(!str_contains($afterHtml, 'id="land-launch"') && !str_contains($afterHtml, 'data-unit=') && !str_contains($afterHtml, ' Is Open'), 'after the launch the countdown is gone, with no "Is Open" box in its place');
check($afterHtml !== '' && !str_contains($afterHtml, 'id="land-founder"'), 'after the launch the Founder packs are gone');
$tickerRows = db()->query("SELECT `id` FROM `myaac_news` WHERE `type` IN (1, 2) AND `hide` != 1 ORDER BY `date` DESC, `id` DESC LIMIT 5")->fetchAll(PDO::FETCH_COLUMN);
$afterOrder = $tickerRows ? ['land-ticker', 'land-news', 'land-steps', 'land-pillars', 'land-glance'] : ['land-news', 'land-steps', 'land-pillars', 'land-glance'];
check(inOrder($afterHtml, $afterOrder), 'after the launch the sections come in order: ' . implode(', ', $afterOrder));
if ($tickerRows) {
	preg_match_all('~<a class="lx-ticker__row" href="[^"]*news/archive/(\d+)">~', $afterHtml, $rows);
	check(array_map('intval', $rows[1]) === array_map('intval', $tickerRows), 'the ticker: the newest short news and posts, newest first, each row a link to its text (' . implode(', ', $tickerRows) . ')');
}
// the top strip shows the players online from the launch on: staff not counted
$sql = 'SELECT COUNT(*) FROM `players_online` `o` JOIN `players` `p` ON `p`.`id` = `o`.`player_id` JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id`';
$public = (int)db()->query($sql . ' WHERE `p`.`group_id` < 4 AND `a`.`type` < 4')->fetchColumn();
$all = (int)db()->query($sql)->fetchColumn();
check(is_array($after) && (int)$after['count'] === $public, "the online count is $public by our own query without staff ($all with staff)");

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
