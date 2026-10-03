<?php
/**
 * moonart/brand.php - the logo's small pictures from the new moon (owner, 2026-10-02, D48: "New moon everywhere"): the
 * browser-tab icons and the phone home-screen icon, written to templates/tibiacom/images/lunaris/:
 *
 *   favicon-32.png         the moon, 32 x 32
 *   favicon.ico            16, 32 and 48 px in one file (PNG inside, as every current browser reads it)
 *   apple-touch-icon.png   180 x 180, the moon on a night-blue square with a soft glow (phones put no transparency there)
 *
 * The share picture (share.png, 1200 x 630) is rendered from share.html by render.ps1.
 *
 *   tools\php\php.exe tools\moonart\brand.php <website dir>
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$web = rtrim($argv[1] ?? '', '/\\');
$moonFile = "$web/images/lunaris/moon/moon-512.png";
$out = "$web/templates/tibiacom/images/lunaris";
if ($web === '' || !is_file($moonFile) || !is_dir($out)) {
	fwrite(STDERR, "usage: brand.php <website dir> (run moon.php first)\n");
	exit(2);
}
$moon = imagecreatefrompng($moonFile);
imagesavealpha($moon, true);

/** The moon scaled to $size px on a transparent square. */
function moonAt(GdImage $moon, int $size, int $pad = 0): GdImage
{
	$img = imagecreatetruecolor($size, $size);
	imagealphablending($img, false);
	imagesavealpha($img, true);
	imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
	imagealphablending($img, true);
	imagecopyresampled($img, $moon, $pad, $pad, 0, 0, $size - 2 * $pad, $size - 2 * $pad, imagesx($moon), imagesy($moon));
	return $img;
}
function png(GdImage $img): string
{
	ob_start();
	imagepng($img, null, 9);
	return (string)ob_get_clean();
}

// the tab icons
imagepng(moonAt($moon, 32), "$out/favicon-32.png", 9);
$sizes = [16, 32, 48];
$pngs = array_map(static fn($s) => png(moonAt($moon, $s)), $sizes);
$ico = pack('vvv', 0, 1, count($sizes));
$offset = 6 + 16 * count($sizes);
foreach ($sizes as $i => $s) {
	$ico .= pack('CCCCvvVV', $s % 256, $s % 256, 0, 0, 1, 32, strlen($pngs[$i]), $offset);
	$offset += strlen($pngs[$i]);
}
file_put_contents("$out/favicon.ico", $ico . implode('', $pngs));

// the home-screen icon: night blue, lighter around the moon, the moon with a soft glow
$n = 180;
$icon = imagecreatetruecolor($n, $n);
imagealphablending($icon, true);
for ($y = 0; $y < $n; $y++) {
	for ($x = 0; $x < $n; $x++) {
		$d = min(1.0, sqrt(($x - $n / 2) ** 2 + ($y - $n / 2) ** 2) / ($n * 0.72));
		$c = [(int)(46 - 34 * $d), (int)(58 - 42 * $d), (int)(118 - 80 * $d)];
		imagesetpixel($icon, $x, $y, imagecolorallocate($icon, ...$c));
	}
}
for ($r = 80; $r >= 62; $r -= 2) {
	$a = (int)(127 - 9 * (80 - $r) / 18); // nine faint rings: a soft glow, not a white rim
	imagefilledellipse($icon, $n / 2, $n / 2, 2 * $r, 2 * $r, imagecolorallocatealpha($icon, 200, 212, 255, $a));
}
$m = moonAt($moon, 124);
imagecopy($icon, $m, (int)(($n - 124) / 2), (int)(($n - 124) / 2), 0, 0, 124, 124);
imagepng($icon, "$out/apple-touch-icon.png", 9);

foreach (['favicon-32.png', 'favicon.ico', 'apple-touch-icon.png'] as $f) {
	printf("%-22s %6.1f KB\n", $f, filesize("$out/$f") / 1024);
}
