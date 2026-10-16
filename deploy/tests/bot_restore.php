<?php
// Tool: a rescue step run by hand, not a check (R1, the beta readiness chat, 2026-10-16). Puts test characters on
// server 2's database (lunaris_test2) back to bot_snapshot.php files saved before a run, with SERVER 2 STOPPED (it
// keeps key-value rows in memory and would write them over): the player row (but the values a login moves: logins,
// stamina, health, mana, soul, conditions), the account (but the website login time and the premium days a login keeps
// at a year), storages, key-value rows (a value the snapshot kept as its md5 is found among both databases' rows, or
// rebuilt from its encoding: a counter, a time, a weapon proficiency), item stacks whose count moved, reward rows that
// came, and the tables kept as fingerprints when server 1's rows match. It reports what it cannot put back exactly
// instead of guessing. A dry run prints the statements; --apply writes them. Used once: R1's session of 2026-10-16
// (Bot Testers 1-4 and 10 after the systems-suite's first run; compared afterwards: the same).
//   tools\php\php.exe -d memory_limit=1G deploy\tests\bot_restore.php [--apply] <snapshot.json> [<snapshot.json> ...]
declare(strict_types=1);
$files = array_values(array_filter(array_slice($argv, 1), fn($a) => $a !== '--apply'));
$apply = in_array('--apply', $argv, true);
if (!$files) { fwrite(STDERR, "usage: bot_restore.php [--apply] <snapshot.json> ...\n"); exit(2); }
$cfg = file_get_contents('C:/Users/svega/TibiaOT/server2/config.lua');
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $cfg, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=lunaris_test2;charset=utf8mb4', 'canary', $m[1], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
$src = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
foreach (['C:/Users/svega/TibiaOT/server2/canary.exe'] as $exe) {
	exec('powershell -NoProfile -Command "@(Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq \'' . str_replace('/', '\\', $exe) . '\' }).Count"', $o);
	if ((int)trim(end($o)) > 0 && $apply) { fwrite(STDERR, "server 2 is running: stop it first\n"); exit(2); }
}
// every KV value either database holds, by md5 (to bring back a value the snapshot kept as its md5)
$byMd5 = [];
foreach ([$db, $src] as $pdo) {
	foreach ($pdo->query('SELECT value FROM kv_store') as $r) $byMd5[md5((string)$r['value'])] = $r['value'];
}
// values no database holds any more, rebuilt from their encodings and matched by md5: a counter or a time (protobuf
// varint after tag 0x10), a time as a double (tag 0x19), a weapon proficiency map whose only number is its experience
$varint = function (int $n): string { $s = ''; do { $b = $n & 0x7F; $n >>= 7; $s .= chr($n ? $b | 0x80 : $b); } while ($n); return $s; };
$need = [];
foreach ($files as $file0) {
	$snap0 = json_decode(file_get_contents($file0), true);
	foreach ($snap0['kv'] as $md5) if (!isset($byMd5[$md5])) $need[$md5] = true;
}
if ($need) {
	$now = time();
	$prof = function (int $exp) use ($varint): string {
		$e = "\x10" . $varint($exp);
		$entry = "\x0a\x0a" . 'experience' . "\x12" . chr(strlen($e)) . $e;
		$body = "\x0a\x0b\x0a\x05perks\x12\x02\x22\x00" . "\x0a\x0e\x0a\x08mastered\x12\x02\x30\x00" . "\x0a" . chr(strlen($entry)) . $entry;
		return "\x2a" . chr(strlen($body)) . $body;
	};
	$try = function (string $v) use (&$need, &$byMd5): void { $h = md5($v); if (isset($need[$h])) { $byMd5[$h] = $v; unset($need[$h]); } };
	for ($i = 0; $i <= 2000000 && $need; $i++) { $try("\x10" . $varint($i)); $try($prof($i)); }
	for ($i = $now - 200 * 86400; $i <= $now + 86400 && $need; $i++) { $try("\x10" . $varint($i)); $try("\x19" . pack('e', (float)$i)); }
	echo "rebuilt by their encodings: " . (count($byMd5) > 0 ? 'done' : '') . ", still unknown: " . count($need) . "\n";
}
$skipPlayer = ['lastlogin', 'lastlogout', 'lastip', 'onlinetime', 'conditions', 'stamina', 'offlinetraining_time', 'health', 'mana', 'soul', 'lastday', 'istutorial', 'save'];
$skipAccount = ['web_lastlogin', 'premdays', 'premdays_purchased', 'lastday'];
$problems = 0;
$do = function (string $sql, array $args = []) use ($db, $apply): void {
	echo "    SQL: " . preg_replace('/\s+/', ' ', $sql) . ($args ? ' [' . implode(', ', array_map(fn($a) => is_string($a) && !mb_check_encoding($a, 'UTF-8') ? 'bin:' . bin2hex($a) : (string)$a, $args)) . ']' : '') . "\n";
	if ($apply) { $q = $db->prepare($sql); $q->execute($args); }
};
foreach ($files as $file) {
	$snap = json_decode(file_get_contents($file), true);
	$id = (int)$snap['players']['id'];
	$acc = (int)$snap['players']['account_id'];
	echo "== {$snap['players']['name']} (player $id, account $acc)\n";
	if ((int)$db->query("SELECT COUNT(*) FROM players_online WHERE player_id = $id")->fetchColumn() && $apply) { echo "  online: skipped\n"; $problems++; continue; }
	$now = $db->query("SELECT * FROM players WHERE id = $id")->fetch(PDO::FETCH_ASSOC);
	foreach ($snap['players'] as $c => $v) {
		if (in_array($c, $skipPlayer, true) || !array_key_exists($c, $now) || (is_string($v) && str_starts_with($v, 'md5:'))) continue;
		if ((string)$now[$c] !== (string)$v) $do("UPDATE players SET `$c` = ? WHERE id = ?", [$v, $id]);
	}
	$nowA = $db->query("SELECT * FROM accounts WHERE id = $acc")->fetch(PDO::FETCH_ASSOC);
	foreach ($snap['account'] as $c => $v) {
		if (in_array($c, $skipAccount, true) || !array_key_exists($c, $nowA) || (is_string($v) && str_starts_with($v, 'md5:'))) continue;
		if ((string)$nowA[$c] !== (string)$v) $do("UPDATE accounts SET `$c` = ? WHERE id = ?", [$v, $acc]);
	}
	$st = [];
	foreach ($db->query("SELECT `key`, `value` FROM player_storage WHERE player_id = $id") as $r) $st[(string)$r['key']] = (string)$r['value'];
	foreach ($snap['storage'] as $k => $v) {
		if (!array_key_exists((string)$k, $st)) $do('INSERT INTO player_storage (player_id, `key`, `value`) VALUES (?, ?, ?)', [$id, $k, $v]);
		elseif ($st[(string)$k] !== (string)$v) $do('UPDATE player_storage SET `value` = ? WHERE player_id = ? AND `key` = ?', [$v, $id, $k]);
	}
	foreach ($st as $k => $v) if (!array_key_exists($k, $snap['storage'])) $do('DELETE FROM player_storage WHERE player_id = ? AND `key` = ?', [$id, $k]);
	$kv = [];
	$q = $db->prepare('SELECT key_name, value FROM kv_store WHERE key_name LIKE ? OR key_name LIKE ?');
	$q->execute(["player.$id.%", "account.$acc.%"]);
	foreach ($q as $r) $kv[$r['key_name']] = $r['value'];
	foreach ($snap['kv'] as $k => $md5) {
		if (array_key_exists($k, $kv) && md5((string)$kv[$k]) === $md5) continue;
		if (!array_key_exists($md5, $byMd5)) { echo "  CANNOT: kv $k (no value with its md5 in either database)\n"; $problems++; continue; }
		$do('REPLACE INTO kv_store (key_name, timestamp, value) VALUES (?, ?, ?)', [$k, time() * 1000, $byMd5[$md5]]);
	}
	foreach ($kv as $k => $v) if (!array_key_exists($k, $snap['kv'])) $do('DELETE FROM kv_store WHERE key_name = ?', [$k]);
	// item tables: only stack counts that moved and reward rows that came are put back; the rest is reported
	foreach (['player_items', 'player_depotitems', 'player_inboxitems', 'player_rewards', 'player_stash'] as $t) {
		if (!isset($snap['tables'][$t]) || !is_array($snap['tables'][$t]) || isset($snap['tables'][$t]['md5'])) continue;
		$cols = $snap['columns'][$t];
		$rows = $db->query("SELECT * FROM $t WHERE player_id = $id")->fetchAll(PDO::FETCH_ASSOC);
		$key = function (array $r) use ($cols): string {
			$p = [];
			foreach ($cols as $c) { if (!array_key_exists($c, $r)) continue; $p[] = $c . '=' . (is_string($r[$c]) && !mb_check_encoding($r[$c], 'UTF-8') ? md5($r[$c]) : $r[$c]); }
			return implode(';', $p);
		};
		$want = $snap['tables'][$t];
		$have = [];
		foreach ($rows as $r) $have[] = $key($r);
		$extra = $rows; $missing = $want;
		foreach ($want as $w) { $i = array_search($w, array_map($key, $extra), true); if ($i !== false) { array_splice($extra, $i, 1); $j = array_search($w, $missing, true); array_splice($missing, $j, 1); } }
		foreach ($extra as $e) {
			// a stack whose count moved: one missing row of the same item type
			$same = array_values(array_filter($missing, fn($w) => str_starts_with($w, 'itemtype=' . $e['itemtype'] . ';')));
			if ($t !== 'player_rewards' && count($same) === 1 && preg_match('/;count=(\d+);/', $same[0], $mc)) {
				$cnt = (int)$mc[1];
				$attr = (string)$e['attributes'];
				if ($attr === "\x0F" . chr((int)$e['count'])) $attr = "\x0F" . chr($cnt);
				$where = 'player_id = ? AND sid = ?' . (array_key_exists('pid', $e) ? ' AND pid = ?' : '');
				$args = [$cnt, $attr, $id, $e['sid']];
				if (array_key_exists('pid', $e)) $args[] = $e['pid'];
				$do("UPDATE $t SET `count` = ?, attributes = ? WHERE $where", $args);
				$missing = array_values(array_filter($missing, fn($w) => $w !== $same[0]));
			} elseif ($t === 'player_rewards') {
				$do("DELETE FROM $t WHERE player_id = ? AND sid = ?", [$id, $e['sid']]);
			} else {
				echo "  CANNOT: $t extra row " . $key($e) . "\n"; $problems++;
			}
		}
		foreach ($missing as $w) { echo "  CANNOT: $t missing row $w\n"; $problems++; }
	}
	// the per-player tables the snapshot keeps as a fingerprint: copied from server 1's rows when those match it
	foreach (['player_bosstiary', 'player_charms', 'player_prey', 'player_taskhunt', 'player_wheeldata', 'player_spells', 'player_kills', 'player_deaths', 'player_hirelings'] as $t) {
		if (!isset($snap['tables'][$t]['md5'])) continue;
		$keep = $snap['columns'][$t];
		$col = in_array('player_id', array_column($db->query("SHOW COLUMNS FROM $t")->fetchAll(), 'Field'), true) ? 'player_id' : 'id';
		$print = function (PDO $pdo) use ($t, $col, $id, $keep): string {
			$list = [];
			foreach ($pdo->query("SELECT * FROM $t WHERE $col = $id") as $r) $list[] = md5(serialize(array_intersect_key($r, array_flip($keep))));
			sort($list);
			return md5(implode(',', $list));
		};
		if ($print($db) === $snap['tables'][$t]['md5']) continue;
		if ($print($src) === $snap['tables'][$t]['md5']) {
			$do("DELETE FROM $t WHERE $col = ?", [$id]);
			$do("INSERT INTO lunaris_test2.$t SELECT * FROM canary.$t WHERE $col = ?", [$id]);
		} else {
			echo "  CANNOT: $t (neither database holds the snapshot's rows)\n"; $problems++;
		}
	}
}
echo $apply ? "applied; $problems problem(s)\n" : "dry run; $problems problem(s)\n";
