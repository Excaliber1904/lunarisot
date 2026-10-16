<?php
// The records' new structure, as a DRY RUN (the improvement loop chat, 2026-10-16; deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md
// part C.3). It reads the records and writes the structure it proposes into a folder of its own; it never writes into
// the records it reads (it refuses an --out among them, and inside the repository anywhere but logs\), stages nothing,
// and changes no record.
//   tools\php\php.exe tools\improvement\records-split.php --out=<scratch folder> [--today=YYYY-MM-DD] [--keep-days=7]
//   ... --root=<folder>   read the records from another copy (a test)
// What it moves (each move leaves a stub line where the rows were, naming the file they went to):
//   1. the tracker's session-log rows older than --keep-days -> deploy/records/SESSION-LOG-<YYYY-MM>.md, newest first;
//   2. the team board's "Finished" rows older than --keep-days -> deploy/records/BOARD-FINISHED-<YYYY-MM>.md (the
//      board's own rule: Finished rows older than 7 days leave the board; the session log keeps the history).
// The check that nothing is lost (exit 1 if one fails):
//   - every table row of the inputs is found as many times as the inputs hold it, byte for byte, across the outputs;
//   - every other line of the inputs is still in its file, in order;
//   - the D, lesson and finding numbers: tools/records-check.php passes on the new tracker (--plan=), and its counts
//     equal the old tracker's;
//   - the gate's table check (tools/quality-gate/lib.php qgTableProblems) finds no new problem in any output; a known one\n//     that moves to another file is named, for the gate's known list.
declare(strict_types=1);

$root = dirname(__DIR__, 2);
$out = null;
$today = date('Y-m-d');
$keep = 7;
foreach (array_slice($argv, 1) as $a) {
	if (preg_match('/^--out=(.+)$/', $a, $m)) $out = rtrim(str_replace('\\', '/', $m[1]), '/');
	elseif (preg_match('/^--today=(\d{4}-\d\d-\d\d)$/', $a, $m)) $today = $m[1];
	elseif (preg_match('/^--keep-days=(\d+)$/', $a, $m)) $keep = (int)$m[1];
	elseif (preg_match('/^--root=(.+)$/', $a, $m)) $root = rtrim(str_replace('\\', '/', $m[1]), '/');
	else { fwrite(STDERR, "usage: records-split.php --out=<folder> [--today=YYYY-MM-DD] [--keep-days=N] [--root=<folder>]\n"); exit(2); }
}
// (RECORDS_SPLIT_REPO: the repository whose tools it uses, for a copy of this file run from elsewhere)
$repo = str_replace('\\', '/', (string)realpath(getenv('RECORDS_SPLIT_REPO') ?: dirname(__DIR__, 2)));
if ($out === null) { fwrite(STDERR, "--out=<folder> is required (a dry run writes only there)\n"); exit(2); }
@mkdir($out, 0777, true);
$outReal = str_replace('\\', '/', (string)realpath($out));
// never into the records it reads; inside the repository only under logs\ (the gate's own temporary folder is there)
$under = fn(string $a, string $b) => $b !== '' && stripos($a . '/', $b . '/') === 0;
$rootReal = str_replace('\\', '/', (string)realpath($root));
if ($outReal === '' || $under($outReal, $rootReal) || ($under($outReal, $repo) && !$under($outReal, "$repo/logs"))) {
	fwrite(STDERR, "refused: --out must be outside the records it reads ($rootReal) and, inside the repository, under logs\\\n");
	exit(2);
}
$cut = date('Y-m-d', strtotime("$today -$keep days"));
require_once "$repo/tools/quality-gate/lib.php";

function rsRead(string $f): array
{
	$t = @file_get_contents($f);
	if ($t === false) { fwrite(STDERR, "cannot read $f\n"); exit(2); }
	$eol = strpos($t, "\r\n") !== false ? "\r\n" : "\n";
	return [preg_split('/\r?\n/', $t), $eol];
}
function rsWrite(string $f, array $lines, string $eol): void
{
	@mkdir(dirname($f), 0777, true);
	file_put_contents($f, implode($eol, $lines));
}
function rsMonth(string $row): ?string
{
	return preg_match('/^\| (\d{4}-\d\d)-\d\d \|/', $row, $m) ? $m[1] : null;
}

$moved = []; // output file => rows
// --- 1. the session log --------------------------------------------------------------------------------------------
[$plan, $planEol] = rsRead("$root/deploy/LAUNCH-PLAN.md");
$start = array_search('## Session log', $plan, true);
if ($start === false) { fwrite(STDERR, "no '## Session log' heading in the tracker\n"); exit(2); }
$newPlan = [];
$stubDone = false;
$sessionMoved = 0;
foreach ($plan as $i => $l) {
	if ($i > $start && preg_match('/^\| (\d{4}-\d\d-\d\d) \|/', $l, $m) && $m[1] < $cut) {
		$moved['deploy/records/SESSION-LOG-' . substr($m[1], 0, 7) . '.md'][] = $l;
		$sessionMoved++;
		continue;
	}
	$newPlan[] = $l;
}
// the stub: right below the session log's heading
$files = array_keys($moved);
rsort($files);
$stub = '*Rows older than ' . $keep . ' days are in ' . implode(', ', array_map(fn($f) => '`' . $f . '`', $files)) . ' (moved ' . $today . '; a new row still goes here, newest first).*';
$k = array_search('## Session log', $newPlan, true);
array_splice($newPlan, $k + 1, 0, ['', $stub]);
rsWrite("$out/deploy/LAUNCH-PLAN.md", $newPlan, $planEol);

// --- 2. the board's Finished rows ----------------------------------------------------------------------------------
[$board, $boardEol] = rsRead("$root/deploy/TEAM-BOARD.md");
$fin = array_search('## Finished (the last 7 days)', $board, true);
$newBoard = [];
$boardMoved = 0;
foreach ($board as $i => $l) {
	if ($fin !== false && $i > $fin && preg_match('/^\| [^|]+ \| (\d{4}-\d\d-\d\d) \|/', $l, $m) && $m[1] < $cut) {
		$moved['deploy/records/BOARD-FINISHED-' . substr($m[1], 0, 7) . '.md'][] = $l;
		$boardMoved++;
		continue;
	}
	$newBoard[] = $l;
}
if ($boardMoved) {
	$bf = array_values(array_filter(array_keys($moved), fn($f) => strpos($f, 'BOARD-FINISHED') !== false));
	$k = array_search('## Finished (the last 7 days)', $newBoard, true);
	array_splice($newBoard, $k + 1, 0, ['', '*Rows older than ' . $keep . ' days are in ' . implode(', ', array_map(fn($f) => '`' . $f . '`', $bf)) . ' (moved ' . $today . ').*']);
}
rsWrite("$out/deploy/TEAM-BOARD.md", $newBoard, $boardEol);

// --- the archive files: a heading, the table's header, the rows newest first ----------------------------------------
foreach ($moved as $f => $rows) {
	usort($rows, fn($a, $b) => strcmp(substr($b, 2, 10), substr($a, 2, 10))); // (stable: same-day rows keep their order)
	$isLog = strpos($f, 'SESSION-LOG') !== false;
	$month = substr(basename($f, '.md'), -7);
	$head = $isLog
		? ["# The session log, $month", '', "Moved from `deploy/LAUNCH-PLAN.md` \"Session log\" (rows older than $keep days, $today). Word for word.", '', '| Date | Session | Done | Next |', '|---|---|---|---|']
		: ["# Finished chats, $month", '', "Moved from `deploy/TEAM-BOARD.md` \"Finished\" (rows older than $keep days, $today). Word for word.", '', '| Chat | Ended | What it left (report, tracker row) |', '|---|---|---|'];
	rsWrite("$out/$f", array_merge($head, $rows, ['']), $planEol);
}

// --- the check that nothing is lost --------------------------------------------------------------------------------
$problems = [];
$outputs = ["$out/deploy/LAUNCH-PLAN.md", "$out/deploy/TEAM-BOARD.md"];
foreach (array_keys($moved) as $f) $outputs[] = "$out/$f";
$found = [];
foreach ($outputs as $f) foreach (rsRead($f)[0] as $l) if (strpos($l, '| ') === 0 && !preg_match('/^\|(---|\s*(Date|Chat|What|#)\s*\|)/', $l)) $found[$l] = ($found[$l] ?? 0) + 1;
$had = [];
foreach ([$plan, $board] as $src) foreach ($src as $l) if (strpos($l, '| ') === 0 && !preg_match('/^\|(---|\s*(Date|Chat|What|#)\s*\|)/', $l)) $had[$l] = ($had[$l] ?? 0) + 1;
foreach ($had as $l => $n) if (($found[$l] ?? 0) !== $n) $problems[] = "a row the inputs hold $n times is found " . ($found[$l] ?? 0) . ' times: ' . mb_substr($l, 0, 100);
foreach ($found as $l => $n) if (!isset($had[$l])) $problems[] = 'a row no input holds: ' . mb_substr($l, 0, 100);
// the other lines, in order
foreach ([[$plan, $newPlan, 'LAUNCH-PLAN.md'], [$board, $newBoard, 'TEAM-BOARD.md']] as [$old, $new, $name]) {
	$j = 0;
	foreach ($old as $l) {
		if (strpos($l, '| ') === 0) continue;
		while ($j < count($new) && $new[$j] !== $l) $j++;
		if ($j >= count($new)) { $problems[] = "$name: a line is gone or out of order: " . mb_substr($l, 0, 100); break; }
		$j++;
	}
}
// the numbers
$php = PHP_BINARY;
$rc = function (string $planFile) use ($php, $repo, $root): array {
	$o = [];
	exec('"' . $php . '" "' . $repo . '/tools/records-check.php" "--plan=' . $planFile . '" "--lessons=' . $root . '/deploy/LESSONS.md"', $o, $code);
	return [$code, implode("\n", $o)];
};
[$c1, $o1] = $rc("$root/deploy/LAUNCH-PLAN.md");
[$c2, $o2] = $rc("$out/deploy/LAUNCH-PLAN.md");
$count = fn($o) => preg_match('/records-check: (.+? checked)/', $o, $m) ? $m[1] : '?';
if ($c2 !== $c1 || $count($o1) !== $count($o2)) $problems[] = "records-check before: exit $c1 ({$count($o1)}); after: exit $c2 ({$count($o2)})";
// the tables: no new table problem anywhere; a known one that moved file names the line the gate's known list needs
// (deploy/tests/quality-gate-known.txt keys a table problem by its file)
$keys = function (array $files, string $base) {
	$k = [];
	foreach ($files as $f) {
		$label = substr($f, strlen($base) + 1);
		foreach (qgTableProblems((string)file_get_contents($f), $label) as [, $key]) $k[] = [$label, substr($key, strlen($label) + 4)];
	}
	return $k;
};
$before = $keys(["$root/deploy/LAUNCH-PLAN.md", "$root/deploy/TEAM-BOARD.md"], $root);
$after = $keys($outputs, $out);
$pool = [];
foreach ($before as [$label, $k]) $pool[$k][] = $label;
$relabel = [];
foreach ($after as [$label, $k]) {
	if (empty($pool[$k])) { $problems[] = "$label: a new table problem: $k"; continue; }
	$was = array_shift($pool[$k]);
	if ($was !== $label) $relabel[] = "tables $was :: $k  ->  tables $label :: $k";
}
$size = fn($f) => is_file($f) ? filesize($f) : 0;
printf("records-split (dry run, cut %s: rows dated before it move): %d session-log rows, %d board rows\n", $cut, $sessionMoved, $boardMoved);
printf("  deploy/LAUNCH-PLAN.md  %8d -> %8d bytes\n", $size("$root/deploy/LAUNCH-PLAN.md"), $size("$out/deploy/LAUNCH-PLAN.md"));
printf("  deploy/TEAM-BOARD.md   %8d -> %8d bytes\n", $size("$root/deploy/TEAM-BOARD.md"), $size("$out/deploy/TEAM-BOARD.md"));
foreach (array_keys($moved) as $f) printf("  %-36s %8d bytes (%d rows)\n", $f, $size("$out/$f"), count($moved[$f]));
printf("  records-check: before %s, after %s\n", $count($o1), $count($o2));
foreach ($relabel as $r) echo "  the gate's known list (deploy/tests/quality-gate-known.txt) at the move: $r\n";
if ($problems) { echo "LOST OR CHANGED (" . count($problems) . "):\n"; foreach ($problems as $p) echo "  - $p\n"; exit(1); }
echo "OK: every row and number is found again; the output is in $out\n";
exit(0);
