<?php
// memsplit-check.php: the records housekeeping chat's check that splitting a memory file loses nothing (2026-10-16).
//   php memsplit-check.php facts <file>                    the file's facts, one line each: "<line>: <text>"
//   php memsplit-check.php check <old> <new1> [<new2> ...] every fact of <old> is found again, word for word, in one
//                                                          of the new files; every lesson number (L12) and commit or
//                                                          exe hash (8 hex digits) of <old> is named again. Exit 1 if not.
// A fact is a sentence of the body (the frontmatter left out): a paragraph's lines joined, list marks and indents taken
// off, cut after ". ", "! ", "? " (so a sentence split across two files is still found piece by piece). Whitespace is
// compared collapsed (a re-wrapped line is the same text).
declare(strict_types=1);

function body(string $text): string
{
	$text = str_replace("\r\n", "\n", $text);
	if (preg_match('/\A---\n.*?\n---\n/s', $text, $m)) $text = substr($text, strlen($m[0]));
	return $text;
}

function norm(string $s): string
{
	return trim(preg_replace('/\s+/u', ' ', $s));
}

// [[line, text], ...] for every fact
function facts(string $text): array
{
	$lines = explode("\n", body($text));
	$paras = [];
	$cur = '';
	$start = 0;
	foreach ($lines as $i => $line) {
		$isNew = trim($line) === '' || preg_match('/^\s*(-|\d+\.|#+)\s/', $line) || preg_match('/^\[|^Related:/', $line);
		if ($isNew && trim($cur) !== '') { $paras[] = [$start, $cur]; $cur = ''; }
		if (trim($line) === '') continue;
		if ($cur === '') $start = $i + 1;
		$cur .= ' ' . preg_replace('/^\s*(-|\d+\.|#+)\s+/', '', $line);
	}
	if (trim($cur) !== '') $paras[] = [$start, $cur];
	$out = [];
	foreach ($paras as [$ln, $p]) {
		foreach (preg_split('/(?<=[.!?])\s+|(?<=[.!?]\))\s+|(?<=[.!?]\)\*)\s+|(?<=[.!?]\*\*)\s+|(?<=[.!?]\*)\s+/u', norm($p)) as $s) if (trim($s) !== '') $out[] = [$ln, $s];
	}
	return $out;
}

function marks(string $text): array
{
	$text = body($text);
	preg_match_all('/\bL\d{2,3}\b/', $text, $l);
	preg_match_all('/\b[0-9a-fA-F]{8}\b/', $text, $h);
	$hashes = array_filter($h[0], fn($x) => preg_match('/[0-9]/', $x) && preg_match('/[a-fA-F]/', $x));
	return [array_values(array_unique($l[0])), array_values(array_unique($hashes))];
}

$mode = $argv[1] ?? '';
if ($mode === 'selftest') {
	// the check must pass on an unchanged copy and fail on one changed word, one dropped hash, one changed lesson number
	$old = file_get_contents($argv[2]);
	[$ls, $hs] = marks($old);
	$f = facts($old);
	$word = $f[intdiv(count($f), 2)][1];
	$cases = ['same' => [$old, true]];
	$w = explode(' ', $word);
	$w[intdiv(count($w), 2)] .= 'X';
	$cases['one word'] = [str_replace($word, implode(' ', $w), norm(body($old))), false];
	if ($hs) $cases['a hash'] = [str_replace($hs[0], '', $old), false];
	if ($ls) $cases['a lesson'] = [preg_replace('/\b' . $ls[0] . '\b/', 'L0', $old), false];
	$bad = 0;
	foreach ($cases as $name => [$text, $pass]) {
		$t = norm(body($text));
		$lost = 0;
		foreach ($f as [, $s]) if (strpos($t, $s) === false) $lost++;
		foreach (array_merge($ls, $hs) as $m) if (strpos($t, $m) === false) $lost++;
		$ok = ($lost === 0) === $pass;
		if (!$ok) $bad++;
		printf("%s  %-9s %s (%d missing)\n", $ok ? 'PASS' : 'FAIL', $name, $pass ? 'passes' : 'fails', $lost);
	}
	exit($bad ? 1 : 0);
}
if ($mode === 'facts') {
	foreach (facts(file_get_contents($argv[2])) as [$ln, $s]) echo "$ln: $s\n";
	exit(0);
}
if ($mode !== 'check' || count($argv) < 4) { fwrite(STDERR, "usage: memsplit-check.php facts <file> | check <old> <new...>\n"); exit(2); }

$old = file_get_contents($argv[2]);
$newTexts = [];
foreach (array_slice($argv, 3) as $f) $newTexts[basename($f)] = norm(body(file_get_contents($f)));
$all = implode("\n", $newTexts);
$lost = [];
$where = [];
$f = facts($old);
foreach ($f as [$ln, $s]) {
	$hit = [];
	foreach ($newTexts as $name => $t) if (strpos($t, $s) !== false) $hit[] = $name;
	if (!$hit) $lost[] = "$ln: $s";
	else foreach ($hit as $h) $where[$h] = ($where[$h] ?? 0) + 1;
}
[$ls, $hs] = marks($old);
$lostMarks = [];
foreach (array_merge($ls, $hs) as $m) if (strpos($all, $m) === false) $lostMarks[] = $m;
printf("%s: %d facts, %d found again, %d lost; %d lesson numbers and %d hashes, %d not named again\n",
	basename($argv[2]), count($f), count($f) - count($lost), count($lost), count($ls), count($hs), count($lostMarks));
foreach ($where as $n => $c) printf("  %-48s %4d facts\n", $n, $c);
foreach ($lost as $x) echo "  LOST  $x\n";
foreach ($lostMarks as $x) echo "  LOST MARK  $x\n";
exit($lost || $lostMarks ? 1 : 0);
