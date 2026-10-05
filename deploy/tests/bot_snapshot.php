<?php
// Records a test character's state in the database and compares it later (memory: quest-bot-testing, "DB snapshot
// helper"): the players row, the account row, storages, every item table (by content: the save renumbers pid/sid),
// KV keys of the player and its account, bestiary/bosstiary, charms, prey, task hunting, wheel, spells, deaths, kills.
// Run it with the character logged out (run.ps1 logs the bots out at its end) so the database holds its last save.
//   tools\php\php.exe deploy\tests\bot_snapshot.php save <file.json> ["Bot Tester 1"]
//   tools\php\php.exe deploy\tests\bot_snapshot.php compare <file.json> ["Bot Tester 1"]
// compare prints every difference and exits 1 when something that should not change did; the columns that move by
// themselves (logins, online time, stamina, regeneration, conditions) are listed as "info" only.
declare(strict_types=1);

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

const VOLATILE = ['lastlogin', 'lastlogout', 'lastip', 'onlinetime', 'conditions', 'stamina', 'offlinetraining_time', 'health', 'mana', 'soul', 'lastday', 'istutorial'];

function rows(PDO $pdo, string $sql, array $args = []): array
{
	$q = $pdo->prepare($sql);
	$q->execute($args);
	return $q->fetchAll();
}

function snapshot(PDO $pdo, string $name): array
{
	$p = rows($pdo, 'SELECT * FROM players WHERE name = ?', [$name])[0] ?? null;
	if (!$p) {
		throw new RuntimeException("no character \"$name\"");
	}
	$id = (int)$p['id'];
	$acc = (int)$p['account_id'];
	$s = ['players' => [], 'account' => [], 'storage' => [], 'kv' => [], 'tables' => []];
	foreach ($p as $k => $v) {
		$s['players'][$k] = is_string($v) && !mb_check_encoding($v, 'UTF-8') ? 'md5:' . md5($v) : $v;
	}
	$a = rows($pdo, 'SELECT * FROM accounts WHERE id = ?', [$acc])[0] ?? [];
	foreach ($a as $k => $v) {
		if (!in_array($k, ['password', 'secret', 'email', 'name'], true)) {
			$s['account'][$k] = is_string($v) && !mb_check_encoding($v, 'UTF-8') ? 'md5:' . md5($v) : $v;
		}
	}
	foreach (rows($pdo, 'SELECT `key`, `value` FROM player_storage WHERE player_id = ? ORDER BY `key`', [$id]) as $r) {
		$s['storage'][(string)$r['key']] = (string)$r['value'];
	}
	foreach (rows($pdo, 'SELECT key_name, value FROM kv_store WHERE key_name LIKE ? OR key_name LIKE ? ORDER BY key_name', ["player.$id.%", "account.$acc.%"]) as $r) {
		$s['kv'][$r['key_name']] = md5((string)$r['value']);
	}
	// item tables by content (itemtype, count, attributes), sorted: pid/sid change at every save
	foreach (['player_items', 'player_depotitems', 'player_inboxitems', 'player_rewards', 'player_stash'] as $t) {
		$cols = array_column(rows($pdo, "SHOW COLUMNS FROM $t"), 'Field');
		$keep = array_values(array_diff($cols, ['player_id', 'pid', 'sid', 'id']));
		$list = [];
		foreach (rows($pdo, "SELECT * FROM $t WHERE player_id = ?", [$id]) as $r) {
			$row = [];
			foreach ($keep as $c) {
				$row[] = $c . '=' . (is_string($r[$c]) && !mb_check_encoding($r[$c], 'UTF-8') ? md5($r[$c]) : $r[$c]);
			}
			$list[] = implode(';', $row);
		}
		sort($list);
		$s['tables'][$t] = $list;
	}
	// the other per-player tables: one fingerprint each (rows sorted by content)
	foreach (['player_bosstiary', 'player_charms', 'player_prey', 'player_taskhunt', 'player_wheeldata', 'player_spells', 'player_kills', 'player_deaths', 'player_hirelings'] as $t) {
		$col = in_array('player_id', array_column(rows($pdo, "SHOW COLUMNS FROM $t"), 'Field'), true) ? 'player_id' : 'id';
		$list = [];
		foreach (rows($pdo, "SELECT * FROM $t WHERE $col = ?", [$id]) as $r) {
			$list[] = md5(serialize($r));
		}
		sort($list);
		$s['tables'][$t] = ['rows' => count($list), 'md5' => md5(implode(',', $list))];
	}
	return $s;
}

$now = snapshot($pdo, $name);
if ($mode === 'save') {
	file_put_contents($file, json_encode($now, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
	printf("saved %s: level %d, vocation %d, town %d, %d storages, %d kv keys, %d items\n", $name, $now['players']['level'], $now['players']['vocation'], $now['players']['town_id'], count($now['storage']), count($now['kv']), count($now['tables']['player_items']));
	exit(0);
}

$then = json_decode((string)file_get_contents($file), true);
if (!is_array($then)) {
	fwrite(STDERR, "cannot read $file\n");
	exit(2);
}
$bad = 0;
$diff = function (string $what, array $a, array $b, bool $volatileAware = false, array $alsoInfo = []) use (&$bad) {
	foreach (array_unique(array_merge(array_keys($a), array_keys($b))) as $k) {
		$x = $a[$k] ?? null;
		$y = $b[$k] ?? null;
		if (json_encode($x) !== json_encode($y)) {
			$info = ($volatileAware && in_array($k, VOLATILE, true)) || in_array($k, $alsoInfo, true);
			if (!$info) {
				$bad++;
			}
			printf("%s %s.%s: %s -> %s\n", $info ? 'info' : 'DIFF', $what, $k, json_encode($x), json_encode($y));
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
			echo "DIFF $t: gone $gone\n";
		}
		foreach (array_diff($v, $old) as $new) {
			echo "DIFF $t: new $new\n";
		}
	} else {
		printf("DIFF %s: %s -> %s\n", $t, json_encode($old), json_encode($v));
	}
}
echo $bad === 0 ? "SAME: $name matches the snapshot\n" : "CHANGED: $bad difference(s) for $name\n";
exit($bad === 0 ? 0 : 1);
