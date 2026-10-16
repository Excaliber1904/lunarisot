<?php
// The quality gate's offline tier (CLAUDE.md section 5; deploy/QUALITY-GATE-CHAT-PROMPT.md part A). Started by
// scripts/quality-gate.ps1, which makes the stamped folder; see that script's header for what it checks and never does.
//   php tools\quality-gate\gate.php --out=<logs\quality-gate-stamp> [--files=a;b] [--since=<commit>] [--all] [--quick]
//       [--go] [--only=<check,check>] [--list-server-tier] [--suggest]
//   --suggest: print the server-tier tests the files in scope need (tools/improvement/test-map.php), run nothing
// Options for the gate's own test (deploy/tests/tools_quality_gate.php), which points a check at seeded inputs:
//   --known=<file> --orphans-known=<file> --tests-dir=<dir> --tables=<a.md;b.md> --overrides=<dir> --server=<dir>
//   --no-index (the overrides check skips git's index) --repo=<dir> (the overrides check reads that repository's index)
//   --plan=<file> --lessons=<file> (records-check's own options) --storage-lib=<a;b> --storage-dirs=<a;b>
//   --quest-audit-baseline=<file> --mapaudit-dir=<dir> --luacheck-any (every .lua in scope is datapack Lua)
//   --tools-suite=<ps1> --offline-tests-dir=<dir> --client-dir=<dir> (holds check-lua.ps1, check-styles.ps1,
//   feasibility\...) --client-copy=<dir> --facts=<php> --go-module=<dir> (one module's go test instead of ours)
//   --prompt-check=<php> --prompt-root=<dir> --prompt-baseline=<file> --records-view=<php> --test-map=<php>
//   (the improvement loop's tools, tools/improvement/: a copy, or a fixture's folder)
// It writes only into --out. Exit 0: no new failure; 1: a new failure (each named); 2: the gate itself could not run.

declare(strict_types=1);
require __DIR__ . '/lib.php';

// (QUALITY_GATE_ROOT: the repository, when this file runs from a copy: tools/quality-gate/mutation-check.php)
$ROOT = str_replace('\\', '/', getenv('QUALITY_GATE_ROOT') ?: dirname(__DIR__, 2));
$opts = getopt('', ['out:', 'files:', 'since:', 'all', 'quick', 'go', 'only:', 'list-server-tier', 'known:', 'orphans-known:',
	'tests-dir:', 'tables:', 'overrides:', 'server:', 'no-index', 'repo:', 'plan:', 'lessons:', 'luacheck-baseline:', 'storage-lib:',
	'storage-dirs:', 'quest-audit-baseline:', 'mapaudit-dir:', 'luacheck-any', 'tools-suite:', 'offline-tests-dir:', 'client-dir:',
	'client-copy:', 'facts:', 'go-module:', 'luacheck-config:', 'shellcheck-baseline:', 'write-baseline', 'extra-runners:',
	'suggest', 'test-map:', 'prompt-check:', 'prompt-root:', 'prompt-baseline:', 'records-view:', 'systems-suite:']);

$PHP = "$ROOT/tools/php/php.exe";
$GIT = "$ROOT/tools/git/cmd/git.exe";
$LUAJIT = "$ROOT/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$LUACHECK = "$ROOT/tools/luacheck/luacheck.exe";
$SHELLCHECK = "$ROOT/tools/shellcheck/shellcheck.exe";
$GO = "$ROOT/tools/go/bin/go.exe";

// ------------------------------------------------------------------------------------------------ the server tier
// What needs a server, a bot, a client or the owner: listed by -ListServerTier, never run by the gate.
$SERVER_TIER = [
	['website-suite', 'powershell -ExecutionPolicy Bypass -File deploy\tests\website-suite.ps1', 'the website on 8080 and the database; no bot', 'about 3 min', 'none (reads only)'],
	['website-suite -WithBots', 'powershell -ExecutionPolicy Bypass -File deploy\tests\website-suite.ps1 -WithBots', "the website, Bot Tester 3's and @player1's accounts (rows put back), a trigger for seconds, scratch databases", 'about 4 min', 'tell the chats that use @bot3 or @player1'],
	['website-suite -WithWrites', 'powershell -ExecutionPolicy Bypass -File deploy\tests\website-suite.ps1 -WithWrites', "the website and server 1's database: test rows seeded and removed (Bot Testers 2-7, @bot7 and @bot8's bans, Bot Tester 6's flags); Test Sorcerer logs into server 1", 'about 1 min more', "tell the chats on server 1 (p5_bans_page wants no other chat in the game's tables)"],
	['the crawl', 'powershell -ExecutionPolicy Bypass -File scripts\web-crawl-test.ps1', 'the website on 8080', 'a few min', 'none'],
	['page-check', 'the browser pane at 1280 and 375 px (memory website-page-design)', 'the website on 8080', 'a few min', 'none'],
	['login-suite', 'powershell -ExecutionPolicy Bypass -File deploy\tests\login-suite.ps1 [-LoginUrl <copy>]', 'the login server on 8088 (or a test copy); throwaway accounts; Bot Tester 9 enters server 1 at the end', 'about 3 min', 'tell the chats on server 1'],
	['quest-regression', 'powershell -ExecutionPolicy Bypass -File deploy\tests\quest-regression.ps1 [-Only <keys>] [-Server 2]', 'server 1 (or 2), Bot Tester 1, GOD', 'hours for all; minutes a key', 'book the server and Bot Tester 1 (BATCH-RULES); -Restart restarts Canary'],
	['npc-regression', 'powershell -ExecutionPolicy Bypass -File deploy\tests\npc-regression.ps1 [-Only <parts>] [-Server 2]', 'server 1 (or 2), Bot Tester 1, GOD', 'about 1.5 h for all', 'book the server and Bot Tester 1'],
	['engine-suite', 'powershell -ExecutionPolicy Bypass -File deploy\tests\engine-suite.ps1 [-Only <names>]', 'server 2, Bot Testers 1-4, throwaway knights', 'about 40 min', 'book server 2'],
	['engine-suite -WithRestarts', 'powershell -ExecutionPolicy Bypass -File deploy\tests\engine-suite.ps1 -WithRestarts', 'server 2 stopped, killed and restarted', 'about 1 h', 'announce every restart of server 2'],
	['systems-suite', 'powershell -ExecutionPolicy Bypass -File deploy\tests\systems-suite.ps1 [-Only <names>]', 'server 2 running, Bot Tester 3', 'about 15 min', 'book server 2 and Bot Tester 3'],
	['systems-suite -WithRestarts', 'powershell -ExecutionPolicy Bypass -File deploy\tests\systems-suite.ps1 -WithRestarts', 'server 2 killed and restarted', 'about 25 min', 'announce every restart of server 2'],
	['release-suite -Quick', 'powershell -ExecutionPolicy Bypass -File deploy\tests\release-suite.ps1 -Quick', 'Git bash, the website (Downloads page probe files), Go offline', 'a few min', 'none'],
	['release-suite', 'powershell -ExecutionPolicy Bypass -File deploy\tests\release-suite.ps1', 'as -Quick, plus the whole bundle from scratch copies', 'about 15 min', 'none'],
	['release-suite -Live', 'powershell -ExecutionPolicy Bypass -File deploy\tests\release-suite.ps1 -Live', 'the scratch database lunaris_test_release, ports 7371/7372, 8388/9390', 'about 30 min', "the owner's OK first (a database), then tell the busy chats"],
	['installer checks', 'deploy\tests\install-build-check.ps1, install-gamekey-check.ps1, install-hardening-check.ps1, install-nginx-check.ps1, install-settings-check.ps1, install-website-check.ps1 (install-release-check.ps1 is in release-suite)', 'Git bash, scratch folders', 'a minute each', 'none'],
	['install and ops checks', 'deploy\tests\backup-restore-check.ps1, gamekey-startup-check.ps1, healthcheck-check.ps1 (each: powershell -ExecutionPolicy Bypass -File <it>)', 'Git bash with stand-ins and scratch folders; gamekey-startup: the built exe in a throwaway folder, its database a closed port; healthcheck: ports 18081-18083, 17171-17172 (refused when busy)', 'a minute in all', 'none'],
	['the restore drill', 'powershell -ExecutionPolicy Bypass -File deploy\tests\restore-drill.ps1', "the live database dumped read-only with MariaDB's root login, a scratch database tibiaot_restore_drill", 'a few min', "the owner's OK before each run (it reads the live database as root)"],
	['livestreams end to end (server 1)', 'powershell -ExecutionPolicy Bypass -File deploy\tests\d3_livestream.ps1', "server 1 running with /test, Bot Tester 1 streaming, the login server on 8088 and the website on 8080 (its viewers log in as @livestream): server 1 only, as players meet it", 'about 3 min', 'tell the chats on server 1 and those using Bot Tester 1'],
	['the soak test', 'powershell -ExecutionPolicy Bypass -File scripts\soak-test.ps1', "both servers, many bots, the owner's side-project canary.exe paused", 'about 1 h', "the owner pauses the side project; tell every chat"],
	['the client runners', 'deploy\ltc\feasibility\keys-run.ps1, deep-run.ps1, helper-run.ps1, wheel-run.ps1, forge-run.ps1, rewardwall-run.ps1, update-run.ps1, reports-run.ps1, options-game-run.ps1, twowin-run.ps1, livestream-run.ps1', 'a client window, test builds in deploy\out, server 1 or 2 for some', 'minutes each', 'book the server they log into'],
	['run.ps1 smoke check (after a change to run.ps1 or /test)', 'powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Seconds 10 qg_run_smoke', 'server 2 (started if it is down: its sync, its login server), GOD only, no bot; it changes nothing', 'about 30 s', 'book server 2 by message (one run per server)'],
	['kv_store rows of deleted characters (S2 finding (5))', "the read-only query, in the MariaDB client on the server's database: SELECT COUNT(*) FROM kv_store k WHERE k.key_name LIKE 'player.%' AND NOT EXISTS (SELECT 1 FROM players p WHERE k.key_name LIKE CONCAT('player.', p.id, '.%'))", 'the database, read only', 'seconds', "none; deleting such rows is the owner's call"],
];

if (isset($opts['list-server-tier'])) {
	echo "The server tier: checks that need a server, a bot, a client window or the owner. The gate never runs them.\n\n";
	foreach ($SERVER_TIER as [$name, $cmd, $uses, $time, $announce]) {
		echo "* $name\n    command:  $cmd\n    uses:     $uses\n    time:     $time\n    announce: $announce\n";
	}
	$known = qgReadKnown($opts['known'] ?? "$ROOT/deploy/tests/quality-gate-known.txt");
	if (!empty($known['server-tier'])) {
		echo "\nKnown failures in the server tier (deploy/tests/quality-gate-known.txt):\n";
		foreach ($known['server-tier'] as $key => $lines) echo "  $key | {$lines[0]['ref']}\n";
	}
	exit(0);
}

$OUT = isset($opts['out']) ? str_replace('\\', '/', $opts['out']) : null;
if (!$OUT) { fwrite(STDERR, "gate.php: --out=<folder> is required (scripts/quality-gate.ps1 makes it)\n"); exit(2); }
if (!is_dir("$OUT/tmp") && !mkdir("$OUT/tmp", 0777, true)) { fwrite(STDERR, "gate.php: cannot make $OUT/tmp\n"); exit(2); }

// every child gets TMP and TEMP in the stamped folder (its temporary files stay there)
$ENV = getenv();
foreach (['TMP', 'TEMP', 'TMPDIR'] as $v) $ENV[$v] = str_replace('/', '\\', "$OUT/tmp");

function qgRun(array $cmd, string $outFile, ?string $cwd = null, array $extraEnv = []): int
{
	global $ENV, $ROOT;
	$p = proc_open($cmd, [0 => ['pipe', 'r'], 1 => ['file', $outFile, 'w'], 2 => ['redirect', 1]], $pipes, $cwd ?? $ROOT, array_merge($ENV, $extraEnv));
	if (!is_resource($p)) return 255;
	fclose($pipes[0]);
	return proc_close($p);
}

function qgCapture(array $cmd, ?string $cwd = null): array
{
	global $OUT;
	$f = "$OUT/tmp/capture-" . getmypid() . '.txt';
	$rc = qgRun($cmd, $f, $cwd);
	$text = (string)@file_get_contents($f);
	@unlink($f);
	return [$rc, $text];
}

function qgLines(string $text): array
{
	return array_values(array_filter(preg_split('/\r?\n/', $text), fn($l) => trim($l) !== ''));
}

function qgRel(string $path): string
{
	global $ROOT;
	$p = str_replace('\\', '/', $path);
	if (stripos($p, "$ROOT/") === 0) $p = substr($p, strlen($ROOT) + 1);
	return $p;
}

function qgAbs(string $path): string
{
	global $ROOT;
	$p = str_replace('\\', '/', $path);
	return preg_match('#^([A-Za-z]:)?/#', $p) ? $p : "$ROOT/$p";
}

// ------------------------------------------------------------------------------------------------ the files in scope
[$rcTop, $top] = qgCapture([$GIT, 'rev-parse', '--show-toplevel']);
if ($rcTop !== 0) { fwrite(STDERR, "gate.php: git does not answer in $ROOT\n"); exit(2); }

$ALL = isset($opts['all']);
$QUICK = isset($opts['quick']);
$scopeLabel = '';
$FILES = null;
// what "added lines" are measured against (lesson L41's rule): the index's diff, the commit's, or HEAD's
$DIFFBASE = ['diff', '--cached', '-U0'];
if ($ALL) {
	$scopeLabel = 'every file (-All)';
} elseif (isset($opts['files'])) {
	$FILES = array_values(array_filter(array_map('trim', preg_split('/[;,]/', (string)$opts['files']))));
	$scopeLabel = 'the files given (-Files): ' . count($FILES);
	$DIFFBASE = ['diff', '-U0', 'HEAD'];
} elseif (isset($opts['since'])) {
	[$rc, $t] = qgCapture([$GIT, 'diff', '--name-only', '--diff-filter=ACMR', (string)$opts['since'], '--']);
	if ($rc !== 0) { fwrite(STDERR, "gate.php: git diff --name-only {$opts['since']} failed:\n$t"); exit(2); }
	$FILES = qgLines($t);
	$scopeLabel = "changed since {$opts['since']} (committed and uncommitted): " . count($FILES);
	$DIFFBASE = ['diff', '-U0', (string)$opts['since']];
} else {
	[$rc, $t] = qgCapture([$GIT, 'diff', '--cached', '--name-only', '--diff-filter=ACMR']);
	if ($rc !== 0) { fwrite(STDERR, "gate.php: git diff --cached failed:\n$t"); exit(2); }
	$FILES = qgLines($t);
	$scopeLabel = 'the staged files (git diff --cached): ' . count($FILES);
}
if ($FILES !== null) {
	// deploy\out is never swept (client and bundle copies)
	$FILES = array_values(array_filter(array_map('qgRel', $FILES), fn($f) => stripos($f, 'deploy/out/') !== 0));
}

// the listed files that also have uncommitted changes in the working tree: another chat's work may be in them
$NOTES = [];
if ($FILES) {
	[$rc, $t] = qgCapture(array_merge([$GIT, 'status', '--porcelain', '--'], array_slice($FILES, 0, 400)));
	$dirty = $untracked = [];
	foreach (qgLines($t) as $l) {
		// "XY path": Y is the working tree's change against the index; "??" a file git does not track yet
		if (strlen($l) <= 3) continue;
		if (substr($l, 0, 2) === '??') $untracked[] = substr($l, 3);
		elseif ($l[1] !== ' ') $dirty[] = substr($l, 3);
	}
	if ($dirty) $NOTES[] = 'these listed files have changes in the working tree that are not staged (the checks read the working file; another chat\'s lines may be in them, CLAUDE.md section 2): ' . implode(', ', $dirty);
	if ($untracked) $NOTES[] = 'these listed files are not in git yet (untracked): ' . implode(', ', $untracked);
}

function qgScoped(string $ext): ?array
{
	global $FILES;
	if ($FILES === null) return null;
	return array_values(array_filter($FILES, fn($f) => strtolower(pathinfo($f, PATHINFO_EXTENSION)) === $ext && is_file(qgAbs($f))));
}

function qgWalk(string $dir, string $ext): array
{
	$out = [];
	if (!is_dir($dir)) return $out;
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS));
	foreach ($it as $f) {
		if ($f->isFile() && strtolower($f->getExtension()) === $ext) $out[] = qgRel($f->getPathname());
	}
	sort($out);
	return $out;
}

// ------------------------------------------------------------------------------------------------ -Suggest
// Which server-tier tests the files in scope need (the improvement loop chat, 2026-10-16; lesson L09: a shared hot path
// runs its area's regression): tools/improvement/test-map.php prints them, from the area rules, the tests committed
// with each file and the runners as they are now. It prints only; it runs no test and no check.
if (isset($opts['suggest'])) {
	if ($FILES === null) { fwrite(STDERR, "gate.php: -Suggest takes the staged files, -Files or -Since, not -All\n"); exit(2); }
	if (!$FILES) { echo "-Suggest: no file in scope\n"; exit(0); }
	$f = "$OUT/suggest.txt";
	$rc = qgRun([$PHP, qgAbs($opts['test-map'] ?? 'tools/improvement/test-map.php'), '--files=' . implode(';', $FILES)], $f);
	$text = (string)file_get_contents($f);
	echo "Server-tier tests for $scopeLabel (scripts/quality-gate.ps1 -Suggest; it runs none):\n\n$text";
	foreach ($NOTES as $n) echo "NOTE $n\n";
	exit($rc === 0 ? 0 : 2);
}

// ------------------------------------------------------------------------------------------------ the checks
// Each returns ['items' => [keys of problems], 'summary' => text, 'error' => text|null, 'level' => fail|warn,
// 'full' => true when it looked at everything it covers (only then are unseen known lines "gone")].

$CHECKS = [];

$CHECKS['records'] = ['quick' => true, 'title' => 'record numbers (records-check.php, L25)', 'fn' => function (string $o) use ($PHP, $ROOT, $opts) {
	$cmd = [$PHP, "$ROOT/tools/records-check.php"];
	if (isset($opts['plan'])) $cmd[] = '--plan=' . $opts['plan'];
	if (isset($opts['lessons'])) $cmd[] = '--lessons=' . $opts['lessons'];
	$rc = qgRun($cmd, $o);
	$lines = qgLines((string)file_get_contents($o));
	$items = array_map(fn($l) => trim(substr(trim($l), 2)), array_filter($lines, fn($l) => str_starts_with(ltrim($l), '- ')));
	if ($rc > 1) return ['items' => [], 'summary' => '', 'error' => "records-check exit $rc: " . implode(' / ', $lines), 'full' => true];
	if ($rc === 1 && !$items) $items = ['records-check failed without a listed problem'];
	return ['items' => $items, 'summary' => $lines[0] ?? '', 'error' => null, 'full' => true];
}];

$CHECKS['storage'] = ['quick' => true, 'title' => 'storages (storage-check.php: 0 missing)', 'fn' => function (string $o) use ($PHP, $ROOT, $opts) {
	$lib = $opts['storage-lib'] ?? 'server/data-otservbr-global/lib/core/storages.lua;server/data/libs/core/global_storage.lua';
	$dirs = isset($opts['storage-dirs']) ? array_filter(explode(';', $opts['storage-dirs'])) : ['server/data-otservbr-global', 'server/data'];
	$rc = qgRun(array_merge([$PHP, "$ROOT/tools/storage-check.php", $lib], $dirs), $o);
	$text = (string)file_get_contents($o);
	if (!preg_match('/missing references: (\d+)/', $text, $m)) return ['items' => [], 'summary' => '', 'error' => "storage-check exit $rc, no count", 'full' => true];
	$items = [];
	foreach (qgLines($text) as $l) {
		if (preg_match('/^known storage paths|^missing references/', $l)) continue;
		// "file:line  path (exists up to ...)": the key without the line number
		$items[] = preg_replace('/^([^:]+):\d+/', '$1', $l);
	}
	return ['items' => $items, 'summary' => "missing references: {$m[1]}", 'error' => null, 'full' => true];
}];

$CHECKS['quest-audit'] = ['quick' => false, 'title' => 'quest audit (quest-audit.php: 0 new problems)', 'fn' => function (string $o) use ($PHP, $ROOT, $OUT, $opts) {
	// quest-audit rebuilds tools\mapaudit\mapaudit.exe when its source is newer: a write outside the gate's folder
	$ma = qgAbs($opts['mapaudit-dir'] ?? 'tools/mapaudit');
	if (!is_file("$ma/mapaudit.exe") || filemtime("$ma/main.go") > filemtime("$ma/mapaudit.exe")) {
		return ['items' => [], 'summary' => '', 'error' => 'tools\mapaudit\mapaudit.exe is older than its source: quest-audit would rebuild it (a write outside logs\quality-gate-*). Run tools\php\php.exe tools\quest-audit\quest-audit.php once by hand, then the gate', 'full' => true];
	}
	$cmd = [$PHP, "$ROOT/tools/quest-audit/quest-audit.php", "--out=$OUT/quest-audit"];
	if (isset($opts['quest-audit-baseline'])) $cmd[] = '--baseline=' . $opts['quest-audit-baseline'];
	$rc = qgRun($cmd, $o);
	$text = (string)file_get_contents($o);
	$items = [];
	foreach (qgLines($text) as $l) if (preg_match('/^  (\[[^\]]+\] .+?): /', $l, $m)) $items[] = $m[1];
	if ($rc === 2 || ($rc !== 0 && !$items)) return ['items' => [], 'summary' => '', 'error' => "quest-audit exit $rc: " . trim(substr($text, -400)), 'full' => true];
	$sum = preg_match('/^checks: .*$/m', $text, $m) ? preg_replace('/ -> .*$/', '', $m[0]) : '';
	return ['items' => $items, 'summary' => $sum, 'error' => null, 'full' => true];
}];

$CHECKS['lua-syntax'] = ['quick' => true, 'title' => 'Lua syntax (LuaJIT loadfile)', 'fn' => function (string $o) use ($LUAJIT, $ROOT, $OUT) {
	$files = qgScoped('lua');
	$full = $files === null;
	if ($full) $files = array_merge(qgWalk("$ROOT/deploy/server-overrides", 'lua'), qgWalk("$ROOT/deploy/tests", 'lua'));
	if (!$files) { file_put_contents($o, "no Lua files in scope\n"); return ['items' => [], 'summary' => 'no Lua files in scope', 'error' => null, 'full' => $full]; }
	$list = "$OUT/lua-syntax-files.txt";
	file_put_contents($list, implode("\n", array_map('qgAbs', $files)) . "\n");
	$rc = qgRun([$LUAJIT, "$ROOT/tools/quality-gate/lua-syntax.lua", $list], $o);
	$text = (string)file_get_contents($o);
	$items = [];
	foreach (qgLines($text) as $l) if (preg_match('/^FAIL (.+?)\t/', $l, $m)) $items[] = qgRel($m[1]);
	if ($rc !== 0 && !$items) return ['items' => [], 'summary' => '', 'error' => "luajit exit $rc: " . trim($text), 'full' => $full];
	return ['items' => $items, 'summary' => count($files) . ' files', 'error' => null, 'full' => $full];
}];

$CHECKS['php-syntax'] = ['quick' => true, 'title' => 'PHP syntax (php -l)', 'fn' => function (string $o) use ($PHP, $GIT, $ROOT) {
	$files = qgScoped('php');
	$full = $files === null;
	if ($full) {
		[$rc, $t] = qgCapture([$GIT, 'ls-files', '--', '*.php']);
		$files = array_values(array_filter(qgLines($t), fn($f) => is_file("$ROOT/$f")));
	}
	if (!$files) { file_put_contents($o, "no PHP files in scope\n"); return ['items' => [], 'summary' => 'no PHP files in scope', 'error' => null, 'full' => $full]; }
	$all = '';
	$items = [];
	foreach (array_chunk($files, 100) as $i => $batch) {
		$part = "$o.$i";
		qgRun(array_merge([$PHP, '-n', '-l'], array_map('qgAbs', $batch)), $part);
		$t = (string)file_get_contents($part);
		@unlink($part);
		$all .= $t;
		foreach (qgLines($t) as $l) {
			if (preg_match('/(?:Parse|Fatal) error: .* in (.+?) on line \d+/', $l, $m)) $items[] = qgRel($m[1]);
		}
	}
	file_put_contents($o, $all);
	return ['items' => array_values(array_unique($items)), 'summary' => count($files) . ' files', 'error' => null, 'full' => $full];
}];

// luacheck with our config (tools/quality-gate/luacheckrc.lua: LuaJIT, Canary's and the datapack's globals, generated by
// make-globals.php) over the overrides, and the lessons' three rules (lib.php qgLuaRules); today's warnings are the
// baseline tools/quality-gate/luacheck-baseline.txt (a key is the file, the code and the line's text, so an edit above a
// line does not move it); a new one fails. L41 is asked of the lines the change adds (a diff), never of -All.
$CHECKS['luacheck'] = ['quick' => true, 'title' => 'luacheck and the lessons\' Lua rules (the datapack overrides)', 'fn' => function (string $o) use ($LUACHECK, $GIT, $ROOT, $opts) {
	global $DIFFBASE;
	$files = qgScoped('lua');
	$full = $files === null;
	$targets = [];
	if ($full) {
		$targets = ['deploy/server-overrides'];
		$ruleFiles = qgWalk("$ROOT/deploy/server-overrides", 'lua');
	} else {
		foreach ($files as $f) {
			if (stripos($f, 'deploy/server-overrides/') === 0 || isset($opts['luacheck-any'])) { $targets[] = $f; continue; }
			// a server\ file is checked through its override (the same bytes when L12 holds); one without an override as it is
			if (preg_match('#^server/(data|data-otservbr-global)/#i', $f)) {
				$ov = 'deploy/server-overrides/' . substr($f, strlen('server/'));
				$targets[] = is_file("$ROOT/$ov") ? $ov : $f;
			}
		}
		$targets = array_values(array_unique($targets));
		$ruleFiles = $targets;
	}
	if (!$targets) { file_put_contents($o, "no datapack Lua in scope\n"); return ['items' => [], 'summary' => 'no datapack Lua in scope', 'error' => null, 'full' => $full]; }
	// (luacheck.exe finds a config only by a path written with backslashes)
	$config = str_replace('/', '\\', qgAbs($opts['luacheck-config'] ?? 'tools/quality-gate/luacheckrc.lua'));
	if (!is_file($config)) return ['items' => [], 'summary' => '', 'error' => "no luacheck config $config (tools\\php\\php.exe tools\\quality-gate\\make-globals.php writes it)", 'full' => $full];
	$flags = ['--config', $config, '--formatter=plain', '--codes', '--no-color', '--no-cache'];
	$all = '';
	$items = [];
	foreach (array_chunk($targets, 150) as $i => $batch) {
		$part = "$o.$i";
		$rc = qgRun(array_merge([$LUACHECK], $batch, $flags), $part);
		$t = (string)file_get_contents($part);
		@unlink($part);
		$all .= $t;
		if ($rc > 2) return ['items' => [], 'summary' => '', 'error' => "luacheck exit $rc: " . trim(substr($t, 0, 400)), 'full' => $full];
		foreach (qgLines($t) as $l) {
			if (!preg_match('/^(.+?):(\d+):\d+: \(([EW]\d+)\)/', $l, $m)) continue;
			$file = qgRel(str_replace('\\', '/', $m[1]));
			$src = @file(qgAbs($file), FILE_IGNORE_NEW_LINES);
			$text = $src ? qgNormKey($src[(int)$m[2] - 1] ?? '') : '';
			$items[] = "$file :: {$m[3]} :: $text";
		}
	}
	// the lessons' rules; L41 only on the lines the change adds
	$rules = [];
	foreach ($ruleFiles as $f) {
		$text = @file_get_contents(qgAbs($f));
		if ($text === false) continue;
		$added = null;
		foreach (qgLuaRules($text, $f) as [$ln, $code, $line]) {
			if ($code === 'L41') {
				if ($full) continue;
				if ($added === null) {
					// (a file git does not track, or one outside the repository: every line is added)
					[$rc, $ls] = qgCapture([$GIT, 'ls-files', '--', qgRel($f)]);
					if ($rc !== 0 || trim($ls) === '') {
						$added = true;
					} else {
						[$rc, $d] = qgCapture(array_merge([$GIT], $DIFFBASE, ['--', qgRel($f)]));
						$added = qgAddedLines($d);
					}
				}
				if ($added !== true && !isset($added[$ln])) continue;
			}
			$k = qgRel($f) . " :: $code :: " . qgNormKey($line);
			$items[] = $k;
			$rules[] = "$f:$ln: ($code) " . trim($line);
		}
	}
	file_put_contents($o, $all . implode("\n", $rules) . "\n");
	// a baseline holds what is committed: the files with changes not yet committed (another chat's work in progress) are
	// read as HEAD has them (git show HEAD:<path> into the gate's folder), a file not in HEAD is left out
	if (isset($opts['write-baseline']) && $full) {
		global $OUT;
		[$rc, $st] = qgCapture([$GIT, 'status', '--porcelain', '--', 'deploy/server-overrides']);
		$head = "$OUT/head";
		$redo = [];
		foreach (qgLines($st) as $l) {
			$p = trim(substr($l, 3));
			if (strtolower(pathinfo($p, PATHINFO_EXTENSION)) !== 'lua') continue;
			$redo[$p] = true;
			[$rc, $blob] = qgCapture([$GIT, 'show', "HEAD:$p"]);
			if ($rc !== 0) continue;
			@mkdir(dirname("$head/$p"), 0777, true);
			file_put_contents("$head/$p", $blob);
		}
		if ($redo) {
			$items = array_values(array_filter($items, fn($k) => !isset($redo[explode(' :: ', $k)[0]])));
			$copies = array_values(array_filter(array_keys($redo), fn($p) => is_file("$head/$p")));
			if ($copies) {
				qgRun(array_merge([$LUACHECK], $copies, $flags), "$o.head", $head);
				foreach (qgLines((string)file_get_contents("$o.head")) as $l) {
					if (!preg_match('/^(.+?):(\d+):\d+: \(([EW]\d+)\)/', $l, $m)) continue;
					$file = str_replace('\\', '/', $m[1]);
					$src = @file("$head/$file", FILE_IGNORE_NEW_LINES);
					$items[] = "$file :: {$m[3]} :: " . ($src ? qgNormKey($src[(int)$m[2] - 1] ?? '') : '');
				}
				foreach ($copies as $p) {
					foreach (qgLuaRules((string)file_get_contents("$head/$p"), $p) as [$ln, $code, $line]) {
						if ($code !== 'L41') $items[] = "$p :: $code :: " . qgNormKey($line);
					}
				}
			}
		}
	}
	return ['items' => $items, 'summary' => ($full ? 'every override' : count($targets) . ' file(s)') . ($full ? ' (L41 only on added lines: not in -All)' : ''),
		'error' => null, 'full' => $full, 'baseline' => qgAbs($opts['luacheck-baseline'] ?? 'tools/quality-gate/luacheck-baseline.txt')];
}];

$CHECKS['shellcheck'] = ['quick' => true, 'title' => 'shellcheck (the tracked .sh files)', 'fn' => function (string $o) use ($SHELLCHECK, $GIT, $ROOT, $opts) {
	[$rc, $t] = qgCapture([$GIT, 'ls-files', '--', '*.sh']);
	$files = array_values(array_filter(qgLines($t), fn($f) => is_file("$ROOT/$f")));
	foreach (qgScoped('sh') ?? [] as $f) if (!in_array($f, $files, true)) $files[] = $f;
	if (!$files) { file_put_contents($o, "no shell scripts\n"); return ['items' => [], 'summary' => 'no shell scripts', 'error' => null, 'full' => true]; }
	$rc = qgRun(array_merge([$SHELLCHECK, '-f', 'gcc'], $files), $o);
	$text = (string)file_get_contents($o);
	$items = [];
	foreach (qgLines($text) as $l) {
		if (!preg_match('/^(.+?):(\d+):\d+: \w+: .*\[(SC\d+)\]$/', $l, $m)) continue;
		$file = str_replace('\\', '/', $m[1]);
		$src = @file(qgAbs($file), FILE_IGNORE_NEW_LINES);
		$items[] = "$file :: {$m[3]} :: " . ($src ? qgNormKey($src[(int)$m[2] - 1] ?? '') : '');
	}
	if ($rc > 1 && !$items) return ['items' => [], 'summary' => '', 'error' => "shellcheck exit $rc: " . trim(substr($text, 0, 400)), 'full' => true];
	return ['items' => $items, 'summary' => count($files) . ' files', 'error' => null, 'full' => true, 'baseline' => qgAbs($opts['shellcheck-baseline'] ?? 'tools/quality-gate/shellcheck-baseline.txt')];
}];

// lesson L12: every override equals its server\ copy, in git's index (what the commit takes) and on disk
$CHECKS['overrides'] = ['quick' => true, 'title' => 'overrides equal their server\ copies (L12)', 'fn' => function (string $o) use ($GIT, $ROOT, $opts) {
	$ovRoot = qgAbs($opts['overrides'] ?? 'deploy/server-overrides');
	$srvRoot = qgAbs($opts['server'] ?? 'server');
	$items = [];
	$log = [];
	$n = 0;
	if (!isset($opts['no-index'])) {
		$repo = isset($opts['repo']) ? qgAbs($opts['repo']) : null;
		[$rc1, $a] = qgCapture([$GIT, 'ls-files', '-s', '--', 'deploy/server-overrides'], $repo);
		[$rc2, $b] = qgCapture([$GIT, 'ls-files', '-s', '--', 'server'], $repo);
		if ($rc1 !== 0 || $rc2 !== 0) return ['items' => [], 'summary' => '', 'error' => 'git ls-files -s failed', 'full' => true];
		$srv = [];
		foreach (qgLines($b) as $l) if (preg_match('/^\d+ ([0-9a-f]+) \d+\t(.+)$/', $l, $m)) $srv[substr($m[2], strlen('server/'))] = $m[1];
		foreach (qgLines($a) as $l) {
			if (!preg_match('/^\d+ ([0-9a-f]+) \d+\t(.+)$/', $l, $m)) continue;
			$rel = substr($m[2], strlen('deploy/server-overrides/'));
			if (!isset($srv[$rel])) { $items[] = "$rel :: not in git's index under server/"; continue; }
			if ($srv[$rel] !== $m[1]) $items[] = "$rel :: differs in git's index (what a commit takes)";
		}
		$log[] = 'index: ' . count(qgLines($a)) . ' overrides compared';
	}
	// on disk: with a file scope (the staged files, -Files, -Since), a pair outside it that differs is noted, not failed:
	// it is most likely another chat's edit in progress (one copy written, the other next); git's index above is what
	// any commit takes, so it fails for every file
	global $FILES;
	$inScope = null;
	if ($FILES !== null) {
		$inScope = [];
		foreach ($FILES as $f) {
			if (stripos($f, 'deploy/server-overrides/') === 0) $inScope[strtolower(substr($f, strlen('deploy/server-overrides/')))] = true;
			elseif (stripos($f, 'server/') === 0) $inScope[strtolower(substr($f, strlen('server/')))] = true;
			else $inScope[strtolower(qgAbs($f))] = true;
		}
	}
	$outside = [];
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($ovRoot, FilesystemIterator::SKIP_DOTS));
	foreach ($it as $f) {
		if (!$f->isFile()) continue;
		$n++;
		$rel = str_replace('\\', '/', substr($f->getPathname(), strlen($ovRoot) + 1));
		$s = "$srvRoot/$rel";
		$problem = null;
		if (!is_file($s)) $problem = "$rel :: missing on disk under server/";
		elseif (filesize($s) !== $f->getSize() || md5_file($s) !== md5_file($f->getPathname())) $problem = "$rel :: differs on disk";
		if ($problem === null) continue;
		$scoped = $inScope === null || isset($inScope[strtolower($rel)]) || isset($inScope[strtolower(str_replace('\\', '/', $f->getPathname()))]) || isset($inScope[strtolower($s)]);
		if ($scoped) $items[] = $problem; else $outside[] = $problem;
	}
	$log[] = "disk: $n overrides compared";
	$notes = array_map(fn($p) => "outside the scope, not failed (another chat's edit in progress?): $p", $outside);
	file_put_contents($o, implode("\n", array_merge($log, $items, $notes)) . "\n");
	return ['items' => $items, 'summary' => implode(', ', $log) . ($outside ? ', ' . count($outside) . ' outside the scope differ (noted)' : ''), 'error' => null, 'full' => true, 'notes' => $notes];
}];

// lesson L06, CLAUDE.md section 4: a test that no runner calls stops protecting us. Since the owner's D118 (2026-10-16)
// a new one fails (it was a warning until R1 grouped them); known-orphans.txt holds the old ones and only shrinks. A
// test file git does not know yet (another chat's work in progress, not staged) is only noted, so it cannot block the
// other chats' commits; it fails the commit that stages it.
$CHECKS['orphans'] = ['quick' => true, 'title' => 'tests named by a runner (L06, L55; a new test needs one: D118)', 'fn' => function (string $o) use ($ROOT, $GIT, $opts) {
	$dir = qgAbs($opts['tests-dir'] ?? 'deploy/tests');
	$runners = array_map(fn($n) => "$dir/$n", ['run.ps1', 'tools-suite.ps1', 'website-suite.ps1', 'engine-suite.ps1', 'systems-suite.ps1', 'login-suite.ps1', 'release-suite.ps1', 'quest-regression.ps1', 'npc-regression.ps1']);
	// the gate is a runner too (its offline tests), and so are the Lunaris Client's runners, their deep-test scenes and the
	// Hall of Phases tour (they call server-side tests by name: R1's draft, 2026-10-15)
	$runners[] = "$ROOT/tools/quality-gate/gate.php";
	$extra = isset($opts['extra-runners']) ? array_filter(explode(';', $opts['extra-runners']))
		: ['deploy/ltc/feasibility/*-run.ps1', 'deploy/ltc/feasibility/run.ps1', 'deploy/ltc/feasibility/deep_test/*.lua', 'deploy/maps/*/tour/run-tour.ps1'];
	foreach ($extra as $pattern) foreach (glob(qgAbs($pattern)) ?: [] as $f) $runners[] = str_replace('\\', '/', $f);
	$scan = qgOrphanScan($dir, $runners);
	// the files git knows (tracked or staged); in a folder git tracks nothing of (the gate's own test: outside any
	// repository, or under the ignored logs\ when the gate runs the test) every file counts
	[$rcLs, $ls] = qgCapture([$GIT, '-C', $dir, 'ls-files', '--', '.']);
	$lsList = $rcLs === 0 ? qgLines($ls) : [];
	$known = $lsList ? array_flip(array_map('strtolower', $lsList)) : null;
	$items = [];
	$lines = [];
	$untracked = [];
	foreach ($scan as $f => $x) {
		if ($x['reached'] || $x['kind'] === 'tool') continue; // (a tool says so in its header: R1, 2026-10-16)
		if ($known !== null && !isset($known[strtolower($f)])) { $untracked[] = $f; $lines[] = "$f\t{$x['kind']}\tnot in git yet"; continue; }
		$items[] = $f;
		$lines[] = "$f\t{$x['kind']}";
	}
	file_put_contents($o, implode("\n", $lines) . "\n");
	$notes = $untracked ? ['not in git yet, so not counted until a commit stages them (another chat\'s work in progress?): ' . implode(', ', $untracked)] : [];
	return ['items' => $items, 'summary' => count($scan) . ' files, ' . count($items) . ' in no runner', 'error' => null, 'full' => true, 'notes' => $notes,
		'known' => $opts['orphans-known'] ?? "$ROOT/tools/quality-gate/known-orphans.txt"];
}];

// lesson L22: a table row keeps its header's cell count
$CHECKS['tables'] = ['quick' => true, 'title' => "the records' tables keep their shape (L22)", 'fn' => function (string $o) use ($opts) {
	$files = isset($opts['tables']) ? array_filter(explode(';', $opts['tables'])) : ['deploy/LAUNCH-PLAN.md', 'deploy/PATCHES.md', 'deploy/LESSONS.md', 'deploy/TEAM-BOARD.md'];
	// and the monthly files old rows move to (the owner's D117, 2026-10-16: deploy/records/)
	if (!isset($opts['tables'])) foreach (glob(qgAbs('deploy/records') . '/*.md') ?: [] as $f) $files[] = qgRel($f);
	$items = [];
	$log = [];
	foreach ($files as $f) {
		$text = @file_get_contents(qgAbs($f));
		if ($text === false) return ['items' => [], 'summary' => '', 'error' => "cannot read $f", 'full' => true];
		foreach (qgTableProblems($text, qgRel(qgAbs($f))) as [$line, $key, $msg]) { $items[] = $key; $log[] = $msg; }
	}
	file_put_contents($o, implode("\n", $log) . "\n");
	return ['items' => $items, 'summary' => count($files) . ' files', 'error' => null, 'full' => true];
}];

// (the longest check: started with the gate, beside the others, and collected in its turn)
$CHECKS['tools-suite'] = ['quick' => false, 'early' => true, 'title' => 'tools-suite.ps1 (our tools, no server)', 'fn' => function (string $o) use ($ROOT, $opts) {
	global $EARLY;
	$cmd = ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', qgAbs($opts['tools-suite'] ?? 'deploy/tests/tools-suite.ps1')];
	$rc = isset($EARLY['tools-suite']) ? proc_close($EARLY['tools-suite']) : qgRun($cmd, $o);
	$text = (string)file_get_contents($o);
	$items = [];
	foreach (qgLines($text) as $l) if (preg_match('/^FAIL (deploy\\\\tests\\\\\S+)$/', trim($l), $m)) $items[] = str_replace('\\', '/', $m[1]);
	if ($rc !== 0 && !$items) $items[] = "tools-suite exit $rc";
	$sum = preg_match('/^tools-suite: .*$/m', $text, $m) ? trim($m[0]) : '';
	return ['items' => $items, 'summary' => $sum, 'error' => null, 'full' => true];
}];

// tests that need nothing but PHP and LuaJIT, in no other runner (and the release's datapack test)
$CHECKS['offline-tests'] = ['quick' => false, 'title' => 'the offline tests in no other runner', 'fn' => function (string $o) use ($PHP, $opts) {
	$tests = ['p5_name_corpus', 'p5_name_rules_game', 'p3_daily_boosts_rules', 'qs_scan_fixes', 'p5_password_mails', 'release_datapack_test'];
	$dir = qgAbs($opts['offline-tests-dir'] ?? 'deploy/tests');
	// and systems-suite.ps1's stand-alone PHP tests, which need no server either (the owner's D118, 2026-10-16: the
	// quality backlog chats' tests for L01, L05, L14, L17, L60, L70, L84-L86 ran only when someone ran the server suite;
	// about 5 s together), read from its $standalone list as it is now
	$ssSrc = (string)@file_get_contents(qgAbs($opts['systems-suite'] ?? 'deploy/tests/systems-suite.ps1'));
	if (preg_match('/^\$standalone\s*=\s*@\((.*?)^\)/ms', $ssSrc, $blk) && preg_match_all("/File\s*=\s*'([A-Za-z0-9_.\-]+)\.php'/", qgStripComments($blk[1], 'ps1'), $mm)) {
		foreach ($mm[1] as $n) if (!in_array($n, $tests, true)) $tests[] = $n;
	}
	$items = [];
	$log = [];
	foreach ($tests as $t) {
		$f = "$o.$t.txt";
		$rc = qgRun([$PHP, "$dir/$t.php"], $f);
		$last = qgLines((string)file_get_contents($f));
		$log[] = sprintf('%-24s exit %d  %s', $t, $rc, end($last) ?: '');
		if ($rc !== 0) $items[] = $t;
	}
	file_put_contents($o, implode("\n", $log) . "\n");
	return ['items' => $items, 'summary' => count($tests) . ' tests', 'error' => null, 'full' => true];
}];

// the Lunaris Client's offline checks, read only, on the owner's copy when it exists
$CHECKS['client'] = ['quick' => false, 'title' => "the Lunaris Client's offline checks", 'fn' => function (string $o) use ($LUAJIT, $opts) {
	$copy = qgAbs($opts['client-copy'] ?? 'deploy/out/LunarisClient');
	if (!is_dir($copy)) { file_put_contents($o, "no $copy\n"); return ['items' => [], 'summary' => 'skipped: no ' . str_replace('/', '\\', qgRel($copy)), 'error' => null, 'full' => true, 'skip' => true]; }
	$ltc = qgAbs($opts['client-dir'] ?? 'deploy/ltc');
	$ps = ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File'];
	$runs = [
		'check-lua.ps1' => array_merge($ps, ["$ltc/check-lua.ps1"]),
		'check-styles.ps1' => array_merge($ps, ["$ltc/check-styles.ps1"]),
		'spells-test.ps1' => array_merge($ps, ["$ltc/feasibility/spells-test.ps1"]),
		'preset_name_test.lua' => [$LUAJIT, "$ltc/feasibility/preset_name_test.lua"],
	];
	$items = [];
	$log = [];
	foreach ($runs as $name => $cmd) {
		$f = "$o.$name.txt";
		$rc = qgRun($cmd, $f);
		$last = qgLines((string)file_get_contents($f));
		$log[] = sprintf('%-22s exit %d  %s', $name, $rc, end($last) ?: '');
		if ($rc !== 0) $items[] = $name;
	}
	file_put_contents($o, implode("\n", $log) . "\n");
	return ['items' => $items, 'summary' => count($runs) . ' checks', 'error' => null, 'full' => true];
}];

$CHECKS['facts'] = ['quick' => true, 'title' => 'marketing facts (check-facts.php)', 'fn' => function (string $o) use ($PHP, $opts) {
	$rc = qgRun([$PHP, qgAbs($opts['facts'] ?? 'deploy/marketing/check-facts.php')], $o);
	$text = (string)file_get_contents($o);
	$items = [];
	foreach (qgLines($text) as $l) if (preg_match('/^\s*FAIL\s+(.+)$/', $l, $m)) $items[] = $m[1];
	if ($rc !== 0 && !$items) $items[] = "check-facts exit $rc";
	$warn = preg_match_all('/^\s*WARN\b/m', $text);
	return ['items' => $items, 'summary' => ($rc === 0 ? 'PASS' : 'FAIL') . ", $warn WARN", 'error' => null, 'full' => true];
}];

// a chat's prompt file has what a new chat needs (the improvement loop chat, 2026-10-16; memory chat-prompt-kickoff):
// tools/improvement/prompt-check.php on the prompt files in scope; the 79 prompts of 2026-10-16 keep their misses in
// its baseline (they only shrink), so a new prompt, or a part an old one loses, fails
$CHECKS['prompts'] = ['quick' => true, 'title' => "chat prompts' parts (prompt-check.php)", 'fn' => function (string $o) use ($PHP, $opts) {
	global $FILES;
	$cmd = [$PHP, qgAbs($opts['prompt-check'] ?? 'tools/improvement/prompt-check.php'), '--keys'];
	if ($FILES !== null) {
		$base = isset($opts['prompt-root']) ? qgAbs($opts['prompt-root']) : null;
		$md = array_values(array_filter($FILES, fn($f) => preg_match('/\.md$/i', $f) && is_file($base !== null ? "$base/$f" : qgAbs($f))));
		if (!$md) { file_put_contents($o, "no prompt file in scope\n"); return ['items' => [], 'summary' => 'no prompt file in scope', 'error' => null, 'full' => false]; }
		$cmd[] = '--files=' . implode(';', $md);
	}
	$rc = qgRun($cmd, $o, null, isset($opts['prompt-root']) ? ['PROMPT_CHECK_ROOT' => qgAbs($opts['prompt-root'])] : []);
	$text = (string)file_get_contents($o);
	if ($rc > 1) return ['items' => [], 'summary' => '', 'error' => "prompt-check exit $rc: " . implode(' / ', array_slice(qgLines($text), -3)), 'full' => true];
	$items = [];
	foreach (qgLines($text) as $l) if (preg_match('/^KEY (.+)$/', $l, $m)) $items[] = $m[1];
	$sum = preg_match('/^prompt-check: (\d+ prompt files?, \d+ with every required part)/m', $text, $m) ? $m[1] : '';
	return ['items' => $items, 'summary' => $sum, 'error' => null, 'full' => $FILES === null,
		'baseline' => qgAbs($opts['prompt-baseline'] ?? 'tools/improvement/prompt-check-baseline.txt')];
}];

// the review queue (the owner's D115, 2026-10-16): open findings older than 7 days with no living owner, for the weekly
// review chat (deploy/QUALITY-REVIEW-CHAT-PROMPT.md). A note in the summary, never a failure.
$CHECKS['review-queue'] = ['quick' => true, 'title' => 'the review queue (records-view.php --stale; the weekly review takes it)', 'fn' => function (string $o) use ($PHP, $opts) {
	$cmd = [$PHP, qgAbs($opts['records-view'] ?? 'tools/improvement/records-view.php'), '--stale', '--count'];
	if (isset($opts['plan'])) $cmd[] = '--plan=' . $opts['plan'];
	$rc = qgRun($cmd, $o);
	$text = (string)file_get_contents($o);
	if ($rc !== 0) return ['items' => [], 'summary' => '', 'error' => "records-view exit $rc: " . implode(' / ', array_slice(qgLines($text), -2)), 'full' => true];
	$sum = preg_match('/^review queue: (\d+) open findings older than (\d+) days/m', $text, $m) ? "$m[1] findings older than $m[2] days whose row names no living owner" : 'no count';
	return ['items' => [], 'summary' => $sum, 'error' => null, 'full' => true];
}];

$CHECKS['go'] = ['quick' => false, 'go' => true, 'title' => "Go tests (the login server, boss-sprites) in scratch copies", 'fn' => function (string $o) use ($ROOT, $OUT, $GO, $opts) {
	// The one exception to "TMP in the stamped folder": boss-sprites' tests take a temporary folder to be outside any
	// repository (TestCanonicalSources walks up from it), so Go's TMP is a folder of the gate's own under the system's
	// temporary folder, removed after the run (Go's tests also remove their own temporary folders).
	$goTmp = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/lunaris-quality-gate-' . basename($OUT);
	@mkdir($goTmp, 0777, true);
	$env = ['GOPROXY' => 'off', 'GOTOOLCHAIN' => 'local', 'GOFLAGS' => '-mod=readonly', 'CGO_ENABLED' => '0', 'GOCACHE' => str_replace('/', '\\', "$OUT/go/cache"),
		'TMP' => str_replace('/', '\\', $goTmp), 'TEMP' => str_replace('/', '\\', $goTmp)];
	$items = [];
	$log = [];
	$cleanup = function () use ($goTmp) { qgRemoveTree($goTmp); };
	if (isset($opts['go-module'])) {
		// (the gate's own test: one module's tests, in a copy)
		$m = "$OUT/go/module";
		qgCopyTree(qgAbs($opts['go-module']), $m);
		$rc = qgRun([$GO, 'test', '-count=1', './...'], "$o.module.txt", $m, $env);
		file_put_contents($o, "module go test ./...: exit $rc\n");
		$cleanup();
		return ['items' => $rc !== 0 ? ['module'] : [], 'summary' => "module: exit $rc", 'error' => null, 'full' => true];
	}
	// the login server: upstream's source with our overrides on top, as deploy\build-login-server.ps1 does, in a copy
	$login = "$OUT/go/login-server";
	if (!is_dir("$ROOT/login-server-src/src")) {
		$log[] = 'login server: skipped (no login-server-src\)';
	} else {
		qgCopyTree("$ROOT/login-server-src", $login);
		qgCopyTree("$ROOT/deploy/login-server-overrides", $login);
		$rc = qgRun([$GO, 'test', './src/...'], "$o.login.txt", $login, $env);
		$log[] = "login server go test ./src/...: exit $rc";
		if ($rc !== 0) $items[] = 'login-server';
	}
	// boss-sprites: its own module, copied into a tree of the repository's shape (release_test.go reads
	// ..\..\deploy\release\release-list.json), with a copy of that list
	$bs = "$OUT/go/tree/tools/boss-sprites";
	qgCopyTree("$ROOT/tools/boss-sprites", $bs, ['boss-sprites.exe']);
	@mkdir("$OUT/go/tree/deploy/release", 0777, true);
	copy("$ROOT/deploy/release/release-list.json", "$OUT/go/tree/deploy/release/release-list.json");
	$rc = qgRun([$GO, 'test', '-count=1', './...'], "$o.boss-sprites.txt", $bs, $env + ['GOPATH' => str_replace('/', '\\', "$ROOT/tools/gopath")]);
	$log[] = "boss-sprites go test ./...: exit $rc";
	if ($rc !== 0) $items[] = 'boss-sprites';
	$cleanup();
	file_put_contents($o, implode("\n", $log) . "\n");
	return ['items' => $items, 'summary' => implode('; ', $log), 'error' => null, 'full' => true];
}];

function qgRemoveTree(string $dir): void
{
	if (!is_dir($dir)) return;
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($it as $f) $f->isDir() ? @rmdir($f->getPathname()) : @unlink($f->getPathname());
	@rmdir($dir);
}

function qgCopyTree(string $from, string $to, array $skip = []): void
{
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($from, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::SELF_FIRST);
	foreach ($it as $f) {
		$rel = substr($f->getPathname(), strlen($from) + 1);
		if (in_array(basename($rel), $skip, true)) continue;
		$dst = "$to/$rel";
		if ($f->isDir()) { if (!is_dir($dst)) mkdir($dst, 0777, true); continue; }
		if (!is_dir(dirname($dst))) mkdir(dirname($dst), 0777, true);
		copy($f->getPathname(), $dst);
	}
}

// ------------------------------------------------------------------------------------------------ run them
$only = isset($opts['only']) ? array_filter(array_map('trim', explode(',', (string)$opts['only']))) : [];
foreach ($only as $id) if (!isset($CHECKS[$id])) { fwrite(STDERR, "gate.php: no check named $id (" . implode(', ', array_keys($CHECKS)) . ")\n"); exit(2); }
$known = qgReadKnown($opts['known'] ?? "$ROOT/deploy/tests/quality-gate-known.txt");

$report = [];
$say = function (string $s) use (&$report) { echo $s, "\n"; $report[] = $s; };
$say('quality gate ' . date('Y-m-d H:i:s') . ' (scripts/quality-gate.ps1; tools/quality-gate/gate.php)');
$say("scope: $scopeLabel" . ($QUICK ? '; -Quick' : ''));
$say("output: " . str_replace('/', '\\', $OUT));
foreach ($NOTES as $n) $say("NOTE $n");
$say('');

$t0 = microtime(true);
// the checks marked "early" start now, in the background (their output file is the one their turn would use)
$EARLY = [];
$wanted = function (string $id, array $c) use ($only, $QUICK, $opts): bool {
	if ($only) return in_array($id, $only, true);
	if ($QUICK && !$c['quick']) return false;
	return empty($c['go']) || isset($opts['go']);
};
$num = 0;
foreach ($CHECKS as $id => $c) {
	$num++;
	if (empty($c['early']) || !$wanted($id, $c)) continue;
	$o = sprintf('%s/%02d-%s.txt', $OUT, $num, $id);
	if ($id === 'tools-suite') {
		$p = proc_open(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', qgAbs($opts['tools-suite'] ?? 'deploy/tests/tools-suite.ps1')],
			[0 => ['pipe', 'r'], 1 => ['file', $o, 'w'], 2 => ['redirect', 1]], $pipes, $ROOT, $ENV);
		if (is_resource($p)) { fclose($pipes[0]); $EARLY[$id] = $p; }
	}
}
$newTotal = 0;
$num = 0;
foreach ($CHECKS as $id => $c) {
	$num++;
	if (!$wanted($id, $c)) continue;
	$o = sprintf('%s/%02d-%s.txt', $OUT, $num, $id);
	$t = microtime(true);
	try {
		$r = ($c['fn'])($o);
	} catch (Throwable $e) {
		$r = ['items' => [], 'summary' => '', 'error' => get_class($e) . ': ' . $e->getMessage(), 'full' => true];
	}
	$secs = microtime(true) - $t;
	$level = $c['level'] ?? 'fail';
	$knownFor = $known[$id] ?? [];
	if (!empty($r['baseline'])) {
		// today's warnings (part B): the baseline's lines count as known, beside the known file's own lines
		foreach (qgReadBaseline($r['baseline']) as $k => $ls) foreach ($ls as $x) $knownFor[$k][] = $x;
		if (isset($opts['write-baseline']) && $ALL && $r['error'] === null) {
			$keys = array_map('qgNormKey', $r['items']);
			sort($keys, SORT_STRING);
			$head = "# The quality gate's baseline for its check \"$id\" (tools/quality-gate/gate.php): today's warnings, one key a line\n"
				. "# (the file, the code, the line's text). Written by: scripts\\quality-gate.ps1 -All -WriteBaseline (" . date('Y-m-d H:i') . ").\n"
				. "# A warning in here is known; a new one fails the gate. It only shrinks: a fixed warning is reported \"gone\";\n"
				. "# write the baseline again in the fix's commit. Never add a line by hand to let a new warning through.\n";
			file_put_contents($r['baseline'], $head . implode("\n", $keys) . "\n");
			$say("       baseline written: " . count($keys) . ' lines -> ' . qgRel($r['baseline']));
			$knownFor = [];
			foreach ($keys as $k) $knownFor[$k][] = ['ref' => 'baseline', 'line' => 0];
		}
	}
	if (!empty($r['known'])) {
		// the orphans keep their own list (tools/quality-gate/known-orphans.txt: one file name a line, "#" comments)
		$knownFor = [];
		foreach (is_file($r['known']) ? file($r['known'], FILE_IGNORE_NEW_LINES) : [] as $l) {
			$l = trim($l);
			if ($l !== '' && $l[0] !== '#') $knownFor[qgNormKey(preg_split('/\s+\|\s+/', $l)[0])][] = ['ref' => '', 'line' => 0];
		}
	}
	[$new, $old, $gone] = qgSplitKnown($r['items'], $knownFor);
	if ($r['error'] !== null) {
		$status = 'FAIL';
	} elseif (!empty($r['skip'])) {
		$status = 'SKIP';
	} elseif ($new) {
		$status = $level === 'warn' ? 'WARN' : 'FAIL';
	} else {
		$status = 'PASS';
	}
	if ($status === 'FAIL') $newTotal++;
	$say(sprintf('%-4s %-12s %5.1fs  %s%s%s', $status, $id, $secs, $c['title'],
		$r['summary'] !== '' ? " - {$r['summary']}" : '',
		($old ? '; ' . count($old) . ' known' : '') . ($new ? '; ' . count($new) . ' new' : '')));
	if ($r['error'] !== null) $say("       the check could not run: {$r['error']}");
	foreach ($r['notes'] ?? [] as $n) $say("       note: $n");
	foreach (array_slice($new, 0, $level === 'warn' ? 10 : 40) as $k) $say("       new: $k");
	if (count($new) > ($level === 'warn' ? 10 : 40)) $say('       ... (all of them in ' . basename($o) . ')');
	if ($r['full'] && $gone) foreach (array_slice($gone, 0, 10) as $k) $say("       gone (no longer seen; take it out of the known list): $k");
}
$total = microtime(true) - $t0;
$say('');
$say(sprintf('%s in %.1f s: %s', $newTotal ? 'FAIL' : 'PASS', $total, $newTotal ? "$newTotal check(s) with a new failure (above)" : 'no new failure'));
file_put_contents("$OUT/report.txt", implode("\n", $report) . "\n");
exit($newTotal ? 1 : 0);
