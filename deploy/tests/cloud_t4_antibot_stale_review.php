<?php
// Cloud T4-01 (2026-10-17): Admin > Anti-Bot saves a review only for the flag the GM saw. The review form was shown
// with a flag at "watch" (level 1); the game raised it to "review" (level 2) before the GM pressed Save; the page then
// stored the GM's "False alarm" with `reviewed_level` = the new level, and the game reopens a false alarm only at a
// higher level than that (or after 7 days): the review-level evidence was closed unseen.
// Runs the real page (website/plugins/lunaris-gm/admin-pages/antibot.php) with the PHP CLI on a SQLite stand-in
// built from the game's own tables (data/libs/systems/anti_bot.lua): no web server, no MariaDB.
//   php deploy/tests/cloud_t4_antibot_stale_review.php [antibot.php to test]
//   (or CLOUD_T4_ANTIBOT_PAGE=<path>); base: git show 1ce50bcf:website/plugins/lunaris-gm/admin-pages/antibot.php

require __DIR__ . '/cloud_t4_lib.php';

$page = cloud_t4_path(1, 'CLOUD_T4_ANTIBOT_PAGE', 'website/plugins/lunaris-gm/admin-pages/antibot.php');
$root = cloud_t4_root();

define('MYAAC', true);
define('PLUGINS', $root . '/website/plugins/');
define('ADMIN_URL', 'http://localhost/admin/');

function csrfProtect(): void
{
}
function csrf(bool $return = false): string
{
	return '<input type="hidden" name="csrf_token" value="t"/>';
}
function configLua(string $key)
{
	return $key === 'globalServerSaveTime' ? '06:00' : null;
}
function config(string $key)
{
	return $key === 'vocations' ? [0 => 'None', 4 => 'Knight'] : null;
}
require $root . '/website/system/functions_custom.php'; // the site's shared helpers (tibiaot_server_day)
class OTS_Account
{
	public function __construct(private int $id)
	{
	}
	public function getId(): int
	{
		return $this->id;
	}
}

// (the cloud steward for T4, 2026-10-20: a hook runs a statement of "another GM" just before the page's own write)
$db = new class extends CloudT4Db {
	/** @var callable|null */
	public $beforeClear = null;

	public function prepare(string $query, array $options = []): PDOStatement|false
	{
		if ($this->beforeClear !== null && str_contains($query, "SET `status` = 'cleared'")) {
			($this->beforeClear)();
			$this->beforeClear = null;
		}
		return parent::prepare($query, $options);
	}
};
$db->tablesFrom($root . '/deploy/server-overrides/data/libs/systems/anti_bot.lua');
$db->tablesFrom($root . '/website/plugins/lunaris-gm/lib/Gm.php'); // the GM audit log
$db->exec('CREATE TABLE `players` (`id` INT, `name` VARCHAR(255), `level` INT, `vocation` INT, `account_id` INT, `lastlogin` INT, `lastip` INT, `group_id` INT)');
$db->exec('CREATE TABLE `players_online` (`player_id` INT)');
$db->exec('CREATE TABLE `account_bans` (`account_id` INT, `reason` VARCHAR(255), `banned_at` INT, `expires_at` INT)');
$db->exec('CREATE TABLE `lunaris_economy_daily` (`day` DATE, `created_at` INT)');
$db->exec('CREATE TABLE `lunaris_economy_holders` (`day` DATE, `player_id` INT, `gold` INT, `bank` INT, `depot` INT, `carried` INT, `houses` INT, `market` INT, `inbox` INT, `rewards` INT)');
$db->exec("INSERT INTO `players` VALUES (15, 'Bot Tester Two', 120, 4, 7, 0, 16777343, 1)");
$now = time();
$db->exec("INSERT INTO `lunaris_bot_flags` (`id`, `kind`, `player_id`, `account_id`, `level`, `status`, `reason`, `details`, `first_at`, `last_at`) VALUES (1, 'hunting', 15, 7, 1, 'open', '9 hours of hunting without a break', 'seen at 1,2,7', $now - 600, $now - 600)");

/** One request to the page as the admin (account 1): the page's HTML. */
function view(string $page, array $get, ?array $post): string
{
	global $db;
	$_GET = $get;
	$_POST = $post ?? [];
	$_SERVER['REQUEST_METHOD'] = $post === null ? 'GET' : 'POST';
	$account_logged = new OTS_Account(1);
	ob_start();
	require $page;
	return (string)ob_get_clean();
}

/** The review form the page shows for a flag, as the browser would send it (status and note chosen by the GM). */
function reviewForm(string $html, int $flagId, string $status, string $note): array
{
	if (!preg_match('#<form[^>]*>(?:(?!</form>).)*name="flag" value="' . $flagId . '"(?:(?!</form>).)*</form>#s', $html, $m)) {
		return [];
	}
	$form = [];
	preg_match_all('#<input type="hidden" name="(\w+)" value="([^"]*)"/>#', $m[0], $inputs, PREG_SET_ORDER);
	foreach ($inputs as [, $name, $value]) {
		$form[$name] = html_entity_decode($value);
	}
	return $form + ['status' => $status, 'note' => $note];
}

$flag = static fn() => $db->query('SELECT `level`, `status`, `reviewed_level`, `reviewed_by`, `note` FROM `lunaris_bot_flags` WHERE `id` = 1')->fetch();

// 1. the GM opens the character: the flag is at "watch"
$html = view($page, ['player' => '15'], null);
cloud_t4_check(str_contains($html, '9 hours of hunting without a break') && str_contains($html, 'badge-warning">Watch'), 'the GM sees the flag at "watch" (level 1)');
$form = reviewForm($html, 1, 'cleared', 'Plays by hand');
cloud_t4_check(($form['action'] ?? '') === 'review', 'the page shows the flag\'s review form');

// 2. the game raises it to "review" (AntiBot.raise: level = math.max(level, oldLevel), the staff are told)
$db->exec("UPDATE `lunaris_bot_flags` SET `level` = 2, `hits` = `hits` + 1, `reason` = '13 hours of hunting without a break', `last_at` = $now WHERE `id` = 1");

// 3. the GM, still on the page from step 1, saves "False alarm"
$html = view($page, [], $form);
$row = $flag();
cloud_t4_check($row['status'] === 'open' && (int)$row['reviewed_by'] === 0,
	'a review from a page shown before the flag was raised is not saved (status ' . $row['status'] . ', reviewed at level ' . $row['reviewed_level'] . ')');
cloud_t4_check(str_contains($html, 'changed since the page was shown'), 'the GM is told to look again');
cloud_t4_check((int)$db->query('SELECT COUNT(*) FROM `myaac_lunaris_gm_audit`')->fetchColumn() === 0
	&& (int)$db->query("SELECT COUNT(*) FROM `lunaris_bot_flag_log` WHERE `text` LIKE 'Reviewed%'")->fetchColumn() === 0, 'no audit line and no history line for the refused review');

// 4. the GM looks again (the form now shows level 2) and saves: the review counts at the level seen
$form = reviewForm($html, 1, 'cleared', 'Watched him 20 minutes: plays by hand');
$html = view($page, [], $form);
$row = $flag();
cloud_t4_check($row['status'] === 'cleared' && (int)$row['reviewed_level'] === 2 && (int)$row['reviewed_by'] === 1 && $row['note'] === 'Watched him 20 minutes: plays by hand',
	'a review of the flag as it is now is saved (cleared at level 2 by account 1)');
cloud_t4_check(str_contains($html, 'Saved: False alarm.'), 'the page says it was saved');
cloud_t4_check((int)$db->query("SELECT COUNT(*) FROM `lunaris_bot_flag_log` WHERE `text` LIKE 'Reviewed by account 1: False alarm%'")->fetchColumn() === 1
	&& (int)$db->query("SELECT COUNT(*) FROM `myaac_lunaris_gm_audit` WHERE `action` = 'review flag'")->fetchColumn() === 1, 'one history line and one audit line');

// 4b. a double click: the same form sent again (the cloud steward's adversarial review): saved once, no warning
$html = view($page, [], $form);
cloud_t4_check(str_contains($html, 'Saved: False alarm.') && !str_contains($html, 'changed since the page was shown')
	&& (int)$db->query("SELECT COUNT(*) FROM `myaac_lunaris_gm_audit` WHERE `action` = 'review flag'")->fetchColumn() === 1
	&& (int)$db->query("SELECT COUNT(*) FROM `lunaris_bot_flag_log` WHERE `text` LIKE 'Reviewed%'")->fetchColumn() === 1, 'the same form sent twice (a double click) is saved once: no warning, no second history or audit line');

// 5. a request without the level (a hand-made one, or deploy/tests/p3_antibot_page.php) is saved as before
$html = view($page, [], ['action' => 'review', 'flag' => '1', 'status' => 'watching', 'note' => 'again', 'csrf_token' => 't']);
cloud_t4_check($flag()['status'] === 'watching' && str_contains($html, 'Saved: Keep watching.'), 'a review without the level shown is saved as before');

// 6. a false alarm the game reopens at the same level (after reopenDays, anti_bot.lua 227) while a page shows it
$db->exec("UPDATE `lunaris_bot_flags` SET `status` = 'cleared', `level` = 1, `reviewed_level` = 1 WHERE `id` = 1");
$html = view($page, ['player' => '15'], null);
$form = reviewForm($html, 1, 'banned', 'from an old page');
$db->exec("UPDATE `lunaris_bot_flags` SET `status` = 'open', `reason` = '15 hours in a server day', `last_at` = $now WHERE `id` = 1");
$html = view($page, [], $form);
cloud_t4_check($flag()['status'] === 'open' && str_contains($html, 'changed since the page was shown'), 'a flag reopened at the same level since the page was shown is not closed unseen (status ' . $flag()['status'] . ')');

// 7. a flag gone meanwhile is unknown, not "changed"
$html = view($page, [], ['action' => 'review', 'flag' => '99', 'status' => 'cleared', 'level' => '1', 'seen_status' => 'open', 'note' => '', 'csrf_token' => 't']);
cloud_t4_check(str_contains($html, 'Unknown flag or review.'), 'a flag that is not there is unknown');

// 8. an unknown status or flag is still refused
$html = view($page, [], ['action' => 'review', 'flag' => '1', 'status' => 'deleted', 'level' => '2', 'note' => '', 'csrf_token' => 't']);
cloud_t4_check($flag()['status'] === 'open' && str_contains($html, 'Unknown flag or review.'), 'an unknown review is refused');

// 9. (the cloud steward's adversarial review) a malformed level or status shown, one of the two alone, or a field sent
// as an array is refused: never saved unguarded, no PHP warning
$warnings = [];
set_error_handler(static function (int $no, string $message) use (&$warnings): bool {
	// (only what an array in a field causes: the page also reads the game's anti_bot.lua by the server's path, not here)
	if (str_contains($message, 'Array')) {
		$warnings[] = $message;
	}
	return true;
});
$bad = [
	'level "abc"' => ['flag' => '1', 'status' => 'cleared', 'level' => 'abc', 'seen_status' => 'open'],
	'seen_status "nonsense"' => ['flag' => '1', 'status' => 'cleared', 'level' => '1', 'seen_status' => 'nonsense'],
	'level[]' => ['flag' => '1', 'status' => 'cleared', 'level' => ['1'], 'seen_status' => 'open'],
	'the level alone' => ['flag' => '1', 'status' => 'cleared', 'level' => '1'],
	'flag[]' => ['flag' => ['1'], 'status' => 'cleared', 'level' => '1', 'seen_status' => 'open'],
	'status[]' => ['flag' => '1', 'status' => ['cleared'], 'level' => '1', 'seen_status' => 'open'],
];
foreach ($bad as $what => $fields) {
	$html = view($page, [], ['action' => 'review', 'note' => 'bad', 'csrf_token' => 't'] + $fields);
	cloud_t4_check($flag()['status'] === 'open' && str_contains($html, 'Unknown flag or review.'), "a review with $what is refused (status " . $flag()['status'] . ')');
}
$html = view($page, [], ['action' => 'review', 'flag' => '1', 'status' => 'watching', 'level' => '1', 'seen_status' => 'open', 'note' => ['x'], 'csrf_token' => 't']);
cloud_t4_check($flag()['status'] === 'watching' && $flag()['note'] === '', 'a note sent as an array is an empty note');
restore_error_handler();
cloud_t4_check($warnings === [], 'no PHP warning for any of them (' . (implode('; ', array_unique($warnings)) ?: 'none') . ')');

// 10. marking a home IP clears its open multiclient flags, but not one another GM banned since the page read them
$db->exec("INSERT INTO `lunaris_bot_flags` (`id`, `kind`, `player_id`, `account_id`, `ip_key`, `level`, `status`, `reason`, `first_at`, `last_at`) VALUES (2, 'multiclient', 0, 0, " . (int)\LunarisGm\Gm::ipNumber('10.0.0.7') . ", 2, 'open', '4 characters from one IP', $now - 600, $now - 600)");
$db->beforeClear = static fn() => $db->exec("UPDATE `lunaris_bot_flags` SET `status` = 'banned', `reviewed_by` = 2 WHERE `id` = 2");
$html = view($page, [], ['action' => 'shared', 'ip' => '10.0.0.7', 'max' => '4', 'note' => 'A family of four', 'csrf_token' => 't']);
$row2 = $db->query('SELECT `status` FROM `lunaris_bot_flags` WHERE `id` = 2')->fetch();
cloud_t4_check($row2['status'] === 'banned' && (int)$db->query("SELECT COUNT(*) FROM `lunaris_bot_flag_log` WHERE `flag_id` = 2 AND `text` LIKE 'Marked%'")->fetchColumn() === 0,
	'a home mark leaves a flag another GM banned meanwhile as banned, with no history line (status ' . $row2['status'] . ')');

cloud_t4_done('cloud_t4_antibot_stale_review');
