<?php
// item-gleam (S2, 2026-10-07): the Phase Regalia's animation, one script for all 26 pieces so they move alike
// (deploy/quest-chats/S2-PHASE-REGALIA-ART.md step 4; the brief deploy/assets/drafts/phase-regalia/BRIEF.md section 1).
// CipSoft's measured pattern for its animated pieces (deploy/content-research/phase-regalia/client-animation-frames.tsv:
// the soulshell 16 frames at 2000/100 ms, the soulbleeder 15, the souleater 16): one still frame of 2,000 ms, then
// frames of 100 ms in which something moves, looping forever, one layer. Ours: a pale moonlight gleam, a diagonal band
// that runs over the piece from the top left (the side the light comes from) to the bottom right, brightening the
// materials it crosses by one or two steps of their own ramp; the piece's emblem brightens while the band crosses it.
// A piece in "flow" mode (the brief: "the robe, the mantle and the tanko may move all the time, as the Soul robes do")
// has no still frame: a softer band (one step) passes again and again.
//
// Usage: tools\php\php.exe tools\item-gleam\gleam.php <spec.json> <out folder> [--gif <file> [--scale <n>]]
// Writes <out>/0.png ... <out>/<n>.png and prints the durations for object.json ("frames": {"durations": [...]});
// --gif also writes the animation as a GIF (gif.php), at a whole scale (1 by default: the game's own size).
// The spec (made by deploy/assets/drafts/phase-regalia/make_items.php for each finished piece):
//   {"base": "<the finished picture, a 32 x 32 PNG>",
//    "ramps": {"M": ["070b1d", ..., "9fb2e6"], ...},   each material's ramp, dark to light, every colour of the picture
//    "mids": {"M": {"4": "455aa2"}, ...},                 optional: in-between tones, each halfway from the step it is
//                                                         keyed by to the next lighter one (make_items.php's MIDS)
//    "gleam": ["M", "G"],                                 the materials the band brightens
//    "emblem": [x, y, w, h],                              optional: the emblem's box, brightened as the band crosses it
//    "mode": "pass" | "flow",                             optional, "pass" by default
//    "frames": 14}                                        optional: the moving frames, 12-16 (CipSoft's 12-21)
// Rules the script keeps: the outline (near-black, max channel 40 or less) and the transparent pixels never change, so
// the silhouette and the outline are the base picture's in every frame; only colours of the piece's own ramps are used;
// the band moves by whole steps of the diagonal, so it runs evenly (no frame pauses or jumps).
declare(strict_types=1);

function fail(string $msg): never
{
	fwrite(STDERR, "item-gleam: $msg\n");
	exit(1);
}

require __DIR__ . '/gif.php';
[$specPath, $out] = [$argv[1] ?? '', $argv[2] ?? ''];
$gifPath = null;
$scale = 1;
for ($i = 3; $i < count($argv); $i++) {
	match ($argv[$i]) {
		'--gif' => $gifPath = $argv[++$i] ?? fail('--gif needs a file'),
		'--scale' => $scale = (int)($argv[++$i] ?? 0),
		default => fail("unknown argument {$argv[$i]}"),
	};
}
if ($specPath === '' || $out === '' || $scale < 1 || $scale > 16) {
	fail('usage: gleam.php <spec.json> <out folder> [--gif <file> [--scale 1-16]]');
}
$spec = json_decode((string)file_get_contents($specPath), true);
if (!is_array($spec) || !isset($spec['base'], $spec['ramps'], $spec['gleam'])) {
	fail("$specPath: needs base, ramps and gleam");
}
$mode = $spec['mode'] ?? 'pass';
$n = (int)($spec['frames'] ?? 14);
if (!in_array($mode, ['pass', 'flow'], true) || $n < 12 || $n > 16) {
	fail('mode is pass or flow, frames 12-16');
}
$base = dirname($specPath) . '/' . $spec['base'];
if (!is_file($base)) {
	$base = $spec['base'];
}
$img = @imagecreatefrompng($base);
if ($img === false || imagesx($img) !== 32 || imagesy($img) !== 32) {
	fail("$base: not a 32 x 32 PNG");
}

// the colours: every drawn pixel is a step of one ramp or one of its in-between tones (at the step below it + 0.5), or
// near-black (the outline, left alone)
$of = [];
foreach ($spec['ramps'] as $m => $ramp) {
	foreach ($ramp as $i => $hex) {
		$of[(int)hexdec($hex)] ??= [$m, $i];
	}
}
foreach ($spec['mids'] ?? [] as $m => $tones) {
	foreach ($tones as $i => $hex) {
		if (!isset($spec['ramps'][$m][(int)$i + 1])) {
			fail("mids $m $i: no step $i and $i + 1 in $m's ramp");
		}
		$of[(int)hexdec($hex)] ??= [$m, (int)$i + 0.5];
	}
}
$nearBlack = fn(int $c) => max($c >> 16, ($c >> 8) & 0xff, $c & 0xff) <= 40;
$px = [];
for ($y = 0; $y < 32; $y++) {
	for ($x = 0; $x < 32; $x++) {
		$c = imagecolorat($img, $x, $y);
		if ((($c >> 24) & 0x7f) >= 64) {
			continue;
		}
		$c &= 0xffffff;
		if (!isset($of[$c]) && !$nearBlack($c)) {
			fail(sprintf('%s: pixel %d,%d is #%06x, in none of the ramps', $base, $x, $y, $c));
		}
		$px[$y][$x] = $c;
	}
}
if ($px === []) {
	fail("$base: nothing drawn");
}
$x0 = $y0 = 99;
$x1 = $y1 = -1;
foreach ($px as $y => $row) {
	foreach ($row as $x => $c) {
		[$x0, $y0, $x1, $y1] = [min($x0, $x), min($y0, $y), max($x1, $x), max($y1, $y)];
	}
}
$gleam = array_flip($spec['gleam']);
$em = $spec['emblem'] ?? null;
$inEmblem = fn(int $x, int $y) => $em !== null && $x >= $em[0] && $y >= $em[1] && $x < $em[0] + $em[2] && $y < $em[1] + $em[3];

/**
 * a pixel a number of steps lighter on its own ramp (never past its top); an in-between tone becomes the in-between
 * tone that many steps up, or the step above that place where there is none; the outline and unknown colours as they are
 */
$lighter = function (int $c, int $steps) use ($of, $spec, $nearBlack): int {
	if ($steps <= 0 || $nearBlack($c) || !isset($of[$c])) {
		return $c;
	}
	[$m, $p] = $of[$c];
	$ramp = $spec['ramps'][$m];
	$t = $p + $steps;
	if ($t >= count($ramp) - 1) {
		return (int)hexdec($ramp[count($ramp) - 1]);
	}
	if (is_float($t)) {
		$i = (int)floor($t);
		return (int)hexdec($spec['mids'][$m][$i] ?? $ramp[$i + 1]);
	}
	return (int)hexdec($ramp[$t]);
};

// the band: its middle moves along x + y from just before the first pixel it can light (top left) to just past the last
// (bottom right), in equal steps, so every frame lights part of the piece (the drawn box's corners are often empty)
$diag = [];
foreach ($px as $y => $row) {
	foreach ($row as $x => $c) {
		if (isset($of[$c]) && isset($gleam[$of[$c][0]])) {
			$diag[] = $x + $y;
		}
	}
}
if ($diag === []) {
	fail("$base: no pixel of the gleam's materials (" . implode(', ', $spec['gleam']) . ')');
}
$from = min($diag) - 1.0;
$to = max($diag) + 1.0;
$frames = [];
$durations = [];
if ($mode === 'pass') {
	$frames[] = $px;
	$durations[] = 2000;
}
for ($k = 0; $k < $n; $k++) {
	$mid = $from + ($to - $from) * ($k + 0.5) / $n;
	$f = $px;
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			$d = abs($x + $y - $mid);
			$steps = 0;
			if (isset($of[$c]) && isset($gleam[$of[$c][0]])) {
				$steps = $mode === 'pass' ? ($d < 1.0 ? 2 : ($d < 2.5 ? 1 : 0)) : ($d < 1.5 ? 1 : 0);
			}
			// the emblem: one step lighter all the while the band's middle is over its box
			if ($inEmblem($x, $y) && $mid >= $em[0] + $em[1] - 1 && $mid <= $em[0] + $em[2] + $em[1] + $em[3]) {
				$steps = max($steps, 1);
			}
			$f[$y][$x] = $lighter($c, $steps);
		}
	}
	$frames[] = $f;
	$durations[] = $mode === 'pass' ? 100 : 150;
}

if (!is_dir($out) && !mkdir($out, 0o755, true)) {
	fail("cannot make $out");
}
foreach (glob("$out/*.png") ?: [] as $old) {
	if (preg_match('/^\d+\.png$/', basename($old))) {
		unlink($old);
	}
}
foreach ($frames as $i => $f) {
	$o = imagecreatetruecolor(32, 32);
	imagealphablending($o, false);
	imagesavealpha($o, true);
	imagefill($o, 0, 0, imagecolorallocatealpha($o, 0, 0, 0, 127));
	foreach ($f as $y => $row) {
		foreach ($row as $x => $c) {
			imagesetpixel($o, $x, $y, imagecolorallocatealpha($o, $c >> 16, ($c >> 8) & 0xff, $c & 0xff, 0));
		}
	}
	imagepng($o, "$out/$i.png");
}
if ($gifPath !== null) {
	gifWrite($gifPath, 32, 32, $frames, $durations, $scale);
}
echo json_encode(['durations' => $durations]), "\n";
