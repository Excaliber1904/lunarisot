<?php
// Redraws the MyAAC stock pictures that players or admins still see (website chat 2, Part 7; deploy/PATCHES.md):
// CipSoft's tibia.com art there is replaced by our item sprites (drawn from the 15.11 client, website/images/items)
// or our own drawings, under the same file names, so every page and MyAAC's own code keep working.
//   images/news/icon_0..4.gif (32 px) and icon_0..4_small.gif (16 px): Admin > News' category icons, the same item
//       sprites as the public site's news (plugins/lunaris-site/lib/Landing.php CATEGORIES)
//   images/news/announcement.jpg (147 x 111): the default picture of a featured article (Admin > News), from our share
//       picture (the night scene, tools/moonart)
//   images/global/general/ok.gif, nok.gif (12 px): the name check on the sign-up and new-character forms
//       (tools/check_name.js), our own tick and cross
//   images/guilds/default.gif (64 px): the logo of a guild without its own, the guild sprite doubled
// Run: tools\php\php.exe tools\stock-pictures.php   (needs PHP's GD; writes only these files)
$web = dirname(__DIR__) . '/website';

function sprite(string $web, int $id)
{
	$im = imagecreatefrompng("$web/images/items/$id.png");
	if ($im === false) {
		throw new RuntimeException("item sprite $id is missing");
	}
	imagesavealpha($im, true);
	return $im;
}

/** A palette GIF with one transparent colour; pixels at least half transparent become transparent. */
function writeGif($truecolor, string $file): void
{
	$w = imagesx($truecolor);
	$h = imagesy($truecolor);
	$out = imagecreatetruecolor($w, $h);
	$key = imagecolorallocate($out, 255, 0, 255);
	imagefill($out, 0, 0, $key);
	for ($y = 0; $y < $h; $y++) {
		for ($x = 0; $x < $w; $x++) {
			$c = imagecolorat($truecolor, $x, $y);
			$a = ($c >> 24) & 0x7F; // 0 = opaque, 127 = transparent
			if ($a < 64) {
				imagesetpixel($out, $x, $y, $c & 0xFFFFFF);
			}
		}
	}
	imagetruecolortopalette($out, false, 255);
	$t = imagecolorclosest($out, 255, 0, 255);
	imagecolortransparent($out, $t);
	imagegif($out, $file) || throw new RuntimeException("could not write $file");
	echo "wrote $file\n";
}

function scaled($src, int $size, bool $pixelated)
{
	$dst = imagecreatetruecolor($size, $size);
	imagealphablending($dst, false);
	imagesavealpha($dst, true);
	imagefill($dst, 0, 0, imagecolorallocatealpha($dst, 0, 0, 0, 127));
	if ($pixelated) {
		$w = imagesx($src);
		$f = intdiv($size, $w);
		for ($y = 0; $y < imagesy($src); $y++) {
			for ($x = 0; $x < $w; $x++) {
				$c = imagecolorat($src, $x, $y);
				imagefilledrectangle($dst, $x * $f, $y * $f, $x * $f + $f - 1, $y * $f + $f - 1, $c);
			}
		}
	} else {
		imagecopyresampled($dst, $src, 0, 0, 0, 0, $size, $size, imagesx($src), imagesy($src));
	}
	return $dst;
}

// news categories: icon_id 0-4 = categories 1-5 (General, Community, Updates, Events, Technical)
foreach ([2820, 4100, 7994, 6578, 8775] as $iconId => $sprite) {
	$im = sprite($web, $sprite);
	writeGif($im, "$web/images/news/icon_$iconId.gif");
	writeGif(scaled($im, 16, false), "$web/images/news/icon_{$iconId}_small.gif");
}

// the featured article's default picture: the share picture's middle (the moon and the castle), 147 x 111
$share = imagecreatefrompng("$web/templates/tibiacom/images/lunaris/share.png");
$sw = imagesx($share);
$sh = imagesy($share);
$cropH = $sh;
$cropW = (int)round($cropH * 147 / 111);
$x0 = (int)max(0, ($sw - $cropW) / 2);
$jpg = imagecreatetruecolor(147, 111);
imagecopyresampled($jpg, $share, 0, 0, $x0, 0, 147, 111, $cropW, $cropH);
imagejpeg($jpg, "$web/images/news/announcement.jpg", 88) || throw new RuntimeException('announcement.jpg');
echo "wrote $web/images/news/announcement.jpg\n";

// the name check's tick and cross, 12 px, in the site's green and red (lunaris.css --lx-good, --lx-bad)
foreach (['ok' => [46, 125, 50], 'nok' => [179, 38, 30]] as $name => [$r, $g, $b]) {
	$big = imagecreatetruecolor(48, 48); // drawn 4x, then scaled down for smooth edges
	imagealphablending($big, true);
	imagesavealpha($big, true);
	imagefill($big, 0, 0, imagecolorallocatealpha($big, 0, 0, 0, 127));
	$col = imagecolorallocate($big, $r, $g, $b);
	imagefilledellipse($big, 24, 24, 46, 46, $col);
	$white = imagecolorallocate($big, 255, 255, 255);
	imagesetthickness($big, 6);
	if ($name === 'ok') {
		imageline($big, 13, 25, 21, 33, $white);
		imageline($big, 21, 33, 35, 15, $white);
	} else {
		imageline($big, 15, 15, 33, 33, $white);
		imageline($big, 33, 15, 15, 33, $white);
	}
	writeGif(scaled($big, 12, false), "$web/images/global/general/$name.gif");
}

// a guild without its own logo: the guild sprite (3422, as on the Guilds page) doubled to 64 px, pixel for pixel
writeGif(scaled(sprite($web, 3422), 64, true), "$web/images/guilds/default.gif");
