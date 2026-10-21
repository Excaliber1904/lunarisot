<?php
// Cloud T4-03 (2026-10-17): the outfit pictures keep being drawn when their folder is full. Outfit::draw()
// (website/plugins/lunaris-site/lib/Outfit.php) refused to draw once images/outfits/ held MAX_FILES (50,000) pictures,
// and nothing ever removed one: the looks players wear and anyone asking /outfit for made-up colours filled it, and
// from then on no new look was drawn anywhere on the site (a blank picture on every page). Runs the real draw() on a
// scratch site folder in the system's temp folder, with a stand-in for the drawing tool (tools/creatureimages): no
// web server, no client files.
//   php deploy/tests/cloud_t4_outfit_full.php [Outfit.php to test]
//   (or CLOUD_T4_OUTFIT=<path>); base: git show 1ce50bcf:website/plugins/lunaris-site/lib/Outfit.php

require __DIR__ . '/cloud_t4_lib.php';

$source = cloud_t4_path(1, 'CLOUD_T4_OUTFIT', 'website/plugins/lunaris-site/lib/Outfit.php');

$site = sys_get_temp_dir() . '/cloud-t4-outfit-' . getmypid() . '/';
$remove = static function (string $dir) use (&$remove): void {
	foreach (is_dir($dir) ? new FilesystemIterator($dir, FilesystemIterator::SKIP_DOTS) : [] as $f) {
		$f->isDir() && !$f->isLink() ? $remove($f->getPathname()) : unlink($f->getPathname());
	}
	is_dir($dir) && rmdir($dir);
};
register_shutdown_function(static fn() => $remove($site));
foreach (['images/outfits', 'system/cache', 'tool/assets'] as $d) {
	mkdir($site . $d, 0775, true);
}

// the drawing tool's stand-in: reads the jobs (JSON) on stdin and writes each job's file into the folder it is given,
// as tools/creatureimages does ([tool, assets, '-', folder])
file_put_contents($site . 'tool/assets/catalog-content.json', '{}');
file_put_contents($site . 'tool/draw.php', '<?php foreach (json_decode(stream_get_contents(STDIN), true) as $job) { file_put_contents($argv[3] . $job["file"], "GIF89a"); }');
if (PHP_OS_FAMILY === 'Windows') {
	$tool = $site . 'tool/draw.cmd';
	file_put_contents($tool, '@"' . PHP_BINARY . '" "%~dp0draw.php" %*' . "\r\n");
} else {
	$tool = $site . 'tool/draw.sh';
	file_put_contents($tool, "#!/bin/sh\nexec '" . PHP_BINARY . "' \"\$(dirname \"\$0\")/draw.php\" \"\$@\"\n");
	chmod($tool, 0755);
}

define('BASE', $site);
define('BASE_DIR', '');
$config = ['lunaris_outfit_tool' => $tool, 'lunaris_outfit_assets' => $site . 'tool/assets'];
// a copy of the file with its cap swapped for 5,000 (the owner, 2026-10-20: 50,000 files took 13 s on NTFS, in a suite
// the gate runs before every commit); the code and the checks are the file's own
$code = (string)file_get_contents($source);
$real = preg_match('/const MAX_FILES = (\d+);/', $code, $m) ? (int)$m[1] : 0;
cloud_t4_check($real > 5000, 'the real cap is ' . $real . ' pictures; the test uses a copy with 5000');
file_put_contents($site . 'Outfit.php', preg_replace('/const MAX_FILES = \d+;/', 'const MAX_FILES = 5000;', $code, 1));
require $site . 'Outfit.php';
$draw = new ReflectionMethod(\LunarisSite\Outfit::class, 'draw');
$draw->setAccessible(true);
$max = (new ReflectionClassConstant(\LunarisSite\Outfit::class, 'MAX_FILES'))->getValue();
$count = static fn(): int => iterator_count(new FilesystemIterator($site . 'images/outfits', FilesystemIterator::SKIP_DOTS));

// 1. a look drawn into an empty folder (the stand-in works)
$draw->invoke(null, [128, 0, 78, 69, 58, 76], false);
cloud_t4_check(is_file($site . \LunarisSite\Outfit::file([128, 0, 78, 69, 58, 76])), 'a new look is drawn (the stand-in tool works)');

// 2. the folder full: MAX_FILES pictures, the older ones made a day before
$old = time() - 86400;
for ($i = $count(); $i < $max; $i++) {
	$file = $site . 'images/outfits/' . (1000 + $i % 9000) . '-' . intdiv($i, 9000) . '-1-1-1-1.gif';
	file_put_contents($file, 'GIF89a');
	touch($file, $old + $i);
}
cloud_t4_check($count() === $max, 'the folder holds ' . $max . ' pictures');
$newest = $site . 'images/outfits/' . (1000 + ($max - 1) % 9000) . '-' . intdiv($max - 1, 9000) . '-1-1-1-1.gif';

// 3. a new character's look: drawn although the folder is full
$draw->invoke(null, [131, 3, 95, 113, 39, 0], false);
cloud_t4_check(is_file($site . \LunarisSite\Outfit::file([131, 3, 95, 113, 39, 0])), 'with the folder full, a new look is still drawn');
cloud_t4_check($count() <= $max, 'the folder stays at most ' . $max . ' pictures (now ' . $count() . ')');
cloud_t4_check(is_file($newest) && is_file($site . \LunarisSite\Outfit::file([128, 0, 78, 69, 58, 76])), 'the newest pictures stay; the oldest made room');

cloud_t4_done('cloud_t4_outfit_full');
