<?php
// Short views of the tracker, so a chat reads what it needs and not the whole 1 MB file (the improvement loop chat,
// 2026-10-16; deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md part C). Read only: it changes no record.
//   tools\php\php.exe tools\improvement\records-view.php --owner-todo        the owner's open to-dos, one line each
//   tools\php\php.exe tools\improvement\records-view.php --findings [--all]  each Findings row: its owners, its open items' titles
//   tools\php\php.exe tools\improvement\records-view.php --row=<words>       one row in full, found by words of its title
//   ... --plan=<file>   another copy of the tracker (a test, or `git show HEAD:deploy/LAUNCH-PLAN.md`)
// An item is finished when it is struck ("~~(N) **...", "(N) **~~...", "(N) ~~**...", records-check.php's forms) or its
// text starts with "Done", "Fixed" or "Settled"; --all shows finished ones too, marked "done".
declare(strict_types=1);

$root = dirname(__DIR__, 2);
$planFile = "$root/deploy/LAUNCH-PLAN.md";
$mode = null;
$all = false;
$rowQuery = null;
foreach (array_slice($argv, 1) as $a) {
	if ($a === '--owner-todo' || $a === '--findings') $mode = $a;
	elseif ($a === '--all') $all = true;
	elseif (preg_match('/^--row=(.+)$/', $a, $m)) { $mode = '--row'; $rowQuery = $m[1]; }
	elseif (preg_match('/^--plan=(.+)$/', $a, $m)) $planFile = $m[1];
	else { fwrite(STDERR, "usage: records-view.php --owner-todo | --findings [--all] | --row=<words> [--plan=<file>]\n"); exit(2); }
}
if ($mode === null) { fwrite(STDERR, "usage: records-view.php --owner-todo | --findings [--all] | --row=<words> [--plan=<file>]\n"); exit(2); }
$plan = @file($planFile, FILE_IGNORE_NEW_LINES);
if ($plan === false) { fwrite(STDERR, "cannot read $planFile\n"); exit(2); }

function rvCut(string $s, int $n): string
{
	$s = trim(preg_replace('/\s+/', ' ', $s));
	return mb_strlen($s) > $n ? rtrim(mb_substr($s, 0, $n - 1)) . '…' : $s;
}
// a table row's cells (a "|" inside backticks is text, as in tools/quality-gate/lib.php qgTableCells)
function rvCells(string $line): array
{
	$cells = [];
	$cur = '';
	$tick = false;
	$n = strlen($line);
	for ($i = 1; $i < $n; $i++) {
		$c = $line[$i];
		if ($c === '`') $tick = !$tick;
		if ($c === '|' && !$tick) { $cells[] = trim($cur); $cur = ''; continue; }
		$cur .= $c;
	}
	if (trim($cur) !== '') $cells[] = trim($cur);
	return $cells;
}

if ($mode === '--owner-todo') {
	$in = false;
	$n = 0;
	foreach ($plan as $i => $line) {
		if (preg_match('/^## /', $line)) { $in = strpos($line, '## Owner to-do') === 0; continue; }
		if (!$in || !preg_match('/^\| /', $line) || preg_match('/^\|(---|\s*What\s*\|)/', $line)) continue;
		$cells = rvCells($line);
		$what = $cells[0] ?? '';
		$done = (bool)preg_match('/^~~/', $what);
		if ($done && !$all) continue;
		$title = preg_match('/^~*\*\*(.+?)\*\*/', $what, $m) ? $m[1] : $what;
		$n++;
		printf("%s%d. %s  [from: %s; line %d]\n", $done ? 'done ' : '', $n, rvCut(strip_tags(str_replace('~~', '', $title)), 170), rvCut($cells[count($cells) - 1] ?? '', 70), $i + 1);
	}
	exit(0);
}

if ($mode === '--row') {
	// the words as a phrase first (punctuation ignored), then every word anywhere in the title
	$norm = fn(string $s) => trim(preg_replace('/[^a-z0-9]+/', ' ', mb_strtolower($s)));
	$q = $norm($rowQuery);
	$words = array_filter(explode(' ', $q));
	$phrase = [];
	$hits = [];
	foreach ($plan as $i => $line) {
		if (!preg_match('/^\| /', $line)) continue;
		$title = $norm(rvCells($line)[0] ?? '');
		if (strpos(" $title ", " $q ") !== false) $phrase[] = $i;
		foreach ($words as $w) if (strpos(" $title ", " $w ") === false) continue 2;
		$hits[] = $i;
	}
	if (count($phrase) === 1) $hits = $phrase;
	if (count($hits) !== 1) {
		echo count($hits) . " rows match; their titles:\n";
		foreach (array_slice($hits, 0, 30) as $i) echo '  line ' . ($i + 1) . ': ' . rvCut(rvCells($plan[$i])[0] ?? '', 150) . "\n";
		exit(count($hits) ? 1 : 2);
	}
	echo 'line ' . ($hits[0] + 1) . ":\n" . $plan[$hits[0]] . "\n";
	exit(0);
}

// --findings
$section = '';
$items = 0;
$open = 0;
foreach ($plan as $i => $line) {
	if (preg_match('/^## (.+)$/', $line, $m)) { $section = $m[1]; continue; }
	if (!preg_match('/^\| \*{0,2}Findings/', $line)) continue;
	$cells = rvCells($line);
	$title = $cells[0] ?? '';
	$status = $cells[1] ?? '';
	$text = $cells[count($cells) - 1] ?? '';
	// the items: "(N) **title**", struck in records-check.php's forms
	preg_match_all('/(~~)?\((\d{1,3})\) (~~)?\*\*(~~)?(.+?)\*\*/', $text, $mm, PREG_SET_ORDER | PREG_OFFSET_CAPTURE);
	$out = [];
	foreach ($mm as $k => $x) {
		$items++;
		$num = $x[2][0];
		$after = substr($text, $x[0][1] + strlen($x[0][0]), 60);
		$done = $x[1][0] !== '' || $x[3][0] !== '' || $x[4][0] !== '' || preg_match('/^\W*(Done|Fixed|Settled)\b/i', $x[5][0] . ' ' . $after);
		if (!$done) $open++;
		if ($done && !$all) continue;
		$out[] = sprintf('  %s(%s) %s', $done ? 'done ' : '', $num, rvCut(str_replace('~~', '', $x[5][0]), 120));
	}
	if (!$out && !$all) continue;
	printf("%s  [line %d, %s]\n  owners: %s\n%s\n", rvCut($title, 110), $i + 1, rvCut($section, 30), rvCut($status, 400), implode("\n", $out));
}
printf("findings: %d items, %d open\n", $items, $open);
