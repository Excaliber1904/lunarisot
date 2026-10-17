<?php
// tools/git-stage-rows.php byte for byte (client chat 3, 2026-10-07; client chat 2's finding, the tracker's Phase 4 row):
// in a scratch git repository, a file with CRLF lines and one with LF lines are committed; another chat's line is added
// to the CRLF one and left unsaved; then the tool stages one edit to each file (the CRLF one's text holds its CR), with
// git's core.autocrlf on. The staged blobs must be HEAD plus the edits exactly (every CR kept, the other chat's line not
// staged) and the working files HEAD plus the edits plus that line. A malformed edits file (an edit of four strings, not
// [old, new]) is refused with nothing written (chat G, 2026-10-16).
// Usage: tools\php\php.exe deploy\tests\tools_git_stage_rows.php [<the tool to test, default tools\git-stage-rows.php>]
// A tool from before GIT_STAGE_ROWS_REPO (an older commit's) is run from a copy whose repository line points here.
// Run by deploy/tests/tools-suite.ps1. Exit code 1 on a failure.
$root = dirname(__DIR__, 2);
$git = $root . '/tools/git/cmd/git.exe';
$tool = $argv[1] ?? ($root . '/tools/git-stage-rows.php');
$failed = 0;
function check(bool $ok, string $text): void {
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) { $failed++; }
}
function run(array $command, string $cwd, array $env = []): array {
	$proc = proc_open($command, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, $cwd, $env ? array_merge(getenv(), $env) : null);
	$out = stream_get_contents($pipes[1]);
	$err = stream_get_contents($pipes[2]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	return [proc_close($proc), $out, $err];
}
function blob(string $git, string $cwd, string $spec): string {
	$tmp = tempnam(sys_get_temp_dir(), 'blob');
	$proc = proc_open([$git, 'cat-file', 'blob', $spec], [1 => ['file', $tmp, 'wb'], 2 => ['pipe', 'w']], $pipes, $cwd);
	stream_get_contents($pipes[2]);
	fclose($pipes[2]);
	proc_close($proc);
	$text = file_get_contents($tmp);
	unlink($tmp);
	return $text;
}
function removeTree(string $dir): void {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		@chmod($f->getPathname(), 0666);
		$f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname());
	}
	rmdir($dir);
}

$scratch = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'git-stage-rows-test-' . bin2hex(random_bytes(4));
mkdir($scratch);
$copy = null;
try {
	foreach ([['init', '-q'], ['config', 'user.name', 'tools test'], ['config', 'user.email', 'tools-test@lunarisot.test'],
		['config', 'core.autocrlf', 'false']] as $args) {
		[$code, , $err] = run(array_merge([$git], $args), $scratch);
		if ($code !== 0) { throw new RuntimeException('git ' . $args[0] . ': ' . $err); }
	}
	$crlf = "line one\r\nline two\r\nline three\r\n";
	$lf = "alpha\nbeta\ngamma\n";
	file_put_contents("$scratch/crlf.md", $crlf);
	file_put_contents("$scratch/lf.md", $lf);
	foreach ([['add', 'crlf.md', 'lf.md'], ['commit', '-q', '-m', 'start']] as $args) {
		[$code, , $err] = run(array_merge([$git], $args), $scratch);
		if ($code !== 0) { throw new RuntimeException('git ' . $args[0] . ': ' . $err); }
	}
	check(blob($git, $scratch, 'HEAD:crlf.md') === $crlf, 'the scratch commit keeps the CRLF file as it is');
	// another chat's unsaved line; and git's line-ending conversion on, as on a PC that has it
	file_put_contents("$scratch/crlf.md", $crlf . "another chat's line\r\n");
	run([$git, 'config', 'core.autocrlf', 'true'], $scratch);
	$edits = "$scratch/edits.json";
	file_put_contents($edits, json_encode(['crlf.md' => [["line two\r\n", "line two, edited\r\n"]], 'lf.md' => [["beta\n", "beta, edited\n"]]]));

	// the tool, pointed at the scratch repository
	$source = file_get_contents($tool);
	$runTool = $tool;
	if (strpos($source, 'GIT_STAGE_ROWS_REPO') === false) {
		$copy = "$scratch/old-tool.php";
		$patched = preg_replace("/^\\\$repo = '[^']*';/m", '$repo = ' . var_export(str_replace('\\', '/', $scratch), true) . ';', $source, 1, $n1);
		$patched = preg_replace("/^\\\$git = \\\$repo \\. '([^']*)';/m", '$git = ' . var_export(str_replace('\\', '/', $root), true) . " . '$1';", $patched, 1, $n2);
		if ($n1 !== 1 || $n2 !== 1) { throw new RuntimeException("the tool's repository lines are not as expected: it can't be pointed at the scratch repository"); }
		file_put_contents($copy, $patched);
		$runTool = $copy;
		echo "NOTE a tool without GIT_STAGE_ROWS_REPO: run from a copy pointed at the scratch repository\n";
	}
	[$code, $out, $err] = run([PHP_BINARY, $runTool, $edits], $scratch, ['GIT_STAGE_ROWS_REPO' => $scratch]);
	echo '  tool: ' . str_replace("\n", "\n  tool: ", trim($out . $err)) . "\n";
	check($code === 0, "the tool staged both files (exit $code)");

	$stagedCrlf = blob($git, $scratch, ':crlf.md');
	check($stagedCrlf === "line one\r\nline two, edited\r\nline three\r\n",
		'the CRLF file is staged as HEAD plus the edit: every CR kept, the other chat\'s line not staged (' . json_encode($stagedCrlf) . ')');
	check(file_get_contents("$scratch/crlf.md") === "line one\r\nline two, edited\r\nline three\r\nanother chat's line\r\n",
		'its working file holds the edit and keeps the other chat\'s line and every CR');
	$stagedLf = blob($git, $scratch, ':lf.md');
	check($stagedLf === "alpha\nbeta, edited\ngamma\n", 'the LF file is staged as HEAD plus the edit (' . json_encode($stagedLf) . ')');

	// an edit with no CR in its text: the file must not be staged with its CRs gone (L11's class)
	file_put_contents($edits, json_encode(['crlf.md' => [['three', 'three, again']]]));
	[$code, $out, $err] = run([PHP_BINARY, $runTool, $edits], $scratch, ['GIT_STAGE_ROWS_REPO' => $scratch]);
	echo '  tool: ' . str_replace("\n", "\n  tool: ", trim($out . $err)) . "\n";
	$stagedAgain = blob($git, $scratch, ':crlf.md');
	check($code === 0 && $stagedAgain === "line one\r\nline two\r\nline three, again\r\n",
		'an edit without a CR: the CRLF file is staged as HEAD plus that edit, every CR kept (' . json_encode($stagedAgain) . ')');

	// a malformed edits file: an edit of four strings, as the PowerShell array @($old, "`n" + $text) makes (the comma
	// binds before the +). The tool took its first two as [old, new] and replaced the anchor with a line break (chat G,
	// 2026-10-16: a heading of PATCHES.md lost instead of a row inserted; lesson L95): refused now, the working file and
	// the index as they were
	$work = file_get_contents("$scratch/lf.md");
	$index = blob($git, $scratch, ':lf.md');
	file_put_contents($edits, json_encode(['lf.md' => [["gamma\n", "\n", "a new row\n", "gamma\n"]]]));
	[$code, $out, $err] = run([PHP_BINARY, $runTool, $edits], $scratch, ['GIT_STAGE_ROWS_REPO' => $scratch]);
	echo '  tool: ' . str_replace("\n", "\n  tool: ", trim($out . $err)) . "\n";
	check($code !== 0 && file_get_contents("$scratch/lf.md") === $work && blob($git, $scratch, ':lf.md') === $index,
		"an edit of four strings (not [old, new]) is refused: the working file and the index as they were (exit $code)");
} catch (Throwable $e) {
	check(false, 'the test stopped: ' . $e->getMessage());
} finally {
	removeTree($scratch);
}
echo $failed ? "tools_git_stage_rows: $failed failed\n" : "tools_git_stage_rows: all passed\n";
exit($failed ? 1 : 0);
