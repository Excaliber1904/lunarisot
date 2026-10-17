<?php
// Cloud T4-13 (2026-10-17): the Downloads page works out a new client file's checksum once, however many visitors
// open it at that moment. Downloads::all() (website/plugins/lunaris-client/lib/Downloads.php) hashed the file (235 MB,
// a few seconds) in every request that found the cache out of date, so on the day a new client is out every view did
// it at once, and it wrote the cache in place (a reader could get half of it and hash again). Starts two PHP processes
// at the same moment on a scratch site folder; a stand-in hash_file() in the class's namespace counts the hashes and
// takes a second, as a big file does. PHP CLI only.
//   php deploy/tests/cloud_t4_downloads_hash.php [Downloads.php to test]
//   (or CLOUD_T4_DOWNLOADS=<path>); base: git show 1ce50bcf:website/plugins/lunaris-client/lib/Downloads.php

if (($argv[1] ?? '') === '--child') {
	// one visitor: [--child, Downloads.php, site folder, count file]
	[, , $source, $site, $count] = $argv;
	eval('namespace LunarisClient; function hash_file(string $algo, string $path): string { file_put_contents(' . var_export($count, true) . ', "hash\n", FILE_APPEND | LOCK_EX); sleep(1); return \hash_file($algo, $path); }');
	define('BASE', $site);
	require $source;
	$all = \LunarisClient\Downloads::all();
	echo $all['ltc']['sha256'] ?? '';
	exit(0);
}

require __DIR__ . '/cloud_t4_lib.php';

$source = cloud_t4_path(1, 'CLOUD_T4_DOWNLOADS', 'website/plugins/lunaris-client/lib/Downloads.php');
$site = sys_get_temp_dir() . '/cloud-t4-downloads-' . getmypid() . '/';
mkdir($site . 'files', 0775, true);
mkdir($site . 'system/cache', 0775, true);
$zip = $site . 'files/LunarisClient-15.11.2-windows.zip';
file_put_contents($zip, str_repeat('LunarisOT', 100000));
$count = $site . 'hashes.txt';
register_shutdown_function(static function () use ($site) {
	foreach (['files/LunarisClient-15.11.2-windows.zip', 'hashes.txt', 'system/cache/lunaris-downloads.json', 'system/cache/lunaris-downloads.lock'] as $f) {
		@unlink($site . $f);
	}
	array_map('unlink', glob($site . 'system/cache/*') ?: []);
	@rmdir($site . 'system/cache');
	@rmdir($site . 'system');
	@rmdir($site . 'files');
	@rmdir($site);
});

// two visitors at once, the first view after the new file arrived
$procs = [];
for ($i = 0; $i < 2; $i++) {
	$procs[] = proc_open([PHP_BINARY, __FILE__, '--child', $source, $site, $count], [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes[$i]);
}
$sums = [];
foreach ($procs as $i => $p) {
	$sums[] = trim(stream_get_contents($pipes[$i][1]));
	$err = trim(stream_get_contents($pipes[$i][2]));
	if ($err !== '') {
		echo $err . PHP_EOL;
	}
	proc_close($p);
}
$hashes = is_file($count) ? count(file($count)) : 0;
$expected = hash_file('sha256', $zip);
cloud_t4_check($hashes === 1, 'two visitors at once: the file is hashed once (' . $hashes . ' times)');
cloud_t4_check($sums === [$expected, $expected], 'both pages show the checksum');
$cache = json_decode((string)@file_get_contents($site . 'system/cache/lunaris-downloads.json'), true);
cloud_t4_check(($cache['LunarisClient-15.11.2-windows.zip']['sha256'] ?? '') === $expected, 'the cache holds it');

// a later view reads the cache only
$out = [];
exec(escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg(__FILE__) . ' --child ' . escapeshellarg($source) . ' ' . escapeshellarg($site) . ' ' . escapeshellarg($count), $out);
cloud_t4_check(count(file($count)) === $hashes && trim(implode('', $out)) === $expected, 'a later view does not hash again');

cloud_t4_done('cloud_t4_downloads_hash');
