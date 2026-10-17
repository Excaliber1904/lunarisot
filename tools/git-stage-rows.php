<?php
// Applies exact text edits to a shared file in the working tree AND to its HEAD version, then stages the HEAD version
// plus the edits only, so other chats' uncommitted rows stay uncommitted.
// Usage: tools\php\php.exe tools\git-stage-rows.php <edits.json> [--dry]   (game content chat, 2026-10-04)
// Then commit the index with a plain `git commit -F <message file>` (`--only <path>` would take the whole working file).
// edits.json: {"deploy/PATCHES.md": [["old", "new"], ...], ...}; each old must occur exactly once in both versions.
// Byte for byte (client chat 3, 2026-10-07; client chat 2's finding): git runs without a shell, HEAD's version goes
// straight into a file, and the staged blob is stored without git's filters. shell_exec read HEAD through a text-mode
// pipe, which turned CRLF into LF on Windows: a file with CRLF lines was staged with every CR gone (L11's class; it took
// LESSONS.md's last CR in d6956f36), and an edit whose text held a CR was never found in HEAD. Every git step's exit
// code is checked. GIT_STAGE_ROWS_REPO (deploy/tests/tools_git_stage_rows.php only): another repository to work in.
$root = dirname(__DIR__);
$git = $root . '/tools/git/cmd/git.exe';
$repo = getenv('GIT_STAGE_ROWS_REPO') ?: $root;

// git with its arguments as they are (no shell); its output into $outFile (byte for byte) or returned: [code, out, err]
function git(string $gitExe, string $cwd, array $args, ?string $outFile = null): array {
	$spec = [1 => $outFile !== null ? ['file', $outFile, 'wb'] : ['pipe', 'w'], 2 => ['pipe', 'w']];
	$proc = proc_open(array_merge([$gitExe], $args), $spec, $pipes, $cwd);
	if (!is_resource($proc)) { return [-1, '', 'git did not start']; }
	$out = '';
	if ($outFile === null) { $out = stream_get_contents($pipes[1]); fclose($pipes[1]); }
	$err = stream_get_contents($pipes[2]);
	fclose($pipes[2]);
	return [proc_close($proc), $out, $err];
}

$edits = json_decode(file_get_contents($argv[1]), true);
if (!is_array($edits)) { fwrite(STDERR, "bad json\n"); exit(1); }
// each file's edits are a list of [old, new] pairs of two strings, old not empty (chat G, 2026-10-16): an edits file
// built from the PowerShell array @($old, "`n" + $text) had an edit of four strings (the comma binds before the +),
// the loop below took its first two as [old, new], and a heading of PATCHES.md was replaced by a line break instead of
// a row being inserted (lesson L95)
foreach ($edits as $path => $list) {
	if (!is_string($path) || !is_array($list) || !array_is_list($list) || $list === []) { fwrite(STDERR, "bad edits for $path: a list of [old, new] pairs\n"); exit(1); }
	foreach ($list as $k => $pair) {
		if (!is_array($pair) || !array_is_list($pair) || count($pair) !== 2 || !is_string($pair[0]) || !is_string($pair[1]) || $pair[0] === '') {
			fwrite(STDERR, "bad edit $k of $path: each edit is [old, new], two strings, old not empty (" . substr(json_encode($pair), 0, 80) . ")\n");
			exit(1);
		}
	}
}
$dry = in_array('--dry', $argv);
chdir($repo);
$fail = false; $plan = [];
foreach ($edits as $path => $list) {
	$work = file_get_contents("$repo/$path");
	$tmp = tempnam(sys_get_temp_dir(), 'hd');
	[$code] = git($git, $repo, ['cat-file', 'blob', 'HEAD:' . $path], $tmp);
	$head = $code === 0 ? file_get_contents($tmp) : false;
	unlink($tmp);
	if ($work === false) { echo "no working file: $path\n"; $fail = true; continue; }
	if ($head === false || $head === '') { echo "no HEAD version: $path\n"; $fail = true; continue; }
	foreach ($list as $k => [$old, $new]) {
		foreach (['work' => &$work, 'head' => &$head] as $which => &$txt) {
			$n = substr_count($txt, $old);
			if ($n !== 1) { echo "$path edit $k: found $n times in $which\n"; $fail = true; continue; }
			$txt = str_replace($old, $new, $txt);
		}
		unset($txt);
	}
	$plan[$path] = [$work, $head];
}
if ($fail) { echo "nothing written\n"; exit(1); }
foreach ($plan as $path => [$work, $head]) {
	if ($dry) { echo "[dry] $path ok\n"; continue; }
	file_put_contents("$repo/$path", $work);
	$tmp = tempnam(sys_get_temp_dir(), 'stg');
	file_put_contents($tmp, $head);
	[$code, $out, $err] = git($git, $repo, ['hash-object', '-w', '--no-filters', $tmp]);
	unlink($tmp);
	$sha = trim($out);
	if ($code !== 0 || !preg_match('/^[0-9a-f]{40}$/', $sha)) { echo "$path: git hash-object failed ($code): $err\n"; exit(1); }
	[$code, , $err] = git($git, $repo, ['update-index', '--cacheinfo', "100644,$sha,$path"]);
	if ($code !== 0) { echo "$path: git update-index failed ($code): $err\n"; exit(1); }
	echo "$path: working file edited, staged $sha (HEAD + these edits)\n";
}
