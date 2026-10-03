<?php
/**
 * deploy/marketing/launch-sql-check.php - checks the runbook's SQL (deploy/LAUNCH-DAY.md) against the database, READ
 * ONLY (launch kit, 2026-10-03).
 *
 *   tools\php\php.exe deploy\marketing\launch-sql-check.php                     this PC (server/config.lua)
 *   sudo php launch-sql-check.php --config=/opt/tibiaot/server/config.lua --runbook=LAUNCH-DAY.md    the VPS (A5)
 *   ... --out=deploy/marketing/research/LAUNCH-SQL-CHECK.txt                    also save the report
 *
 * For every statement in the runbook's ```sql blocks:
 *   - a write (UPDATE, DELETE): `EXPLAIN <statement>` (MariaDB checks every table and column without running it) and
 *     the rows it would touch (its "-- count:" line, or a COUNT(*) with the same table and WHERE);
 *   - a SELECT: run as it is.
 * Then the Lunari each account gets back at the wipe (W1), the hand-made Lunari changes to look over, and whether every
 * table the wipe touches is InnoDB (so the transaction is all or nothing).
 * It sends nothing but SELECT and EXPLAIN (EXPLAIN plans a statement without running it), inside a transaction that is
 * rolled back. The database password is read from the config and never printed. Exit 0 = every statement checks out.
 */
declare(strict_types=1);

$root = str_replace('\\', '/', dirname(__DIR__, 2));
$opts = getopt('', ['config:', 'runbook:', 'out:']);
$configFile = (string)($opts['config'] ?? "$root/server/config.lua");
$runbook = (string)($opts['runbook'] ?? "$root/deploy/LAUNCH-DAY.md");
$report = [];
$errors = 0;
$say = function (string $line = '') use (&$report) {
	echo $line, PHP_EOL;
	$report[] = $line;
};

$cfg = is_file($configFile) ? (string)file_get_contents($configFile) : '';
$get = fn(string $k): string => preg_match('/^\s*' . $k . '\s*=\s*"?([^"\r\n]*?)"?\s*$/m', $cfg, $m) ? $m[1] : '';
if ($cfg === '' || $get('mysqlUser') === '') {
	fwrite(STDERR, "cannot read the database settings from $configFile\n");
	exit(2);
}
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
try {
	$sock = $get('mysqlSock');
	$db = new mysqli($get('mysqlHost') ?: '127.0.0.1', $get('mysqlUser'), $get('mysqlPass'), $get('mysqlDatabase'), (int)($get('mysqlPort') ?: 3306), $sock !== '' ? $sock : null);
} catch (Throwable $e) {
	fwrite(STDERR, 'cannot connect to the database: ' . preg_replace('/using password: \w+/', '', $e->getMessage()) . "\n");
	exit(2);
}
$db->set_charset('utf8mb4');
// Only SELECT and EXPLAIN ever reach the database (read() refuses anything else); EXPLAIN plans a statement without
// running it. MariaDB refuses EXPLAIN of an UPDATE/DELETE inside a READ ONLY transaction, so this is a plain one,
// rolled back at the end as a second guard.
$db->autocommit(false);
$db->begin_transaction();

/** Runs a read: SELECT or EXPLAIN only. */
function read(mysqli $db, string $sql): array
{
	if (!preg_match('/^\s*(SELECT|EXPLAIN)\b/i', $sql)) {
		throw new RuntimeException('refused (not a read): ' . substr($sql, 0, 60));
	}
	$r = $db->query($sql);
	return $r === true ? [] : $r->fetch_all(MYSQLI_ASSOC);
}

$version = read($db, "SELECT value FROM server_config WHERE config = 'db_version'")[0]['value'] ?? '?';
$say('LAUNCH-DAY.md SQL check, ' . gmdate('Y-m-d H:i') . ' UTC, database "' . $get('mysqlDatabase') . "\" version $version (read only)");

// ---------------------------------------------------------------------------------------------------------------
// The runbook's statements

$text = (string)file_get_contents($runbook);
preg_match_all('/```sql\R(.*?)```/s', $text, $blocks);
$tables = [];
foreach ($blocks[1] as $block) {
	$file = preg_match('/--\s*file:\s*(\S+)/', $block, $m) ? $m[1] : 'a block';
	$say();
	$say("== $file");
	$comment = '';
	$count = null;
	$stmt = '';
	foreach (preg_split('/\R/', $block) as $line) {
		$line = trim($line);
		if ($line === '' || preg_match('/^--\s*file:/', $line)) {
			continue;
		}
		if (str_starts_with($line, '-- count:')) {
			$count = trim(substr($line, 9));
			continue;
		}
		if (str_starts_with($line, '--')) {
			if (preg_match('/^--\s*(W\d+)\b(.*)$/', $line, $m)) {
				$comment = $m[1] . ' ' . trim($m[2]);
			}
			continue;
		}
		$stmt .= ($stmt === '' ? '' : ' ') . $line;
		if (!str_ends_with($line, ';')) {
			continue;
		}
		$sql = rtrim($stmt, '; ');
		$stmt = '';
		if (preg_match('/^(START TRANSACTION|COMMIT|ROLLBACK)$/i', $sql)) {
			continue;
		}
		$short = mb_strimwidth($sql, 0, 110, '...');
		try {
			if (preg_match('/^SELECT\b/i', $sql)) {
				$rows = read($db, $sql);
				$say("  OK    $short");
				foreach (array_slice($rows, 0, 20) as $row) {
					$say('        ' . implode(' | ', array_map(fn($k, $v) => "$k=" . ($v ?? 'NULL'), array_keys($row), $row)));
				}
				continue;
			}
			if (!preg_match('/^(UPDATE|DELETE\s+FROM)\s+`?(\w+)`?/i', $sql, $m)) {
				throw new RuntimeException('not a statement this check knows');
			}
			$table = $m[2];
			$tables[$table] = true;
			read($db, "EXPLAIN $sql");
			if ($count === null) {
				// the same table and WHERE (top-level WHERE: these statements have no nested WHERE before it but in subqueries)
				$where = preg_match('/\sWHERE\s(.+)$/is', preg_replace('/^UPDATE\s+\S+\s+SET\s+.*?(?=\sWHERE\s|$)/is', 'UPDATE x', $sql), $w) ? ' WHERE ' . $w[1] : '';
				if (preg_match('/^DELETE/i', $sql)) {
					$where = preg_match('/^DELETE\s+FROM\s+\S+\s+WHERE\s(.+)$/is', $sql, $w) ? ' WHERE ' . $w[1] : '';
				}
				$count = "SELECT COUNT(*) FROM `$table`$where";
			}
			$n = (int)(array_values(read($db, $count)[0] ?? [0])[0] ?? 0);
			$say(sprintf('  OK    %-4s %6s rows  %s', strtok($comment ?: '-', ' '), number_format($n), $short));
		} catch (Throwable $e) {
			$say("  FAIL  $short");
			$say('        ' . $e->getMessage());
			$errors++;
		}
		$count = null;
	}
}

// ---------------------------------------------------------------------------------------------------------------
// W1 in detail: the Lunari each account gets back, and the hand-made changes to look over

$say();
$say('== W1: the Lunari each account gets back (real purchases before the launch; Founder packs come at the first login)');
$restore = "SELECT a.id AS account, a.coins AS lunari_now, GREATEST(0, COALESCE(r.bought, 0)) AS lunari_after, a.vip_until > UNIX_TIMESTAMP() AS vip_now,
	(SELECT GROUP_CONCAT(p.name ORDER BY p.level DESC SEPARATOR ', ') FROM players p WHERE p.account_id = a.id) AS characters
	FROM accounts a LEFT JOIN (SELECT l.account_id, SUM(l.coins) AS bought FROM lunaris_coin_ledger l
		JOIN lunaris_payments p ON p.id = l.payment_id AND p.sandbox = 0
		WHERE l.reason IN ('purchase', 'refund', 'chargeback', 'dispute_won', 'manual_credit', 'manual_debit') GROUP BY l.account_id) r ON r.account_id = a.id
	WHERE a.coins <> 0 OR COALESCE(r.bought, 0) <> 0 OR a.vip_until > UNIX_TIMESTAMP() ORDER BY a.id";
try {
	$rows = read($db, $restore);
	$say(sprintf('  %d accounts; Lunari now %s, after the wipe %s', count($rows), number_format(array_sum(array_column($rows, 'lunari_now'))),
		number_format(array_sum(array_column($rows, 'lunari_after')))));
	foreach ($rows as $row) {
		$say(sprintf('    account %-6s now %8s  after %8s  %s  %s', $row['account'], number_format((int)$row['lunari_now']), number_format((int)$row['lunari_after']),
			$row['vip_now'] ? 'VIP ends' : '        ', mb_strimwidth((string)$row['characters'], 0, 50, '...')));
	}
	$manual = read($db, "SELECT l.id, l.account_id, l.coins, l.reason, l.payment_id, p.sandbox, l.note FROM lunaris_coin_ledger l
		LEFT JOIN lunaris_payments p ON p.id = l.payment_id WHERE l.reason IN ('manual_credit', 'manual_debit') ORDER BY l.id");
	$say(sprintf('  Hand-made Lunari changes: %d (counted at the wipe only when tied to a real payment)', count($manual)));
	foreach ($manual as $row) {
		$counted = $row['payment_id'] !== null && (string)$row['sandbox'] === '0';
		$say(sprintf('    #%s account %s %+d %s, payment %s: %s; note: %s', $row['id'], $row['account_id'], $row['coins'], $row['reason'],
			$row['payment_id'] ?? 'none', $counted ? 'counted' : 'not counted', mb_strimwidth((string)$row['note'], 0, 60, '...')));
	}
} catch (Throwable $e) {
	$say('  FAIL  ' . $e->getMessage());
	$errors++;
}

// every table the wipe touches must be InnoDB: then the one transaction undoes everything on an error
$say();
$list = "'" . implode("', '", array_map([$db, 'real_escape_string'], array_keys($tables))) . "'";
$engines = read($db, "SELECT table_name AS t, engine AS e FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name IN ($list)");
$other = array_filter($engines, fn($r) => strcasecmp((string)$r['e'], 'InnoDB') !== 0);
$missing = array_diff(array_keys($tables), array_column($engines, 't'));
if ($other || $missing) {
	foreach ($other as $r) {
		$say("  FAIL  {$r['t']} is {$r['e']}, not InnoDB: the transaction can't undo it");
	}
	foreach ($missing as $t) {
		$say("  FAIL  $t does not exist");
	}
	$errors += count($other) + count($missing);
} else {
	$say('  OK    all ' . count($tables) . ' tables the wipe writes are InnoDB (one transaction, all or nothing)');
}

$db->query('ROLLBACK');
$say();
$say($errors ? "RESULT: FAIL ($errors)" : 'RESULT: PASS (every statement explained and counted, nothing written)');
if (isset($opts['out'])) {
	file_put_contents((string)$opts['out'], implode("\n", $report) . "\n");
}
exit($errors ? 1 : 0);
