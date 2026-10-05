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
	foreach ($parts as $h) {
		$changed = implode("\n", array_filter(explode("\n", $h), fn($l) => $l !== '' && ($l[0] === '+' || $l[0] === '-')));
		if (preg_match($re, $changed)) $keep[] = $h; else $skip++;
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
