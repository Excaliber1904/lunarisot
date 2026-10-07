<?php
// Cuts the four views out of a concept sheet (flat background) and makes small pixel versions of each: an area-average
// downscale to a target height, then the brief's palette and CipSoft's outline. Our own pipeline step (no AI): the
// south view becomes the reference sprite for the pixel drafts (PixelLab rotates a south-facing sprite).
//   tools\php\php.exe deploy\assets\drafts\antirra-grayhound\cut_concept.php concept-1.png 96 60
$dir = __DIR__;
$src = imagecreatefrompng($dir . '/' . ($argv[1] ?? 'concept-1.png'));
$heights = array_map('intval', array_slice($argv, 2)) ?: [96, 60];
$W = imagesx($src); $H = imagesy($src);
$bgc = imagecolorat($src, 5, 5);
$br = ($bgc >> 16) & 255; $bgG = ($bgc >> 8) & 255; $bb = $bgc & 255;
$isBg = function ($c) use ($br, $bgG, $bb) {
	$r = ($c >> 16) & 255; $g = ($c >> 8) & 255; $b = $c & 255;
	return abs($r - $br) + abs($g - $bgG) + abs($b - $bb) < 36;
};
// the ground line: the long dark horizontal line under the figures
$groundY = $H;
for ($y = $H - 1; $y > $H / 2; $y--) {
	$dark = 0;
	for ($x = 0; $x < $W; $x += 4) { $c = imagecolorat($src, $x, $y); if ((($c >> 16) & 255) < 40 && (($c >> 8) & 255) < 40) $dark++; }
	if ($dark > $W / 8) { $groundY = $y; break; }
}
// columns with figure pixels above the ground line
$col = [];
for ($x = 0; $x < $W; $x++) {
	$col[$x] = false;
	// (well above the ground line: the line is a few pixels thick and not perfectly level)
	for ($y = 0; $y < $groundY - 14; $y += 2) if (!$isBg(imagecolorat($src, $x, $y))) { $col[$x] = true; break; }
}
$segs = []; $start = -1;
for ($x = 0; $x <= $W; $x++) {
	$on = $x < $W && $col[$x];
	if ($on && $start < 0) $start = $x;
	if (!$on && $start >= 0) { if ($x - $start > 40) $segs[] = [$start, $x - 1]; $start = -1; }
}
echo "ground line y=$groundY, " . count($segs) . " figures\n";
$palette = ['0b0908', 'efe3c8', 'cdbb94', '9a8662', '5e4f38', 'c9c6bd', '9a968c', '6d6a62', '43413c', 'a84a36', '7a2e22', '4f1b15', '2c0f0c',
	'c08a4a', '8c5e2c', '5a3a1a', 'e6fff8', '9ff0dc', '4fbfaa', '23766a', 'bfe6ef', '6aa9bd', '2e5a6e'];
$pal = array_map(fn($h) => [hexdec(substr($h, 0, 2)), hexdec(substr($h, 2, 2)), hexdec(substr($h, 4, 2))], $palette);
$nearest = function ($r, $g, $b) use ($pal) {
	$best = 0; $bd = PHP_INT_MAX;
	foreach ($pal as $i => [$pr, $pg, $pb]) { $d = 2 * ($pr - $r) ** 2 + 4 * ($pg - $g) ** 2 + 3 * ($pb - $b) ** 2; if ($d < $bd) { $bd = $d; $best = $i; } }
	return $pal[$best];
};
$names = ['south', 'south-east', 'east', 'north'];
foreach ($segs as $i => [$x0, $x1]) {
	$y0 = $groundY;
	for ($y = 0; $y < $groundY; $y++) { for ($x = $x0; $x <= $x1; $x += 2) if (!$isBg(imagecolorat($src, $x, $y))) { $y0 = $y; break 2; } }
	$cw = $x1 - $x0 + 1; $ch = $groundY - $y0;
	foreach ($heights as $th) {
		$tw = max(1, (int) round($cw * $th / $ch));
		$out = imagecreatetruecolor($tw, $th);
		imagealphablending($out, false); imagesavealpha($out, true);
		imagefill($out, 0, 0, imagecolorallocatealpha($out, 0, 0, 0, 127));
		$opaque = [];
		for ($ty = 0; $ty < $th; $ty++) for ($tx = 0; $tx < $tw; $tx++) {
			// area average over the source block; a pixel is drawn when most of its block is figure
			$sx0 = $x0 + (int) floor($tx * $cw / $tw); $sx1 = $x0 + max((int) floor(($tx + 1) * $cw / $tw), $sx0 - $x0 + 1) - 1;
			$sy0 = $y0 + (int) floor($ty * $ch / $th); $sy1 = $y0 + max((int) floor(($ty + 1) * $ch / $th), $sy0 - $y0 + 1) - 1;
			$n = 0; $f = 0; $sr = 0; $sg = 0; $sb = 0;
			for ($sy = $sy0; $sy <= $sy1; $sy++) for ($sx = $sx0; $sx <= $sx1; $sx++) {
				$c = imagecolorat($src, $sx, $sy); $n++;
				if ($isBg($c)) continue;
				$f++; $sr += ($c >> 16) & 255; $sg += ($c >> 8) & 255; $sb += $c & 255;
			}
			if ($n === 0 || $f / $n < 0.45) continue;
			[$r, $g, $b] = $nearest($sr / $f, $sg / $f, $sb / $f);
			imagesetpixel($out, $tx, $ty, imagecolorallocatealpha($out, $r, $g, $b, 0));
			$opaque[$ty][$tx] = true;
		}
		// CipSoft's outline: near-black on every edge pixel of the shape (inside it, keeping the size)
		$ol = imagecolorallocatealpha($out, 0x0b, 0x09, 0x08, 0);
		$edge = [];
		foreach ($opaque as $ty => $row) foreach ($row as $tx => $_)
			if (!isset($opaque[$ty - 1][$tx]) || !isset($opaque[$ty + 1][$tx]) || !isset($opaque[$ty][$tx - 1]) || !isset($opaque[$ty][$tx + 1])) $edge[] = [$tx, $ty];
		foreach ($edge as [$tx, $ty]) imagesetpixel($out, $tx, $ty, $ol);
		$name = sprintf('%s/cut-%s-%dpx.png', $dir, $names[$i] ?? "view$i", $th);
		imagepng($out, $name);
		echo "  " . basename($name) . " {$tw}x{$th} (from {$cw}x{$ch})\n";
	}
}
