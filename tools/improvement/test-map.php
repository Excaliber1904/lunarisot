<?php
// Which tests cover a changed file (the improvement loop chat, 2026-10-16; deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md part E).
// It only prints; it runs no test, starts no server, stages nothing.
//   tools\php\php.exe tools\improvement\test-map.php --files=a;b      the tests for these files, with the commands to run
//   tools\php\php.exe tools\improvement\test-map.php --coverage       our changed files that no test covers (a report)
//   ... --json                                                        machine-readable (the gate's -Suggest)
// Built fresh at every run, so it never goes stale (L55's class; R1, 2026-10-16: the runners change every day):
//   1. the area rules below (CLAUDE.md section 4: a shared hot path runs its area's regression, L09);
//   2. the tests committed together with the file (CLAUDE.md: a fix and its test go in one commit), from `git log`;
//      commits of more than 40 files are skipped (sweeps, imports), records files are not sources;
//   3. each test's runner and command, read from the runners themselves (the quest regression's $Quests keys, the
//      suites' lists): "quest-regression.ps1 -Only <key>", a suite, or run.ps1 with the test's own header line.
// A datapack file counts once for its two copies (server/<path> and deploy/server-overrides/<path>, L12).
declare(strict_types=1);

$ROOT = getenv('TEST_MAP_ROOT') ?: dirname(__DIR__, 2);
$GIT = getenv('TEST_MAP_GIT') ?: "$ROOT/tools/git/cmd/git.exe";
$opts = ['files' => null, 'coverage' => false, 'json' => false, 'max-commit' => 40, 'top' => 6];
foreach (array_slice($argv, 1) as $a) {
	if (preg_match('/^--files=(.*)$/', $a, $m)) $opts['files'] = array_values(array_filter(array_map('trim', preg_split('/[;,]/', $m[1]))));
	elseif ($a === '--coverage') $opts['coverage'] = true;
	elseif ($a === '--json') $opts['json'] = true;
	elseif (preg_match('/^--top=(\d+)$/', $a, $m)) $opts['top'] = (int)$m[1];
	else { fwrite(STDERR, "usage: test-map.php --files=a;b | --coverage [--json] [--top=N]\n"); exit(2); }
}
if ($opts['files'] === null && !$opts['coverage']) { fwrite(STDERR, "usage: test-map.php --files=a;b | --coverage [--json]\n"); exit(2); }

// --- the area rules (shared hot paths and their regressions; CLAUDE.md section 4) --------------------------------------
$AREAS = [
	['#^data/npclib/#', 'the NPC library (L09)', ['npc-regression.ps1', 'quest-regression.ps1']],
	['#^data/scripts/creaturescripts/(player/)?login\.lua$|^data/creaturescripts/scripts/login\.lua$#', 'login.lua (L09, L70)', ['quest-regression.ps1 -Only login', 'systems-suite.ps1', 'login-suite.ps1']],
	['#^data/events/scripts/player\.lua$#', 'the player events', ['quest-regression.ps1', 'systems-suite.ps1']],
	['#^data/libs/systems/#', 'the systems libs', ['systems-suite.ps1']],
	['#^data/libs/(functions/)?register_|^data/scripts/lib/register_#', 'the register_* libs', ['quest-regression.ps1', 'npc-regression.ps1']],
	['#^data/libs/gamestore/|^data/modules/scripts/gamestore/#', 'the Store', ['systems-suite.ps1']],
	['#^website/system/#', "the website's system/", ['website-suite.ps1', 'website-suite.ps1 -WithBots']],
	['#^website/#', 'the website', ['website-suite.ps1']],
	['#^deploy/login-server-overrides/#', 'the login server', ['login-suite.ps1', 'quality-gate.ps1 -Go']],
	['#^deploy/canary/fixes/#', 'an engine diff', ['engine-suite.ps1', 'quest-regression.ps1 (when items move: -Only km, L79)']],
	['#^deploy/ltc/#', 'the Lunaris Client', ['the client suites in deploy/ltc/feasibility (memory otclient-ltc)']],
	['#^deploy/linux/|^deploy/build-bundle\.ps1$|^deploy/release#', 'the VPS build and release', ['release-suite.ps1']],
	['#^deploy/tests/run\.ps1$|^deploy/tests/[a-z-]+-suite\.ps1$|^deploy/tests/quest-regression\.ps1$|^deploy/tests/npc-regression\.ps1$|^tools/quality-gate/|^scripts/quality-gate\.ps1$#', 'a shared test tool (L83: a scratch copy)', ['tools-suite.ps1', 'quality-gate.ps1 -All']],
];

// --- helpers ---------------------------------------------------------------------------------------------------------
function tmKey(string $p): string
{
	$p = str_replace('\\', '/', $p);
	if (preg_match('#^(?:server|deploy/server-overrides)/(.+)$#', $p, $m)) return $m[1]; // one key for both copies
	return $p;
}
function tmIsTest(string $p): bool
{
	if (preg_match('#^deploy/tests/(run|[a-z-]+-suite|quest-regression|npc-regression|run-lease)\.ps1$#', $p)) return false; // (a runner, not a test)
	return (bool)preg_match('#^deploy/tests/[^/]+\.(lua|ps1|php|sh)$|^deploy/ltc/feasibility/[^/]+\.(lua|ps1|php)$|^deploy/ltc/feasibility/deep_test/[^/]+\.lua$#', $p);
}
function tmIsRecord(string $p): bool
{
	return (bool)preg_match('#^deploy/[^/]+\.md$|^deploy/(quests|quest-chats|playtest-fixes|reviews|marketing|upstream)/|^CLAUDE\.md$|^tools/quality-gate/(known-orphans|.*-baseline)\.txt$|^deploy/tests/quality-gate-known\.txt$|\.md$#', $p);
}
function tmGit(string $git, string $root, array $args): array
{
	$p = proc_open(array_merge([$git], $args), [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, $root);
	if (!is_resource($p)) return [-1, ''];
	$out = stream_get_contents($pipes[1]);
	fclose($pipes[1]);
	stream_get_contents($pipes[2]);
	fclose($pipes[2]);
	return [proc_close($p), $out];
}

// --- the runners: which runner names each test, and the command for it -------------------------------------------------
$testsDir = "$ROOT/deploy/tests";
$runnerOf = []; // test basename (no extension) => [command, ...]
$qr = @file_get_contents("$testsDir/quest-regression.ps1") ?: '';
if (preg_match_all("/^\s*'([a-z0-9_]+)'\s*=\s*@\{[^\n]*?Tests\s*=\s*@\(([^)]*)\)/m", $qr, $mm, PREG_SET_ORDER)) {
	foreach ($mm as $q) {
		preg_match_all("/'([A-Za-z0-9_]+)'/", $q[2], $t);
		foreach ($t[1] as $name) $runnerOf[strtolower($name)][] = "quest-regression.ps1 -Only $name (quest '{$q[1]}')";
	}
}
// the suites: a test a suite names, and what that test names in turn (a .ps1 wrapper and its .lua), as the gate's orphan
// scan reads them (tools/quality-gate/lib.php: comments do not count), but never through another runner
require_once "$ROOT/tools/quality-gate/lib.php";
$suites = ['npc-regression.ps1', 'engine-suite.ps1', 'systems-suite.ps1', 'website-suite.ps1', 'login-suite.ps1', 'release-suite.ps1', 'tools-suite.ps1'];
$stop = array_fill_keys(array_merge($suites, ['quest-regression.ps1', 'run.ps1', 'run-lease.ps1']), true);
$byName = [];
foreach (scandir($testsDir) ?: [] as $f) if (is_file("$testsDir/$f") && preg_match('/^(.+)\.(lua|ps1|php|sh)$/', $f, $m)) $byName[strtolower($m[1])][] = $f;
$names = function (string $path) use ($byName): array {
	$ext = strtolower(pathinfo($path, PATHINFO_EXTENSION));
	$code = qgStripComments((string)@file_get_contents($path), $ext);
	$hits = [];
	if (preg_match_all('/[A-Za-z0-9_][A-Za-z0-9_.\-]*/', $code, $m)) foreach (array_unique($m[0]) as $tok) {
		$t = strtolower($tok);
		foreach (array_unique([$t, preg_replace('/\.(lua|ps1|php|sh)$/', '', $t)]) as $c) foreach ($byName[$c] ?? [] as $f) $hits[$f] = true;
	}
	return array_keys($hits);
};
foreach ($suites as $r) {
	$queue = ["$testsDir/$r"];
	$seen = [];
	while ($queue) {
		$p = array_shift($queue);
		if (isset($seen[$p])) continue;
		$seen[$p] = true;
		foreach ($names($p) as $f) {
			if (isset($stop[strtolower($f)])) continue;
			$base = strtolower(pathinfo($f, PATHINFO_FILENAME));
			if (!in_array($r, $runnerOf[$base] ?? [], true)) $runnerOf[$base][] = $r;
			$queue[] = "$testsDir/$f";
		}
	}
}
foreach ($runnerOf as $k => $v) $runnerOf[$k] = array_values(array_unique($v));
// a test's own run.ps1 line in its header (the first 25 lines), for one run by hand
function tmHeaderRun(string $file): ?string
{
	if (!is_file($file)) return null;
	foreach (array_slice(file($file, FILE_IGNORE_NEW_LINES) ?: [], 0, 25) as $l) {
		if (preg_match('/(run\.ps1\s[^`"]*?\b[a-z0-9_]+)\s*$/i', trim(preg_replace('/^\s*(--|#|\/\/)\s*/', '', $l)), $m)) return 'deploy\\tests\\' . trim($m[1]);
	}
	return null;
}

// --- the history: tests committed with each file ----------------------------------------------------------------------
[$code, $log] = tmGit($GIT, $ROOT, ['log', '--name-only', '--no-renames', '--format=@@%h']);
if ($code !== 0) { fwrite(STDERR, "git log failed ($code)\n"); exit(2); }
$edges = []; // source key => test path => count
$touched = []; // source key => commits
$commit = [];
$flush = function () use (&$commit, &$edges, &$touched, $opts) {
	if (!$commit || count($commit) > $opts['max-commit']) { $commit = []; return; }
	$tests = array_values(array_filter($commit, 'tmIsTest'));
	$keys = [];
	foreach ($commit as $f) if (!tmIsTest($f) && !tmIsRecord($f)) $keys[tmKey($f)] = true; // (a datapack file's two copies count once)
	foreach (array_keys($keys) as $k) {
		$touched[$k] = ($touched[$k] ?? 0) + 1;
		foreach ($tests as $t) $edges[$k][$t] = ($edges[$k][$t] ?? 0) + 1;
	}
	$commit = [];
};
foreach (preg_split('/\r?\n/', $log) as $l) {
	if (strpos($l, '@@') === 0) { $flush(); continue; }
	if (trim($l) !== '') $commit[] = trim($l);
}
$flush();

// --- answer -----------------------------------------------------------------------------------------------------------
function tmTestInfo(string $t, array $runnerOf, string $root): array
{
	$base = strtolower(pathinfo($t, PATHINFO_FILENAME));
	$exists = is_file("$root/$t");
	$run = $runnerOf[$base] ?? [];
	$hand = $exists && strpos($t, 'deploy/tests/') === 0 ? tmHeaderRun("$root/$t") : null;
	return ['test' => $t, 'exists' => $exists, 'runners' => $run, 'by-hand' => $hand];
}
if ($opts['files'] !== null) {
	$answer = [];
	foreach ($opts['files'] as $f) {
		$rel = str_replace('\\', '/', $f);
		if (tmIsRecord($rel)) { $answer[] = ['file' => $rel, 'kind' => 'record', 'areas' => [], 'tests' => []]; continue; }
		if (tmIsTest($rel)) { $answer[] = ['file' => $rel, 'kind' => 'test', 'areas' => [], 'tests' => [tmTestInfo($rel, $runnerOf, $ROOT)]]; continue; }
		$k = tmKey($rel);
		$areas = [];
		foreach ($AREAS as [$re, $name, $cmds]) if (preg_match($re, $k) || preg_match($re, $rel)) $areas[] = ['area' => $name, 'run' => $cmds];
		$tests = [];
		$list = $edges[$k] ?? [];
		arsort($list);
		foreach (array_slice($list, 0, $opts['top'], true) as $t => $n) $tests[] = tmTestInfo($t, $runnerOf, $ROOT) + ['commits' => $n];
		$answer[] = ['file' => $rel, 'kind' => 'source', 'areas' => $areas, 'tests' => $tests, 'more' => max(0, count($list) - $opts['top'])];
	}
	if ($opts['json']) { echo json_encode($answer, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES), "\n"; exit(0); }
	$cmds = [];
	foreach ($answer as $a) {
		echo $a['file'] . ($a['kind'] !== 'source' ? " ({$a['kind']})" : '') . "\n";
		foreach ($a['areas'] as $ar) { echo "  area: {$ar['area']}: " . implode('; ', $ar['run']) . "\n"; foreach ($ar['run'] as $c) $cmds[$c] = true; }
		foreach ($a['tests'] as $t) {
			$where = $t['runners'] ? implode('; ', $t['runners']) : ($t['by-hand'] ? "no runner; by hand: {$t['by-hand']}" : 'no runner');
			echo "  test: {$t['test']}" . (isset($t['commits']) ? " ({$t['commits']} commits together)" : '') . (!$t['exists'] ? ' (gone)' : '') . " -> $where\n";
			if ($t['exists']) foreach ($t['runners'] as $c) $cmds[$c] = true;
		}
		if ($a['kind'] === 'source' && !$a['areas'] && !$a['tests']) echo "  no test found: none was ever committed with it, and no area rule covers it\n";
		if (!empty($a['more'])) echo "  (and {$a['more']} more tests committed with it: --top=N)\n";
	}
	if ($cmds) { echo "The server-tier runs to consider (this prints; it runs nothing):\n"; foreach (array_keys($cmds) as $c) echo "  $c\n"; }
	exit(0);
}
// --coverage: files our commits changed (datapack overrides, website, our tools) with no test committed beside them
$rows = [];
foreach ($touched as $k => $n) {
	if (isset($edges[$k])) continue;
	$area = null;
	foreach ($AREAS as [$re, $name]) if (preg_match($re, $k)) { $area = $name; break; }
	$rows[] = [$k, $n, $area];
}
usort($rows, fn($a, $b) => $b[1] <=> $a[1] ?: strcmp($a[0], $b[0]));
if ($opts['json']) { echo json_encode($rows, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES), "\n"; exit(0); }
printf("test-map coverage: %d files changed in commits of up to %d files; %d with a test committed beside them, %d without\n", count($touched), $opts['max-commit'], count($edges), count($rows));
foreach ($rows as [$k, $n, $area]) echo "$n\t$k" . ($area ? "\t(area rule: $area)" : '') . "\n";
