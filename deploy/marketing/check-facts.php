<?php
/**
 * deploy/marketing/check-facts.php - checks deploy/marketing/FACTS.md against its sources, and every marketing text
 * against the facts (launch kit chat, 2026-10-03).
 *
 *   tools\php\php.exe deploy\marketing\check-facts.php                 the facts and the texts
 *   tools\php\php.exe deploy\marketing\check-facts.php --site=http://localhost:8080
 *                                                                      also the facts that live on website pages
 *   tools\php\php.exe deploy\marketing\check-facts.php --fix-lines     rewrite moved source lines in FACTS.md
 *
 * Exit code 0 = every fact matches its source and no text breaks a rule; 1 = something to fix (listed as FAIL).
 * A source line that moved (the value is still right) is a WARN: run --fix-lines.
 *
 * Read only (except --fix-lines, which edits FACTS.md). Never prints secrets: from server/config.lua (git-ignored, it
 * holds the database password) it reads only the livestream lines; discord.local.php only its launch_at line.
 */
declare(strict_types=1);

$root = str_replace('\\', '/', dirname(__DIR__, 2));
$here = $root . '/deploy/marketing';
$opts = getopt('', ['site::', 'fix-lines', 'quiet']);
$site = isset($opts['site']) ? rtrim((string)($opts['site'] ?: 'http://localhost:8080'), '/') : null;
$quiet = isset($opts['quiet']);

// ---------------------------------------------------------------------------------------------------------------
// Reading sources

/** @var array<string, string[]> */
$fileCache = [];

/** The file's lines (index 1 = line 1); null when the file does not exist. */
function lines(string $rel): ?array
{
	global $root, $fileCache;
	if (!array_key_exists($rel, $fileCache)) {
		$path = $root . '/' . $rel;
		$fileCache[$rel] = is_file($path) ? array_merge([''], preg_split('/\r\n|\n|\r/', (string)file_get_contents($path))) : null;
	}
	return $fileCache[$rel];
}

/** The first line at or after $from matching $re: [groups, line number]. */
function find(string $rel, string $re, int $from = 1): array
{
	$l = lines($rel);
	if ($l === null) {
		throw new RuntimeException("$rel is missing");
	}
	for ($i = max(1, $from); $i < count($l); $i++) {
		if (preg_match($re, $l[$i], $m)) {
			return [$m, $i];
		}
	}
	throw new RuntimeException("$rel: no line matches $re");
}

/** A deploy/config-settings.lua value (quotes removed): [value, line]. */
function cfg(string $key): array
{
	[$m, $n] = find('deploy/config-settings.lua', '/^\s*' . preg_quote($key, '/') . '\s*=\s*(.+?)\s*$/');
	return [trim($m[1], '"'), $n];
}

/** The fact's result. */
function fact(string $value, string $file, int $line): array
{
	return ['value' => $value, 'file' => $file, 'line' => $line];
}

function num(float|int|string $n): string
{
	return number_format((float)$n, ((float)$n == floor((float)$n)) ? 0 : 1);
}

function mult(string $m): string
{
	return 'x' . (str_contains($m, '.') ? rtrim(rtrim($m, '0'), '.') : $m);
}

function usd(int $cents): string
{
	return '$' . number_format($cents / 100, 2);
}

/** The launch-relevant events of events.json with the line of their "name". */
function events(): array
{
	static $list = null;
	if ($list !== null) {
		return $list;
	}
	$rel = 'server/data/json/eventscheduler/events.json';
	global $root;
	$json = json_decode((string)file_get_contents("$root/$rel"), true);
	$all = $json['events'] ?? $json;
	$l = lines($rel);
	$seen = [];
	$list = [];
	foreach ($all as $e) {
		$name = (string)$e['name'];
		$k = $seen[$name] = ($seen[$name] ?? 0) + 1;
		$count = 0;
		$line = 0;
		for ($i = 1; $i < count($l); $i++) {
			if (str_contains($l[$i], '"name": ' . json_encode($name, JSON_UNESCAPED_UNICODE)) && ++$count === $k) {
				$line = $i;
				break;
			}
		}
		$list[] = $e + ['line' => $line];
	}
	return $list;
}

function eventFact(string $name, string $start): array
{
	foreach (events() as $e) {
		if ($e['name'] === $name && $e['startdate'] === $start) {
			$tz = new DateTimeZone('America/New_York');
			$s = DateTimeImmutable::createFromFormat('m/d/Y H:i', $e['startdate'] . ' ' . $e['starthour'], $tz);
			$t = DateTimeImmutable::createFromFormat('m/d/Y H:i', $e['enddate'] . ' ' . $e['endhour'], $tz);
			return fact("$name: " . $s->format('D j M H:i') . ' to ' . $t->format('D j M H:i'),
				'server/data/json/eventscheduler/events.json', $e['line']);
		}
	}
	throw new RuntimeException("events.json: no \"$name\" starting $start");
}

/** A website page as plain text (only with --site). */
function page(string $path): string
{
	global $site;
	static $cache = [];
	if (!isset($cache[$path])) {
		$ctx = stream_context_create(['http' => ['timeout' => 15, 'ignore_errors' => true]]);
		$html = @file_get_contents($site . $path, false, $ctx);
		if ($html === false || $html === '') {
			throw new RuntimeException("$site$path did not answer");
		}
		$text = html_entity_decode(strip_tags(preg_replace('#<(script|style)\b.*?</\1>#si', '', $html)), ENT_QUOTES | ENT_HTML5, 'UTF-8');
		$cache[$path] = preg_replace('/\s+/', ' ', $text);
	}
	return $cache[$path];
}

// ---------------------------------------------------------------------------------------------------------------
// The facts: id => function returning ['value', 'file', 'line'] (or ['page' => path, 'value'])

$facts = [];

$facts['name.server'] = fn() => fact(cfg('serverName')[0], 'deploy/config-settings.lua', cfg('serverName')[1]);
$facts['name.tagline'] = function () {
	[$m, $n] = find('deploy/WEBSITE-PLAN.md', '/^\| D-W2 \|.*tagline "([^"]+)"/');
	return fact($m[1], 'deploy/WEBSITE-PLAN.md', $n);
};
$facts['name.coin'] = function () {
	[$m, $n] = find('deploy/LAUNCH-PLAN.md', '/^\| D1 \|.*store coin \*\*(\w+)\*\*/');
	return fact($m[1], 'deploy/LAUNCH-PLAN.md', $n);
};
$facts['world.type'] = function () {
	[$v, $n] = cfg('worldType');
	$names = ['no-pvp' => 'Optional PvP', 'pvp' => 'Open PvP', 'pvp-enforced' => 'Hardcore PvP'];
	return fact($names[$v] ?? $v, 'deploy/config-settings.lua', $n);
};
$facts['world.client'] = function () {
	[$m, $n] = find('deploy/SERVER-INFO.md', '/^\| Map and Client \|.*client (\d+\.\d+)/');
	return fact($m[1], 'deploy/SERVER-INFO.md', $n);
};
$facts['world.location'] = function () {
	[$v, $n] = cfg('location');
	return fact($v, 'deploy/config-settings.lua', $n);
};
$facts['world.save'] = function () {
	[$v, $n] = cfg('globalServerSaveTime');
	return fact(substr($v, 0, 5) . ' US Eastern', 'deploy/config-settings.lua', $n);
};

// clients (the Downloads page's cards; D59, 2026-10-03: the Lunaris Client is "Recommended", its first bullet "Our
// official client"; the Standard Client's badge is "Classic Experience")
$dl = 'website/plugins/lunaris-client/pages/downloads.php';
$facts['client.official'] = function () use ($dl) {
	[, $n] = find($dl, "/\\['Our official client'/");
	for ($i = $n; $i > 0; $i--) {
		if (preg_match("/\\\$client\('\w+', \d+, '([^']+)'/", lines($dl)[$i], $m)) {
			return fact($m[1], $dl, $n);
		}
	}
	throw new RuntimeException("$dl: no client card above line $n");
};
$facts['client.standard'] = function () use ($dl) {
	[$m, $n] = find($dl, "/\\\$client\('official', \d+, '([^']+)'/");
	return fact($m[1], $dl, $n);
};
$facts['client.classic'] = function () use ($dl) {
	[$m, $n] = find($dl, "/\\\$client\('official', \d+, '[^']+', '([^']+)'/");
	return fact($m[1], $dl, $n);
};
$facts['client.recommended'] = function () use ($dl) {
	[$m, $n] = find($dl, "/\\\$client\('\w+', \d+, '([^']+)', 'Recommended'/");
	return fact($m[1], $dl, $n);
};
$facts['client.wheel'] = function () use ($dl) {
	[$m, $n] = find($dl, "/'(Wheel of Destiny[^']*)'/");
	return fact($m[1], $dl, $n);
};
// no phone app on the website for the launch (owner, 2026-10-04, D66: "remove the android references from the website
// for now ... They will come later"): the Downloads page offers the PC clients only
$facts['client.pc-only'] = function () {
	$lib = 'website/plugins/lunaris-client/lib/Downloads.php';
	[$m, $n] = find($lib, '/(PC clients only)/');
	return fact($m[1], $lib, $n);
};

// the launch moment, in every place that holds it
$facts['launch.unix'] = function () {
	[$m, $n] = find('deploy/discord.example.php', "/'launch_at' => (\d+)/");
	return fact($m[1], 'deploy/discord.example.php', $n);
};
$facts['launch.landing'] = function () {
	[$m, $n] = find('website/plugins/lunaris-site/lib/Landing.php', "/LAUNCH = '([^']+)'/");
	return fact($m[1], 'website/plugins/lunaris-site/lib/Landing.php', $n);
};
$facts['launch.statusbar'] = function () {
	[$m, $n] = find('website/templates/tibiacom/config.ini', '/^launch_utc = "([^"]+)"/');
	return fact($m[1], 'website/templates/tibiacom/config.ini', $n);
};
$facts['launch.founder'] = function () {
	[$m, $n] = find('website/plugins/lunaris-payments/lib/offers.php', "/'until' => '([^']+)'/");
	return fact($m[1], 'website/plugins/lunaris-payments/lib/offers.php', $n);
};
$facts['launch.hof'] = function () {
	$re = '/^\s*launch = os\.time\(\{ year = (\d+), month = (\d+), day = (\d+), hour = (\d+), min = (\d+)/';
	[$m, $n] = find('server/data/libs/systems/hall_of_fame.lua', $re);
	return fact(sprintf('%04d-%02d-%02d %02d:%02d', $m[1], $m[2], $m[3], $m[4], $m[5]), 'server/data/libs/systems/hall_of_fame.lua', $n);
};
$facts['launch.calendar'] = function () {
	foreach (events() as $e) {
		if ($e['name'] === 'LunarisOT Launch') {
			$d = DateTimeImmutable::createFromFormat('m/d/Y H:i', $e['startdate'] . ' ' . $e['starthour']);
			return fact($d->format('Y-m-d H:i'), 'server/data/json/eventscheduler/events.json', $e['line']);
		}
	}
	throw new RuntimeException('events.json has no "LunarisOT Launch" entry');
};
$facts['launch.discord'] = function () {
	[$m, $n] = find('deploy/DISCORD.md', '/<t:(\d+):F> \(/');
	return fact($m[1], 'deploy/DISCORD.md', $n);
};

// the launch moment in our players' time zones
$zones = ['time.utc' => 'UTC', 'time.us-eastern' => 'America/New_York', 'time.us-pacific' => 'America/Los_Angeles',
	'time.brazil' => 'America/Sao_Paulo', 'time.mexico' => 'America/Mexico_City', 'time.poland' => 'Europe/Warsaw',
	'time.uk' => 'Europe/London', 'time.portugal' => 'Europe/Lisbon', 'time.germany' => 'Europe/Berlin'];
foreach ($zones as $id => $zone) {
	$facts[$id] = function () use ($facts, $zone) {
		$t = (new DateTimeImmutable('@' . $facts['launch.unix']()['value']))->setTimezone(new DateTimeZone($zone));
		return ['value' => $t->format('D j M Y, H:i'), 'file' => "computed: $zone", 'line' => 0];
	};
}

// rates
$stages = ['experienceStages' => 'exp', 'skillsStages' => 'skill', 'magicLevelStages' => 'magic'];
$section = null;
foreach (lines('server/data/stages.lua') ?? [] as $n => $line) {
	if (preg_match('/^(\w+) = \{/', $line, $m)) {
		$section = $stages[$m[1]] ?? null;
	} elseif ($section && preg_match('/minlevel = (\d+)(?:, maxlevel = (\d+))?, multiplier = ([\d.]+)/', $line, $m)) {
		$id = "$section.$m[1]" . (($m[2] ?? '') !== '' ? "-$m[2]" : '+');
		$v = mult($m[3]);
		$facts[$id] = fn() => fact($v, 'server/data/stages.lua', $n);
	}
}
$facts['exp.lowlevel'] = function () {
	[$v, $n] = cfg('lowLevelBonusExp');
	return fact("+$v% up to level 50", 'deploy/config-settings.lua', $n);
};
$facts['rate.loot'] = fn() => fact(mult(cfg('rateLoot')[0]), 'deploy/config-settings.lua', cfg('rateLoot')[1]);
$facts['rate.spawn'] = fn() => fact(mult(cfg('rateSpawn')[0]), 'deploy/config-settings.lua', cfg('rateSpawn')[1]);
$facts['premium'] = fn() => fact(cfg('freePremium')[0] === 'true' ? 'free for everyone' : 'paid', 'deploy/config-settings.lua', cfg('freePremium')[1]);
$facts['bless.free'] = function () {
	[$v, $n] = cfg('adventurersBlessingLevel');
	return fact('all blessings free up to level ' . ((int)$v - 1), 'deploy/config-settings.lua', $n);
};
$facts['party'] = function () {
	[$m, $n] = find('deploy/SERVER-INFO.md', '/^\| Party Bonus \| (.+?) for /');
	return fact($m[1], 'deploy/SERVER-INFO.md', $n);
};
$facts['stamina.happy'] = function () {
	[$m, $n] = find('deploy/SERVER-INFO.md', '/\*\*Stamina\*\*: (\+\d+%) while stamina is between ([\d:]+) and ([\d:]+)/');
	return fact("$m[1] between $m[2] and $m[3]", 'deploy/SERVER-INFO.md', $n);
};
// loyalty (D78): the game's ladder (server/data/libs/systems/loyalty.lua) and SERVER-INFO.md must say the same
$loyalty = 'server/data/libs/systems/loyalty.lua';
$facts['loyalty.points'] = function () use ($loyalty) {
	[$m, $n] = find($loyalty, '/^\s*daysPerPoint = (\d+),/');
	[$s] = find('deploy/SERVER-INFO.md', '/\*\*1 point for every (\d+) days\*\*\. Every \*\*(\d+) days of VIP bought\*\*/');
	if ($s[1] !== $m[1] || $s[2] !== $m[1]) {
		throw new RuntimeException("SERVER-INFO.md says 1 point per $s[1] days and per $s[2] VIP days, the game per $m[1]");
	}
	return fact("1 per $m[1] days of account age, +1 per $m[1] days of VIP bought", $loyalty, $n);
};
$facts['loyalty.max'] = function () use ($loyalty) {
	$top = null;
	foreach (lines($loyalty) ?? [] as $i => $line) {
		if (preg_match('/\{ name = "([^"]+)", points = (\d+), bonus = (\d+) \}/', $line, $t)) {
			$top = [$t[1], (int)$t[2], (int)$t[3], $i];
		}
	}
	if ($top === null) {
		throw new RuntimeException("$loyalty: no titles");
	}
	[$m] = find('deploy/SERVER-INFO.md', '/up to \*\*\+(\d+)% at (\d+) points\*\*/');
	if ((int)$m[1] !== $top[2] || (int)$m[2] !== $top[1]) {
		throw new RuntimeException("SERVER-INFO.md says +$m[1]% at $m[2] points, the game's top title is +$top[2]% at $top[1]");
	}
	return fact("+$top[2]% at $top[1] points ($top[0])", $loyalty, $top[3]);
};
$facts['house.offline'] = fn() => fact(cfg('houseLoseAfterInactivity')[0] . ' days', 'deploy/config-settings.lua', cfg('houseLoseAfterInactivity')[1]);
$facts['house.auction'] = fn() => fact(cfg('daysToCloseBid')[0] . ' days', 'deploy/config-settings.lua', cfg('daysToCloseBid')[1]);
$facts['house.rent'] = function () {
	[$m, $n] = find('deploy/SERVER-INFO.md', '/\*\*Rent every (\d+) days\*\*/');
	return fact("every $m[1] days", 'deploy/SERVER-INFO.md', $n);
};
$facts['idle'] = fn() => fact(cfg('kickIdlePlayerAfterMinutes')[0] . ' minutes', 'deploy/config-settings.lua', cfg('kickIdlePlayerAfterMinutes')[1]);
$facts['spells'] = fn() => fact(cfg('toggleLearnSpells')[0] === 'false' ? 'learned automatically at their level' : 'bought from NPCs', 'deploy/config-settings.lua', cfg('toggleLearnSpells')[1]);
$facts['autoloot'] = fn() => fact(cfg('autoLoot')[0] === 'true' ? 'opt-in' : 'off', 'deploy/config-settings.lua', cfg('autoLoot')[1]);
$facts['prey.reroll'] = fn() => fact(cfg('preyRerollPricePerLevel')[0] . ' gold per level', 'deploy/config-settings.lua', cfg('preyRerollPricePerLevel')[1]);
$facts['start'] = function () {
	[$m, $n] = find('deploy/SERVER-INFO.md', '/starting at \*\*level (\d+)\*\* in (.+?)\s*$/');
	return fact("level $m[1] in $m[2]", 'deploy/SERVER-INFO.md', $n);
};
$facts['vocations'] = function () {
	[$m, $n] = find('deploy/SERVER-INFO.md', '/any of the (\w+) vocations/');
	return fact($m[1], 'deploy/SERVER-INFO.md', $n);
};

// VIP (data/libs/systems/vip.lua) and the website's offers
$vip = 'server/data/libs/systems/vip.lua';
$vipv = function (string $key) use ($vip): array {
	[$m, $n] = find($vip, '/^\s*' . $key . ' = ("[^"]*"|\{[^}]*\}|\d+)/');
	return [trim($m[1], '"'), $n];
};
$facts['vip.exp'] = fn() => fact('+' . $vipv('expPercent')[0] . '%', $vip, $vipv('expPercent')[1]);
$facts['vip.house'] = fn() => fact($vipv('houseDays')[0] . ' days', $vip, $vipv('houseDays')[1]);
$facts['vip.exercise'] = fn() => fact($vipv('exerciseSpeedPercent')[0] . '% faster', $vip, $vipv('exerciseSpeedPercent')[1]);
$facts['vip.regen'] = fn() => fact(sprintf('+%s health, +%s mana every %s seconds', $vipv('regenHealth')[0], $vipv('regenMana')[0],
	num((int)$vipv('regenTicks')[0] / 1000)), $vip, $vipv('regenHealth')[1]);
$facts['vip.outfit'] = fn() => fact($vipv('outfitName')[0], $vip, $vipv('outfitName')[1]);
// D78 step 2: the VIP perks built in Lua (critical chance in hundredths of a percent, as the engine counts it)
$facts['vip.crit'] = fn() => fact('+' . num((int)$vipv('critChance')[0] / 100) . '% critical hit chance', $vip, $vipv('critChance')[1]);
$facts['vip.familiar'] = fn() => fact('+' . $vipv('familiarDamagePercent')[0] . '% familiar damage', $vip, $vipv('familiarDamagePercent')[1]);
$facts['vip.fullprotection'] = function () {
	find('server/data/libs/systems/blessing.lua', '/^Blessings\.giveFullProtection = function/');
	[$m, $n] = find('deploy/SERVER-INFO.md', '/\*\*Full Protection\*\* from Henricus.*all \*\*(\w+)\*\* blessings/');
	return fact("all $m[1] blessings at Henricus, without the surcharge", 'deploy/SERVER-INFO.md', $n);
};
// D78 step 4: the VIP perks built in the engine, read from our engine diffs (deploy/canary/fixes, built into canary.exe);
// vip.lua's copies for the texts (proficiencyPercent, wheelCooldownPercent) must say the same
$fixes = 'deploy/canary/fixes/';
$facts['vip.proficiency'] = function () use ($fixes, $vipv) {
	[$m, $n] = find($fixes . 'g02-vip-proficiency.diff', '/^\+\s*constexpr double LUNARIS_VIP_PROFICIENCY_MULTIPLIER = ([\d.]+);/');
	$percent = (int)round(((float)$m[1] - 1) * 100);
	if ((int)$vipv('proficiencyPercent')[0] !== $percent) {
		throw new RuntimeException("vip.lua's proficiencyPercent is not the engine's +$percent%");
	}
	return fact("+$percent% weapon proficiency experience", $fixes . 'g02-vip-proficiency.diff', $n);
};
$facts['vip.wheel'] = function () use ($fixes, $vipv) {
	[$m, $n] = find($fixes . 'g03-vip-wheel-cooldown.diff', '/^\+\s*static constexpr uint32_t LUNARIS_VIP_WHEEL_COOLDOWN_PERCENT = (\d+);/');
	$percent = 100 - (int)$m[1];
	if ((int)$vipv('wheelCooldownPercent')[0] !== $percent) {
		throw new RuntimeException("vip.lua's wheelCooldownPercent is not the engine's -$percent%");
	}
	return fact("Gift of Life and Avatar cooldowns -$percent%", $fixes . 'g03-vip-wheel-cooldown.diff', $n);
};
$facts['vip.imbuements'] = function () use ($fixes) {
	[, $n] = find($fixes . 'g04-vip-imbuements.diff', '/^\+\tif \(isInProtectionZone && player->isLunarisVip\(\)\) \{/');
	return fact('every imbuement pauses in protection zones', $fixes . 'g04-vip-imbuements.diff', $n);
};
$facts['vip.queue'] = function () use ($fixes) {
	[, $n] = find($fixes . 'g05-vip-login-queue.diff', '/^\+\treturn player->isLunarisVip\(\);/');
	return fact('VIP first in the login queue', $fixes . 'g05-vip-login-queue.diff', $n);
};
$facts['vip.mounts'] = function () use ($vipv, $vip) {
	[$v, $n] = $vipv('mountNames');
	preg_match_all('/"([^"]+)"/', $v, $m);
	return fact(implode(', ', $m[1]), $vip, $n);
};
$offers = 'website/plugins/lunaris-payments/lib/offers.php';
foreach ([30, 90, 180, 360] as $days) {
	$facts["vip.$days"] = function () use ($offers, $days) {
		[, $start] = find($offers, "/'vip' => \[/");
		[$m, $n] = find($offers, "/^\s*$days => (\d+),/", $start);
		return fact(num($m[1]) . ' Lunari', $offers, $n);
	};
}
$coinRe = "/'p(\d+)' => \['coins' => (\d+), 'bonus' => (\d+), 'cents' => (\d+)\]/";
$facts['coin.per'] = function () use ($offers, $coinRe) {
	[$m, $n] = find($offers, $coinRe);
	return fact(usd((int)round((int)$m[4] / (int)$m[2])), $offers, $n);
};
foreach ([250, 750, 1500, 3000, 6000] as $p) {
	$facts["coin.p$p"] = function () use ($offers, $p) {
		[$m, $n] = find($offers, "/'p$p' => \['coins' => (\d+), 'bonus' => (\d+), 'cents' => (\d+)\]/");
		$total = num((int)$m[1] + (int)$m[2]) . ' Lunari';
		$v = (int)$m[2] > 0 ? "$total (" . num($m[1]) . ' + ' . num($m[2]) . ')' : $total;
		return fact($v . ' for ' . usd((int)$m[3]), $offers, $n);
	};
}
foreach (['crescent', 'halfmoon', 'fullmoon'] as $pack) {
	$facts["founder.$pack"] = function () use ($offers, $pack) {
		[$m, $n] = find($offers, "/'f_$pack' => \['name' => '[^']+', 'cents' => (\d+), 'coins' => (\d+), 'vip_days' => (\d+),/");
		[$items] = find($offers, "/'mounts' => \[([^\]]*)\], 'outfits' => \[(.*)\]\],/", $n);
		$parts = [num($m[2]) . ' Lunari'];
		if ((int)$m[3] > 0) {
			$parts[] = "$m[3] days of VIP";
		}
		preg_match_all("/'([^']+)' =>/", $items[1] . ' ' . $items[2], $names);
		return fact(usd((int)$m[1]) . ': ' . implode(', ', array_merge($parts, $names[1])), $offers, $n);
	};
}
$facts['founder.addons'] = function () {
	[, $n] = find('server/data/libs/systems/founder.lua', '/addOutfitAddon\(look, 3\)/');
	return fact('both addons', 'server/data/libs/systems/founder.lua', $n);
};
$facts['founder.refund'] = function () {
	// Refunds v1 "<b>Founder packs</b> can be refunded until the launch", v2 "<b>Founder packs: refunded until the launch.</b>"
	[, $n] = find('setup/trust-pages.php', '/<b>Founder packs(?:<\/b> can be refunded|: refunded) until the launch/');
	return fact('refundable until the launch', 'setup/trust-pages.php', $n);
};

// Moon Hunts
$mh = 'server/data/libs/systems/moon_hunts.lua';
$facts['mh.hunts'] = function () use ($mh) {
	$first = 0;
	$open = 0;
	foreach (lines($mh) as $n => $line) {
		if (preg_match('/^\s*\{ id = "[^"]+", list = \d+/', $line)) {
			$first = $first ?: $n;
			$open += str_contains($line, 'closed =') ? 0 : 1;
		}
	}
	return fact((string)$open, $mh, $first);
};
$facts['mh.lists'] = function () use ($mh) {
	[, $start] = find($mh, '/^\s*lists = \{/');
	$levels = [];
	for ($i = $start + 1; preg_match('/\{ level = (\d+), marks = \d+ \}/', lines($mh)[$i], $m); $i++) {
		$levels[] = $m[1];
	}
	return fact(count($levels) . ': level ' . implode(', ', $levels), $mh, $start);
};
$facts['mh.slots'] = fn() => fact(find($mh, '/^\s*slots = (\d+),/')[0][1], $mh, find($mh, '/^\s*slots = (\d+),/')[1]);
$facts['mh.rest'] = function () use ($mh) {
	[$m, $n] = find($mh, '/^\s*restSeconds = ([\d\s*]+),/');
	$seconds = array_product(array_map('intval', explode('*', $m[1])));
	return fact(num($seconds / 3600) . ' hours', $mh, $n);
};
$facts['mh.ranks'] = function () use ($mh) {
	[, $start] = find($mh, '/^\s*ranks = \{/');
	$ranks = [];
	for ($i = $start + 1; preg_match('/\{ name = "([^"]+)", earned = (\d+)/', lines($mh)[$i], $m); $i++) {
		$ranks[] = $m[1] . ' ' . num($m[2]);
	}
	return fact(implode(', ', $ranks), $mh, $start);
};
$facts['mh.shop'] = function () use ($mh) {
	[, $start] = find($mh, '/^\s*offers = \{/');
	$sum = 0;
	for ($i = $start + 1; !preg_match('/^\s*\},/', lines($mh)[$i]); $i++) {
		if (preg_match('/price = (\d+)/', lines($mh)[$i], $m) && !str_contains(lines($mh)[$i], 'wildcards =')) {
			$sum += (int)$m[1];
		}
	}
	return fact(num($sum) . ' Moon Marks', $mh, $start);
};

// Hall of Fame
$hof = 'server/data/libs/systems/hall_of_fame.lua';
$marks = function (string $key) use ($hof): array {
	[$m, $n] = find($hof, '/^\s*' . $key . ' = \{ ([\d, ]+) \}/');
	return [$m[1], $n];
};
$step = fn(string $key) => find($hof, '/^\s*' . $key . ' = (\d+),/')[0][1];
$facts['hof.levels'] = fn() => fact($marks('levelMarks')[0] . ', then every ' . $step('levelStep'), $hof, $marks('levelMarks')[1]);
$facts['hof.vocations'] = fn() => fact('every ' . $step('vocationStep') . ' per vocation', $hof, find($hof, '/^\s*vocationStep = /')[1]);
$facts['hof.magic'] = fn() => fact($marks('magicMarks')[0] . ', then every ' . $step('skillStep'), $hof, $marks('magicMarks')[1]);
$facts['hof.skills'] = fn() => fact($marks('skillMarks')[0] . ', then every ' . $step('skillStep'), $hof, $marks('skillMarks')[1]);
$facts['hof.bestiary'] = fn() => fact($marks('bestiaryMarks')[0] . ', all', $hof, $marks('bestiaryMarks')[1]);
$facts['hof.quests'] = function () use ($hof) {
	[, $start] = find($hof, '/^\s*quests = \{/');
	$count = 0;
	for ($i = $start + 1; preg_match('/^\s*\{ key = "/', lines($hof)[$i]); $i++) {
		$count++;
	}
	return fact((string)$count, $hof, $start);
};
$facts['hof.beta'] = function () use ($hof) {
	[, $n] = find($hof, '/Everything recorded before the launch is marked beta \(and emptied on launch day/');
	return fact('beta firsts are emptied at the launch', $hof, $n);
};
/**
 * The bosses the release list holds that this PC's server loads, by Bosstiary class: [class => [race => true]]. The
 * local server keeps everything (D93), so its Hall of Fame counts them; the players' server never has them (the
 * release build chat, 2026-10-08; the owner: "No antirra release planned so fix it"). A held file of
 * deploy/release/release-list.json that server/ has and that makes a Bosstiary boss (bossRaceId, bossRace) is one.
 */
function heldBosses(): array
{
	global $root;
	$list = json_decode((string)file_get_contents("$root/deploy/release/release-list.json"), true, 64, JSON_THROW_ON_ERROR);
	$held = ['Nemesis' => [], 'Archfoe' => [], 'Bane' => []];
	foreach ($list['held'] as $entry) {
		foreach ($entry['files'] ?? [] as $pattern) {
			foreach (glob("$root/server/$pattern") ?: [] as $path) {
				$text = (string)file_get_contents($path);
				if (!preg_match('/\bbossRaceId\s*=\s*(\w+)/', $text, $id) || !preg_match('/\bbossRace\s*=\s*RARITY_(NEMESIS|ARCHFOE|BANE)\b/', $text, $class)) {
					continue;
				}
				// (the race as a number, or a local constant the file defines: local RACE_ID = 10001)
				if (!ctype_digit($id[1]) && !preg_match('/\blocal\s+' . preg_quote($id[1], '/') . '\s*=\s*(\d+)/', $text, $id)) {
					throw new RuntimeException("$pattern: its bossRaceId names no number");
				}
				$held[ucfirst(strtolower($class[1]))][(int)$id[1]] = true;
			}
		}
	}
	return $held;
}

$facts['hof.bosses'] = function () {
	$text = page('/halloffame');
	$held = heldBosses();
	$n = [];
	foreach (['Nemesis', 'Archfoe', 'Bane'] as $kind) {
		if (!preg_match('/' . $kind . ' \d+\/(\d+)/', $text, $m)) {
			throw new RuntimeException("/halloffame shows no $kind count");
		}
		$n[] = (int)$m[1] - count($held[$kind]);
	}
	return ['value' => sprintf('%d (%d nemeses, %d archfoes, %d banes)', array_sum($n), ...$n), 'file' => "page /halloffame, less the release list's held bosses", 'line' => 0];
};

// events (events.json)
foreach (['ev.launch' => ['LunarisOT Launch', '12/12/2026'], 'ev.fullmoon-dec' => ['Full Moon', '12/12/2026'],
	'ev.feroxa-dec' => ['Feroxa', '12/13/2026'], 'ev.holiday' => ['Holiday Double XP & Skill', '12/23/2026'],
	'ev.bestiary-jan' => ['Double Bestiary', '01/01/2027'], 'ev.respawn-jan' => ['Rapid Respawn', '01/08/2027'],
	'ev.fullmoon-jan' => ['Full Moon', '01/12/2027'], 'ev.exercise-jan' => ['Fast Exercise', '01/15/2027'],
	'ev.forge-jan' => ['Forge Time', '01/22/2027'], 'ev.doublexp-feb' => ['Double XP & Skill', '02/05/2027']] as $id => [$name, $start]) {
	$facts[$id] = fn() => eventFact($name, $start);
}

// our dates (owner decisions D-L2 and D-L3 in deploy/marketing/README.md; US Eastern)
$dateRe = '/(Mon|Tue|Wed|Thu|Fri|Sat|Sun) (\d{1,2}) (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) (\d{4}), (\d\d:\d\d)/';
foreach (['date.announce' => ['D-L2', 0], 'date.beta-start' => ['D-L3', 0], 'date.beta-end' => ['D-L3', 1],
	'date.stress-start' => ['D-L3', 2], 'date.stress-end' => ['D-L3', 3]] as $id => [$dl, $k]) {
	$facts[$id] = function () use ($dl, $k, $dateRe) {
		[$m, $n] = find('deploy/marketing/README.md', '/^\| ' . $dl . ' \|/');
		preg_match_all($dateRe, $m[0] === '' ? '' : lines('deploy/marketing/README.md')[$n], $all, PREG_SET_ORDER);
		if (!isset($all[$k])) {
			throw new RuntimeException("README.md $dl names no date number " . ($k + 1));
		}
		$text = $all[$k][0];
		$d = DateTimeImmutable::createFromFormat('D j M Y, H:i', $text, new DateTimeZone('America/New_York'));
		if (!$d || $d->format('D j M Y, H:i') !== $text) {
			throw new RuntimeException("README.md $dl: \"$text\" is not a real date (weekday?)");
		}
		return fact($text, 'deploy/marketing/README.md', $n);
	};
}

// rules (the website's rules, terms and refunds: setup/trust-pages.php)
$tp = 'setup/trust-pages.php';
$rule = function (string $re, callable $value) use ($tp): array {
	[$m, $n] = find($tp, $re);
	return fact($value($m), $tp, $n);
};
$facts['rule.multiclient'] = fn() => $rule('/up to <b>(\d+) characters online at the same time<\/b>/', fn($m) => "up to $m[1] characters online at the same time");
$facts['rule.helper.away'] = fn() => $rule('/After (\d+) minutes without a key press.*After (\d+) minutes the whole Helper stops, except exercise training/',
	fn($m) => "attacks stop after $m[1] minutes away; after $m[2] minutes everything but exercise training");
$facts['rule.helper.never'] = fn() => $rule('/never walks for you and never attacks players\.<\/b> In arenas it pauses/', fn($m) => 'never walks, never attacks players, pauses in arenas');
$facts['rule.teamcheck'] = fn() => $rule('/say <code>!here<\/code> in the chat within (\d+) minutes/', fn($m) => "say !here within $m[1] minutes");
$facts['rule.report'] = fn() => $rule('/You can report from level (\d+), up to (\d+) players a day/', fn($m) => "!report from level $m[1], up to $m[2] players a day");
$facts['rule.rmt'] = fn() => $rule('/for real money gets every account involved banned/', fn($m) => 'real-money trading bans every account involved');
$facts['rule.nowipe'] = fn() => $rule('/<b>(We never wipe characters after the launch\.)<\/b> (The beta before the launch may be reset\.)/', fn($m) => "$m[1] $m[2]");
$facts['rule.refund'] = fn() => $rule('/Lunari you have not spent(?:<\/b> can be refunded within <b>|: refunded within )(\d+) days/', fn($m) => "unspent Lunari within $m[1] days");
$facts['live.bonus'] = function () {
	[$v, $n] = cfg('livestreamExperienceMultiplier');
	return fact('+' . num(round(((float)$v - 1) * 100, 1)) . '%', 'deploy/config-settings.lua', $n);
};
// server/config.lua holds the database password: only these lines are matched, nothing else is read out
$live = function (string $key): array {
	[$m, $n] = find('server/config.lua', '/^' . $key . ' = (\d+)\s*$/');
	return [$m[1], $n];
};
$facts['live.level'] = fn() => fact($live('livestreamCasterMinLevel')[0], 'server/config.lua', $live('livestreamCasterMinLevel')[1]);
$facts['live.viewers'] = fn() => fact($live('livestreamPremiumMaximumViewers')[0] . ' a stream, ' . $live('livestreamMaximumViewersPerIP')[0] . ' from one internet address',
	'server/config.lua', $live('livestreamPremiumMaximumViewers')[1]);
$facts['discord.high'] = function () {
	[$m, $n] = find('deploy/DISCORD.md', '/^- In launch week: (.+)\.$/');
	return fact($m[1], 'deploy/DISCORD.md', $n);
};
$facts['discord.deaths'] = function () {
	[$m, $n] = find('deploy/discord.example.php', "/'death_min_level' => (\d+)/");
	return fact("from level $m[1]", 'deploy/discord.example.php', $n);
};

// ---------------------------------------------------------------------------------------------------------------
// Check FACTS.md

$fail = 0;
$warn = 0;
$ok = 0;
$skip = 0;
$out = function (string $level, string $msg) use ($quiet) {
	if (!$quiet || $level !== 'OK') {
		echo str_pad($level, 5), ' ', $msg, PHP_EOL;
	}
};

$factsFile = "$here/FACTS.md";
$factsText = (string)file_get_contents($factsFile);
$rows = [];
foreach (preg_split('/\r\n|\n/', $factsText) as $i => $line) {
	if (preg_match('/^\| `([a-z0-9.+\-]+)` \| (.*?) \| (.*?) \|$/', $line, $m)) {
		$rows[$m[1]] = ['value' => $m[2], 'source' => $m[3], 'line' => $i + 1];
	}
}

echo "FACTS.md: ", count($rows), " facts", $site ? " (pages from $site)" : ' (website pages skipped: add --site=http://localhost:8080)', PHP_EOL;
$fixes = [];
$results = [];
foreach ($rows as $id => $row) {
	if (!isset($facts[$id])) {
		$out('FAIL', "$id: no check for this fact in check-facts.php (FACTS.md line {$row['line']})");
		$fail++;
		continue;
	}
	if (str_starts_with($row['source'], 'page ') && $site === null) {
		$out('SKIP', "$id: on a website page ({$row['source']}); run with --site");
		$skip++;
		continue;
	}
	try {
		$r = $results[$id] = $facts[$id]();
	} catch (Throwable $e) {
		$out('FAIL', "$id: " . $e->getMessage());
		$fail++;
		continue;
	}
	$source = $r['line'] > 0 ? "{$r['file']}:{$r['line']}" : $r['file'];
	if ($r['value'] !== $row['value']) {
		$out('FAIL', "$id: FACTS.md says \"{$row['value']}\", $source says \"{$r['value']}\"");
		$fail++;
	} elseif ($source !== $row['source']) {
		$out('WARN', "$id: the source line moved: FACTS.md cites {$row['source']}, the value is now at $source");
		$warn++;
		$fixes[$row['source']][] = [$id, $source];
	} else {
		$out('OK', "$id = {$row['value']}");
		$ok++;
	}
}
foreach (array_diff(array_keys($facts), array_keys($rows)) as $id) {
	$out('WARN', "$id: checked here but missing from FACTS.md");
	$warn++;
}

// every place that holds the launch moment must say the same moment
$ny = new DateTimeZone('America/New_York');
$moments = [];
try {
	$moments['discord.example.php launch_at'] = (int)$facts['launch.unix']()['value'];
	$moments['DISCORD.md <t:...>'] = (int)$facts['launch.discord']()['value'];
	$moments['Landing::LAUNCH'] = strtotime($facts['launch.landing']()['value']);
	$moments['config.ini launch_utc'] = strtotime($facts['launch.statusbar']()['value']);
	foreach (['launch.founder' => 'offers.php until', 'launch.hof' => 'hall_of_fame.lua launch', 'launch.calendar' => 'events.json launch entry'] as $id => $label) {
		$moments[$label] = (new DateTimeImmutable($facts[$id]()['value'], $ny))->getTimestamp();
	}
	// this PC's bridge settings next to the website folder (git-ignored, holds webhook addresses): only launch_at is used
	$local = "$root/discord.local.php";
	if (is_file($local) && preg_match("/'launch_at' => (\d+)/", (string)file_get_contents($local), $m)) {
		$moments['discord.local.php launch_at'] = (int)$m[1];
	}
	if (count(array_unique($moments)) === 1) {
		$out('OK', 'launch moment: all ' . count($moments) . ' places say ' . gmdate('Y-m-d H:i', reset($moments)) . ' UTC');
		$ok++;
	} else {
		foreach ($moments as $label => $t) {
			$out('FAIL', sprintf('launch moment: %s = %s UTC', $label, gmdate('Y-m-d H:i', $t)));
		}
		$fail++;
	}
} catch (Throwable $e) {
	$out('FAIL', 'launch moment: ' . $e->getMessage());
	$fail++;
}

// the website's pages agree with the game's files (only with --site)
if ($site !== null) {
	try {
		$hunts = $facts['mh.hunts']()['value'];
		if (str_contains(page('/moonhunts'), "$hunts hunts")) {
			$out('OK', "page /moonhunts shows $hunts hunts");
			$ok++;
		} else {
			$out('FAIL', "page /moonhunts does not show \"$hunts hunts\"");
			$fail++;
		}
		$rec = $facts['client.recommended']()['value'];
		if (preg_match('/' . preg_quote($rec, '/') . '\s*Recommended/', page('/downloads'))) {
			$out('OK', "page /downloads: the $rec is Recommended");
			$ok++;
		} else {
			$out('FAIL', "page /downloads does not mark the $rec Recommended");
			$fail++;
		}
	} catch (Throwable $e) {
		$out('FAIL', 'pages: ' . $e->getMessage());
		$fail++;
	}
}

if ($fixes && isset($opts['fix-lines'])) {
	$new = preg_replace_callback('/^(\| `([a-z0-9.+\-]+)` \| .*? \| )(.*?)( \|)$/m', function ($m) use ($results, $rows) {
		$r = $results[$m[2]] ?? null;
		if ($r && $r['line'] > 0 && $r['value'] === $rows[$m[2]]['value']) {
			return $m[1] . "{$r['file']}:{$r['line']}" . $m[4];
		}
		return $m[0];
	}, $factsText);
	file_put_contents($factsFile, $new);
	echo "FACTS.md: source lines updated", PHP_EOL;
}

// ---------------------------------------------------------------------------------------------------------------
// Check the texts (deploy/marketing/**: listings, Discord, news, social, creator kit)

$allowedUsd = ['0.04'];
foreach (['coin.p250', 'coin.p750', 'coin.p1500', 'coin.p3000', 'coin.p6000', 'founder.crescent', 'founder.halfmoon', 'founder.fullmoon'] as $id) {
	if (isset($results[$id]) && preg_match('/\$([\d,.]+)/', $results[$id]['value'], $m)) {
		$allowedUsd[] = $m[1];
	}
}
$allowedRates = [];
foreach ($results as $id => $r) {
	if (preg_match('/^(exp|skill|magic|rate)\./', $id) && preg_match('/^x([\d.]+)$/', $r['value'], $m)) {
		$allowedRates[$m[1]] = true;
	}
}
$allowedPlus = ['5', '10', '20', '30', '50', '60', '100']; // livestream, VIP, party, low level / stamina / loyalty, Double XP
// Discord timestamps: the launch, the first server save, our dates and the calendar's event times
$ny = new DateTimeZone('America/New_York');
$allowedTs = [];
if (isset($results['launch.unix'])) {
	$launch = (int)$results['launch.unix']['value'];
	$allowedTs[$launch] = 'the launch';
	$save = (new DateTimeImmutable('@' . $launch))->setTimezone($ny)->format('Y-m-d') . ' ' . substr(cfg('globalServerSaveTime')[0], 0, 5);
	$allowedTs[(new DateTimeImmutable($save, $ny))->getTimestamp()] = 'the first server save';
}
foreach ($results as $id => $r) {
	if (str_starts_with($id, 'date.')) {
		$allowedTs[DateTimeImmutable::createFromFormat('D j M Y, H:i', $r['value'], $ny)->getTimestamp()] = $id;
	}
}
foreach (events() as $e) {
	foreach ([[$e['startdate'], $e['starthour']], [$e['enddate'], $e['endhour']]] as [$d, $h]) {
		$allowedTs[DateTimeImmutable::createFromFormat('m/d/Y H:i', "$d $h", $ny)->getTimestamp()] = $e['name'];
	}
}
$placeholders = ['website', 'support e-mail', 'invite', 'youtube', 'tiktok', 'instagram', 'x profile', 'server address'];
$banned = [
	'/official 15\.11/i' => 'the 15.11 client is the "Standard Client", never "official" (D32)',
	'/official (tibia|cipsoft)/i' => 'the Lunaris Client is our official client (D32)',
	'/Standard Client[^.\n]{0,40}recommended|recommended[^.\n]{0,20}Standard Client/i' => 'the Lunaris Client is the recommended one; the Standard Client is the "Classic Experience" (D59)',
	'/classic world, done right/i' => 'the old tagline the owner called cheesy; use "Real map. Fair play. No wipes."',
	'/tibia coins?/i' => 'our store coins are Lunari',
	'/\bTibiaOT\b/' => 'TibiaOT is the internal name; players see LunarisOT',
	'/lunaris\s*tibia|tibia\s*lunaris/i' => 'no "Tibia" in our names',
	'/\bLTC\b/' => 'say "the Lunaris Client" (LTC is the internal short name, and Litecoin\'s ticker)',
	'/bots? (are )?allowed/i' => 'only our Helper is allowed, never "bots allowed" (D6, D43)',
	'/\bLunara\b/' => 'say "LunarisOT" (owner, 2026-10-03: "our Server is LunarisOT"; Lunara was only D1\'s world name)',
	'/guild wars? (on|in) LunarisOT/i' => 'Optional PvP: no guild wars (D2)',
];
// while the Downloads page offers the PC clients only (D66), no text promises a phone app
if (isset($results['client.pc-only'])) {
	$banned['/\bandroid\b|\bapk\b/i'] = 'no phone app at the launch (owner, D66: none on the website, it comes later)';
}
// D78 (owner, 2026-10-07: the VIP & Loyalty page's own words everywhere): while VIP adds critical hit chance, no text
// says VIP is only "comfort, looks and +10% experience" or "nothing you can't earn"; while VIP bought adds loyalty
// points, no text says loyalty is never sold
if (isset($results['vip.crit']) && preg_match('/^\+([\d.]+)%/', $results['vip.crit']['value'], $critPct) && (float)$critPct[1] > 0) {
	$banned['/comfort,? looks,? (and )?\+10%|nothing you can.t earn|comfort and looks only/i'] = 'VIP adds a little extra power since D78 (critical hit chance, a stronger familiar): say "more experience, a little extra power and comfort" (owner, 2026-10-07)';
}
if (isset($results['loyalty.points']) && str_contains($results['loyalty.points']['value'], 'VIP bought')) {
	$banned['/loyalty[^.\n]{0,40}never (sold|bought)|never (sold|bought)[^.\n]{0,20}loyalty/i'] = 'VIP bought adds loyalty points (D78): say "Every loyalty title comes with time; VIP bought only gets you there faster." (owner, 2026-10-07)';
}
$scanned = 0;
$problems = 0;
$discordMax = 0;
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($here, FilesystemIterator::SKIP_DOTS));
foreach ($it as $file) {
	$path = str_replace('\\', '/', $file->getPathname());
	$rel = substr($path, strlen("$here/"));
	if (!preg_match('/\.(md|txt)$/', $rel) || preg_match('#^(out|research|banners/work)/#', $rel)
		|| in_array($rel, ['FACTS.md', 'README.md', 'ADS-PLAN.md'], true)) {
		continue;
	}
	$scanned++;
	$text = (string)file_get_contents($path);
	$report = function (int $offset, string $msg) use ($rel, $text, $out, &$problems) {
		$line = substr_count(substr($text, 0, $offset), "\n") + 1;
		$out('FAIL', "$rel:$line: $msg");
		$problems++;
	};
	preg_match_all('/\$(\d[\d,]*\.\d\d)\b/', $text, $m, PREG_OFFSET_CAPTURE);
	foreach ($m[1] as [$price, $at]) {
		if (!in_array($price, $allowedUsd, true)) {
			$report($at, "price \$$price is not one of ours (" . implode(', ', array_map(fn($p) => "\$$p", $allowedUsd)) . ')');
		}
	}
	preg_match_all('/(?<![\w.])x(\d+(?:\.\d+)?)(?![\w.])/', $text, $m, PREG_OFFSET_CAPTURE);
	foreach ($m[1] as [$rate, $at]) {
		if (!isset($allowedRates[$rate])) {
			$report($at, "rate x$rate is not one of our stages");
		}
	}
	preg_match_all('/\+(\d+)%/', $text, $m, PREG_OFFSET_CAPTURE);
	foreach ($m[1] as [$pct, $at]) {
		if (!in_array($pct, $allowedPlus, true)) {
			$report($at, "+$pct% is not one of our bonuses (" . implode(', ', array_map(fn($p) => "+$p%", $allowedPlus)) . ')');
		}
	}
	foreach ($banned as $re => $why) {
		if (preg_match_all($re, $text, $m, PREG_OFFSET_CAPTURE)) {
			foreach ($m[0] as [$hit, $at]) {
				$report($at, "\"$hit\": $why");
			}
		}
	}
	preg_match_all('/<t:(\d+)(?::[tTdDfFR])?>/', $text, $m, PREG_OFFSET_CAPTURE);
	foreach ($m[1] as [$ts, $at]) {
		if (!isset($allowedTs[(int)$ts])) {
			$report($at, "Discord timestamp <t:$ts> (" . gmdate('D j M Y H:i', (int)$ts) . ' UTC) is not the launch, one of our dates or a calendar event');
		}
	}
	preg_match_all('/(?<![!\w])\[([a-z][a-z \-]*)\](?!\()/', $text, $m, PREG_OFFSET_CAPTURE);
	foreach ($m[1] as [$name, $at]) {
		// forum BBCode ([b], [center], [img]...) is not a placeholder
		if (!in_array($name, $placeholders, true) && !in_array($name, ['b', 'i', 'u', 'center', 'img', 'url', 'quote', 'list', 'size', 'color', 'spoiler', 'code'], true)) {
			$report($at, "unknown placeholder [$name] (known: [" . implode('], [', $placeholders) . '])');
		}
	}
	// Discord texts: every code block is one message, at most 2,000 characters even with long links filled in
	if (str_starts_with($rel, 'discord/')) {
		preg_match_all('/^```[a-z]*\R(.*?)^```/ms', $text, $blocks, PREG_OFFSET_CAPTURE);
		foreach ($blocks[1] as [$block, $at]) {
			$filled = preg_replace('/\[(' . implode('|', array_map(fn($p) => preg_quote($p, '/'), $placeholders)) . ')\]/', str_repeat('w', 40), $block);
			$len = mb_strlen(rtrim($filled, "\r\n"));
			$discordMax = max($discordMax, $len);
			if ($len > 2000) {
				$report($at, "Discord message is $len characters with placeholders filled (Discord's limit: 2,000)");
			}
		}
	}
}
echo "Texts: $scanned files checked, $problems problems", ($discordMax ? ", longest Discord message $discordMax characters" : ''), PHP_EOL;

// Every "weekday + date" (Sat 12 Dec, Friday 4 December 2026) names the right weekday: in every launch-kit file, the
// runbook and the timeline. The year, when not written: October to December 2026, January to September 2027.
$dated = ["$root/deploy/LAUNCH-DAY.md", "$root/deploy/LAUNCH-TIMELINE.md"];
foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($here, FilesystemIterator::SKIP_DOTS)) as $file) {
	$path = str_replace('\\', '/', $file->getPathname());
	if (str_ends_with($path, '.md') && !preg_match('#/(out|research)/#', $path)) {
		$dated[] = $path;
	}
}
$months = ['jan' => 1, 'feb' => 2, 'mar' => 3, 'apr' => 4, 'may' => 5, 'jun' => 6, 'jul' => 7, 'aug' => 8, 'sep' => 9, 'oct' => 10, 'nov' => 11, 'dec' => 12];
$dateChecks = 0;
$dateRe = '/\b(Mon|Tue|Wed|Thu|Fri|Sat|Sun)[a-z]*,? (\d{1,2}) (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?(?: (20\d\d))?\b/';
foreach ($dated as $path) {
	$text = (string)file_get_contents($path);
	preg_match_all($dateRe, $text, $m, PREG_SET_ORDER | PREG_OFFSET_CAPTURE);
	foreach ($m as $hit) {
		$month = $months[strtolower($hit[3][0])];
		$year = isset($hit[4]) && $hit[4][0] !== '' ? (int)$hit[4][0] : ($month >= 10 ? 2026 : 2027);
		$real = date('D', mktime(12, 0, 0, $month, (int)$hit[2][0], $year));
		$dateChecks++;
		if ($real !== $hit[1][0]) {
			$line = substr_count(substr($text, 0, $hit[0][1]), "\n") + 1;
			$out('FAIL', substr($path, strlen("$root/")) . ":$line: \"{$hit[0][0]}\" is a $real ($year)");
			$fail++;
		}
	}
}
echo "Dates: $dateChecks weekday-and-date mentions checked", PHP_EOL;
$fail += $problems;

echo PHP_EOL, "Facts: $ok OK, $warn WARN, $skip SKIP, ", $fail - $problems, " FAIL", PHP_EOL;
echo $fail ? "RESULT: FAIL ($fail to fix)" : 'RESULT: PASS', PHP_EOL;
exit($fail ? 1 : 0);
