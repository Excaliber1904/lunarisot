<?php
// Phase 3 #9: Admin > Anti-Bot (website/plugins/lunaris-gm). Seeds flags, hunting days, a report and a GM check for
// Bot Tester 2 and a "several characters, one IP" flag for 10.99.0.9, then as the admin: the menu entry, the list
// (tabs, kinds, counts, the live thresholds), the character view (flags with history, 14 days of hunting, reports,
// checks, other characters), a review (saved with the admin and a history line), marking the IP as a known home (the
// flag is answered), refusals (no CSRF token, a player account, an unknown review). Cleans up.
// Needs the website and the database (the game server created the tables).
//   tools\php\php.exe deploy\tests\p3_antibot_page.php
const SITE = 'http://localhost:8080';
const TARGET = 15; // Bot Tester 2
const IP = 151020298; // 10.99.0.9 in Canary's byte order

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

function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', file_get_contents(dirname(__DIR__, 2) . '/server/config.lua'), $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}

function one(string $sql, array $args = []): mixed
{
	$stmt = db()->prepare($sql);
	$stmt->execute($args);
	return $stmt->fetchColumn();
}

function secret(string $file, string $pattern): string
{
	preg_match($pattern, file_get_contents(dirname(__DIR__, 2) . '/setup/' . $file), $m);
	return $m[1] ?? '';
}

final class Browser
{
	private string $jar;

	public function __construct(string $name)
	{
		$this->jar = sys_get_temp_dir() . "/lunaris-gm-test-{$name}.txt";
		@unlink($this->jar);
	}

	public function request(string $method, string $url, ?array $form = null): array
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_CUSTOMREQUEST => $method, CURLOPT_RETURNTRANSFER => true, CURLOPT_HEADER => true, CURLOPT_FOLLOWLOCATION => false,
			CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_TIMEOUT => 60]);
		if ($form !== null) {
			curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($form));
		}
		$raw = (string)curl_exec($ch);
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		$headerSize = (int)curl_getinfo($ch, CURLINFO_HEADER_SIZE);
		curl_close($ch);
		return ['status' => $status, 'body' => substr($raw, $headerSize)];
	}

	public function get(string $url): array
	{
		return $this->request('GET', $url);
	}

	public function post(string $url, array $form): array
	{
		return $this->request('POST', $url, $form);
	}

	public function csrf(string $url): string
	{
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->get($url)['body'], $m);
		return $m[1] ?? '';
	}

	public function login(string $email, string $password): bool
	{
		$token = $this->csrf(SITE . '/account/manage');
		$this->post(SITE . '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $token]);
		return str_contains($this->get(SITE . '/account/manage')['body'], 'Lunari and VIP');
	}
}

function cleanup(int $since): void
{
	$pdo = db();
	$pdo->exec('DELETE FROM `lunaris_bot_flag_log` WHERE `flag_id` IN (SELECT `id` FROM `lunaris_bot_flags` WHERE `player_id` = ' . TARGET . ' OR `ip_key` = ' . IP . ')');
	$pdo->exec('DELETE FROM `lunaris_bot_flags` WHERE `player_id` = ' . TARGET . ' OR `ip_key` = ' . IP);
	$pdo->exec('DELETE FROM `lunaris_activity` WHERE `player_id` = ' . TARGET);
	$pdo->exec('DELETE FROM `lunaris_player_reports` WHERE `target_id` = ' . TARGET . ' AND `created_at` >= ' . ($since - 86400));
	$pdo->exec('DELETE FROM `lunaris_bot_checks` WHERE `player_id` = ' . TARGET . ' AND `sent_at` >= ' . ($since - 86400));
	$pdo->exec('DELETE FROM `lunaris_shared_ips` WHERE `ip` = ' . IP);
	// the GM audit log's rows of this test's flags and IP (website chat 2; the table exists after the first change)
	try {
		$pdo->exec("DELETE FROM `myaac_lunaris_gm_audit` WHERE `page` = 'antibot' AND (`subject` LIKE '%(player " . TARGET . ")' OR `subject` IN ('10.99.0.9') OR `subject` LIKE '%(10.99.0.9)')");
	} catch (PDOException) {
	}
}

$now = time();
cleanup($now);
$pdo = db();

// seed: a review flag (hunting) with history, a watch flag (reports), a report, a check, 3 days of hunting, an IP flag
$pdo->prepare("INSERT INTO `lunaris_bot_flags` (`kind`, `player_id`, `account_id`, `ip`, `level`, `status`, `reason`, `details`, `hits`, `first_at`, `last_at`) VALUES ('hunting', ?, 102, 16777343, 2, 'open', '13.5 h of hunting without a break', 'Level 8 knight at 32369,32241,7, stamina 30:00, alone, IP 127.0.0.1; today 15.0 h hunted', 2, ?, ?)")
	->execute([TARGET, $now - 7200, $now - 60]);
$huntFlag = (int)$pdo->lastInsertId();
$pdo->prepare('INSERT INTO `lunaris_bot_flag_log` (`flag_id`, `level`, `text`, `created_at`) VALUES (?, 1, ?, ?), (?, 2, ?, ?)')
	->execute([$huntFlag, '8.0 h of hunting without a break', $now - 7200, $huntFlag, '13.5 h of hunting without a break', $now - 60]);
$pdo->prepare("INSERT INTO `lunaris_bot_flags` (`kind`, `player_id`, `account_id`, `level`, `status`, `reason`, `details`, `first_at`, `last_at`) VALUES ('reports', ?, 102, 1, 'open', 'Reported by 1 player in 7 days (1 saw it)', 'Latest: Bot Tester 1 (saw it): never answers', ?, ?)")
	->execute([TARGET, $now - 3600, $now - 3600]);
$pdo->prepare("INSERT INTO `lunaris_player_reports` (`reporter_id`, `reporter_account`, `reporter_ip`, `target_id`, `target_account`, `reason`, `witness`, `target_online`, `place`, `created_at`) VALUES (14, 101, 16777343, ?, 102, 'never answers <b>x</b>', 1, 1, 'reporter at 1,2,7', ?)")
	->execute([TARGET, $now - 3600]);
$pdo->prepare("INSERT INTO `lunaris_bot_checks` (`player_id`, `account_id`, `gm_id`, `sent_at`, `outcome`, `exp_during`) VALUES (?, 102, 7, ?, 'hunting', 12345)")
	->execute([TARGET, $now - 1800]);
foreach ([0 => 810, 1 => 780, 2 => 300] as $daysAgo => $minutes) {
	$pdo->prepare('INSERT INTO `lunaris_activity` (`player_id`, `day`, `hunt_minutes`, `longest_stretch`, `experience`) VALUES (?, ?, ?, ?, ?)')
		->execute([TARGET, date('Y-m-d', $now - 6 * 3600 - $daysAgo * 86400), $minutes, $minutes - 30, $minutes * 1000]);
}
$pdo->prepare("INSERT INTO `lunaris_bot_flags` (`kind`, `player_id`, `ip_key`, `ip`, `level`, `status`, `reason`, `details`, `first_at`, `last_at`) VALUES ('multiclient', 0, ?, ?, 1, 'open', '3 characters from one IP hunting at the same time for 30 min', 'Twin 1, Twin 2, Twin 3; not in one party', ?, ?)")
	->execute([IP, IP, $now - 600, $now - 600]);
$ipFlag = (int)$pdo->lastInsertId();

$admin = new Browser('admin');
check($admin->login('@admin', secret('accounts.local.sql', '/email: @admin\s+password: (\S+)/')), 'the admin logs in');
$page = $admin->get(SITE . '/admin/?p=antibot');
$body = $page['body'];
check($page['status'] === 200 && str_contains($body, 'Latest player reports') && !str_contains($body, 'Fatal error'), 'GET /admin/?p=antibot: ' . $page['status']);
check(str_contains($body, '?p=antibot"') && str_contains($body, 'Anti-Bot'), 'the admin menu has "Anti-Bot"');
check(str_contains($body, '13.5 h of hunting without a break') && str_contains($body, 'Reported by 1 player') && str_contains($body, 'IP <a href="' . SITE . '/admin/?p=antibot&ip=' . IP . '">10.99.0.9</a>'), 'the open list shows both flags of Bot Tester 2 and the IP flag (10.99.0.9)');
check((bool)preg_match('/<h3>(\d+)<\/h3><p>Open: review<\/p>/', $body, $m) && (int)$m[1] >= 1, 'the counts: ' . ($m[1] ?? '?') . ' open review');
check(str_contains($body, 'watch at 8 h without a break or 14 h in a server day; review at 12 h, 18 h, or 12 h+ 3 days in a row') && str_contains($body, 'within 300 seconds'), 'the thresholds come from the game\'s anti_bot.lua');
check(str_contains($body, 'never answers &lt;b&gt;x&lt;/b&gt;') && !str_contains($body, 'never answers <b>x</b>'), 'report text is escaped');
$filtered = $admin->get(SITE . '/admin/?p=antibot&status=open&kind=reports')['body'];
check(str_contains($filtered, 'Reported by 1 player') && !str_contains($filtered, '13.5 h of hunting without a break'), 'the kind filter (player reports only)');

// the character
$view = $admin->get(SITE . '/admin/?p=antibot&player=' . TARGET)['body'];
check(str_contains($view, 'Bot Tester 2 &mdash; level') && str_contains($view, '/botcheck Bot Tester 2'), 'the character view: name, level, the in-game commands');
check(str_contains($view, 'History (2)') && str_contains($view, '8.0 h of hunting without a break'), 'a flag with its history');
check(substr_count($view, 'height:12px;"></div></div>') === 14 && str_contains($view, '13:30 h') && str_contains($view, '#dc3545') && str_contains($view, '(today so far)') && str_contains($view, '0:00 h'), 'all 14 server days as bars (days without hunting too), the 12 h+ days in red, today marked');
check(str_contains($view, 'at the economy snapshot of'), 'the character\'s gold at the latest economy snapshot is shown');
check(str_contains($view, 'no answer, kept hunting') && str_contains($view, '12,345'), 'the GM check: no answer, kept hunting, +12,345 exp');
check(str_contains($view, 'player=14">Bot Tester 1</a> <small class="text-muted">127.0.0.1</small>') && str_contains($view, 'account 101, same last IP'), 'the report shows who reported (and from which IP); other characters on the same last IP are listed');

// a review: saved with the admin, a history line, then the flag is under "False alarms"
$token = $admin->csrf(SITE . '/admin/?p=antibot&player=' . TARGET);
$r = $admin->post(SITE . '/admin/?p=antibot', ['action' => 'review', 'flag' => $huntFlag, 'status' => 'cleared', 'note' => 'Watched him for 20 minutes: plays by hand', 'csrf_token' => $token]);
check(str_contains($r['body'], 'Saved: False alarm.'), 'review saved: ' . (str_contains($r['body'], 'Saved') ? 'yes' : 'no'));
$row = $pdo->query('SELECT `status`, `reviewed_by`, `reviewed_level`, `note` FROM `lunaris_bot_flags` WHERE `id` = ' . $huntFlag)->fetch();
check($row['status'] === 'cleared' && (int)$row['reviewed_by'] === 1 && (int)$row['reviewed_level'] === 2 && $row['note'] === 'Watched him for 20 minutes: plays by hand', 'the flag: cleared by account 1 at level 2, with the note');
check((int)one('SELECT COUNT(*) FROM `lunaris_bot_flag_log` WHERE `flag_id` = ? AND `text` = ?', [$huntFlag, 'Reviewed by account 1: False alarm - Watched him for 20 minutes: plays by hand']) === 1, 'a history line for the review');
check(str_contains($admin->get(SITE . '/admin/?p=antibot&status=cleared')['body'], '13.5 h of hunting without a break'), 'the flag is under "False alarms"');
$token = $admin->csrf(SITE . '/admin/?p=antibot');
$r = $admin->post(SITE . '/admin/?p=antibot', ['action' => 'review', 'flag' => $huntFlag, 'status' => 'deleted', 'note' => '', 'csrf_token' => $token]);
check(str_contains($r['body'], 'Unknown flag or review.') && one('SELECT `status` FROM `lunaris_bot_flags` WHERE `id` = ?', [$huntFlag]) === 'cleared', 'an unknown review is refused');
$r = $admin->post(SITE . '/admin/?p=antibot', ['action' => 'review', 'flag' => $huntFlag, 'status' => 'banned', 'note' => 'x']);
check(one('SELECT `status` FROM `lunaris_bot_flags` WHERE `id` = ?', [$huntFlag]) === 'cleared', 'a review without the CSRF token changes nothing');

// the IP: mark it as a known home, which answers its open flag
$ipView = $admin->get(SITE . '/admin/?p=antibot&ip=' . IP)['body'];
check(str_contains($ipView, 'IP 10.99.0.9') && str_contains($ipView, '3 characters from one IP') && str_contains($ipView, 'Mark as a known home or cafe'), 'the IP view: its flag and the form');
$token = $admin->csrf(SITE . '/admin/?p=antibot&ip=' . IP);
$r = $admin->post(SITE . '/admin/?p=antibot', ['action' => 'shared', 'ip' => '10.99.0.9', 'max' => 3, 'note' => 'Three brothers', 'csrf_token' => $token]);
check(str_contains($r['body'], '10.99.0.9 is a known home or cafe for up to 3 characters'), 'marked as a known home');
check((int)one('SELECT `max_chars` FROM `lunaris_shared_ips` WHERE `ip` = ?', [IP]) === 3 && one('SELECT `status` FROM `lunaris_bot_flags` WHERE `id` = ?', [$ipFlag]) === 'cleared', 'stored for the game (IP in Canary\'s byte order), the open flag answered');
$r = $admin->post(SITE . '/admin/?p=antibot', ['action' => 'shared', 'ip' => 'not an ip', 'max' => 3, 'note' => 'x', 'csrf_token' => $admin->csrf(SITE . '/admin/?p=antibot')]);
check(str_contains($r['body'], 'Give an IPv4 address and a note'), 'a wrong IP is refused');
// removing the mark: gone from the table, kept in the GM audit log with the review and the mark (website chat 2, D-W22)
$r = $admin->post(SITE . '/admin/?p=antibot', ['action' => 'unshare', 'ip' => IP, 'csrf_token' => $admin->csrf(SITE . '/admin/?p=antibot')]);
$audit = db()->query("SELECT `action`, `before`, `after` FROM `myaac_lunaris_gm_audit` WHERE `page` = 'antibot' AND (`subject` = '10.99.0.9' OR `subject` LIKE '%flag $huntFlag (player " . TARGET . ")') ORDER BY `id`")->fetchAll();
$actions = array_column($audit, 'action');
$removed = json_decode((string)(end($audit)['before'] ?? ''), true) ?: [];
check(one('SELECT COUNT(*) FROM `lunaris_shared_ips` WHERE `ip` = ?', [IP]) === 0 && $actions === ['review flag', 'mark home', 'remove home mark'] && ($removed['note'] ?? '') === 'Three brothers' && end($audit)['after'] === null
	&& str_contains($r['body'], 'Recent Changes on This Page'), 'the GM audit log keeps the review, the mark and what the removal deleted; the page shows them');

// a player account cannot open it
$player = new Browser('player');
check($player->login('@bot1', secret('bot-accounts.local.sql', '/password: (\S+)/')), 'a player logs in');
$r = $player->get(SITE . '/admin/?p=antibot');
check(!str_contains($r['body'], 'Latest player reports') && !str_contains($r['body'], '13.5 h'), 'a player account does not see the page');

cleanup($now);
echo "DONE $passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
