<?php
// Short views of the tracker, so a chat reads what it needs and not the whole 1 MB file (the improvement loop chat,
// 2026-10-16; deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md part C). Read only: it changes no record.
//   tools\php\php.exe tools\improvement\records-view.php --owner-todo        the owner's open to-dos, one line each
//   tools\php\php.exe tools\improvement\records-view.php --findings [--all]  each Findings row: its owners, its open items' titles
//   tools\php\php.exe tools\improvement\records-view.php --row=<words>       one row in full, found by words of its title
//   tools\php\php.exe tools\improvement\records-view.php --stale [--days=7] [--count]   the review queue: open findings
//       older than --days whose owner is no one, or only a vague one ("a review night", "a later chat", "the next ...
//       chat", "a Lua chat"), oldest first (the owner's D115: the weekly review chat takes them; the gate shows the count)
//   ... --plan=<file>   another copy of the tracker (a test, or `git show HEAD:deploy/LAUNCH-PLAN.md`); --today=YYYY-MM-DD
// An item is finished when it is struck ("~~(N) **...", "(N) **~~...", "(N) ~~**...", records-check.php's forms) or its
// text starts with "Done", "Fixed" or "Settled"; --all shows finished ones too, marked "done". An item's owner is what the
// row's status cell says for its number, the LAST mention winning (a dated line added later settles it), else the
// "Severity; owner." at the end of its own text; "won't fix", "closed", "fixed" and "the owner" settle it.
declare(strict_types=1);

$root = dirname(__DIR__, 2);
$planFile = "$root/deploy/LAUNCH-PLAN.md";
$mode = null;
$all = false;
$rowQuery = null;
$days = 7;
$countOnly = false;
$today = date('Y-m-d');
$usage = "usage: records-view.php --owner-todo | --findings [--all] | --row=<words> | --stale [--days=N] [--count] [--plan=<file>] [--today=YYYY-MM-DD]\n";
foreach (array_slice($argv, 1) as $a) {
	if ($a === '--owner-todo' || $a === '--findings' || $a === '--stale') $mode = $a;
	elseif ($a === '--all') $all = true;
	elseif ($a === '--count') $countOnly = true;
	elseif (preg_match('/^--days=(\d+)$/', $a, $m)) $days = (int)$m[1];
	elseif (preg_match('/^--today=(\d{4}-\d\d-\d\d)$/', $a, $m)) $today = $m[1];
	elseif (preg_match('/^--row=(.+)$/', $a, $m)) { $mode = '--row'; $rowQuery = $m[1]; }
	elseif (preg_match('/^--plan=(.+)$/', $a, $m)) $planFile = $m[1];
	else { fwrite(STDERR, $usage); exit(2); }
}
if ($mode === null) { fwrite(STDERR, $usage); exit(2); }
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

// the owner a status cell gives each number: in "(1), (5) the Lua fixes chat; (2) engine chat N", a number takes the
// first text after it that is more than a separator ("(3), (4) ..." share one); a later mention of a number wins (a
// dated line added at the end of the cell settles it)
function rvOwners(string $status): array
{
	$own = [];
	foreach (preg_split('/;/', $status) as $seg) {
		if (!preg_match_all('/(~~)?\((\d{1,3})\)(?:\s*-\s*\((\d{1,3})\))?(~~)?/', $seg, $mm, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) continue;
		$pending = [];
		foreach ($mm as $k => $x) {
			$a = (int)$x[2][0];
			$b = isset($x[3]) && $x[3][0] !== '' ? (int)$x[3][0] : $a;
			for ($n = $a; $n <= $b && $n - $a < 50; $n++) $pending[] = $n;
			$from = $x[0][1] + strlen($x[0][0]);
			$to = isset($mm[$k + 1]) ? $mm[$k + 1][0][1] : strlen($seg);
			$text = trim(str_replace(['~~', '*'], '', substr($seg, $from, $to - $from)), " \t,.:|");
			if ($text === '' || preg_match('/^(and|or|to|&|-)$/i', $text)) continue;
			foreach ($pending as $n) $own[$n] = $text;
			$pending = [];
		}
	}
	return $own;
}
// is this owner text a living owner? [settled or named => false, vague or none => true]
function rvVague(string $owner): bool
{
	if (preg_match("/\b(won'?t fix|closed?|fixed|done|settled|the owner|owner's|struck)\b/i", $owner)) return false;
	return $owner === '' || (bool)preg_match("/review night|quality review|\blater\b|\bthe next\b|\ban? [a-z][\w' -]* chat\b|\bfuture\b|\bTBD\b|^todo\b|recorded|a note\b|no owner|its own chat|if wanted|when (we|someone)/i", $owner);
}

if ($mode === '--stale') {
	$cutDay = strtotime("$today -$days days");
	$rows = [];
	$section = '';
	foreach ($plan as $i => $line) {
		if (preg_match('/^## (.+)$/', $line, $m)) { $section = $m[1]; continue; }
		if (!preg_match('/^\| \*{0,2}Findings/', $line)) continue;
		$cells = rvCells($line);
		$title = $cells[0] ?? '';
		$status = $cells[1] ?? '';
		$text = $cells[count($cells) - 1] ?? '';
		if (preg_match('/^\s*(done|finished)\b/i', $status) && !preg_match('/\btodo\b/i', $status)) continue; // (a row the status calls done)
		$date = preg_match('/(\d{4}-\d\d-\d\d)/', $title, $m) ? $m[1] : null;
		$own = rvOwners($status);
		preg_match_all('/(~~)?\((\d{1,3})\) (~~)?\*\*(~~)?(.+?)\*\*/', $text, $mm, PREG_SET_ORDER | PREG_OFFSET_CAPTURE);
		foreach ($mm as $k => $x) {
			$after = substr($text, $x[0][1] + strlen($x[0][0]), 60);
			if ($x[1][0] !== '' || $x[3][0] !== '' || $x[4][0] !== '' || preg_match('/^\W*(Done|Fixed|Settled|Found and fixed)\b/i', $x[5][0] . ' ' . $after)) continue;
			$num = (int)$x[2][0];
			if (isset($own[$num])) {
				$owner = $own[$num];
			} else {
				// the item's own "Severity; owner." (its text up to the next item)
				$end = isset($mm[$k + 1]) ? $mm[$k + 1][0][1] : strlen($text);
				$body = substr($text, $x[0][1], $end - $x[0][1]);
				$owner = preg_match_all('/\b(?:Critical|High|Medium|Low)\b[^;.]{0,40};\s*([^.]{2,120})\./', $body, $om) ? trim(end($om[1])) : '';
			}
			if (!rvVague($owner)) continue;
			$age = $date ? (int)floor(($cutDay - strtotime($date)) / 86400) + $days : null;
			if ($age !== null && $age <= $days) continue; // (younger than --days; an undated row counts as old)
			$rows[] = [$age ?? 999, $date ?? 'no date', rvCut($title, 70), $num, rvCut(str_replace('~~', '', $x[5][0]), 90), $owner === '' ? 'none' : rvCut($owner, 60), $i + 1];
		}
	}
	usort($rows, fn($a, $b) => $b[0] <=> $a[0] ?: $a[6] <=> $b[6]);
	if (!$countOnly) foreach ($rows as [$age, $date, $title, $num, $what, $owner, $line]) printf("%s days  %s (%d) %s  [owner: %s; line %d]\n", $age === 999 ? '?' : $age, $title, $num, $what, $owner, $line);
	printf("review queue: %d open findings older than %d days whose tracker row names no living owner (tools\\php\\php.exe tools\\improvement\\records-view.php --stale)\n", count($rows), $days);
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
