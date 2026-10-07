<?php
// tools/quest-audit/harness.lua with a file that reads a table while it loads (quest lane 1, P0-D, 2026-10-07): the
// harness's stand-in database once returned a truthy result and a Result.next that never returned false, so a
// `repeat ... until not Result.next(id)` loop at load time ran for ever and the whole quest audit hung (C4b's
// phase_regalia.lua did that at 12:20 that day). The harness loads data/core.lua and the case file from server\; it
// must finish within the time limit, and the case must load ("ok") with the database returning no rows.
// Usage: tools\php\php.exe deploy\tests\tools_quest_audit_harness.php [<the harness to test, default
// tools\quest-audit\harness.lua>]
// Run by deploy/tests/tools-suite.ps1. Exit code 1 on a failure.
$root = dirname(__DIR__, 2);
$harness = $argv[1] ?? ($root . '/tools/quest-audit/harness.lua');
$luajit = $root . '/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe';
$limit = 60; // seconds; a run takes about one
$failed = 0;
function check(bool $ok, string $text): void {
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) { $failed++; }
}
function removeTree(string $dir): void {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname());
	}
	rmdir($dir);
}

$dir = sys_get_temp_dir() . '/qa-harness-' . getmypid();
@mkdir($dir, 0777, true);
$case = str_replace('\\', '/', "$dir/load_time_query.lua");
file_put_contents($case, <<<'LUA'
-- reads a table while it loads, as a lib's start-up does
local rows = 0
local resultId = db.storeQuery("SELECT `name` FROM `some_table`")
if resultId then
	repeat
		rows = rows + 1
	until not Result.next(resultId)
	Result.free(resultId)
end
QaHarnessCaseRows = rows
LUA);
file_put_contents("$dir/filelist.tsv", "dp\t$case\n");

$started = microtime(true);
$proc = proc_open([$luajit, $harness, $dir, "$dir/filelist.tsv"],
	[1 => ['file', "$dir/stdout.txt", 'w'], 2 => ['file', "$dir/stderr.txt", 'w']], $pipes, "$root/server");
$finished = false;
$code = null;
while (microtime(true) - $started < $limit) {
	$status = proc_get_status($proc);
	if (!$status['running']) {
		$finished = true;
		$code = $status['exitcode'];
		break;
	}
	usleep(200000);
}
if (!$finished) {
	proc_terminate($proc);
}
proc_close($proc);
check($finished, sprintf('the harness finished (%.1f s, the limit %d s)', microtime(true) - $started, $limit));
if ($finished) {
	check($code === 0, "the harness's exit code is 0 (it is $code)");
	$line = '';
	foreach (file("$dir/harness-status.tsv", FILE_IGNORE_NEW_LINES) ?: [] as $l) {
		if (str_contains($l, 'load_time_query.lua')) { $line = $l; }
	}
	check(str_contains($line, "\tok\t"), "the case file loaded: $line");
}
removeTree($dir);
echo $failed ? "tools_quest_audit_harness: $failed failed\n" : "tools_quest_audit_harness: all passed\n";
exit($failed ? 1 : 0);
