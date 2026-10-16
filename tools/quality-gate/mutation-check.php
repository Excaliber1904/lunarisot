<?php
// The quality gate's mutation check (lesson L31: break each check on purpose and see its test fail). Each mutation
// below changes one line of tools/quality-gate/gate.php or lib.php, runs deploy/tests/tools_quality_gate.php, and puts
// the file back (also when the run is stopped: a shutdown function). Every mutation must make the test fail.
//   tools\php\php.exe tools\quality-gate\mutation-check.php      (about 25 s a mutation; run it after changing a check)
// Exit 1 when a mutation survives (the test did not see the broken check) or a mutation no longer applies.

declare(strict_types=1);
$ROOT = str_replace('\\', '/', dirname(__DIR__, 2));
$gate = "$ROOT/tools/quality-gate/gate.php";
$lib = "$ROOT/tools/quality-gate/lib.php";
$test = "$ROOT/deploy/tests/tools_quality_gate.php";

// [file, the text, its broken form, what breaks]
$mutations = [
	[$gate, "if (\$rc === 1 && !\$items) \$items = ['records-check failed without a listed problem'];\n\treturn ['items' => \$items,", "return ['items' => [],", 'records: its problems dropped'],
	[$gate, "\$items[] = preg_replace('/^([^:]+):\\d+/', '\$1', \$l);", '', 'storage: the missing references dropped'],
	[$gate, "if (preg_match('/^  (\\[[^\\]]+\\] .+?): /', \$l, \$m)) \$items[] = \$m[1];", '', "quest-audit: the new problems dropped"],
	[$gate, "if (!is_file(\"\$ma/mapaudit.exe\") || filemtime(\"\$ma/main.go\") > filemtime(\"\$ma/mapaudit.exe\")) {", 'if (false) {', 'quest-audit: the mapaudit rebuild guard off'],
	[$gate, "if (preg_match('/^FAIL (.+?)\\t/', \$l, \$m)) \$items[] = qgRel(\$m[1]);", '', 'lua-syntax: its failures dropped'],
	[$gate, "if (preg_match('/(?:Parse|Fatal) error: .* in (.+?) on line \\d+/', \$l, \$m)) \$items[] = qgRel(\$m[1]);", '', 'php-syntax: its errors dropped'],
	[$gate, "\$items[] = \"\$file :: {\$m[3]} :: \$text\";", "\$items[] = \"\$file :: {\$m[3]} :: {\$m[2]}\";", 'luacheck: the key by line number, not the line\'s text'],
	[$gate, "\$items[] = \"\$file :: {\$m[3]} :: \" . (\$src ? qgNormKey(\$src[(int)\$m[2] - 1] ?? '') : '');", '', 'shellcheck: its warnings dropped'],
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
	[$lib, "if ((\$left[\$key] ?? 0) > 0) {", 'if (false) {', 'known list: ignored'],
	[$lib, "foreach (\$left as \$key => \$n) for (\$i = 0; \$i < \$n; \$i++) \$gone[] = \$key;", '', 'known list: "gone" never reported'],
];

$saved = [$gate => file_get_contents($gate), $lib => file_get_contents($lib)];
register_shutdown_function(function () use ($saved) { foreach ($saved as $f => $t) file_put_contents($f, $t); });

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
	$p = proc_open([PHP_BINARY, $test], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['redirect', 1]], $pipes);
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
foreach ($saved as $f => $t) if (file_get_contents($f) !== $t) { echo "FAIL " . basename($f) . " was not put back\n"; $survived++; }
$ran = $only ? count(array_intersect(range(1, count($mutations)), $only)) : count($mutations);
echo 'mutation-check: ' . ($ran - $survived) . ' of ' . $ran . " caught\n";
exit($survived ? 1 : 0);
