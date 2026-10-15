<?php
// The records' numbers are unique (lesson L25, 2026-10-06: two chats took the same finding and lesson numbers within
// minutes of each other, three times in one night). Read only; run it right before you commit records, and again after.
//   tools\php\php.exe tools\records-check.php            (exit 0: no number used twice; 1: problems, each printed)
//   tools\php\php.exe tools\records-check.php --plan=<file> --lessons=<file>   (other copies, e.g. from `git show`)
// Checks:
//   - deploy/LAUNCH-PLAN.md, the Decisions table: every D number once;
//   - deploy/LESSONS.md: every L number once in the index and once as an entry, and each index row has its entry;
//   - deploy/LAUNCH-PLAN.md, the "Findings" rows: a finding starts as "(N) **...", struck as "(N) **~~...",
//     "~~(N) **..." or "(N) ~~**..." (lesson L25, seen again 2026-10-15: the last form was not read, so a struck number
//     left the check). A row whose first finding number is above 1 continues its section's shared series (the Quests
//     section's "(26)", "(49)", ...), and two such rows in one section never use the same number; within any row, a
//     number starts at most one finding. Rows that count from (1) are their own lists and may repeat other rows' numbers.
//   tools\php\php.exe deploy\tests\tools_records_check.php tests it (tools-suite.ps1).
declare(strict_types=1);

$root = dirname(__DIR__);
$planFile = "$root/deploy/LAUNCH-PLAN.md";
$lessonsFile = "$root/deploy/LESSONS.md";
foreach (array_slice($argv, 1) as $arg) {
	if (preg_match('/^--plan=(.+)$/', $arg, $m)) {
		$planFile = $m[1];
	} elseif (preg_match('/^--lessons=(.+)$/', $arg, $m)) {
		$lessonsFile = $m[1];
	} else {
		fwrite(STDERR, "usage: records-check.php [--plan=<file>] [--lessons=<file>]\n");
		exit(2);
	}
}
$plan = @file($planFile, FILE_IGNORE_NEW_LINES);
$lessons = @file($lessonsFile, FILE_IGNORE_NEW_LINES);
if ($plan === false || $lessons === false) {
	fwrite(STDERR, "cannot read $planFile or $lessonsFile\n");
	exit(2);
}
$problems = [];

// --- D numbers ---------------------------------------------------------------------------------------------------------
$seen = [];
foreach ($plan as $i => $line) {
	if (preg_match('/^\| (D\d+) \|/', $line, $m)) {
		$seen[$m[1]][] = $i + 1;
	}
}
foreach ($seen as $d => $lines) {
	if (count($lines) > 1) {
		$problems[] = "LAUNCH-PLAN.md: $d is used by " . count($lines) . ' decision rows (lines ' . implode(', ', $lines) . ')';
	}
}
$decisions = count($seen);

// --- L numbers ---------------------------------------------------------------------------------------------------------
$index = [];
$entries = [];
foreach ($lessons as $i => $line) {
	if (preg_match('/^\| (L\d+) \|/', $line, $m)) {
		$index[$m[1]][] = $i + 1;
	} elseif (preg_match('/^### (L\d+):/', $line, $m)) {
		$entries[$m[1]][] = $i + 1;
	}
}
foreach (['index rows' => $index, 'entries' => $entries] as $what => $list) {
	foreach ($list as $l => $lines) {
		if (count($lines) > 1) {
			$problems[] = "LESSONS.md: $l has " . count($lines) . " $what (lines " . implode(', ', $lines) . ')';
		}
	}
}
foreach (array_diff(array_keys($index), array_keys($entries)) as $l) {
	$problems[] = "LESSONS.md: $l is in the index but has no entry";
}
foreach (array_diff(array_keys($entries), array_keys($index)) as $l) {
	$problems[] = "LESSONS.md: $l has an entry but no index row";
}

// --- finding numbers ---------------------------------------------------------------------------------------------------
$section = '(top)';
$series = []; // section => number => [row names]
$rows = 0;
foreach ($plan as $i => $line) {
	if (preg_match('/^## (.+)$/', $line, $m)) {
		$section = $m[1];
		continue;
	}
	if (!preg_match('/^\| (Findings[^|]*)\|/', $line, $m)) {
		continue;
	}
	$rows++;
	$row = trim($m[1]);
	$short = mb_strlen($row) > 60 ? mb_substr($row, 0, 57) . '...' : $row;
	preg_match_all('/\((\d{1,3})\) (?:~~)?\*\*/', $line, $mm);
	$numbers = array_map('intval', $mm[1]);
	if (!$numbers) {
		continue;
	}
	foreach (array_count_values($numbers) as $n => $count) {
		if ($count > 1) {
			$problems[] = "LAUNCH-PLAN.md line " . ($i + 1) . ": ($n) starts $count findings in \"$short\"";
		}
	}
	if (min($numbers) > 1) {
		foreach (array_unique($numbers) as $n) {
			$series[$section][$n][] = $short;
		}
	}
}
foreach ($series as $sec => $numbers) {
	ksort($numbers);
	foreach ($numbers as $n => $names) {
		if (count($names) > 1) {
			$problems[] = "LAUNCH-PLAN.md, section \"$sec\": finding ($n) is used by " . count($names) . ' rows: ' . implode(' | ', $names);
		}
	}
}

printf("records-check: %d decisions, %d lessons, %d findings rows checked\n", $decisions, count($index), $rows);
if ($problems) {
	echo "PROBLEMS (" . count($problems) . "): the later number moves; tell the chat that holds the other one (CLAUDE.md section 2)\n";
	foreach ($problems as $p) {
		echo "  - $p\n";
	}
	exit(1);
}
echo "OK: no number is used twice\n";
exit(0);
