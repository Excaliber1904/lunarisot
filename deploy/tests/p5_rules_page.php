<?php
// The Server Rules page (setup/trust-pages.php, v2: owner 2026-10-03, "make sure all info is accurate and easy to
// follow"; v3: 2026-10-04, Tibia's name rules in "2. Names"). Every number and promise on the page is checked against the code that makes it true, so a later change to
// the game or the Helper shows up here: the Helper's away limits, arena pause and parts (the Lunaris Client's
// engine.lua), the team check and !report (anti_bot.lua), the forced rename (/namelock), bans per account (/ban),
// Optional PvP (config.lua). Also: the clients (D32: the Lunaris Client is our official client; D104, 2026-10-14: the
// only client we offer, CipSoft's still works but is not offered) on the page, the Downloads page and the Discord texts
// (deploy/DISCORD.md), the page's
// links, and the support e-mail line of every trust page. Reads only. Needs the website (http://127.0.0.1:8080).
//   tools\php\php.exe deploy\tests\p5_rules_page.php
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
/** A file of ours (deploy/server-overrides) or of the server checkout, as text. */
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
/** The page's text with tags removed and spaces folded, for reading sentences. */
function plain(string $html): string
{
	return trim((string)preg_replace('/\s+/', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES)));
}

[$status, $html] = get(SITE . '/rules');
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $html), "GET /rules: $status, no PHP messages");
$start = strpos($html, '<!-- lunarisot-trust v3 -->');
check($start !== false, 'the page is our Server Rules v3');
$body = $start !== false ? substr($html, $start, (int)strpos($html, '</ul>', (int)strrpos($html, '<h3>8.')) - $start) : '';
$text = plain($body);

// --- the layout the owner likes: numbered sections, a bold point at the start of most lines --------------------------------
preg_match_all('~<h3>(\d+)\. ([^<]+)</h3>~', $body, $h);
check(($h[2] ?? []) === ['Play the Game Yourself', 'Names', 'Behavior', 'Accounts and Trading', 'PvP', 'Team Checks', 'If You Break a Rule', 'Reports and Appeals'] && ($h[1] ?? []) === array_map('strval', range(1, 8)),
	'eight numbered sections, the four additions among them: ' . implode(', ', $h[2] ?? []));
preg_match_all('~<li>(.*?)</li>~s', $body, $li);
$bold = count(array_filter($li[1] ?? [], static fn($l) => str_starts_with($l, '<b>')));
check(count($li[1] ?? []) >= 20 && $bold >= 15, "short lines, most led by their point in bold ($bold of " . count($li[1] ?? []) . ')');

// --- the clients' names (owner, 2026-10-03) -------------------------------------------------------------------------------
// D104 (owner, 2026-10-14, playtest chat B: "Ours, theirs still works")
check(str_contains($body, 'the <b>Lunaris Client</b>, our official client, on the <a href=') && preg_match("/CipSoft(&#039;|')s regular 15\.11 game client also works, but we don(&#039;|')t offer it or support it\./", $body) === 1 && !str_contains($text, 'Standard Client'), 'the Lunaris Client is "our official client"; CipSoft\'s 15.11 client still works, not offered or supported (D104)');
check(substr_count(strtolower($text), 'official') === substr_count($text, 'Lunaris Client, our official client') && substr_count($text, 'Lunaris Client, our official client') === 1 && !preg_match('/the official client/i', $text), '"official" is said of the Lunaris Client only');
[, $downloads] = get(SITE . '/downloads');
// D104 (owner, 2026-10-14): one card, the Lunaris Client, "Our official client", no badge (it said "Recommended", D59)
check(str_contains($downloads, '<b>Lunaris Client</b></div>') && str_contains(strip_tags($downloads), 'Our official client') && !str_contains($downloads, 'class="badge')
	&& !str_contains($downloads, 'Standard Client') && !str_contains($downloads, 'Game Client'),
	'the Downloads page uses the same names (the Lunaris Client, our official client; no Standard Client)');
$discord = (string)file_get_contents("$root/deploy/DISCORD.md");
check(str_contains($discord, "2. Allowed: the Lunaris Client, our official client. CipSoft's 15.11 client also works; we don't offer or support it.") && str_contains($discord, "- CipSoft's regular 15.11 client also works; we don't offer or support it.") && !str_contains($discord, 'Allowed: the Standard Client') && !preg_match('/the official client\b(?! and the Lunaris)/i', str_replace('our official client', '', $discord)),
	'the Discord rules (deploy/DISCORD.md) use the same names');

// --- the Helper, against the Lunaris Client's own engine ------------------------------------------------------------------
$engine = (string)@file_get_contents("$root/deploy/ltc/client/modules/game_lunaris_helpers/engine.lua");
if (check($engine !== '', 'the Helper\'s engine is here (deploy/ltc/.../game_lunaris_helpers/engine.lua)')) {
	preg_match('/awayAttackMillis, awayAllMillis = (\d+) \* 60 \* 1000, (\d+) \* 60 \* 1000/', $engine, $away);
	check(isset($away[2]) && str_contains($text, "After {$away[1]} minutes without a key press, click or tap, its attacks (auto-target, attack spells and runes) stop by themselves.") && str_contains($text, "After {$away[2]} minutes the whole Helper stops, except exercise training."),
		'away limits as the engine has them: attacking stops after ' . ($away[1] ?? '?') . ' minutes, everything but exercise training after ' . ($away[2] ?? '?'));
	check((bool)preg_match('/if paused or inPvpZone then\s+return\s+end\s+if awake then\s+local potionUsed = healing/', $engine) && str_contains($text, 'In arenas it pauses completely, healing too'), 'in arenas (PvP zones) the engine returns before healing: "pauses completely, healing too"');
	check(str_contains($engine, 'It' . "\n" . '-- never walks') || str_contains($engine, 'It never walks') || str_contains($engine, 'never walks'), 'the engine never walks (its own rule)');
	check((bool)preg_match('/releaseTarget\(settings\.target\.on and attacking and present and not inPz and not paused and not inPvpZone and not teamCheckPending\(\)\)/', $engine) && str_contains($text, 'A team check also pauses the Helper\'s attacks until you press a key, click or tap.'),
		'a team check pauses its attacks until the player is back, as the engine does');
	$parts = ['heal' => 'healing(player', 'cure' => 'cures(player', 'potions' => 'manaPotions(player', 'food' => 'food(player', 'haste' => 'haste(player', 'magic shield' => 'shield(player',
		'ring' => 'ring(player', 'amulet' => 'amulet(player', 'gold' => 'gold(player', 'skin' => 'skinning(player', 'skills' => 'exercise(player', 'magic level' => 'manaTraining(player'];
	$missing = array_keys(array_filter($parts, static fn($call, $word) => !str_contains($engine, $call) || !str_contains($text, $word), ARRAY_FILTER_USE_BOTH));
	check(!$missing, 'every part the page names is in the engine (' . implode(', ', array_keys($parts)) . ')' . ($missing ? ': missing ' . implode(', ', $missing) : ''));
}

// --- the team check and !report, against anti_bot.lua ---------------------------------------------------------------------
$antiBot = source('data/libs/systems/anti_bot.lua');
preg_match('/botcheckSeconds = (\d+)/', $antiBot, $bc);
preg_match('/reportMinLevel = (\d+)/', $antiBot, $rl);
preg_match('/reportsPerDay = (\d+)/', $antiBot, $rd);
preg_match('/sharedIpMin = (\d+)/', $antiBot, $mc);
check(isset($bc[1]) && (int)$bc[1] % 60 === 0 && str_contains($text, 'say !here in the chat within ' . ((int)$bc[1] / 60) . ' minutes') && str_contains($antiBot, 'please say !here in the chat') && str_contains(source('data/scripts/talkactions/player/here.lua'), 'TalkAction("!here")'),
	'team check: !here within ' . ((int)($bc[1] ?? 0) / 60) . ' minutes, as the game asks');
check(str_contains($antiBot, 'did not answer and kept hunting') || str_contains($antiBot, 'Kept hunting without answering'), 'a character that keeps hunting without answering is flagged for review ("gets a closer look")');
check(isset($rl[1], $rd[1]) && str_contains($text, "You can report from level {$rl[1]}, up to {$rd[1]} players a day.") && str_contains($antiBot, 'the same character once') && str_contains(source('data/scripts/talkactions/player/report.lua'), 'TalkAction("!report")'),
	'!report: from level ' . ($rl[1] ?? '?') . ', ' . ($rd[1] ?? '?') . ' a day (each player once), as anti_bot.lua has it');
check(str_contains($antiBot, 'the reported character is never told') && str_contains($text, 'Only the team sees reports, and the player is never told.'), 'reports: only the team sees them, the player is never told');
check(isset($mc[1]) && (int)$mc[1] === 3 && str_contains($text, 'up to 2 characters online at the same time'), 'multi-client: up to 2 (the anti-bot flags an IP from ' . ($mc[1] ?? '?') . ' hunting at once)');

// --- names and bans, against the game's commands -------------------------------------------------------------------------
$namelock = source('data/scripts/creaturescripts/player/name_lock.lua');
$purchases = source('data/libs/gamestore/purchases.lua');
// (since 76afbeea, Astra 02 round 3, the charge is "-- comment" then "local paid, lost = player:makeCoinTransaction(...)";
// the regex took only the bare call until 2026-10-07)
check(str_contains($namelock, 'teleportTo(player:getTown():getTemplePosition())') && str_contains($namelock, 'setMoveLocked(true)') && (bool)preg_match('/if not namelockReason then\s+(?:--[^\n]*\n\s*)*(?:local [\w, ]+ = )?player:makeCoinTransaction/', $purchases)
	&& str_contains($text, 'stays in its temple until you pick a new name, and the name change is free'), 'a locked name: held in the temple until a new name is picked, free (no coins taken)');
// "2. Names" (v3, owner 2026-10-04: "true to tibia"): Tibia's name rules; the website refuses the clear cases itself
// (NameFilter.php: one word of each kind the page names), also for guild names, ranks and nicknames, as the page says
$filter = (string)@file_get_contents("$root/website/plugins/lunaris-site/lib/NameFilter.php");
$validator = (string)@file_get_contents("$root/website/system/src/Validator.php");
$guildCreate = (string)@file_get_contents("$root/website/system/pages/guilds/create.php");
check(str_contains($text, 'No names about drugs or alcohol abuse, body fluids, diseases or handicaps, organized crime, serial killers or dictators.')
	&& str_contains($text, 'No advertising in a name: brands, companies, other games or servers, websites, or selling for real money.')
	&& str_contains($text, 'No names of religions or religious figures, political views or well-known politicians.')
	&& str_contains($text, 'No names that look like staff, such as GM, CM, God, Admin or Support, and none that support breaking the rules (bots, hacks, selling accounts or gold).')
	&& str_contains($text, 'These rules count for guild names, ranks and nicknames too.'), 'names: Tibia\'s rules (insults, drugs, advertising, religion and politics, staff look-alikes, rule breaking), for guilds too');
check(str_contains($filter, "'cocaine'") && str_contains($filter, "'stalin'") && str_contains($filter, "'piss'") && str_contains($filter, "'bot'") && str_contains($filter, "'sellgold'") && str_contains($filter, "'gamemaster'")
	&& substr_count($validator, 'tibiaot_name_filter($name)') === 3 && str_contains($guildCreate, 'tibiaot_name_filter($guild_name)'),
	'the website refuses the clear cases itself (character, guild, rank and nickname names), staff lock the rest');
$ban = source('data/scripts/talkactions/gm/ban.lua');
check(str_contains($ban, 'INSERT INTO `account_bans`') && str_contains($text, 'A ban covers the whole account: every character on it.'), 'bans are per account (/ban writes account_bans)');
$config = (string)@file_get_contents("$root/server/config.lua");
check(preg_match('/^worldType\s*=\s*"no-pvp"/m', $config) === 1 && str_contains($text, 'is an Optional PvP world: players can\'t attack each other outside arenas.'), 'Optional PvP (config.lua worldType "no-pvp")');

// --- the page's links ---------------------------------------------------------------------------------------------------
preg_match_all('~<a href="(?!mailto:)([^"]+)">([^<]+)</a>~', $body, $links, PREG_SET_ORDER); // the support e-mail's links: p5_contact_info
$ok = count($links) === 3;
$seen = [];
foreach ($links as [, $href, $label]) {
	[$code, $page] = get(html_entity_decode($href));
	$seen[] = "$label $code";
	$ok = $ok && $code === 200 && str_contains($page, $label);
}
check($ok, 'its links open: ' . implode(', ', $seen));

// --- the support e-mail line (every trust page; D-W14, the whole site: p5_contact_info) ------------------------------------
$email = preg_match('/^ownerEmail\s*=\s*"([^"]*)"/m', $config, $em) && filter_var($em[1], FILTER_VALIDATE_EMAIL) ? $em[1] : '';
$bad = [];
foreach (['rules', 'terms', 'refunds', 'privacy'] as $page) {
	[, $p] = get(SITE . '/' . $page);
	if (str_contains($p, 'the support address on this page') || ($email === '' ? !str_contains($p, 'our support e-mail (coming before the launch)') : !str_contains($p, 'mailto:' . $email))) {
		$bad[] = $page;
	}
}
check(!$bad, $email === '' ? 'no e-mail in config.lua yet: every trust page says "our support e-mail (coming before the launch)"' . ($bad ? ' (not: ' . implode(', ', $bad) . ')' : '') : 'every trust page links the support e-mail');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
