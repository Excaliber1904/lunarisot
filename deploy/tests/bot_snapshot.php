<?php
// Records a test character's state in the database and compares it later (memory: quest-bot-testing, "DB snapshot
// helper"): the players row, the account row, storages, every item table (by content: the save renumbers pid/sid),
// KV keys of the player and its account, bestiary/bosstiary, charms, prey, task hunting, wheel, spells, deaths, kills.
// Run it with the character logged out (run.ps1 logs the bots out at its end) so the database holds its last save.
//   tools\php\php.exe deploy\tests\bot_snapshot.php save <file.json> ["Bot Tester 1"]
//   tools\php\php.exe deploy\tests\bot_snapshot.php compare <file.json> ["Bot Tester 1"]
// compare prints every difference and exits 1 when something that should not change did; the columns that move by
// themselves (logins, online time, stamina, regeneration, conditions) are listed as "info" only.
// A compare reads only the columns the "before" file has (the quality gate chat, 2026-10-15; the reward wall chat's
// finding (14)): a column added to a table since (an ALTER TABLE of a test or an update) is "info", not a change of the
// character. A file saved before this rule (no "columns" in it) gives its item tables' columns by its rows; its fingerprint
// tables (an md5 of whole rows) cannot, so a column added there since still shows: take a new snapshot.
// Its test: deploy/tests/tools_bot_snapshot.php (no database: the functions below take a row source).
declare(strict_types=1);

const VOLATILE = ['lastlogin', 'lastlogout', 'lastip', 'onlinetime', 'conditions', 'stamina', 'offlinetraining_time', 'health', 'mana', 'soul', 'lastday', 'istutorial'];
const ITEM_TABLES = ['player_items', 'player_depotitems', 'player_inboxitems', 'player_rewards', 'player_stash'];
const PRINT_TABLES = ['player_bosstiary', 'player_charms', 'player_prey', 'player_taskhunt', 'player_wheeldata', 'player_spells', 'player_kills', 'player_deaths', 'player_hirelings'];

function rows(PDO $pdo, string $sql, array $args = []): array
{
	$q = $pdo->prepare($sql);
	$q->execute($args);
	return $q->fetchAll();
}

function snapValue($v)
{
	return is_string($v) && !mb_check_encoding($v, 'UTF-8') ? 'md5:' . md5($v) : $v;
}

// $rows(sql, args) gives the result rows (PDO, or the test's stand-in); $then, when given, the "before" snapshot: its
// columns are the ones read
function snapshot(callable $rows, string $name, ?array $then = null): array
{
	$p = $rows('SELECT * FROM players WHERE name = ?', [$name])[0] ?? null;
	if (!$p) {
		throw new RuntimeException("no character \"$name\"");
	}
	$id = (int)$p['id'];
	$acc = (int)$p['account_id'];
	$s = ['players' => [], 'account' => [], 'storage' => [], 'kv' => [], 'tables' => [], 'columns' => []];
	foreach ($p as $k => $v) {
		$s['players'][$k] = snapValue($v);
	}
	$a = $rows('SELECT * FROM accounts WHERE id = ?', [$acc])[0] ?? [];
	foreach ($a as $k => $v) {
		if (!in_array($k, ['password', 'secret', 'email', 'name'], true)) {
			$s['account'][$k] = snapValue($v);
		}
	}
	foreach ($rows('SELECT `key`, `value` FROM player_storage WHERE player_id = ? ORDER BY `key`', [$id]) as $r) {
		$s['storage'][(string)$r['key']] = (string)$r['value'];
	}
	foreach ($rows('SELECT key_name, value FROM kv_store WHERE key_name LIKE ? OR key_name LIKE ? ORDER BY key_name', ["player.$id.%", "account.$acc.%"]) as $r) {
		$s['kv'][$r['key_name']] = md5((string)$r['value']);
	}
	// item tables by content (itemtype, count, attributes), sorted: pid/sid change at every save
	foreach (ITEM_TABLES as $t) {
		$cols = array_column($rows("SHOW COLUMNS FROM $t"), 'Field');
		$keep = columnsFrom($then, $t, array_values(array_diff($cols, ['player_id', 'pid', 'sid', 'id'])));
		$s['columns'][$t] = $keep;
		$list = [];
		foreach ($rows("SELECT * FROM $t WHERE player_id = ?", [$id]) as $r) {
			$row = [];
			foreach ($keep as $c) {
				if (!array_key_exists($c, $r)) continue;
				$row[] = $c . '=' . (is_string($r[$c]) && !mb_check_encoding($r[$c], 'UTF-8') ? md5($r[$c]) : $r[$c]);
			}
			$list[] = implode(';', $row);
		}
		sort($list);
		$s['tables'][$t] = $list;
	}
	// the other per-player tables: one fingerprint each (rows sorted by content), over the before file's columns
	foreach (PRINT_TABLES as $t) {
		$cols = array_column($rows("SHOW COLUMNS FROM $t"), 'Field');
		$col = in_array('player_id', $cols, true) ? 'player_id' : 'id';
		$keep = columnsFrom($then, $t, $cols);
		$s['columns'][$t] = $keep;
		$list = [];
		foreach ($rows("SELECT * FROM $t WHERE $col = ?", [$id]) as $r) {
			$list[] = md5(serialize(array_intersect_key($r, array_flip($keep))));
		}
		sort($list);
		$s['tables'][$t] = ['rows' => count($list), 'md5' => md5(implode(',', $list))];
	}
	return $s;
}

// the columns to read for table $t: the before file's (its "columns", or for an item table saved before that rule the
// names in its rows), or $now's when there is no before file or it never saw the table
function columnsFrom(?array $then, string $t, array $now): array
{
	if ($then === null) return $now;
	if (isset($then['columns'][$t])) return $then['columns'][$t];
	if (in_array($t, ITEM_TABLES, true) && !empty($then['tables'][$t]) && is_array($then['tables'][$t])) {
		$names = [];
		foreach (explode(';', (string)$then['tables'][$t][0]) as $part) {
			$names[] = substr($part, 0, (int)strpos($part, '='));
		}
		return $names;
	}
	return $now;
}

// returns [the number of differences that count, the lines to print]
function compareSnapshots(array $then, array $now): array
{
	$bad = 0;
	$out = [];
	$diff = function (string $what, array $a, array $b, bool $volatileAware = false, array $alsoInfo = []) use (&$bad, &$out) {
		foreach (array_unique(array_merge(array_keys($a), array_keys($b))) as $k) {
			$x = $a[$k] ?? null;
			$y = $b[$k] ?? null;
			if (json_encode($x) !== json_encode($y)) {
				// a column the before file does not have is new to the table, not a change of the character
				if (!array_key_exists($k, $a)) {
					$out[] = sprintf('info %s.%s: a column the snapshot does not have (added since): %s', $what, $k, json_encode($y));
					continue;
				}
				$info = ($volatileAware && in_array($k, VOLATILE, true)) || in_array($k, $alsoInfo, true);
				if (!$info) {
					$bad++;
				}
				$out[] = sprintf('%s %s.%s: %s -> %s', $info ? 'info' : 'DIFF', $what, $k, json_encode($x), json_encode($y));
			}
		}
	};
	// the free-premium top-up (data/libs/systems/vip.lua keepFreePremium, D5) brings an account back to a year at a login
	// once its premium fell below 364 days: lastday moves by the 1 or 2 days added, premdays_purchased by the same and
	// premdays ends at 364 or 365. Not a test's side effect (P0-E2, 2026-10-05: it fell inside a regression): info only.
	$topUp = static function (array $a, array $b): bool {
		if (!isset($a['premdays_purchased'], $b['premdays_purchased'], $a['lastday'], $b['lastday'], $b['premdays'])) {
			return false;
		}
		$days = (int)$b['premdays_purchased'] - (int)$a['premdays_purchased'];
		$moved = (int)round(((int)$b['lastday'] - (int)$a['lastday']) / 86400);
		return $days >= 1 && $days <= 2 && $moved === $days && in_array((int)$b['premdays'], [364, 365], true);
	};
	$diff('players', $then['players'], $now['players'], true);
	$diff('account', $then['account'], $now['account'], true, $topUp($then['account'], $now['account']) ? ['premdays', 'premdays_purchased'] : []);
	$diff('storage', $then['storage'], $now['storage']);
	$diff('kv', $then['kv'], $now['kv']);
	foreach ($now['tables'] as $t => $v) {
		$old = $then['tables'][$t] ?? null;
		if (json_encode($old) === json_encode($v)) {
			continue;
		}
		$bad++;
		if (is_array($v) && array_is_list($v) && is_array($old)) {
			foreach (array_diff($old, $v) as $gone) {
				$out[] = "DIFF $t: gone $gone";
			}
			foreach (array_diff($v, $old) as $new) {
				$out[] = "DIFF $t: new $new";
			}
		} else {
			$out[] = sprintf('DIFF %s: %s -> %s', $t, json_encode($old), json_encode($v));
		}
	}
	return [$bad, $out];
}

if (defined('BOT_SNAPSHOT_NO_MAIN')) {
	return;
}

$R = dirname(__DIR__, 2);
// --server=2: the second test server (its database, read from server2\config.lua: deploy/tests/server2/); the flag is
// taken out before the positional arguments
$server = 1;
$args = [];
foreach (array_slice($argv, 1) as $a) {
	if (preg_match('/^--server=([12])$/', $a, $sm)) {
		$server = (int)$sm[1];
	} else {
		$args[] = $a;
	}
}
[$mode, $file, $name] = [$args[0] ?? '', $args[1] ?? '', $args[2] ?? 'Bot Tester 1'];
if (!in_array($mode, ['save', 'compare'], true) || $file === '') {
	fwrite(STDERR, "usage: bot_snapshot.php [--server=2] save|compare <file.json> [character name]\n");
	exit(2);
}

$config = (string)file_get_contents($server === 2 ? "$R/server2/config.lua" : "$R/server/config.lua");
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $config, $m);
$setting = fn(string $key, string $default) => preg_match('/^' . $key . '\s*=\s*"([^"]*)"/m', $config, $sv) ? $sv[1] : $default;
$pdo = new PDO('mysql:host=' . $setting('mysqlHost', '127.0.0.1') . ';dbname=' . $setting('mysqlDatabase', 'canary') . ';charset=utf8mb4', $setting('mysqlUser', 'canary'), $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$rows = fn(string $sql, array $a = []) => rows($pdo, $sql, $a);

if ($mode === 'save') {
	$now = snapshot($rows, $name);
	file_put_contents($file, json_encode($now, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
	printf("saved %s: level %d, vocation %d, town %d, %d storages, %d kv keys, %d items\n", $name, $now['players']['level'], $now['players']['vocation'], $now['players']['town_id'], count($now['storage']), count($now['kv']), count($now['tables']['player_items']));
	exit(0);
}

$then = json_decode((string)file_get_contents($file), true);
if (!is_array($then)) {
	fwrite(STDERR, "cannot read $file\n");
	exit(2);
}
$now = snapshot($rows, $name, $then);
[$bad, $lines] = compareSnapshots($then, $now);
foreach ($lines as $l) echo $l, "\n";
echo $bad === 0 ? "SAME: $name matches the snapshot\n" : "CHANGED: $bad difference(s) for $name\n";
exit($bad === 0 ? 0 : 1);
