<?php
// TibiaOT: a page headline as a picture, drawn with Uncial Antiqua (uncial-antiqua.ttf, SIL Open Font License 1.1,
// Astigmatic; licence in uncial-antiqua-OFL.txt). Since the Phase 5 theme the template writes its titles as HTML text in
// the same font (index.php, lunaris.css); this stays for anything that still links a headline picture. The template's own martel.ttf was Scriptorium Fonts' 1998 "Martel" with no
// licence to share it, and it had letters only, so digits and punctuation needed a second font (Monotype's Arial Bold,
// also not ours to share). Uncial Antiqua has the same uncial look and every character a title uses.
$text = (string)($_GET['t'] ?? '');
if (mb_strlen($text) > 100) // max limit
	$text = '';

$font = __DIR__ . DIRECTORY_SEPARATOR . 'uncial-antiqua.ttf';

// create image
$image = imagecreatetruecolor(600, 28);

// make the background transparent
imagecolortransparent($image, imagecolorallocate($image, 0, 0, 0));
$colour = imagecolorallocate($image, 240, 209, 164);

imagettftext($image, 14, 0, 4, 20, $colour, $font, $text);

// header mime type
header('Content-type: image/png');

// output image to browser
imagepng($image);
