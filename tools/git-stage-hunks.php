<?php
// Stages only the diff hunks whose changed lines match a pattern (git apply --cached), so another build's hunks in the
// same file stay unstaged (zero-context hunks, so nearby changes split). Usage (game content chat, 2026-10-04):
//   tools\php\php.exe tools\git-stage-hunks.php "<regex>" <path> [<path> ...] [--dry]
$repo = 'C:/Users/svega/TibiaOT';
$git = '"' . $repo . '/tools/git/cmd/git.exe"';
chdir($repo);
$args = array_slice($argv, 1);
$dry = in_array('--dry', $args);
$args = array_values(array_filter($args, fn($a) => $a !== '--dry'));
$re = '/' . str_replace('/', '\/', array_shift($args)) . '/';
$patch = '';
foreach ($args as $path) {
	$diff = shell_exec("$git diff --no-color -U0 -- " . escapeshellarg($path));
	if (!$diff) { echo "$path: no changes\n"; continue; }
	$parts = preg_split('/^(?=@@ )/m', $diff);
	$head = array_shift($parts);
	$keep = []; $skip = 0;
	// A skipped hunk's lines are not in the index, so every later kept hunk's new-side start ("+c") must move back by
	// the lines the skipped hunks would have added (C3, 2026-10-05: git apply --unidiff-zero places a pure insertion by
	// that number; without this an insertion after a skipped insertion landed that many lines too far, inside another
	// function, and was committed so)
	$shift = 0;
	foreach ($parts as $h) {
		$changed = implode("\n", array_filter(explode("\n", $h), fn($l) => $l !== '' && ($l[0] === '+' || $l[0] === '-')));
		if (!preg_match('/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/', $h, $m)) { echo "$path: unreadable hunk header\n"; exit(2); }
		$oldCount = ($m[2] ?? '') === '' ? 1 : (int)$m[2];
		$newCount = ($m[4] ?? '') === '' ? 1 : (int)$m[4];
		if (preg_match($re, $changed)) {
			$newStart = (int)$m[3] - $shift;
			$keep[] = preg_replace('/^@@ -(\S+) \+\d+/', '@@ -$1 +' . $newStart, $h, 1);
		} else {
			$skip++;
			$shift += $newCount - $oldCount;
		}
	}
	echo "$path: " . count($keep) . " hunk(s) staged, $skip left\n";
	if ($keep) $patch .= $head . implode('', $keep);
}
if ($patch === '' || $dry) exit(0);
$tmp = tempnam(sys_get_temp_dir(), 'hk');
file_put_contents($tmp, $patch);
passthru("$git apply --cached --unidiff-zero --whitespace=nowarn " . escapeshellarg($tmp), $rc);
unlink($tmp);
echo $rc === 0 ? "applied to the index\n" : "git apply failed ($rc)\n";
exit($rc);
