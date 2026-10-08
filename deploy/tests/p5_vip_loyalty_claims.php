<?php
// What the website and the marketing say VIP gives and how loyalty grows, against the code (owner, 2026-10-07: "this is
// not accurate anymore as we sell additional loyalty points with higher tiers of vip purchase"; the website and boosts
// chat, part A). Since D78 VIP bought adds loyalty points (1 for every 30 days, server/data/libs/systems/loyalty.lua) and
// VIP gives a little extra power (critical hit chance, a stronger familiar: vip.lua), so no page may still say loyalty is
// never sold, VIP is only "comfort, looks and +10% experience" or "nothing you can't earn". Each place says the owner's
// words instead (the VIP & Loyalty page's own line): the home page's Fair Shop card, the login page's list, the FAQ (its
// database copy too), Where Your Money Goes and the Terms; and "no weapons or armor for money" is checked against what the
// Store sells (its catalog's item ids in items.xml). The marketing texts: deploy/marketing/check-facts.php fails the
// same claims, and must report 0 problems. Reads only. Needs the website (http://127.0.0.1:8080) and the database.
//   tools\php\php.exe deploy\tests\p5_vip_loyalty_claims.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}
function get(string $url): array
{
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
	$body = (string)curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$status, $body];
}
function source(string $path): string
{
	global $root;
	foreach (["$root/deploy/server-overrides/$path", "$root/server/$path"] as $file) {
		if (is_file($file)) {
			return (string)file_get_contents($file);
		}
	}
	return '';
}
function plain(string $html): string
{
	$html = preg_replace('~<(script|style)\b.*?</\1>~is', ' ', $html);
	return trim((string)preg_replace('/\s+/', ' ', html_entity_decode(strip_tags((string)$html), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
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

// --- the facts, from the game's code ------------------------------------------------------------------------------------
$loyalty = source('data/libs/systems/loyalty.lua');
$vip = source('data/libs/systems/vip.lua');
$loyaltySold = (bool)preg_match('/local vipPoints = math\.floor\(math\.max\(0, vipDaysBought\) \/ Loyalty\.daysPerPoint\)/', $loyalty)
	&& str_contains($loyalty, 'points = timePoints + vipPoints');
$crit = preg_match('/^\s*critChance = (\d+),/m', $vip, $m) ? (int)$m[1] : 0;
$familiar = preg_match('/^\s*familiarDamagePercent = (\d+),/m', $vip, $m) ? (int)$m[1] : 0;
check($loyaltySold && $crit > 0 && $familiar > 0, sprintf('the code: VIP bought adds loyalty points (loyalty.lua), VIP adds +%s%% critical hit chance and a %d%% stronger familiar (vip.lua)', rtrim(rtrim(number_format($crit / 100, 2), '0'), '.'), $familiar));

// what no page may say while those facts hold (the same claims check-facts.php fails in the marketing texts)
$false = [];
if ($crit > 0 || $familiar > 0) {
	$false['/comfort,? looks,? (and )?\+10%|nothing you can.t earn|comfort and a small experience bonus|never gear or damage|no gear, damage or power|can.t buy power/i'] = 'VIP is more than comfort and experience';
}
if ($loyaltySold) {
	$false['/loyalty[^.]{0,40}never (sold|bought|from buying)|never (sold|bought)[^.]{0,20}loyalty/i'] = 'VIP bought adds loyalty';
}

// --- the pages ------------------------------------------------------------------------------------------------------------
$pages = [
	// path => [what, the owner's words it must show (2026-10-07)]
	'/' => ['the home page (the Fair Shop card)', ['Premium is free for everyone. VIP is optional: more experience, a little extra power and comfort. Every loyalty title also comes with time.']],
	'/account/manage' => ['the login page (New to LunarisOT?)', ['Every loyalty title comes with time.']],
	'/faq' => ['the FAQ (Is premium free?)', ['VIP is optional and paid: more experience, a little extra power and comfort, and its own outfit and mounts: VIP & Loyalty.']],
	'/where-your-money-goes' => ['Where Your Money Goes', [
		'No weapons or armor for money. Every piece you fight with comes from playing.',
		'Every loyalty title comes with time. VIP bought only gets you there faster: every 30 days of VIP add 1 loyalty point.',
		'Everyone plays with premium for free. VIP is optional and paid: more experience, a little extra power and comfort, and its own outfit and mounts (every perk is on the VIP & Loyalty page).',
	]],
	'/terms' => ['the Terms of Service', ['No weapons or armor for money: they come from playing.']],
	'/vip' => ['the VIP & Loyalty page (where the words come from)', ['Optional and paid, for your whole account: more experience, a little extra power and comfort, and its own outfit and mounts.']],
	'/server-info' => ['Server Info', ['every loyalty title can be reached with time alone. VIP bought only gets you there faster.']],
];
foreach ($pages as $path => [$what, $lines]) {
	[$status, $html] = get(SITE . $path);
	$text = plain($html);
	$wrong = [];
	foreach ($false as $re => $why) {
		if (preg_match_all($re, $text, $hits)) {
			foreach ($hits[0] as $hit) {
				$wrong[] = "\"$hit\" ($why)";
			}
		}
	}
	$missing = array_values(array_filter($lines, static fn($l) => !str_contains($text, $l)));
	check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $html) && !$wrong && !$missing,
		"$path, $what: the owner's words, nothing the code contradicts" . ($wrong ? '; says ' . implode(', ', $wrong) : '') . ($missing ? '; missing "' . implode('", "', $missing) . '"' : ''));
}

// the FAQ's database copy is the file's answer (the bootstrap swaps the first text, untrue since D78, while unedited)
$faq = require "$root/setup/faq-entries.php";
$rowId = (int)db()->query("SELECT row_id FROM myaac_lunaris_seed WHERE kind = 'faq' AND seed_key = 'premium'")->fetchColumn();
$answer = (string)db()->query('SELECT answer FROM myaac_faq WHERE id = ' . $rowId)->fetchColumn();
check($rowId > 0 && $answer === $faq['premium'][1], 'the FAQ\'s "Is premium free?" in the database is setup/faq-entries.php\'s answer');

// "no weapons or armor for money": no item the Store sells is a weapon or armor in items.xml (house decorations and
// furniture may be id ranges there: their catalogs sell nothing else)
$xml = (string)file_get_contents("$root/server/data/items/items.xml");
$gear = [];
$storeIds = 0;
foreach (glob("$root/server/data/modules/scripts/gamestore/catalog/*.lua") as $catalog) {
	preg_match_all('/itemtype\s*=\s*(\d+)/', (string)file_get_contents($catalog), $ids);
	foreach (array_unique($ids[1]) as $id) {
		$storeIds++;
		if (!preg_match('~<item id="' . $id . '"[^>]*?(?:/>|>(.*?)</item>)~s', $xml, $item)) {
			if (!preg_match('/^house_/', basename($catalog)) && basename($catalog) !== 'tournament_exclusive_offers.lua') {
				$gear[] = "$id (" . basename($catalog) . ': not in items.xml by its own id)';
			}
			continue;
		}
		if (preg_match('/key="(weapontype|armor|attack|defense|shootrange)"|key="slottype" value="(head|body|legs|feet|two-handed|hand|shield)"/i', $item[1] ?? '', $k)) {
			$gear[] = "$id (" . basename($catalog) . ": $k[0])";
		}
	}
}
check($storeIds > 100 && !$gear, "no weapons or armor for money: none of the Store's $storeIds item ids is a weapon or armor in items.xml" . ($gear ? ': ' . implode(', ', $gear) : ''));

// --- the marketing texts: check-facts.php fails the same claims ------------------------------------------------------
$out = [];
exec(escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg("$root/deploy/marketing/check-facts.php") . ' --site=' . escapeshellarg('http://localhost:8080') . ' 2>&1', $out);
$texts = preg_grep('/^Texts: \d+ files checked, \d+ problems/', $out);
$fails = array_values(preg_grep('/^FAIL\s/', $out));
check((bool)$texts && str_contains((string)reset($texts), ', 0 problems'), 'the marketing texts: ' . trim((string)reset($texts)) . ($fails ? ' - ' . implode(' | ', array_slice($fails, 0, 5)) : ''));

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
