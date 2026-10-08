<?php
// Phase 5 (D-W6): the Discord bridge (website/plugins/lunaris-discord) end to end, against a local Discord mock
// (deploy/tests/discord-mock/router.php, started here on 127.0.0.1:8098 and stopped by its own process handle).
// Builds a scratch database `test_lunaris_discord` (tables copied from canary with CREATE TABLE ... LIKE, made-up
// rows; the live rows are never read or written) and drops it at the end. Runs the bridge many times (--once --db
// --config) and checks: every item posted exactly once (ledger and mock); nothing from staff, test accounts, beta or
// below the level; the online message created once, edited (not re-posted) only when the count changes and at most
// every 5 minutes, posted again after Discord's 10008; 429 waited for and retried; 10015 switches the webhook off and
// tells the staff channel; a Cloudflare page pauses everything for 60 minutes; a refused post (400) is never sent
// again; a global limit stops the run; Discord's edit limit (30046) slows the edits; caps per run; allowed_mentions on
// every call; v10 addresses only; 2 s between calls to one webhook; no IP or e-mail address in any payload; the weekly
// economy summary once per week; a review flag once (again only after a review); a Hall of Fame void and its undo edit
// the posts; deaths that left the last hour are counted, not posted; the overlapping-run lock; --dry-run sends and
// writes nothing; the CLI-only guard; address and text helpers. About 3 minutes; needs only MariaDB (not the game
// server or the website).
//   tools\php\php.exe deploy\tests\p5_discord_bridge.php
declare(strict_types=1);

define('ROOT', dirname(__DIR__, 2));
const DB = 'test_lunaris_discord';
const PORT = 8098;
const GUARD_PORT = 8097;
const MOCK = 'http://127.0.0.1:8098';
const SITE = 'https://lunarisot.example';
const UA = 'DiscordBot (https://lunarisot.example, 1.0)';
const ZW = "\u{200B}";
define('TMP', sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'lunaris-discord-test-' . getmypid());
define('CFG', TMP . DIRECTORY_SEPARATOR . 'discord.local.php');
define('BRIDGE', ROOT . '/website/plugins/lunaris-discord/bridge.php');

$passed = 0;
$failed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

function step(string $title): void
{
	echo PHP_EOL . '== ' . $title . PHP_EOL;
}

// ---------------------------------------------------------------------------------------------------- database

/** The database server, with the website's account (website/config.local.php; never printed). */
function server(): PDO
{
	static $pdo;
	if ($pdo === null) {
		$config = [];
		require ROOT . '/website/config.local.php';
		$pdo = new PDO('mysql:host=' . $config['database_host'] . ';port=' . (($config['database_port'] ?? '') ?: '3306') . ';charset=utf8mb4', $config['database_user'], $config['database_password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}

function q(string $sql, array $args = []): PDOStatement
{
	$stmt = server()->prepare(str_replace('@.', '`' . DB . '`.', $sql));
	$stmt->execute($args);
	return $stmt;
}

function state(string $key): ?string
{
	$v = q('SELECT `value` FROM @.`lunaris_discord_state` WHERE `key` = ?', [$key])->fetchColumn();
	return $v === false ? null : (string)$v;
}

function setState(string $key, string|int $value): void
{
	q('REPLACE INTO @.`lunaris_discord_state` (`key`, `value`, `updated_at`) VALUES (?, ?, ?)', [$key, (string)$value, time()]);
}

function ledger(string $ref): ?array
{
	$row = q('SELECT * FROM @.`lunaris_discord_sent` WHERE `ref` = ?', [$ref])->fetch();
	return $row === false ? null : $row;
}

function ledgerCount(): int
{
	return (int)q('SELECT COUNT(*) FROM @.`lunaris_discord_sent`')->fetchColumn();
}

function account(int $id, string $name, string $email, int $type): void
{
	q('INSERT INTO @.`accounts` (`id`, `name`, `password`, `email`, `type`) VALUES (?, ?, ?, ?, ?)', [$id, $name, 'x', $email, $type]);
}

function player(int $id, string $name, int $account, int $group, int $level, int $vocation, int $lastip = 0): void
{
	q("INSERT INTO @.`players` (`id`, `name`, `account_id`, `group_id`, `level`, `vocation`, `conditions`, `lastip`) VALUES (?, ?, ?, ?, ?, ?, '', ?)", [$id, $name, $account, $group, $level, $vocation, $lastip]);
}

function online(int ...$ids): void
{
	q('DELETE FROM @.`players_online`');
	foreach ($ids as $id) {
		q('INSERT INTO @.`players_online` (`player_id`) VALUES (?)', [$id]);
	}
}

function death(int $player, int $time, int $level, string $killer, int $isPlayer = 0, string $most = '', int $mostIsPlayer = 0): void
{
	q("INSERT INTO @.`player_deaths` (`player_id`, `time`, `level`, `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `participants`) VALUES (?, ?, ?, ?, ?, ?, ?, '')",
		[$player, $time, $level, $killer, $isPlayer, $most !== '' ? $most : $killer, $most !== '' ? $mostIsPlayer : $isPlayer]);
}

function news(int $id, string $title, string $body, int $type = 1, int $hide = 0): void
{
	q('INSERT INTO @.`myaac_news` (`id`, `title`, `body`, `type`, `date`, `category`, `hide`) VALUES (?, ?, ?, ?, ?, 2, ?)', [$id, $title, $body, $type, time(), $hide]);
}

function mark(int $id, string $subject, string $kind, int $player, string $name, int $level, int $vocation, int $base, int $time, int $beta = 0, int $voided = 0): void
{
	q('INSERT INTO @.`lunaris_hof_marks` (`id`, `subject`, `kind`, `player_id`, `name`, `level`, `vocation`, `vocation_base`, `achieved_at`, `beta`, `voided_at`, `void_reason`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
		[$id, $subject, $kind, $player, $name, $level, $vocation, $base, $time, $beta, $voided, $voided ? 'test void' : '']);
}

/** @param list<array{0: int, 1: string, 2: int, 3: int, 4: int}> $members player id, name, level, vocation, share */
function bossKill(int $id, int $race, string $boss, int $time, array $members, int $beta = 0): void
{
	q("INSERT INTO @.`lunaris_hof_kills` (`id`, `race_id`, `boss`, `class`, `killed_at`, `beta`) VALUES (?, ?, ?, 'archfoe', ?, ?)", [$id, $race, $boss, $time, $beta]);
	foreach ($members as [$pid, $name, $level, $vocation, $share]) {
		q('INSERT INTO @.`lunaris_hof_kill_members` (`kill_id`, `player_id`, `name`, `level`, `vocation`, `share`) VALUES (?, ?, ?, ?, ?, ?)', [$id, $pid, $name, $level, $vocation, $share]);
	}
}

function flag(int $id, string $kind, int $player, int $level, string $status, string $reason, string $details, int $ipKey = 0, int $reviewedAt = 0): void
{
	$now = time();
	q('INSERT INTO @.`lunaris_bot_flags` (`id`, `kind`, `player_id`, `account_id`, `ip_key`, `ip`, `level`, `status`, `reason`, `details`, `first_at`, `last_at`, `reviewed_at`) VALUES (?, ?, ?, 9, ?, 167772161, ?, ?, ?, ?, ?, ?, ?)',
		[$id, $kind, $player, $ipKey, $level, $status, $reason, $details, $now - 3600, $now - 60, $reviewedAt]);
}

function economyDay(string $day, int $created, int $total, int $coins): void
{
	q('INSERT INTO @.`lunaris_economy_daily` (`day`, `created_at`, `total`, `bank`, `coins`, `characters`, `holders`) VALUES (?, ?, ?, ?, ?, 5, 3)', [$day, $created, $total, $total, $coins]);
}

// -------------------------------------------------------------------------------------------- mock and bridge

function http(string $method, string $url, string $body = ''): array
{
	$ctx = stream_context_create(['http' => ['method' => $method, 'content' => $body, 'timeout' => 10, 'ignore_errors' => true, 'header' => 'Content-Type: application/json']]);
	$answer = @file_get_contents($url, false, $ctx);
	$status = isset($http_response_header[0]) && preg_match('#\s(\d{3})\s#', $http_response_header[0] . ' ', $m) ? (int)$m[1] : 0;
	return [$status, (string)$answer];
}

function mock(): array
{
	return json_decode(http('GET', MOCK . '/_mock/store')[1], true) ?: ['requests' => [], 'messages' => []];
}

/** Starts PHP's built-in server; returns its process (stopped later through this handle, never by name). */
function serve(int $port, array $args, array $env = [])
{
	$probe = @fsockopen('127.0.0.1', $port, $errno, $errstr, 0.5);
	if ($probe) {
		fclose($probe);
		throw new RuntimeException("port $port is in use: this test never stops a program it did not start; free the port and run it again");
	}
	$proc = proc_open(array_merge([PHP_BINARY, '-S', '127.0.0.1:' . $port], $args), [0 => ['pipe', 'r'], 1 => ['file', TMP . "/server-$port.out", 'w'], 2 => ['file', TMP . "/server-$port.err", 'w']], $pipes, ROOT, $env + getenv());
	for ($i = 0; $i < 50; $i++) {
		$probe = @fsockopen('127.0.0.1', $port, $errno, $errstr, 0.2);
		if ($probe) {
			fclose($probe);
			return $proc;
		}
		usleep(100000);
	}
	throw new RuntimeException("the server on port $port did not start");
}

function stop($proc): void
{
	if (is_resource($proc)) {
		$pid = proc_get_status($proc)['pid'];
		proc_terminate($proc);
		proc_close($proc);
		echo "  (stopped the server, PID $pid)" . PHP_EOL;
	}
}

$hooks = [];
function hooksConfig(array $extra = []): void
{
	global $hooks;
	$config = ['enabled' => true, 'mock' => true, 'webhooks' => $hooks, 'death_min_level' => 150, 'site_url' => SITE, 'launch_at' => 0] + $extra;
	file_put_contents(CFG, '<?php return ' . var_export($config, true) . ";\n");
}

/** One bridge run; returns its exit code, output and the requests the mock got meanwhile. */
function run(string $label, string ...$args): array
{
	global $runs;
	$before = count(mock()['requests']);
	$started = microtime(true);
	$proc = proc_open(array_merge([PHP_BINARY, BRIDGE, '--config', CFG, '--db', DB, '--once'], $args), [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
	$out = stream_get_contents($pipes[1]) . stream_get_contents($pipes[2]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	$code = proc_close($proc);
	$requests = array_slice(mock()['requests'], $before);
	printf("  bridge run \"%s\": exit %d, %d request(s), %.1f s%s", $label, $code, count($requests), microtime(true) - $started, PHP_EOL);
	foreach (preg_split('/\R/', trim($out)) as $line) {
		if ($line !== '') {
			echo '    | ' . (strlen($line) > 230 ? substr($line, 0, 230) . '...' : $line) . PHP_EOL;
		}
	}
	$runs[] = $requests;
	return ['code' => $code, 'out' => $out, 'requests' => $requests];
}

function of(array $requests, string $webhook, ?string $method = null): array
{
	return array_values(array_filter($requests, static fn(array $r): bool => $r['webhook'] === $webhook && ($method === null || $r['method'] === $method)));
}

function title(mixed $request): string
{
	return is_array($request) ? (string)($request['body']['embeds'][0]['title'] ?? '') : '';
}

function description(mixed $request): string
{
	return is_array($request) ? (string)($request['body']['embeds'][0]['description'] ?? '') : '';
}

// ===================================================================================================== the test

$mockProc = null;
$guardProc = null;
$runs = [];
@mkdir(TMP, 0777, true);
register_shutdown_function(static function () use (&$mockProc, &$guardProc): void {
	try {
		server()->query("SELECT RELEASE_LOCK('lunaris_discord_bridge')")->fetchAll();
		server()->exec('DROP DATABASE IF EXISTS `' . DB . '`');
		echo '(scratch database ' . DB . ' dropped)' . PHP_EOL;
	} catch (Throwable $e) {
		echo 'WARNING: could not drop ' . DB . ': ' . $e->getMessage() . PHP_EOL;
	}
	stop($guardProc);
	stop($mockProc);
	// to read every message the bridge sent: set P5_DISCORD_KEEP to a file name before running the test
	if (getenv('P5_DISCORD_KEEP') && is_file(TMP . '/mock/store.json')) {
		copy(TMP . '/mock/store.json', getenv('P5_DISCORD_KEEP'));
		echo '(the mock\'s store is kept in ' . getenv('P5_DISCORD_KEEP') . ')' . PHP_EOL;
	}
	foreach (array_merge(glob(TMP . '/*') ?: [], glob(TMP . '/mock/*') ?: []) as $file) {
		if (is_file($file)) {
			unlink($file);
		}
	}
	@rmdir(TMP . '/mock');
	@rmdir(TMP);
});

try {
	// ------------------------------------------------------------------------------------------------ helpers
	step('Address and text helpers (no network)');
	define('LUNARIS_DISCORD', true);
	foreach (['Log', 'Text', 'Webhook', 'Config', 'Store', 'Health', 'Discord', 'Feeds', 'Bridge'] as $class) {
		require ROOT . '/website/plugins/lunaris-discord/lib/' . $class . '.php';
	}
	$token = str_repeat('Ab1_-', 13) . 'xyz';
	$v10 = 'https://discord.com/api/v10/webhooks/123456789012345678/' . $token;
	$forms = [
		'https://discord.com/api/webhooks/123456789012345678/' . $token,
		'https://discordapp.com/api/v6/webhooks/123456789012345678/' . $token,
		'https://ptb.discord.com/api/v9/webhooks/123456789012345678/' . $token . '?wait=false',
		'https://canary.discord.com/api/webhooks/123456789012345678/' . $token . '/',
	];
	$normal = array_map(static fn(string $u) => ($h = \LunarisDiscord\Webhook::parse('news', $u, false)) instanceof \LunarisDiscord\Webhook ? $h->address() : $h, $forms);
	check($normal === array_fill(0, 4, $v10), 'every form Discord copies becomes https://discord.com/api/v10/webhooks/{id}/{token} (unversioned = v6, whose 429 waits are milliseconds)');
	$refused = [
		'http://discord.com/api/webhooks/123456789012345678/' . $token,
		'https://discord.com.evil.example/api/webhooks/123456789012345678/' . $token,
		'https://evil.example/api/webhooks/123456789012345678/' . $token,
		'http://127.0.0.1:8098/api/webhooks/1/abc',
	];
	check(array_filter(array_map(static fn(string $u) => is_string(\LunarisDiscord\Webhook::parse('news', $u, false)), $refused)) === array_fill(0, 4, true), 'refused: plain http, look-alike hosts, other sites, and the local mock without mock => true');
	$local = \LunarisDiscord\Webhook::parse('news', 'http://127.0.0.1:8098/api/webhooks/1/abc', true);
	check($local instanceof \LunarisDiscord\Webhook && $local->address() === 'http://127.0.0.1:8098/api/v10/webhooks/1/abc', 'with mock => true the local address is allowed, also as v10');
	$hook = \LunarisDiscord\Webhook::parse('news', $forms[0], false);
	check($hook instanceof \LunarisDiscord\Webhook && !str_contains($hook->mask('failed: ' . $v10 . ' / ' . $token), $token) && !str_contains(json_encode($hook), $token), 'the token is masked in messages and not exported');
	foreach (['Discord Bot', 'clyde', ''] as $i => $name) {
		file_put_contents(TMP . "/cfg$i.php", '<?php return ' . var_export(['enabled' => true, 'username' => $name, 'site_url' => 'http://203.0.113.5', 'caps' => ['deaths' => 99], 'quiet_hours' => ['23:00', '08:00']], true) . ';');
		$cfg = \LunarisDiscord\Config::load(TMP . "/cfg$i.php", []);
		check($cfg->username === 'LunarisOT' && (bool)preg_grep('/^username/', $cfg->problems), "username \"$name\" is refused (no 'discord'/'clyde', 1-80): LunarisOT is used");
	}
	check(!$cfg->links && $cfg->link('halloffame') === null && (bool)preg_grep('/^site_url/', $cfg->problems), 'a site address that is only an IP gives no links (no IPs on Discord)');
	check($cfg->caps['deaths'] === 5 && $cfg->quiet(strtotime('today 23:30')) && !$cfg->quiet(strtotime('today 12:00')), 'caps are clamped (deaths at most 5 a run); quiet hours across midnight');
	\LunarisDiscord\Text::$siteHost = 'lunarisot.example';
	$safe = \LunarisDiscord\Text::safe("Hi @everyone and @here! Mail support@lunarisot.example, not bob.player@example.com; host 10.1.2.3 order LN-7F3A9C2B. *bold* _it_ [x](http://a) <@123> # head\n- list");
	check(!str_contains($safe, '10.1.2.3') && !str_contains($safe, 'bob.player') && !str_contains($safe, 'LN-7F3A'), 'IP addresses, other e-mail addresses and order numbers are hidden');
	check(str_contains($safe, 'support@' . ZW . 'lunarisot.example') && str_contains($safe, '@' . ZW . 'everyone') && str_contains($safe, '@' . ZW . 'here') && str_contains($safe, '\\<@' . ZW . '123\\>'), "the site's own address stays; @everyone, @here and <@id> cannot ping (zero-width space)");
	check(str_contains($safe, '\\*bold\\*') && str_contains($safe, '\\_it\\_') && str_contains($safe, '\\[x\\]\\(http://a\\)') && str_contains($safe, '\\# head') && str_contains($safe, "\n\\- list"), 'markdown shows as typed (escaped)');
	[$fitted] = \LunarisDiscord\Text::fit(['content' => str_repeat('word ', 600), 'embeds' => [['title' => str_repeat('t', 300), 'description' => str_repeat('d', 4500)], ['description' => str_repeat('e', 4500)]]]);
	check(mb_strlen($fitted['content']) <= 1900 && mb_strlen($fitted['embeds'][0]['title']) <= 250 && \LunarisDiscord\Text::embedsLength($fitted['embeds']) <= 5500, 'fit(): content <= 1,900, title <= 250, all embeds <= 5,500 (Discord: 2,000 / 256 / 6,000)');
	[$hidden] = \LunarisDiscord\Text::fit(['content' => 'ip 192.168.1.20 here']);
	check($hidden['content'] === '[hidden]', 'fit(): a part that still holds an IP address is replaced');

	// ------------------------------------------------------------------------------------------- scratch database
	step('Scratch database ' . DB . ' and the mock');
	server()->exec('DROP DATABASE IF EXISTS `' . DB . '`');
	server()->exec('CREATE DATABASE `' . DB . '` CHARACTER SET utf8mb4');
	foreach (['accounts', 'players', 'players_online', 'player_deaths', 'myaac_news', 'myaac_settings', 'lunaris_hof_marks', 'lunaris_hof_subjects', 'lunaris_hof_kills', 'lunaris_hof_kill_members', 'lunaris_economy_daily', 'lunaris_economy_alerts', 'lunaris_bot_flags'] as $table) {
		server()->exec('CREATE TABLE `' . DB . '`.`' . $table . '` LIKE `canary`.`' . $table . '`');
	}
	check(true, 'created ' . DB . ' with 13 tables copied from canary (structure only)');
	q("INSERT INTO @.`myaac_settings` (`name`, `key`, `value`) VALUES ('core', 'date_timezone', 'America/New_York')");
	account(1, 'player1', 'alice.owner@example.com', 1);
	account(2, 'staffacc', 'gm.person@example.com', 5);
	account(3, 'testacc', '@bot-tester', 1);
	account(4, 'player2', 'eve.owner@example.org', 1);
	player(1, 'Alice Moon', 1, 1, 210, 8, 16777343);
	player(2, 'Bob Low', 1, 1, 120, 3);
	player(3, 'Gm Carl', 2, 4, 300, 0);
	player(4, 'Dora Staff', 2, 1, 180, 5);
	player(5, 'Tess Tester', 3, 1, 200, 4);
	player(6, 'Eve Star', 4, 1, 155, 6, 3232235777);
	player(7, 'Zed Hunter', 4, 1, 400, 10);
	player(8, 'Kai Rook', 4, 1, 300, 7);
	q("INSERT INTO @.`lunaris_hof_subjects` (`subject`, `kind`, `title`, `position`) VALUES ('quest:annihilator', 'quest', 'The Annihilator', 1)");
	$now = time();
	$monday = new DateTimeImmutable('monday this week 12:00', new DateTimeZone('America/New_York'));
	$lastMonday = $monday->modify('-7 days');
	economyDay($monday->modify('-14 days')->format('Y-m-d'), $now - 15 * 86400, 1000000, 500);
	economyDay($lastMonday->format('Y-m-d'), $now - 8 * 86400, 1100000, 600);
	// there before the first run: none of it may be posted (no backfill)
	news(1, 'Old news', '<p>From before the bridge.</p>');
	death(1, $now - 600, 200, 'a dragon lord');
	mark(1, 'level:100', 'level', 1, 'Alice Moon', 100, 8, 4, $now - 5000);
	flag(1, 'hunting', 6, 2, 'open', '12.0 h of hunting without a break', 'Level 155 elder druid at 1,2,7, IP 10.20.30.40');
	online(1, 3, 5);

	$mockProc = serve(PORT, [ROOT . '/deploy/tests/discord-mock/router.php'], ['DISCORD_MOCK_DIR' => TMP . DIRECTORY_SEPARATOR . 'mock']);
	check(http('POST', MOCK . '/_mock/reset')[0] === 200, 'the mock answers on 127.0.0.1:' . PORT . ' (PID ' . proc_get_status($mockProc)['pid'] . ')');

	$hooks = [
		'news' => MOCK . '/api/webhooks/1001/news-ok-aaaa',         // no version: the bridge must still call /api/v10/
		'deaths' => MOCK . '/api/v9/webhooks/1002/deaths-ok-bbbb',  // v9: the same
		'halloffame' => MOCK . '/api/v10/webhooks/1003/hof-ok-cccc',
		'status' => MOCK . '/api/v10/webhooks/1004/status-ok-dddd',
		'staff' => MOCK . '/api/v10/webhooks/1005/staff-ok-eeee',
	];
	hooksConfig();

	// ------------------------------------------------------------------------------------------- first dry run
	step('A dry run on a fresh database: shows the first run, writes nothing');
	$r = run('dry run before the first run', '--dry-run');
	$tables = (int)q("SELECT COUNT(*) FROM `information_schema`.`tables` WHERE `table_schema` = ? AND `table_name` LIKE 'lunaris\\_discord\\_%'", [DB])->fetchColumn();
	check($r['code'] === 0 && $r['requests'] === [] && $tables === 0, 'no call and no table made (the bridge makes its tables on its first real run)');
	check(substr_count($r['out'], 'dry run: POST') === 1 && str_contains($r['out'], 'dry run: POST to the status webhook') && substr_count($r['out'], 'first run:') === 5, 'it shows exactly what the first real run does: the online message only (the existing first, flag and summary are skipped as in a real run)');

	// ------------------------------------------------------------------------------------------------ first run
	step('First run: no backfill, the online message is posted');
	$r = run('first');
	check($r['code'] === 0, 'exit code 0');
	check(count($r['requests']) === 1 && $r['requests'][0]['webhook'] === '1004' && $r['requests'][0]['method'] === 'POST', 'one call only: the online message (old news, deaths, firsts, flags and this week\'s economy are not posted)');
	$status = $r['requests'][0];
	check(str_starts_with((string)$status['body']['content'], "**Players online:** 1\nLast change: <t:") && ((int)($status['body']['flags'] ?? 0) & 4096) === 4096, 'the online message: 1 player (a GM and a test account online are not counted), silent (flag 4096)');
	$firstMessage = (string)state('status:message');
	check($firstMessage !== '' && $firstMessage === (string)$status['answer_id'], 'its id from ?wait=true is stored');
	check(substr_count($r['out'], 'first run:') === 5 && ledger('news:1') === null && ledger('hof:m:1:' . ($now - 5000))['status'] === 'skipped' && ledger(sprintf('economy:%s-W%s', $lastMonday->format('o'), $lastMonday->format('W')))['status'] === 'skipped', 'each feed says where it starts; the existing first and the latest week\'s summary are recorded as skipped');
	$from = (int)state('deaths:from');

	// --------------------------------------------------------------------------------------------- new things
	step('New news, deaths, firsts and flags: caps per run, each posted once');
	news(2, 'Patch **two** is out', '<p>Hello @everyone! Questions: <b>support@lunarisot.example</b> or alice.owner@example.com. The test host 10.0.0.1 is gone. *Stars* &amp; _moons_.</p><script>alert(1)</script><p>' . str_repeat('More text here. ', 40) . '</p>');
	news(3, 'Hidden news', '<p>not yet</p>', 1, 1);
	news(4, 'A ticker line', 'ticker', 2);
	news(5, 'News five', '<p>Five.</p>');
	news(6, 'News six', '<p>Six.</p>');
	$deathTimes = [];
	$killers = ['a dragon lord', 'a demon', 'field item', 'a hydra', 'Zed Hunter'];
	for ($i = 0; $i < 35; $i++) {
		$who = [[1, 210, 'Alice Moon'], [6, 155, 'Eve Star'], [7, 400, 'Zed Hunter']][$i % 3];
		$killer = $killers[$i % 5];
		$isPlayer = $killer === 'Zed Hunter' ? 1 : 0;
		if ($who[0] === 7 && $isPlayer) {
			$killer = 'a hydra';
			$isPlayer = 0;
		}
		death($who[0], $from + 1 + $i, $who[1], $killer, $isPlayer, $i % 7 === 0 ? 'a fire elemental' : '');
		$deathTimes[] = $from + 1 + $i;
	}
	death(2, $from + 40, 120, 'a rat');                 // below level 150
	death(3, $from + 41, 300, 'a demon');               // a GM (group 4)
	death(4, $from + 42, 180, 'a demon');               // on a staff account
	death(5, $from + 43, 200, 'a demon');               // a test account
	death(1, $from + 44, 210, 'Gm Carl', 1);            // killed by a GM
	$futureDeath = time() + 86400;
	death(1, $futureDeath, 210, 'a demon');              // "from the future": a test's made-up row
	mark(10, 'level:300', 'level', 7, 'Zed Hunter', 300, 10, 9, time() + 365 * 86400); // the same
	mark(2, 'level:150', 'level', 7, 'Zed Hunter', 150, 10, 9, $from + 2, 1);       // beta
	mark(3, 'level:200', 'level', 1, 'Alice Moon', 200, 8, 4, $from + 5);           // first
	mark(4, 'level:200', 'level', 6, 'Eve Star', 200, 6, 2, $from + 6);             // first druid
	mark(5, 'level:200', 'level', 7, 'Zed Hunter', 200, 10, 9, $from + 7);          // first monk
	mark(6, 'quest:annihilator', 'quest', 4, 'Dora Staff', 180, 5, 1, $from + 8);   // a staff account
	mark(7, 'magic:100', 'skill', 6, 'Eve Star', 150, 6, 2, $from + 3, 0, $from + 4); // voided
	mark(8, 'magic:100', 'skill', 1, 'Alice Moon', 210, 8, 4, $from + 9);           // the first after the void
	bossKill(1, 100, 'Ferumbras', $from + 10, [[1, 'Alice Moon', 210, 8, 60], [6, 'Eve Star', 155, 6, 30], [3, 'Gm Carl', 300, 0, 10]]);
	bossKill(2, 101, 'Morgaroth', $from + 1, [[7, 'Zed Hunter', 400, 10, 100]], 1); // beta
	bossKill(3, 102, 'Ghazbaran', $from + 11, [[7, 'Zed Hunter', 400, 10, 100]]);
	flag(2, 'hunting', 7, 2, 'open', '13.5 h of hunting without a break', 'Level 400 exalted monk at 32000,32000,7, stamina 20:00, alone, IP 10.20.30.40');
	flag(3, 'reports', 2, 1, 'open', 'Reported by 1 player in 7 days', 'Latest: Alice Moon: bot');           // watch only
	flag(4, 'multiclient', 0, 2, 'open', '5 characters from one IP hunting at the same time for 31 min', 'Alice Moon (level 210), ...', 167772161);
	flag(5, 'botcheck', 1, 2, 'cleared', 'Kept hunting without answering a team check', 'checked');            // reviewed
	flag(6, 'hunting', 3, 2, 'open', '20.0 h of hunting today', 'a GM');                                       // staff
	online(1, 3, 5, 6);

	$r2 = run('new things');
	$news = of($r2['requests'], '1001', 'POST');
	check(count($news) === 2 && title($news[0]) === 'Patch two is out' && title($news[1]) === 'News five', 'news: 2 per run (the cap), oldest first; hidden news and the ticker are not posted');
	$d = description($news[0]);
	check(str_contains($d, '@' . ZW . 'everyone') && !str_contains($d, 'alice.owner') && !str_contains($d, '10.0.0.1') && str_contains($d, 'support@' . ZW . 'lunarisot.example') && !str_contains($d, 'alert(1)') && !str_contains($d, '<b>') && str_contains($d, '\\*Stars\\* & \\_moons\\_'), 'news text: plain (no tags or scripts), @everyone defused, e-mail and IP hidden, markdown escaped');
	check(mb_strlen(strstr($d, "\n\n[Read", true) ?: $d) <= 330 && str_ends_with($d, '[Read the full news](' . SITE . '/news/archive/2)') && ($news[0]['body']['embeds'][0]['url'] ?? '') === SITE . '/news/archive/2', 'a short excerpt (300 characters) and the link to the news');
	check(!isset($news[0]['body']['flags']), 'news makes a normal notification (no silent flag)');
	$deaths = of($r2['requests'], '1002', 'POST');
	$lines = [];
	foreach ($deaths as $req) {
		$lines = array_merge($lines, explode("\n", (string)$req['body']['content']));
	}
	check(count($deaths) === 3 && count($lines) === 30 && max(array_map(static fn($q) => substr_count($q['body']['content'], "\n") + 1, $deaths)) === 10, 'deaths: 3 messages a run (the cap), 10 deaths each');
	check(array_reduce($deaths, static fn(bool $ok, array $q): bool => $ok && (int)$q['body']['flags'] === (4096 | 4), true), 'deaths are silent (4096) and without link previews (4)');
	check(str_starts_with($lines[0] ?? '', '<t:' . $deathTimes[0] . ':t> **[Alice Moon](' . SITE . '/characters/Alice+Moon)** (level 210 elite knight) died to a dragon lord and a fire elemental.'), 'a death line: time, linked name, level and vocation, killer and most damage (' . ($lines[0] ?? '') . ')');
	check((bool)preg_grep('/died to a field\.$/', $lines) && (bool)preg_grep('/was killed by \*\*\[Zed Hunter\]/', $lines), '"field item" reads "a field"; a player killer is named and linked');
	$joined = implode("\n", $lines);
	check(!str_contains($joined, 'Bob Low') && !str_contains($joined, 'Gm Carl') && !str_contains($joined, 'Dora') && !str_contains($joined, 'Tess'), 'no death below 150, of staff, of a test account or by a GM');
	$hof = of($r2['requests'], '1003', 'POST');
	$titles = array_map('title', $hof);
	check(count($hof) === 5 && $titles === ['First to reach level 200', 'First druid to reach level 200', 'First monk to reach level 200', 'First to reach magic level 100', 'First to defeat Ferumbras'], 'Hall of Fame: 5 firsts (the cap), oldest first; beta and staff records are not posted (' . implode(' | ', $titles) . ')');
	check(description($hof[0]) === '**[Alice Moon](' . SITE . '/characters/Alice+Moon)** (level 200 elite knight) is the first to reach level 200!' && ($hof[0]['body']['embeds'][0]['url'] ?? '') === SITE . '/halloffame' && (int)$hof[0]['body']['flags'] === 4096, 'a first: who, level and vocation, a link to the Hall of Fame, silent');
	check(str_contains(description($hof[4]), 'Alice Moon') && str_contains(description($hof[4]), 'Eve Star') && !str_contains(description($hof[4]), 'Gm Carl') && str_contains(description($hof[4]), 'Team of 2.'), 'a first kill names its team without the GM');
	check(ledger('hof:m:6:' . ($from + 8))['status'] === 'skipped' && ledger('hof:m:2:' . ($from + 2)) === null, 'the staff account\'s first is recorded as skipped; beta records are not even recorded');
	$staff = of($r2['requests'], '1005', 'POST');
	check(count($staff) === 2 && title($staff[0]) === 'Anti-bot: review needed' && str_contains(description($staff[0]), 'Zed Hunter') && str_contains(description($staff[0]), 'Why: 13.5 h of hunting without a break') && str_contains(description($staff[0]), '[Admin > Anti-Bot](' . SITE . '/admin/?p=antibot&player=7)'), 'staff: the new review flag with name, kind, reason and the Anti-Bot link');
	check(str_contains(description($staff[1]), 'Several characters from one IP') && !str_contains(json_encode($staff[1]['body']), '10.0.0.1') && !str_contains(json_encode($staff[1]['body']), '167772161') && str_contains(description($staff[1]), 'p=antibot&kind=multiclient'), 'an IP flag is posted without the IP (also not in the link)');
	check(of($r2['requests'], '1004') === [], 'the online count changed (1 -> 2) but less than 5 minutes ago: no edit');

	$r3 = run('the rest');
	check(count(of($r3['requests'], '1001', 'POST')) === 1 && title(of($r3['requests'], '1001')[0]) === 'News six', 'the next run posts the third news');
	check(count(of($r3['requests'], '1002', 'POST')) === 1 && substr_count((string)of($r3['requests'], '1002')[0]['body']['content'], "\n") === 4, 'and the last 5 deaths in one message');
	check(count(of($r3['requests'], '1003', 'POST')) === 1 && title(of($r3['requests'], '1003')[0]) === 'First to defeat Ghazbaran', 'and the sixth first');
	$r4 = run('nothing new');
	check($r4['requests'] === [] && trim($r4['out']) === '', 'a run with nothing new makes no call and prints nothing');
	$sentDeaths = (int)q("SELECT COUNT(*) FROM @.`lunaris_discord_sent` WHERE `kind` = 'death' AND `status` = 'sent'")->fetchColumn();
	$posted = [];
	foreach (array_merge(...$runs) as $req) {
		if ($req['webhook'] === '1002' && $req['status'] === 200) {
			foreach (explode("\n", (string)$req['body']['content']) as $line) {
				$posted[] = $line;
			}
		}
	}
	check($sentDeaths === 35 && count($posted) === 35 && count(array_unique($posted)) === 35, 'exactly once: 35 deaths in the ledger as sent, 35 distinct lines posted');
	$messages = mock()['messages'];
	$sentRows = q("SELECT * FROM @.`lunaris_discord_sent` WHERE `status` = 'sent'")->fetchAll();
	check(array_reduce($sentRows, static fn(bool $ok, array $row): bool => $ok && isset($messages[$row['message_id']]), true) && count($sentRows) === 35 + 3 + 6 + 2, 'every sent ledger row carries the id of a message the mock really saved (35 deaths, 3 news, 6 firsts, 2 flags)');

	// ------------------------------------------------------------------------------------------- status message
	step('The online message: edited only on a change, at most every 5 minutes; posted again after 10008');
	setState('status:edited_at', time() - 400);
	$r = run('count changed 6+ minutes later');
	$edit = of($r['requests'], '1004');
	check(count($edit) === 1 && $edit[0]['method'] === 'PATCH' && $edit[0]['message'] === $firstMessage && str_starts_with((string)$edit[0]['body']['content'], '**Players online:** 2') && !isset($edit[0]['body']['flags']) && $edit[0]['status'] === 200, 'one PATCH of the same message: 2 players (no flags on an edit)');
	setState('status:edited_at', time() - 400);
	$r = run('count unchanged');
	check(of($r['requests'], '1004') === [], 'no edit while the count is unchanged');
	check(http('POST', MOCK . '/_mock/delete/' . $firstMessage)[0] === 200, 'a moderator deletes the online message (mock)');
	online(1);
	setState('status:edited_at', time() - 400);
	$r = run('message deleted');
	$calls = of($r['requests'], '1004');
	check(count($calls) === 2 && $calls[0]['method'] === 'PATCH' && $calls[0]['status'] === 404 && $calls[1]['method'] === 'POST' && $calls[1]['status'] === 200 && ($calls[1]['query']['wait'] ?? '') === 'true', 'the edit gets 404/10008, then a new message is posted with ?wait=true');
	check(state('status:message') === (string)$calls[1]['answer_id'] && state('status:message') !== $firstMessage, 'the new message id is stored');

	// ----------------------------------------------------------------------------------------- Hall of Fame void
	step('A GM voids a posted first, then undoes it');
	q('UPDATE @.`lunaris_hof_marks` SET `voided_at` = ?, `void_reason` = ? WHERE `id` = 3', [time(), 'bug abuse']);
	$r = run('void');
	$calls = of($r['requests'], '1003');
	$voided = array_values(array_filter($calls, static fn($q) => $q['method'] === 'PATCH'));
	$newFirst = array_values(array_filter($calls, static fn($q) => $q['method'] === 'POST'));
	check(count($voided) === 1 && $voided[0]['message'] === ledger('hof:m:3:' . ($from + 5))['message_id'] && title($voided[0]) === 'Voided: first to reach level 200' && !str_contains(json_encode($voided[0]['body']), 'Alice') && !str_contains(json_encode($voided[0]['body']), 'bug abuse'), 'the post is edited to "Voided" (no name, no reason)');
	check(count($newFirst) === 1 && title($newFirst[0]) === 'First to reach level 200' && str_contains(description($newFirst[0]), 'Eve Star'), 'the next one moves up and is posted as the first');
	check(ledger('hof:m:3:' . ($from + 5))['status'] === 'voided' && ledger('hof:v:4:' . ($from + 6))['status'] === 'sent', 'ledger: voided; Eve stays the first druid');
	q('UPDATE @.`lunaris_hof_marks` SET `voided_at` = 0 WHERE `id` = 3');
	$r = run('undo');
	$edits = of($r['requests'], '1003', 'PATCH');
	check(count($edits) === 2 && count(of($r['requests'], '1003', 'POST')) === 0, 'the undo edits two posts and posts nothing new');
	check(title($edits[0]) === 'First to reach level 200' && str_contains(description($edits[0]), 'Alice Moon') && title($edits[1]) === 'Corrected: first to reach level 200', 'Alice is shown as the first again; Eve\'s overall post says it is no longer the first');
	check(ledger('hof:m:3:' . ($from + 5))['status'] === 'sent' && ledger('hof:m:4:' . ($from + 6))['status'] === 'corrected', 'ledger: sent again / corrected');

	// ------------------------------------------------------------------------------------------- a player's summon
	// (the reward wall chat, 2026-10-08; owner D98 (3)): the game's death script writes a player's summon beside its master
	// (killed_by_summon, mostdamage_by_summon, columns it adds at its start); the line names it as tibia.com does. A
	// summon's last hit and its master's own most damage are two killers, though both rows carry the master's name.
	step('A player\'s summon: "a fire elemental of **Name**"');
	q("ALTER TABLE @.`player_deaths` ADD COLUMN IF NOT EXISTS `killed_by_summon` VARCHAR(255) NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS `mostdamage_by_summon` VARCHAR(255) NOT NULL DEFAULT ''");
	$summonTime = time() - 6;
	q("INSERT INTO @.`player_deaths` (`player_id`, `time`, `level`, `killed_by`, `is_player`, `mostdamage_by`, `mostdamage_is_player`, `participants`, `killed_by_summon`, `mostdamage_by_summon`) VALUES (8, ?, 300, 'Zed Hunter', 1, 'Zed Hunter', 1, '', 'a fire elemental', '')", [$summonTime]);
	$rs = run('a player\'s summon');
	$summonLine = (string)(of($rs['requests'], '1002', 'POST')[0]['body']['content'] ?? '');
	$zed = '**[Zed Hunter](' . SITE . '/characters/Zed+Hunter)**';
	check(str_ends_with($summonLine, 'was killed by a fire elemental of ' . $zed . ' and ' . $zed . '.'), 'the summon "of" its master, and the master\'s own most damage beside it (' . $summonLine . ')');

	// ---------------------------------------------------------------------------------------------------- 429
	step('429: wait retry_after / Retry-After, then one more try');
	$hooks['deaths'] = MOCK . '/api/v10/webhooks/2002/rl1-deaths-ffff';
	hooksConfig();
	$rlTime = time() - 5;
	death(8, $rlTime, 300, 'a hydra');
	$r = run('rate limited once');
	$calls = of($r['requests'], '2002');
	check(count($calls) === 2 && $calls[0]['status'] === 429 && $calls[1]['status'] === 200, 'first answer 429, the retry is posted');
	check(count($calls) === 2 && $calls[1]['time'] - $calls[0]['time'] >= 1.95, sprintf('it waited for Retry-After (2 s; retry_after 1.2 s): %.2f s', count($calls) === 2 ? $calls[1]['time'] - $calls[0]['time'] : 0));
	check((ledger('death:8:' . $rlTime)['status'] ?? '') === 'sent' && (int)(ledger('death:8:' . $rlTime)['attempts'] ?? 0) === 1, 'the death is sent with one claim');

	// -------------------------------------------------------------------------------------------------- 10015
	step('404/10015: the webhook is switched off and the staff channel is told');
	$hooks['halloffame'] = MOCK . '/api/v10/webhooks/2003/gone-hof-gggg';
	hooksConfig();
	$m9 = time() - 3;
	mark(9, 'level:250', 'level', 7, 'Zed Hunter', 250, 10, 9, $m9);
	$r = run('webhook deleted');
	$gone = of($r['requests'], '2003');
	$note = of($r['requests'], '1005', 'POST');
	check(count($gone) === 1 && $gone[0]['status'] === 404, 'one call to the deleted webhook (404)');
	check(str_contains((string)state('disabled:halloffame'), '"status":404') && (ledger('hof:m:9:' . $m9)['status'] ?? '') === 'pending', 'it is switched off in the state table; the first waits as pending');
	check(count($note) === 1 && str_contains((string)($note[0]['body']['content'] ?? ''), 'the #hall-of-fame webhook stopped working') && str_contains((string)($note[0]['body']['content'] ?? ''), 'code 10015'), 'the staff channel gets the bridge note');
	$r = run('still deleted');
	check(of($r['requests'], '2003') === [] && of($r['requests'], '1005') === [], 'no further call to it (Discord: never reuse a webhook that answered 404), the note is not repeated');
	$hooks['halloffame'] = MOCK . '/api/v10/webhooks/2004/hof-new-hhhh';
	hooksConfig();
	$r = run('new webhook');
	check(count(of($r['requests'], '2004', 'POST')) === 1 && title(of($r['requests'], '2004')[0] ?? []) === 'First to reach level 250' && str_contains($r['out'], 'has a new address: using it again'), 'a new address switches it on again and the waiting first is posted at once');
	q('UPDATE @.`lunaris_hof_marks` SET `voided_at` = ? WHERE `id` = 5', [time()]);
	$r = run('void after the webhook changed');
	$edit = of($r['requests'], '2004', 'PATCH');
	check(count($edit) === 1 && $edit[0]['status'] === 404 && (ledger('hof:v:5:' . ($from + 7))['status'] ?? '') === 'deleted' && str_contains($r['out'], 'the message is gone from Discord'), "a new webhook cannot edit the old webhook's post (10008): the ledger says so and it is not tried again");
	$r = run('void after the webhook changed, again');
	check(of($r['requests'], '2004') === [], 'not tried again');

	// ---------------------------------------------------------------------------------------------------- 400
	step('400: a refused post is never sent again');
	$hooks['news'] = MOCK . '/api/v10/webhooks/2005/refuse-news-iiii';
	hooksConfig();
	news(7, 'News seven', '<p>Seven.</p>');
	$r = run('refused');
	check(count(of($r['requests'], '2005')) === 1 && of($r['requests'], '2005')[0]['status'] === 400 && ledger('news:7')['status'] === 'failed', 'Discord answers 400: the news is marked failed');
	check(count(of($r['requests'], '1005', 'POST')) === 1 && str_contains((string)of($r['requests'], '1005')[0]['body']['content'], 'Discord refused a post for #announcements'), 'the staff channel is told');
	$r = run('refused, again');
	check(of($r['requests'], '2005') === [], 'not sent again');

	// ------------------------------------------------------------------------------------------- global limit
	step('A global rate limit stops the run');
	$hooks['news'] = MOCK . '/api/v10/webhooks/2007/news-ok2-mmmm';
	$hooks['status'] = MOCK . '/api/v10/webhooks/2006/rlglobal-status-jjjj';
	hooksConfig();
	news(8, 'News eight', '<p>Eight.</p>');
	$r = run('global 429');
	check(count($r['requests']) === 1 && $r['requests'][0]['status'] === 429 && ledger('news:8') === null, 'after the global 429 nothing else is called in that run (the news waits)');
	check((int)state('pause_until') >= time() && (int)state('pause_until') <= time() + 3, 'every webhook rests for the global retry_after');
	sleep(3);
	$r = run('after the global limit');
	check(count(of($r['requests'], '2006', 'POST')) === 1 && of($r['requests'], '2006')[0]['status'] === 200 && count(of($r['requests'], '2007', 'POST')) === 1, 'the next run posts the new online message and the waiting news');
	check(str_contains($r['out'], 'the status webhook changed'), 'a new status webhook posts a new online message (the old one cannot be edited by it)');

	// ----------------------------------------------------------------------------------------------- Cloudflare
	step('A Cloudflare page instead of JSON: no calls for 60 minutes');
	$hooks['deaths'] = MOCK . '/api/v10/webhooks/2008/cloudflare-deaths-kkkk';
	hooksConfig();
	$cfTime = max(time() - 4, $rlTime + 1);
	death(8, $cfTime, 300, 'a demon');
	$r = run('Cloudflare');
	check(count($r['requests']) === 1 && $r['requests'][0]['status'] === 403 && $r['requests'][0]['webhook'] === '2008', 'one call, answered with an HTML page');
	check((int)state('pause_until') >= time() + 3500 && str_contains((string)state('pause_reason'), 'Cloudflare'), 'paused for 60 minutes');
	$r = run('paused');
	check($r['requests'] === [] && str_contains($r['out'], 'pause:'), 'the next run makes no call at all and says why');
	$r = run('paused, again');
	check($r['requests'] === [] && trim($r['out']) === '', 'and says it only once');
	setState('pause_until', 0); // as if the hour had passed
	$hooks['deaths'] = MOCK . '/api/v10/webhooks/2009/deaths-ok2-nnnn';
	hooksConfig();
	$r = run('after the pause');
	check(count(of($r['requests'], '2009', 'POST')) === 1 && str_contains((string)of($r['requests'], '2009')[0]['body']['content'], 'Kai Rook') && (ledger('death:8:' . $cfTime)['status'] ?? '') === 'sent' && (int)(ledger('death:8:' . $cfTime)['attempts'] ?? 0) === 2, 'after the pause the waiting death is posted at once (second attempt)');
	check(count(of($r['requests'], '1005', 'POST')) === 1 && str_contains((string)of($r['requests'], '1005')[0]['body']['content'], 'no Discord posts until'), 'and the staff channel hears about the pause');

	// ------------------------------------------------------------------------------------------------ 30046
	step("Discord's edit limit for old messages (30046)");
	$hooks['status'] = MOCK . '/api/v10/webhooks/2010/editlimit-status-llll';
	hooksConfig();
	$r = run('another status webhook');
	check(count(of($r['requests'], '2010', 'POST')) === 1, 'a new online message on the new webhook');
	online(1, 6, 7);
	setState('status:edited_at', time() - 400);
	$r = run('edit limit');
	check(count(of($r['requests'], '2010', 'PATCH')) === 1 && of($r['requests'], '2010')[0]['status'] === 400 && state('status:every') === '10' && (int)state('status:not_before') >= time() + 800, 'the edit gets 30046: no edit for 15 minutes, then at most every 10');
	setState('status:edited_at', time() - 1000);
	$r = run('edit limit, later');
	check(of($r['requests'], '2010') === [], 'no edit during the back-off');

	// ------------------------------------------------------------------------------------------------ economy
	step('The weekly economy summary: once per week');
	q("INSERT INTO @.`lunaris_economy_alerts` (`day`, `kind`, `subject_id`, `subject`, `text`, `value`, `status`, `created_at`) VALUES (?, 'world', 0, '', 'a', 1, 'open', 1), (?, 'item', 5, 'x', 'b', 1, 'open', 1), (?, 'item', 6, 'y', 'c', 1, 'checked', 1)",
		[$monday->format('Y-m-d'), $monday->format('Y-m-d'), $monday->format('Y-m-d')]);
	economyDay('2031-01-06', time(), 999999999, 1); // a test's made-up day "from the future": ignored
	economyDay($monday->format('Y-m-d'), time() - 60, 1234567, 4321);
	$r = run('Monday snapshot');
	$summary = of($r['requests'], '1005', 'POST');
	$fields = [];
	foreach ($summary[0]['body']['embeds'][0]['fields'] ?? [] as $f) {
		$fields[$f['name']] = $f['value'];
	}
	check(count($summary) === 1 && title($summary[0] ?? null) === sprintf('Economy, week %d of %s', (int)$monday->format('W'), $monday->format('o')), "one summary for this week (Monday's snapshot); the made-up 2031 day is ignored");
	check(($fields['Gold in the world'] ?? '') === '1,234,567 gold' && ($fields['Change in a week'] ?? '') === '+134,567 gold (+12.2%) since ' . $lastMonday->format('D j M') && ($fields['Lunari on accounts'] ?? '') === '4,321' && str_starts_with($fields['Open alerts'] ?? '', '2:') && ($fields['Details'] ?? '') === '[Admin > Economy](' . SITE . '/admin/?p=economy)', 'exact gold, the change since last Monday, Lunari, open alerts (2 of 3) and the Economy link (' . json_encode($fields) . ')');
	check(str_contains(description($summary[0] ?? null), 'not live') && str_contains(description($summary[0] ?? null), '<t:'), 'it says it is a snapshot, when it was taken and how to refresh it');
	$r = run('same week');
	check(of($r['requests'], '1005') === [], 'not posted again in the same week');

	// ------------------------------------------------------------------------------------------------ flags
	step('A review flag: once; again only when it comes back after a review');
	q("UPDATE @.`lunaris_bot_flags` SET `status` = 'cleared', `reviewed_at` = ?, `reviewed_level` = 2 WHERE `id` = 2", [time() - 100]);
	$r = run('reviewed');
	check(of($r['requests'], '1005') === [], 'a reviewed flag is not posted');
	q("UPDATE @.`lunaris_bot_flags` SET `status` = 'open' WHERE `id` = 2");
	$r = run('back after review');
	check(count(of($r['requests'], '1005', 'POST')) === 1 && str_contains(description(of($r['requests'], '1005')[0]), 'Zed Hunter'), 'it comes back (open again): posted once more');
	$r = run('flag unchanged');
	check(of($r['requests'], '1005') === [], 'and not again');

	// ------------------------------------------------------------------------------------------- old deaths
	step('Deaths that left the last hour unposted are counted in one line');
	// as if the feed had been off for two hours (the death from before the first run is removed first: moving the
	// start back would otherwise bring it into the last hour)
	q('DELETE FROM @.`player_deaths` WHERE `time` < ?', [$from]);
	$old = time() - 5400;
	death(7, $old, 400, 'a demon');
	setState('deaths:from', time() - 7200);
	$r = run('old deaths');
	$calls = of($r['requests'], '2009', 'POST');
	check(count($calls) === 1 && (string)$calls[0]['body']['content'] === '1 death (level 150 and up) at <t:' . $old . ':f> is not listed: this feed was paused.', 'one line says 1 death is not listed; the death itself is not posted');

	// --------------------------------------------------------------------------------------------------- lock
	step('One run at a time (GET_LOCK)');
	check((int)server()->query("SELECT GET_LOCK('lunaris_discord_bridge', 0)")->fetchColumn() === 1, 'the test holds the lock (as a long run would)');
	news(9, 'News nine', '<p>Nine.</p>');
	$r = run('while locked');
	check($r['code'] === 0 && $r['requests'] === [] && str_contains($r['out'], 'busy:') && ledger('news:9') === null, 'a second run stops at once: no call, nothing written');
	server()->query("SELECT RELEASE_LOCK('lunaris_discord_bridge')")->fetchAll();

	// ------------------------------------------------------------------------------------------------ dry run
	step('--dry-run prints and sends nothing, writes nothing');
	$rows = ledgerCount();
	$stateRows = q('SELECT COUNT(*), MAX(`updated_at`) FROM @.`lunaris_discord_state`')->fetch(PDO::FETCH_NUM);
	$r = run('dry run', '--dry-run');
	check($r['code'] === 0 && $r['requests'] === [] && str_contains($r['out'], 'dry run: POST to the news webhook') && str_contains($r['out'], '"title":"News nine"') && str_contains($r['out'], '"allowed_mentions":{"parse":[]}'), 'it prints the message it would post');
	check(ledgerCount() === $rows && ledger('news:9') === null && q('SELECT COUNT(*), MAX(`updated_at`) FROM @.`lunaris_discord_state`')->fetch(PDO::FETCH_NUM) == $stateRows, 'the ledger and the state are unchanged');
	$r = run('real run');
	check(count(of($r['requests'], '2007', 'POST')) === 1 && ledger('news:9')['status'] === 'sent', 'the real run posts it');

	// ---------------------------------------------------------------------------------------------- CLI guard
	step('Only the command line runs it');
	$guardProc = serve(GUARD_PORT, ['-t', ROOT . '/website/plugins/lunaris-discord']);
	$before = count(mock()['requests']);
	foreach (['/bridge.php', '/bridge.php?--once', '/lib/Discord.php', '/lib/Bridge.php'] as $path) {
		[$code, $body] = http('GET', 'http://127.0.0.1:' . GUARD_PORT . $path);
		check($code === 404 && $body === '', "a web request to $path gets an empty 404");
	}
	check(count(mock()['requests']) === $before, 'and nothing was sent');
	stop($guardProc);
	$guardProc = null;

	// -------------------------------------------------------------------------------------------- every call
	step('Every call');
	$all = array_merge(...$runs);
	$bad = static fn(callable $test): array => array_values(array_filter($all, $test));
	check($bad(static fn($q) => $q['version'] !== 'v10') === [], 'all ' . count($all) . ' calls went to /api/v10/ (also for the addresses given without a version or as v9)');
	check($bad(static fn($q) => in_array($q['method'], ['POST', 'PATCH'], true) && ($q['body']['allowed_mentions'] ?? null) !== ['parse' => []]) === [], 'every post and every edit carries allowed_mentions {"parse": []}');
	check($bad(static fn($q) => $q['method'] === 'POST' && (($q['query']['wait'] ?? '') !== 'true' || ($q['body']['username'] ?? '') !== 'LunarisOT')) === [], 'every post uses ?wait=true and the name LunarisOT');
	check($bad(static fn($q) => $q['user_agent'] !== UA || stripos($q['content_type'], 'application/json') !== 0) === [], 'User-Agent "' . UA . '" and JSON on every call');
	check($bad(static fn($q) => !in_array($q['method'], ['POST', 'PATCH'], true)) === [], 'only posts and edits (the bridge never deletes)');
	$gaps = [];
	foreach ($runs as $requests) {
		$last = [];
		$any = null;
		foreach ($requests as $q) {
			if (isset($last[$q['webhook']])) {
				$gaps[] = ['same', $q['time'] - $last[$q['webhook']]];
			}
			if ($any !== null) {
				$gaps[] = ['any', $q['time'] - $any];
			}
			$last[$q['webhook']] = $any = $q['time'];
		}
	}
	$same = array_column(array_filter($gaps, static fn($g) => $g[0] === 'same'), 1);
	$any = array_column(array_filter($gaps, static fn($g) => $g[0] === 'any'), 1);
	check($same && min($same) >= 1.95, sprintf('at least 2 s between two calls to one webhook (shortest %.2f s over %d pairs)', $same ? min($same) : 0, count($same)));
	check($any && min($any) >= 0.95, sprintf('at least 1 s between any two calls (shortest %.2f s)', $any ? min($any) : 0));
	$leaks = [];
	foreach ($all as $q) {
		$text = str_replace([ZW, '\\'], '', json_encode($q['body'] ?? [], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
		if (preg_match('/(?<![\d.])\d{1,3}(?:\.\d{1,3}){3}(?![\d.]*\d)/', $text, $m) || preg_match('/[\w.+-]+@(?!lunarisot\.example)[\w-]+\.[\w.-]+/', $text, $m)
			|| preg_match('/example\.(com|org)|10\.20\.30\.40|167772161|3232235777|16777343|LN-|account\s*#?\d/i', $text, $m)) {
			$leaks[] = $m[0];
		}
	}
	check($leaks === [], 'no IP address, e-mail address (except the site\'s own), account id or order number in any payload' . ($leaks ? ': ' . implode(', ', array_unique($leaks)) : ''));
	check($bad(static fn($q) => preg_match('/@(everyone|here)/', json_encode($q['body'] ?? [], JSON_UNESCAPED_UNICODE)) === 1) === [], 'no @everyone or @here that could ping');
	check($bad(static fn($q) => title($q) === 'First to reach level 300' || str_contains((string)($q['body']['content'] ?? ''), '<t:' . $futureDeath . ':t>')) === [] && (int)q("SELECT COUNT(*) FROM @.`lunaris_discord_sent` WHERE `ref` LIKE 'hof:m:10:%' OR `ref` = ?", ['death:1:' . $futureDeath])->fetchColumn() === 0, 'a record or death dated in the future (a test\'s made-up row) is never posted');
	check($bad(static fn($q) => $q['method'] === 'PATCH' && (((int)($q['body']['flags'] ?? 0)) & 4096) !== 0) === [] && $bad(static fn($q) => ($q['status'] ?? 0) === 400 && !in_array($q['webhook'], ['2005', '2010'], true)) === [], 'no message the mock refused, except the two refusals the test asked for');
} catch (Throwable $e) {
	check(false, 'the test stopped: ' . $e->getMessage() . ' (' . basename($e->getFile()) . ':' . $e->getLine() . ')');
}

echo PHP_EOL . ($failed === 0 ? "DONE all $passed passed" : "DONE $failed failed, $passed passed") . PHP_EOL;
exit($failed === 0 ? 0 : 1);
