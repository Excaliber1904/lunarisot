<?php
// The quality gate's helpers (tools/quality-gate/gate.php; scripts/quality-gate.ps1). Pure functions, so the gate's own
// test (deploy/tests/tools_quality_gate.php) can call them on small inputs.

declare(strict_types=1);

// ------------------------------------------------------------------------------------------------ the known failures
// deploy/tests/quality-gate-known.txt: one line per known failure, "<check> <key> | <tracker reference>" (the reference
// after the LAST " | "); "#" lines and blank lines are comments. A key may be listed more than once (identical warning
// lines in one file): each line covers one occurrence.
function qgReadKnown(string $file): array
{
	$known = [];
	if (!is_file($file)) return $known;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $n => $line) {
		$line = rtrim($line, "\r");
		if (trim($line) === '' || $line[0] === '#') continue;
		$p = strrpos($line, ' | ');
		$body = $p === false ? $line : substr($line, 0, $p);
		$ref = $p === false ? '' : trim(substr($line, $p + 3));
		$sp = strpos($body, ' ');
		if ($sp === false) continue;
		$check = substr($body, 0, $sp);
		$key = qgNormKey(substr($body, $sp + 1));
		$known[$check][$key][] = ['ref' => $ref, 'line' => $n + 1];
	}
	return $known;
}

// whitespace runs to one space, trimmed: a key does not change with indentation or tabs
function qgNormKey(string $s): string
{
	return trim(preg_replace('/\s+/', ' ', $s));
}

// splits a check's items into new and known (multiset: a known line covers one occurrence); gone = known lines not seen
function qgSplitKnown(array $items, array $knownForCheck): array
{
	$left = [];
	foreach ($knownForCheck as $key => $lines) $left[$key] = count($lines);
	$new = $known = [];
	foreach ($items as $item) {
		$key = qgNormKey($item);
		if (($left[$key] ?? 0) > 0) {
			$left[$key]--;
			$known[] = $key;
		} else {
			$new[] = $key;
		}
	}
	$gone = [];
	foreach ($left as $key => $n) for ($i = 0; $i < $n; $i++) $gone[] = $key;
	return [$new, $known, $gone];
}

// ------------------------------------------------------------------------------------------------ markdown tables
// The cells of one table row: "|" splits, except an escaped "\|" and a "|" inside a code span (`...`, ``...``). The
// empty piece before the leading "|" and after the trailing one are not cells.
function qgTableCells(string $line): array
{
	$cells = [];
	$cur = '';
	$len = strlen($line);
	for ($i = 0; $i < $len; $i++) {
		$c = $line[$i];
		if ($c === '\\' && $i + 1 < $len && $line[$i + 1] === '|') {
			$cur .= '\\|';
			$i++;
			continue;
		}
		if ($c === '`') {
			$run = strspn($line, '`', $i);
			$close = qgFindBacktickRun($line, $i + $run, $run);
			if ($close !== null) {
				$cur .= substr($line, $i, $close + $run - $i);
				$i = $close + $run - 1;
				continue;
			}
			$cur .= str_repeat('`', $run);
			$i += $run - 1;
			continue;
		}
		if ($c === '|') {
			$cells[] = $cur;
			$cur = '';
			continue;
		}
		$cur .= $c;
	}
	$cells[] = $cur;
	if (count($cells) && trim($cells[0]) === '') array_shift($cells);
	if (count($cells) && trim($cells[count($cells) - 1]) === '') array_pop($cells);
	return $cells;
}

// the position of the next run of exactly $n backticks at or after $from, or null
function qgFindBacktickRun(string $s, int $from, int $n): ?int
{
	$len = strlen($s);
	for ($i = $from; $i < $len; $i++) {
		if ($s[$i] !== '`') continue;
		$run = strspn($s, '`', $i);
		if ($run === $n) return $i;
		$i += $run - 1;
	}
	return null;
}

// Every table of a markdown text: each row must have its header's cell count (lesson L22: a records edit merged two
// rows into one line). Returns problems: [line number, key, message]. A table is a block of lines starting with "|"
// whose second line is the separator row (|---|---|).
function qgTableProblems(string $text, string $label): array
{
	$lines = preg_split('/\r?\n/', $text);
	$problems = [];
	$n = count($lines);
	for ($i = 0; $i < $n; $i++) {
		if (!qgIsRow($lines[$i])) continue;
		$start = $i;
		while ($i + 1 < $n && qgIsRow($lines[$i + 1])) $i++;
		if ($i === $start || !preg_match('/^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$/', $lines[$start + 1])) continue;
		$want = count(qgTableCells($lines[$start]));
		for ($j = $start + 1; $j <= $i; $j++) {
			$have = count(qgTableCells($lines[$j]));
			if ($have === $want) continue;
			$cells = qgTableCells($lines[$j]);
			$first = mb_substr(qgNormKey($cells[0] ?? ''), 0, 60);
			$problems[] = [$j + 1, "$label :: $first :: $have of $want cells",
				"$label:" . ($j + 1) . ": a row with $have cells under a header with $want (\"$first\")"];
		}
	}
	return $problems;
}

function qgIsRow(string $line): bool
{
	return (bool)preg_match('/^\s*\|/', $line);
}

// ------------------------------------------------------------------------------------------------ comments out
// The code of a file without its comments (the orphan scan names a test only where code names it, never a comment).
function qgStripComments(string $text, string $ext): string
{
	switch ($ext) {
		case 'php':
			$out = '';
			foreach (@token_get_all($text) as $t) {
				if (is_array($t)) {
					if ($t[0] === T_COMMENT || $t[0] === T_DOC_COMMENT) {
						$out .= str_repeat("\n", substr_count($t[1], "\n"));
						continue;
					}
					$out .= $t[1];
				} else {
					$out .= $t;
				}
			}
			return $out;
		case 'lua':
			return qgStripLua($text);
		case 'ps1':
			return qgStripHash($text, true);
		default:
			return qgStripHash($text, false);
	}
}

// Lua: "--" to the line's end and "--[[ ]]" / "--[==[ ]==]" blocks, outside strings ('...', "...", [[...]])
function qgStripLua(string $s): string
{
	$out = '';
	$len = strlen($s);
	for ($i = 0; $i < $len; $i++) {
		$c = $s[$i];
		if ($c === '-' && $i + 1 < $len && $s[$i + 1] === '-') {
			if (preg_match('/\G--\[(=*)\[/', $s, $m, 0, $i)) {
				$end = strpos($s, ']' . $m[1] . ']', $i + strlen($m[0]));
				$skip = $end === false ? substr($s, $i) : substr($s, $i, $end + strlen($m[1]) + 2 - $i);
				$out .= str_repeat("\n", substr_count($skip, "\n"));
				$i += strlen($skip) - 1;
				continue;
			}
			$nl = strpos($s, "\n", $i);
			if ($nl === false) break;
			$i = $nl - 1;
			continue;
		}
		if ($c === '"' || $c === "'") {
			$j = $i + 1;
			while ($j < $len && $s[$j] !== $c && $s[$j] !== "\n") {
				if ($s[$j] === '\\') $j++;
				$j++;
			}
			$out .= substr($s, $i, $j - $i + 1);
			$i = $j;
			continue;
		}
		if ($c === '[' && preg_match('/\G\[(=*)\[/', $s, $m, 0, $i)) {
			$end = strpos($s, ']' . $m[1] . ']', $i + strlen($m[0]));
			$str = $end === false ? substr($s, $i) : substr($s, $i, $end + strlen($m[1]) + 2 - $i);
			$out .= $str;
			$i += strlen($str) - 1;
			continue;
		}
		$out .= $c;
	}
	return $out;
}

// PowerShell and shell: "#" to the line's end when it starts a word, outside quotes; PowerShell's <# #> blocks too
function qgStripHash(string $s, bool $ps): string
{
	$out = '';
	$len = strlen($s);
	$q = null;
	for ($i = 0; $i < $len; $i++) {
		$c = $s[$i];
		if ($q !== null) {
			$out .= $c;
			if ($q === '"' && ($c === ($ps ? '`' : '\\')) && $i + 1 < $len) {
				$out .= $s[++$i];
				continue;
			}
			if ($c === $q) $q = null;
			continue;
		}
		if ($c === "'" || $c === '"') {
			$q = $c;
			$out .= $c;
			continue;
		}
		if ($ps && $c === '<' && $i + 1 < $len && $s[$i + 1] === '#') {
			$end = strpos($s, '#>', $i + 2);
			$skip = $end === false ? substr($s, $i) : substr($s, $i, $end + 2 - $i);
			$out .= str_repeat("\n", substr_count($skip, "\n"));
			$i += strlen($skip) - 1;
			continue;
		}
		if ($c === '#' && ($i === 0 || ctype_space($s[$i - 1]))) {
			$nl = strpos($s, "\n", $i);
			if ($nl === false) break;
			$i = $nl - 1;
			continue;
		}
		$out .= $c;
	}
	return $out;
}

// ------------------------------------------------------------------------------------------------ the lessons' Lua rules
// Three rules luacheck has no warning for, each from a lesson; returns [line, code, the line's text]:
//   L16    "x and false or y" / "x and nil or y": always y (lesson L16);
//   L41    an NPC keyword (addKeyword({ ... }) in a file under npc/) whose first table has no "callback =": a plain
//          keyword matches inside other words ("rat" in "rata'mari", lesson L41); the gate asks it of ADDED lines only;
//   F141   a field of a file-level table assigned twice at the file's top level: the second wins (finding (141) of
//          P0-F: O.ENUSAT; luacheck's W314 covers a key twice inside one table constructor).
function qgLuaRules(string $text, string $rel): array
{
	$out = [];
	$code = qgStripLua($text);
	$lines = preg_split('/\r?\n/', $text);
	$codeLines = preg_split('/\r?\n/', $code);
	foreach ($codeLines as $i => $l) {
		if (preg_match('/\band\s+(false|nil)\s+or\b/', $l)) $out[] = [$i + 1, 'L16', $lines[$i] ?? ''];
	}
	if (preg_match('#(^|/)npc/#i', str_replace('\\', '/', $rel))) {
		$off = 0;
		while (preg_match('/addKeyword\(\s*\{/', $code, $m, PREG_OFFSET_CAPTURE, $off)) {
			$start = $m[0][1] + strlen($m[0][0]) - 1;
			$depth = 0;
			$end = strlen($code) - 1;
			for ($j = $start, $n = strlen($code); $j < $n; $j++) {
				if ($code[$j] === '{') $depth++;
				elseif ($code[$j] === '}' && --$depth === 0) { $end = $j; break; }
			}
			if (!preg_match('/\bcallback\s*=/', substr($code, $start, $end - $start + 1))) {
				$ln = substr_count($code, "\n", 0, $m[0][1]);
				$out[] = [$ln + 1, 'L41', $lines[$ln] ?? ''];
			}
			$off = $end + 1;
		}
	}
	$seen = [];
	foreach ($codeLines as $i => $l) {
		if (!preg_match('/^([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)+)\s*=[^=]/', $l, $m)) continue;
		if (isset($seen[$m[1]])) $out[] = [$i + 1, 'F141', $lines[$i] ?? ''];
		$seen[$m[1]] = true;
	}
	return $out;
}

// the line numbers a unified diff (-U0) adds to its file
function qgAddedLines(string $diff): array
{
	$added = [];
	foreach (preg_split('/\r?\n/', $diff) as $l) {
		if (!preg_match('/^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/', $l, $m)) continue;
		$n = isset($m[2]) && $m[2] !== '' ? (int)$m[2] : 1;
		for ($i = 0; $i < $n; $i++) $added[(int)$m[1] + $i] = true;
	}
	return $added;
}

// a baseline file: one key a line, "#" lines and blank lines skipped (each line covers one occurrence)
function qgReadBaseline(string $file): array
{
	$out = [];
	if (!is_file($file)) return $out;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $l) {
		$l = rtrim($l, "\r");
		if (trim($l) === '' || $l[0] === '#') continue;
		$out[qgNormKey($l)][] = ['ref' => 'baseline', 'line' => 0];
	}
	return $out;
}

// ------------------------------------------------------------------------------------------------ the orphan scan
// Which files in the tests folder (its top level: .lua, .ps1, .php, .sh) the runners reach (lesson L06, CLAUDE.md
// section 4: a test no runner calls stops protecting us). A runner reaches a file its code names (the name, with or
// without its extension; comments do not count) or a Get-ChildItem "$PSScriptRoot\<glob>" matches; a file it reaches
// reaches what its own code names, and so on. Returns [name => ['file' => basename, 'kind' => test|helper|tool, 'reached' =>
// bool]] for every file but the runners themselves.
function qgOrphanScan(string $testsDir, array $runnerFiles): array
{
	$byName = [];
	$files = [];
	foreach (scandir($testsDir) as $f) {
		if (!is_file("$testsDir/$f") || !preg_match('/^(.+)\.(lua|ps1|php|sh)$/', $f, $m)) continue;
		$files[$f] = $m[1];
		$byName[strtolower($m[1])][] = $f;
	}
	$runnerBase = [];
	foreach ($runnerFiles as $r) $runnerBase[strtolower(basename($r))] = true;
	$reached = [];
	$queue = $runnerFiles;
	$seen = [];
	while ($queue) {
		$path = array_shift($queue);
		$key = strtolower(str_replace('\\', '/', $path));
		if (isset($seen[$key]) || !is_file($path)) continue;
		$seen[$key] = true;
		$ext = strtolower(pathinfo($path, PATHINFO_EXTENSION));
		$raw = (string)file_get_contents($path);
		$code = qgStripComments($raw, $ext);
		// a test's header line "run.ps1 ... setup "@say ..." check" is read by quest-regression.ps1 (its first 25 lines):
		// the tests it names there run too, though the line is a comment
		if ($ext === 'lua') {
			foreach (array_slice(preg_split('/\r?\n/', $raw), 0, 25) as $line) {
				if (strpos($line, 'run.ps1') !== false) $code .= "\n" . $line;
			}
		}
		// a script elsewhere in the repository that the code names by its path (engine-suite's Path entries) is followed
		if (preg_match_all('#(?<![A-Za-z0-9_])((?:deploy|tools|scripts)[\\\\/][A-Za-z0-9_\\\\/.\-]+\.(?:ps1|php|lua|sh))#i', $code, $pm)) {
			$root = dirname($testsDir, 2);
			foreach ($pm[1] as $rel) {
				$abs = $root . '/' . str_replace('\\', '/', $rel);
				if (is_file($abs) && strpos(str_replace('\\', '/', $abs), '/deploy/out/') === false) $queue[] = $abs;
			}
		}
		$hits = [];
		if (preg_match_all('/[A-Za-z0-9_][A-Za-z0-9_.\-]*/', $code, $m)) {
			foreach (array_unique($m[0]) as $tok) {
				$t = strtolower($tok);
				$cands = [$t, preg_replace('/\.(lua|ps1|php|sh)$/', '', $t)];
				foreach (array_unique($cands) as $c) foreach ($byName[$c] ?? [] as $f) $hits[$f] = true;
			}
		}
		if ($ext === 'ps1' && preg_match_all('/Get-ChildItem\s+"\$PSScriptRoot\\\\([A-Za-z0-9_*.\-]+)"/i', $code, $g)) {
			foreach ($g[1] as $glob) {
				$re = '/^' . str_replace('\*', '.*', preg_quote($glob, '/')) . '$/i';
				foreach (array_keys($files) as $f) if (preg_match($re, $f)) $hits[$f] = true;
			}
		}
		foreach (array_keys($hits) as $f) {
			if (isset($reached[$f])) continue;
			$reached[$f] = true;
			$queue[] = "$testsDir/$f";
		}
	}
	$out = [];
	foreach ($files as $f => $name) {
		if (isset($runnerBase[strtolower($f)])) continue;
		$kind = preg_match('/(^|_)lib(_|$)|_data(_write)?$/i', $name) ? 'helper' : 'test';
		// a tool (a rescue script, a generator, the data it generates: R1, 2026-10-16) says so in a comment among its first six
		// lines ("-- Tool: ...", "// Tool: ...", "# Tool: ..."): no runner calls it, and the scan does not list it
		if (preg_match('/^\s*(--|\/\/|#)\s*Tool:/m', implode("\n", array_slice(file("$testsDir/$f", FILE_IGNORE_NEW_LINES) ?: [], 0, 6)))) $kind = 'tool';
		$out[$f] = ['file' => $f, 'kind' => $kind, 'reached' => isset($reached[$f])];
	}
	ksort($out);
	return $out;
}
