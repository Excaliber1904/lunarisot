<?php
/**
 * moonart/scene_finish.php - turns an AI-painted night scene (website background chat, 2026-10-03; sources in
 * website/images/lunaris/scene/SOURCES.txt) into the website's painted background: the whole painting scaled to the
 * scene's frame (2560 x 1440; the model's 5504 x 3072 maps onto the whole frame, checked by edge correlation against
 * our reference picture), optional levels, written as WebP under a size budget, plus a phone file: the frame's left part only (phones show the castle's side,
 * lunaris.css), at the same sharpness. Prints the brightness before and after and the file sizes.
 *
 * A moon the model painted stays in the picture: lunaris.css puts our own moon (a live layer) exactly over it, a little
 * larger. Painting it out with the sky around it was tried and left streaks (the clouds in front of it were lost).
 *
 *   tools\php\php.exe -d memory_limit=3G tools\moonart\scene_finish.php <input png|jpg> <output dir> [--name painted]
 *       [--width 2560] [--phone-width 1600] [--max-kb 480] [--phone-max-kb 320] [--quality 86]
 *       [--gain 1] [--gamma 1] [--lift 0] [--seam x,y0,y1] [--seam-width 80] [--png <full-size png copy>]
 *     --gain/--gamma/--lift  levels on every channel: out = lift + (1 - lift) * min(1, gain * in ^ gamma)
 *     --seam                 blends a straight vertical seam the model left: x = the first column right of it (the
 *                            one left of x may hold half the step), rows y0-y1 (output pixels)
 *     --max-kb               the WebP quality starts at --quality and steps down by 2 until the file fits
 */

if (PHP_SAPI !== 'cli' || count($argv) < 3) {
	fwrite(STDERR, "usage: scene_finish.php <input> <output dir> [--name N] [--width W] [--phone-width P] [--max-kb K] [--phone-max-kb K] [--quality Q] [--gain G] [--gamma G] [--lift L] [--seam x,y0,y1] [--png file]\n");
	exit(2);
}
$opt = ['name' => 'painted', 'width' => 2560, 'phone-width' => 1600, 'max-kb' => 480, 'phone-max-kb' => 320, 'quality' => 86,
	'gain' => 1.0, 'gamma' => 1.0, 'lift' => 0.0, 'png' => '', 'seam' => '', 'seam-width' => 80];
for ($i = 3; $i < count($argv); $i++) {
	$k = ltrim($argv[$i], '-');
	if (array_key_exists($k, $opt) && isset($argv[$i + 1])) {
		$opt[$k] = is_float($opt[$k]) ? (float)$argv[++$i] : (is_int($opt[$k]) ? (int)$argv[++$i] : $argv[++$i]);
	}
}
$dir = rtrim($argv[2], '/\\');
if (!is_dir($dir)) {
	fwrite(STDERR, "no such directory: $dir\n");
	exit(2);
}

$src = imagecreatefromstring((string)file_get_contents($argv[1]));
if (!$src) {
	fwrite(STDERR, "cannot read {$argv[1]}\n");
	exit(1);
}
imagepalettetotruecolor($src);
printf("input %dx%d\n", imagesx($src), imagesy($src));

// the whole painting onto the frame (area-averaged downscale)
$ow = $opt['width'];
$oh = (int)round($ow * 9 / 16);
$out = imagecreatetruecolor($ow, $oh);
imagecopyresampled($out, $src, 0, 0, 0, 0, $ow, $oh, imagesx($src), imagesy($src));
imagedestroy($src);
echo stats($out, 'scaled') . "\n";

// levels: one table for all three channels
if ($opt['lift'] != 0.0 || $opt['gamma'] != 1.0 || $opt['gain'] != 1.0) {
	$lut = [];
	for ($v = 0; $v < 256; $v++) {
		$x = min(1.0, $opt['gain'] * pow($v / 255, $opt['gamma']));
		$lut[$v] = (int)round(255 * ($opt['lift'] + (1 - $opt['lift']) * $x));
	}
	for ($y = 0; $y < $oh; $y++) {
		for ($x = 0; $x < $ow; $x++) {
			$c = imagecolorat($out, $x, $y);
			imagesetpixel($out, $x, $y, ($lut[($c >> 16) & 255] << 16) | ($lut[($c >> 8) & 255] << 8) | $lut[$c & 255]);
		}
	}
	echo stats($out, 'levels') . "\n";
}

// a straight vertical seam the model left (its tiles): per row, the step between the columns just left and right of
// x (stars left out) is spread into a smooth ramp over --seam-width px each side; the texture stays (an offset only)
if ($opt['seam'] !== '') {
	[$sx, $y0, $y1] = array_map('intval', explode(',', $opt['seam']));
	$sw = $opt['seam-width'];
	$side = static function (int $y, int $from, int $to) use ($out): array {
		$sum = [0, 0, 0];
		$n = 0;
		for ($x = $from; $x <= $to; $x++) {
			$c = imagecolorat($out, $x, $y);
			$p = [($c >> 16) & 255, ($c >> 8) & 255, $c & 255];
			if (max($p) > 90) {
				continue; // a star
			}
			for ($k = 0; $k < 3; $k++) {
				$sum[$k] += $p[$k];
			}
			$n++;
		}
		return $n ? [$sum[0] / $n, $sum[1] / $n, $sum[2] / $n] : [0, 0, 0];
	};
	$steps = [];
	for ($y = $y0; $y <= $y1; $y++) {
		$l = $side($y, $sx - 9, $sx - 2);
		$r = $side($y, $sx + 1, $sx + 7);
		$steps[$y] = [$l[0] - $r[0], $l[1] - $r[1], $l[2] - $r[2]];
	}
	$max = 0.0;
	for ($y = $y0; $y <= $y1; $y++) {
		// the step smoothed over 5 rows
		$d = [0, 0, 0];
		$n = 0;
		for ($j = max($y0, $y - 2); $j <= min($y1, $y + 2); $j++, $n++) {
			for ($k = 0; $k < 3; $k++) {
				$d[$k] += $steps[$j][$k];
			}
		}
		for ($k = 0; $k < 3; $k++) {
			$d[$k] /= $n;
		}
		$max = max($max, abs(0.2126 * $d[0] + 0.7152 * $d[1] + 0.0722 * $d[2]));
		for ($x = max(0, $sx - $sw); $x < min($ow, $sx + $sw); $x++) {
			// left of the seam: minus half the step at the seam, fading out; right: plus half, fading out
			$t = $x < $sx ? ($sx - 1 - $x) / $sw : ($x - $sx) / $sw;
			$w = 0.5 * (1 - $t * $t * (3 - 2 * $t)) * ($x < $sx ? -1 : 1);
			$c = imagecolorat($out, $x, $y);
			$p = [($c >> 16) & 255, ($c >> 8) & 255, $c & 255];
			for ($k = 0; $k < 3; $k++) {
				$p[$k] = max(0, min(255, (int)round($p[$k] + $w * $d[$k])));
			}
			imagesetpixel($out, $x, $y, ($p[0] << 16) | ($p[1] << 8) | $p[2]);
		}
		// the column just left of x held half the step: it takes the mean of its new neighbours
		$a = imagecolorat($out, $sx - 2, $y);
		$b = imagecolorat($out, $sx, $y);
		$m = 0;
		foreach ([16, 8, 0] as $sh) {
			$m |= (int)round(((($a >> $sh) & 255) + (($b >> $sh) & 255)) / 2) << $sh;
		}
		imagesetpixel($out, $sx - 1, $y, $m);
	}
	printf("seam at x %d, rows %d-%d blended over %d px each side (largest step %.1f of 255)\n", $sx, $y0, $y1, $sw, $max);
}

if ($opt['png'] !== '') {
	imagepng($out, $opt['png'], 6);
	printf("wrote %s\n", $opt['png']);
}

$main = "$dir/{$opt['name']}.webp";
$q = webpUnder($out, $main, $opt['quality'], $opt['max-kb']);
printf("wrote %s: %dx%d, quality %d, %.1f KB\n", $main, $ow, $oh, $q, filesize($main) / 1024);

// phones: the frame's left part at full sharpness (lunaris.css shows at most about the left 55 % there)
$pw = min($ow, $opt['phone-width']);
$phone = imagecreatetruecolor($pw, $oh);
imagecopy($phone, $out, 0, 0, 0, 0, $pw, $oh);
$pfile = "$dir/{$opt['name']}-phone.webp";
$q = webpUnder($phone, $pfile, $opt['quality'], $opt['phone-max-kb']);
printf("wrote %s: %dx%d, quality %d, %.1f KB\n", $pfile, $pw, $oh, $q, filesize($pfile) / 1024);

/** WebP at the highest quality (from $start, steps of 2, at least 50) that fits $maxKb; returns the quality used. */
function webpUnder(GdImage $im, string $file, int $start, int $maxKb): int
{
	for ($q = $start; $q >= 50; $q -= 2) {
		imagewebp($im, $file, $q);
		clearstatcache(true, $file);
		if (filesize($file) <= $maxKb * 1024) {
			return $q;
		}
	}
	return 50;
}

/** Brightness: mean luminance, pixels below 6 % and above 60 % (every 2nd pixel; Rec. 709 weights on sRGB values). */
function stats(GdImage $im, string $name): string
{
	$w = imagesx($im);
	$h = imagesy($im);
	$n = 0;
	$sum = 0.0;
	$dark = 0;
	$light = 0;
	for ($y = 0; $y < $h; $y += 2) {
		for ($x = 0; $x < $w; $x += 2) {
			$c = imagecolorat($im, $x, $y);
			$l = (0.2126 * (($c >> 16) & 255) + 0.7152 * (($c >> 8) & 255) + 0.0722 * ($c & 255)) / 255;
			$sum += $l;
			$n++;
			$dark += $l < 0.06 ? 1 : 0;
			$light += $l > 0.60 ? 1 : 0;
		}
	}
	return sprintf('%s %dx%d: mean %.1f %%, below 6 %%: %.1f %%, above 60 %%: %.1f %%', $name, $w, $h, 100 * $sum / $n, 100 * $dark / $n, 100 * $light / $n);
}
