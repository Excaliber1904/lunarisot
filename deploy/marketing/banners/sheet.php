<?php
/**
 * deploy/marketing/banners/sheet.php - one overview picture of every list banner, to look them over at once.
 *   php sheet.php pre|live <out.png>
 * Reads banners/png/ (render.ps1 makes them). The labels use our Marcellus SC font.
 */
declare(strict_types=1);

$v = $argv[1] ?? 'pre';
$out = $argv[2] ?? __DIR__ . "/work/overview-$v.png";
$dir = __DIR__ . '/png';
$font = dirname(__DIR__, 3) . '/website/templates/tibiacom/marcellus-sc.ttf';
$suffix = $v === 'live' ? '-live' : '';
// [file, x, y] on a 1260 x 900 sheet
$items = [
	["lunarisot-728x90$suffix.png", 20, 50], ["lunarisot-468x60$suffix.png", 20, 190], ["lunarisot-250x90$suffix.png", 520, 175],
	["lunarisot-300x250$suffix.png", 20, 320], ["lunarisot-250x250$suffix.png", 350, 320], ["lunarisot-125x125$suffix.png", 630, 320],
	["lunarisot-160x600$suffix.png", 1060, 50], ["lunarisot-x-header-1500x500$suffix.jpg", 20, 620, 0.5],
];
$sheet = imagecreatetruecolor(1260, 900);
imagefill($sheet, 0, 0, imagecolorallocate($sheet, 24, 26, 40));
$label = imagecolorallocate($sheet, 233, 200, 111);
imagettftext($sheet, 16, 0, 20, 30, $label, $font, 'LunarisOT banners: ' . ($v === 'live' ? 'from the launch' : 'before the launch'));
foreach ($items as $it) {
	[$file, $x, $y] = $it;
	$path = "$dir/$file";
	if (!is_file($path)) {
		continue;
	}
	$im = str_ends_with($file, '.jpg') ? imagecreatefromjpeg($path) : imagecreatefrompng($path);
	$w = imagesx($im);
	$h = imagesy($im);
	$s = $it[3] ?? 1;
	imagecopyresampled($sheet, $im, $x, $y + 18, 0, 0, (int)($w * $s), (int)($h * $s), $w, $h);
	imagettftext($sheet, 11, 0, $x, $y + 13, $label, $font, "{$w} x {$h}" . ($s !== 1 ? ' (shown at half size)' : '') . (is_file(preg_replace('/\.png$/', '.gif', $path)) && str_ends_with($file, '.png') ? ' + animated GIF' : ''));
}
imagepng($sheet, $out, 9);
echo "$out\n";
