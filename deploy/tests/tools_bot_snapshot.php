<?php
// deploy/tests/bot_snapshot.php with no database (the quality gate chat, 2026-10-15; the reward wall chat's finding (14):
// the snapshot hashed whole rows, so a column added to a table looked like a change of the bot). The script itself runs,
// only its "new PDO(...)" line swapped for a stand-in that answers from a fixture: a character, its account, storages,
// keys, an item table and a fingerprint table.
//   - the same data twice: SAME;
//   - a column added since the snapshot (to players, player_items, player_deaths): SAME, the new column named as info;
//   - a real change (a storage value, an item's count, a death): CHANGED, each named;
//   - a snapshot saved before this rule (no "columns" in it): its item tables read by their rows' columns, still SAME;
//     its fingerprint tables (an md5 of whole rows) cannot say their columns: a new column there still shows (save anew).
//   tools\php\php.exe deploy\tests\tools_bot_snapshot.php        (in deploy/tests/tools-suite.ps1)
// QG_SNAPSHOT_SCRIPT=<file>: test that script instead (to run this test on an earlier version).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$script = getenv('QG_SNAPSHOT_SCRIPT') ?: "$R/deploy/tests/bot_snapshot.php";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
};
$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_bot_snapshot_' . getmypid();
@mkdir($T, 0777, true);
register_shutdown_function(function () use ($T) {
	foreach (glob("$T/*") ?: [] as $f) @unlink($f);
	@rmdir($T);
});

// the runner: the stand-in PDO, then the script's own code with its PDO line swapped
$runner = <<<'PHP'
<?php
// (they extend PDO and PDOStatement: the script's functions take a PDO)
class FakeStmt extends PDOStatement {
	public $db; public $fsql; private $out = [];
	public function execute(?array $params = null): bool {
		$args = $params ?? [];
		$db = $this->db; $sql = $this->fsql;
		if (preg_match('/^SHOW COLUMNS FROM (\w+)$/', $sql, $m)) { $this->out = array_map(fn($c) => ['Field' => $c], $db[$m[1]]['columns']); return true; }
		if (preg_match('/^SELECT `key`, `value` FROM player_storage WHERE player_id = \?/', $sql)) {
			$this->out = array_values(array_map(fn($r) => ['key' => $r['key'], 'value' => $r['value']], array_filter($db['player_storage']['rows'], fn($r) => $r['player_id'] == $args[0]))); return true;
		}
		if (preg_match('/^SELECT key_name, value FROM kv_store WHERE key_name LIKE \? OR key_name LIKE \?/', $sql)) {
			$like = fn($v, $p) => str_starts_with($v, rtrim($p, '%'));
			$this->out = array_values(array_map(fn($r) => ['key_name' => $r['key_name'], 'value' => $r['value']], array_filter($db['kv_store']['rows'], fn($r) => $like($r['key_name'], $args[0]) || $like($r['key_name'], $args[1])))); return true;
		}
		if (preg_match('/^SELECT \* FROM (\w+) WHERE (\w+) = \?$/', $sql, $m)) {
			$t = $db[$m[1]] ?? ['columns' => [], 'rows' => []];
			$rows = array_filter($t['rows'], fn($r) => (string)($r[$m[2]] ?? '') === (string)$args[0]);
			// each row in the table's column order, as MariaDB gives it
			$this->out = array_values(array_map(function ($r) use ($t) { $o = []; foreach ($t['columns'] as $c) $o[$c] = $r[$c] ?? null; return $o; }, $rows)); return true;
		}
		throw new RuntimeException("the stand-in does not know: $sql");
	}
	public function fetchAll(int $mode = PDO::FETCH_DEFAULT, mixed ...$args): array { return $this->out; }
}
class FakePdo extends PDO {
	private $db;
	public function __construct($db) { $this->db = $db; }
	public function prepare(string $query, array $options = []): PDOStatement|false {
		$s = (new ReflectionClass(FakeStmt::class))->newInstanceWithoutConstructor();
		$s->db = $this->db;
		$s->fsql = $query;
		return $s;
	}
}
$src = file_get_contents(getenv('QG_SCRIPT'));
$src = preg_replace('/^<\?php\s*/', '', $src);
$src = preg_replace('/^declare\(strict_types=1\);/m', '', $src);
$src = str_replace('dirname(__DIR__, 2)', var_export(getenv('QG_ROOT'), true), $src);
$n = 0;
$src = preg_replace('/\$pdo = new PDO\(.*?\);\n/', '$pdo = new FakePdo(json_decode(file_get_contents(getenv("QG_FIXTURE")), true));' . "\n", $src, -1, $n);
if ($n !== 1) { echo "RUNNER: the script's PDO line was not found\n"; exit(3); }
$argv = array_merge(['bot_snapshot.php'], json_decode(getenv('QG_ARGS'), true));
eval($src);
PHP;
file_put_contents("$T/runner.php", $runner);

function fixture(array $extraCols = [], array $changes = []): array
{
	$t = [
		'players' => ['columns' => ['id', 'name', 'account_id', 'level', 'vocation', 'town_id', 'lastlogin'], 'rows' => [
			['id' => 7, 'name' => 'Bot Tester 1', 'account_id' => 70, 'level' => 30, 'vocation' => 4, 'town_id' => 1, 'lastlogin' => 100]]],
		'accounts' => ['columns' => ['id', 'name', 'password', 'premdays'], 'rows' => [['id' => 70, 'name' => 'secret-name', 'password' => 'x', 'premdays' => 10]]],
		'player_storage' => ['columns' => ['player_id', 'key', 'value'], 'rows' => [['player_id' => 7, 'key' => 45159, 'value' => 2]]],
		'kv_store' => ['columns' => ['key_name', 'value'], 'rows' => [['key_name' => 'player.7.daily', 'value' => 'abc']]],
		'player_items' => ['columns' => ['player_id', 'pid', 'sid', 'itemtype', 'count', 'attributes'], 'rows' => [
			['player_id' => 7, 'pid' => 3, 'sid' => 101, 'itemtype' => 3031, 'count' => 50, 'attributes' => ''],
			['player_id' => 7, 'pid' => 1, 'sid' => 102, 'itemtype' => 2854, 'count' => 1, 'attributes' => '']]],
		'player_deaths' => ['columns' => ['player_id', 'time', 'level', 'killed_by'], 'rows' => [['player_id' => 7, 'time' => 50, 'level' => 29, 'killed_by' => 'a rat']]],
	];
	foreach (['player_depotitems', 'player_inboxitems', 'player_rewards', 'player_stash'] as $n) $t[$n] = ['columns' => ['player_id', 'pid', 'sid', 'itemtype', 'count', 'attributes'], 'rows' => []];
	foreach (['player_bosstiary', 'player_charms', 'player_prey', 'player_taskhunt', 'player_wheeldata', 'player_spells', 'player_kills', 'player_hirelings'] as $n) $t[$n] = ['columns' => ['player_id', 'data'], 'rows' => []];
	foreach ($extraCols as [$table, $col, $value]) {
		$t[$table]['columns'][] = $col;
		foreach ($t[$table]['rows'] as &$r) $r[$col] = $value;
		unset($r);
	}
	foreach ($changes as $fn) $fn($t);
	return $t;
}

function run(string $script, array $fixture, array $args): array
{
	global $T, $R;
	$fx = "$T/fixture-" . md5(json_encode($fixture)) . '.json';
	file_put_contents($fx, json_encode($fixture));
	$env = getenv();
	$env['QG_SCRIPT'] = $script;
	$env['QG_ROOT'] = $R;
	$env['QG_FIXTURE'] = $fx;
	$env['QG_ARGS'] = json_encode($args);
	$p = proc_open([PHP_BINARY, "$T/runner.php"], [0 => ['pipe', 'r'], 1 => ['file', "$T/out.txt", 'w'], 2 => ['redirect', 1]], $pp, null, $env);
	fclose($pp[0]);
	$rc = proc_close($p);
	return [$rc, (string)file_get_contents("$T/out.txt")];
}

$base = fixture();
$snap = "$T/before.json";
[$rc, $out] = run($script, $base, ['save', $snap, 'Bot Tester 1']);
$check($rc === 0 && str_starts_with($out, 'saved Bot Tester 1: level 30'), "save: a snapshot is written ($rc: " . trim($out) . ')');
$check(!str_contains((string)@file_get_contents($snap), 'secret-name'), "save: the account's name and password stay out of the file");

[$rc, $out] = run($script, $base, ['compare', $snap, 'Bot Tester 1']);
$check($rc === 0 && str_contains($out, 'SAME: Bot Tester 1 matches the snapshot'), 'the same data: SAME (' . trim($out) . ')');

$added = fixture([['players', 'pending_points', 0], ['player_items', 'tier', 0], ['player_deaths', 'summon_master', '']]);
[$rc, $out] = run($script, $added, ['compare', $snap, 'Bot Tester 1']);
$check($rc === 0 && str_contains($out, 'SAME: Bot Tester 1 matches the snapshot'), 'finding (14): columns added since the snapshot (players, player_items, player_deaths): SAME (exit ' . $rc . ': ' . trim(preg_replace('/\s+/', ' ', $out)) . ')');
$check(str_contains($out, 'info players.pending_points: a column the snapshot does not have'), 'a column added to the players row is named as info');

$changed = fixture([['player_items', 'tier', 0]], [
	function (&$t) { $t['player_storage']['rows'][0]['value'] = 3; },
	function (&$t) { $t['player_items']['rows'][0]['count'] = 49; },
	function (&$t) { $t['player_deaths']['rows'][] = ['player_id' => 7, 'time' => 60, 'level' => 30, 'killed_by' => 'a wolf']; },
]);
[$rc, $out] = run($script, $changed, ['compare', $snap, 'Bot Tester 1']);
$check($rc === 1 && str_contains($out, 'DIFF storage.45159: "2" -> "3"') && str_contains($out, 'DIFF player_items: new itemtype=3031;count=49') && str_contains($out, 'DIFF player_deaths:'),
	'real changes (a storage, an item count, a death): CHANGED, each named (' . trim(preg_replace('/\s+/', ' ', $out)) . ')');

// a snapshot file from before the rule: no "columns" in it
$legacy = json_decode((string)file_get_contents($snap), true);
unset($legacy['columns']);
file_put_contents("$T/legacy.json", json_encode($legacy));
$addedNoPrint = fixture([['players', 'pending_points', 0], ['player_items', 'tier', 0]]);
[$rc, $out] = run($script, $addedNoPrint, ['compare', "$T/legacy.json", 'Bot Tester 1']);
$check($rc === 0 && str_contains($out, 'SAME: Bot Tester 1 matches the snapshot'), 'a snapshot saved before the rule (no "columns"), columns added to players and player_items since: SAME (' . trim(preg_replace('/\s+/', ' ', $out)) . ')');
[$rc, $out] = run($script, $added, ['compare', "$T/legacy.json", 'Bot Tester 1']);
$check($rc === 1 && str_contains($out, 'DIFF player_deaths:'), "... a column added to a fingerprint table still shows with such an old file (its md5 holds no column names: save anew)");

echo $fail ? "tools_bot_snapshot: $fail failed\n" : "tools_bot_snapshot: all passed\n";
exit($fail ? 1 : 0);
