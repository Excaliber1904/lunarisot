<?php
// server_icon_finish.php - the Discord server icon (2026-10-05): finishes one AI painting for Discord. The painting stays
// as painted; this only takes off what the model drew around it and scales it:
//   --fill-corners   paints over white "app icon" corners the model drew (each corner's white area, found by flood fill
//                    from the corner, plus 3 px for its soft edge) in the night's colour just inside it
//   --trim=N         ignores N px at every edge (a thin painted border line or frame)
//   --center=X,Y     the emblem's centre in the painting; the largest square around it inside the trimmed area is kept,
//                    so the emblem sits in the middle of Discord's circle
//   --master         also writes the kept square at full size (<name>-master.png), for the name to be added on top
// then writes <name>-1024.png and <name>-512.png (each step a 2x2 average, so the small sizes stay crisp).
//
//   tools\php\php.exe -d memory_limit=1024M tools\moonart\server_icon_finish.php <painting.png> <out dir> <name>
//       [--fill-corners] [--trim=N] [--center=X,Y] [--master]

$args = array_slice($argv, 1);
$opts = ['fill-corners' => false, 'trim' => 0, 'center' => null, 'master' => false];
$pos = [];
foreach ($args as $a) {
	if ($a === '--fill-corners') {
		$opts['fill-corners'] = true;
	} elseif ($a === '--master') {
		$opts['master'] = true;
	} elseif (preg_match('/^--trim=(\d+)$/', $a, $m)) {
		$opts['trim'] = (int) $m[1];
	} elseif (preg_match('/^--center=(\d+),(\d+)$/', $a, $m)) {
		$opts['center'] = [(int) $m[1], (int) $m[2]];
	} else {
		$pos[] = $a;
	}
}
if (count($pos) !== 3) {
	fwrite(STDERR, "usage: server_icon_finish.php <painting.png> <out dir> <name> [--fill-corners] [--trim=N] [--center=X,Y]\n");
	exit(1);
}
[$srcPath, $outDir, $name] = $pos;
$im = imagecreatefrompng($srcPath);
imagealphablending($im, false);
$w = imagesx($im);
$h = imagesy($im);

function lum(int $c): float
{
	return 0.2126 * (($c >> 16) & 255) + 0.7152 * (($c >> 8) & 255) + 0.0722 * ($c & 255);
}

if ($opts['fill-corners']) {
	foreach ([[0, 0, 1, 1], [$w - 1, 0, -1, 1], [0, $h - 1, 1, -1], [$w - 1, $h - 1, -1, -1]] as [$cx, $cy, $dx, $dy]) {
		if (lum(imagecolorat($im, $cx, $cy)) <= 150) {
			continue; // this corner is night already
		}
		// The white area: flood fill from the corner over light pixels.
		$white = [];
		$stack = [[$cx, $cy]];
		while ($stack) {
			[$x, $y] = array_pop($stack);
			if ($x < 0 || $y < 0 || $x >= $w || $y >= $h || isset($white[$y * $w + $x]) || lum(imagecolorat($im, $x, $y)) <= 150) {
				continue;
			}
			$white[$y * $w + $x] = true;
			$stack[] = [$x + 1, $y];
			$stack[] = [$x - 1, $y];
			$stack[] = [$x, $y + 1];
			$stack[] = [$x, $y - 1];
		}
		// Plus 3 px for its soft edge.
		$fill = $white;
		foreach ($white as $k => $_) {
			$x = $k % $w;
			$y = intdiv($k, $w);
			for ($ey = -3; $ey <= 3; $ey++) {
				for ($ex = -3; $ex <= 3; $ex++) {
					$nx = $x + $ex;
					$ny = $y + $ey;
					if ($nx >= 0 && $ny >= 0 && $nx < $w && $ny < $h && $ex * $ex + $ey * $ey <= 9) {
						$fill[$ny * $w + $nx] = true;
					}
				}
			}
		}
		// The night's colour just inside: the average of 16 px along the diagonal, 8 px past the filled area.
		$d = 0;
		while (isset($fill[($cy + $dy * $d) * $w + ($cx + $dx * $d)])) {
			$d++;
		}
		$r = $g = $b = 0;
		for ($i = $d + 8; $i < $d + 24; $i++) {
			$c = imagecolorat($im, $cx + $dx * $i, $cy + $dy * $i);
			$r += ($c >> 16) & 255;
			$g += ($c >> 8) & 255;
			$b += $c & 255;
		}
		$col = ((int) round($r / 16) << 16) | ((int) round($g / 16) << 8) | (int) round($b / 16);
		foreach ($fill as $k => $_) {
			imagesetpixel($im, $k % $w, intdiv($k, $w), $col);
		}
		printf("  corner %d,%d: %d px painted over in #%06x (white reached %d px along the diagonal)\n", $cx, $cy, count($fill), $col, $d);
	}
}

// The square to keep: around the emblem's centre, inside the trimmed area.
$t = $opts['trim'];
[$ex, $ey] = $opts['center'] ?? [intdiv($w, 2), intdiv($h, 2)];
$half = min($ex - $t, $ey - $t, $w - $t - $ex, $h - $t - $ey);
$side = 2 * $half;
$sq = imagecreatetruecolor($side, $side);
imagecopy($sq, $im, 0, 0, $ex - $half, $ey - $half, $side, $side);
printf("  kept %d x %d from (%d, %d)\n", $side, $side, $ex - $half, $ey - $half);

function scaled($src, int $size)
{
	$dst = imagecreatetruecolor($size, $size);
	imagecopyresampled($dst, $src, 0, 0, 0, 0, $size, $size, imagesx($src), imagesy($src));
	return $dst;
}

function downTo($src, int $size)
{
	$cur = $src;
	while (imagesx($cur) / 2 >= $size) {
		$cur = scaled($cur, intdiv(imagesx($cur), 2));
	}
	return imagesx($cur) === $size ? $cur : scaled($cur, $size);
}

if (!is_dir($outDir)) {
	mkdir($outDir, 0777, true);
}
if ($opts['master']) {
	$file = "$outDir/$name-master.png";
	imagepng($sq, $file, 6);
	printf("  %s: %d x %d, %.1f KB\n", basename($file), $side, $side, filesize($file) / 1024);
}
foreach ([1024, 512] as $size) {
	$file = "$outDir/$name-$size.png";
	imagepng(downTo($sq, $size), $file, 9);
	printf("  %s: %d x %d, %.1f KB\n", basename($file), $size, $size, filesize($file) / 1024);
}
