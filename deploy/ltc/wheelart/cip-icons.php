<?php
/**
 * wheelart/cip-icons.php - reads the Standard Client's packed pictures (client\bin\graphics_resources.rcc, a Qt
 * resource file) and lists or unpacks them (wheel chat, D52). The owner chose on 2026-10-03 to ship the real wheel's
 * own icons (CipSoft's art, from the owner's own copy of the Standard Client), so the build takes them from here: the
 * pictures never go into git (client\ is ignored) and are unpacked fresh for each build. OTClient's own wheel module
 * and its pictures stay off-limits (a separate proprietary licence).
 *
 *   tools\php\php.exe deploy\ltc\wheelart\cip-icons.php <rcc file> --list [--match <text>]
 *   tools\php\php.exe deploy\ltc\wheelart\cip-icons.php <rcc file> --out <dir> [--match <text>] [--names a.png,b.png] [--flat]
 *
 * --names unpacks exactly those files (by file name; the run fails when one is missing), --flat writes them without
 * their folders (the build: deploy/ltc/build-ltc.ps1 step 5b).
 *
 * The Qt resource format (version 1-3): a "qres" header (version, tree, data and names offsets; version 3 adds flags),
 * a tree of 14-byte (v1) or 22-byte (v2+) entries, the names (UTF-16 big endian) and the data (a 4-byte length, then
 * the bytes; zlib-packed files start with their unpacked length, as qCompress writes them).
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$file = $argv[1] ?? '';
$out = '';
$match = '';
$list = false;
$names = [];
$flat = false;
foreach ($argv as $i => $a) {
	if ($a === '--out' && isset($argv[$i + 1])) {
		$out = $argv[$i + 1];
	} elseif ($a === '--match' && isset($argv[$i + 1])) {
		$match = strtolower($argv[$i + 1]);
	} elseif ($a === '--list') {
		$list = true;
	} elseif ($a === '--names' && isset($argv[$i + 1])) {
		$names = array_filter(explode(',', $argv[$i + 1]));
	} elseif ($a === '--flat') {
		$flat = true;
	}
}
if ($file === '' || !is_file($file) || (!$list && $out === '')) {
	fwrite(STDERR, "usage: cip-icons.php <rcc file> --list | --out <dir> [--match <text>]\n");
	exit(2);
}
$b = file_get_contents($file);
if (substr($b, 0, 4) !== 'qres') {
	fwrite(STDERR, "not a Qt resource file: $file\n");
	exit(1);
}
$u32 = fn(int $o) => unpack('N', substr($b, $o, 4))[1];
$u16 = fn(int $o) => unpack('n', substr($b, $o, 2))[1];
$version = $u32(4);
$tree = $u32(8);
$data = $u32(12);
$namesAt = $u32(16);
$entry = $version >= 2 ? 22 : 14;

function nameAt(string $b, int $names, int $offset): string
{
	$len = unpack('n', substr($b, $names + $offset, 2))[1];
	$raw = substr($b, $names + $offset + 6, $len * 2);
	return mb_convert_encoding($raw, 'UTF-8', 'UTF-16BE');
}

// walk the tree from the root (entry 0): directories hold a child count and the index of their first child
$files = [];
$walk = function (int $index, string $path) use (&$walk, &$files, $b, $tree, $namesAt, $entry, $u32, $u16) {
	$o = $tree + $index * $entry;
	$flags = $u16($o + 4);
	$name = $index === 0 ? '' : nameAt($b, $namesAt, $u32($o));
	$full = $path === '' ? $name : "$path/$name";
	if ($flags & 2) {
		$count = $u32($o + 6);
		$first = $u32($o + 10);
		for ($i = 0; $i < $count; $i++) {
			$walk($first + $i, $full);
		}
	} else {
		$files[] = [$full, $flags, $u32($o + 10)];
	}
};
$walk(0, '');

$done = 0;
foreach ($files as [$path, $flags, $offset]) {
	if ($match !== '' && strpos(strtolower($path), $match) === false) {
		continue;
	}
	if ($names && !in_array(basename($path), $names, true)) {
		continue;
	}
	$len = $u32($data + $offset);
	$bytes = substr($b, $data + $offset + 4, $len);
	if ($flags & 1) {
		$bytes = gzuncompress(substr($bytes, 4));
		if ($bytes === false) {
			fwrite(STDERR, "could not unpack $path\n");
			continue;
		}
	} elseif ($flags & 4) {
		fwrite(STDERR, "zstd-packed (not supported): $path\n");
		continue;
	}
	if ($list) {
		$size = '';
		if (substr($bytes, 1, 3) === 'PNG') {
			$w = unpack('N', substr($bytes, 16, 4))[1];
			$h = unpack('N', substr($bytes, 20, 4))[1];
			$size = " {$w}x{$h}";
		}
		printf("%s (%d bytes%s)\n", $path, strlen($bytes), $size);
	} else {
		$target = rtrim($out, '/\\') . '/' . ($flat ? basename($path) : $path);
		if (!is_dir(dirname($target))) {
			mkdir(dirname($target), 0775, true);
		}
		file_put_contents($target, $bytes);
	}
	$done++;
}
fwrite(STDERR, sprintf("%s %d of %d files (Qt resource version %d)\n", $list ? 'listed' : 'unpacked', $done, count($files), $version));
if ($names && $done !== count($names)) {
	fwrite(STDERR, sprintf("asked for %d files, found %d\n", count($names), $done));
	exit(1);
}
