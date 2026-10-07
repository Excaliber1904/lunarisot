<?php
// item-gleam's animated GIF writer (S2, 2026-10-07): GD writes only single-frame GIFs, and the pictures of step 4 and
// the website's (W1) are animations. GIF89a, one global colour table, index 0 transparent, each frame drawn whole
// (disposal 2), looping forever (the NETSCAPE2.0 block), LZW as the GIF specification gives it (the code width grows
// one code after the table reaches it, as decoders expect: the same order as gif.js and giflib).
declare(strict_types=1);

/**
 * @param list<array<int, array<int, int>>> $frames  each [y][x] => 0xRRGGBB (missing = transparent), all w x h
 * @param list<int> $delaysMs  per frame, in milliseconds (GIF keeps hundredths)
 */
function gifWrite(string $path, int $w, int $h, array $frames, array $delaysMs, int $scale = 1): void
{
	if (count($frames) !== count($delaysMs) || $frames === []) {
		throw new InvalidArgumentException('one delay per frame');
	}
	$colours = [];
	foreach ($frames as $f) {
		foreach ($f as $row) {
			foreach ($row as $c) {
				$colours[$c] = true;
			}
		}
	}
	$pal = array_keys($colours);
	if (count($pal) > 255) {
		throw new RuntimeException(count($pal) . ' colours: a GIF holds 255 and the transparent one');
	}
	$bits = 1;
	while ((1 << $bits) < count($pal) + 1) {
		$bits++;
	}
	$index = [];
	foreach ($pal as $i => $c) {
		$index[$c] = $i + 1;
	}
	$W = $w * $scale;
	$H = $h * $scale;
	$out = 'GIF89a' . pack('vv', $W, $H) . chr(0xF0 | ($bits - 1)) . "\0\0";
	$table = "\0\0\0";
	foreach ($pal as $c) {
		$table .= chr($c >> 16) . chr(($c >> 8) & 0xff) . chr($c & 0xff);
	}
	$out .= str_pad($table, 3 * (1 << $bits), "\0");
	$out .= "\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00";
	foreach ($frames as $k => $f) {
		$cs = max(1, (int)round($delaysMs[$k] / 10));
		$out .= "\x21\xF9\x04" . chr((2 << 2) | 1) . pack('v', $cs) . "\x00\x00";
		$out .= "\x2C" . pack('vvvv', 0, 0, $W, $H) . "\x00";
		$pixels = [];
		for ($y = 0; $y < $H; $y++) {
			for ($x = 0; $x < $W; $x++) {
				$c = $f[intdiv($y, $scale)][intdiv($x, $scale)] ?? null;
				$pixels[] = $c === null ? 0 : $index[$c];
			}
		}
		$min = max(2, $bits);
		$out .= chr($min) . gifBlocks(gifLzw($pixels, $min)) . "\x00";
	}
	$out .= "\x3B";
	if (file_put_contents($path, $out) === false) {
		throw new RuntimeException("cannot write $path");
	}
}

/**
 * the same for whole GD pictures (truecolor, one size; alpha 64 or more = transparent): sheets too big to hold as
 * arrays of pixels, and with a colour table per frame (a Soul piece's glow brings hundreds of colours over its frames,
 * each frame stays under 255)
 * @param list<GdImage> $images
 * @param list<int> $delaysMs
 */
function gifWriteGd(string $path, array $images, array $delaysMs): void
{
	if (count($images) !== count($delaysMs) || $images === []) {
		throw new InvalidArgumentException('one delay per frame');
	}
	$w = imagesx($images[0]);
	$h = imagesy($images[0]);
	// no global colour table (its flag off; 8 bits of colour resolution)
	$out = 'GIF89a' . pack('vv', $w, $h) . chr(0x70) . "\0\0";
	$out .= "\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00";
	foreach ($images as $k => $img) {
		$index = [];
		$pixels = [];
		for ($y = 0; $y < $h; $y++) {
			for ($x = 0; $x < $w; $x++) {
				$c = imagecolorat($img, $x, $y);
				if ((($c >> 24) & 0x7f) >= 64) {
					$pixels[] = 0;
					continue;
				}
				$pixels[] = $index[$c & 0xffffff] ??= count($index) + 1;
			}
		}
		if (count($index) > 255) {
			throw new RuntimeException("frame $k: " . count($index) . ' colours (a frame holds 255 and the transparent one)');
		}
		$bits = 1;
		while ((1 << $bits) < count($index) + 1) {
			$bits++;
		}
		$table = "\0\0\0";
		foreach ($index as $c => $i) {
			$table .= chr($c >> 16) . chr(($c >> 8) & 0xff) . chr($c & 0xff);
		}
		$out .= "\x21\xF9\x04" . chr((2 << 2) | 1) . pack('v', max(1, (int)round($delaysMs[$k] / 10))) . "\x00\x00";
		$out .= "\x2C" . pack('vvvv', 0, 0, $w, $h) . chr(0x80 | ($bits - 1)) . str_pad($table, 3 * (1 << $bits), "\0");
		$min = max(2, $bits);
		$out .= chr($min) . gifBlocks(gifLzw($pixels, $min)) . "\x00";
	}
	$out .= "\x3B";
	if (file_put_contents($path, $out) === false) {
		throw new RuntimeException("cannot write $path");
	}
}

/** @param list<int> $pixels */
function gifLzw(array $pixels, int $min): string
{
	$clear = 1 << $min;
	$eoi = $clear + 1;
	$size = $min + 1;
	$next = $clear + 2;
	$dict = [];
	$acc = 0;
	$nacc = 0;
	$bytes = '';
	$emit = function (int $code) use (&$acc, &$nacc, &$bytes, &$size, &$next): void {
		$acc |= $code << $nacc;
		$nacc += $size;
		while ($nacc >= 8) {
			$bytes .= chr($acc & 0xff);
			$acc >>= 8;
			$nacc -= 8;
		}
		if ($next > (1 << $size) - 1 && $size < 12) {
			$size++;
		}
	};
	$emit($clear);
	$prefix = $pixels[0];
	$n = count($pixels);
	for ($i = 1; $i < $n; $i++) {
		$k = $pixels[$i];
		$key = $prefix . ',' . $k;
		if (isset($dict[$key])) {
			$prefix = $dict[$key];
			continue;
		}
		$emit($prefix);
		if ($next < 4096) {
			$dict[$key] = $next++;
		} else {
			$emit($clear);
			$dict = [];
			$next = $clear + 2;
			$size = $min + 1;
		}
		$prefix = $k;
	}
	$emit($prefix);
	$emit($eoi);
	if ($nacc > 0) {
		$bytes .= chr($acc & 0xff);
	}
	return $bytes;
}

function gifBlocks(string $data): string
{
	$out = '';
	foreach (str_split($data, 255) as $chunk) {
		if ($chunk !== '') {
			$out .= chr(strlen($chunk)) . $chunk;
		}
	}
	return $out;
}

/** a 32 x 32 (or any) PNG as [y][x] => 0xRRGGBB, transparent pixels left out */
function gifReadPng(string $path): array
{
	$img = imagecreatefrompng($path);
	if ($img === false) {
		throw new RuntimeException("$path: not a PNG");
	}
	$px = [];
	for ($y = 0; $y < imagesy($img); $y++) {
		for ($x = 0; $x < imagesx($img); $x++) {
			$c = imagecolorat($img, $x, $y);
			if ((($c >> 24) & 0x7f) < 64) {
				$px[$y][$x] = $c & 0xffffff;
			}
		}
	}
	return $px;
}
