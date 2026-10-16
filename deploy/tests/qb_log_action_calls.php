<?php
// The quality backlog chat (2026-10-15, part E2; Astra review 04, round 3, (3)): a page writes an account's history line
// only through tibiaot_log_action() (website/system/functions_custom.php, dbc0f0d0, A-15), which never stops the page
// when the history insert fails (the failing insert itself is tested by p5_game_logins.php). A raw ->logAction( call
// outside it ended the page with a database error after the change was made. This check blocks the class: no raw call
// in website/system or website/plugins but the helper's own and the ones listed below (each with its owner); the calls
// in the last commit before the fix are counted too (they were there: the check fails on that code). No server needed.
//   tools\php\php.exe deploy\tests\qb_log_action_calls.php
declare(strict_types=1);
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$git = "$root/tools/git/cmd/git.exe";
$before = '28d1127a';
// raw calls left on purpose: path => why
$allowed = [
	'website/system/functions_custom.php' => 'the helper itself',
	'website/system/pages/account/create.php' => 'the passwords chat\'s file (D86): the line sent to it, 2026-10-15',
];
$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	if (!$ok) {
		$failed++;
	}
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

// the raw calls of a set of files: "path:line"
function rawCalls(array $files): array
{
	$found = [];
	foreach ($files as $path => $src) {
		foreach (explode("\n", $src) as $i => $line) {
			if (preg_match('/->logAction\s*\(/', preg_replace('#//.*$#', '', $line))) {
				$found[] = "$path:" . ($i + 1);
			}
		}
	}
	return $found;
}

$now = [];
foreach (['website/system', 'website/plugins'] as $dir) {
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator("$root/$dir", FilesystemIterator::SKIP_DOTS));
	foreach ($it as $file) {
		if ($file->getExtension() === 'php') {
			$path = substr(str_replace('\\', '/', $file->getPathname()), strlen($root) + 1);
			$now[$path] = (string)file_get_contents($file->getPathname());
		}
	}
}
$calls = rawCalls($now);
$unexpected = array_values(array_filter($calls, fn($c) => !isset($allowed[preg_replace('/:\d+$/', '', $c)])));
check(count($now) > 100, 'the website\'s PHP files were read (' . count($now) . ')');
check($unexpected === [], '[raw call] no page writes a history line but through tibiaot_log_action() (' . count($unexpected) . ($unexpected ? ': ' . implode(', ', $unexpected) : '') . ')');

// the code before the fix: its raw calls (git grep in that commit)
exec('"' . $git . '" -C "' . $root . '" grep -n -e "->logAction(" ' . $before . ' -- website/system website/plugins', $lines, $code);
$then = [];
foreach ($lines as $l) {
	if (preg_match('#^[^:]+:([^:]+):(\d+):#', $l, $m) && !isset($allowed[$m[1]])) {
		$then[] = "$m[1]:$m[2]";
	}
}
check(count($then) === 9, "before the fix ($before) the check finds the nine raw calls this chat replaced (" . count($then) . ')');

echo PHP_EOL . ($failed === 0 ? 'VERDICT PASS' : "VERDICT FAIL ($failed)") . PHP_EOL;
exit($failed === 0 ? 0 : 1);
