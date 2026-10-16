<?php
// tools/copy-to-overrides.ps1 in a scratch repository of its own (-Root; the quality gate chat, 2026-10-15; finding (142)
// of P0-F): a new file copied, changed, then copied again is copied (the script stopped: "git show HEAD:<file>" of a file
// with no committed version wrote to stderr under 'Stop'); its safety stays: an override holding a line the server copy
// lacks is refused and left as it is; an earlier, uncommitted copy of the same work is copied over. No server; git runs
// only in the scratch repository.
//   tools\php\php.exe deploy\tests\tools_copy_to_overrides.php        (in deploy/tests/tools-suite.ps1)
// QG_COPY_SCRIPT=<file>: test that script instead (to run this test on an earlier version).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$git = "$R/tools/git/cmd/git.exe";
$script = getenv('QG_COPY_SCRIPT') ?: "$R/tools/copy-to-overrides.ps1";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
};
$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_copy_to_overrides_' . getmypid();
register_shutdown_function(function () use ($T) {
	if (!is_dir($T)) return;
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($T, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($it as $f) {
		if ($f->isDir()) { @rmdir($f->getPathname()); continue; }
		@chmod($f->getPathname(), 0666);
		@unlink($f->getPathname());
	}
	@rmdir($T);
});
$put = function (string $rel, string $text) use ($T): void {
	@mkdir(dirname("$T/$rel"), 0777, true);
	file_put_contents("$T/$rel", $text);
};
$g = function (array $args) use ($git, $T): int {
	$p = proc_open(array_merge([$git, '-C', $T, '-c', 'user.name=test', '-c', 'user.email=test@example.invalid', '-c', 'core.autocrlf=false'], $args),
		[0 => ['pipe', 'r'], 1 => ['file', "$T.git.txt", 'a'], 2 => ['file', "$T.git.txt", 'a']], $pp);
	fclose($pp[0]);
	return proc_close($p);
};
$copy = function (string $rel) use ($script, $T): array {
	$log = "$T.copy.txt";
	$p = proc_open(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script, '-Root', str_replace('/', '\\', $T), $rel],
		[0 => ['pipe', 'r'], 1 => ['file', $log, 'w'], 2 => ['redirect', 1]], $pp);
	fclose($pp[0]);
	$rc = proc_close($p);
	return [$rc, (string)file_get_contents($log)];
};
$ov = fn (string $rel) => @file_get_contents("$T/deploy/server-overrides/$rel");
$srv = fn (string $rel) => @file_get_contents("$T/server/$rel");

@mkdir($T, 0777, true);
$g(['init', '-q']);
$put('server/data/committed.lua', "local a = 1\nlocal b = 2\n");
$g(['add', 'server/data/committed.lua']);
$g(['commit', '-q', '-m', 'base']);

// finding (142): a new file (no committed version), copied, changed, copied again
$put('server/data/new.lua', "local x = 1\nlocal y = 2\n");
[$rc, $out] = $copy('data\\new.lua');
$check($rc === 0 && $ov('data/new.lua') === $srv('data/new.lua'), "a new file's first copy is made ($rc: " . trim($out) . ')');
$put('server/data/new.lua', "local x = 1\nlocal y = 3\n");
[$rc, $out] = $copy('data\\new.lua');
$check($rc === 0 && str_contains($out, 'copied   data/new.lua') && $ov('data/new.lua') === $srv('data/new.lua'),
	"finding (142): the same new file changed and copied again is copied (exit $rc: " . trim(preg_replace('/\s+/', ' ', substr($out, 0, 300))) . ')');

// the safety: an override with a line the server copy lacks is refused and kept
[$rc, $out] = $copy('data\\committed.lua');
$put('deploy/server-overrides/data/committed.lua', "local a = 1\nlocal b = 2\nlocal only_in_override = true\n");
$put('server/data/committed.lua', "local a = 1\nlocal b = 20\n");
[$rc, $out] = $copy('data\\committed.lua');
$check($rc === 1 && str_contains($out, 'REFUSED  data/committed.lua') && str_contains((string)$ov('data/committed.lua'), 'only_in_override'),
	'an override holding a line the server copy lacks is refused and left as it is (exit ' . $rc . ')');

// an earlier, uncommitted copy of the same work: every line it added is still in the new server file
$put('deploy/server-overrides/data/committed.lua', "local a = 1\nlocal b = 2\nlocal c = 3\n");
$put('server/data/committed.lua', "local a = 1\nlocal b = 2\nlocal c = 3\nlocal d = 4\n");
[$rc, $out] = $copy('data\\committed.lua');
$check($rc === 0 && $ov('data/committed.lua') === $srv('data/committed.lua'), 'an earlier copy of the same work is copied over (exit ' . $rc . ')');

// a path that is not there
[$rc, $out] = $copy('data\\nowhere.lua');
$check($rc === 1 && str_contains($out, 'MISSING  server/data/nowhere.lua'), 'a missing server file is named (exit ' . $rc . ')');

echo $fail ? "tools_copy_to_overrides: $fail failed\n" : "tools_copy_to_overrides: all passed\n";
exit($fail ? 1 : 0);
