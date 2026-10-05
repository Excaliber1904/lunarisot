<?php
// Phase 5 shop pages (deploy/WEBSITE-PLAN.md section 8, D-W11): /founder, /vip and /coins as a visitor who is not
// logged in. Every pack's and package's exact price and contents from lib/offers.php show, every reward picture
// exists and is used, the payment marks are the unchanged official files (images/payments/SOURCES.txt), no Apple Pay
// and no NOWPayments logo, in-page links carry the page's path (MyAAC's <base href>), and our markup uses only our
// own classes (shop-, lx-) besides the template's box. Logs nothing in and writes nothing (GET requests only).
// Needs the website (http://127.0.0.1:8080).
//   tools\php\php.exe deploy\tests\p5_shop_pages.php
// Helper mode (run by the test itself in a separate PHP process that loads MyAAC):
//   --helper contents     Payments::founderContents() of every pack, as JSON
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';
	$out = [];
	foreach (\LunarisPayments\Payments::founderPacks() as $id => $pack) {
		$out[$id] = \LunarisPayments\Payments::founderContents($pack);
	}
	echo json_encode($out);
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
/** GET; never follows redirects; the path is sent as it is. @return array{0: int, 1: string} */
function get(string $path): array
{
	$c = curl_init(SITE . $path);
	curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_FOLLOWLOCATION => false, CURLOPT_PATH_AS_IS => true]);
	$body = (string)curl_exec($c);
	$status = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE);
	curl_close($c);
	return [$status, $body];
}
/** The page's own part: our wrapper <div class="shop ..."> with everything in it (balanced <div>s). */
function ours(string $body, string $wrapper): string
{
	$start = strpos($body, '<div class="shop ' . $wrapper);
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
function text(string $html): string
{
	$html = (string)preg_replace('~<(script|style)\b.*?</\1>~is', ' ', $html);
	return trim((string)preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
}
function money(int $cents): string
{
	return '$' . number_format($cents / 100, 2);
}

define('MYAAC', true); // offers.php is a MyAAC file (read only here)
$offers = (static fn() => require $root . '/website/plugins/lunaris-payments/lib/offers.php')();
$contents = json_decode((string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper contents 2>&1'), true);
check(is_array($contents) && count($contents) === count($offers['founder']['packs']), 'the helper reads every pack\'s contents from Payments::founderContents()');

// the box markup belongs to the template (and Ui::table uses its table classes): those are allowed besides ours
preg_match_all('/class="([^"]+)"/', (string)file_get_contents($root . '/website/templates/tibiacom/tables.headline.html.twig'), $m);
$templateClasses = array_merge(['TableContent', 'LabelH'], preg_split('/\s+/', trim((string)preg_replace('/\{[{%].*?[%}]\}/', ' ', implode(' ', $m[1])))));
$forbidden = ['green', 'button', 'note', 'error', 'red', 'white', 'yellow', 'Button'];
/** Checks our part of a page: anchors carry the page path, only our classes, the shared rules. */
function common(string $page, string $part, string $path): void
{
	global $templateClasses, $forbidden;
	check($part !== '', "$page: our part of the page is there");
	check(!preg_match('/href="#/', $part), "$page: no bare #anchor links (MyAAC's <base href> would send them to the home page)");
	preg_match_all('/href="([^"]*#[^"]*)"/', $part, $a);
	$bad = array_filter($a[1], static fn(string $href): bool => !str_starts_with($href, $path . '#') && !preg_match('~^https?://[^/]+/~', $href));
	check(!$bad, "$page: every in-page link starts with $path# (" . count($a[1]) . ' links)' . ($bad ? ': ' . implode(', ', array_slice($bad, 0, 3)) : ''));
	foreach ($a[1] as $href) {
		if (str_starts_with($href, $path . '#')) {
			$id = substr($href, strlen($path) + 1);
			if (!str_contains($part, 'id="' . $id . '"')) {
				check(false, "$page: the link $href has a target");
			}
		}
	}
	preg_match_all('/class="([^"]+)"/', $part, $c);
	$classes = array_unique(preg_split('/\s+/', trim(implode(' ', $c[1]))));
	$foreign = array_filter($classes, static fn(string $cl): bool => $cl !== '' && !str_starts_with($cl, 'shop') && !str_starts_with($cl, 'lx-') && !in_array($cl, $templateClasses, true));
	check(!$foreign, "$page: our markup uses only shop-/lx- classes and the template's box" . ($foreign ? ': ' . implode(', ', array_slice($foreign, 0, 6)) : ''));
	check(!array_intersect($classes, $forbidden), "$page: none of the template's colliding classes (.green, .button, .note ...)");
	check(!preg_match('/apple\s*pay/i', text($part)) && !str_contains($part, 'apple-pay'), "$page: no Apple Pay");
	check(!preg_match('/nowpayments/i', $part), "$page: no NOWPayments name or logo");
	preg_match_all('/<img[^>]+src="([^"]+)"/', $part, $img);
	$missing = [];
	foreach (array_unique($img[1]) as $src) {
		$file = dirname(__DIR__, 2) . '/website/' . ltrim((string)parse_url($src, PHP_URL_PATH), '/');
		if (!str_starts_with($src, 'http') && !is_file($file)) {
			$missing[] = $src;
		}
	}
	check(!$missing, "$page: every picture it uses exists (" . count(array_unique($img[1])) . ')' . ($missing ? ': ' . implode(', ', $missing) : ''));
}

// --- the payment marks: the official files, unchanged --------------------------------------------------------------
$sources = (string)file_get_contents($root . '/website/images/payments/SOURCES.txt');
foreach (['google-pay-mark.svg', 'paypal-logo-white.png', 'paypal-logo-black.png'] as $mark) {
	preg_match('/' . preg_quote($mark, '/') . ' \([\d,]+ bytes, sha256 ([0-9a-f]{64})\)/', $sources, $s);
	$file = $root . '/website/images/payments/' . $mark;
	check(isset($s[1]) && is_file($file) && hash_file('sha256', $file) === $s[1], "the payment mark $mark is the file SOURCES.txt names (sha256)");
}

// --- /founder ----------------------------------------------------------------------------------------------------------
[$status, $body] = get('/founder');
$part = ours($body, 'shop--founder');
$plain = text($part);
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $body), "/founder answers 200 without PHP errors ($status)");
common('/founder', $part, '/founder');
check(str_contains($part, 'Become a Founder'), '/founder: the "Become a Founder" box (p2_payments checks it)');
foreach ($offers['founder']['packs'] as $id => $pack) {
	$card = '';
	if (preg_match('~<article class="shop-pack[^"]*" id="pack-' . preg_quote($id, '~') . '">(.*?)</article>~s', $part, $cm)) {
		$card = $cm[1];
	}
	check($card !== '', "/founder: the {$pack['name']} card");
	check(str_contains(text($card), money($pack['cents'])), "/founder: {$pack['name']} costs exactly " . money($pack['cents']));
	foreach ($contents[$id] ?? [] as $item) {
		check(stripos($card, htmlspecialchars($item, ENT_QUOTES)) !== false, "/founder: {$pack['name']} lists \"$item\" (shown in Title Case)");
	}
	foreach ($pack['mounts'] as $name => $mountId) {
		$file = 'images/lunaris/rewards/' . trim(preg_replace('/[^a-z0-9]+/', '-', strtolower($name)), '-') . '.gif';
		check(is_file($root . '/website/' . $file) && str_contains($card, 'src="' . $file . '"'), "/founder: {$pack['name']} pictures the $name mount ($file)");
	}
	foreach ($pack['outfits'] as $name => $looks) {
		foreach (['male', 'female'] as $sex) {
			$file = 'images/lunaris/rewards/' . trim(preg_replace('/[^a-z0-9]+/', '-', strtolower($name)), '-') . "-$sex.gif";
			check(is_file($root . '/website/' . $file) && str_contains($card, 'src="' . $file . '"'), "/founder: {$pack['name']} pictures the $name outfit, $sex, with both addons ($file)");
		}
	}
	check(str_contains($card, 'images/lunaris/lunari.svg') && str_contains($card, 'images/lunaris/moon-'), "/founder: {$pack['name']} has the Lunari coin and its moon phase");
	check(str_contains($card, 'Log In to Buy') && !str_contains($card, 'name="provider"'), "/founder: {$pack['name']} asks a visitor to log in (no payment buttons)");
}
check((bool)preg_match('~id="pack-f_fullmoon">\s*<span class="lx-badge lx-badge--gold shop-pack__ribbon">Best Value</span>~', $part), '/founder: the Full Moon pack is marked "Best value"');
check(str_contains($part, 'images/payments/paypal-logo-black.png') && str_contains($part, 'images/payments/google-pay-mark.svg'), '/founder: the payment methods show the PayPal logo (black on the light page) and the Google Pay mark');
check(str_contains($plain, 'Payment Methods:') && str_contains($plain, 'Card'), '/founder: "Payment methods" with the card');
check((bool)preg_match('~<time class="shop-local" datetime="2026-12-12T05:00:00Z">~', $part), '/founder: sold until 2026-12-12T05:00:00Z (00:00 US Eastern), shown in the visitor\'s time too');
check(str_contains($part, 'refunds') && str_contains($plain, 'Refundable Until the Launch'), '/founder: refundable until the launch, with the refund policy');
check(substr_count($part, 'class="lx-note') === 1, '/founder: one "Important" note');
[, $evil] = get('//evil.example/?subtopic=founder');
check(!str_contains($evil, 'evil.example') && str_contains($evil, 'href="/founder#packs"'), '/founder asked for under another host\'s path still links only to /founder# (S6)');

// --- /vip --------------------------------------------------------------------------------------------------------------
[$status, $body] = get('/vip');
$part = ours($body, 'shop--vip');
$plain = text($part);
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $body), "/vip answers 200 without PHP errors ($status)");
common('/vip', $part, '/vip');
$vip = $offers['vip'];
$baseDays = min(array_keys($vip));
$basePrice = $vip[$baseDays];
foreach ($vip as $days => $price) {
	$card = '';
	if (preg_match('~<b class="shop-price__days">' . $days . ' Days</b>(.*?)<div class="shop-price__buy">~s', $part, $cm)) {
		$card = text($cm[1]);
	}
	check(str_contains($card, number_format($price) . ' Lunari'), "/vip: $days days cost exactly " . number_format($price) . ' Lunari');
	// the price per 30 days, exact: 850 * 30 / 90 = 283 1/3
	$whole = intdiv($price * 30, $days);
	$rest = ($price * 30) % $days;
	$glyph = $rest === 0 ? '' : ['1/3' => '⅓', '2/3' => '⅔', '1/2' => '½'][($rest / gcd($rest, $days)) . '/' . ($days / gcd($rest, $days))] ?? '?';
	check(str_contains($card, number_format($whole) . $glyph . ' per 30 days'), "/vip: $days days = " . number_format($whole) . $glyph . ' per 30 days');
	$save = $basePrice * $days / $baseDays - $price;
	check($save <= 0 ? !str_contains($card, 'Save') : str_contains($card, 'Save ' . number_format($save) . ' Lunari'), "/vip: $days days save " . ($save > 0 ? number_format($save) . ' Lunari against ' . ($days / $baseDays) . " x $baseDays days" : 'nothing (the base price)'));
}
function gcd(int $a, int $b): int
{
	return $b === 0 ? $a : gcd($b, $a % $b);
}
foreach (['celestial-avenger-male', 'celestial-avenger-female', 'dawnbringer-pegasus', 'wrathfire-pegasus', 'skybreaker-pegasus'] as $picture) {
	$file = "images/lunaris/rewards/$picture.gif";
	check(is_file($root . '/website/' . $file) && str_contains($part, 'src="' . $file . '"'), "/vip: pictures $picture");
}
foreach (['+10% Experience', 'Exercise 10% Faster', '+10 Health, +20 Mana', 'Keep Your House 10 Days', 'Others see "He is VIP." when they look at you'] as $perk) {
	check(str_contains($plain, $perk), "/vip: the perk \"$perk\"");
}
// the owner's layout rule (symmetrical panels): the perk cards fill whole rows of 3 (desktop) and of 2
$perkCards = substr_count($part, 'class="lx-card lx-card--icon shop-perk"');
check($perkCards > 0 && $perkCards % 6 === 0, "/vip: $perkCards perk cards, whole rows of 3 and of 2");
check(str_contains($plain, 'premium for free') && str_contains($plain, 'Every 30 days of VIP bought add 1 loyalty point'), '/vip: everyone is premium for free, every 30 days of VIP bought add 1 loyalty point (D78)');
check(substr_count($part, 'Log In to Buy') === count($vip) && !str_contains($part, 'name="nonce"'), '/vip: a visitor sees "Log in to buy" on every price, no buy form');
check(substr_count($part, 'class="lx-note') === 1, '/vip: one "Important" note');

// --- /coins ------------------------------------------------------------------------------------------------------------
[$status, $body] = get('/coins');
$part = ours($body, 'shop--coins');
$plain = text($part);
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $body), "/coins answers 200 without PHP errors ($status)");
common('/coins', $part, '/coins');
foreach ($offers['coins'] as $id => $package) {
	$total = $package['coins'] + $package['bonus'];
	$card = preg_match('~<b class="shop-pkg__total">' . preg_quote(number_format($total), '~') . ' Lunari</b>(.*?)</span></div>~s', $part, $cm) ? text($cm[0]) : '';
	check(str_contains($card, money($package['cents'])), "/coins: " . number_format($total) . ' Lunari cost exactly ' . money($package['cents']));
	check($package['bonus'] > 0 ? str_contains($card, number_format($package['coins']) . ' + ' . number_format($package['bonus']) . ' bonus') : str_contains($card, 'No bonus'),
		'/coins: ' . number_format($total) . ' = ' . number_format($package['coins']) . ($package['bonus'] ? ' + ' . number_format($package['bonus']) . ' bonus' : ', no bonus'));
}
check(str_contains($body, 'account_login') && !str_contains($body, 'Pay With'), '/coins: a visitor gets the login form and no payment buttons (p2_payments checks it)');
check(str_contains($part, 'images/payments/paypal-logo-black.png') && str_contains($part, 'images/payments/google-pay-mark.svg'), '/coins: the payment methods with the official marks');
check(str_contains($part, 'where-your-money-goes'), '/coins: a link to "Where your money goes"');

echo $failed ? "$failed check(s) failed\n" : "all checks passed\n";
exit($failed ? 1 : 0);
