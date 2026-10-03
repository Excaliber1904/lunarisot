<?php
/**
 * moonart/login_finish.php - turns an AI-painted login picture (Option B, wheel and login art chat) into the Lunaris
 * Client's background: cropped to 16:9 from the middle, scaled to 2560 x 1440 (or --width), its levels adjusted
 * toward deploy/LOGIN-ART-RESEARCH.md's brightness targets, optionally our own moon put over the painted one, written
 * as a 24-bit PNG. Prints the brightness before and after (mean, pixels below 6 % and above 60 %).
 *
 *   tools\php\php.exe tools\moonart\login_finish.php <input png|jpg> <output png> [--width 2560] [--lift 0] [--gamma 1]
 *       [--gain 1] [--moon <our moon png>] [--moon-at cx,cy,r] [--moon-alpha 1] [--report]
 *     --lift     raises the blacks: out = lift + (1 - lift) * gain * in ^ gamma (each channel, 0..1)
 *     --gamma    below 1 brightens the midtones, above 1 darkens them
 *     --gain     scales the whole range before the lift (above 1 brightens)
 *     --moon     our moon (tools\moonart\moon.php, a transparent PNG with its disc at 0.4297 of the size) drawn over
 *                the painted moon, found as the largest bright disc in the upper middle unless --moon-at gives it
 *                (in output pixels); --moon-alpha mixes it with the painted one
 *     --report   only prints the input's brightness and where the painted moon is
 */

if (PHP_SAPI !== 'cli' || count($argv) < 3) {
	fwrite(STDERR, "usage: login_finish.php <input> <output png> [--width N] [--lift L] [--gamma G] [--gain K] [--moon png] [--moon-at cx,cy,r] [--moon-alpha A] [--report]\n");
	exit(2);
}
$opt = ['width' => 2560, 'lift' => 0.0, 'gamma' => 1.0, 'gain' => 1.0, 'moon' => '', 'moon-at' => '', 'moon-alpha' => 1.0, 'report' => false];
for ($i = 3; $i < count($argv); $i++) {
	$k = ltrim($argv[$i], '-');
	if ($k === 'report') {
		$opt['report'] = true;
	} elseif (array_key_exists($k, $opt) && isset($argv[$i + 1])) {
		$opt[$k] = is_float($opt[$k]) ? (float)$argv[++$i] : (is_int($opt[$k]) ? (int)$argv[++$i] : $argv[++$i]);
	}
}

$src = imagecreatefromstring((string)file_get_contents($argv[1]));
if (!$src) {
	fwrite(STDERR, "cannot read {$argv[1]}\n");
	exit(1);
}
imagepalettetotruecolor($src);
$sw = imagesx($src);
$sh = imagesy($src);
echo stats($src, 'input') . "\n";

// the painted moon: the centroid and size of the bright pixels in the upper middle (x 25-75 %, y 0-60 %)
[$mx, $my, $mr] = findMoon($src);
printf("painted moon: centre (%.0f, %.0f), radius %.0f px in the input (%.1f %%, %.1f %% of the picture)\n", $mx, $my, $mr, 100 * $mx / $sw, 100 * $my / $sh);
if ($opt['report']) {
	exit(0);
}

// crop to 16:9 from the middle, scale
$cw = $sw;
$ch = (int)round($sw * 9 / 16);
if ($ch > $sh) {
	$ch = $sh;
	$cw = (int)round($sh * 16 / 9);
}
$cx = intdiv($sw - $cw, 2);
$cy = intdiv($sh - $ch, 2);
$ow = $opt['width'];
$oh = (int)round($ow * 9 / 16);
$out = imagecreatetruecolor($ow, $oh);
imagecopyresampled($out, $src, 0, 0, $cx, $cy, $ow, $oh, $cw, $ch);
$k = $ow / $cw;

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
}

// our moon over the painted one
if ($opt['moon'] !== '') {
	if ($opt['moon-at'] !== '') {
		[$ox, $oy, $or] = array_map('floatval', explode(',', $opt['moon-at']));
	} else {
		[$ox, $oy, $or] = [($mx - $cx) * $k, ($my - $cy) * $k, $mr * $k];
	}
	$moon = imagecreatefrompng($opt['moon']);
	$size = (int)round($or / 0.4297);
	$scaled = imagecreatetruecolor($size, $size);
	imagealphablending($scaled, false);
	imagesavealpha($scaled, true);
	imagefill($scaled, 0, 0, imagecolorallocatealpha($scaled, 0, 0, 0, 127));
	imagecopyresampled($scaled, $moon, 0, 0, 0, 0, $size, $size, imagesx($moon), imagesy($moon));
	if ($opt['moon-alpha'] < 1.0) {
		// fade it: raise every pixel's transparency
		for ($y = 0; $y < $size; $y++) {
			for ($x = 0; $x < $size; $x++) {
				$c = imagecolorat($scaled, $x, $y);
				$a = ($c >> 24) & 127;
				$a = (int)round(127 - (127 - $a) * $opt['moon-alpha']);
				imagesetpixel($scaled, $x, $y, ($a << 24) | ($c & 0xFFFFFF));
			}
		}
	}
	imagealphablending($out, true);
	imagecopy($out, $scaled, (int)round($ox - $size / 2), (int)round($oy - $size / 2), 0, 0, $size, $size);
	printf("our moon: centre (%.0f, %.0f), radius %.0f px in the output\n", $ox, $oy, $or);
}

imagesavealpha($out, false);
imagepng($out, $argv[2], 9);
echo stats($out, 'output') . "\n";
printf("wrote %s: %dx%d, %.2f MB\n", $argv[2], $ow, $oh, filesize($argv[2]) / 1048576);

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
	return sprintf('%s %dx%d: mean %.1f %% (target 18-24), below 6 %%: %.1f %% (under 15), above 60 %%: %.1f %% (3-8)', $name, $w, $h, 100 * $sum / $n, 100 * $dark / $n, 100 * $light / $n);
}

/** The painted moon: centroid and radius of the pixels brighter than 80 % in x 25-75 %, y 0-60 % of the picture. */
function findMoon(GdImage $im): array
{
	$w = imagesx($im);
	$h = imagesy($im);
	$sx = 0.0;
	$sy = 0.0;
	$n = 0;
	for ($y = 0; $y < (int)($h * 0.6); $y += 2) {
		for ($x = (int)($w * 0.25); $x < (int)($w * 0.75); $x += 2) {
			$c = imagecolorat($im, $x, $y);
			$l = (0.2126 * (($c >> 16) & 255) + 0.7152 * (($c >> 8) & 255) + 0.0722 * ($c & 255)) / 255;
			if ($l > 0.8) {
				$sx += $x;
				$sy += $y;
				$n++;
			}
		}
	}
	if ($n === 0) {
		return [$w / 2, $h * 0.3, 0.0];
	}
	return [$sx / $n, $sy / $n, sqrt($n * 4 / M_PI)];
}
