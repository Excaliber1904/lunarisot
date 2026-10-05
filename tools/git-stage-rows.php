<?php
// Applies exact text edits to a shared file in the working tree AND to its HEAD version, then stages the HEAD version
// plus the edits only, so other chats' uncommitted rows stay uncommitted.
// Usage: tools\php\php.exe tools\git-stage-rows.php <edits.json> [--dry]   (game content chat, 2026-10-04)
// Then commit the index with a plain `git commit -F <message file>` (`--only <path>` would take the whole working file).
// edits.json: {"deploy/PATCHES.md": [["old", "new"], ...], ...}; each old must occur exactly once in both versions.
$repo = 'C:/Users/svega/TibiaOT';
$git = $repo . '/tools/git/cmd/git.exe';
$edits = json_decode(file_get_contents($argv[1]), true);
if (!is_array($edits)) { fwrite(STDERR, "bad json\n"); exit(1); }
$dry = in_array('--dry', $argv);
chdir($repo);
$fail = false; $plan = [];
foreach ($edits as $path => $list) {
	$work = file_get_contents("$repo/$path");
	$head = shell_exec('"' . $git . '" show HEAD:' . escapeshellarg($path));
	if ($head === null || $head === '') { echo "no HEAD version: $path\n"; $fail = true; continue; }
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
	$sha = trim(shell_exec('"' . $git . '" hash-object -w ' . escapeshellarg($tmp)));
	unlink($tmp);
	shell_exec('"' . $git . '" update-index --cacheinfo 100644,' . $sha . ',' . escapeshellarg($path));
	echo "$path: working file edited, staged $sha (HEAD + these edits)\n";
}
