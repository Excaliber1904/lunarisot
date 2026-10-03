<?php
/**
 * deploy/marketing/banners/finish.php - turns render.ps1's screenshots into the finished banners (launch kit).
 *
 *   php finish.php png  <shot.png> <w> <h> <out.png> [alpha] [scale]   crop the shot's top left (w x h times scale),
 *                                                                        scale it down to w x h, save a PNG
 *   php finish.php gif  <out.gif> <delay in 1/100 s> <w> <h> <scale> <frame1.png> <frame2.png> ...
 *                                                                        an animated GIF that loops forever
 *
 * render.ps1 draws every banner at twice its size (scale 2) and this scales it down: smoother text edges, gradients
 * and moon (owner, 2026-10-03: "as high quality as possible"). GD only. The GIF frames are each reduced to their own
 * 256-colour palette (dithered) and joined with the NETSCAPE2.0 loop extension; every frame keeps its palette as a
 * local colour table, so gradients stay smooth.
 */
declare(strict_types=1);

function crop(string $shot, int $w, int $h, bool $alpha, int $scale = 1): GdImage
{
	$src = imagecreatefrompng($shot) ?: throw new RuntimeException("cannot read $shot");
	$dst = imagecreatetruecolor($w, $h);
	imagealphablending($dst, false);
	imagesavealpha($dst, $alpha);
	if ($alpha) {
		imagefill($dst, 0, 0, imagecolorallocatealpha($dst, 0, 0, 0, 127));
	}
	if ($scale === 1) {
		imagecopy($dst, $src, 0, 0, 0, 0, $w, $h);
	} else {
		imagecopyresampled($dst, $src, 0, 0, 0, 0, $w, $h, $w * $scale, $h * $scale);
	}
	return $dst;
}

/** One GIF frame's parts: [colour table bytes, colour table size bits, LZW image data with its code size]. */
function gifParts(GdImage $im): array
{
	$p = imagecreatetruecolor(imagesx($im), imagesy($im));
	imagecopy($p, $im, 0, 0, 0, 0, imagesx($im), imagesy($im));
	imagetruecolortopalette($p, true, 256);
	ob_start();
	imagegif($p);
	$g = (string)ob_get_clean();
	$packed = ord($g[10]);
	$pos = 13;
	$table = '';
	$bits = 0;
	if ($packed & 0x80) {
		$bits = $packed & 7;
		$len = 3 * (2 ** ($bits + 1));
		$table = substr($g, $pos, $len);
		$pos += $len;
	}
	while ($pos < strlen($g)) {
		$c = $g[$pos];
		if ($c === "\x21") { // an extension: skip it (GD writes none we need)
			$pos += 2;
			while (($n = ord($g[$pos])) !== 0) {
				$pos += $n + 1;
			}
			$pos++;
		} elseif ($c === "\x2C") { // the image: descriptor (10 bytes), then the LZW minimum code size and sub-blocks
			$descPacked = ord($g[$pos + 9]);
			if ($descPacked & 0x80) { // a local table instead of the global one
				$bits = $descPacked & 7;
				$len = 3 * (2 ** ($bits + 1));
				$table = substr($g, $pos + 10, $len);
				$start = $pos + 10 + $len;
			} else {
				$start = $pos + 10;
			}
			$end = $start + 1;
			while (($n = ord($g[$end])) !== 0) {
				$end += $n + 1;
			}
			return [$table, $bits, substr($g, $start, $end + 1 - $start)];
		} else {
			break;
		}
	}
	throw new RuntimeException('no image in the GIF written by GD');
}

$mode = $argv[1] ?? '';
if ($mode === 'png') {
	[, , $shot, $w, $h, $out] = $argv;
	$im = crop($shot, (int)$w, (int)$h, ($argv[6] ?? '') === 'alpha', (int)($argv[7] ?? 1));
	imagepng($im, $out, 9);
	printf("%s: %d x %d, %.1f KB\n", basename($out), $w, $h, filesize($out) / 1024);
} elseif ($mode === 'gif') {
	[, , $out, $delay, $w, $h, $scale] = $argv;
	$frames = array_slice($argv, 7);
	$w = (int)$w;
	$h = (int)$h;
	$gif = 'GIF89a' . pack('vv', $w, $h) . chr(0x70) . "\x00\x00"; // no global table: every frame brings its own
	$gif .= "\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00";         // loop forever
	foreach ($frames as $file) {
		[$table, $bits, $data] = gifParts(crop($file, $w, $h, false, (int)$scale));
		$gif .= "\x21\xF9\x04\x04" . pack('v', (int)$delay) . "\x00\x00";        // graphic control: delay, keep the frame
		$gif .= "\x2C" . pack('vvvv', 0, 0, $w, $h) . chr(0x80 | $bits) . $table . $data;
	}
	$gif .= "\x3B";
	file_put_contents($out, $gif);
	printf("%s: %d x %d, %d frames, %.1f KB\n", basename($out), $w, $h, count($frames), filesize($out) / 1024);
} else {
	fwrite(STDERR, "usage: finish.php png <shot> <w> <h> <out> [alpha] [scale] | gif <out> <delay> <w> <h> <scale> <frames...>\n");
	exit(2);
}
