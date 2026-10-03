<?php
// Phase 3 #6: the Hall of Fame on the website (plugin lunaris-rankings: /halloffame and the character page; plugin
// lunaris-gm: Admin > Hall of Fame). Seeds made-up records dated 2031 (so they are the newest and easy to remove):
// level 100 reached by four characters of four vocations, level 150 with a voided earlier record, magic level 50,
// a quest, Elite Hunter, a deleted character, two Grorlam kills (a team of two, then another), a voided kill and a
// name with HTML. Checks every box, the first, the next two and "reached by", the vocation grid, the next mark, the
// boss tabs and "not defeated yet", quests with nobody yet, escaping, times in the visitor's zone, the character
// page's box, and the GM's void and restore (the next one moves up; the reason and the GM are kept; the game is told
// through lunaris_hof_meta). Cleans up. Needs the website, the database and the game's tables.
//   tools\php\php.exe deploy\tests\p3_halloffame_page.php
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

final class Browser
{
	private string $jar;

	public function __construct(string $name)
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-hof-' . $name . '-' . getmypid() . '.txt';
		@unlink($this->jar);
	}

	public function request(string $method, string $url, array $form = []): array
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
		if ($method === 'POST') {
			curl_setopt($ch, CURLOPT_POST, true);
			curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($form));
		}
		$body = (string)curl_exec($ch);
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return ['status' => $status, 'body' => $body];
	}

	public function get(string $url): array
	{
		return $this->request('GET', $url);
	}

	public function csrf(string $url): string
	{
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->get($url)['body'], $m);
		return $m[1] ?? '';
	}

	public function login(string $email, string $password): bool
	{
		$this->request('POST', SITE . '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $this->csrf(SITE . '/account/manage')]);
		return str_contains($this->get(SITE . '/account/manage')['body'], 'Lunari and VIP');
	}
}

function secret(string $pattern): string
{
	preg_match($pattern, file_get_contents(dirname(__DIR__, 2) . '/setup/accounts.local.sql'), $m);
	return $m[1] ?? '';
}

$pdo = db();
$T = 1950000000; // 2031: newer than anything real, removed afterwards
$cleanup = static function () use ($pdo, $T): void {
	// the page keeps its data a minute in MyAAC's file cache (key lunaris_hof_page)
	array_map('unlink', glob(dirname(__DIR__, 2) . '/website/system/cache/*' . sha1('lunaris_hof_page')) ?: []);
	$pdo->exec("DELETE FROM `lunaris_hof_marks` WHERE `achieved_at` >= $T");
	$pdo->exec("DELETE m FROM `lunaris_hof_kill_members` m JOIN `lunaris_hof_kills` k ON k.`id` = m.`kill_id` WHERE k.`killed_at` >= $T");
	$pdo->exec("DELETE FROM `lunaris_hof_kills` WHERE `killed_at` >= $T");
};
foreach (['lunaris_hof_marks', 'lunaris_hof_kills', 'lunaris_hof_subjects', 'lunaris_monster_races'] as $table) {
	try {
		$pdo->query("SELECT 1 FROM `$table` LIMIT 1");
	} catch (PDOException) {
		check(false, "the game's table $table exists (start the game server once)");
		exit(1);
	}
}
$cleanup();
$p = [];
foreach ($pdo->query("SELECT `id`, `name`, `vocation`, `level` FROM `players` WHERE `name` LIKE 'Bot Tester %'") as $r) {
	$p[$r['name']] = $r;
}
$mark = static function (string $subject, string $kind, string $name, int $time, int $voided = 0, int $playerId = 0, int $vocation = 0) use ($pdo, $p): void {
	$player = $p[$name] ?? ['id' => $playerId, 'vocation' => $vocation, 'level' => 200];
	$base = [5 => 1, 6 => 2, 7 => 3, 8 => 4, 10 => 9][(int)$player['vocation']] ?? (int)$player['vocation'];
	$pdo->prepare('INSERT INTO `lunaris_hof_marks` (`subject`, `kind`, `player_id`, `name`, `level`, `vocation`, `vocation_base`, `achieved_at`, `beta`, `voided_at`, `voided_by`, `void_reason`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?)')
		->execute([$subject, $kind, (int)$player['id'], $name, (int)$player['level'], (int)$player['vocation'], $base, $time, $voided, $voided ? 1 : 0, $voided ? 'bug abuse' : '']);
};
// Bot Tester 3 sorcerer, 4 druid, 5 knight, 2 paladin (vocations of the test characters)
$mark('level:100', 'level', 'Bot Tester 3', $T + 10);
$mark('level:100', 'level', 'Bot Tester 5', $T + 20);
$mark('level:100', 'level', 'Bot Tester 2', $T + 30);
$mark('level:100', 'level', 'Bot Tester 4', $T + 40);
$mark('level:150', 'level', 'Bot Tester 3', $T + 50, $T + 60);
$mark('level:150', 'level', 'Bot Tester 5', $T + 70);
$mark('level:200', 'level', 'Gone Hero', $T + 80, 0, 999999001, 8);
$mark('magic:50', 'skill', 'Bot Tester 3', $T + 90);
$mark('quest:inquisition', 'quest', 'Bot Tester 4', $T + 100);
$mark('hunt:elite-hunter', 'hunt', 'Bot Tester 6', $T + 110);
$killId = (int)$pdo->query('SELECT COALESCE(MAX(`id`), 0) FROM `lunaris_hof_kills`')->fetchColumn() + 1000;
$pdo->exec("INSERT INTO `lunaris_hof_kills` (`id`, `race_id`, `boss`, `class`, `killed_at`, `beta`, `voided_at`, `voided_by`, `void_reason`) VALUES
	($killId, 205, 'Grorlam', 'Nemesis', " . ($T + 120) . ", 1, 0, 0, ''), (" . ($killId + 1) . ", 205, 'Grorlam', 'Nemesis', " . ($T + 130) . ", 1, 0, 0, ''), (" . ($killId + 2) . ", 764, 'Robby the Reckless', 'Nemesis', " . ($T + 140) . ", 1, " . ($T + 150) . ", 1, 'test')");
$pdo->prepare('INSERT INTO `lunaris_hof_kill_members` (`kill_id`, `player_id`, `name`, `level`, `vocation`, `share`) VALUES (?, ?, ?, 20, 1, 60), (?, ?, ?, 20, 2, 40), (?, ?, ?, 20, 4, 70), (?, 999999002, ?, 20, 4, 30), (?, ?, ?, 20, 4, 100)')
	->execute([$killId, $p['Bot Tester 3']['id'], 'Bot Tester 3', $killId, $p['Bot Tester 4']['id'], 'Bot Tester 4', $killId + 1, $p['Bot Tester 5']['id'], 'Bot Tester 5', $killId + 1, '<b>Evil</b>', $killId + 2, $p['Bot Tester 6']['id'], 'Bot Tester 6']);
array_map('unlink', glob(dirname(__DIR__, 2) . '/website/system/cache/*' . sha1('lunaris_hof_page')) ?: []);

$web = new Browser('guest');
$page = $web->get(SITE . '/halloffame?class=nemesis');
$body = $page['body'];
check($page['status'] === 200 && !str_contains($body, 'Fatal error') && !str_contains($body, 'Warning: '), 'GET /halloffame: ' . $page['status']);
$boxes = ['Latest Firsts', 'Level Marks', 'First of Each Vocation', 'Skill Marks', 'Bosses', 'Quests', 'Hunting', 'How the Hall of Fame Works'];
check(count(array_filter($boxes, static fn($b) => str_contains($body, '>' . $b . '<'))) === count($boxes), 'every box: ' . implode(', ', $boxes));

// the latest firsts: newest first (the first Grorlam kill, Elite Hunter, the quest, magic level 50, ...)
$latest = substr($body, strpos($body, 'Latest Firsts'), 12000);
$order = ['First to defeat Grorlam', 'First to become an Elite Hunter', 'First to complete The Inquisition', 'First to reach magic level 50', 'First to reach level 200'];
$positions = array_map(static fn($t) => strpos($latest, $t), $order);
check(!in_array(false, $positions, true) && $positions === array_values(array_unique($positions)) && $positions == (function ($x) { sort($x); return $x; })($positions), 'latest firsts, newest first: ' . implode(' > ', $order));
check(str_contains($latest, 'First knight to reach level 100') && str_contains($latest, 'First paladin to reach level 100') && !str_contains($latest, 'First sorcerer to reach level 100'), 'the vocation firsts are listed, not the overall first again');

// level marks
$levels = substr($body, strpos($body, 'Level Marks'), 8000);
check((bool)preg_match('/<b>Level 100<\/b><\/td><td valign="top"><a href="[^"]+">Bot Tester 3<\/a><br\/><span class="lunaris-muted">Level \d+ [^<]+<\/span> <span class="hof-beta"[^>]*>beta<\/span><\/td><td valign="top"><time[^>]+>[^<]+<\/time><\/td><td valign="top">2\. <a href="[^"]+">Bot Tester 5<\/a><br\/>3\. <a href="[^"]+">Bot Tester 2<\/a><\/td><td valign="top">4<\/td>/', $levels), 'level 100: first Bot Tester 3 (level, vocation, beta, time), then 2. Bot Tester 5, 3. Bot Tester 2, reached by 4');
check((bool)preg_match('/<b>Level 150<\/b><\/td><td valign="top"><a href="[^"]+">Bot Tester 5<\/a>.*?<td valign="top">1<\/td>/s', $levels), 'level 150: the voided record is left out, Bot Tester 5 moved up (reached by 1)');
check(str_contains($levels, '<b>Level 200</b></td><td valign="top">Gone Hero<br/>'), 'a deleted character keeps its name, without a link');
check(str_contains($levels, 'Next: <b>level 250</b>'), 'the next mark: level 250');
$grid = substr($body, strpos($body, 'First of Each Vocation'), 4000);
check((bool)preg_match('/<b>100<\/b><\/td><td valign="top"><a[^>]+>Bot Tester 5<\/a>.*?<td valign="top"><a[^>]+>Bot Tester 2<\/a>.*?<td valign="top"><a[^>]+>Bot Tester 3<\/a>.*?<td valign="top"><a[^>]+>Bot Tester 4<\/a>.*?<td valign="top"><span class="lunaris-muted">-<\/span><\/td><\/tr>/s', $grid), 'first of each vocation at 100: knight Bot Tester 5, paladin 2, sorcerer 3, druid 4, monk nobody');
check(str_contains(substr($body, strpos($body, 'Skill Marks'), 3000), '<b>Magic Level 50</b>'), 'skill marks: magic level 50');

// bosses
$bosses = substr($body, strpos($body, '>Bosses<'), 20000);
check((bool)preg_match('/<b>Nemesis \d+\/\d+<\/b>/', $bosses) && str_contains($bosses, '?class=archfoe#bosses') && str_contains($bosses, '?class=bane#bosses'), 'boss tabs with defeated/all counts');
check((bool)preg_match('/<b>Grorlam<\/b><\/span><\/td><td valign="top"><a[^>]+>Bot Tester 3<\/a> <span class="lunaris-muted">60%<\/span>, <a[^>]+>Bot Tester 4<\/a> <span class="lunaris-muted">40%<\/span>.*?2\. <a[^>]+>Bot Tester 5<\/a> \+1/s', $bosses), 'Grorlam: the first team with shares (Bot Tester 3 60%, 4 40%), then the second kill (Bot Tester 5 +1)');
check((bool)preg_match('/Not Defeated Yet<\/b> \(\d+\):.*<span>Robby the Reckless<\/span>/s', $bosses), 'a voided kill leaves the boss "not defeated yet"');
// owner, 2026-10-02: the creature pictures move here too (the creature pages' picture, HallOfFame::picture)
check(str_contains($bosses, 'images/monsters/animated/grorlam.gif') && !preg_match('#images/monsters/(?!animated/)[^"]+\.gif#', $bosses), 'the bosses are pictured with their animated pictures');
$count = (int)$pdo->query("SELECT COUNT(*) FROM `lunaris_monster_races` WHERE `boss_class` = 'Nemesis'")->fetchColumn();
check(str_contains($bosses, '/' . $count . '</b>'), "the nemesis tab counts all $count nemeses of the game");
$ok = true;
$sum = 0;
foreach (['archfoe', 'bane'] as $class) {
	$ok = $ok && str_contains($web->get(SITE . '/halloffame?class=' . $class)['body'], '<b>' . ucfirst($class) . ' ');
}
check($ok, 'the archfoe and bane tabs open');

// quests and hunting
$quests = substr($body, strpos($body, '>Quests<'), strpos($body, '>Hunting<') - strpos($body, '>Quests<'));
$subjects = (int)$pdo->query("SELECT COUNT(*) FROM `lunaris_hof_subjects` WHERE `kind` = 'quest'")->fetchColumn();
check(substr_count($quests, '<tr style=') === $subjects && str_contains($quests, '<b>The Inquisition</b></td><td valign="top"><a') && substr_count($quests, 'Nobody yet') === $subjects - 1, "quests: all $subjects listed, The Inquisition's first shown, the rest 'Nobody yet'");
check(str_contains(substr($body, strpos($body, '>Hunting<'), 6000), '<b>Elite Hunter</b></td><td valign="top"><a'), 'hunting: Elite Hunter');

// escaping and times
check(!str_contains($body, '<b>Evil</b>'), 'no raw HTML from a name on the page');
check(substr_count($body, '<time class="lunaris-time"') >= 10 && str_contains($body, "var serverZone = '"), 'times in server time, with the visitor\'s own added by the script');

// the character page
$char = $web->get(SITE . '/characters/Bot+Tester+3')['body'];
check(str_contains($char, 'class="lx-char__record lx-char__fame"') && str_contains($char, 'First to reach level 100') && str_contains($char, 'First to reach magic level 50') && str_contains($char, 'First to defeat Grorlam (team of 2)') && str_contains($char, '3 Hall of Fame firsts in all'), 'Bot Tester 3\'s page: its 3 firsts (level 100, magic level 50, Grorlam with a team of 2)');
$char5 = $web->get(SITE . '/characters/Bot+Tester+5')['body'];
check(str_contains($char5, 'First knight to reach level 100') && str_contains($char5, 'First to reach level 150') && !str_contains($char5, 'Grorlam'), 'Bot Tester 5\'s page: first knight to 100, first to 150; the second Grorlam kill is not a first');
check(!str_contains($web->get(SITE . '/characters/Bot+Tester+7')['body'], 'lx-char__fame'), 'a character without firsts has no Hall of Fame section');

// the GM's void and restore
$admin = new Browser('admin');
check($admin->login('@admin', secret('/email: @admin\s+password: (\S+)/')), 'the admin logs in');
$adminPage = $admin->get(SITE . '/admin/?p=halloffame')['body'];
check(str_contains($adminPage, '?p=halloffame"') && str_contains($adminPage, 'Level 100') && str_contains($adminPage, 'Bot Tester 3'), 'Admin > Hall of Fame lists the records');
$killsPage = $admin->get(SITE . '/admin/?p=halloffame&show=bosses')['body'];
check(str_contains($killsPage, '&lt;b&gt;Evil&lt;/b&gt;') && !str_contains($killsPage, '<b>Evil</b>') && str_contains($killsPage, 'Grorlam'), 'boss kills with every team member, names escaped');
$record = (int)$pdo->query("SELECT `id` FROM `lunaris_hof_marks` WHERE `subject` = 'level:100' AND `achieved_at` = " . ($T + 10))->fetchColumn();
$version = (int)$pdo->query('SELECT `version` FROM `lunaris_hof_meta` WHERE `id` = 1')->fetchColumn();
$r = $admin->request('POST', SITE . '/admin/?p=halloffame', ['action' => 'void', 'type' => 'mark', 'id' => $record, 'reason' => '', 'csrf_token' => $admin->csrf(SITE . '/admin/?p=halloffame')]);
check(str_contains($r['body'], 'Say why it is voided'), 'voiding needs a reason');
$r = $admin->request('POST', SITE . '/admin/?p=halloffame', ['action' => 'void', 'type' => 'mark', 'id' => $record, 'reason' => 'Bug abuse', 'csrf_token' => $admin->csrf(SITE . '/admin/?p=halloffame')]);
$row = $pdo->query("SELECT `voided_at`, `voided_by`, `void_reason` FROM `lunaris_hof_marks` WHERE `id` = $record")->fetch();
check(str_contains($r['body'], 'Voided: Bot Tester 3: Level 100') && (int)$row['voided_at'] > 0 && (int)$row['voided_by'] === 1 && $row['void_reason'] === 'Bug abuse' && (int)$pdo->query('SELECT `version` FROM `lunaris_hof_meta` WHERE `id` = 1')->fetchColumn() === $version + 1, 'void: kept with the reason and the GM; the game is told (version +1)');
$after = $web->get(SITE . '/halloffame')['body'];
check((bool)preg_match('/<b>Level 100<\/b><\/td><td valign="top"><a href="[^"]+">Bot Tester 5<\/a>.*?<td valign="top">3<\/td>/s', substr($after, strpos($after, 'Level Marks'), 8000)), 'on the page: Bot Tester 5 moved up, reached by 3');
$r = $admin->request('POST', SITE . '/admin/?p=halloffame&show=voided', ['action' => 'restore', 'type' => 'mark', 'id' => $record, 'csrf_token' => $admin->csrf(SITE . '/admin/?p=halloffame&show=voided')]);
check(str_contains($r['body'], 'Restored:') && (int)$pdo->query("SELECT `voided_at` FROM `lunaris_hof_marks` WHERE `id` = $record")->fetchColumn() === 0, 'restore');
// the GM audit log (website chat 2, D-W22): the restore cleared who voided and why from the record, the log keeps both
$audit = $pdo->query("SELECT `action`, `account_id`, `before`, `after` FROM `myaac_lunaris_gm_audit` WHERE `page` = 'halloffame' AND `subject` LIKE '%(mark $record)' ORDER BY `id`")->fetchAll();
$voidAfter = json_decode((string)($audit[0]['after'] ?? ''), true) ?: [];
$restoreBefore = json_decode((string)($audit[1]['before'] ?? ''), true) ?: [];
check(count($audit) === 2 && $audit[0]['action'] === 'void' && $audit[1]['action'] === 'restore' && (int)$audit[0]['account_id'] === 1 && ($voidAfter['void_reason'] ?? '') === 'Bug abuse'
	&& ($restoreBefore['void_reason'] ?? '') === 'Bug abuse' && (int)($restoreBefore['voided_by'] ?? 0) === 1, 'the audit log keeps the void (reason, GM) and what the restore cleared');
check(str_contains($r['body'], 'Recent Changes on This Page') && str_contains($r['body'], 'Bug abuse'), 'Admin > Hall of Fame shows the recent changes, the reason included');
$pdo->exec("DELETE FROM `myaac_lunaris_gm_audit` WHERE `page` = 'halloffame' AND `subject` LIKE '%(mark $record)'"); // the test's own rows only
$r = $admin->request('POST', SITE . '/admin/?p=halloffame', ['action' => 'void', 'type' => 'kill', 'id' => $killId, 'reason' => 'Test kill']);
check((int)$pdo->query("SELECT `voided_at` FROM `lunaris_hof_kills` WHERE `id` = $killId")->fetchColumn() === 0, 'without the CSRF token nothing changes');
$player = new Browser('player');
$player->login('@player1', secret('/email: @player1\s+password: (\S+)/'));
check(!str_contains($player->get(SITE . '/admin/?p=halloffame')['body'], 'Place 1 is the first'), 'a player account cannot open it');

$cleanup();
echo "DONE $passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
