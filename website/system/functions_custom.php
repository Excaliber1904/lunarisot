<?php
/**
 * Custom functions
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>, Lee
 * @copyright 2020 MyAAC
 * @link      https://my-aac.org
 */

// Insert your custom functions here.

// ---- TibiaOT ----

/**
 * Staff never appear online on the website: characters in a staff group (gamemaster, community manager,
 * god: group id 4+) and every character on a staff account (account type 4+), e.g. the Sample characters
 * on the admin account. Used by the online list, character/guild/team pages, highscores and the
 * header's player count.
 */
const TIBIAOT_STAFF_LEVEL = 4;

/** SQL condition (players `p`, accounts `a`) that is true for characters the website may show as online. */
function tibiaot_public_player_sql(string $players = 'players', string $accounts = 'accounts'): string
{
	return "`{$players}`.`group_id` < " . TIBIAOT_STAFF_LEVEL . " AND `{$accounts}`.`type` < " . TIBIAOT_STAFF_LEVEL;
}

/**
 * The server day (YYYY-MM-DD) that a time belongs to: a day runs from one server save (config.lua's
 * globalServerSaveTime, 06:00) to the next, by the clock, as the game counts it (AntiBot.dayOf in
 * data/libs/systems/anti_bot.lua; the Lua fixes chat's finding (205)). LunarisOT (cloud T4-04): the pages subtracted 6
 * hours of seconds, which is a day too late from 05:00 to 06:00 on the morning the clocks go back (1 November) and a
 * day too early from 06:00 to 07:00 when they go forward (March).
 */
function tibiaot_server_day(int $time): string
{
	$save = explode(':', (string)(configLua('globalServerSaveTime') ?: '06:00'));
	$start = (int)$save[0] * 3600 + (int)($save[1] ?? 0) * 60;
	$clock = (int)date('G', $time) * 3600 + (int)date('i', $time) * 60 + (int)date('s', $time);
	if ($clock < $start) {
		// the day before by the calendar, taken at its noon
		return date('Y-m-d', mktime(12, 0, 0, (int)date('n', $time), (int)date('j', $time) - 1, (int)date('Y', $time)));
	}
	return date('Y-m-d', $time);
}

/**
 * The website's clock for what it shows around the launch (the home page, the top strip, the Founder and Today's
 * Boosted boxes): the time, or in a test copy the local config's 'lunaris_preview_now' (a date PHP understands, e.g.
 * "2026-12-13 12:00 America/New_York"), so both sides of the launch can be looked at without touching the computer's
 * clock. Never set on the live server; sales, payments and the game keep the real time.
 */
function tibiaot_now(): int
{
	global $config;
	$preview = $config['lunaris_preview_now'] ?? '';
	if (is_string($preview) && $preview !== '') {
		$at = strtotime($preview);
		if ($at !== false) {
			return $at;
		}
	}
	return time();
}

/** Ids of online non-staff players, as [id => true]. One query per page load. */
function tibiaot_public_online_ids(): array
{
	static $ids = null;
	if ($ids !== null) {
		return $ids;
	}

	global $db;
	$ids = [];
	if (!$db || !$db->hasTable('players_online')) {
		return $ids;
	}
	$query = $db->query('SELECT `players_online`.`player_id` FROM `players_online`'
		. ' JOIN `players` ON `players`.`id` = `players_online`.`player_id`'
		. ' JOIN `accounts` ON `accounts`.`id` = `players`.`account_id`'
		. ' WHERE ' . tibiaot_public_player_sql());
	foreach ($query->fetchAll(PDO::FETCH_ASSOC) as $row) {
		$ids[(int)$row['player_id']] = true;
	}
	return $ids;
}

/**
 * The extension an uploaded image is saved with: the type PHP finds in the file itself (gif, jpg, png, webp or bmp),
 * never the uploaded name's. Null for anything else (SVG, scripts, unknown types). MyAAC kept the name's extension,
 * so a GIF with PHP code in it, uploaded as "shell.php", was saved as images/guilds/<guild>.php and ran on the server.
 */
function tibiaot_image_extension(string $path): ?string
{
	$types = [IMAGETYPE_GIF => 'gif', IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp', IMAGETYPE_BMP => 'bmp'];
	$info = is_file($path) ? @getimagesize($path) : false;
	return ($info !== false && isset($types[$info[2]])) ? $types[$info[2]] : null;
}

/**
 * The picture of a creature, for every place that shows one (creature pages, the Today box): always something visible.
 * $look: type, head, body, legs, feet, addons, or typeEx for an item-shaped creature (the creature list's look, or a
 * boosted_* row's looktype/looktypeEx). In order: the animated picture drawn from the client (tools/creatureimages via
 * tools/fetch-creature-images.php --animated, every creature, item-shaped ones too), the still one, the item icon of
 * an item-shaped creature when it shows anything, the outfit service, else our moon. Path relative to the site root, or
 * an outside address. (2026-10-02: today's boosted boss Brain Head showed no picture: item-shaped creatures had none.)
 */
function tibiaot_creature_image(string $name, array $look, bool $animated = true): string
{
	$file = str_replace(' ', '', strtolower(trim($name))) . '.gif';
	if ($animated && is_file(BASE . 'images/monsters/animated/' . $file)) {
		return 'images/monsters/animated/' . rawurlencode($file);
	}
	foreach ([strtolower(trim($name)) . '.gif', $file] as $still) {
		if (is_file(BASE . 'images/monsters/' . $still)) {
			return 'images/monsters/' . rawurlencode($still);
		}
	}
	$item = (int)($look['typeEx'] ?? $look['looktypeEx'] ?? 0);
	// an item icon of a few hundred bytes is an empty (invisible) object
	if ($item > 0 && is_file(BASE . 'images/items/' . $item . '.png') && filesize(BASE . 'images/items/' . $item . '.png') > 200) {
		return 'images/items/' . $item . '.png';
	}
	$type = (int)($look['type'] ?? $look['looktype'] ?? 0);
	if ($type > 0) {
		$v = static fn(string $k): int => (int)($look[$k] ?? $look['look' . $k] ?? 0);
		return ltrim(tibiaot_outfit_url($type, $v('addons'), $v('head'), $v('body'), $v('legs'), $v('feet')), '/');
	}
	return 'images/lunaris/moon-full.svg';
}

/**
 * The address of an outfit's (or a mount's: its look id) picture, for every page that shows one. Ours, animated, drawn
 * from the game client (plugins/lunaris-site/lib/Outfit.php): the drawn file once it exists, else /outfit, which draws
 * it. If the setting core.outfit_images_url names another service, that one (MyAAC's way). $trim: only the figure
 * (for icons), not the whole 64x64 picture the templates place by its corner.
 */
function tibiaot_outfit_url(int $type, int $addons = 0, int $head = 0, int $body = 0, int $legs = 0, int $feet = 0, bool $trim = false, int $mount = 0, array $mountColors = []): string
{
	$service = (string)setting('core.outfit_images_url');
	// $mount: a mount's look id (mounts.xml clientid), drawn under the outfit like the client shows a rider; its colours
	// [head, body, legs, feet] for the few mounts that have them (polish chat, the character page)
	$look = [$type, $addons, $head, $body, $legs, $feet];
	if ($mount > 0) {
		$look = array_merge($look, [$mount], array_map('intval', array_pad(array_slice($mountColors, 0, 4), 4, 0)));
	}
	if ($service !== '' && !preg_match('#(^|/)outfit$#', rtrim((string)parse_url($service, PHP_URL_PATH), '/'))) {
		return $service . '?' . http_build_query(['id' => $type, 'addons' => $addons, 'head' => $head, 'body' => $body, 'legs' => $legs, 'feet' => $feet] + ($mount > 0 ? ['mount' => $mount] : []));
	}
	require_once PLUGINS . 'lunaris-site/lib/Outfit.php';
	return \LunarisSite\Outfit::url(array_map('intval', $look), $trim);
}

/**
 * Title Case for labels built from data (item and creature names, rewards): "the lion of war outfit with both addons" ->
 * "The Lion of War Outfit with Both Addons". Small words (articles, short prepositions, and/or) stay lower case except
 * first and last; a word that already has a capital (VIP, McDonald) is kept. Owner, 2026-10-02: labels in Title Case.
 */
function tibiaot_title(string $text): string
{
	static $small = ['a', 'an', 'and', 'as', 'at', 'but', 'by', 'for', 'from', 'in', 'into', 'nor', 'of', 'on', 'or', 'per', 'the', 'to', 'via', 'with'];
	$words = preg_split('/(\s+)/u', trim($text), -1, PREG_SPLIT_DELIM_CAPTURE);
	$last = count($words) - 1;
	foreach ($words as $i => $word) {
		if ($i % 2 === 1 || $word === '' || preg_match('/\p{Lu}/u', $word)) {
			continue;
		}
		if ($i !== 0 && $i !== $last && in_array(mb_strtolower($word), $small, true)) {
			continue;
		}
		$words[$i] = mb_strtoupper(mb_substr($word, 0, 1)) . mb_substr($word, 1);
	}
	return implode('', $words);
}

/**
 * A mail that could not be sent, in plain words for the player (wording review W-16f): MyAAC's "For Admin: More info
 * can be found in system/logs/mailer-error.log" showed players a file path; the log keeps the details for staff.
 * $first: the sentence before "Please try again later", e.g. "We could not send the e-mail right now, so your account
 * was not made." HTML (the support e-mail as a link): for error() and the pages' own message lines.
 */
function tibiaot_mail_failed(string $first = 'We could not send the e-mail right now.'): string
{
	return tibiaot_try_again_later($first);
}

/**
 * "<$first> Please try again later, or write to <the support e-mail>." (HTML): for something that failed on our side,
 * without showing players technical details (they go to a log for staff).
 */
function tibiaot_try_again_later(string $first): string
{
	$contact = class_exists(\LunarisSite\Contact::class) ? \LunarisSite\Contact::emailHtml() : 'our support e-mail';
	return $first . ' Please try again later, or write to ' . $contact . '.';
}

/**
 * Staff-like and vulgar names (owner, 2026-10-04; plugins/lunaris-site/lib/NameFilter.php): the message for a name a
 * player may not use, or null. Called where players choose names: Validator::newCharacterName (the sign-up, Create
 * Character, the live check, renames), guilds/create.php, Validator::rankName and guildNick. Admin accounts never get
 * here (MyAAC skips the name rules for them). Without the plugin every name passes.
 */
function tibiaot_name_filter(string $name): ?string
{
	$lib = PLUGINS . 'lunaris-site/lib/NameFilter.php';
	if (!is_file($lib)) {
		return null;
	}
	require_once $lib;
	return \LunarisSite\NameFilter::check($name);
}

/**
 * Whether another account than $accountId already uses this e-mail address (owner, 2026-10-04: tell players clearly when
 * a name is taken; the e-mail address is the account's login, so two accounts must never share one). MySQL compares
 * without regard to capitals. The database has no unique key on it: the sign-up and Change E-mail check it.
 */
function tibiaot_email_taken(string $email, int $accountId = 0): bool
{
	if (!setting('core.account_mail_unique') && !config('account_login_by_email')) {
		return false;
	}
	$other = new OTS_Account();
	$other->findByEMail($email);
	return $other->isLoaded() && (int)$other->getId() !== $accountId;
}

/**
 * A fingerprint of a whole table row (Astra review 03, round 3, A-07): the admin's account and player editors put it in
 * their form (as tibiaot_row) and refuse a save when the row has changed since. A form left open wrote back every value it
 * showed, so Lunari bought or spent meanwhile, a bank withdrawn or experience gained in the game were undone. '' when there
 * is no such row.
 */
function tibiaot_row_fingerprint(string $table, int $id): string
{
	global $db;
	$st = $db->prepare('SELECT * FROM `' . str_replace('`', '', $table) . '` WHERE `id` = ?');
	$st->execute([$id]);
	$row = $st->fetch(PDO::FETCH_ASSOC);
	return $row ? sha1(serialize($row)) : '';
}

/** Whether an admin editor's form is as new as the row it saves (A-07); echo_error() (no save) when it is not. */
function tibiaot_admin_form_current(string $table, int $id): bool
{
	$sent = $_POST['tibiaot_row'] ?? '';
	if (is_string($sent) && $sent !== '' && hash_equals(tibiaot_row_fingerprint($table, $id), $sent)) {
		return true;
	}
	echo_error('This ' . ($table === 'players' ? 'character' : 'account') . ' changed after this page was opened (in the game, by a payment or another edit), so nothing was saved. Reload the page and make your change again.');
	return false;
}

/** How long a password-reset link works (Astra review 03, A-04; the e-mail says so: mail.account.lost.code.html.twig). */
const TIBIAOT_RESET_CODE_HOURS = 24;

/**
 * Whether $code is the account's password-reset code and young enough: sent (accounts.email_code_time, set by
 * lost/email/send-code.php) at most TIBIAOT_RESET_CODE_HOURS ago. MyAAC's codes worked for ever. The code and its time in
 * one read (Astra review 03, round 3, A-04: read apart, an old code could pass with the time of a new one sent between
 * the two reads). For lost/check-code.php, which shows the new-password form; the reset itself takes the code with
 * tibiaot_take_reset_code().
 */
function tibiaot_reset_code_valid(int $accountId, string $code): bool
{
	global $db;
	if ($code === '') {
		return false;
	}
	$st = $db->prepare('SELECT `email_code`, `email_code_time` FROM `accounts` WHERE `id` = ?');
	$st->execute([$accountId]);
	$row = $st->fetch(PDO::FETCH_ASSOC);
	return $row !== false && (string)$row['email_code'] !== '' && hash_equals((string)$row['email_code'], $code)
		&& (int)$row['email_code_time'] > 0 && time() - (int)$row['email_code_time'] <= TIBIAOT_RESET_CODE_HOURS * 3600;
}

/**
 * Uses the password-reset code up for the one request that sets the new password (Astra review 03, round 3, A-04): one
 * conditional update on the code and its age, so a second request with the same code, or a code replaced, ended or run
 * out meanwhile, gets false and sets nothing.
 */
function tibiaot_take_reset_code(int $accountId, string $code): bool
{
	global $db;
	if ($code === '') {
		return false;
	}
	$st = $db->prepare("UPDATE `accounts` SET `email_code` = '' WHERE `id` = ? AND BINARY `email_code` = ? AND `email_code_time` > 0 AND `email_code_time` >= ?");
	$st->execute([$accountId, $code, time() - TIBIAOT_RESET_CODE_HOURS * 3600]);
	return $st->rowCount() === 1;
}

/**
 * Stores a new password-reset code with its send time, only while the account's e-mail address is still $email, the one
 * the code is about to be mailed to (Astra review 03, round 2, A-04), and only when no other e-mail went out within the
 * wait (core.mail_lost_account_interval), which it starts in the same update (round 3, A-13). lost/email/send-code.php
 * calls it before the e-mail goes out: stored after a slow e-mail, a code outlived a new address confirmed meanwhile
 * (Change E-mail ends unused codes); with the wait set only after the e-mail, requests sent at once all passed it and
 * each mailed a code. False when the address changed or the wait is running.
 */
function tibiaot_store_reset_code(int $accountId, string $email, string $code): bool
{
	global $db;
	$now = time();
	$st = $db->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ?, `email_next` = ? WHERE `id` = ? AND `email` = ? AND `email_next` < ?');
	$st->execute([$code, $now, $now + (int)setting('core.mail_lost_account_interval'), $accountId, $email, $now]);
	return $st->rowCount() === 1;
}

/**
 * The reset code an e-mail could not take ends, with a minute's wait before the next try (Astra review 03, round 3,
 * A-13): only that code, so another request's code, already mailed, keeps working.
 */
function tibiaot_drop_reset_code(int $accountId, string $code): void
{
	global $db;
	$db->prepare("UPDATE `accounts` SET `email_code` = '', `email_next` = ? WHERE `id` = ? AND BINARY `email_code` = ?")->execute([time() + 60, $accountId, $code]);
}

/**
 * An unused password-reset link stops working (Astra review 03, A-04): after every new password
 * (tibiaot_end_game_logins) and a changed e-mail address (Change E-mail, the admin's account editor), so a link someone
 * saw in a mailbox can't set the password later. Never stops the change.
 */
function tibiaot_end_reset_code(int $accountId): void
{
	global $db;
	try {
		$db->prepare("UPDATE `accounts` SET `email_code` = '' WHERE `id` = ?")->execute([$accountId]);
	} catch (\Throwable $e) {
		log_append('error.log', 'tibiaot_end_reset_code: ' . $e->getMessage());
	}
}

/**
 * A new password ends every remembered device and every game login session of the account (client launch chat's
 * request, 2026-10-04: lunaris-site lib/GameLogins.php), and an unused password-reset link (tibiaot_end_reset_code).
 * Called right after MyAAC saves a new password: change password, both lost-account resets and the admin panel. Never
 * stops the change. True when they all ended; false (also without the plugin: the game logins stay) and the page says
 * where to finish it (Astra review 04, round 2, A-09).
 */
function tibiaot_end_game_logins(int $accountId, string $where): bool
{
	tibiaot_end_reset_code($accountId);
	$lib = PLUGINS . 'lunaris-site/lib/GameLogins.php';
	if (!is_file($lib)) {
		return false;
	}
	require_once $lib;
	return \LunarisSite\GameLogins::endAfterPasswordChange($accountId, $where);
}

/** The line a password page shows when tibiaot_end_game_logins() returned false (lunaris-site's words, if it is there). */
function tibiaot_game_logins_not_ended(bool $loggedIn): string
{
	if (class_exists(\LunarisSite\GameLogins::class)) {
		return \LunarisSite\GameLogins::notEndedText($loggedIn);
	}
	return 'We could not log out every game login just now.';
}

/**
 * A line in the account's history (MyAAC's logAction) that never stops the page (Astra review 04, round 3, A-15): the
 * password pages, Log Out Everywhere and the recovery key write it after their change, and a database error in that one
 * insert ended the page before it said what it had to (that some game logins could not be logged out; the recovery key,
 * shown only once). The line is then left out, and the error log says so. Inside a database transaction the error goes
 * on (a deadlock there rolls back the caller's own work, which must not carry on as if it were done).
 */
function tibiaot_log_action(OTS_Account $account, string $action): void
{
	global $db;
	try {
		$account->logAction($action);
	} catch (\PDOException $e) {
		if ($db instanceof \PDO && $db->inTransaction()) {
			throw $e;
		}
		try {
			log_append('error.log', 'account ' . (int)$account->getId() . ': its history line was left out (database error ' . ($e->errorInfo[1] ?? $e->getCode()) . ')');
		} catch (\Throwable) {
			// (the error log can't be written either: the page still goes on)
		}
	}
}

/**
 * A killer in a death list (the reward wall chat, 2026-10-08; owner D98 (3)), as tibia.com names a player's summon:
 * "a fire elemental of <Master>" (player_deaths.killed_by_summon / mostdamage_by_summon, written by the game's death
 * script); a player as a link, a creature with its article, Canary's "field item" as "a field". HTML, escaped here.
 */
function tibiaot_death_killer(string $name, bool $isPlayer, string $summon = ''): string
{
	if ($isPlayer) {
		$link = getPlayerLink($name);
		return $summon !== '' ? htmlspecialchars($summon) . ' of ' . $link : $link;
	}
	return $name === 'field item' ? 'a field' : htmlspecialchars($name);
}
