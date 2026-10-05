<?php
// avatar_finish.php - the Discord admin picture (2026-10-05): scales the AI painting to the sizes Discord takes and
// draws a check sheet of the circle crop at the sizes Discord shows (profile 128/80, chat 40, member list 32) on its
// dark and light themes.
//
//   tools\php\php.exe tools\moonart\avatar_finish.php <painting.png> <out dir> <sheet.png>
//
// The painting stays as painted; only scaled.

[, $srcPath, $outDir, $sheetPath] = $argv + [null, null, null, null];
if (!$srcPath || !$outDir || !$sheetPath) {
	fwrite(STDERR, "usage: avatar_finish.php <painting.png> <out dir> <sheet.png>\n");
	exit(1);
}
$src = imagecreatefrompng($srcPath);
$w = imagesx($src);
if ($w !== imagesy($src)) {
	fwrite(STDERR, "the painting is not square\n");
	exit(1);
}

function scaled($src, int $size)
{
	$dst = imagecreatetruecolor($size, $size);
	imagecopyresampled($dst, $src, 0, 0, 0, 0, $size, $size, imagesx($src), imagesy($src));
	return $dst;
}

// Halves step by step (each step a 2x2 average) so the small sizes stay crisp, then one last resample.
function downTo($src, int $size)
{
	$cur = $src;
	while (imagesx($cur) / 2 >= $size) {
		$cur = scaled($cur, intdiv(imagesx($cur), 2));
	}
	return imagesx($cur) === $size ? $cur : scaled($cur, $size);
}

// The picture as Discord shows it: a circle, cut with 4x supersampling for a smooth edge.
function circled($src, int $size, array $bg)
{
	$ss = 4;
	$big = $size * $ss;
	$pic = downTo($src, $size);
	$out = imagecreatetruecolor($size, $size);
	$r2 = ($big / 2) ** 2;
	for ($y = 0; $y < $size; $y++) {
		for ($x = 0; $x < $size; $x++) {
			$in = 0;
			for ($sy = 0; $sy < $ss; $sy++) {
				for ($sx = 0; $sx < $ss; $sx++) {
					$dx = $x * $ss + $sx + 0.5 - $big / 2;
					$dy = $y * $ss + $sy + 0.5 - $big / 2;
					if ($dx * $dx + $dy * $dy <= $r2) {
						$in++;
					}
				}
			}
			$a = $in / ($ss * $ss);
			$c = imagecolorat($pic, $x, $y);
			$r = (int) round((($c >> 16) & 255) * $a + $bg[0] * (1 - $a));
			$g = (int) round((($c >> 8) & 255) * $a + $bg[1] * (1 - $a));
			$b = (int) round(($c & 255) * $a + $bg[2] * (1 - $a));
			imagesetpixel($out, $x, $y, ($r << 16) | ($g << 8) | $b);
		}
	}
	return $out;
}

if (!is_dir($outDir)) {
	mkdir($outDir, 0777, true);
}
foreach ([1024, 512] as $size) {
	$file = "$outDir/lunarisot-admin-avatar-$size.png";
	imagepng(downTo($src, $size), $file, 9);
	printf("%s: %d x %d, %.1f KB\n", basename($file), $size, $size, filesize($file) / 1024);
}

// Check sheet: one row per Discord theme, the circle at 512 (preview), 128, 80, 40 and 32 px.
$themes = ['dark' => [49, 51, 56], 'light' => [255, 255, 255]];
$sizes = [512, 128, 80, 40, 32];
$pad = 32;
$rowH = 512 + 2 * $pad;
$sheetW = $pad + array_sum($sizes) + $pad * count($sizes);
$sheet = imagecreatetruecolor($sheetW, $rowH * count($themes));
$row = 0;
foreach ($themes as $bg) {
	imagefilledrectangle($sheet, 0, $row * $rowH, $sheetW - 1, ($row + 1) * $rowH - 1, ($bg[0] << 16) | ($bg[1] << 8) | $bg[2]);
	$x = $pad;
	foreach ($sizes as $size) {
		$c = circled($src, $size, $bg);
		imagecopy($sheet, $c, $x, $row * $rowH + intdiv($rowH - $size, 2), 0, 0, $size, $size);
		$x += $size + $pad;
	}
	$row++;
}
imagepng($sheet, $sheetPath, 6);
printf("%s: %d x %d\n", basename($sheetPath), imagesx($sheet), imagesy($sheet));
