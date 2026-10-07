<?php
// Antirra Grayhound: the PixelLab drafts to finished 64 x 64 frames. Version 3 (S1d, 2026-10-07, the owner's route
// "Slant + hand", D-S1.15): S1b's version 2 (in git at 84e1bd89) shifted finished pixel rows to give her Tibia's lean
// and then outlined every bump, which doubled her ragged silhouette (deploy/quest-chats/S1D-ANTIRRA-QUALITY.md, the
// study in SOURCES.txt section 6). Our own scripted clean-up, every step reviewable (deploy/BOSS-SPRITES.md section 3):
//   1. per direction: the standing picture and its 8 walking frames, the walk aligned to the standing picture (v2);
//      west = east mirrored (v2), the back view's ears rounded (v2), the back view flipped (v2);
//   2. the locked palette (palette-ext.png, the brief's ramps with mixes) and its glow guard (v2);
//   3. the clean slant: each picture scaled up 8x with an edge-aware pixel-art scaler (EPX three times), sheared up-left
//      by k at that resolution, x' = x - k * (feet row - y), and sampled back at each pixel's centre (the RotSprite
//      method, used to rotate pixel art, applied to Tibia's shear): lines along the slant step evenly instead of
//      breaking at every shifted row. One k for every direction (v2: 0.40), one sub-pixel offset per direction (the
//      roughest silhouette measures lowest on the standing picture), the same for all 9 of its pictures;
//   4. the mane and the robe on the brief's own four steps per ramp (1, 3, 5, 7 of palette-ext.png's 9, and its
//      darkest 9): clear clumps instead of 9 close values; bone, bronze and the glow keep every step;
//   5. the mirror glass two steps brighter away from the front (v2);
//   6. placed as real tall bosses stand (v2): the base centred on x 50, the lowest row of all 16 frames on 62;
//   7. the outline completed inside the silhouette: a light edge pixel of a part 2 px or wider becomes near-black
//      (#0b0908) itself, so the silhouette stays as drawn; only a 1-px part (the staff) gets near-black on its open
//      sides (v2 added near-black outside every light edge pixel and wrapped every bump);
//   8. east: a rim light (the owner's choice for her east side, lit from the right in v2): the top-left edge of every
//      part one step lighter, the bottom-right edge one step darker;
//   9. the hand finishing: the text maps in hand/ (<dir>-<part>.txt, "x0=<column>" then rows "<row> <cells>": ## the
//      outline, B1-B9 bone, M mane, R robe, Z bronze, T moon glow, G mirror glass, 1 = the lightest, .. empty, __ the
//      pixel under it kept),
//      pasted on the standing frame of their direction and carried into its walking frames, at the offset where each
//      frame's part matches the standing frame's: a map marked "rigid" (a part that moves as one: a skull, a hand, the
//      belt) whole, any other only where the walking frame holds the same pixel as the standing frame under the map, so a
//      moving part is never overwritten;
//  10. standing: 8 frames, the moon glow (eyes, mirror) pulsed along its own ramp (v2: 8 frames at 120 ms; the glass
//      one step at most, so the crescent stays).
//   The second pass (after the first independent art review; SOURCES.txt 7a; approved as it is, D-S1.16): 11 lone
//   material pixels, 12 the robe in fold bands, 13 bronze by facing, 14 the body's bone darker than the skull's, 15 the
//   front and back walks' bob and 15b planted feet, 16 one mirror design, 17 the staff redrawn along its line, 18-19
//   the back view's hem band and the bronze line beside its staff dropped, 20 the outline sealed after the maps (7a2
//   specks, 7a3 cracks, strays); 7c hair locks on every mane and 7d the hood's shadow around the face. The faces are
//   the original's, with cleanup maps only (the owner, 2026-10-07: "let's not deviate from" the original's design).
//   tools\php\php.exe deploy\assets\drafts\antirra-grayhound\make_frames.php [--k 0.4] [--base-x 50] [--out <dir>]
//       [--no-hand] [--offsets s=3,e=2,n=5,w=1]
$D = __DIR__;
$opt = getopt('', ['k:', 'base-x:', 'out:', 'no-hand', 'offsets:']);
$KALL = (float) ($opt['k'] ?? 0.40);
$BASEX = (float) ($opt['base-x'] ?? 50);
$OUT = $opt['out'] ?? realpath("$D/../../lunaris") . '/antirra-grayhound/frames';
$HAND = !isset($opt['no-hand']);
$FORCED = [];
foreach (array_filter(explode(',', $opt['offsets'] ?? '')) as $kv) { [$d, $v] = explode('=', $kv); $FORCED[$d] = (int) $v; }
@mkdir($OUT, 0777, true);
// the set (SOURCES.txt, rounds 7-10): the slim front and profile, the back drawn from behind, PixMiniMax walks
$SRC = [
	's' => ['idle' => 'pl-r7c-pixen-s-32x60.png', 'walk' => 'r10-walk-south-16/south-%d.png', 'pick' => [1, 3, 5, 7, 9, 11, 13, 15]],
	// walks drawn at 16 frames and every other one taken: their steps change evenly (the 8-frame walks paused twice)
	'e' => ['idle' => 'pl-r7d-pixen-e-36x60.png', 'walk' => 'r10-walk-east-16/east-%d.png', 'pick' => [1, 3, 5, 7, 9, 11, 13, 15]],
	// the back view drawn with the staff in the other hand than the front view's: flipped, standing and walking
	// (S1d) the back view's drafts drew the staff's shadow side #100b0b, which the palette lock made outline black (a
	// black stick); in them that colour is only the staff's, so it becomes the darkest bronze
	'n' => ['idle' => 'pl-r9a-pixen-n-32x60.png', 'walk' => 'r10-walk-north-16/north-%d.png', 'pick' => [1, 3, 5, 7, 9, 11, 13, 15], 'flip' => true, 'ears' => true,
		'remap' => [0x100b0b => [0x35, 0x21, 0x0e]]],
	'w' => ['mirror' => 'e'],
];
const OUTLINE = [0x0b, 0x09, 0x08];
// 7c's hair locks per direction: the box (in the placed standing frame) and the locks' widths (S1d)
$LOCKS = [
	'n' => ['box' => [26, 18, 47, 46], 'widths' => [3, 4, 3, 5, 3, 4], 'split' => 0.6],
	's' => ['box' => [16, 10, 49, 36], 'widths' => [3, 4, 3, 5, 3, 4], 'split' => 0.6],
	'e' => ['box' => [21, 10, 38, 36], 'widths' => [3, 4, 3, 5, 3, 4], 'split' => 0.6],
	'w' => ['box' => [28, 10, 48, 36], 'widths' => [3, 4, 3, 5, 3, 4], 'split' => 0.6],
];
// step 14's neck row per direction (the bone below it is the body's: hands, claws, pages) and step 15's hip row (the
// bob moves the rows above it), both in the placed standing frame (S1d second pass)
$NECK = ['n' => 24, 'e' => 28, 's' => 26, 'w' => 28];
$BOB = ['s' => 40, 'n' => 40];
// step 15b: a walking frame (key) that takes another's feet (from, the region x0, y0, x1, y1 in the placed frame)
$FEETFROM = ['s' => [0 => [7, [34, 53, 47, 62]]]];
// step 7d's face per direction: the box where the mane meets the face (not the hands or the staff), placed standing frame
$FACEBOX = ['s' => [18, 8, 42, 27], 'e' => [20, 8, 40, 27], 'w' => [24, 8, 46, 27]];
// step 16's mirror per direction: the box around the disc without the staff's fitting, in the placed standing frame
$MIRRORBOX = ['s' => [37, 6, 46, 14], 'e' => [42, 6, 52, 14], 'w' => [6, 6, 17, 14], 'n' => [11, 6, 21, 14]];
// step 17's staff per direction, in the placed standing frame: its side of the figure, its first row below the
// mirror's fitting, its tip's row, the rows her hand holds it, and its line there (x at the first row, x per row)
$STAFF = [
	's' => ['side' => 'r', 'top' => 16, 'tip' => 60, 'hand' => [30, 35], 'line' => [43.0, 0.41]],
	'e' => ['side' => 'r', 'top' => 16, 'tip' => 60, 'hand' => [28, 33], 'line' => [49.0, 0.21]],
	'w' => ['side' => 'l', 'top' => 16, 'tip' => 60, 'hand' => [29, 33], 'line' => [14.0, 0.61]],
	'n' => ['side' => 'l', 'top' => 16, 'tip' => 59, 'hand' => [32, 37], 'line' => [18.5, 0.37]],
];

// --- pictures as [y][x] => [r, g, b] (opaque pixels only: alpha >= 128 of 255)
function load($path) {
	$im = imagecreatefrompng($path);
	if (!$im) throw new Exception("cannot read $path");
	$px = [];
	for ($y = 0; $y < imagesy($im); $y++) for ($x = 0; $x < imagesx($im); $x++) {
		$c = imagecolorat($im, $x, $y);
		if ((($c >> 24) & 127) >= 64) continue;
		$px[$y][$x] = [($c >> 16) & 255, ($c >> 8) & 255, $c & 255];
	}
	return $px;
}
function bbox($px) {
	$x0 = $y0 = PHP_INT_MAX; $x1 = $y1 = PHP_INT_MIN;
	foreach ($px as $y => $row) foreach ($row as $x => $_) { $x0 = min($x0, $x); $x1 = max($x1, $x); $y0 = min($y0, $y); $y1 = max($y1, $y); }
	return [$x0, $y0, $x1, $y1];
}
function shift($px, $dx, $dy) { $o = []; foreach ($px as $y => $row) foreach ($row as $x => $c) $o[$y + $dy][$x + $dx] = $c; return $o; }
function mirror($px) { $o = []; foreach ($px as $y => $row) foreach ($row as $x => $c) $o[$y][-$x] = $c; return $o; }
function isEdge($px, $x, $y) { return !isset($px[$y - 1][$x], $px[$y + 1][$x], $px[$y][$x - 1], $px[$y][$x + 1]); }
function isDark($c) { return max($c) <= 40; }
// the offset that best lays $b over $a: start from the feet rows and centres, then search +-6 for the most shared pixels
function align($a, $b) {
	[$ax0, , $ax1, $ay1] = bbox($a); [$bx0, , $bx1, $by1] = bbox($b);
	$gx = (int) round(($ax0 + $ax1 - $bx0 - $bx1) / 2); $gy = $ay1 - $by1;
	$best = [0, $gx, $gy];
	for ($dy = $gy - 6; $dy <= $gy + 6; $dy++) for ($dx = $gx - 6; $dx <= $gx + 6; $dx++) {
		$n = 0;
		foreach ($b as $y => $row) foreach ($row as $x => $_) if (isset($a[$y + $dy][$x + $dx])) $n++;
		if ($n > $best[0]) $best = [$n, $dx, $dy];
	}
	return [$best[1], $best[2]];
}
// --- the palette: the tool's colour distance (red 2, green 4, blue 3), as `boss-sprites art palette` (v2)
$palIm = imagecreatefrompng("$D/palette-ext.png");
$PAL = [];
for ($i = 0; $i < imagesx($palIm); $i++) { $c = imagecolorat($palIm, $i, 0); $PAL[] = [($c >> 16) & 255, ($c >> 8) & 255, $c & 255]; }
// The glow ramps (moon, mirror) only for colours that are teal-leaning, strongly saturated or bright (v2: the east
// draft's blue-grey mane otherwise went to the mirror's blue).
function glowAllowed($c) {
	$sat = max($c) - min($c); $lum = 0.299 * $c[0] + 0.587 * $c[1] + 0.114 * $c[2];
	return ($c[1] >= $c[2] && $sat >= 45) || $sat >= 70 || ($lum >= 120 && $sat >= 45);
}
function nearestIdx($c) {
	global $PAL, $MOON, $MIRROR; $best = 0; $bd = PHP_INT_MAX;
	$glowOk = glowAllowed($c);
	foreach ($PAL as $i => $p) {
		if (!$glowOk && (($i >= $MOON[0] && $i < $MOON[0] + $MOON[1]) || ($i >= $MIRROR[0] && $i < $MIRROR[0] + $MIRROR[1]))) continue;
		$d = 2 * ($p[0] - $c[0]) ** 2 + 4 * ($p[1] - $c[1]) ** 2 + 3 * ($p[2] - $c[2]) ** 2;
		if ($d < $bd) { $bd = $d; $best = $i; }
	}
	return $best;
}
function palettize($px) { global $PAL; $o = []; foreach ($px as $y => $row) foreach ($row as $x => $c) $o[$y][$x] = $PAL[nearestIdx($c)]; return $o; }
function rampOf($hex) { global $PAL; foreach ($PAL as $i => $p) if (sprintf('%02x%02x%02x', ...$p) === $hex) return $i; throw new Exception("palette lacks $hex"); }
// palette-ext.png's layout: 0 the outline, then 9-step ramps (light to dark) bone 1, mane 10, robe 19, bronze 28,
// moon 37 (9 entries from #e6fff8), mirror glass 46 (7 entries from #bfe6ef)
$MOON = [rampOf('e6fff8'), 9]; $MIRROR = [rampOf('bfe6ef'), 7];
$RAMPS = ['B' => 1, 'M' => 10, 'R' => 19, 'Z' => 28];
if (rampOf('efe3c8') !== 1 || rampOf('c9c6bd') !== 10 || rampOf('a84a36') !== 19 || rampOf('e0b070') !== 28) throw new Exception('palette-ext.png is not laid out as this script expects');
function idxOf($c) { global $PAL; $i = array_search($c, $PAL, true); return $i === false ? -1 : $i; }
function pulse($px, $step) {
	global $PAL, $MOON, $MIRROR; $o = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$i = array_search($c, $PAL, true);
		foreach ([$MOON, $MIRROR] as [$start, $len]) if ($i !== false && $i >= $start && $i < $start + $len) {
			// the glass brightens one step at most, the glow fully (the second review: at the peak the glass reached the
			// crescent's lightness and the crescent was lost)
			$s = $start === $MIRROR[0] ? max(-1, min(1, $step)) : $step;
			$c = $PAL[max($start, min($start + $len - 1, $i + $s))];
		}
		$o[$y][$x] = $c;
	}
	return $o;
}
// The back view's ears (v2, S1b's second art review: two thin outward spikes read as horns): each spike becomes a
// small rounded ear; the head block of the standing source is found in every frame by template match.
const EAR_STAMP = [".##.", "#ig#", "#ig#", "#gg#"];
function earFix($px, $tpl) {
	[$tx0, $ty0, $tx1, $ty1] = [5, 2, 20, 12];
	[, , $fx1, $fy1] = bbox($px);
	$best = [-1, 0, 0];
	for ($oy = -$ty0; $oy <= $fy1; $oy++) for ($ox = -$tx0; $ox <= $fx1; $ox++) {
		$n = 0;
		for ($y = $ty0; $y <= $ty1; $y++) for ($x = $tx0; $x <= $tx1; $x++) {
			$a = $tpl[$y][$x] ?? null; $b = $px[$y + $oy][$x + $ox] ?? null;
			if ($a === $b) $n++;
		}
		if ($n > $best[0]) $best = [$n, $ox, $oy];
	}
	[$n, $ox, $oy] = $best;
	$cells = ($tx1 - $tx0 + 1) * ($ty1 - $ty0 + 1);
	if ($n < 0.85 * $cells) throw new Exception(sprintf('earFix: the head block matched only %d of %d cells', $n, $cells));
	$col = ['#' => OUTLINE, 'g' => [0x6d, 0x6a, 0x62], 'i' => [0x9a, 0x96, 0x8c]];
	foreach ([7, 16] as $ex) {
		for ($y = 2; $y <= 7; $y++) for ($x = $ex - 1; $x <= $ex + 4; $x++) unset($px[$y + $oy][$x + $ox]);
		foreach (EAR_STAMP as $j => $row) for ($i = 0; $i < 4; $i++) if ($row[$i] !== '.') $px[4 + $j + $oy][$ex + $i + $ox] = $col[$row[$i]];
	}
	foreach ($px as $y => $row) ksort($px[$y]);
	return [$px, $n, $cells, $ox, $oy];
}
// the mirror glass two steps brighter (v2: away from the front the accent was mostly its darkest blue)
function brightenGlass($px) {
	global $PAL, $MIRROR; $o = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$i = array_search($c, $PAL, true);
		if ($i !== false && $i >= $MIRROR[0] + 3 && $i < $MIRROR[0] + $MIRROR[1]) $c = $PAL[$i - 2];
		$o[$y][$x] = $c;
	}
	return $o;
}

// --- 3. the clean slant
// EPX / Scale2x on a dense grid of ints (-1 = empty): a corner of a pixel takes its two neighbours' colour where they
// agree and the other two differ, so a diagonal edge comes out smooth and a straight one unchanged
function epx($g) {
	$h = count($g); $w = count($g[0]); $o = [];
	for ($y = 0; $y < $h; $y++) {
		$o[2 * $y] = []; $o[2 * $y + 1] = [];
		for ($x = 0; $x < $w; $x++) {
			$P = $g[$y][$x]; $A = $y > 0 ? $g[$y - 1][$x] : -1; $B = $x < $w - 1 ? $g[$y][$x + 1] : -1;
			$C = $x > 0 ? $g[$y][$x - 1] : -1; $Dd = $y < $h - 1 ? $g[$y + 1][$x] : -1;
			$o[2 * $y][2 * $x] = ($C === $A && $C !== $Dd && $A !== $B) ? $A : $P;
			$o[2 * $y][2 * $x + 1] = ($A === $B && $A !== $C && $B !== $Dd) ? $B : $P;
			$o[2 * $y + 1][2 * $x] = ($Dd === $C && $Dd !== $B && $C !== $A) ? $C : $P;
			$o[2 * $y + 1][2 * $x + 1] = ($B === $Dd && $B !== $A && $Dd !== $C) ? $Dd : $P;
		}
	}
	return $o;
}
// the picture at 8x, kept with its grid origin (the dense grid has a 1-px empty margin)
function upscale8($px) {
	[$x0, $y0, $x1, $y1] = bbox($px);
	$W = $x1 - $x0 + 3; $H = $y1 - $y0 + 3;
	$g = array_fill(0, $H, array_fill(0, $W, -1));
	foreach ($px as $y => $row) foreach ($row as $x => $c) $g[$y - $y0 + 1][$x - $x0 + 1] = ($c[0] << 16) | ($c[1] << 8) | $c[2];
	return ['big' => epx(epx(epx($g))), 'gx' => $x0 - 1, 'gy' => $y0 - 1, 'W' => $W, 'H' => $H];
}
// the slant of an upscaled picture: an output pixel (x, y) is the 8x picture's colour at row y's middle and at the
// sub-column $off (0-7; 4 = the centre) of the upright point x + k (base - y)
function shearClean($up, $k, $base, $off) {
	$o = [];
	for ($gy = 0; $gy < $up['H']; $gy++) {
		$y = $gy + $up['gy']; $Y = $gy * 8 + 4; $row = $up['big'][$Y];
		$s = $k * ($base - $y);
		$xa = (int) floor($up['gx'] - $s) - 1; $xb = (int) ceil($up['gx'] + $up['W'] - $s) + 1;
		for ($x = $xa; $x <= $xb; $x++) {
			$X = (int) floor(($x + 0.5 + $s - $up['gx']) * 8 - 4 + $off);
			if ($X < 0 || $X >= $up['W'] * 8) continue;
			$v = $row[$X];
			if ($v >= 0) $o[$y][$x] = [($v >> 16) & 255, ($v >> 8) & 255, $v & 255];
		}
	}
	return $o;
}
// how ragged a silhouette is (the same measures as `boss-sprites art quality`): zigzag % + tips and notches per 100
// edge pixels; used to pick each direction's sub-pixel offset
function roughness($px) {
	$L = []; $R = [];
	ksort($px);
	foreach ($px as $y => $row) { $xs = array_keys($row); $L[] = min($xs); $R[] = max($xs); }
	$jog = 0; $steps = 0;
	foreach ([$L, $R] as $side) { $prev = null; for ($i = 1; $i < count($side); $i++) { $s = $side[$i] - $side[$i - 1]; $steps++; if ($prev !== null && $s !== 0 && $prev !== 0 && (($s > 0) !== ($prev > 0))) $jog++; $prev = $s; } }
	$edges = 0; $tips = 0; $notch = 0; $seen = [];
	foreach ($px as $y => $row) foreach ($row as $x => $_) {
		$n = 0; foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$dx, $dy]) if (isset($px[$y + $dy][$x + $dx])) $n++;
		if ($n < 4) $edges++;
		if ($n === 1) $tips++;
		foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$dx, $dy]) {
			$ex = $x + $dx; $ey = $y + $dy;
			if (isset($px[$ey][$ex]) || isset($seen["$ex,$ey"])) continue;
			$seen["$ex,$ey"] = 1; $m = 0;
			foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$fx, $fy]) if (isset($px[$ey + $fy][$ex + $fx])) $m++;
			if ($m >= 3) $notch++;
		}
	}
	return 100 * $jog / max(1, $steps) + 100 * ($tips + $notch) / max(1, $edges);
}

// --- 4. the brief's own four steps for the mane and the robe (1, 3, 5, 7 and the darkest, 9)
function posterize($px) {
	global $PAL, $RAMPS; $o = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$i = idxOf($c);
		foreach (['M', 'R'] as $r) {
			$s = $RAMPS[$r];
			if ($i >= $s && $i < $s + 9) { $step = $i - $s + 1; $to = [1 => 1, 2 => 1, 3 => 3, 4 => 3, 5 => 5, 6 => 5, 7 => 7, 8 => 7, 9 => 9][$step]; $c = $PAL[$s + $to - 1]; }
		}
		$o[$y][$x] = $c;
	}
	return $o;
}
// --- 7. the outline completed inside the silhouette, inside the 64 x 64 frame; a part 1 or 2 px wide (the staff) keeps
// its colour and gets the outline on its open sides (darkened inside, a 2-px staff became a black stick)
function outlineInside($px) {
	$o = $px; $N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
	$has = fn($x, $y) => isset($px[$y][$x]);
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (isDark($c)) continue;
		$open = []; foreach ($N4 as [$dx, $dy]) if (!$has($x + $dx, $y + $dy)) $open[] = [$dx, $dy];
		if (!$open) continue;
		$thin = (!$has($x - 1, $y) && (!$has($x + 1, $y) || !$has($x + 2, $y))) || (!$has($x + 1, $y) && !$has($x - 2, $y))
			|| (!$has($x, $y - 1) && (!$has($x, $y + 1) || !$has($x, $y + 2))) || (!$has($x, $y + 1) && !$has($x, $y - 2));
		$inward = false; foreach ($open as [$dx, $dy]) { $ix = $x - $dx; $iy = $y - $dy; if ($has($ix, $iy) && !isDark($px[$iy][$ix])) $inward = true; }
		if ($thin || !$inward) {
			foreach ($open as [$dx, $dy]) { $nx = $x + $dx; $ny = $y + $dy; if ($nx >= 0 && $ny >= 0 && $nx <= 63 && $ny <= 63) $o[$ny][$nx] = OUTLINE; }
		} else $o[$y][$x] = OUTLINE;
	}
	return $o;
}
// --- 7a. the outline tidied as pixel artists do (S1d; `boss-sprites art quality` counts both): a near-black pixel with
// one drawn neighbour or none in all 8 directions is a stray off the silhouette and goes (the outline beside a thin
// diagonal part, the staff, touches its neighbours only at corners and stays); in a 2 x 2 block of near-black edge
// pixels (a doubled corner) the pixel furthest inside takes the colour most of its other neighbours have, when they
// have one that is not near-black
function tidyOutline($px) {
	$edge = fn($p, $x, $y) => isset($p[$y][$x]) && !isset($p[$y - 1][$x], $p[$y + 1][$x], $p[$y][$x - 1], $p[$y][$x + 1]);
	$ol = fn($p, $x, $y) => $edge($p, $x, $y) && isDark($p[$y][$x]);
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (!isDark($c)) continue;
		$n = 0; for ($dy = -1; $dy <= 1; $dy++) for ($dx = -1; $dx <= 1; $dx++) if (($dx || $dy) && isset($px[$y + $dy][$x + $dx])) $n++;
		if ($n <= 1) unset($px[$y][$x]);
	}
	foreach ($px as $y => $row) foreach ($row as $x => $_) {
		if (!$ol($px, $x, $y) || !$ol($px, $x + 1, $y) || !$ol($px, $x, $y + 1) || !$ol($px, $x + 1, $y + 1)) continue;
		$best = null; $bn = -1;
		foreach ([[$x, $y], [$x + 1, $y], [$x, $y + 1], [$x + 1, $y + 1]] as [$cx, $cy]) {
			$n = 0; for ($dy = -1; $dy <= 1; $dy++) for ($dx = -1; $dx <= 1; $dx++) if (($dx || $dy) && isset($px[$cy + $dy][$cx + $dx])) $n++;
			if ($n > $bn) { $bn = $n; $best = [$cx, $cy]; }
		}
		[$cx, $cy] = $best; $count = [];
		for ($dy = -1; $dy <= 1; $dy++) for ($dx = -1; $dx <= 1; $dx++) {
			$q = $px[$cy + $dy][$cx + $dx] ?? null;
			if (($dx || $dy) && $q !== null && !isDark($q)) { $k = implode(',', $q); $count[$k] = ($count[$k] ?? 0) + 1; }
		}
		if ($count) { arsort($count); $px[$cy][$cx] = array_map('intval', explode(',', array_key_first($count))); }
	}
	return $px;
}
// --- 7a2. (S1d, the second review) a speck: a group of one or two drawn pixels that are not near-black and not the glow
// (eyes, crescent), cut off from every other part by the outline (a draft's remnant beside the new staff, a pixel boxed in
// under the chin): on the silhouette's edge it goes, inside it becomes outline
function dropSpecks($px) {
	$lit = fn($x, $y) => isset($px[$y][$x]) && !isDark($px[$y][$x]) && !in_array(matOf($px[$y][$x]), ['T', 'G'], true);
	$seen = []; $o = $px;
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (isset($seen["$x,$y"]) || !$lit($x, $y)) continue;
		$group = []; $todo = [[$x, $y]]; $seen["$x,$y"] = true;
		while ($todo) { // the whole group, every time (a part cut short would leave fake specks behind)
			[$cx, $cy] = array_pop($todo); $group[] = [$cx, $cy];
			for ($dy = -1; $dy <= 1; $dy++) for ($dx = -1; $dx <= 1; $dx++) {
				$nx = $cx + $dx; $ny = $cy + $dy;
				if (($dx || $dy) && !isset($seen["$nx,$ny"]) && $lit($nx, $ny)) { $seen["$nx,$ny"] = true; $todo[] = [$nx, $ny]; }
			}
		}
		if (count($group) > 2) continue;
		foreach ($group as [$gx, $gy]) {
			if (!isset($px[$gy - 1][$gx], $px[$gy + 1][$gx], $px[$gy][$gx - 1], $px[$gy][$gx + 1])) unset($o[$gy][$gx]);
			else $o[$gy][$gx] = OUTLINE;
		}
	}
	return $o;
}
// --- 7a3. (S1d, the second review) a 1-px crack of background between two outlines that runs 2 rows or more (where the
// staff passes close by the body) is filled: the staff and the body share one outline there, as CipSoft draws a staff
// held close
function fillCracks($px) {
	[$x0, $y0, $x1, $y1] = bbox($px);
	$gap = [];
	for ($y = $y0; $y <= $y1; $y++) for ($x = $x0 + 1; $x < $x1; $x++) {
		if (!isset($px[$y][$x]) && isset($px[$y][$x - 1], $px[$y][$x + 1]) && isDark($px[$y][$x - 1]) && isDark($px[$y][$x + 1])) $gap[$y][$x] = true;
	}
	$o = $px;
	foreach ($gap as $y => $row) foreach ($row as $x => $_) if (isset($gap[$y - 1][$x]) || isset($gap[$y + 1][$x])) $o[$y][$x] = OUTLINE;
	foreach ($o as $y => $row) ksort($o[$y]);
	return $o;
}
// --- 7b. the bone re-shaded (S1d: the drafts' skulls and hands were a speckle of close bone values): the light bone steps
// (B1-B5) become three flat tones by where each pixel faces, light from the top left: a pixel whose neighbour above or
// to the left is not bone is lit (B1), one whose neighbour below or to the right is not bone is in shadow (B5), the
// rest and both at once B3; the dark bone steps (B6-B9: sockets, teeth gaps, crevices) stay as drawn
function reshadeBone($px) {
	global $PAL, $RAMPS; $o = $px; $b = $RAMPS['B'];
	$bone = function ($x, $y) use ($px, $b) { if (!isset($px[$y][$x])) return false; $i = idxOf($px[$y][$x]); return $i >= $b && $i < $b + 9; };
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$i = idxOf($c);
		if ($i < $b || $i >= $b + 5) continue;
		$lit = !$bone($x - 1, $y) || !$bone($x, $y - 1);
		$shade = !$bone($x + 1, $y) || !$bone($x, $y + 1);
		$o[$y][$x] = $PAL[$b + (($lit && !$shade) ? 0 : (($shade && !$lit) ? 4 : 2))];
	}
	return $o;
}
// --- 7c. hair locks on a mane (S1d: the back view's mane was one flat grey mass): inside a box, the mane's pixels (the M
// ramp) become locks along her slant (x moves right by k per row going down), each lit on its left edge (M1), M3, M5,
// shaded on its right edge (M7), widths varying, the highlights broken every few rows so it reads shaggy, not combed;
// the part of the mane away from the light one tone darker. $dx, $dy move the pattern with the mane (walking frames).
function maneLocks($px, $box, $k, $widths, $split, $dx = 0, $dy = 0) {
	global $PAL, $RAMPS; $m = $RAMPS['M'];
	[$bx0, $by0, $bx1, $by1] = [$box[0] + $dx, $box[1] + $dy, $box[2] + $dx, $box[3] + $dy];
	// (a near-black mane pixel on the silhouette's edge is its outline: kept)
	$isMane = function ($x, $y) use ($px, $m) { if (!isset($px[$y][$x]) || (isDark($px[$y][$x]) && isEdge($px, $x, $y))) return false; $i = idxOf($px[$y][$x]); return $i >= $m && $i < $m + 9; };
	$bounds = []; $u = $bx0 - $k * ($by1 - $by0) - 2; $i = 0;
	while ($u <= $bx1 + 2) { $bounds[] = $u; $u += $widths[$i++ % count($widths)]; }
	$minX = $bx1; $maxX = $bx0;
	for ($y = $by0; $y <= $by1; $y++) for ($x = $bx0; $x <= $bx1; $x++) if ($isMane($x, $y)) { $minX = min($minX, $x); $maxX = max($maxX, $x); }
	$o = $px;
	for ($y = $by0; $y <= $by1; $y++) for ($x = $bx0; $x <= $bx1; $x++) {
		if (!$isMane($x, $y)) continue;
		$uu = $x - $k * ($y - $by0);
		$j = 0; while ($j + 1 < count($bounds) && $bounds[$j + 1] <= $uu) $j++;
		$w = ($bounds[$j + 1] ?? $bounds[$j] + 4) - $bounds[$j]; $p = (int) floor($uu - $bounds[$j]);
		$t = $p === 0 ? 0 : ($p >= $w - 1 ? 3 : ($p === 1 ? 1 : 2));
		if ($t === 0 && intdiv($y - $by0 + 3 * $j, 4) % 3 === 2) $t = 1;
		if ($t === 3 && intdiv($y - $by0 + 2 * $j, 3) % 4 === 3) $t = 2;
		if ($x > $minX + $split * ($maxX - $minX)) $t = min(3, $t + 1);
		$o[$y][$x] = $PAL[$m + [0, 2, 4, 6][$t]];
	}
	return $o;
}
// 7d. the mane in shadow where it meets the face (S1d; the owner, 2026-10-07: the original small face kept; the lit
// hair locks beside it had made it blend into the mane, which the original drew dark around the face): inside the head's
// $box, a mane pixel touching bone takes the mane's dark tone
function faceShadow($px, $box) {
	$o = $px;
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if ($x < $box[0] || $x > $box[2] || $y < $box[1] || $y > $box[3] || matOf($c) !== 'M' || isDark($c)) continue;
		for ($dy = -1; $dy <= 1; $dy++) for ($dx = -1; $dx <= 1; $dx++) {
			if (($dx || $dy) && isset($px[$y + $dy][$x + $dx]) && matOf($px[$y + $dy][$x + $dx]) === 'B') { $o[$y][$x] = tone('M', 7); break 2; }
		}
	}
	return $o;
}
// where a walking frame's mane sits against the standing frame's (+-3): the most mane pixels on mane pixels
function maneOffset($frame, $standing, $box) {
	global $RAMPS; $m = $RAMPS['M'];
	$isM = function ($p, $x, $y) use ($m) { if (!isset($p[$y][$x])) return false; $i = idxOf($p[$y][$x]); return $i >= $m && $i < $m + 9; };
	$best = [-1, 0, 0];
	for ($dy = -3; $dy <= 3; $dy++) for ($dx = -3; $dx <= 3; $dx++) {
		$n = 0;
		for ($y = $box[1]; $y <= $box[3]; $y++) for ($x = $box[0]; $x <= $box[2]; $x++) if ($isM($standing, $x, $y) && $isM($frame, $x + $dx, $y + $dy)) $n++;
		if ($n > $best[0]) $best = [$n, $dx, $dy];
	}
	return $best;
}
// --- the second pass (S1d, after the first independent art review): one set of materials and one light in every view
// a pixel's material in palette-ext.png: # outline, B bone, M mane, R robe, Z bronze, T moon glow, G mirror glass
function matOf($c) {
	$i = idxOf($c);
	if ($i < 0) return '?';
	if ($i === 0) return '#';
	foreach (['B' => 1, 'M' => 10, 'R' => 19, 'Z' => 28, 'T' => 37] as $m => $s) if ($i >= $s && $i < $s + 9) return $m;
	return 'G';
}
function tone($m, $step) { global $PAL; return $PAL[['B' => 1, 'M' => 10, 'R' => 19, 'Z' => 28, 'T' => 37, 'G' => 46][$m] + $step - 1]; }
function stepOf($c) { $i = idxOf($c); foreach ([1, 10, 19, 28, 37] as $s) if ($i >= $s && $i < $s + 9) return $i - $s + 1; return $i - 45; }
// 11. a pixel of one material alone among another (the reviewer's strays: mane grey in a hand, red in a palm, bone in
// the mane): it takes the material most of its 8 neighbours have, in that material's middle tone; the glow, the glass,
// the outline and any pixel with a neighbour of its own material stay
function strayFix($px) {
	$o = $px; $mid = ['B' => 3, 'M' => 5, 'R' => 3, 'Z' => 4];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$m = matOf($c);
		if (!isset($mid[$m]) || (isDark($c) && isEdge($px, $x, $y))) continue; // near-black on the edge is outline, kept
		$same = false; $count = [];
		foreach ([[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]] as [$dx, $dy]) {
			if (!isset($px[$y + $dy][$x + $dx])) continue;
			$n = matOf($px[$y + $dy][$x + $dx]);
			if ($n === $m) { $same = true; break; }
			if (isset($mid[$n])) $count[$n] = ($count[$n] ?? 0) + 1;
		}
		if ($same || !$count) continue;
		arsort($count); $top = array_key_first($count);
		if ($count[$top] >= 3) $o[$y][$x] = tone($top, $mid[$top]);
	}
	return $o;
}
// 12. the robe in fold bands (the reviewer: 1-px pinstripes, and east and west in the darkest reds): a crease is a dark
// robe pixel (R7-R9) in a run of 3 rows or more along the fall; between creases each row's run of robe is a fold band,
// R1 on its left (lit) edge, R5 on its right edge, R3 between (a 1-px band R3); the robe's right third one tone darker
function robeBands($px) {
	$o = $px;
	// (a near-black red, R8 or R9, on the silhouette's edge is its outline: kept as it is; inside, it is a fold)
	$isR = fn($x, $y) => isset($px[$y][$x]) && matOf($px[$y][$x]) === 'R' && !(isDark($px[$y][$x]) && isEdge($px, $x, $y));
	$dark = fn($x, $y) => $isR($x, $y) && stepOf($px[$y][$x]) >= 7;
	$crease = [];
	foreach ($px as $y => $row) foreach ($row as $x => $_) {
		if (!$dark($x, $y)) continue;
		$up = $dark($x, $y - 1) || $dark($x - 1, $y - 1); $down = $dark($x, $y + 1) || $dark($x + 1, $y + 1);
		$up2 = $up && ($dark($x, $y - 2) || $dark($x - 1, $y - 2) || $dark($x - 2, $y - 2));
		$down2 = $down && ($dark($x, $y + 2) || $dark($x + 1, $y + 2) || $dark($x + 2, $y + 2));
		if (($up && $down) || $up2 || $down2) $crease[$y][$x] = true;
	}
	// a fold line is 1 px wide, its shaded (right) edge; the rest of a wider dark area joins the fold bands (the reviewer:
	// the profiles' robes were a third in the darkest red, their drafts' folds 2-4 px wide)
	foreach ($crease as $y => $row) foreach ($row as $x => $_) if (isset($crease[$y][$x + 1])) unset($crease[$y][$x]);
	// and fold lines at least 4 px apart, so every band between them is 3 px or wider (lit, middle, shaded; the east skirt was 1-px stripes)
	foreach ($crease as $y => $row) {
		$xs = array_keys($row); rsort($xs); $last = null;
		foreach ($xs as $x) { if ($last !== null && $last - $x < 4) unset($crease[$y][$x]); else $last = $x; }
	}
	$x0 = PHP_INT_MAX; $x1 = PHP_INT_MIN;
	foreach ($px as $y => $row) foreach ($row as $x => $c) if (matOf($c) === 'R') { $x0 = min($x0, $x); $x1 = max($x1, $x); }
	foreach ($px as $y => $row) {
		$xs = array_keys($row); sort($xs);
		$run = [];
		$flush = function () use (&$run, &$o, $y, $x0, $x1) {
			$n = count($run);
			foreach ($run as $i => $x) {
				$t = $n === 1 ? 3 : ($i === 0 ? 1 : ($i === $n - 1 ? 5 : 3));
				if ($x1 > $x0 && $x > $x0 + 0.66 * ($x1 - $x0)) $t = min(5, $t + 2);
				$o[$y][$x] = tone('R', $t);
			}
			$run = [];
		};
		foreach ($xs as $x) {
			if ($isR($x, $y) && !isset($crease[$y][$x])) {
				if ($run && end($run) !== $x - 1) $flush();
				$run[] = $x;
			} else {
				if ($run) $flush();
				if (isset($crease[$y][$x])) $o[$y][$x] = tone('R', 7);
			}
		}
		if ($run) $flush();
	}
	return $o;
}
// 13. bronze lit by where it faces, as the bone (the reviewer: east, west and north had near-black browns where the
// front has the light bronze): lit Z2, middle Z4, shadow Z6; nothing darker than Z6 (the outline does the dark)
function shadeBronze($px) {
	$o = $px;
	$isZ = fn($x, $y) => isset($px[$y][$x]) && matOf($px[$y][$x]) === 'Z';
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (matOf($c) !== 'Z') continue;
		$lit = !$isZ($x - 1, $y) || !$isZ($x, $y - 1);
		$shade = !$isZ($x + 1, $y) || !$isZ($x, $y + 1);
		$o[$y][$x] = tone('Z', ($lit && !$shade) ? 2 : (($shade && !$lit) ? 6 : 4));
	}
	return $o;
}
// 14. the bone's brightest tone kept for the skull (the reviewer: a dozen cream specks as bright as the face competed
// with it): below the head (row $neck and down) bone takes B3 lit, B5 middle, B6 shadow
function dimBodyBone($px, $neck) {
	$o = $px; $map = [1 => 3, 2 => 3, 3 => 5, 4 => 5, 5 => 6];
	foreach ($px as $y => $row) if ($y >= $neck) foreach ($row as $x => $c) {
		if (matOf($c) !== 'B') continue;
		$s = stepOf($c);
		if (isset($map[$s])) $o[$y][$x] = tone('B', $map[$s]);
	}
	return $o;
}
// 15. a walking frame's bob (the reviewer: the front and back walks glided, the head and the mirror never moved): every
// row above $hip moves down $by px (the row at $hip is taken by the one above it; the feet stay on the ground line)
function bob($px, $hip, $by) {
	if ($by <= 0) return $px;
	$o = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if ($y < $hip) $o[$y + $by][$x] = $c;
		elseif ($y >= $hip + $by) $o[$y][$x] = $c;
	}
	return $o;
}
// 16. the moon mirror as one design in every view (the art reviewer: four different mirrors; the drafts drew blue glass
// with a pale crescent in a bronze rim, and the palette lock had turned the crescent to bone in the front and the glass
// to mane grey in the profiles): inside $box (the mirror without the staff's fitting) the pixels that are not outline
// are the mirror; its edge ring is the rim, bronze lit by where it faces (Z2 up and left, Z6 down and right, Z4 both or
// neither); the light pixels inside it (the glow's, the bone's) are the crescent, T2, its top-left pixel T1; the rest is
// the glass, G2 against the rim's lit side, G4 against its shaded side, G3 between
function repaintMirror($px, $box) {
	[$x0, $y0, $x1, $y1] = $box;
	$in = fn($x, $y) => $x >= $x0 && $x <= $x1 && $y >= $y0 && $y <= $y1 && isset($px[$y][$x]) && !isDark($px[$y][$x]);
	$ring = []; $cres = []; $glass = [];
	for ($y = $y0; $y <= $y1; $y++) for ($x = $x0; $x <= $x1; $x++) {
		if (!$in($x, $y)) continue;
		if (!$in($x - 1, $y) || !$in($x + 1, $y) || !$in($x, $y - 1) || !$in($x, $y + 1)) { $ring[$y][$x] = true; continue; }
		$m = matOf($px[$y][$x]); $s = stepOf($px[$y][$x]);
		if (($m === 'T' && $s <= 5) || ($m === 'B' && $s <= 5)) $cres[$y][$x] = true; else $glass[$y][$x] = true;
	}
	$o = $px;
	foreach ($ring as $y => $row) foreach ($row as $x => $_) {
		$lit = !$in($x - 1, $y) || !$in($x, $y - 1); $shade = !$in($x + 1, $y) || !$in($x, $y + 1);
		$o[$y][$x] = tone('Z', ($lit && !$shade) ? 2 : (($shade && !$lit) ? 6 : 4));
	}
	foreach ($glass as $y => $row) foreach ($row as $x => $_) {
		$lit = isset($ring[$y][$x - 1]) || isset($ring[$y - 1][$x]); $shade = isset($ring[$y][$x + 1]) || isset($ring[$y + 1][$x]);
		$o[$y][$x] = tone('G', ($lit && !$shade) ? 2 : (($shade && !$lit) ? 4 : 3));
	}
	$first = null;
	foreach ($cres as $y => $row) foreach ($row as $x => $_) { $o[$y][$x] = tone('T', 2); if ($first === null || $y + $x < $first[0] + $first[1]) $first = [$y, $x]; }
	if ($first) $o[$first[0]][$first[1]] = tone('T', 1);
	// the rim outlined where the draft left it open to the background
	foreach ($ring as $y => $row) foreach ($row as $x => $_) foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$dx, $dy]) {
		if (!isset($px[$y + $dy][$x + $dx]) && $x + $dx >= 0 && $x + $dx <= 63 && $y + $dy >= 0) $o[$y + $dy][$x + $dx] = OUTLINE;
	}
	return $o;
}
// where a walking frame's mirror sits against the standing frame's (+-4): the most glass and glow pixels on glass and
// glow pixels
function mirrorOffset($frame, $standing, $box) {
	$lit = fn($p, $x, $y) => isset($p[$y][$x]) && in_array(matOf($p[$y][$x]), ['G', 'T'], true);
	$best = [-1, 0, 0];
	for ($dy = -4; $dy <= 4; $dy++) for ($dx = -4; $dx <= 4; $dx++) {
		$n = 0;
		for ($y = $box[1]; $y <= $box[3]; $y++) for ($x = $box[0]; $x <= $box[2]; $x++) if ($lit($standing, $x, $y) && $lit($frame, $x + $dx, $y + $dy)) $n++;
		if ($n > $best[0]) $best = [$n, $dx, $dy];
	}
	return $best;
}
// 17. the staff as one material in every view (the art reviewer: bone, bronze, robe reds and greys along it, 1 px in three
// views and 2 px in the back view, and no outline between it and the front's mane): per frame, its line fitted on the
// rows where it stands clear (the outermost run on its side, 1-2 px wide, near the standing frame's line moved with the
// mirror), then redrawn 2 px wide from below the mirror to its tip, the lit side B3 and the shaded side B5, a bronze ring
// (Z3 over Z6) every 8 rows, with its own outline; the rows where her hand holds it are left to the hand
function outerRun($px, $y, $side) {
	if (!isset($px[$y])) return null;
	$xs = array_keys($px[$y]); if ($side === 'l') sort($xs); else rsort($xs);
	$run = []; $prev = null;
	foreach ($xs as $x) {
		if ($prev !== null && abs($x - $prev) > 1) { if ($run) break; }
		$prev = $x;
		if (isDark($px[$y][$x])) { if ($run) break; continue; }
		$run[] = $x;
	}
	return $run ? [min($run), max($run)] : null;
}
function repaintStaff($px, $side, $ya, $tip, $skip, $guide) {
	$pts = [];
	for ($y = $ya; $y <= $tip; $y++) {
		if ($y >= $skip[0] && $y <= $skip[1]) continue;
		$r = outerRun($px, $y, $side);
		if (!$r || $r[1] - $r[0] > 1) continue;
		$c = ($r[0] + $r[1]) / 2;
		if (abs($c - ($guide[0] + $guide[1] * ($y - $ya))) > 3) continue;
		$pts[] = [$y, $c];
	}
	if (count($pts) < 10) throw new Exception(sprintf('repaintStaff: only %d rows of the staff found', count($pts)));
	$n = count($pts); $sy = $sc = $syy = $syc = 0;
	foreach ($pts as [$y, $c]) { $sy += $y; $sc += $c; $syy += $y * $y; $syc += $y * $c; }
	$q = ($n * $syc - $sy * $sc) / ($n * $syy - $sy * $sy); $p = ($sc - $q * $sy) / $n;
	$o = $px;
	for ($y = $ya; $y <= $tip + 1; $y++) {
		$X = (int) round($p + $q * $y - 0.5); // the staff's left pixel
		// below the tip: the outline under both of the tip's pixels
		if ($y === $tip + 1) { $Xt = (int) round($p + $q * $tip - 0.5); foreach ([$Xt, $Xt + 1] as $x) $o[$y][$x] = OUTLINE; ksort($o[$y]); break; }
		if ($y >= $skip[0] && $y <= $skip[1]) continue;
		if ($side === 'r') for ($x = $X + 3; $x <= $X + 5; $x++) unset($o[$y][$x]);
		else for ($x = $X - 4; $x <= $X - 2; $x++) unset($o[$y][$x]);
		$ring = ($y - $ya) % 8;
		[$l, $r] = $ring === 3 ? [tone('Z', 3), tone('Z', 3)] : ($ring === 4 ? [tone('Z', 6), tone('Z', 6)] : [tone('B', 3), tone('B', 5)]);
		$o[$y][$X - 1] = OUTLINE; $o[$y][$X] = $l; $o[$y][$X + 1] = $r; $o[$y][$X + 2] = OUTLINE;
		ksort($o[$y]);
	}
	return [$o, $p, $q];
}
// 18. the back view's hem without its bronze band (the art reviewer: the hem trim only in that view; the front and
// profile drafts drew a plain tattered hem): from row $y0 down, right of the staff, a bronze pixel or a near-black one
// with drawn pixels on all four sides (the band's inner lines, not the silhouette's outline) takes the robe colour
// nearest above it in its column
function dropHemTrim($px, $y0, $staffP, $staffQ) {
	$o = $px;
	for ($y = $y0; $y <= 62; $y++) {
		if (!isset($px[$y])) continue;
		$xmin = $staffP + $staffQ * $y + 3;
		foreach ($px[$y] as $x => $c) {
			if ($x < $xmin) continue;
			$inner = isDark($c) && isset($px[$y - 1][$x], $px[$y + 1][$x], $px[$y][$x - 1], $px[$y][$x + 1]);
			if (matOf($c) !== 'Z' && !$inner) continue;
			$fill = tone('R', 5);
			for ($k = 1; $k <= 4; $k++) if (isset($o[$y - $k][$x]) && matOf($o[$y - $k][$x]) === 'R') { $fill = $o[$y - $k][$x]; break; }
			$o[$y][$x] = $fill;
		}
	}
	return $o;
}
// 19. the back view's bronze line beside the staff gone (the art reviewer's "parallel strips": the draft's 2-px bronze
// staff left a bronze line along the robe's edge next to the new staff): bronze within 4 px inside of the staff's line,
// from row $y0 to $y1, takes the robe's lit tone
function dropStaffStrip($px, $p, $q, $y0, $y1, $side) {
	$o = $px;
	for ($y = $y0; $y <= $y1; $y++) {
		$X = (int) round($p + $q * $y - 0.5);
		[$a, $b] = $side === 'l' ? [$X + 2, $X + 6] : [$X - 5, $X - 1];
		for ($x = $a; $x <= $b; $x++) if (isset($o[$y][$x]) && matOf($o[$y][$x]) === 'Z') $o[$y][$x] = tone('R', 1);
	}
	return $o;
}
// --- 8. the rim light for the east side: inside the outline, the top-left edge of every part one tone lighter and the
// bottom-right edge one tone darker (a tone is 2 steps of the mane's and robe's 9, so they stay on the brief's four, 1
// step of the bronze's; the bone is lit by 7b already; only within a ramp of palette-ext.png: the glow and the outline
// unchanged)
function rimLight($px) {
	global $PAL, $RAMPS; $o = $px;
	$open = fn($x, $y) => !isset($px[$y][$x]) || isDark($px[$y][$x]);
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (isDark($c)) continue;
		$i = idxOf($c); $ramp = null;
		foreach (['M', 'R', 'Z'] as $r) if ($i >= $RAMPS[$r] && $i < $RAMPS[$r] + 9) $ramp = $RAMPS[$r];
		if ($ramp === null) continue;
		$step = ($ramp === $RAMPS['M'] || $ramp === $RAMPS['R']) ? 2 : 1;
		$lit = $open($x - 1, $y) || $open($x, $y - 1);
		$shade = $open($x + 1, $y) || $open($x, $y + 1);
		if ($lit && !$shade) $o[$y][$x] = $PAL[max($ramp, $i - $step)];
		elseif ($shade && !$lit) $o[$y][$x] = $PAL[min($ramp + 8, $i + $step)];
	}
	return $o;
}
// --- 9. the hand maps
function readMap($file) {
	global $PAL; static $codes = null;
	if ($codes === null) {
		$names = array_merge(['##'], array_map(fn($i) => "B$i", range(1, 9)), array_map(fn($i) => "M$i", range(1, 9)), array_map(fn($i) => "R$i", range(1, 9)), array_map(fn($i) => "Z$i", range(1, 9)), array_map(fn($i) => "T$i", range(1, 9)), array_map(fn($i) => "G$i", range(1, 7)));
		foreach ($names as $i => $n) $codes[$n] = $PAL[$i];
	}
	$lines = file($file, FILE_IGNORE_NEW_LINES);
	if (!preg_match('/^x0=(\d+)/', $lines[0], $m)) throw new Exception(basename($file) . ': the first line must start with x0=<column>');
	$x0 = (int) $m[1]; $cells = [];
	// "rigid" after the column: a small part that moves as one with the head (an eye, a face): carried whole
	$cells['rigid'] = (bool) preg_match('/^x0=\d+\s+rigid\b/', $lines[0]);
	foreach (array_slice($lines, 1) as $line) {
		if (!preg_match('/^\s*(\d+)\s+(.*)$/', $line, $mm)) continue;
		foreach (preg_split('/\s+/', trim($mm[2])) as $i => $cell) {
			if ($cell === '__') continue; // the pixel under it kept
			if ($cell === '..') { $cells[(int) $mm[1]][$x0 + $i] = null; continue; }
			if (!isset($codes[$cell])) throw new Exception(basename($file) . " row {$mm[1]}: unknown code '$cell'");
			$cells[(int) $mm[1]][$x0 + $i] = $codes[$cell];
		}
	}
	return $cells;
}
function pasteMap($px, $cells, $dx = 0, $dy = 0, $under = null, $base = null) {
	$rigid = $cells['rigid'] ?? false; unset($cells['rigid']);
	foreach ($cells as $y => $row) foreach ($row as $x => $c) {
		$ty = $y + $dy; $tx = $x + $dx;
		// carried into a walking frame: only where it holds what the standing frame held under the map (a rigid part:
		// whole, at the offset where the head matches)
		if ($under !== null && !$rigid && ($px[$ty][$tx] ?? null) !== ($base[$y][$x] ?? null)) continue;
		if ($c === null) unset($px[$ty][$tx]); else $px[$ty][$tx] = $c;
	}
	return $px;
}
// where a walking frame's head sits against the standing frame's: the offset (+-4) where the most pixels of the
// map's area agree
function headOffset($frame, $standing, $cells, $pad = 0) {
	unset($cells['rigid']);
	// a small map is matched over its area grown by $pad pixels on every side (an eye alone is too small to place)
	$area = [];
	foreach ($cells as $y => $row) foreach ($row as $x => $_) for ($py = -$pad; $py <= $pad; $py++) for ($qx = -$pad; $qx <= $pad; $qx++) $area[$y + $py][$x + $qx] = true;
	$best = [-1, 0, 0];
	for ($dy = -4; $dy <= 4; $dy++) for ($dx = -4; $dx <= 4; $dx++) {
		$n = 0;
		foreach ($area as $y => $row) foreach ($row as $x => $_) if (($frame[$y + $dy][$x + $dx] ?? null) === ($standing[$y][$x] ?? null)) $n++;
		if ($n > $best[0]) $best = [$n, $dx, $dy];
	}
	return $best;
}
function save($px, $path) {
	$im = imagecreatetruecolor(64, 64);
	imagealphablending($im, false); imagesavealpha($im, true);
	imagefill($im, 0, 0, imagecolorallocatealpha($im, 0, 0, 0, 127));
	foreach ($px as $y => $row) foreach ($row as $x => [$r, $g, $b]) {
		if ($x < 0 || $y < 0 || $x > 63 || $y > 63) throw new Exception(basename($path) . ": pixel $x,$y outside 64 x 64");
		imagesetpixel($im, $x, $y, imagecolorallocatealpha($im, $r, $g, $b, 0));
	}
	imagepng($im, $path, 9);
}

// --- 1-2: sources per direction, the walk aligned to the standing picture; mirrored directions after (v2)
$set = [];
foreach ($SRC as $d => $s) {
	if (isset($s['mirror'])) continue;
	$idle = load("$D/{$s['idle']}");
	$walk = []; for ($p = 0; $p < 8; $p++) $walk[] = load(sprintf("$D/{$s['walk']}", ($s['pick'] ?? range(0, 7))[$p]));
	if (!empty($s['remap'])) {
		$re = function ($px) use ($s) { foreach ($px as $y => $row) foreach ($row as $x => $c) { $k = ($c[0] << 16) | ($c[1] << 8) | $c[2]; if (isset($s['remap'][$k])) $px[$y][$x] = $s['remap'][$k]; } return $px; };
		$idle = $re($idle); $walk = array_map($re, $walk);
	}
	if (!empty($s['ears'])) {
		$tpl = $idle;
		foreach (array_merge([-1], range(0, 7)) as $p) {
			[$fixed, $n, $cells, $ox, $oy] = earFix($p < 0 ? $idle : $walk[$p], $tpl);
			if ($p < 0) $idle = $fixed; else $walk[$p] = $fixed;
		}
		printf("%s: ears rounded in the standing frame and the 8 walking frames\n", $d);
	}
	[$dx, $dy] = align($idle, $walk[0]);
	foreach ($walk as $p => $w) $walk[$p] = shift($w, $dx, $dy);
	printf("%s: walk aligned by %+d,%+d\n", $d, $dx, $dy);
	if (!empty($s['flip'])) { $idle = mirror($idle); $walk = array_map('mirror', $walk); }
	$set[$d] = ['idle' => $idle, 'walk' => $walk];
}
foreach ($SRC as $d => $s) if (isset($s['mirror'])) $set[$d] = ['idle' => mirror($set[$s['mirror']]['idle']), 'walk' => array_map('mirror', $set[$s['mirror']]['walk'])];
// --- 2-10 per direction
$PULSE = [0, -1, -2, -3, -2, -1, 0, 1]; // ramp steps per standing phase (negative = brighter), 8 x 120 ms
foreach (['n', 'e', 's', 'w'] as $d) {
	$base = bbox($set[$d]['idle'])[3];
	$glass = fn($px) => $d === 's' ? $px : brightenGlass($px);
	$upIdle = upscale8(palettize($set[$d]['idle']));
	$upWalk = array_map(fn($w) => upscale8(palettize($w)), $set[$d]['walk']);
	// one sub-pixel offset for the direction: the standing picture's roughest measures lowest (ties: the centre, 4)
	if (isset($FORCED[$d])) $off = $FORCED[$d];
	else {
		$scores = [];
		// (measured 24 px to the right: the slant moves the top up to 23 px left of the draft's x 0, the frame starts at 0)
		foreach ([4, 3, 5, 2, 6, 1, 7, 0] as $o) $scores[$o] = roughness(outlineInside(shift(shearClean($upIdle, $KALL, $base, $o), 24, 0)));
		$off = array_search(min($scores), $scores, true);
		printf("%s: sub-pixel offset %d (roughness %s)\n", $d, $off, implode(' ', array_map(fn($o) => "$o:" . round($scores[$o], 1), array_keys($scores))));
	}
	$idleP = $glass(posterize(shearClean($upIdle, $KALL, $base, $off)));
	$walkP = array_map(fn($u) => $glass(posterize(shearClean($u, $KALL, $base, $off))), $upWalk);
	// 6. placement: the standing base centred on $BASEX (v2); one shift for all 16 frames, the standing frame's feet on
	// row 62 in every direction (S1d second pass: the front stood 2 px above the others, so she hopped when turning); a
	// walking frame whose stepping foot reaches below row 62 has its feet (its lowest 6 rows) raised onto it
	$fb = bbox($idleP)[3]; $bx0 = PHP_INT_MAX; $bx1 = PHP_INT_MIN;
	foreach ($idleP as $y => $row) if ($y > $fb - 6) foreach ($row as $x => $_) { $bx0 = min($bx0, $x); $bx1 = max($bx1, $x); }
	$ux0 = PHP_INT_MAX; $ux1 = PHP_INT_MIN;
	foreach (array_merge([$idleP], $walkP) as $f) { [$a, , $c] = bbox($f); $ux0 = min($ux0, $a); $ux1 = max($ux1, $c); }
	$dx = (int) round($BASEX - ($bx0 + $bx1) / 2);
	if ($ux1 + $dx > 62) $dx = 62 - $ux1; // keep the right edge inside the frame with room for its outline
	$dy = 62 - $fb;
	foreach ($walkP as $p => $w) {
		$ex = bbox($w)[3] + $dy - 62;
		if ($ex <= 0) continue;
		$bot = bbox($w)[3]; $o = [];
		foreach ($w as $y => $row) foreach ($row as $x => $c) { if ($y < $bot - 5) $o[$y][$x] = $c; }
		foreach ($w as $y => $row) if ($y >= $bot - 5) foreach ($row as $x => $c) $o[$y - $ex][$x] = $c;
		$walkP[$p] = $o;
		printf("%s: walk %d's feet raised %d px onto the ground line\n", $d, $p, $ex);
	}
	$dyOf = fn($f) => $dy;
	foreach (array_merge([$idleP], $walkP) as $f) if ($ux0 + $dx < 1 || bbox($f)[1] + $dy < 1) throw new Exception(sprintf("%s: the frames leave the 64 x 64 frame after a lean of %.2f; lower k", $d, $KALL));
	printf("%s: k %.2f, frames x %d-%d, the base x %d-%d (centre %.1f), the standing feet on row 62\n", $d, $KALL, $ux0 + $dx, $ux1 + $dx, $bx0 + $dx, $bx1 + $dx, ($bx0 + $bx1) / 2 + $dx);
	// the head's lowest row in the placed standing frame (bone brighter than B3 only above it, step 14)
	$neck = $NECK[$d];
	$finish = function ($px, $dy) use ($d, $dx, $neck) {
		$px = tidyOutline(outlineInside(shift($px, $dx, $dy)));
		$px = shadeBronze(robeBands(strayFix($px)));
		$px = dimBodyBone(reshadeBone($px), $neck);
		return $d === 'e' ? rimLight($px) : $px;
	};
	$idleF = $finish($idleP, $dyOf($idleP));
	$walkF = [];
	foreach ($walkP as $p => $w) $walkF[$p] = $finish($w, $dyOf($w));
	// 16. the mirror repainted as one design, in each walking frame where its glass is
	$mb = $MIRRORBOX[$d];
	foreach ($walkF as $p => $f) {
		[$n, $mx, $my] = mirrorOffset($f, $idleF, $mb);
		$walkF[$p] = repaintMirror($f, [$mb[0] + $mx, $mb[1] + $my, $mb[2] + $mx, $mb[3] + $my]);
	}
	$idleF = repaintMirror($idleF, $mb);
	// 15. the front's and the back's walks bob once a step, smoothly, as a walk does: the upper body 0, 1, 2, 1 px lower,
	// twice a cycle, lowest where the stance is widest (the phase that best follows the feet; every step moves, so the
	// walk neither glides nor lurches)
	$drops = []; // (per direction: the profiles have no bob)
	if (isset($BOB[$d])) {
		$stance = [];
		foreach ($walkF as $p => $f) { $xs = []; foreach ($f as $y => $row) if ($y >= 59) foreach ($row as $x => $_) $xs[] = $x; $stance[$p] = max($xs) - min($xs); }
		$best = -1; $drops = [];
		for ($ph = 0; $ph < 4; $ph++) {
			$try = []; $score = 0;
			foreach ($stance as $p => $w) { $try[$p] = [0, 1, 2, 1][($p + $ph) % 4]; $score += $try[$p] * $w; }
			if ($score > $best) { $best = $score; $drops = $try; }
		}
		foreach ($drops as $p => $by) $walkF[$p] = bob($walkF[$p], $BOB[$d], $by);
		printf("%s: walk bob %s px (stances %s px)\n", $d, implode(' ', $drops), implode(' ', $stance));
	}
	// 7c. hair locks on every direction's mane (S1d: first the back view's flat mass, then, after the review, every view)
	if (isset($LOCKS[$d])) {
		$L = $LOCKS[$d];
		foreach ($walkF as $p => $f) {
			// the front and back walks: the locks move with the bob, as the hair does (the second review: a searched
			// offset re-phased the stripes every frame, and the back view's mane crawled, 56-73% of it changing a step)
			[$n, $mx, $my] = isset($drops[$p]) ? [0, 0, $drops[$p]] : maneOffset($f, $idleF, $L['box']);
			$walkF[$p] = maneLocks($f, $L['box'], $KALL, $L['widths'], $L['split'], $mx, $my);
		}
		$idleF = maneLocks($idleF, $L['box'], $KALL, $L['widths'], $L['split']);
		printf("%s: hair locks painted on the mane (standing and walking)\n", $d);
	}
	// 7d. the hood's shadow around the face (the face moves with the head: the same box, offset like the mirror)
	if (isset($FACEBOX[$d])) {
		foreach ($walkF as $p => $f) {
			[$n, $mx, $my] = mirrorOffset($f, $idleF, $mb);
			$fb = $FACEBOX[$d];
			$walkF[$p] = faceShadow($f, [$fb[0] + $mx, $fb[1] + $my, $fb[2] + $mx, $fb[3] + $my]);
		}
		$idleF = faceShadow($idleF, $FACEBOX[$d]);
	}
	// 15b. a walking frame whose feet left the ground takes the planted feet of the frame beside it (the second review:
	// the front's walk 0 had both feet 2 rows up, a hop once a cycle)
	foreach ($FEETFROM[$d] ?? [] as $to => [$from, $reg]) {
		[$fx0, $fy0, $fx1, $fy1] = $reg;
		for ($y = $fy0; $y <= $fy1; $y++) for ($x = $fx0; $x <= $fx1; $x++) {
			if (isset($walkF[$from][$y][$x])) $walkF[$to][$y][$x] = $walkF[$from][$y][$x]; else unset($walkF[$to][$y][$x]);
		}
		foreach ($walkF[$to] as $y => $row) ksort($walkF[$to][$y]);
		printf("%s: walk %d takes walk %d's planted feet\n", $d, $to, $from);
	}
	// 17. the staff redrawn as one material, in each walking frame along its own line (the tip stays on the ground; the
	// top and the hand move with the mirror)
	$st = $STAFF[$d];
	foreach ($walkF as $p => $f) {
		[$n, $mx, $my] = mirrorOffset($f, $idleF, $mb);
		[$walkF[$p], $wp, $wq] = repaintStaff($f, $st['side'], $st['top'] + $my, $st['tip'], [$st['hand'][0] + $my, $st['hand'][1] + $my], [$st['line'][0] + $mx, $st['line'][1]]);
		if ($d === 'n') $walkF[$p] = dropStaffStrip(dropHemTrim($walkF[$p], 55, $wp, $wq), $wp, $wq, 30, 58, 'l');
	}
	[$idleF, $sp, $sq] = repaintStaff($idleF, $st['side'], $st['top'], $st['tip'], $st['hand'], $st['line']);
	printf("%s: the staff redrawn along x = %.1f + %.2f y\n", $d, $sp, $sq);
	// 18-19. the back view's hem band and the bronze line beside its staff dropped (the other views have neither)
	if ($d === 'n') $idleF = dropStaffStrip(dropHemTrim($idleF, 55, $sp, $sq), $sp, $sq, 30, 58, 'l');
	// 9. the hand maps of this direction
	$maps = $HAND ? glob("$D/hand/$d-*.txt") : [];
	sort($maps);
	$standingBefore = $idleF;
	foreach ($maps as $mf) {
		$cells = readMap($mf);
		$idleF = pasteMap($idleF, $cells);
		foreach ($walkF as $p => $f) {
			[$n, $mx, $my] = headOffset($f, $standingBefore, $cells, ($cells['rigid'] ?? false) ? 4 : 0);
			$walkF[$p] = pasteMap($f, $cells, $mx, $my, true, $standingBefore);
			printf("%s: %s carried into walk %d at %+d,%+d (%d cells agree)\n", $d, basename($mf), $p, $mx, $my, $n);
		}
		printf("%s: %s pasted\n", $d, basename($mf));
	}
	// 20. the outline sealed after the maps (S1d second pass): a part moved by a walk can leave a light pixel of a pasted
	// map against the background; the same rule as step 7 closes it (inside, or outside a 1-2 px part)
	// and a near-black pixel left with one drawn neighbour or none (a pasted map can cut a draft part away from its
	// outline) goes, as in step 7a
	$sealed = function ($px) {
		// (the second review: a lone material pixel, a speck, a crack beside the staff; then the outline closed)
		$px = fillCracks(outlineInside(dropSpecks(strayFix($px))));
		foreach ($px as $y => $row) foreach ($row as $x => $c) {
			if (!isDark($c)) continue;
			$n = 0; for ($dy = -1; $dy <= 1; $dy++) for ($dx = -1; $dx <= 1; $dx++) if (($dx || $dy) && isset($px[$y + $dy][$x + $dx])) $n++;
			if ($n <= 1) unset($px[$y][$x]);
		}
		return $px;
	};
	$idleF = $sealed($idleF);
	foreach ($walkF as $p => $f) $walkF[$p] = $sealed($f);
	foreach ($PULSE as $p => $step) save(pulse($idleF, $step), "$OUT/idle-$d-$p.png");
	foreach ($walkF as $p => $f) save($f, "$OUT/walk-$d-$p.png");
}
echo "frames -> $OUT\n";
