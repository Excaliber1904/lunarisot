<?php
/**
 * moonart/client_icons.php - the Lunaris Client's icons from the website's moon (wheel and login art chat, D52; they
 * replace deploy/ltc/make-placeholder-art.ps1's drawn placeholder moon):
 *   - the window icon, deploy/ltc/client/data/images/clienticon.png (256 x 256);
 *   - the Android launcher icons, deploy/ltc/android/res/mipmap-<density>/ (build-ltc.ps1 -Android puts them in the
 *     APK): ic_launcher.png and ic_launcher_round.png (48 dp) for phones before Android 8, and
 *     ic_launcher_foreground.png (108 dp), the moon alone inside the 66 dp safe circle of Android 8+'s adaptive icon,
 *     whose background is #0e122c (set in build-ltc.ps1).
 * The round icons: our moon with a soft glow on a navy disc that is lighter in the middle, a thin gold ring.
 *
 *   tools\php\php.exe tools\moonart\client_icons.php [<moon png>]
 *     <moon png> defaults to website\images\lunaris\moon\moon-1024.png (moon.php: transparent, the disc at 0.4297 of
 *     the size)
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$root = dirname(__DIR__, 2);
$moonFile = $argv[1] ?? "$root/website/images/lunaris/moon/moon-1024.png";
$moon = imagecreatefrompng($moonFile);
if (!$moon) {
	fwrite(STDERR, "cannot read $moonFile\n");
	exit(1);
}

/** A transparent square canvas. */
function canvas(int $s): GdImage
{
	$im = imagecreatetruecolor($s, $s);
	imagealphablending($im, false);
	imagesavealpha($im, true);
	imagefill($im, 0, 0, imagecolorallocatealpha($im, 0, 0, 0, 127));
	imagealphablending($im, true);
	return $im;
}

/** The moon picture scaled so its disc has radius $r, halving first so small sizes stay clean. */
function moonAt(GdImage $moon, float $r): GdImage
{
	$size = (int)round($r / 0.4297);
	$src = $moon;
	while (imagesx($src) >= $size * 4) {
		$half = canvas(intdiv(imagesx($src), 2));
		imagealphablending($half, false);
		imagecopyresampled($half, $src, 0, 0, 0, 0, imagesx($half), imagesy($half), imagesx($src), imagesy($src));
		$src = $half;
	}
	$out = canvas($size);
	imagealphablending($out, false);
	imagecopyresampled($out, $src, 0, 0, 0, 0, $size, $size, imagesx($src), imagesy($src));
	return $out;
}

/** A soft glow of $rgb around (cx, cy): rings fading from radius $r0 out to $r1. */
function glowRing(GdImage $im, float $cx, float $cy, float $r0, float $r1, array $rgb, float $strength): void
{
	$steps = max(4, (int)(($r1 - $r0) * 1.5));
	for ($i = $steps; $i >= 0; $i--) {
		$t = $i / $steps;
		$r = $r0 + ($r1 - $r0) * $t;
		$a = (int)round(127 - 127 * $strength * (1 - $t) * (1 - $t) / $steps * 6);
		$a = max(0, min(127, $a));
		$c = imagecolorallocatealpha($im, $rgb[0], $rgb[1], $rgb[2], $a);
		imagefilledellipse($im, (int)round($cx), (int)round($cy), (int)round(2 * $r), (int)round(2 * $r), $c);
	}
}

/** The round icon at size $s: the navy disc, lighter in the middle, a thin gold ring, the moon with its glow. */
function roundIcon(GdImage $moon, int $s): GdImage
{
	// drawn at 4x and scaled down, for smooth edges
	$k = 4;
	$big = canvas($s * $k);
	$c = $s * $k / 2;
	$R = $s * $k * 0.48;
	for ($i = 0; $i <= 40; $i++) {
		$t = $i / 40;
		$r = $R * (1 - $t);
		$col = imagecolorallocate($big, (int)(10 + 18 * $t), (int)(13 + 20 * $t), (int)(38 + 42 * $t));
		imagefilledellipse($big, (int)$c, (int)$c, (int)round(2 * $r), (int)round(2 * $r), $col);
	}
	imagesetthickness($big, max(2, (int)round($s * $k * 0.024)));
	imageellipse($big, (int)$c, (int)$c, (int)round(2 * $R - $s * $k * 0.03), (int)round(2 * $R - $s * $k * 0.03), imagecolorallocatealpha($big, 196, 160, 86, 18));
	$mr = $s * $k * 0.30;
	glowRing($big, $c, $c, $mr, $mr * 1.38, [205, 218, 255], 0.7);
	$m = moonAt($moon, $mr);
	imagecopy($big, $m, (int)round($c - imagesx($m) / 2), (int)round($c - imagesy($m) / 2), 0, 0, imagesx($m), imagesy($m));
	$out = canvas($s);
	imagealphablending($out, false);
	imagecopyresampled($out, $big, 0, 0, 0, 0, $s, $s, $s * $k, $s * $k);
	return $out;
}

/** The adaptive icon's foreground at size $s (108 dp): the moon and its glow inside the 66 dp safe circle. */
function foregroundIcon(GdImage $moon, int $s): GdImage
{
	$k = 4;
	$big = canvas($s * $k);
	$c = $s * $k / 2;
	$mr = $s * $k * 0.215;
	glowRing($big, $c, $c, $mr, $mr * 1.36, [205, 218, 255], 0.7);
	$m = moonAt($moon, $mr);
	imagecopy($big, $m, (int)round($c - imagesx($m) / 2), (int)round($c - imagesy($m) / 2), 0, 0, imagesx($m), imagesy($m));
	$out = canvas($s);
	imagealphablending($out, false);
	imagecopyresampled($out, $big, 0, 0, 0, 0, $s, $s, $s * $k, $s * $k);
	return $out;
}

$written = [];
$icon = roundIcon($moon, 256);
imagepng($icon, $f = "$root/deploy/ltc/client/data/images/clienticon.png", 9);
$written[] = $f;
foreach (['mdpi' => 1.0, 'hdpi' => 1.5, 'xhdpi' => 2.0, 'xxhdpi' => 3.0, 'xxxhdpi' => 4.0] as $density => $scale) {
	$dir = "$root/deploy/ltc/android/res/mipmap-$density";
	if (!is_dir($dir)) {
		mkdir($dir, 0777, true);
	}
	$s = (int)round(48 * $scale);
	$round = roundIcon($moon, $s);
	imagepng($round, $f = "$dir/ic_launcher.png", 9);
	$written[] = $f;
	imagepng($round, $f = "$dir/ic_launcher_round.png", 9);
	$written[] = $f;
	imagepng(foregroundIcon($moon, (int)round(108 * $scale)), $f = "$dir/ic_launcher_foreground.png", 9);
	$written[] = $f;
}
foreach ($written as $f) {
	printf("%-70s %6d bytes\n", str_replace($root . '/', '', str_replace('\\', '/', $f)), filesize($f));
}
