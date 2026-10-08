<?php
// The trust pages after their plain-words pass (website chat 2, Part 4; owner D-W19, 2026-10-03), then Terms v3, Refunds
// v3 and Privacy v4 (2026-10-04: card payments sold through Link with Stripe's 60-day refunds, D64; remembered devices
// and Log Out Everywhere), Refunds v4 (a refund of Lunari already spent locks the account), Privacy v5 (the Lunaris
// Client's problem reports) and Where Your Money Goes v2 (setup/trust-pages.php; the Server Rules have p5_rules_page.php),
// with D78's lines of 2026-10-07 (VIP bought adds loyalty, VIP a little power, no weapons or armor for money). Each page is
// our current text (the database copy equals the file), keeps its layout with most lines led by their point in bold,
// and every number and promise is checked against the code and config that make it true: the payments plugin (coins,
// LN- order numbers, the chargeback lock and what unlocks it, Founder packs), the providers switched on at launch,
// the cookies and browser storage the site really uses, every table that keeps an IP address, how long the game keeps
// hunting time and gold transfers, what the Discord bridge posts, loyalty, VIP and premium. Also: deploy/DISCORD.md's
// "Lunari and Payments" says the same. Reads only. Needs the website (http://127.0.0.1:8080).
//   tools\php\php.exe deploy\tests\p5_trust_pages.php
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
function get(string $url, array &$headers = []): array
{
	$headers = [];
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60,
		CURLOPT_HEADERFUNCTION => static function ($ch, string $line) use (&$headers): int {
			if (stripos($line, 'Set-Cookie:') === 0) {
				$headers[] = trim(substr($line, 11));
			}
			return strlen($line);
		}]);
	$body = (string)curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$status, $body];
}
function source(string $path): string
{
	global $root;
	foreach (["$root/deploy/server-overrides/$path", "$root/server/$path", "$root/$path"] as $file) {
		if (is_file($file)) {
			return (string)file_get_contents($file);
		}
	}
	return '';
}
function plain(string $html): string
{
	return trim((string)preg_replace('/\s+/', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES)));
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
$num = static fn(string $src, string $key): ?int => preg_match('/\b' . preg_quote($key, '/') . '\s*=\s*(\d+)/', $src, $m) ? (int)$m[1] : null;
$config = (string)@file_get_contents("$root/server/config.lua");
$lua = static fn(string $key): ?string => preg_match('/^' . preg_quote($key, '/') . '\s*=\s*"?([^"\r\n]*?)"?\s*(--.*)?$/m', $config, $m) ? trim($m[1]) : null;
$payments = (string)file_get_contents("$root/website/plugins/lunaris-payments/lib/Payments.php");
$offers = (string)file_get_contents("$root/website/plugins/lunaris-payments/lib/offers.php");
$plan = (string)file_get_contents("$root/deploy/LAUNCH-PLAN.md");
$file = require "$root/setup/trust-pages.php";

$pages = [];
foreach (['terms' => 'v3', 'refunds' => 'v4', 'privacy' => 'v6', 'where-your-money-goes' => 'v2'] as $name => $version) {
	[$status, $html] = get(SITE . '/' . $name);
	$start = strpos($html, '<!-- lunarisot-trust ' . $version . ' -->');
	$body = $start !== false ? substr($html, $start, (int)strpos($html, '</main>') - $start) : '';
	$pages[$name] = ['html' => $body, 'text' => plain($body)];
	$dbBody = (string)db()->query('SELECT body FROM myaac_pages WHERE name = ' . db()->quote($name))->fetchColumn();
	preg_match_all('~<li>(.*?)</li>~s', $body, $li);
	$bold = count(array_filter($li[1] ?? [], static fn($l) => str_starts_with(trim($l), '<b>')));
	check($status === 200 && $start !== false && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $html)
		&& md5(str_replace("\r", '', $dbBody)) === md5(str_replace("\r", '', $file[$name][1])) && $bold >= (int)ceil(count($li[1]) * 0.8),
		"/$name: our text $version (the database copy equals setup/trust-pages.php), $bold of " . count($li[1]) . ' lines led by their point in bold');
}
$t = static fn(string $page): string => $pages[$page]['text'];

// --- Terms ------------------------------------------------------------------------------------------------------------
preg_match_all('~<h3>([^<]+)</h3>~', $pages['terms']['html'], $h);
check(($h[1] ?? []) === ['Who We Are', 'Your Account', 'Lunari, VIP and Founder Packs', 'The Server', 'Changes', 'Contact'], 'Terms keeps its sections: ' . implode(', ', $h[1] ?? []));
check(str_contains($payments, "UPDATE `accounts` SET `coins` = `coins` + ?") && !str_contains($payments, "`coins_transferable` = `coins_transferable` +")
	&& str_contains($t('terms'), "they can't be changed back into money or moved to another account"), 'Lunari can\'t be moved to another account: the plugin credits the non-transferable coins');
check($num(source('data/libs/systems/anti_bot.lua'), 'sharedIpMin') === 3 && str_contains($t('terms'), 'at most 2 characters online at the same time'), 'several accounts, still at most 2 characters online (the rules, the IP watch from 3)');
$ini = (string)file_get_contents("$root/website/templates/tibiacom/config.ini");
check(str_contains($offers, "'until' => '2026-12-12 00:00'") && str_contains($ini, 'launch_utc = "2026-12-12T05:00:00Z"') && str_contains($t('terms'), 'Founder packs are sold only until the launch.'), 'Founder packs are sold until the launch (offers.php = config.ini launch_utc)');
check($lua('globalServerSaveTime') === '06:00:00' && $lua('globalServerSaveShutdown') === 'true' && str_contains((string)file_get_contents("$root/deploy/linux/install.sh"), 'TIMEZONE="America/New_York"')
	&& str_contains($t('terms'), 'The server restarts every day at the 06:00 US Eastern server save.'), 'a restart every day at the 06:00 US Eastern server save (config.lua, the VPS time zone)');
check(str_contains($plan, '**Double Loot only as compensation**') && str_contains($t('terms'), 'we may make up for it in the game') && !str_contains($t('terms'), "We don't pay compensation"), 'downtime: no money back, but we may make up for a long outage in the game (D20)');
check(str_contains($t('terms'), 'We never wipe characters after the launch.') && str_contains($t('terms'), 'You must be at least 13 years old.'), 'no wipes after the launch; 13 years and up');

// --- Refunds ----------------------------------------------------------------------------------------------------------
check(preg_match('/\*\*Refunds: unspent Lunari within 14 days on request/', $plan) === 1 && str_contains($t('refunds'), 'Lunari you have not spent: refunded within 14 days'), 'unspent Lunari: 14 days (D18)');
check(str_contains($payments, "\$ref = 'LN-'") && str_contains($pages['refunds']['html'], 'It starts with <code>LN-</code>')
	&& str_contains((string)file_get_contents("$root/website/plugins/lunaris-payments/pages/coins.php"), "Ui::box('Your Payments'") && str_contains($t('refunds'), 'under Your Payments'),
	'order numbers start with LN- and are listed on Buy Lunari under Your Payments');
$provider = (string)file_get_contents("$root/deploy/payments.example.php");
check(preg_match("~'nowpayments' => \[\s*'enabled' => false~", $provider) === 1 && !preg_match('/crypto|wallet|coin you|network fee/i', $t('refunds')) && str_contains($t('refunds'), 'to the same card or PayPal account'),
	'refunds go back to the card or PayPal account; no crypto line while crypto is off (D-W11)');
check((bool)preg_match("~case 'dispute':.*?takeBack\(.*?if \(\\\$short > 0\) \{.*?self::holdLock\(~s", $payments) && str_contains($t('refunds'), 'A reversed payment takes its Lunari back.') && str_contains($t('refunds'), 'Lunari already spent? The account is locked until it is sorted out.'),
	'a reversed payment takes its Lunari back; already spent locks the account (Payments dispute)');
// the lock goes only through releaseLock (a won dispute, an admin's own refund: when no other payment holds it) or an
// admin's unlock
check(substr_count($payments, 'self::unlockAccount(') === 2 && (bool)preg_match("~private static function releaseLock.*?if \(\\\$other === false\) \{\s*self::unlockAccount\(~s", $payments)
	&& (bool)preg_match("~case 'dispute_won':.*?self::releaseLock\(~s", $payments) && (bool)preg_match("~public static function adminUnlock.*?self::unlockAccount\(~s", $payments)
	&& str_contains($t('refunds'), 'Closed in our favor? The account opens again and the Lunari come back.'), 'only a case closed in our favor (or an admin) unlocks it, and the Lunari come back (dispute_won)');
check((bool)preg_match("~case 'dispute':.*?setFounderRevoked\(\\\$id, true\)~s", $payments) && str_contains($t('refunds'), 'A reversed Founder pack is canceled.'), 'a reversed Founder pack is canceled');
check(str_contains($payments, "'Founder pack cancelled before delivery'") && str_contains($t('refunds'), 'Founder packs: refunded until the launch. Once a pack is delivered in the game, it can\'t be.'), 'Founder packs: refunded before delivery, not after');

// --- Privacy ----------------------------------------------------------------------------------------------------------
check(preg_match("~'stripe' => \[~", $provider) && preg_match("~'paypal' => \[~", $provider) && !preg_match('/NOWPayments/i', $t('privacy'))
	&& str_contains($t('privacy'), 'Payments are handled by Stripe and PayPal'), 'the payment providers: Stripe and PayPal (NOWPayments off at launch, D-W11)');
// D64 (2026-10-04): with Stripe Managed Payments, card payments are sold through Link (Stripe the seller of record, the
// statement LINK.COM* LUNARISOT) and Stripe may refund within 60 days whatever our policy says. The pages say so exactly
// while the VPS template turns Managed Payments on (and the checkout sends it); without it these lines must go.
$managed = (bool)preg_match("~'managed_payments' => true~", $provider);
$stripeSource = (string)file_get_contents("$root/website/plugins/lunaris-payments/lib/providers/Stripe.php");
$linkLines = str_contains($t('terms'), 'Card payments are sold through Link, Stripe\'s checkout: Stripe is the seller for them and takes care of the sales tax, and your card statement shows LINK.COM* LUNARISOT.')
	&& str_contains($t('refunds'), 'Stripe may refund one within 60 days, even when this page would not.') && str_contains($pages['refunds']['html'], 'href="https://support.link.com/topics/sold-through-link"')
	&& str_contains($t('privacy'), 'Card payments are sold through Link') && str_contains($t('privacy'), 'Stripe with its Link checkout');
check($managed === $linkLines && $managed && str_contains($stripeSource, "\$form['managed_payments'] = ['enabled' => 'true'];"),
	'card payments sold through Link and Stripe\'s 60-day refunds on Terms, Refunds and Privacy, as the VPS template turns Managed Payments on (D64)');
// owner, 2026-10-04: a refund that takes back Lunari already spent locks the account as a chargeback does (Stripe may
// refund on its own), except a refund the admin made or marked in the admin panel ('approved')
// (the approval read into $approved since b91bc747, Astra 02 round 3; the regex took only the older inline form until
// 2026-10-07)
check((bool)preg_match("~case 'refund':(?:(?!case 'dispute').)*(?:if \(!empty\(\\\$event\['approved'\]\)\)|\\\$approved = !empty\(\\\$event\['approved'\]\);\s*if \(\\\$approved\)).*?\} elseif \(\\\$short > 0\) \{\s*\[\\\$holds, \\\$words\] = self::holdLock\(~s", $payments)
	&& (bool)preg_match("~public static function adminRefund.*?'approved' => true~s", $payments)
	&& str_contains($t('refunds'), 'A refund takes back the Lunari it paid for. Some already spent? Then the account is locked until it is sorted out, as with a chargeback.'),
	'a refund takes back its Lunari; some already spent locks the account as a chargeback does (not an admin\'s own refund)');
$cookies = [];
foreach (['/', '/privacy', '/account/create', '/support', '/server-info'] as $page) {
	$set = [];
	get(SITE . $page, $set);
	foreach ($set as $c) {
		$cookies[strtok($c, '=')] = $c;
	}
}
$code = '';
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$root/website", FilesystemIterator::SKIP_DOTS));
$storage = [];
$setcookie = [];
foreach ($it as $f) {
	$p = str_replace('\\', '/', $f->getPathname());
	if (preg_match('~/website/(vendor|node_modules|system/cache|tools/ext|files|install|images)/~', $p) || !preg_match('/\.(php|twig|js)$/', $p) || str_ends_with($p, '.min.js')) {
		continue;
	}
	$src = (string)file_get_contents($p);
	if (preg_match_all('~localStorage\.(?:setItem|getItem)\(\s*[\'"]([^\'"]+)~', $src, $sm)) {
		$storage = array_merge($storage, $sm[1]);
	}
	if (preg_match('~(?<![\'"/])\bsetcookie\s*\(|document\.cookie\s*=~i', preg_replace('~^\s*//.*$~m', '', $src))) {
		$setcookie[] = substr($p, strlen(str_replace('\\', '/', $root)) + 1);
	}
}
$storage = array_values(array_unique($storage));
sort($storage);
check(array_keys($cookies) === ['PHPSESSID'] && !preg_match('/expires=|max-age=/i', $cookies['PHPSESSID'] ?? '') && str_contains($cookies['PHPSESSID'] ?? '', 'HttpOnly') && !$setcookie
	&& str_contains($t('privacy'), 'One cookie: the session cookie.') && str_contains($t('privacy'), 'it ends when you close your browser'),
	'one cookie for every visitor, the session cookie, ending with the browser (' . implode(', ', array_keys($cookies)) . ')' . ($setcookie ? '; other cookies set in: ' . implode(', ', $setcookie) : ''));
check($storage === ['cr-per', 'menus'] && str_contains($t('privacy'), 'which menu sections you opened and how many creatures a list shows'), 'browser storage: the menu sections and the creature list size only (' . implode(', ', $storage) . ')');
// every table that keeps an IP address, by what the page says it is for
$ipTables = [];
foreach (db()->query("SELECT table_name, column_name FROM information_schema.columns WHERE table_schema = DATABASE() AND (column_name = 'ip' OR column_name LIKE '%\\_ip' OR column_name = 'lastip' OR column_name = 'ip_key')") as $row) {
	// not the client suites' short-lived copies of a test character (deploy/ltc/feasibility: wheel-run.ps1 makes
	// wheel_suite_players & co., the Helper suite helper_suite_players, and they drop them when they end): they exist
	// only on this PC while such a suite runs
	if (!preg_match('/^[a-z]+_suite_/', (string)$row['table_name'])) {
		$ipTables[$row['table_name']] = true;
	}
}
$known = ['players' => 'logins', 'myaac_account_actions' => 'logins', 'account_sessions' => 'logins', 'lunaris_payments' => 'purchases', 'lunaris_payment_events' => 'purchases (the provider\'s call)',
	'lunaris_player_reports' => 'player reports', 'lunaris_gold_transfers' => 'big gold transfers', 'lunaris_bot_flags' => 'cheating', 'lunaris_shared_ips' => 'cheating', 'ip_bans' => 'attacks', 'myaac_visitors' => 'MyAAC\'s visitor counter (off)',
	'myaac_forum' => 'MyAAC\'s forum (off, D-W12)', 'lunaris_login_tokens' => 'logins (remembered devices, client launch chat 4273bf89)'];
// remembered devices (2026-10-04): what is kept, how long (the login server's own limits and its hourly pruning), and
// Log Out Everywhere on Account Management (website/plugins/lunaris-site/lib/GameLogins.php). Since Privacy v6 (owner
// D94, 2026-10-07): a device that ends keeps its row a day (24 hours and a minute, deleted at the hourly prune after)
$tokensGo = (string)@file_get_contents("$root/deploy/login-server-overrides/src/database/remember_tokens.go");
check(str_contains($tokensGo, 'RememberTokenLifetime = 30 * 24 * time.Hour') && str_contains($tokensGo, 'RememberTokenMaxAge   = 180 * 24 * time.Hour')
	&& str_contains($tokensGo, 'RememberTokenMark = 24*time.Hour + time.Minute')
	&& str_contains($tokensGo, 'DELETE FROM `lunaris_login_tokens` WHERE `expires` < ?", now.Add(-RememberTokenMark).Unix()')
	&& str_contains($t('privacy'), 'Remembered devices: when you tick "Remember Me on This Device" in the Lunaris Client, that device\'s last use and its IP address.')
	&& str_contains($t('privacy'), 'Remembered devices: until a day after they end (30 days after their last use, 180 days at most, or when you forget them), so a copied login can still be caught.'),
	'remembered devices: what is kept and how long, as the login server keeps them (30 days from the last use, 180 at most, a day after they end)');
check(is_file("$root/website/plugins/lunaris-site/pages/game-logins.php") && str_contains($t('privacy'), 'Log out every remembered device and game login at once: Account Management, Game Logins.'),
	'Your Choices: Log Out Everywhere on Account Management (Game Logins)');
$unknown = array_diff(array_keys($ipTables), array_keys($known));
check(!$unknown && str_contains($t('privacy'), 'IP addresses of logins, purchases, player reports and big gold transfers, to stop cheating, fraud and attacks.'),
	'every table that keeps an IP (' . count($ipTables) . ') is one the page covers' . ($unknown ? ': new, add it to Privacy: ' . implode(', ', $unknown) : ''));
check((int)db()->query('SELECT COUNT(*) FROM myaac_visitors')->fetchColumn() === 0 && (string)(db()->query("SELECT value FROM myaac_settings WHERE name = 'core' AND `key` = 'visitors_counter'")->fetchColumn() ?: 'false') !== 'true', "MyAAC's visitor counter keeps no IPs (off, empty)");
check((int)db()->query('SELECT COUNT(*) FROM myaac_forum')->fetchColumn() === 0 && (string)db()->query("SELECT value FROM myaac_settings WHERE name = 'core' AND `key` = 'forum'")->fetchColumn() === '', "MyAAC's forum keeps no IPs (off, no posts; turning it on means adding it to Privacy)");
$antiBot = source('data/libs/systems/anti_bot.lua');
$economy = source('data/libs/systems/economy.lua');
check($num($antiBot, 'keepDays') === 90 && str_contains($antiBot, 'DELETE FROM `lunaris_activity` WHERE `day` <') && str_contains($t('privacy'), 'How long each character hunts every day, to spot bots.') && str_contains($t('privacy'), 'Hunting time: 90 days.'),
	'hunting time: kept 90 days (anti_bot.lua keepDays)');
check($num($economy, 'keepTransferDays') === 180 && $num($economy, 'transferMin') === 1000000 && str_contains($t('privacy'), 'Gold transfers of 1,000,000 gold (1kk) or more: 180 days.'), 'gold transfers of 1,000,000 gold or more: kept 180 days (economy.lua)');
$discordConfig = (string)file_get_contents("$root/website/plugins/lunaris-discord/lib/Config.php");
$feeds = (string)file_get_contents("$root/website/plugins/lunaris-discord/lib/Feeds.php");
check(str_contains($discordConfig, 'public int $deathMinLevel = 150;') && str_contains($t('privacy'), 'news, deaths from level 150, Hall of Fame firsts and the players online'), 'Discord: news, deaths from level 150, firsts, players online (the bridge)');
check(preg_match("~'fields' => \[\s*\['name' => 'Gold in the world'.*?\['name' => 'Open alerts'~s", $feeds) === 1 && str_contains($t('privacy'), 'anti-bot flags to review (the character\'s name and the reason) and the world\'s weekly gold totals'),
	'Discord staff channel: anti-bot flags and the weekly gold totals (no names in the summary)');
// the parts the box can hide (lib/Privacy.php PARTS: D50's three, skills since D96), named on the page in that order
$privacyLib = (string)file_get_contents("$root/website/plugins/lunaris-site/lib/Privacy.php");
preg_match_all("~^\t\t'([a-z]+)' => \['[A-Z]~m", (string)strstr((string)strstr($privacyLib, 'public const PARTS = ['), '];', true), $parts);
check(str_contains((string)file_get_contents("$root/website/plugins/lunaris-site/hooks/account-privacy.php"), "'Character Page'") && ($parts[1] ?? []) === ['equipment', 'outfits', 'mounts', 'skills']
	&& str_contains($t('privacy'), 'Hide your equipment, outfits, mounts or skills from others on your character pages (the highscores still list skills): Account Management, Character Page.'),
	'hide equipment, outfits, mounts or skills (Privacy::PARTS: ' . implode(', ', $parts[1] ?? []) . '), the highscores still listing skills: Account Management, Character Page (D50, D96)');
// the Lunaris Client's problem reports (Privacy v5; client launch chat, owner 2026-10-04; deploy/PLAYER-REPORTS.md): sent only
// when the player chooses, no IP address kept (a code that changes every day), deleted after 90 days, as the client asks
// and the login server keeps them
$reportGo = (string)@file_get_contents("$root/deploy/login-server-overrides/src/api/client_report.go");
$reportsLua = (string)@file_get_contents("$root/deploy/ltc/client/modules/client_reports/reports.lua");
check(preg_match('/reportsKeepDays\s*=\s*90\b/', $reportGo) === 1 && str_contains($reportGo, 'senderSum := sha256.Sum256(append(append([]byte{}, d.salt...), []byte(day+"|"+address)...))')
	&& str_contains($reportsLua, "tr('Send Report')") && str_contains($reportsLua, "tr('Don\\'t Send')") && str_contains($reportsLua, '-- Options > Help > Report a Problem')
	&& str_contains($t('privacy'), "after the client closed unexpectedly it asks you once (Send Report or Don't Send), or you send one yourself with Options > Help > Report a Problem.")
	&& str_contains($t('privacy'), 'only a code made from it that changes every day') && str_contains($t('privacy'), 'deleted after 90 days.') && str_contains($t('privacy'), 'Problem reports: 90 days.'),
	'problem reports from the Lunaris Client: only when the player sends one, no IP address kept (a daily code), 90 days (client_report.go, the client)');

// --- Where Your Money Goes ----------------------------------------------------------------------------------------------
// D78 (owner, 2026-10-07): VIP bought adds loyalty points (loyalty.lua; the engine's own premium-day points stay 0) and
// VIP adds a little power (critical hit chance: vip.lua), in the VIP & Loyalty page's words; the Store sells no weapons or
// armor (p5_vip_loyalty_claims.php checks its catalog against items.xml)
$loyaltyLua = source('data/libs/systems/loyalty.lua');
check($lua('loyaltyPointsPerPremiumDayPurchased') === '0' && $lua('loyaltyPointsPerPremiumDaySpent') === '0' && $num($loyaltyLua, 'daysPerPoint') === 30
	&& str_contains($loyaltyLua, 'local vipPoints = math.floor(math.max(0, vipDaysBought) / Loyalty.daysPerPoint)')
	&& str_contains($t('where-your-money-goes'), 'Every loyalty title comes with time. VIP bought only gets you there faster: every 30 days of VIP add 1 loyalty point.')
	&& !preg_match('/never from buying|never sold/i', $t('where-your-money-goes')), 'loyalty: time, and 1 point for every 30 days of VIP bought (loyalty.lua; config.lua\'s premium-day points 0)');
$vipLua = source('data/libs/systems/vip.lua');
check($num($vipLua, 'expPercent') === 10 && (int)$num($vipLua, 'critChance') > 0 && $lua('freePremium') === 'true'
	&& str_contains($t('where-your-money-goes'), 'Everyone plays with premium for free. VIP is optional and paid: more experience, a little extra power and comfort, and its own outfit and mounts')
	&& !preg_match('/never gear or damage|no gear, damage or power/i', $t('where-your-money-goes')), 'premium for everyone, VIP more experience and a little power (vip.lua: +10%, critical hit chance)');
check(str_contains($t('where-your-money-goes'), 'No weapons or armor for money. Every piece you fight with comes from playing.')
	&& str_contains($t('terms'), 'No weapons or armor for money: they come from playing.') && !str_contains($t('terms'), 'can\'t buy power'), 'no weapons or armor for money, on Where Your Money Goes and the Terms (no "power you can\'t earn": VIP adds some)');

// --- every page ---------------------------------------------------------------------------------------------------------
$all = implode(' ', array_map(static fn($p) => $p['text'], $pages));
check(!preg_match('/the official client|NOWPayments|shown here before the launch|on this page/i', $all), 'no stale words (official client, NOWPayments, "shown here", "on this page")');
preg_match_all('~<a href="(/[^"]*)"~', implode('', array_map(static fn($p) => $p['html'], $pages)), $links);
$bad = [];
foreach (array_unique($links[1]) as $href) {
	[$code] = get(SITE . html_entity_decode($href));
	if ($code !== 200) {
		$bad[] = "$href $code";
	}
}
check(!$bad, 'every link opens (' . implode(', ', array_unique($links[1])) . ')' . ($bad ? ' - not: ' . implode(', ', $bad) : ''));

// --- deploy/DISCORD.md says the same -----------------------------------------------------------------------------------
$discord = (string)file_get_contents("$root/deploy/DISCORD.md");
check(str_contains($discord, '- Unspent Lunari: refund within 14 days.') && str_contains($discord, '- A bank, PayPal or Link took a payment back or refunded it? Its Lunari are taken back.')
	&& str_contains($discord, '- Lunari already spent? The account is locked until it is sorted out.') && str_contains($discord, '- Closed in our favour? The account opens and the Lunari come back.'),
	"DISCORD.md's \"Lunari and Payments\" matches the Refunds page");
check(str_contains($discord, '- Paid by card? Link (Stripe\'s checkout) may also refund it within 60 days.') === str_contains($t('refunds'), 'Stripe may refund one within 60 days'),
	"DISCORD.md names Link's 60-day refunds exactly when the Refunds page does");

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
