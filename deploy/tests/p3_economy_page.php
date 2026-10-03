<?php
// Phase 3 #8a: Admin > Economy (website/plugins/lunaris-gm/admin-pages/economy.php). Seeds 15 made-up daily snapshots
// (1-15 Sep 2031), holders for the last day and a week before, two alerts and big transfers (three accounts feeding
// one), then as the admin: the menu entry, the header numbers, the alerts and their check (saved, refusals), the weekly
// report, the 30-day chart, where the gold is, top characters/accounts, gainers, transfers and receivers, the live
// thresholds; a player account cannot open it. Cleans up. Needs the website and the database.
//   tools\php\php.exe deploy\tests\p3_economy_page.php
const SITE = 'http://localhost:8080';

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
		$this->jar = sys_get_temp_dir() . "/lunaris-economy-test-{$name}.txt";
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

$now = time();
function cleanup(int $now): void
{
	$pdo = db();
	$pdo->exec("DELETE FROM `lunaris_economy_daily` WHERE `day` BETWEEN '2031-09-01' AND '2031-09-15'");
	$pdo->exec("DELETE FROM `lunaris_economy_holders` WHERE `day` BETWEEN '2031-09-01' AND '2031-09-15'");
	$pdo->exec("DELETE FROM `lunaris_economy_alerts` WHERE `day` BETWEEN '2031-09-01' AND '2031-09-15'");
	$pdo->exec('DELETE FROM `lunaris_gold_transfers` WHERE `created_at` >= ' . ($now - 60) . ' AND `note` LIKE \'test%\'');
}
cleanup($now);
$pdo = db();

// 15 days: the world grows 10kk a day from 400kk; on the 15th it jumps 100kk
for ($d = 1; $d <= 15; $d++) {
	$total = 400000000 + $d * 10000000 + ($d === 15 ? 100000000 : 0);
	$pdo->prepare('INSERT INTO `lunaris_economy_daily` (`day`, `created_at`, `total`, `bank`, `carried`, `depot`, `inbox`, `rewards`, `market`, `houses`, `guilds`, `coins`, `coins_transferable`, `characters`, `holders`, `alerts`, `seconds`) VALUES (?, ?, ?, ?, ?, ?, 0, 0, ?, ?, 0, 12345, 0, 250, 40, ?, 1.25)')
		->execute([sprintf('2031-09-%02d', $d), $now - (15 - $d) * 86400, $total, (int)($total * 0.6), (int)($total * 0.1), (int)($total * 0.2), (int)($total * 0.05), $total - (int)($total * 0.6) - (int)($total * 0.1) - (int)($total * 0.2) - (int)($total * 0.05), $d === 15 ? 2 : 0]);
}
$pdo->exec("INSERT INTO `lunaris_economy_holders` (`day`, `player_id`, `account_id`, `level`, `name`, `gold`, `bank`, `depot`, `carried`, `houses`, `market`, `inbox`, `rewards`) VALUES
	('2031-09-15', 18, 105, 8, 'Bot Tester 5', 90000000, 80000000, 5000000, 1000000, 3000000, 500000, 300000, 200000), ('2031-09-15', 19, 106, 8, 'Bot Tester 6', 30000000, 1000000, 29000000, 0, 0, 0, 0, 0), ('2031-09-15', 20, 106, 8, 'Bot Tester 7', 5000000, 0, 5000000, 0, 0, 0, 0, 0),
	('2031-09-08', 18, 105, 8, 'Bot Tester 5', 10000000, 9000000, 1000000, 0, 0, 0, 0, 0), ('2031-09-08', 19, 106, 8, 'Bot Tester 6', 29000000, 1000000, 28000000, 0, 0, 0, 0, 0), ('2031-09-08', 16, 103, 8, 'Bot Tester 3', 4000000, 4000000, 0, 0, 0, 0, 0, 0)");
$pdo->prepare("INSERT INTO `lunaris_economy_alerts` (`day`, `kind`, `subject_id`, `subject`, `text`, `value`, `created_at`) VALUES ('2031-09-15', 'account', 105, 'Account 105 (Bot Tester 5)', 'Account 105 (Bot Tester 5) gained 80kk gold in a day <script>', 80000000, ?), ('2031-09-15', 'lowlevel', 18, 'Bot Tester 5', 'Bot Tester 5 (level 8) holds 90kk gold', 90000000, ?)")
	->execute([$now, $now]);
$alertId = (int)$pdo->query("SELECT `id` FROM `lunaris_economy_alerts` WHERE `day` = '2031-09-15' AND `kind` = 'account'")->fetchColumn();
foreach ([[14, 101], [15, 102], [16, 103]] as [$from, $account]) {
	$pdo->prepare("INSERT INTO `lunaris_gold_transfers` (`created_at`, `kind`, `from_id`, `from_account`, `from_ip`, `to_id`, `to_account`, `to_ip`, `amount`, `note`) VALUES (?, 'bank', ?, ?, 16777343, 18, 105, 0, 2500000, 'test')")
		->execute([$now - 30, $from, $account]);
}

$admin = new Browser('admin');
check($admin->login('@admin', secret('accounts.local.sql', '/email: @admin\s+password: (\S+)/')), 'the admin logs in');
$page = $admin->get(SITE . '/admin/?p=economy');
$body = $page['body'];
// rounded amounts carry the exact one on hover; the checks below read the rounded text
check(str_contains($body, '<span title="650,000,000 gold">650kk</span>') && str_contains($body, '<td class="text-muted">390,000,000</td>') && str_contains($body, '<tr><th>Total</th><th><span title="650,000,000 gold">650kk</span></th><th>650,000,000</th>'), 'exact amounts: on hover, and in "Where the gold is" (every place and the total)');
$body = preg_replace('/<span title="[\d,-]+ gold">([^<]*)<\/span>/', '$1', $body);
check($page['status'] === 200 && str_contains($body, 'Weekly report') && !str_contains($body, 'Fatal error'), 'GET /admin/?p=economy: ' . $page['status']);
check(str_contains($body, '?p=economy"') && str_contains($body, '?p=antibot"'), 'the admin menu has "Economy" and "Anti-Bot"');
check(str_contains($body, 'Latest snapshot: <b>' . date('D j M Y', strtotime('2031-09-15')) . '</b>') && str_contains($body, '<h3>650kk</h3><p>Gold in the world</p>'), 'header: the latest day and 650kk in the world');
check(str_contains($body, '<h3>+20.4%</h3><p>In a day &middot; +35.4% in a week</p>') && str_contains($body, '<h3>12,345</h3><p>Lunari on accounts</p>'), 'header: +20.4% in a day (540kk to 650kk), +35.4% in a week, 12,345 Lunari');
check((bool)preg_match('/<h3>(\d+)<\/h3><p>Open alerts<\/p>/', $body, $m) && (int)$m[1] >= 2, 'open alerts: ' . ($m[1] ?? '?'));
check(str_contains($body, 'gained 80kk gold in a day &lt;script&gt;') && !str_contains($body, 'in a day <script>'), 'alert text shown, escaped');
$d15 = date('D j M', strtotime('2031-09-15'));
$d8 = date('D j M', strtotime('2031-09-08'));
$d1 = date('D j M', strtotime('2031-09-01'));
check(str_contains($body, "<td>$d15</td><td><b>650kk</b></td><td>+170kk (+35.4%)</td>") && str_contains($body, "<td>$d8</td><td><b>480kk</b></td><td>+70kk (+17.1%)</td>") && str_contains($body, "<td>$d1</td><td><b>410kk</b></td>"), 'the weekly report: 15, 8 and 1 Sep with their changes');
// the chart: a fixed axis of 30 server days ending at the latest snapshot, one column per day with a snapshot
$columns = static function (string $body): array {
	preg_match_all('/class="gc-seg" data-day="(\d+)"/', $body, $m);
	return array_unique($m[1]);
};
preg_match('/days = (\[.*?\]), series/s', $body, $m);
$readout = json_decode($m[1] ?? '[]', true) ?: [];
$last = end($readout) ?: [];
check(substr_count($body, 'class="gc-hit"') === 30 && count($columns($body)) === 15 && str_contains($body, 'Gold in the world, last 30 days'), 'the chart: 30 day slots, 15 with a column (' . substr_count($body, 'class="gc-hit"') . ' slots, ' . count($columns($body)) . ' columns)');
check(($last['total'] ?? 0) === 650000000 && array_sum($last['parts'] ?? []) === 650000000 && ($last['change'] ?? 0) === 110000000 && str_contains($body, '15 of 30 days have a snapshot') && str_contains($body, '+240kk (+58.5%); highest 650kk, lowest 410kk'), 'the chart: the latest day reads 650kk = its four places, +110kk; the summary line');
check(str_contains($body, '<text x="') && str_contains($body, 'class="gc-label">650kk</text>') && str_contains($body, 'class="gc-tick">800kk</text>') && str_contains($body, '<span class="gc-swatch" style="background:#2a78d6"></span>Bank <b>390kk</b>'), 'the chart: the latest total on its column, an 800kk axis, the legend with each place');
preg_match_all('/<tr style="white-space: nowrap;"><td>(\w{3} \d+ \w{3} \d{4})<\/td><td><b>([\d,]+)<\/b><\/td><td>[^<]*<\/td><td>([\d,]+)<\/td><td>([\d,]+)<\/td><td>([\d,]+)<\/td><td>([\d,]+)<\/td><\/tr>/', $body, $t, PREG_SET_ORDER);
$n = static fn(string $s): int => (int)str_replace(',', '', $s);
check(count($t) === 15 && !array_filter($t, static fn($r) => $n($r[3]) + $n($r[4]) + $n($r[5]) + $n($r[6]) !== $n($r[2])), 'the chart as a table: 15 days, every row adds up');
$ninety = $admin->get(SITE . '/admin/?p=economy&range=90')['body'];
check(substr_count($ninety, 'class="gc-hit"') === 90 && str_contains($ninety, 'Gold in the world, last 90 days'), 'the chart: 90 days on request');
// a day without a snapshot: a gap with its mark, and the change is measured from the last snapshot before
$pdo->exec("DELETE FROM `lunaris_economy_daily` WHERE `day` = '2031-09-14'");
$gap = $admin->get(SITE . '/admin/?p=economy')['body'];
$gap = preg_replace('/<span title="[\d,-]+ gold">([^<]*)<\/span>/', '$1', $gap);
check(str_contains($gap, 'class="gc-none"') && count($columns($gap)) === 14 && str_contains($gap, '<p>Since ' . date('D j M', strtotime('2031-09-13')) . ' &middot;'), 'a missing day: a gap with its mark, "Since ' . date('D j M', strtotime('2031-09-13')) . '" in the header');
check(str_contains($body, '<tr><td>Bank</td><td>390kk</td>') && str_contains($body, '<td>60.0%</td>') && str_contains($body, '<tr><td>Houses</td>'), 'where the gold is: bank 390kk (60%), houses listed');
check((bool)preg_match('/<td>1<\/td><td><a href="[^"]+player=18">Bot Tester 5<\/a><\/td><td>8<\/td><td>105<\/td><td><b>90kk<\/b><\/td><td>80kk<\/td><td>5kk<\/td><td>1kk<\/td><td>3kk<\/td><td>1kk<\/td><td>\+80kk<\/td>/', $body), 'top characters: Bot Tester 5 first, 90kk = bank 80kk + depot 5kk + carried 1kk + house 3kk + other 1kk, +80kk in a week');
check(str_contains($body, 'The 3 characters with gold hold 125kk (the top 3: 125kk, 100.0%); guild banks hold 0. Together: 125kk = gold in the world') && str_contains($body, 'does not add up with 650kk'), 'the reconciliation line (made-up data does not add up, and says so)');
check((bool)preg_match('/<td>106<\/td><td><a href="[^"]+player=19">Bot Tester 6<\/a> <small class="text-muted">\+1 more<\/small><\/td><td><b>35kk<\/b><\/td><td>\+6kk<\/td>/', $body), 'top accounts: account 106 = Bot Tester 6 +1 more character, 35kk, +6kk');
check(str_contains($body, 'Biggest gainers since ' . $d8) && (bool)preg_match('/Bot Tester 5<\/a><\/td><td>8<\/td><td><b>\+80kk<\/b><\/td><td>10kk &rarr; 90kk<\/td>/', $body), 'gainers: Bot Tester 5 +80kk (10kk to 90kk)');
check(str_contains($body, 'Biggest drops since ' . $d8) && (bool)preg_match('/Bot Tester 3<\/a><\/td><td>8<\/td><td><b>-4kk<\/b><\/td><td>4kk &rarr; 0<\/td>/', $body), 'drops: Bot Tester 3 -4kk (it holds no gold now, so it has no row today)');
check(str_contains($body, 'Fed by many accounts') && str_contains($body, 'Bot Tester 5</a>)</td><td><b>3</b></td><td>3</td><td>7.5kk</td>'), 'receivers: account 105 fed by 3 accounts, 7.5kk');
check(substr_count($body, '<td>bank</td>') === 3 && str_contains($body, '<b>2.5kk</b>'), 'the three 2.5kk transfers listed');
check(str_contains($body, '+20% in a day, once the world holds 500kk') && str_contains($body, 'below level 50 holding 10kk'), 'the thresholds come from the game\'s economy.lua');

// checking an alert
$token = $admin->csrf(SITE . '/admin/?p=economy');
$r = $admin->post(SITE . '/admin/?p=economy', ['action' => 'review', 'alert' => $alertId, 'status' => 'checked', 'note' => 'Sold his house, fine', 'csrf_token' => $token]);
check(str_contains($r['body'], 'Saved: Checked.'), 'alert checked');
$row = $pdo->query('SELECT `status`, `reviewed_by`, `note` FROM `lunaris_economy_alerts` WHERE `id` = ' . $alertId)->fetch();
check($row['status'] === 'checked' && (int)$row['reviewed_by'] === 1 && $row['note'] === 'Sold his house, fine', 'saved with the admin and the note');
check(str_contains($admin->get(SITE . '/admin/?p=economy&status=checked')['body'], 'Sold his house, fine'), 'listed under "Checked" with the note');
// the GM audit log keeps the review (website chat 2, D-W22), then this test's row goes
$audit = $pdo->query("SELECT `before`, `after` FROM `myaac_lunaris_gm_audit` WHERE `page` = 'economy' AND `subject` = 'Account jump alert $alertId'")->fetchAll();
check(count($audit) === 1 && (json_decode((string)$audit[0]['after'], true)['note'] ?? '') === 'Sold his house, fine' && (json_decode((string)$audit[0]['before'], true)['status'] ?? '') === 'open', 'the GM audit log keeps the review, before and after');
$pdo->exec("DELETE FROM `myaac_lunaris_gm_audit` WHERE `page` = 'economy' AND `subject` = 'Account jump alert $alertId'");
$r = $admin->post(SITE . '/admin/?p=economy', ['action' => 'review', 'alert' => $alertId, 'status' => 'gone', 'csrf_token' => $admin->csrf(SITE . '/admin/?p=economy')]);
check(str_contains($r['body'], 'Unknown alert or review.'), 'an unknown check is refused');
$admin->post(SITE . '/admin/?p=economy', ['action' => 'review', 'alert' => $alertId, 'status' => 'false', 'note' => 'x']);
check($pdo->query('SELECT `status` FROM `lunaris_economy_alerts` WHERE `id` = ' . $alertId)->fetchColumn() === 'checked', 'without the CSRF token nothing changes');

$player = new Browser('player');
check($player->login('@bot1', secret('bot-accounts.local.sql', '/password: (\S+)/')), 'a player logs in');
$r = $player->get(SITE . '/admin/?p=economy');
check(!str_contains($r['body'], 'Weekly report') && !str_contains($r['body'], '650kk'), 'a player account does not see the page');

cleanup($now);
echo "DONE $passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
