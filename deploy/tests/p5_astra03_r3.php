<?php
// Astra review 03, round 3 (deploy/reviews/astra/03-website-accounts-verdicts-r3.md): one section per finding. Needs the
// website (http://127.0.0.1:8080, PHP's built-in server with setup/php-router.php) and its database, like p5_astra03.php.
// It logs in with Bot Tester 6's account (@bot6; no other website test runs with it at the same time). PHP's built-in
// server answers one request at a time, so "the other request" is always a second database connection here: it changes
// the row (as the game, a payment or another session would) or holds it with a lock, so a page is caught exactly
// between reading and writing. Every row the test touches is put back at the end, even when a check fails; test
// characters, guilds and files are removed. Let it finish: a run stopped from outside can't clean up (the next run
// starts by putting Bot Tester 6's account back as the seed file makes it and removing what such a run left).
//   tools\php\php.exe deploy\tests\p5_astra03_r3.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

// Helper mode, run by the test itself in a separate PHP process that loads MyAAC:
//   --helper drop-code <account id> <code>
if (($argv[1] ?? '') === '--helper') {
	chdir($root . '/website');
	define('SERVER_URL', 'http://localhost:8080');
	define('BASE_URL', SERVER_URL . '/');
	define('ADMIN_URL', BASE_URL . 'admin/');
	require 'common.php';
	require SYSTEM . 'functions.php';
	require SYSTEM . 'init.php';
	switch ($argv[2] ?? '') {
		case 'drop-code':
			tibiaot_drop_reset_code((int)($argv[3] ?? 0), (string)($argv[4] ?? ''));
			echo 'done';
			break;
		case 'player-sleep': // <id> <bank>: loaded, serialized and restored, then saved; the game saves the level meanwhile
		case 'player-full': // <id> <bank>: written whole once (as an object without its read row), then saved again
		case 'player-setdata': // <id> <bank>: filled with setData() from its row, then saved
			$id = (int)($argv[3] ?? 0);
			$p = new OTS_Player();
			if ($argv[2] === 'player-setdata') {
				$p->setData($db->query("SELECT * FROM `players` WHERE `id` = $id")->fetch(PDO::FETCH_ASSOC));
			} else {
				$p->load($id);
			}
			if ($argv[2] === 'player-sleep') {
				$p = unserialize(serialize($p));
			} elseif ($argv[2] === 'player-full') {
				(new ReflectionProperty(OTS_Player::class, 'loaded'))->setValue($p, null);
				$p->save();
			}
			$db->exec("UPDATE `players` SET `level` = `level` + 1 WHERE `id` = $id"); // the game, after the load
			$p->setBalance((int)($argv[4] ?? 0));
			$p->save();
			echo 'done';
			break;
	}
	exit;
}

// --cache-unreadable <folder>: MyAAC's File cache alone (never the site's cache folder), with an entry that exists and has
// not expired but can't be read (a folder in its place: what a cache clear between the checks and the read leaves).
if (($argv[1] ?? '') === '--cache-unreadable') {
	if (!function_exists('ensureFolderExists')) {
		function ensureFolderExists($dir): void { if (!is_dir($dir)) { mkdir($dir, 0777, true); } }
		function ensureIndexExists($dir): void { $f = rtrim($dir, '/') . '/index.html'; if (!file_exists($f)) { touch($f); } }
	}
	require $root . '/website/system/src/Cache/File.php';
	$dir = rtrim((string)$argv[2], '/\\') . '/';
	$cache = new \MyAAC\Cache\File('gone_', $dir);
	$entry = $dir . 'gone_' . sha1('settings');
	@mkdir($entry);
	touch($entry, time() + 600);
	$value = 'untouched';
	$hit = $cache->fetch('settings', $value);
	echo json_encode(['hit' => $hit, 'value' => $value]);
	exit;
}

function helper(string $args): string
{
	return (string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --helper ' . $args . ' 2>&1');
}

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

final class Browser
{
	private string $jar;
	public int $status = 0;
	private $multi = null;
	private $pending = null;

	public function __construct()
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-astra03r3-' . getmypid() . '-' . bin2hex(random_bytes(3)) . '.txt';
		@unlink($this->jar);
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}

	private function handle(string $method, string $path, array $form)
	{
		$ch = curl_init(SITE . $path);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar,
			CURLOPT_FOLLOWLOCATION => false, CURLOPT_TIMEOUT => 90]);
		if ($method === 'POST') {
			curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
		}
		return $ch;
	}

	/** One request (redirects are not followed: the site's own links name localhost, not 127.0.0.1). */
	public function request(string $method, string $path, array $form = []): string
	{
		$ch = $this->handle($method, $path, $form);
		$body = (string)curl_exec($ch);
		$this->status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return $body;
	}

	/** Starts a request without waiting for its answer; pump() moves it on, finish() returns the page. */
	public function begin(string $method, string $path, array $form = []): void
	{
		$this->multi = curl_multi_init();
		$this->pending = $this->handle($method, $path, $form);
		curl_multi_add_handle($this->multi, $this->pending);
		$this->pump();
	}

	/** True while the started request runs. */
	public function pump(): bool
	{
		if ($this->multi === null) {
			return false;
		}
		curl_multi_exec($this->multi, $running);
		if ($running > 0) {
			curl_multi_select($this->multi, 0.05);
		}
		return $running > 0;
	}

	public function finish(float $timeout = 90.0): string
	{
		$end = microtime(true) + $timeout;
		while ($this->pump() && microtime(true) < $end) {
		}
		$body = (string)curl_multi_getcontent($this->pending);
		$this->status = (int)curl_getinfo($this->pending, CURLINFO_RESPONSE_CODE);
		curl_multi_remove_handle($this->multi, $this->pending);
		curl_close($this->pending);
		curl_multi_close($this->multi);
		$this->multi = $this->pending = null;
		return $body;
	}

	public function token(string $path = '/account/manage'): string
	{
		return preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->request('GET', $path), $m) ? $m[1] : '';
	}

	public function logIn(string $email, string $password): bool
	{
		$this->request('POST', '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $this->token()]);
		return str_contains($this->request('GET', '/account/manage'), 'Lunari and VIP');
	}
}

/**
 * The fields a browser sends for the form whose address contains $actionPart: inputs (checked boxes and radios only, no
 * disabled ones), the selected option of each select (else the first), textareas. Read with PHP's DOM, as a browser would.
 */
function formFields(string $html, string $actionPart): array
{
	$doc = new DOMDocument();
	libxml_use_internal_errors(true);
	$doc->loadHTML('<?xml encoding="utf-8"?>' . $html);
	libxml_clear_errors();
	$xp = new DOMXPath($doc);
	foreach ($xp->query('//form') as $form) {
		if (!str_contains(html_entity_decode($form->getAttribute('action')), $actionPart)) {
			continue;
		}
		$fields = [];
		foreach ($xp->query('.//input|.//select|.//textarea', $form) as $el) {
			$name = $el->getAttribute('name');
			if ($name === '' || $el->hasAttribute('disabled')) {
				continue;
			}
			$tag = strtolower($el->nodeName);
			if ($tag === 'input') {
				$type = strtolower($el->getAttribute('type') ?: 'text');
				if (in_array($type, ['submit', 'button', 'image', 'file', 'reset'], true) || (in_array($type, ['checkbox', 'radio'], true) && !$el->hasAttribute('checked'))) {
					continue;
				}
				$fields[$name] = $el->getAttribute('value');
			} elseif ($tag === 'select') {
				$value = null;
				foreach ($xp->query('.//option', $el) as $option) {
					$v = $option->hasAttribute('value') ? $option->getAttribute('value') : trim($option->textContent);
					if ($value === null || $option->hasAttribute('selected')) {
						$value = $v;
					}
					if ($option->hasAttribute('selected')) {
						break;
					}
				}
				$fields[$name] = (string)$value;
			} else {
				$fields[$name] = $el->textContent;
			}
		}
		return $fields;
	}
	return [];
}

// ---- the site's database, Bot Tester 6's account ----
$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
$connect = static fn(): PDO => new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306) . ';dbname=' . $site['database_name'] . ';charset=utf8mb4',
	(string)$site['database_user'], (string)$site['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$live = $connect();
$hold = $connect(); // the other request (or the game, or a payment)
unset($site);
preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$botPassword = $m[1] ?? '';
$idOf = static function (string $email) use ($live): int {
	$st = $live->prepare('SELECT `id` FROM `accounts` WHERE `email` = ?');
	$st->execute([$email]);
	return (int)$st->fetchColumn();
};
$bot = $idOf('@bot6');
$charId = (int)$live->query("SELECT `id` FROM `players` WHERE `account_id` = $bot ORDER BY `id` LIMIT 1")->fetchColumn();
$character = (string)$live->query("SELECT `name` FROM `players` WHERE `id` = $charId")->fetchColumn();
$leaderId = (int)$live->query('SELECT `id` FROM `players` WHERE `account_id` = ' . $idOf('@bot7') . ' ORDER BY `id` LIMIT 1')->fetchColumn();
if (!check($botPassword !== '' && $bot > 0 && $charId > 0 && $leaderId > 0, "Bot Tester 6's account (@bot6, $character) and a character of @bot7 exist")) {
	echo "$passed passed, $failed failed\n";
	exit(1);
}
// the whole account row goes back at the end; first the seed state if an interrupted run left it otherwise
$seeded = ['web_flags' => 0, 'password' => sha1($botPassword), 'email' => '@bot6', 'email_new' => '', 'email_new_time' => 0, 'email_code' => '', 'email_code_time' => 0, 'email_next' => 0, 'key' => ''];
$row = $live->query("SELECT * FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
if (array_intersect_key($row, $seeded) != $seeded) {
	echo "NOTE: Bot Tester 6's account was not as the seed file makes it (an interrupted run?): put back first\n";
	$live->prepare('UPDATE `accounts` SET `' . implode('` = ?, `', array_keys($seeded)) . "` = ? WHERE `id` = ?")->execute(array_merge(array_values($seeded), [$bot]));
	$row = $live->query("SELECT * FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
}
$accountRow = $row;
unset($accountRow['id']);
foreach ($live->query("SELECT `id` FROM `guilds` WHERE `name` LIKE 'Astra Probe %'")->fetchAll(PDO::FETCH_COLUMN) as $leftover) {
	foreach (['guild_invites', 'guild_membership', 'guild_ranks'] as $table) {
		$live->exec("DELETE FROM `$table` WHERE `guild_id` = " . (int)$leftover);
	}
	$live->exec('DELETE FROM `guilds` WHERE `id` = ' . (int)$leftover);
	echo "NOTE: removed a test guild an interrupted run left ($leftover)\n";
}
foreach ($live->query("SELECT `id` FROM `players` WHERE `account_id` = $bot AND `name` LIKE 'Astra Probe %'")->fetchAll(PDO::FETCH_COLUMN) as $leftover) {
	$live->exec('DELETE FROM `players` WHERE `id` = ' . (int)$leftover);
	echo "NOTE: removed a test character an interrupted run left ($leftover)\n";
}
$actionsBefore = (int)$live->query('SELECT COALESCE(MAX(`id`), 0) FROM `myaac_account_actions`')->fetchColumn();
$probes = []; // test characters
register_shutdown_function(static function () use ($live, $hold, $bot, $accountRow, $actionsBefore, &$probes): void {
	if ($hold->inTransaction()) {
		$hold->rollBack();
	}
	$hold->query('SELECT RELEASE_ALL_LOCKS()');
	$live->prepare('UPDATE `accounts` SET `' . implode('` = ?, `', array_keys($accountRow)) . "` = ? WHERE `id` = ?")->execute(array_merge(array_values($accountRow), [$bot]));
	$live->exec("DELETE FROM `myaac_account_actions` WHERE `account_id` = $bot AND `id` > $actionsBefore");
	foreach ($probes as $id) {
		$live->exec('DELETE FROM `players` WHERE `id` = ' . (int)$id);
	}
	foreach ($live->query("SELECT `id` FROM `players` WHERE `account_id` = $bot AND `name` LIKE 'Astra Probe %'")->fetchAll(PDO::FETCH_COLUMN) as $made) {
		$live->exec('DELETE FROM `players` WHERE `id` = ' . (int)$made); // made through the website
	}
	echo "Bot Tester 6's account put back; test characters removed.\n";
});
// names the name filter always takes (random letters can start with "gm" or hold a staff or vulgar word, then a creation
// is refused before it counts)
$random = static function (): string {
	$syllables = ['ba', 'be', 'bo', 'la', 'le', 'lo', 'ma', 'me', 'mo', 'ra', 're', 'ro', 'va', 've', 'vo'];
	$word = '';
	for ($i = 0; $i < 4; $i++) {
		$word .= $syllables[random_int(0, count($syllables) - 1)];
	}
	return ucfirst($word);
};
$copyColumns = (string)$live->query("SELECT GROUP_CONCAT(CONCAT('`', `COLUMN_NAME`, '`') ORDER BY `ORDINAL_POSITION`) FROM `information_schema`.`COLUMNS`
	WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'players' AND `COLUMN_NAME` NOT IN ('id', 'name')")->fetchColumn();
/** A copy of Bot Tester 6 (or $from) on its account with a name the website's pages take (letters and spaces); never online. */
$probe = static function (?PDO $on = null, ?int $from = null) use ($live, $charId, $copyColumns, $random, &$probes): array {
	$name = 'Astra Probe ' . $random();
	($on ?? $live)->prepare("INSERT INTO `players` (`name`, $copyColumns) SELECT ?, $copyColumns FROM `players` WHERE `id` = ?")->execute([$name, $from ?? $charId]);
	$id = (int)($on ?? $live)->lastInsertId();
	$probes[] = $id;
	return [$id, $name];
};

// compiled templates only (auto_reload is off); the data cache stays
foreach (glob("$root/website/system/cache/twig/*", GLOB_ONLYDIR) ?: [] as $dir) {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	}
	@rmdir($dir);
}

/** Waits until the page is held by the other connection (a statement starting with one of $statements) or done. */
$heldAt = static function (Browser $page, array $statements, float $timeout = 20.0) use ($live): bool {
	$end = microtime(true) + $timeout;
	while (microtime(true) < $end) {
		if (!$page->pump()) {
			return false;
		}
		foreach ($live->query("SELECT `INFO` FROM `information_schema`.`PROCESSLIST` WHERE `COMMAND` = 'Query' AND `INFO` IS NOT NULL AND `ID` <> CONNECTION_ID()")->fetchAll(PDO::FETCH_COLUMN) as $info) {
			foreach ($statements as $start) {
				if (stripos(ltrim((string)$info), $start) === 0) { // (Eloquent writes lower case)
					return true;
				}
			}
		}
		usleep(30000);
	}
	return false;
};

$admin = new Browser();
check($admin->logIn('@bot6', $botPassword), 'Bot Tester 6 logs in on the website');
$refusedText = 'changed after this page was opened';

// ---- A-07 (correction): an admin editor never saves from a form older than the row ----
$live->prepare('UPDATE `accounts` SET `web_flags` = 3 WHERE `id` = ?')->execute([$bot]); // Super Admin for this section
// (1) the player editor: the form shows a bank of 1,000,000; the player logs in, withdraws it and logs out; the owner then
// saves a comment from that form
[$pid, $pname] = $probe();
$live->exec("UPDATE `players` SET `balance` = 1000000, `comment` = '' WHERE `id` = $pid");
$editor = '/admin/?p=players&id=' . $pid;
$form = formFields($admin->request('GET', $editor), "p=players&id=$pid");
$live->exec("UPDATE `players` SET `balance` = 0, `experience` = `experience` + 1000 WHERE `id` = $pid"); // the game's save
$after = static fn(): array => $live->query("SELECT `balance`, `experience`, `comment` FROM `players` WHERE `id` = $pid")->fetch(PDO::FETCH_ASSOC);
$before = $after();
$page = $admin->request('POST', $editor, ['comment' => 'from the old form'] + $form);
$now = $after();
check(isset($form['tibiaot_row'], $form['balance']) && $form['balance'] === '1000000', "A-07: the player editor's form shows the bank (1,000,000) and carries the row's fingerprint");
check(str_contains($page, $refusedText) && (int)$now['balance'] === 0 && $now['experience'] === $before['experience'] && $now['comment'] === '',
	'A-07: saving from that form after the player played is refused: the bank stays 0, the experience gained stays (bank now ' . number_format((int)$now['balance']) . ')');
$form = formFields($admin->request('GET', $editor), "p=players&id=$pid");
$page = $admin->request('POST', $editor, ['comment' => 'from a fresh form'] + $form);
$now = $after();
check(!str_contains($page, $refusedText) && str_contains($page, 'Player saved at') && $now['comment'] === 'from a fresh form' && (int)$now['balance'] === 0,
	'A-07: a fresh form saves (the comment), and the bank stays as the game left it');
// (2) the account editor: Lunari bought while the form was open; the owner then saves a real-name change from that form
// (the editor checks the e-mail address, and the bots' "@bot6" is not one: a real-looking one for this part)
$live->prepare('UPDATE `accounts` SET `email` = ? WHERE `id` = ?')->execute(['astra03r3-' . bin2hex(random_bytes(3)) . '@example.com', $bot]);
$coins = static fn(): int => (int)$live->query("SELECT `coins` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
$editor = '/admin/?p=accounts&id=' . $bot;
$form = formFields($admin->request('GET', $editor), "p=accounts&id=$bot");
$shown = (int)($form['t_coins'] ?? -1);
$live->exec("UPDATE `accounts` SET `coins` = `coins` + 500 WHERE `id` = $bot"); // a payment arrives
$page = $admin->request('POST', $editor, ['rl_name' => 'Old Form'] + $form);
check(isset($form['tibiaot_row']) && $shown >= 0 && str_contains($page, $refusedText) && $coins() === $shown + 500,
	"A-07: the account editor refuses a save from a form older than a payment: the 500 Lunari stay ($shown shown, " . $coins() . ' now)');
$form = formFields($admin->request('GET', $editor), "p=accounts&id=$bot");
$page = $admin->request('POST', $editor, ['rl_name' => 'Fresh Form'] + $form);
$rl = (string)$live->query("SELECT `rlname` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
check(!str_contains($page, $refusedText) && str_contains($page, 'Account saved at') && $rl === 'Fresh Form' && $coins() === $shown + 500,
	'A-07: a fresh form saves (the real name) and leaves the Lunari as they are');
$form = formFields($admin->request('GET', $editor), "p=accounts&id=$bot");
$admin->request('POST', $editor, ['t_coins' => (string)($shown + 1234)] + $form);
check($coins() === $shown + 1234, 'A-07: Lunari the owner changes in the form are still written (' . $coins() . ')');
$live->prepare('UPDATE `accounts` SET `web_flags` = ?, `email` = ?, `coins` = ?, `rlname` = ? WHERE `id` = ?')
	->execute([(int)$accountRow['web_flags'], $accountRow['email'], (int)$accountRow['coins'], (string)$accountRow['rlname'], $bot]);
foreach ($probes as $i => $id) { // this section's test character
	$live->exec('DELETE FROM `players` WHERE `id` = ' . (int)$id);
	unset($probes[$i]);
}

// ---- A-12: two creations at once can't pass the account's limit ----
// The account has 9 characters; the other request (the second connection) is making the 10th: it holds the creation's
// lock, as every creation does now, with its row not yet committed. The page's creation (the 11th) must wait, then count
// 10 and refuse. Before, it counted 9 and made the 11th.
$limit = 10; // core.characters_per_account (MyAAC's default; this site keeps it)
$count = static fn(): int => (int)$live->query("SELECT COUNT(*) FROM `players` WHERE `account_id` = $bot")->fetchColumn();
while ($count() < $limit - 1) {
	$probe();
}
$createPage = $admin->request('GET', '/account/characters/create');
$radio = static fn(string $name): string => preg_match('/name="' . $name . '" id="' . $name . '\d+" value="(\d+)"/', $createPage, $r) ? $r[1] : '';
$fields = ['save' => '1', 'name' => 'Astra Probe ' . $random(), 'sex' => $radio('sex'), 'vocation' => $radio('vocation'), 'town' => $radio('town'), 'csrf_token' => $admin->token()];
$hold->query("SELECT GET_LOCK('tibiaot_create_character_$bot', 10)");
$hold->beginTransaction();
$probe($hold); // the other creation's row, not yet committed
$admin->begin('POST', '/account/characters/create', $fields);
$held = $heldAt($admin, ['SELECT GET_LOCK']);
$hold->commit();
$hold->query("SELECT RELEASE_LOCK('tibiaot_create_character_$bot')");
$page = $admin->finish();
$total = $count();
check($fields['vocation'] !== '' && $fields['town'] !== '' && $fields['sex'] !== '', "A-12: the creation form's choices (sex {$fields['sex']}, vocation {$fields['vocation']}, town {$fields['town']})");
check($total === $limit && str_contains($page, 'Your account has as many characters as it can have') && !str_contains($page, 'Character Created'),
	"A-12: a creation sent while another is being made waits for it, counts $limit and refuses (" . ($held ? 'it waited' : 'it did not wait') . "; $total characters)");
foreach ($probes as $i => $id) {
	$live->exec('DELETE FROM `players` WHERE `id` = ' . (int)$id);
	unset($probes[$i]);
}
$admin->request('POST', '/account/characters/create', ['name' => 'Astra Probe ' . $random()] + $fields);
$made = (int)$live->query("SELECT COUNT(*) FROM `players` WHERE `account_id` = $bot AND `name` LIKE 'Astra Probe %'")->fetchColumn();
check($made === 1 && $count() === 2, 'A-12: with room on the account, a creation still works (and the lock is free again)');
$live->exec("DELETE FROM `players` WHERE `account_id` = $bot AND `name` LIKE 'Astra Probe %'");

// ---- A-10: a player's guild cleanup touches only guilds the player's own characters founded ----
// Two guilds whose leader is not in them (as while a guild is being founded): one of another account's character, one
// of the player's own. (Only the owner's cleanup goes through every guild; not run here: it is site-wide.)
[$foreignOwner] = $probe(null, $leaderId);
[$ownOwner] = $probe();
$brokenGuild = static function (int $owner) use ($live, $random): int {
	$live->prepare('INSERT INTO `guilds` (`name`, `ownerid`, `creationdata`) VALUES (?, ?, ?)')->execute(['Astra Probe ' . $random(), $owner, time()]);
	return (int)$live->lastInsertId();
};
$foreignGuild = $brokenGuild($foreignOwner);
$ownGuild = $brokenGuild($ownOwner);
register_shutdown_function(static function () use ($live, $foreignGuild, $ownGuild): void {
	foreach ([$foreignGuild, $ownGuild] as $gid) {
		foreach (['guild_invites', 'guild_membership', 'guild_ranks'] as $table) {
			$live->exec("DELETE FROM `$table` WHERE `guild_id` = $gid");
		}
		$live->exec("DELETE FROM `guilds` WHERE `id` = $gid");
	}
});
$guildExists = static fn(int $gid): bool => (bool)$live->query("SELECT 1 FROM `guilds` WHERE `id` = $gid")->fetchColumn();
$page = $admin->request('GET', '/guilds?action=cleanup_guilds'); // Bot Tester 6, a player
check($guildExists($foreignGuild), "A-10: a player's guild cleanup leaves another account's guild alone (its leader not in it, as while it is being founded)");
check(!$guildExists($ownGuild) && str_contains($page, 'Deleted guilds'), "A-10: ... and still removes a broken guild of the player's own character");

// ---- A-13: reset e-mails sent at once: one goes out, the others wait; a failed one ends only its own code ----
// The other request (second connection) has just started the wait and stored its code, mailed or on its way; the page's
// request, sent at the same moment, passed the first wait check before that and must now give way.
$codeRow = static fn(): array => $live->query("SELECT `email_code`, `email_next` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
$live->prepare("UPDATE `accounts` SET `email` = '@bot6', `email_code` = '', `email_code_time` = 0, `email_next` = 0 WHERE `id` = ?")->execute([$bot]);
$guest = new Browser();
$token = $guest->token();
$other = bin2hex(random_bytes(15));
$hold->beginTransaction();
$hold->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ?, `email_next` = ? WHERE `id` = ?')->execute([$other, time(), time() + 600, $bot]);
$guest->begin('POST', '/account/lost/email/send-code', ['nick' => $character, 'email' => '@bot6', 'csrf_token' => $token]);
$held = $heldAt($guest, ['UPDATE `accounts` SET `email_code`']); // the page's own statement (the game updates accounts too)
$hold->commit();
$page = $guest->finish();
$now = $codeRow();
check($now['email_code'] === $other && str_contains($page, 'We already sent an e-mail'),
	'A-13: a reset request sent at the same time as another waits its turn: the other code stays, no second e-mail (' . ($held ? 'it waited' : 'it did not wait') . ($now['email_code'] === $other ? '' : '; the code was ' . ($now['email_code'] === '' ? 'ended' : 'replaced')) . ')');
$out = trim(helper("drop-code $bot " . bin2hex(random_bytes(15))));
check($out === 'done' && $codeRow()['email_code'] === $other, "A-13: a failed e-mail's clean-up leaves another request's code alone");
$out = trim(helper("drop-code $bot $other"));
$now = $codeRow();
check($out === 'done' && $now['email_code'] === '' && (int)$now['email_next'] > time() && (int)$now['email_next'] <= time() + 61, '... and ends its own code, with a minute before the next try');
$live->prepare("UPDATE `accounts` SET `email_code` = '', `email_code_time` = 0, `email_next` = 0 WHERE `id` = ?")->execute([$bot]);

// ---- A-11: an e-mail change is confirmed only as it was read: never one canceled or replaced meanwhile ----
// The account has a request to E1 whose wait is over. While the page confirms it, another session cancels it and asks for
// E2 (a new 2-day wait). The page must change nothing; E2 waits its two days. Before, it confirmed the canceled E1.
$e1 = 'astra03r3-a-' . bin2hex(random_bytes(3)) . '@example.com';
$e2 = 'astra03r3-b-' . bin2hex(random_bytes(3)) . '@example.com';
$pendingRow = static fn(): array => $live->query("SELECT `email`, `email_new`, `email_new_time` FROM `accounts` WHERE `id` = $bot")->fetch(PDO::FETCH_ASSOC);
$live->prepare("UPDATE `accounts` SET `email` = '@bot6', `email_new` = ?, `email_new_time` = ? WHERE `id` = ?")->execute([$e1, time() - 60, $bot]);
$token = $admin->token();
$hold->beginTransaction();
$hold->prepare('UPDATE `accounts` SET `email_new` = ?, `email_new_time` = ? WHERE `id` = ?')->execute([$e2, time() + 2 * 86400, $bot]);
$admin->begin('POST', '/account/email', ['changeemailsave' => 1, 'csrf_token' => $token]);
$held = $heldAt($admin, ['UPDATE `accounts` SET `email` =', 'UPDATE `accounts` SET `email_new`']); // now / before the fix
$hold->commit();
$page = $admin->finish();
$now = $pendingRow();
check($now['email'] === '@bot6' && $now['email_new'] === $e2 && (int)$now['email_new_time'] > time() + 86400 && str_contains($page, 'canceled or changed in the meantime'),
	'A-11: a confirm caught while another session cancels and asks for a new address changes nothing; the new one waits its 2 days ('
	. ($held ? 'it waited' : 'it did not wait') . '; e-mail now ' . ($now['email'] === $e1 ? 'the canceled address' : ($now['email'] === '@bot6' ? 'unchanged' : 'another')) . ')');
$live->prepare('UPDATE `accounts` SET `email_new` = ?, `email_new_time` = ? WHERE `id` = ?')->execute([$e1, time() - 60, $bot]);
$page = $admin->request('POST', '/account/email', ['changeemailsave' => 1, 'csrf_token' => $admin->token()]);
$now = $pendingRow();
check($now['email'] === $e1 && $now['email_new'] === '' && (int)$now['email_new_time'] === 0 && str_contains($page, 'E-mail Address Changed'), 'A-11: a request whose wait is over is still confirmed');
$live->prepare("UPDATE `accounts` SET `email` = '@bot6', `email_new` = '', `email_new_time` = 0 WHERE `id` = ?")->execute([$bot]);

// ---- A-04 (correction): a reset code is read with its time in one query, and used up before the new password ----
$src = static fn(string $f): string => (string)file_get_contents("$root/website/system/pages/account/lost/$f");
$fn = (string)file_get_contents("$root/website/system/functions_custom.php");
check(str_contains($src('check-code.php'), 'tibiaot_reset_code_valid(') && str_contains($src('email/set-new-password.php'), 'tibiaot_reset_code_valid(')
	&& !str_contains($src('check-code.php') . $src('email/set-new-password.php'), "getCustomField('email_code')")
	&& str_contains($fn, "prepare('SELECT `email_code`, `email_code_time` FROM `accounts` WHERE `id` = ?')"),
	'A-04: both pages check the code and its age from one read (no second query in between)');
$reset = $src('email/set-new-password.php');
$takeAt = strpos($reset, 'tibiaot_take_reset_code(');
$saveAt = strpos($reset, '$account->save();');
check($takeAt !== false && $saveAt !== false && $takeAt < $saveAt, 'A-04: the reset uses the code up before it saves the new password');
// two resets with the same code at once: the other one (second connection) has just used it; the page must set nothing
$code = bin2hex(random_bytes(15));
$live->prepare('UPDATE `accounts` SET `email_code` = ?, `email_code_time` = ? WHERE `id` = ?')->execute([$code, time() - 60, $bot]);
$passwordNow = static fn(): string => (string)$live->query("SELECT `password` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
$before = $passwordNow();
$guest = new Browser();
$token = $guest->token();
$hold->beginTransaction();
$hold->prepare("UPDATE `accounts` SET `email_code` = '' WHERE `id` = ?")->execute([$bot]); // the other reset took it
$guest->begin('POST', '/account/lost/email/set-new-password', ['code' => $code, 'character' => $character, 'password' => 'Astra03r3pass', 'password_repeat' => 'Astra03r3pass', 'csrf_token' => $token]);
$held = $heldAt($guest, ['UPDATE `accounts` SET `email_code`', 'UPDATE `accounts` SET `password`']); // now / before the fix
$hold->commit();
$page = $guest->finish();
check($passwordNow() === $before && str_contains($page, 'That code is not right, or it has expired.'),
	'A-04: a reset with a code another request used up meanwhile sets no password (' . ($held ? 'it waited' : 'it did not wait') . ($passwordNow() === $before ? '' : '; the password changed') . ')');
$live->prepare('UPDATE `accounts` SET `password` = ?, `email_code` = \'\', `email_code_time` = 0 WHERE `id` = ?')->execute([$before, $bot]);

// ---- B-11: a character object writes only its changes however it got its row ----
// In each case "the game" saves a new level after the object got the row; the object's save (a bank change) must keep it.
[$sid] = $probe();
foreach (['player-sleep' => 'serialized and restored', 'player-full' => 'after a whole write', 'player-setdata' => 'filled with setData()'] as $mode => $what) {
	$levelBefore = (int)$live->query("SELECT `level` FROM `players` WHERE `id` = $sid")->fetchColumn();
	$bank = random_int(1000, 99999);
	$out = trim(helper("$mode $sid $bank"));
	$row = $live->query("SELECT `level`, `balance`, `skill_sword` FROM `players` WHERE `id` = $sid")->fetch(PDO::FETCH_ASSOC);
	$sword = (int)$live->query("SELECT `skill_sword` FROM `players` WHERE `id` = $charId")->fetchColumn();
	check($out === 'done' && (int)$row['level'] === $levelBefore + 1 && (int)$row['balance'] === $bank && (int)$row['skill_sword'] === $sword,
		"B-11: a character $what writes its bank and keeps the level the game saved meanwhile ($out; level " . $row['level'] . ', expected ' . ($levelBefore + 1) . ')');
}

// ---- B-12: the first recovery key: two requests at once, one key, and only that one is shown ----
$keyNow = static fn(): string => (string)$live->query("SELECT `key` FROM `accounts` WHERE `id` = $bot")->fetchColumn();
$live->prepare("UPDATE `accounts` SET `key` = '' WHERE `id` = ?")->execute([$bot]);
$token = $admin->token();
$otherKey = 'OTHERKEY' . random_int(10, 99);
$hold->beginTransaction();
$hold->prepare('UPDATE `accounts` SET `key` = ? WHERE `id` = ?')->execute([$otherKey, $bot]); // the other request's key
$admin->begin('POST', '/account/register', ['registeraccountsave' => '1', 'reg_password' => $botPassword, 'csrf_token' => $token]);
$held = $heldAt($admin, ['UPDATE `accounts` SET `key`']);
$hold->commit();
$page = $admin->finish();
check($keyNow() === $otherKey && !str_contains($page, 'Write this key down') && str_contains($page, 'Your account already has a recovery key.'),
	'B-12: a second request at the same moment shows no key and keeps the first one (' . ($held ? 'it waited' : 'it did not wait') . ($keyNow() === $otherKey ? '' : '; the key was replaced') . ')');
$live->prepare("UPDATE `accounts` SET `key` = '' WHERE `id` = ?")->execute([$bot]);
$page = $admin->request('POST', '/account/register', ['registeraccountsave' => '1', 'reg_password' => $botPassword, 'csrf_token' => $admin->token()]);
$made = $keyNow();
check(strlen($made) === 10 && str_contains($page, 'Write this key down') && str_contains($page, '<b>' . $made . '</b>'), 'B-12: an account without a key still gets one, and the page shows that key');
$live->prepare('UPDATE `accounts` SET `key` = ? WHERE `id` = ?')->execute([(string)$accountRow['key'], $bot]);

// ---- B-10 (follow-up): a cache entry that can't be read is a miss, never a value ----
$cacheDir = sys_get_temp_dir() . '/lunaris-astra03r3-cache-' . getmypid();
@mkdir($cacheDir);
$out = (string)shell_exec('"' . PHP_BINARY . '" "' . __FILE__ . '" --cache-unreadable "' . $cacheDir . '" 2>&1');
$r = json_decode(trim($out), true) ?: ['error' => trim($out)];
check(($r['hit'] ?? null) === false && ($r['value'] ?? null) === 'untouched', 'B-10: an entry that exists and has not expired but can\'t be read is a miss (' . json_encode($r) . ')');
foreach (glob($cacheDir . '/*') ?: [] as $f) {
	is_dir($f) ? @rmdir($f) : @unlink($f);
}
@rmdir($cacheDir);

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
