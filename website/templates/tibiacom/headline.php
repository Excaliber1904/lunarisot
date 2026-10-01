<?php
// TibiaOT: the headline font (martel.ttf) has letters only, so "Goshnar's Malice - Monsters" was drawn as
// "Goshnar s Malice Monsters" (no apostrophe, digits or dashes). Letters keep the template's font; every other
// character is drawn with a plain bold font in the same colour, so any title reads correctly.
$text = (string)($_GET['t'] ?? '');
if (mb_strlen($text) > 100) // max limit
	$text = '';

$letters = __DIR__ . DIRECTORY_SEPARATOR . 'martel.ttf';
$fallback = dirname(__DIR__, 2) . DIRECTORY_SEPARATOR . 'tools' . DIRECTORY_SEPARATOR . 'signature' . DIRECTORY_SEPARATOR . 'fonts' . DIRECTORY_SEPARATOR . 'arialbd.ttf';

// create image
$image = imagecreatetruecolor(600, 28);

// make the background transparent
imagecolortransparent($image, imagecolorallocate($image, 0, 0, 0));
$colour = imagecolorallocate($image, 240, 209, 164);

$x = 4;
foreach (preg_split('//u', $text, -1, PREG_SPLIT_NO_EMPTY) as $char) {
	$isLetter = preg_match('/^[A-Za-z ]$/', $char) === 1 || !is_file($fallback);
	$font = $isLetter ? $letters : $fallback;
	$size = $isLetter ? 18 : 14;
	$box = imagettftext($image, $size, 0, $x, 20, $colour, $font, $char);
	// the advance: the glyph's right edge, or a space's width
	$x = $char === ' ' ? $x + 7 : max($x + 3, $box[2] + ($isLetter ? 0 : 2));
}

// header mime type
header('Content-type: image/png');

// output image to browser
imagepng($image);
