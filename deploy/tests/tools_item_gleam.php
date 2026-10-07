<?php
// tools/item-gleam (S2, 2026-10-07): the Phase Regalia's animation script and its GIF writer, on a made-up piece (no
// server, no client). The rules gleam.php promises, each checked: CipSoft's pattern (a 2,000 ms still frame, then 14 of
// 100 ms; "flow": 14 of 150 ms, no still frame); the outline and the transparent pixels never change; every colour is
// one of the piece's ramps; every moving frame lights part of the piece and the band runs from the top left to the
// bottom right; the emblem brightens while the band crosses it (and only the emblem, when its material is out of the
// gleam); and the GIF, decoded here frame by frame (an LZW decoder of its own), holds exactly the frames, their delays
// and an endless loop; a big noisy picture fills the LZW table, and both writers' GIFs read back by GD's reader too.
//   tools\php\php.exe deploy\tests\tools_item_gleam.php        (deploy\tests\tools-suite.ps1 runs it)
declare(strict_types=1);
$R = dirname(__DIR__, 2);
$php = PHP_BINARY;
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	$fail += $ok ? 0 : 1;
};
$tmp = sys_get_temp_dir() . '/item-gleam-test-' . getmypid();
@mkdir($tmp, 0o755, true);
register_shutdown_function(function () use ($tmp): void {
	foreach (glob("$tmp/*/*.png") ?: [] as $f) {
		@unlink($f);
	}
	foreach (glob("$tmp/*") ?: [] as $f) {
		is_dir($f) ? @rmdir($f) : @unlink($f);
	}
	@rmdir($tmp);
});

// a made-up piece: a 20 x 22 plate of "metal" with a "gold" band, a 1-px near-black outline, a shadow row of the metal's
// darkest step (near-black too, as the real sets' darkest metal is: it stays like the outline), and a 7 x 7 "emblem"
$M = ['101828', '202c48', '303c68', '485888', '7080b0', 'a0b0d8'];
$G = ['403010', '806020', 'c09840', 'e8c870', 'fff0c0'];
$OUT = 0x0a0a10;
$img = imagecreatetruecolor(32, 32);
imagealphablending($img, false);
imagesavealpha($img, true);
imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
$set = function (int $x, int $y, int $c) use ($img): void {
	imagesetpixel($img, $x, $y, imagecolorallocatealpha($img, $c >> 16, ($c >> 8) & 0xff, $c & 0xff, 0));
};
for ($y = 5; $y <= 26; $y++) {
	for ($x = 6; $x <= 25; $x++) {
		$edge = $y === 5 || $y === 26 || $x === 6 || $x === 25;
		$c = $edge ? $OUT : (int)hexdec(match (true) {
			$y === 25 => $M[0],
			$y === 6 && $x <= 10 => $M[5], // a highlight at the top of its ramp: the gleam can't go past the top
			$y === 14 || $y === 15 => $G[2],
			default => $M[1 + ($x + $y) % 3],
		});
		$set($x, $y, $c);
	}
}
for ($y = 18; $y <= 24; $y++) {
	for ($x = 12; $x <= 18; $x++) {
		$set($x, $y, (int)hexdec($G[1]));
	}
}
imagepng($img, "$tmp/base.png");
$spec = ['base' => 'base.png', 'ramps' => ['M' => $M, 'G' => $G], 'gleam' => ['M', 'G'], 'emblem' => [12, 18, 7, 7]];
file_put_contents("$tmp/spec.json", json_encode($spec));
$spec['mode'] = 'flow';
file_put_contents("$tmp/flow.json", json_encode($spec));

// gleam.php's output with its errors (2>&1): a run that works prints its durations and nothing else
$run = function (string $specFile, string $out, string $gif, int $scale) use ($php, $R): array {
	$cmd = escapeshellarg($php) . ' ' . escapeshellarg("$R/tools/item-gleam/gleam.php") . ' ' . escapeshellarg($specFile) . ' '
		. escapeshellarg($out) . ' --gif ' . escapeshellarg($gif) . ' --scale ' . $scale . ' 2>&1';
	exec($cmd, $lines, $code);
	return [$code, json_decode(implode('', $lines), true), $lines];
};
$load = function (string $f): array {
	$i = imagecreatefrompng($f);
	$px = [];
	for ($y = 0; $y < 32; $y++) {
		for ($x = 0; $x < 32; $x++) {
			$c = imagecolorat($i, $x, $y);
			$px[$y][$x] = ((($c >> 24) & 0x7f) >= 64) ? null : ($c & 0xffffff);
		}
	}
	return $px;
};

// --- a GIF decoder of its own (LZW as the GIF specification gives it), to read back every frame
function gifDecode(string $d): array
{
	$p = 6;
	$wh = unpack('vw/vh', substr($d, $p, 4));
	[$w, $h] = [$wh['w'], $wh['h']];
	$packed = ord($d[$p + 4]);
	$p += 7;
	$pal = [];
	if ($packed & 0x80) {
		$n = 1 << (($packed & 7) + 1);
		for ($i = 0; $i < $n; $i++) {
			$pal[] = (ord($d[$p + 3 * $i]) << 16) | (ord($d[$p + 3 * $i + 1]) << 8) | ord($d[$p + 3 * $i + 2]);
		}
		$p += 3 * $n;
	}
	$frames = [];
	$delays = [];
	$loop = null;
	$trans = null;
	$clears = 0; // clear codes read, over all frames (the first of each frame, then one each time the table is full)
	$ends = 0; // frames whose data ends with the end code (EOI), as the specification asks (lenient readers don't)
	while ($p < strlen($d)) {
		$b = ord($d[$p++]);
		if ($b === 0x3B) {
			break;
		}
		if ($b === 0x21) {
			$label = ord($d[$p++]);
			$blocks = '';
			while (($len = ord($d[$p++])) > 0) {
				$blocks .= substr($d, $p, $len);
				$p += $len;
			}
			if ($label === 0xF9) {
				$delays[] = unpack('v', substr($blocks, 1, 2))[1];
				$trans = (ord($blocks[0]) & 1) ? ord($blocks[3]) : null;
			} elseif ($label === 0xFF && str_starts_with($blocks, 'NETSCAPE2.0')) {
				$loop = unpack('v', substr($blocks, 12, 2))[1];
			}
			continue;
		}
		if ($b !== 0x2C) {
			throw new RuntimeException("unexpected block $b");
		}
		$fw = unpack('v', substr($d, $p + 4, 2))[1];
		$fh = unpack('v', substr($d, $p + 6, 2))[1];
		$ipacked = ord($d[$p + 8]);
		$p += 9;
		$fpal = $pal;
		if ($ipacked & 0x80) { // a local colour table: this frame's own
			$fpal = [];
			$n = 1 << (($ipacked & 7) + 1);
			for ($i = 0; $i < $n; $i++) {
				$fpal[] = (ord($d[$p + 3 * $i]) << 16) | (ord($d[$p + 3 * $i + 1]) << 8) | ord($d[$p + 3 * $i + 2]);
			}
			$p += 3 * $n;
		}
		$min = ord($d[$p++]);
		$data = '';
		while (($len = ord($d[$p++])) > 0) {
			$data .= substr($d, $p, $len);
			$p += $len;
		}
		$clear = 1 << $min;
		$size = $min + 1;
		$dict = [];
		$next = $clear + 2;
		$prev = null;
		$outIdx = [];
		$acc = 0;
		$nacc = 0;
		$i = 0;
		$reset = function () use (&$dict, &$next, &$size, &$prev, $clear, $min): void {
			$dict = [];
			for ($k = 0; $k < $clear; $k++) {
				$dict[$k] = [$k];
			}
			$next = $clear + 2;
			$size = $min + 1;
			$prev = null;
		};
		$reset();
		while (true) {
			while ($nacc < $size && $i < strlen($data)) {
				$acc |= ord($data[$i++]) << $nacc;
				$nacc += 8;
			}
			if ($nacc < $size) {
				break;
			}
			$code = $acc & ((1 << $size) - 1);
			$acc >>= $size;
			$nacc -= $size;
			if ($code === $clear) {
				$reset();
				$clears++;
				continue;
			}
			if ($code === $clear + 1) {
				$ends++;
				break;
			}
			if ($prev === null) {
				$entry = $dict[$code];
			} elseif (isset($dict[$code])) {
				$entry = $dict[$code];
				$dict[$next++] = array_merge($dict[$prev], [$entry[0]]);
			} else {
				$entry = array_merge($dict[$prev], [$dict[$prev][0]]);
				$dict[$next++] = $entry;
			}
			array_push($outIdx, ...$entry);
			if ($prev !== null && $next === (1 << $size) && $size < 12) {
				$size++;
			}
			$prev = $code;
		}
		$f = [];
		for ($y = 0; $y < $fh; $y++) {
			for ($x = 0; $x < $fw; $x++) {
				$k = $outIdx[$y * $fw + $x] ?? -1;
				$f[$y][$x] = ($k === -1 || $k === $trans) ? null : $fpal[$k];
			}
		}
		$frames[] = $f;
	}
	return ['w' => $w, 'h' => $h, 'frames' => $frames, 'delays' => $delays, 'loop' => $loop, 'clears' => $clears,
		'ended' => $ends === count($frames)];
}

// --- pass mode at 1x and 4x
foreach ([1, 4] as $scale) {
	[$code, $res] = $run("$tmp/spec.json", "$tmp/pass$scale", "$tmp/pass$scale.gif", $scale);
	$check($code === 0, "gleam.php ran (pass, scale $scale)");
	$want = array_merge([2000], array_fill(0, 14, 100));
	$check(($res['durations'] ?? null) === $want, 'durations: 2000 ms still, then 14 of 100 ms');
	$base = $load("$tmp/base.png");
	$frames = [];
	for ($k = 0; is_file("$tmp/pass$scale/$k.png"); $k++) {
		$frames[] = $load("$tmp/pass$scale/$k.png");
	}
	$check(count($frames) === 15, '15 frames written');
	$check(($frames[0] ?? null) === $base, 'frame 0 is the base picture');
	$ramp = array_flip(array_map('hexdec', array_merge($spec['ramps']['M'], $spec['ramps']['G'])));
	$keep = $colours = true;
	$lit = [];
	foreach ($frames as $k => $f) {
		$changed = [];
		for ($y = 0; $y < 32; $y++) {
			for ($x = 0; $x < 32; $x++) {
				$b = $base[$y][$x];
				$c = $f[$y][$x];
				if ($b === null || max($b >> 16, ($b >> 8) & 0xff, $b & 0xff) <= 40) {
					$keep = $keep && $c === $b;
				} elseif ($c !== null && !isset($ramp[$c])) {
					$colours = false;
				}
				if ($c !== $b) {
					$changed[] = $x + $y;
				}
			}
		}
		if ($k > 0) {
			$lit[] = $changed ? array_sum($changed) / count($changed) : null;
		}
	}
	$check($keep, 'the outline (every near-black pixel) and the transparent pixels are the same in every frame');
	$check($colours, 'every colour is one of the ramps');
	$check(!in_array(null, $lit, true), 'every moving frame lights part of the piece');
	$order = $lit;
	sort($order);
	$check($lit === $order, 'the band runs from the top left to the bottom right');
	$g = gifDecode((string)file_get_contents("$tmp/pass$scale.gif"));
	$check($g['w'] === 32 * $scale && $g['h'] === 32 * $scale, "the GIF is {$g['w']} x {$g['h']}");
	$check($g['loop'] === 0, 'the GIF loops forever');
	$check($g['delays'] === array_map(fn($ms) => intdiv($ms, 10), $want), 'the GIF keeps the delays');
	$check($g['ended'], "every frame's data ends with its end code");
	$same = count($g['frames']) === 15;
	foreach ($g['frames'] as $k => $gf) {
		for ($y = 0; $y < 32 * $scale && $same; $y++) {
			for ($x = 0; $x < 32 * $scale && $same; $x++) {
				$same = $gf[$y][$x] === $frames[$k][intdiv($y, $scale)][intdiv($x, $scale)];
			}
		}
	}
	$check($same, 'every GIF frame decodes back to its picture, pixel for pixel');
}

// --- flow mode: no still frame
[$code, $res] = $run("$tmp/flow.json", "$tmp/flow", "$tmp/flow.gif", 1);
$check($code === 0 && ($res['durations'] ?? null) === array_fill(0, 14, 150), 'flow: 14 frames of 150 ms, no still frame');

// --- gifWriteGd (the comparison sheets): two frames of 200 colours each, 400 over the animation: a table per frame
require "$R/tools/item-gleam/gif.php";
$gd = [];
for ($k = 0; $k < 2; $k++) {
	$im = imagecreatetruecolor(20, 20);
	imagealphablending($im, false);
	imagesavealpha($im, true);
	imagefill($im, 0, 0, imagecolorallocatealpha($im, 0, 0, 0, 127));
	for ($i = 0; $i < 200; $i++) {
		$c = 0x102030 + $k * 0x400000 + $i * 0x000301;
		imagesetpixel($im, $i % 20, intdiv($i, 20), imagecolorallocatealpha($im, $c >> 16, ($c >> 8) & 0xff, $c & 0xff, 0));
	}
	$gd[] = $im;
}
gifWriteGd("$tmp/sheet.gif", $gd, [300, 100]);
$g = gifDecode((string)file_get_contents("$tmp/sheet.gif"));
$same = count($g['frames']) === 2 && $g['delays'] === [30, 10] && $g['ended'];
foreach ($g['frames'] as $k => $gf) {
	for ($y = 0; $y < 20 && $same; $y++) {
		for ($x = 0; $x < 20 && $same; $x++) {
			$c = imagecolorat($gd[$k], $x, $y);
			$same = $gf[$y][$x] === (((($c >> 24) & 0x7f) >= 64) ? null : ($c & 0xffffff));
		}
	}
}
$check($same, 'a sheet of 400 colours over 2 frames (a table per frame) decodes back pixel for pixel');

// --- the emblem's own rule: with the gold left out of the gleam, the band no longer lights the gold, so a gold pixel
// that changes can only be the emblem's: the emblem's gold brightens in some frames (not all: only while the band
// crosses it), the gold band outside it never
$emSpec = $spec;
$emSpec['mode'] = 'pass';
$emSpec['gleam'] = ['M'];
file_put_contents("$tmp/emblem.json", json_encode($emSpec));
[$code] = $run("$tmp/emblem.json", "$tmp/emblem", "$tmp/emblem.gif", 1);
$base = $load("$tmp/base.png");
$gold = array_flip(array_map('hexdec', $G));
$goldOut = false;
$litFrames = 0;
for ($k = 1; is_file("$tmp/emblem/$k.png"); $k++) {
	$f = $load("$tmp/emblem/$k.png");
	$goldIn = false;
	for ($y = 0; $y < 32; $y++) {
		for ($x = 0; $x < 32; $x++) {
			$b = $base[$y][$x];
			if ($b === null || !isset($gold[$b]) || $f[$y][$x] === $b) {
				continue;
			}
			$inBox = $x >= 12 && $x <= 18 && $y >= 18 && $y <= 24;
			$goldIn = $goldIn || $inBox;
			$goldOut = $goldOut || !$inBox;
		}
	}
	$litFrames += $goldIn ? 1 : 0;
}
$check($code === 0 && $litFrames > 0 && $litFrames < 14 && !$goldOut,
	"the emblem brightens while the band crosses it ($litFrames of 14 frames), and only the emblem");

// --- a big noisy picture (160 x 160, 200 colours): the LZW table fills (4,096 codes) and starts again several times;
// both writers' GIFs read back by GD's own GIF reader (a decoder that is not ours) and by ours
$noise = [];
$seed = 7;
$nim = imagecreatetruecolor(160, 160);
for ($y = 0; $y < 160; $y++) {
	for ($x = 0; $x < 160; $x++) {
		$seed = ($seed * 1103515245 + 12345) & 0x7fffffff;
		$k = ($seed >> 8) % 200;
		$noise[$y][$x] = 0x100000 | ($k << 8) | $k;
		imagesetpixel($nim, $x, $y, $noise[$y][$x]);
	}
}
gifWrite("$tmp/noise.gif", 160, 160, [$noise], [100]);
gifWriteGd("$tmp/noise-gd.gif", [$nim], [100]);
foreach (['noise.gif', 'noise-gd.gif'] as $file) {
	$read = @imagecreatefromgif("$tmp/$file");
	$ours = gifDecode((string)file_get_contents("$tmp/$file"));
	$same = $read !== false && count($ours['frames']) === 1 && $ours['clears'] >= 3 && $ours['ended'];
	for ($y = 0; $y < 160 && $same; $y++) {
		for ($x = 0; $x < 160 && $same; $x++) {
			$rgb = imagecolorsforindex($read, imagecolorat($read, $x, $y));
			$same = (($rgb['red'] << 16) | ($rgb['green'] << 8) | $rgb['blue']) === $noise[$y][$x]
				&& $ours['frames'][0][$y][$x] === $noise[$y][$x];
		}
	}
	$check($same, "$file: the LZW table full and cleared ({$ours['clears']} clear codes), read back pixel for pixel by GD and by ours");
}

// --- in-between tones ("mids", make_items.php's MIDS): two on the metal's ramp, halfway above steps 2 and 3, drawn on
// the plate; the picture is accepted, and an in-between pixel the band lights becomes the in-between tone a step up
// (2.5 + 1 = 3.5: the second one) or, where there is none, the step above that place (2.5 + 2 = 4.5: step 5; the
// second one, 3.5, lit one step or two: step 5, the top)
$mid2 = 0x384a78;
$mid3 = 0x5c6c9c;
$mimg = imagecreatefrompng("$tmp/base.png");
imagealphablending($mimg, false);
imagesavealpha($mimg, true);
foreach ([[8, 8, $mid2], [9, 8, $mid2], [8, 9, $mid2], [20, 10, $mid2], [21, 10, $mid3], [22, 22, $mid3]] as [$x, $y, $c]) {
	imagesetpixel($mimg, $x, $y, imagecolorallocatealpha($mimg, $c >> 16, ($c >> 8) & 0xff, $c & 0xff, 0));
}
imagepng($mimg, "$tmp/mids.png");
$midSpec = ['base' => 'mids.png', 'ramps' => ['M' => $M, 'G' => $G], 'mids' => ['M' => ['2' => '384a78', '3' => '5c6c9c']],
	'gleam' => ['M', 'G'], 'mode' => 'pass'];
file_put_contents("$tmp/mids.json", json_encode($midSpec));
[$code] = $run("$tmp/mids.json", "$tmp/midsout", "$tmp/mids.gif", 1);
$want = [$mid2 => [$mid3, (int)hexdec($M[5])], $mid3 => [(int)hexdec($M[5])]];
$midsOk = $code === 0;
$seen = [];
for ($k = 1; $midsOk && is_file("$tmp/midsout/$k.png"); $k++) {
	$f = $load("$tmp/midsout/$k.png");
	foreach ([[8, 8, $mid2], [9, 8, $mid2], [8, 9, $mid2], [20, 10, $mid2], [21, 10, $mid3], [22, 22, $mid3]] as [$x, $y, $c]) {
		$now = $f[$y][$x];
		if ($now !== $c) {
			$midsOk = $midsOk && in_array($now, $want[$c], true);
			$seen[$c][$now] = true;
		}
	}
}
$check($midsOk && count($seen[$mid2] ?? []) === 2 && count($seen[$mid3] ?? []) === 1,
	'in-between tones are accepted, and the band lights them to the in-between a step up or the step above');

// --- refusals: a colour in no ramp, and a spec without its ramps
$bad = $spec;
$bad['mode'] = 'pass';
$bad['ramps'] = ['M' => $M];
file_put_contents("$tmp/bad.json", json_encode($bad));
[$code, , $lines] = $run("$tmp/bad.json", "$tmp/bad", "$tmp/bad.gif", 1);
$check($code !== 0 && str_contains(implode("\n", $lines), 'in none of the ramps'),
	'a picture with a colour in none of the ramps is refused, and says so');

echo $fail ? "tools_item_gleam: $fail failed\n" : "tools_item_gleam: all passed\n";
exit($fail ? 1 : 0);
