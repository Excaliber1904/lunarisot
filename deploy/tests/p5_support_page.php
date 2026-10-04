<?php
// The Support page, the FAQ and Our Team (website chat 2, Part 2; owner D-W15, D-W16): every number and promise they
// show is checked against the code and config that make it true, so a later change to the game shows up here.
//   - /support: the promise (Admin > Settings > LunarisOT Support), "Staff never ask for your password", the six
//     topics with who / where / include and their page buttons, !report's numbers (anti_bot.lua), the ways to reach us,
//     the FAQ inside it (the same list as /faq) and How to Tell Real Staff; in the menu and the footer.
//   - the FAQ: our entries (setup/faq-entries.php) each in the database once, MyAAC's demo hidden, 15-25 shown, a search
//     box that only JavaScript shows, every link opens, and each fact against the code (prices, refund window, houses,
//     the team check, !report, multi-client, premium, spells, phones (PC only, D66), the launch moment, events, Orion).
//   - Our Team: the address /team, the menu name, the five roles as the game's groups have them, no online state for a
//     god, the look text and the Help channel's orange as the engine and help.lua do them.
// The e-mail and Discord on these pages: p5_contact_info.php. Reads only. Needs the website (http://127.0.0.1:8080).
//   tools\php\php.exe deploy\tests\p5_support_page.php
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
function main(string $html): string
{
	$start = strpos($html, '<main');
	$end = strpos($html, '</main>');
	return $start !== false && $end !== false ? substr($html, $start, $end - $start) : $html;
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
$config = (string)@file_get_contents("$root/server/config.lua");
$lua = static fn(string $key): ?string => preg_match('/^' . preg_quote($key, '/') . '\s*=\s*"?([^"\r\n]*?)"?\s*(--.*)?$/m', $config, $m) ? trim($m[1]) : null;
$antiBot = source('data/libs/systems/anti_bot.lua');
$num = static fn(string $src, string $key): ?int => preg_match('/\b' . preg_quote($key, '/') . '\s*=\s*(\d+)/', $src, $m) ? (int)$m[1] : null;

// --- /support ----------------------------------------------------------------------------------------------------------
[$status, $html] = get(SITE . '/support');
$page = main($html);
$text = plain($page);
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $html), "GET /support: $status, no PHP messages");
check(str_contains($html, '<h1 class="lx-box__title">Support</h1>'), 'the title band says Support, with its icon');
$hours = (int)(db()->query("SELECT `value` FROM myaac_settings WHERE `name` = 'lunaris_support' AND `key` = 'reply_hours'")->fetchColumn() ?: 24);
$days = (string)(db()->query("SELECT `value` FROM myaac_settings WHERE `name` = 'lunaris_support' AND `key` = 'support_days'")->fetchColumn() ?: 'every day');
// one sentence (wording review W-39): "We answer every e-mail and ticket within 24 hours, every day."
check($hours === 0 ? !str_contains($text, 'We answer every e-mail and ticket within') : str_contains($text, "We answer every e-mail and ticket within $hours hours, $days."), "the promise from Admin > Settings: within $hours hours, $days (D-W15)");
check($hours === 0 ? str_contains($text, "We answer $days.") : !str_contains($text, "We answer $days."), "when we answer: \"$days\", said once (D-W15)");
check(str_contains($page, '<b>Staff never ask for your password.</b>'), '"Staff never ask for your password." in bold at the top');
preg_match_all('~<section class="lx-card lx-help__topic">.*?</section>~s', $page, $tiles);
$titles = array_map(static fn($t) => preg_match('~<span>([^<]+)</span></h3>~', $t, $m) ? html_entity_decode($m[1], ENT_QUOTES) : '?', $tiles[0]);
check($titles === ['Account and Log In', 'Payments and Refunds', 'Report a Player', 'Bugs', 'Bans and Appeals', 'Game Help'], 'six topic tiles in order: ' . implode(', ', $titles));
$ok = count($tiles[0]) === 6;
$links = [];
foreach ($tiles[0] as $tile) {
	$ok = $ok && str_contains($tile, '<b>Who helps:</b>') && str_contains($tile, '<b>Include:</b>') && preg_match('~class="lx-sprite site-pic" src="[^"]*images/items/\d+\.png"~', $tile)
		&& preg_match_all('~<p class="lx-chips lx-help__pages">(.*?)</p>~s', $tile, $c) === 1 && substr_count($c[1][0], '<a ') >= 1;
	preg_match_all('~<a href="([^"]+)">([^<]+)</a>~', $c[1][0] ?? '', $l, PREG_SET_ORDER);
	foreach ($l as [, $href, $label]) {
		$links[html_entity_decode($href)] = $label;
	}
}
check($ok, 'each tile: an item icon, who helps, what to include, the pages with the details as buttons');
$bad = [];
foreach ($links as $href => $label) {
	[$code] = get(str_starts_with($href, 'http') ? $href : SITE . $href);
	if ($code !== 200) {
		$bad[] = "$label $code";
	}
}
check(!$bad && count($links) >= 9, 'every tile button opens (' . count($links) . ': ' . implode(', ', $links) . ')' . ($bad ? ' - not: ' . implode(', ', $bad) : ''));
$level = $num($antiBot, 'reportMinLevel');
$perDay = $num($antiBot, 'reportsPerDay');
$supportSrc = (string)file_get_contents("$root/website/plugins/lunaris-site/lib/Support.php");
check($level !== null && $perDay !== null && str_contains($supportSrc, "REPORT_LEVEL = $level;") && str_contains($supportSrc, "REPORTS_PER_DAY = $perDay;")
	&& str_contains($text, "from level $level, up to $perDay players a day") && str_contains($text, '!report Name, reason'),
	"Report a Player: !report from level $level, up to $perDay a day, as anti_bot.lua has it");
check(str_contains($text, 'Only the team sees reports, and the player is never told.') && str_contains($antiBot, 'the reported character is never told'), 'reports: only the team sees them, the player is never told (anti_bot.lua)');
check(str_contains($page, 'it starts with <code>LN-</code>') && str_contains((string)file_get_contents("$root/website/plugins/lunaris-payments/lib/Payments.php"), "\$ref = 'LN-'"), 'order numbers start with LN- (the payments plugin makes them so)');
$refunds = (string)db()->query("SELECT body FROM myaac_pages WHERE name = 'refunds'")->fetchColumn();
check(str_contains($text, 'Lunari you have not spent, within 14 days.') && str_contains($refunds, 'refunded within 14 days'), 'refunds: unspent Lunari within 14 days, as the Refunds page (D18)');
check(str_contains($text, 'In the Game') && str_contains($text, 'E-mail') && str_contains($text, 'Help channel (our team writes in orange there)'), 'How to Reach Us: in the game (the Help channel), e-mail (Discord only with the invite: p5_contact_info)');
$help = source('data/chatchannels/scripts/help.lua');
check(str_contains($help, 'if playerGroupType >= GROUP_TYPE_TUTOR or player:hasFlag(PlayerFlag_TalkOrangeHelpChannel) then') && str_contains($help, 'type = TALKTYPE_CHANNEL_O') && str_contains(source('data/chatchannels/chatchannels.xml'), 'name="Help"'),
	'the Help channel exists and staff (Tutor and up) write in orange there (help.lua)');
check(str_contains($text, 'Only the characters on Our Team are staff.') && str_contains($page, 'href="' . 'http://localhost:8080/team"') || str_contains($page, 'href="/team"') || str_contains($page, '/team">Our Team</a>'), 'How to Tell Real Staff links Our Team');
// in the menu (Account, after the Server Rules) and the footer
check(preg_match('~<a href="[^"]*/support" class="lx-cat__item[^"]*" id="submenu_support"[^>]*>Support</a>~', $html) === 1, 'the menu has Support (Account)');
$menu = db()->query("SELECT name, category, ordering, enabled FROM myaac_menu WHERE template = 'tibiacom' AND link IN ('rules', 'support', 'faq') ORDER BY ordering")->fetchAll();
$byLink = [];
foreach (db()->query("SELECT link, category, ordering, enabled FROM myaac_menu WHERE template = 'tibiacom' AND link IN ('rules', 'support', 'faq')") as $row) {
	$byLink[$row['link']] = $row;
}
check(isset($byLink['support'], $byLink['rules']) && (int)$byLink['support']['category'] === 2 && (int)$byLink['support']['ordering'] === (int)$byLink['rules']['ordering'] + 1 && (int)$byLink['support']['enabled'] === 1
	&& (!isset($byLink['faq']) || (int)$byLink['faq']['enabled'] === 0), 'Support right after the Server Rules; the FAQ stays out of the menu (it lives inside Support, D-W16)');
check(preg_match('~<nav class="lx-footer__links".*?<a href="[^"]*/support">Support</a>.*?</nav>~s', $html) === 1, 'the footer links Support next to Rules, Terms, Refunds and Privacy');

// --- the FAQ ----------------------------------------------------------------------------------------------------------
$entries = require "$root/setup/faq-entries.php";
$seeded = db()->query("SELECT seed_key, row_id FROM myaac_lunaris_seed WHERE kind = 'faq'")->fetchAll(PDO::FETCH_KEY_PAIR);
check(!array_diff(array_keys($entries), array_keys($seeded)), 'every entry of setup/faq-entries.php was added once (' . count($seeded) . ' remembered by key)');
check((int)db()->query("SELECT hide FROM myaac_faq WHERE question = 'What is this?'")->fetchColumn() === 1 || (int)db()->query("SELECT COUNT(*) FROM myaac_faq WHERE question = 'What is this?'")->fetchColumn() === 0, "MyAAC's demo entry is hidden");
preg_match_all('~<summary class="lx-faq__q">(.*?)</summary>~s', $page, $q);
[$fs, $faqHtml] = get(SITE . '/faq');
preg_match_all('~<summary class="lx-faq__q">(.*?)</summary>~s', main($faqHtml), $q2);
$questions = array_map(static fn($x) => plain($x), $q[1]);
check(count($questions) >= 15 && count($questions) <= 25, count($questions) . ' questions on the Support page (15-25)');
check($fs === 200 && $questions === array_map(static fn($x) => plain($x), $q2[1]), '/faq shows the same list (' . count($q2[1]) . ')');
check(str_contains($page, 'data-lx-faq-search hidden') && str_contains($page, "box.hidden = false;"), 'a search box that only JavaScript shows (without it every question is listed)');
check(!str_contains($text, 'What is this?') && !str_contains(plain(main($faqHtml)), 'This is website for OTS'), "no demo entry shown");
preg_match_all('~<div class="lx-faq__a">(.*?)</div>~s', $page, $answers);
$allAnswers = implode("\n", $answers[1]);
preg_match_all('~<a href="([^"]+)"(?: [^>]*)?>~', $allAnswers, $al);
$bad = [];
foreach (array_unique($al[1]) as $href) {
	$href = html_entity_decode($href);
	if (str_starts_with($href, 'mailto:') || str_contains($href, 'discord')) {
		continue;
	}
	[$code] = get(str_starts_with($href, 'http') ? $href : SITE . $href);
	if ($code !== 200) {
		$bad[] = "$href $code";
	}
}
check(!$bad, 'every link in the answers opens (' . count(array_unique($al[1])) . ')' . ($bad ? ': ' . implode(', ', $bad) : ''));
check(!preg_match('/&lt;|\{contact\}|\{discord\}|\{launch\}|\[discord\]|\[nodiscord\]/', $allAnswers), 'no mark is left as text in the answers');
$a = static function (string $question) use ($questions, $answers): string {
	$i = array_search($question, $questions, true);
	return $i === false ? '' : plain($answers[1][$i] ?? '');
};
// facts against the code
$offers = (string)file_get_contents("$root/website/plugins/lunaris-payments/lib/offers.php");
check(preg_match("/30 => 300,\s*90 => (\d+),\s*180 => (\d+),\s*360 => (\d+),/", $offers, $v) && str_contains($a('What does VIP cost?'), '30 days of VIP cost 300 Lunari (about $12)') && 300 * 999 / 250 / 100 > 11.5 && 300 * 999 / 250 / 100 < 12.5
	&& $v[1] / 3 < 300 && $v[2] / 6 < 300 && $v[3] / 12 < 300, 'VIP: 30 days = 300 Lunari, about $12; 90/180/360 cost less a month (offers.php)');
check(str_contains($offers, "'p250' => ['coins' => 250, 'bonus' => 0, 'cents' => 999]") && str_contains($a('What are Lunari?'), '250 Lunari cost $9.99') && preg_match("/'p750' => \['coins' => 750, 'bonus' => [1-9]/", $offers), 'Lunari: 250 for $9.99, bigger packs add bonus Lunari (offers.php)');
check(str_contains($a('What are the Founder Packs?'), 'Crescent, Half Moon and Full Moon') && str_contains($offers, "'name' => 'Crescent'") && str_contains($offers, "'name' => 'Half Moon'") && str_contains($offers, "'name' => 'Full Moon'")
	&& str_contains($offers, "'until' => '2026-12-12 00:00'"), 'Founder Packs: the three names, sold until the launch (offers.php)');
check(str_contains($a('Can I get a refund?'), 'Lunari you have not spent: within 14 days') && str_contains($a('Can I get a refund?'), 'LN-'), 'refunds: 14 days, LN- order numbers');
$upkeep = source('data/scripts/globalevents/tibiaot_house_upkeep.lua') ?: implode('', array_map('file_get_contents', glob("$root/server/data/scripts/*/tibiaot_house_upkeep.lua") ?: []));
$vipLua = source('data/libs/systems/vip.lua');
check($num($upkeep, 'RENT_PERIOD_DAYS') === 7 && $lua('houseLoseAfterInactivity') === '7' && $num($vipLua, 'houseDays') === 10 && $lua('toggleCyclopediaHouseAuction') === 'true'
	&& str_contains($a('How do houses work?'), 'every 7 days') && str_contains($a('How do houses work?'), 'after 7 days without logging in (10 with VIP)'),
	'houses: Cyclopedia auctions, rent every 7 days, lost after 7 days offline, 10 with VIP (upkeep script, config.lua, vip.lua)');
$botcheck = $num($antiBot, 'botcheckSeconds');
check($botcheck !== null && str_contains($a('What is a team check?'), 'say !here in the chat within ' . ($botcheck / 60) . ' minutes'), 'team check: !here within ' . (int)($botcheck / 60) . ' minutes (anti_bot.lua)');
check(str_contains($a('How do I report a player?'), "from level $level, up to $perDay players a day"), "!report in the FAQ: level $level, $perDay a day");
check(str_contains($a('How many characters can I play at once?'), 'Up to 2 characters online at the same time') && $num($antiBot, 'sharedIpMin') === 3, 'multi-client: 2 at once (the IP watch starts at 3, D23)');
check($lua('freePremium') === 'true' && str_contains($a('Is premium free?'), 'Every account plays with premium for free.'), 'premium for everyone (config.lua freePremium)');
check($lua('toggleLearnSpells') === 'false' && str_contains($a('Do I have to buy my spells?'), 'automatically when you reach their level'), 'spells come with the level (config.lua toggleLearnSpells = false, D29)');
check($lua('worldType') === 'no-pvp' && str_contains($a('What is Optional PvP?'), "can't attack each other outside arenas"), 'Optional PvP (config.lua worldType)');
[, $downloads] = get(SITE . '/downloads');
// D66 (owner, 2026-10-04): no phone app anywhere on the website for the launch (it comes later): Downloads lists the two
// PC clients only, and the FAQ says the game is played on a Windows PC
$downloadsLib = (string)file_get_contents("$root/website/plugins/lunaris-client/lib/Downloads.php");
check(!preg_match('/android|\.apk/i', plain($downloads) . $a('Can I play on my phone?')) && !preg_match("~'pattern' => '[^']*\.apk'~", $downloadsLib)
	&& str_contains($a('Can I play on my phone?'), 'Not for now. LunarisOT is played on a Windows PC: Downloads.'),
	'phones: the FAQ says the game is played on a Windows PC, and Downloads offers no phone app (D66)');
// D59 (owner, 2026-10-03): the Lunaris Client is "Recommended" on Downloads, the Standard Client the "Classic
// Experience"; the FAQ says the same
check(preg_match('~<b>Lunaris Client</b>\s*<span class="badge[^"]*">Recommended</span>~', $downloads) === 1 && preg_match('~<b>Standard Client</b>\s*<span class="badge[^"]*">Classic Experience</span>~', $downloads) === 1
	&& str_contains($a('Which client should I download?'), 'Lunaris Client: our official client, with the Helper and the Wheel of Destiny built in. Recommended if you are not sure.')
	&& str_contains($a('Which client should I download?'), 'Standard Client: the regular 15.11 game client, the classic experience.') && !str_contains($downloads, 'Standard Client</b><span class="badge best">'),
	'clients: the Lunaris Client, our official client, recommended (on Downloads and in the FAQ); the Standard Client the classic experience (D59, D32)');
// the Lunaris Client's problem reports (client launch chat, owner 2026-10-04; deploy/PLAYER-REPORTS.md): the menu path the
// client has and a report number the login server could give (LR- and six of its letters)
$reportsLua = (string)@file_get_contents("$root/deploy/ltc/client/modules/client_reports/reports.lua");
$reportGo = (string)@file_get_contents("$root/deploy/login-server-overrides/src/api/client_report.go");
$problem = $a('The client closed or something went wrong. What do I do?');
check(str_contains($reportsLua, '-- Options > Help > Report a Problem') && preg_match('/reportIDLetters\s*=\s*"([^"]+)"/', $reportGo, $letters) === 1
	&& str_contains($reportGo, 'out := make([]byte, 6)') && str_contains($reportGo, 'return "LR-" + string(out)') && strspn('7K2Q9X', $letters[1]) === 6
	&& str_contains($problem, 'use Options > Help > Report a Problem.') && str_contains($problem, 'like LR-7K2Q9X'),
	'problem reports: Options > Help > Report a Problem, numbers like LR-7K2Q9X (the client and the login server)');
$ini = (string)file_get_contents("$root/website/templates/tibiacom/config.ini");
$launchUtc = preg_match('/^launch_utc\s*=\s*"([^"]+)"/m', $ini, $lm) ? $lm[1] : '';
$launchAt = (new DateTimeImmutable($launchUtc))->setTimezone(new DateTimeZone('America/New_York'));
$launchText = $launchAt->format('l, j F Y, H:i') . ' US Eastern (' . (new DateTimeImmutable($launchUtc))->format('H:i') . ' UTC)';
$landing = (string)file_get_contents("$root/website/plugins/lunaris-site/lib/Landing.php");
check($launchUtc !== '' && (time() >= strtotime($launchUtc) ? $a('When does LunarisOT open?') === '' : str_contains($a('When does LunarisOT open?'), $launchText))
	&& $launchText === 'Saturday, 12 December 2026, 00:00 US Eastern (05:00 UTC)' && str_contains($page, 'class="lx-localtime" data-utc="2026-12-12T05:00:00+00:00"'),
	"the launch: $launchText, with the reader's own time (config.ini launch_utc; shown until the launch)");
$calendar = (string)file_get_contents("$root/deploy/EVENT-CALENDAR.md");
check(str_contains($a('When are the events?'), 'event every weekend') && str_contains($a('When are the events?'), '12th to the 15th') && str_contains($calendar, 'the **Full Moon** from the server save of the 12th to the server save of the 15th of every month')
	&& str_contains($calendar, '| Weekend of the month | Event |'), 'events: one every weekend, the Full Moon 12th-15th (deploy/EVENT-CALENDAR.md, D20)');
$orion = glob("$root/server/data-otservbr-global/npc/orion*.lua") ?: glob("$root/server/data*/npc/*orion*.lua") ?: [];
check($orion && str_contains((string)file_get_contents($orion[0]), 'Orion the Moonhunter') && str_contains($a('What are Moon Hunts?'), "Orion the Moonhunter in the Adventurers' Guild"), 'Moon Hunts: Orion the Moonhunter (his NPC file)');
check(str_contains($a('Will my character ever be wiped?'), 'No, never after the launch.') && str_contains((string)db()->query("SELECT body FROM myaac_pages WHERE name = 'terms'")->fetchColumn(), 'We never wipe characters after the launch.'), 'no wipes after the launch, as the Terms say');

// --- Our Team ---------------------------------------------------------------------------------------------------------
[$ts, $team] = get(SITE . '/team');
$teamText = plain(main($team));
check($ts === 200 && str_contains($team, '<h1 class="lx-box__title">Our Team</h1>') && !str_contains(main($team), 'Support List'), 'GET /team: "Our Team" (the address stays /team)');
check((string)db()->query("SELECT name FROM myaac_menu WHERE template = 'tibiacom' AND link = 'team'")->fetchColumn() === 'Our Team', 'the menu says Our Team');
preg_match_all('~<li class="lx-roles__role">.*?<b>([^<]+)</b>~s', $team, $roles);
check($roles[1] === ['God', 'Community Manager', 'Gamemaster', 'Senior Tutor', 'Tutor'], 'Who Does What: the five staff roles (' . implode(', ', $roles[1]) . ')');
$groups = source('data/XML/groups.xml');
$groupOf = static function (int $id) use ($groups): string {
	return preg_match('~<group id="' . $id . '" name="([^"]+)" access="(\d)".*?(?=<group id=|</groups>)~s', $groups, $m) ? $m[0] : '';
};
check(str_contains($groupOf(2), 'name="tutor" access="0"') && str_contains($groupOf(3), 'name="senior tutor" access="0"') && str_contains($groupOf(4), 'name="gamemaster" access="1"')
	&& str_contains($groupOf(5), 'name="community manager" access="1"') && str_contains($groupOf(6), 'name="god" access="1"'), 'the game\'s groups 2-6 are those roles (groups.xml)');
check(str_contains($groupOf(4), '<flag cannotusecombat="1" />') && str_contains($groupOf(4), '<flag cannotpickupitem="1" />') && str_contains($teamText, "Can't fight or pick up items."), "a Gamemaster can't fight or pick up items (groups.xml flags)");
check(str_contains($groupOf(3), '<flag cantalkredchannel="1" />') && str_contains($teamText, 'Can also write in red'), 'a Senior Tutor can write in red (groups.xml)');
check(str_contains($help, 'string.sub(message, 1, 6) == "!mute "') && str_contains($teamText, 'Can mute a player who misuses it.'), 'Tutors can mute in the Help channel (help.lua !mute)');
$player = (string)@file_get_contents("$root/server/src/creatures/players/player.cpp");
check(str_contains($player, "if (!group->access) {\n\t\t\ts << \" (Level \" << level << ')';") && str_contains($player, "s << \" \" << getSubjectVerb() << \" \" << group->name << '.';")
	&& str_contains($teamText, 'shows their role instead of a level, for example: You see Name. He is gamemaster.'), 'the look text: staff with access show the role, no level (Player::getDescription)');
$teamPhp = (string)file_get_contents("$root/website/system/pages/team.php");
check(str_contains($teamPhp, "setting('core.team_status') && \$id < 6 ? \$member->isOnline() : null") && (string)db()->query("SELECT value FROM myaac_settings WHERE name = 'core' AND `key` = 'team_status'")->fetchColumn() === 'true',
	'online state on for Tutors to Community Managers, never a god (D-W16)');
preg_match('~<h3 class="lx-team__group">God</h3>\s*<ul class="lx-team">(.*?)</ul>~s', $team, $god);
check(isset($god[1]) && !str_contains($god[1], 'Online') && !str_contains($god[1], 'Offline'), 'the God card shows no online state');
check(str_contains($teamText, 'Check the name on this page.') && str_contains($teamText, 'Staff never ask for your password'), 'How to Tell Real Staff');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
