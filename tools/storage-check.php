<?php
// Lists every Storage.* / GlobalStorage.* reference in the datapack's Lua files that is not defined.
// A missing key is nil in Lua: getStorageValue(nil)/setStorageValue(nil) use key 0, so unrelated quests
// overwrite each other's progress, and a missing intermediate table raises "attempt to index a nil value".
//
//   tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data
//
// DUMP_PATHS=1 prints every defined storage path instead (handy to find the right key for a broken reference).
// Files that define their own local Storage table are skipped; Global.Storage.* references are not checked.
if ($argc < 3) {
	fwrite(STDERR, "Usage: php storage-check.php \"<storages.lua>;<global_storage.lua>\" <dir> [<dir> ...]\n");
	exit(2);
}
$storageFiles = explode(';', $argv[1]);
$dirs = array_slice($argv, 2);

// ---- parse the nested table literals into a set of dotted paths
$src = implode("\n", array_map('file_get_contents', $storageFiles));
$src = preg_replace('/--\[\[.*?\]\]/s', '', $src);
$src = preg_replace('/--[^\n]*/', '', $src);
$paths = [];
$stack = [];
preg_match_all('/([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(\{)|([A-Za-z_][A-Za-z0-9_]*)\s*=\s*([^,\n}{]+)|(\{)|(\})/', $src, $m, PREG_SET_ORDER);
foreach ($m as $t) {
	if (!empty($t[1]) && ($t[2] ?? '') === '{') { // Name = {
		$stack[] = $t[1];
		$paths[implode('.', $stack)] = 'table';
	} elseif (!empty($t[3])) { // Name = value
		$paths[implode('.', array_merge($stack, [$t[3]]))] = trim($t[4]);
	} elseif (($t[5] ?? '') === '{') { // anonymous table
		$stack[] = '#';
	} elseif (($t[6] ?? '') === '}') {
		array_pop($stack);
	}
}
// only paths rooted at Storage / GlobalStorage matter
$known = [];
foreach ($paths as $p => $v) {
	if (preg_match('/^(Storage|GlobalStorage)(\.|$)/', $p)) {
		$known[$p] = $v;
	}
}
fprintf(STDERR, "known storage paths: %d\n", count($known));
if (getenv('DUMP_PATHS')) {
	foreach ($paths as $k => $v) {
		echo "$k = $v\n";
	}
	exit(0);
}

// ---- scan references
$missing = [];
foreach ($dirs as $dir) {
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS));
	foreach ($it as $file) {
		if ($file->getExtension() !== 'lua' || in_array(realpath($file->getPathname()), array_map('realpath', $storageFiles), true)) {
			continue;
		}
		$lines = file($file->getPathname());
		if (preg_match('/^\s*(local\s+)?(Storage|GlobalStorage)\s*=\s*\{/m', implode('', $lines))) {
			continue; // defines its own table
		}
		foreach ($lines as $n => $line) {
			$code = preg_replace('/--.*$/', '', $line);
			if (!preg_match_all('/(?<![.\w])(Storage|GlobalStorage)((?:\.[A-Za-z_][A-Za-z0-9_]*)+)/', $code, $refs, PREG_SET_ORDER)) {
				continue;
			}
			foreach ($refs as $r) {
				$full = $r[1] . $r[2];
				if (isset($known[$full])) {
					continue;
				}
				// longest existing prefix
				$parts = explode('.', $full);
				$prefix = $parts[0];
				$i = 1;
				while ($i < count($parts) && isset($known[$prefix . '.' . $parts[$i]])) {
					$prefix .= '.' . $parts[$i];
					$i++;
				}
				if (($known[$prefix] ?? '') !== 'table' && $prefix !== $parts[0]) {
					continue; // the prefix is a value used with string operations - ignore
				}
				$missing[] = sprintf('%s:%d  %s   (exists up to %s)', str_replace('\\', '/', substr($file->getPathname(), strlen($dir) + 1)), $n + 1, $full, $prefix);
			}
		}
	}
}
sort($missing);
echo implode("\n", $missing), "\n";
fprintf(STDERR, "missing references: %d\n", count($missing));
