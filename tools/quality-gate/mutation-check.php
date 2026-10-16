<?php
// The quality gate's mutation check (lesson L31: break each check on purpose and see its test fail). It copies
// tools/quality-gate/gate.php and lib.php into a temporary folder of its own, changes one line of the COPY per mutation
// below and runs deploy/tests/tools_quality_gate.php against the copy (QUALITY_GATE_DIR, QUALITY_GATE_ROOT). Every
// mutation must make the test fail. The repository's own files are never written: other chats run the gate from them
// (2026-10-15: a first version broke the shared files in place, and a gate run of another chat read a broken gate).
//   tools\php\php.exe tools\quality-gate\mutation-check.php [--only=3,12]   (about 30 s a mutation; after changing a check)
// Exit 1 when a mutation survives (the test did not see the broken check) or a mutation no longer applies.

declare(strict_types=1);
$ROOT = str_replace('\\', '/', getenv('QUALITY_GATE_ROOT') ?: dirname(__DIR__, 2)); // (the repository, for a copy run from elsewhere)
// (QG_MUTATION_SOURCE, QG_MUTATION_TEST: a copy of the gate and of its test to check before their commit; the
// improvement loop chat, 2026-10-16: lesson L83, a shared tool is changed in a scratch copy first)
$src = str_replace('\\', '/', getenv('QG_MUTATION_SOURCE') ?: "$ROOT/tools/quality-gate");
$test = getenv('QG_MUTATION_TEST') ?: "$ROOT/deploy/tests/tools_quality_gate.php";
$copy = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/qg-mutation-' . getmypid();
@mkdir($copy, 0777, true);
$gate = "$copy/gate.php";
$lib = "$copy/lib.php";
copy("$src/gate.php", $gate);
copy("$src/lib.php", $lib);
register_shutdown_function(function () use ($copy) { @unlink("$copy/gate.php"); @unlink("$copy/lib.php"); @rmdir($copy); });

// [file, the text, its broken form, what breaks]
$mutations = [
	[$gate, "if (\$rc === 1 && !\$items) \$items = ['records-check failed without a listed problem'];\n\treturn ['items' => \$items,", "return ['items' => [],", 'records: its problems dropped'],
	[$gate, "\$items[] = preg_replace('/^([^:]+):\\d+/', '\$1', \$l);", '', 'storage: the missing references dropped'],
	[$gate, "if (preg_match('/^  (\\[[^\\]]+\\] .+?): /', \$l, \$m)) \$items[] = \$m[1];", '', "quest-audit: the new problems dropped"],
	[$gate, "if (!is_file(\"\$ma/mapaudit.exe\") || filemtime(\"\$ma/main.go\") > filemtime(\"\$ma/mapaudit.exe\")) {", 'if (false) {', 'quest-audit: the mapaudit rebuild guard off'],
	[$gate, "if (preg_match('/^FAIL (.+?)\\t/', \$l, \$m)) \$items[] = qgRel(\$m[1]);", '', 'lua-syntax: its failures dropped'],
	[$gate, "if (preg_match('/(?:Parse|Fatal) error: .* in (.+?) on line \\d+/', \$l, \$m)) \$items[] = qgRel(\$m[1]);", '', 'php-syntax: its errors dropped'],
	[$gate, "\$items[] = \"\$file :: {\$m[3]} :: \$text\";", "\$items[] = \"\$file :: {\$m[3]} :: {\$m[2]}\";", 'luacheck: the key by line number, not the line\'s text'],
	[$gate, "\$src = @file(qgAbs(\$file), FILE_IGNORE_NEW_LINES);\n\t\t\$items[] = \"\$file :: {\$m[3]} :: \" . (\$src ? qgNormKey(\$src[(int)\$m[2] - 1] ?? '') : '');", '', 'shellcheck: its warnings dropped'],
	[$gate, "if (\$srv[\$rel] !== \$m[1]) \$items[] = ", 'if (false) $items[] = ', "overrides: git's index not compared (L12's case)"],
	[$gate, "elseif (filesize(\$s) !== \$f->getSize() || md5_file(\$s) !== md5_file(\$f->getPathname())) \$problem = ", 'elseif (false) $problem = ', 'overrides: the disk not compared'],
	[$gate, "if (\$scoped) \$items[] = \$problem; else \$outside[] = \$problem;", '$items[] = $problem;', "overrides: a pair outside the file scope fails (another chat's edit in progress)"],
	[$gate, "if (\$scoped) \$items[] = \$problem; else \$outside[] = \$problem;", '$outside[] = $problem;', 'overrides: a pair in the file scope only noted'],
	[$lib, "if (strpos(\$line, 'run.ps1') !== false) \$code .= ", 'if (false) $code .= ', "orphans: a run line's second test not followed"],
	[$lib, "if (\$t[0] === T_COMMENT || \$t[0] === T_DOC_COMMENT) {", 'if (false) {', 'orphans: PHP comments counted as code'],
	[$lib, "if (\$ps && \$c === '<' && \$i + 1 < \$len && \$s[\$i + 1] === '#') {", 'if (false) {', 'orphans: PowerShell block comments counted'],
	[$lib, "if (\$c === '#' && (\$i === 0 || ctype_space(\$s[\$i - 1]))) {", 'if (false) {', 'orphans: PowerShell comments counted as code'],
	[$lib, "if (\$c === '`') {", 'if (false) {', 'tables: a pipe in a code span splits'],
	[$lib, "if (\$have === \$want) continue;", 'continue;', 'tables: no row checked'],
	[$gate, "foreach (qgLines(\$text) as \$l) if (preg_match('/^FAIL (deploy\\\\\\\\tests\\\\\\\\\\S+)\$/', trim(\$l), \$m)) \$items[] = str_replace('\\\\', '/', \$m[1]);", '', 'tools-suite: its failing tests not named'],
	[$gate, "if (\$rc !== 0) \$items[] = \$t;", '', 'offline-tests: a failing test not counted'],
	[$gate, "if (\$rc !== 0) \$items[] = \$name;", '', 'client: a failing check not counted'],
	[$gate, "foreach (qgLines(\$text) as \$l) if (preg_match('/^\\s*FAIL\\s+(.+)\$/', \$l, \$m)) \$items[] = \$m[1];", '', 'facts: its failures not named'],
	[$gate, "return ['items' => \$rc !== 0 ? ['module'] : [],", "return ['items' => [],", 'go: a failing module not counted'],
	[$lib, "if (preg_match('/\\band\\s+(false|nil)\\s+or\\b/', \$l)) \$out[] = [\$i + 1, 'L16', \$lines[\$i] ?? ''];", '', 'lua rules: L16 off'],
	[$lib, "if (!preg_match('/\\bcallback\\s*=/', substr(\$code, \$start, \$end - \$start + 1))) {", 'if (false) {', 'lua rules: L41 off'],
	[$lib, "if (isset(\$seen[\$m[1]])) \$out[] = [\$i + 1, 'F141', \$lines[\$i] ?? ''];", '', 'lua rules: F141 off'],
	[$lib, "for (\$i = 0; \$i < \$n; \$i++) \$added[(int)\$m[1] + \$i] = true;", '', 'qgAddedLines: adds nothing'],
	[$gate, "\$flags = ['--config', \$config, '--formatter=plain', '--codes', '--no-color', '--no-cache'];", "\$flags = ['--no-config', '--formatter=plain', '--codes', '--no-color', '--no-cache'];", "luacheck: our config not passed (Canary's globals unknown)"],
	[$gate, "foreach (qgReadBaseline(\$r['baseline']) as \$k => \$ls) foreach (\$ls as \$x) \$knownFor[\$k][] = \$x;", '', 'luacheck: the baseline not read'],
	[$gate, "if (\$added !== true && !isset(\$added[\$ln])) continue;", 'continue;', 'luacheck: L41 never reported'],
	[$lib, "if ((\$left[\$key] ?? 0) > 0) {", 'if (false) {', 'known list: ignored'],
	[$lib, "foreach (\$left as \$key => \$n) for (\$i = 0; \$i < \$n; \$i++) \$gone[] = \$key;", '', 'known list: "gone" never reported'],
	[$lib, "if (preg_match('/^\\s*(--|\\/\\/|#)\\s*Tool:/m', ", "if (false && preg_match('/x/', ", 'orphans: a file marked Tool: listed as an orphan'],
	[$gate, "if (\$x['reached'] || \$x['kind'] === 'tool') continue;", "if (\$x['reached']) continue;", 'orphans: the gate lists a tool'],
	[$gate, "foreach (\$extra as \$pattern) foreach (glob(qgAbs(\$pattern)) ?: [] as \$f) \$runners[] = str_replace('\\\\', '/', \$f);", '', 'orphans: the runners outside the tests folder not read'],
	// the improvement loop chat's checks (2026-10-16)
	[$gate, "foreach (qgLines(\$text) as \$l) if (preg_match('/^KEY (.+)\$/', \$l, \$m)) \$items[] = \$m[1];", '', 'prompts: its misses dropped'],
	[$gate, "\$items, 'summary' => \$sum, 'error' => null, 'full' => \$FILES === null,\n\t\t'baseline' => qgAbs(\$opts['prompt-baseline'] ?? 'tools/improvement/prompt-check-baseline.txt')];", "\$items, 'summary' => \$sum, 'error' => null, 'full' => \$FILES === null];", 'prompts: its baseline not read'],
	[$gate, "if (\$rc !== 0) return ['items' => [], 'summary' => '', 'error' => \"records-view exit", "if (false) return ['items' => [], 'summary' => '', 'error' => \"records-view exit", 'review-queue: a broken view passes'],
	[$gate, "if (\$FILES === null) { fwrite(STDERR, \"gate.php: -Suggest takes", "if (false) { fwrite(STDERR, \"gate.php: -Suggest takes", '-Suggest: -All not refused'],	[$gate, "\$CHECKS['orphans'] = ['quick' => true, 'title' =>", "\$CHECKS['orphans'] = ['quick' => true, 'level' => 'warn', 'title' =>", 'orphans: a new test only warns again'],
	[$gate, "if (\$known !== null && !isset(\$known[strtolower(\$f)])) {", 'if (false) {', 'orphans: a test git does not know counted (blocks other chats)'],
	[$gate, "foreach (\$mm[1] as \$n) if (!in_array(\$n, \$tests, true)) \$tests[] = \$n;", '', "offline-tests: systems-suite's stand-alone tests not run"],
];

$saved = [$gate => file_get_contents($gate), $lib => file_get_contents($lib)];

// --only=3,12: just those mutations (by their number)
$only = [];
foreach ($argv as $a) if (preg_match('/^--only=([\d,]+)$/', $a, $m)) $only = array_map('intval', explode(',', $m[1]));
$survived = 0;
foreach ($mutations as $i => [$file, $from, $to, $what]) {
	if ($only && !in_array($i + 1, $only, true)) continue;
	$orig = $saved[$file];
	if (substr_count($orig, $from) !== 1) {
		echo "FAIL mutation " . ($i + 1) . " ($what): its text is not in " . basename($file) . " exactly once (update the list)\n";
		$survived++;
		continue;
	}
	file_put_contents($file, str_replace($from, $to, $orig));
	$env = getenv();
	$env['QUALITY_GATE_DIR'] = $copy;
	$env['QUALITY_GATE_ROOT'] = $ROOT;
	$p = proc_open([PHP_BINARY, $test], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['redirect', 1]], $pipes, null, $env);
	fclose($pipes[0]);
	$out = stream_get_contents($pipes[1]);
	fclose($pipes[1]);
	$rc = proc_close($p);
	file_put_contents($file, $orig);
	$failLines = preg_match_all('/^FAIL /m', $out);
	if ($rc !== 0 && $failLines > 0) {
		echo "PASS mutation " . ($i + 1) . " ($what): the test fails ($failLines check(s))\n";
	} else {
		echo "FAIL mutation " . ($i + 1) . " ($what): the test still passes\n";
		$survived++;
	}
}
foreach (['gate.php', 'lib.php'] as $f) if (file_get_contents("$src/$f") !== $saved["$copy/$f"]) { echo "FAIL tools/quality-gate/$f changed during the run\n"; $survived++; }
$ran = $only ? count(array_intersect(range(1, count($mutations)), $only)) : count($mutations);
echo 'mutation-check: ' . ($ran - $survived) . ' of ' . $ran . " caught\n";
exit($survived ? 1 : 0);
