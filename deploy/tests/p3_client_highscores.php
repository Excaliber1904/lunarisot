<?php
// Phase 3 #11: the client's Cyclopedia Highscores and the website show the same numbers. Logs "Test Sorcerer" in with
// the 15.11 protocol, asks the game for each list exactly like the client (packet 0xB1: category, vocation, page, 30
// entries), and compares every character the game sends with the website's snapshot (lunaris_highscores, rebuilt
// first): the same points and the client's shared place (the website numbers every character 1, 2, 3...; the client
// gives equal points one place, which the snapshot keeps in rank_all), the same number of characters (pages), the vocation filter's own ranks, no staff
// character (group 4+, the staff account's Samples) anywhere. Also records what the client cannot show: the game
// offers only these nine categories and answers the others with the experience list (C++, Blocked in the tracker).
// Needs the game server, the website and the database.
//   tools\php\php.exe deploy\tests\p3_client_highscores.php
declare(strict_types=1);
require dirname(__DIR__, 2) . '/setup/tibia-protocol.php';
const SITE = 'http://localhost:8080';

$R = dirname(__DIR__, 2);
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', file_get_contents("$R/server/config.lua"), $m);
$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
preg_match('/^serverName\s*=\s*"([^"]*)"/m', file_get_contents("$R/server/config.lua"), $m);
$world = $m[1] ?? 'LunarisOT';

final class Reader
{
	public function __construct(public string $b, public int $p = 0) {}
	public function u8(): int { return ord($this->b[$this->p++]); }
	public function u16(): int { $v = unpack('v', substr($this->b, $this->p, 2))[1]; $this->p += 2; return $v; }
	public function u32(): int { $v = unpack('V', substr($this->b, $this->p, 4))[1]; $this->p += 4; return $v; }
	public function u64(): int { $v = unpack('P', substr($this->b, $this->p, 8))[1]; $this->p += 8; return $v; }
	public function str(): string { $l = $this->u16(); $s = substr($this->b, $this->p, $l); $this->p += $l; return $s; }
}

// the website's lists first (forced fresh), so both sides read the same saved data
$pdo->exec('DELETE FROM `lunaris_highscores_meta`');
$lists = ['experience' => 0, 'fist' => 1, 'club' => 2, 'sword' => 3, 'axe' => 4, 'distance' => 5, 'shielding' => 6, 'fishing' => 7, 'magic' => 8];
foreach (array_keys($lists) as $list) {
	$code = 0;
	$ctx = stream_context_create(['http' => ['ignore_errors' => true, 'timeout' => 30]]);
	$body = file_get_contents(SITE . '/highscores/' . $list . '/all', false, $ctx);
	if (!check(is_string($body) && str_contains($body, 'Highscores: '), "website /highscores/$list answers")) {
		exit(1);
	}
}

preg_match('/email: @player1\s+password: (\S+)/', file_get_contents("$R/setup/accounts.local.sql"), $m);
$client = new TibiaGameClient('127.0.0.1', 7172, TibiaGameClient::keyPath("$R/server"));
if (!check($client->login('@player1', $m[1] ?? '', 'Test Sorcerer'), 'Test Sorcerer logs in (15.11 protocol)')) {
	exit(1);
}
usleep(1500000);
$client->drain();

$ask = static function (int $category, int $vocation, int $page, int $perPage, int $type = 0) use ($client, $world): ?array {
	$client->send("\xB1" . chr($type) . chr($category) . pack('V', $vocation) . pack('v', strlen($world)) . $world . "\x00\x00" . ($type === 0 ? pack('v', $page) : '') . chr($perPage));
	$end = microtime(true) + 5;
	while (microtime(true) < $end) {
		foreach ($client->drain() as $msg) {
			for ($pos = strpos($msg, "\xB1"); $pos !== false; $pos = strpos($msg, "\xB1", $pos + 1)) {
				try {
					$r = new Reader($msg, $pos + 1);
					if ($r->u8() !== 0) {
						return ['nodata' => true];
					}
					$r->u8();
					if ($r->str() !== $world) {
						continue;
					}
					$r->str();
					$r->u8();
					$r->u8();
					$vocations = [];
					for ($i = 0, $n = $r->u8(); $i < $n; $i++) {
						$id = $r->u32();
						$vocations[$id] = $r->str();
					}
					$r->u32();
					$categories = [];
					for ($i = 0, $n = $r->u8(); $i < $n; $i++) {
						$id = $r->u8();
						$categories[$id] = $r->str();
					}
					$selected = $r->u8();
					$pg = $r->u16();
					$pages = $r->u16();
					$rows = [];
					for ($i = 0, $n = $r->u8(); $i < $n; $i++) {
						$rows[] = ['rank' => $r->u32(), 'name' => $r->str(), 'title' => $r->str(), 'vocation' => $r->u8(), 'world' => $r->str(), 'level' => $r->u16(), 'me' => $r->u8(), 'points' => $r->u64()];
					}
					return compact('vocations', 'categories', 'selected', 'pg', 'pages', 'rows');
				} catch (Throwable) {
				}
			}
		}
		usleep(100000);
	}
	return null;
};

$snapshot = static function (string $list) use ($pdo): array {
	$stmt = $pdo->prepare('SELECT `name`, `value`, `rank_all`, `rank_voc`, `vocation_base`, `level` FROM `lunaris_highscores` WHERE `list` = ?');
	$stmt->execute([$list]);
	$out = [];
	foreach ($stmt->fetchAll() as $r) {
		$out[$r['name']] = $r;
	}
	return $out;
};
$staffNames = $pdo->query('SELECT `name` FROM `players` WHERE `group_id` >= 4')->fetchAll(PDO::FETCH_COLUMN);
check(!(int)$pdo->query('SELECT COUNT(*) FROM `players` p JOIN `accounts` a ON a.`id` = p.`account_id` WHERE a.`type` >= 4 AND p.`group_id` < 4')->fetchColumn(), 'no character of a staff account is below the gamemaster group (the game lists group 0-3)');

$first = true;
foreach ($lists as $list => $category) {
	$reply = $ask($category, 0xFFFFFFFF, 1, 30);
	if (!check($reply !== null && !isset($reply['nodata']), "the game answers the client for $list")) {
		continue;
	}
	if ($first) {
		check(array_values($reply['categories']) === ['Experience Points', 'Fist Fighting', 'Club Fighting', 'Sword Fighting', 'Axe Fighting', 'Distance Fighting', 'Shielding', 'Fishing', 'Magic Level'], 'the client is offered the nine categories: ' . implode(', ', $reply['categories']));
		$first = false;
	}
	$site = $snapshot($list);
	$same = true;
	$bad = [];
	foreach ($reply['rows'] as $row) {
		$w = $site[$row['name']] ?? null;
		if ($w === null || (int)$w['rank_all'] !== $row['rank'] || (int)$w['value'] !== $row['points']) {
			$same = false;
			$bad[] = $row['name'] . ' client ' . $row['rank'] . '/' . $row['points'] . ' site ' . ($w ? $w['rank_all'] . '/' . $w['value'] : 'missing');
		}
	}
	$pagesSite = (int)ceil(count($site) / 30);
	check($same && count($reply['rows']) === min(30, count($site)) && $reply['pages'] === $pagesSite, sprintf('%s: the %d characters the client gets have the website\'s points and shared place; %d pages both%s', $list, count($reply['rows']), $reply['pages'], $bad ? ' (' . implode('; ', array_slice($bad, 0, 3)) . ')' : ''));
	check(!array_intersect(array_column($reply['rows'], 'name'), $staffNames), "$list: no staff character in the client's list");
	usleep(700000);
}

// the vocation filter: the client's Sorcerer list (client vocation id 3) = the website's sorcerers with their own ranks
$reply = $ask(0, 3, 1, 30);
$site = array_filter($snapshot('experience'), static fn($r) => (int)$r['vocation_base'] === 1);
$ok = $reply !== null && !isset($reply['nodata']) && count($reply['rows']) === count($site);
foreach ($reply['rows'] ?? [] as $row) {
	$ok = $ok && isset($site[$row['name']]) && (int)$site[$row['name']]['rank_voc'] === $row['rank'];
}
check($ok, 'vocation filter (sorcerers): the same characters with the same ranks within the vocation (' . count($reply['rows'] ?? []) . ')');
usleep(700000);

// "our rank" (the client's own-rank button): the page with Test Sorcerer marked
$reply = $ask(0, 0xFFFFFFFF, 1, 5, 1);
$me = array_values(array_filter($reply['rows'] ?? [], static fn($r) => $r['me'] === 1));
$site = $snapshot('experience');
check(count($me) === 1 && $me[0]['name'] === 'Test Sorcerer' && (int)$site['Test Sorcerer']['rank_all'] === $me[0]['rank'], 'the client\'s own rank: Test Sorcerer at ' . ($me[0]['rank'] ?? '?') . ', the website says ' . ($site['Test Sorcerer']['rank_all'] ?? '?'));
usleep(700000);

// what the client cannot show (C++): other categories come back as the experience list
$reply = $ask(9, 0xFFFFFFFF, 1, 30);
check($reply !== null && ($reply['selected'] ?? -1) === 0, 'asking for Loyalty Points (9) returns the experience list (C++; the website has the list)');

$client->logout();
usleep(500000);
$client->close();
echo "DONE $passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
