<?php
// Antirra Grayhound: the PixelLab drafts to finished 64 x 64 frames (S1b, 2026-10-07). Our own scripted clean-up, every
// step reviewable (deploy/BOSS-SPRITES.md section 3 step 4):
//   1. per direction: the standing picture and its 8 walking frames (the walk aligned to the standing picture by the
//      best overlap of frame 0, the same shift for all 8 so the bob stays);
//   2. a direction may be another one mirrored (west = east mirrored: one walk for both sides);
//   3. the locked palette (palette-ext.png: the brief's ramps with mixes), the tool's own colour distance;
//   4. Tibia's lean, x' = x - round(k * (feet row - y)), ONE k for every direction (the art review: four leans made her
//      posture jump when she turned), one feet row per direction so the walk keeps its bob;
//   5. the outline: only the pixels the lean newly exposes become near-black (#0b0908); edges the draft drew stay as
//      drawn (version 1 blackened every edge pixel, and the 2-px staff turned into a black stick);
//   6. placed as real tall bosses stand: the base (the lowest 6 rows of the standing picture) centred on x 50 of the
//      frame, on her own square (the lich's base: x 39-60), the feet on row 62;
//   7. standing: 8 frames, the moon glow (eyes, mirror) pulsed along its own ramp (the brief: 8 frames at 120 ms).
//   tools\php\php.exe deploy\assets\drafts\antirra-grayhound\make_frames.php [--k 0.4] [--base-x 50] [--out <dir>]
// Version 1 (the wide first set, k per direction) is in git at ee3f0de8.
$D = __DIR__;
$opt = getopt('', ['k:', 'base-x:', 'out:']);
$KALL = (float) ($opt['k'] ?? 0.40);
$BASEX = (float) ($opt['base-x'] ?? 50);
$OUT = $opt['out'] ?? realpath("$D/../../lunaris") . '/antirra-grayhound/frames';
@mkdir($OUT, 0777, true);
// the set (SOURCES.txt, rounds 7-9): the slim front and profile, the back from PixelLab's rotation of the front
$SRC = [
	's' => ['idle' => 'pl-r7c-pixen-s-32x60.png', 'walk' => 'r10-walk-south-16/south-%d.png', 'pick' => [1, 3, 5, 7, 9, 11, 13, 15]],
	// walks drawn at 16 frames and every other one taken: their steps change evenly (the 8-frame walks paused twice)
	'e' => ['idle' => 'pl-r7d-pixen-e-36x60.png', 'walk' => 'r10-walk-east-16/east-%d.png', 'pick' => [1, 3, 5, 7, 9, 11, 13, 15]],
	// the back view drawn with the staff in the other hand than the front view's: flipped, standing and walking
	'n' => ['idle' => 'pl-r9a-pixen-n-32x60.png', 'walk' => 'r10-walk-north-16/north-%d.png', 'pick' => [1, 3, 5, 7, 9, 11, 13, 15], 'flip' => true, 'ears' => true],
	'w' => ['mirror' => 'e'],
];
const OUTLINE = [0x0b, 0x09, 0x08];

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
// --- the palette: the tool's colour distance (red 2, green 4, blue 3), as `boss-sprites art palette`
$palIm = imagecreatefrompng("$D/palette-ext.png");
$PAL = [];
for ($i = 0; $i < imagesx($palIm); $i++) { $c = imagecolorat($palIm, $i, 0); $PAL[] = [($c >> 16) & 255, ($c >> 8) & 255, $c & 255]; }
// The glow ramps (moon, mirror) only for colours that are teal-leaning, strongly saturated or bright: the eyes, the moon
// and the mirror glass. The east draft's blue-grey mane (saturation 18-68, luminance below 120) otherwise went to the
// mirror's blue, and her mane was grey from the front but blue in profile.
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
// the glow ramps inside palette-ext.png (moon: 9 entries from #e6fff8, mirror: 7 from #bfe6ef), light to dark
function rampOf($hex) { global $PAL; foreach ($PAL as $i => $p) if (sprintf('%02x%02x%02x', ...$p) === $hex) return $i; throw new Exception("palette lacks $hex"); }
$MOON = [rampOf('e6fff8'), 9]; $MIRROR = [rampOf('bfe6ef'), 7];
function pulse($px, $step) {
	global $PAL, $MOON, $MIRROR; $o = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$i = array_search($c, $PAL, true);
		foreach ([$MOON, $MIRROR] as [$start, $len]) if ($i !== false && $i >= $start && $i < $start + $len) {
			$c = $PAL[max($start, min($start + $len - 1, $i + $step))];
		}
		$o[$y][$x] = $c;
	}
	return $o;
}
// The back view's ears (the second art review: two thin outward spikes read as horns): each spike becomes a small
// rounded ear, a 2-px cap, mane grey with a lighter rim (seen from behind: the backs of the ears). The head block of the
// standing source (rows 2-12, columns 5-20 of pl-r9a, the mirror left out: the staff moves) is found in every frame by
// template match, so the walk frames get the same edit.
const EAR_STAMP = [".##.", "#ig#", "#ig#", "#gg#"]; // rows 4-7 of the head block; row 8 is the ears' merged base
function earFix($px, $tpl) {
	// the best offset of the template (transparent and opaque cells, exact colours) in this frame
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
	foreach ([7, 16] as $ex) { // the two ears' first columns in the head block (4 wide each)
		for ($y = 2; $y <= 7; $y++) for ($x = $ex - 1; $x <= $ex + 4; $x++) unset($px[$y + $oy][$x + $ox]);
		foreach (EAR_STAMP as $j => $row) for ($i = 0; $i < 4; $i++) if ($row[$i] !== '.') $px[4 + $j + $oy][$ex + $i + $ox] = $col[$row[$i]];
	}
	foreach ($px as $y => $row) ksort($px[$y]);
	return [$px, $n, $cells, $ox, $oy];
}
// the mirror glass two steps brighter (the second review: away from the front the accent was mostly its darkest blue)
function brightenGlass($px) {
	global $PAL, $MIRROR; $o = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$i = array_search($c, $PAL, true);
		if ($i !== false && $i >= $MIRROR[0] + 3 && $i < $MIRROR[0] + $MIRROR[1]) $c = $PAL[$i - 2];
		$o[$y][$x] = $c;
	}
	return $o;
}
// an outline outside every light edge pixel (the second review: 77-82% near-black, gaps at the mirror's rim, the claws,
// the snout and the thin staff; the lich 99%), kept inside the 64 x 64 frame
function outlineOutside64($px) {
	$o = $px;
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (max($c) <= 40) continue;
		foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$dx, $dy]) {
			$nx = $x + $dx; $ny = $y + $dy;
			if ($nx < 0 || $ny < 0 || $nx > 63 || $ny > 63 || isset($px[$ny][$nx])) continue;
			$o[$ny][$nx] = OUTLINE;
		}
	}
	return $o;
}
// the lean, and the outline of what it newly exposes: an edge after the lean whose source pixel was no edge before
function leanOutline($px, $k, $base) {
	$o = []; $was = [];
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		$nx = $x - (int) round($k * ($base - $y));
		$o[$y][$nx] = $c;
		$was[$y][$nx] = isEdge($px, $x, $y);
	}
	$res = $o;
	foreach ($o as $y => $row) foreach ($row as $x => $c) {
		if (!isEdge($o, $x, $y) || $was[$y][$x]) continue;
		if (max($c) > 40) $res[$y][$x] = OUTLINE;
	}
	return $res;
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

// --- 1-2: sources per direction, the walk aligned to the standing picture; mirrored directions after
$set = [];
foreach ($SRC as $d => $s) {
	if (isset($s['mirror'])) continue;
	$idle = load("$D/{$s['idle']}");
	$walk = []; for ($p = 0; $p < 8; $p++) $walk[] = load(sprintf("$D/{$s['walk']}", ($s['pick'] ?? range(0, 7))[$p]));
	if (!empty($s['ears'])) {
		$tpl = $idle;
		foreach (array_merge([-1], range(0, 7)) as $p) {
			[$fixed, $n, $cells, $ox, $oy] = earFix($p < 0 ? $idle : $walk[$p], $tpl);
			if ($p < 0) $idle = $fixed; else $walk[$p] = $fixed;
			printf("%s: ears rounded in %s (head block at %+d,%+d, %d of %d cells matched)\n", $d, $p < 0 ? 'the standing frame' : "walk $p", $ox, $oy, $n, $cells);
		}
	}
	[$dx, $dy] = align($idle, $walk[0]);
	foreach ($walk as $p => $w) $walk[$p] = shift($w, $dx, $dy);
	printf("%s: walk aligned by %+d,%+d\n", $d, $dx, $dy);
	if (!empty($s['flip'])) { $idle = mirror($idle); $walk = array_map('mirror', $walk); }
	$set[$d] = ['idle' => $idle, 'walk' => $walk];
}
foreach ($SRC as $d => $s) if (isset($s['mirror'])) $set[$d] = ['idle' => mirror($set[$s['mirror']]['idle']), 'walk' => array_map('mirror', $set[$s['mirror']]['walk'])];
// --- 3-7 per direction
$PULSE = [0, -1, -2, -3, -2, -1, 0, 1]; // ramp steps per standing phase (negative = brighter), 8 x 120 ms
foreach (['n', 'e', 's', 'w'] as $d) {
	$base = bbox($set[$d]['idle'])[3];
	$frames = ['idle' => [], 'walk' => []];
	$glass = fn($px) => $d === 's' ? $px : brightenGlass($px);
	$idleP = $glass(palettize($set[$d]['idle']));
	foreach ($PULSE as $p => $step) $frames['idle'][$p] = leanOutline(pulse($idleP, $step), $KALL, $base);
	foreach ($set[$d]['walk'] as $p => $w) $frames['walk'][$p] = leanOutline($glass(palettize($w)), $KALL, $base);
	// one placement for all 16 frames: the standing base centred on $BASEX, the lowest row of all frames on 62
	$bx0 = PHP_INT_MAX; $bx1 = PHP_INT_MIN;
	$fb = bbox($frames['idle'][0])[3];
	foreach ($frames['idle'][0] as $y => $row) if ($y > $fb - 6) foreach ($row as $x => $_) { $bx0 = min($bx0, $x); $bx1 = max($bx1, $x); }
	$ux0 = $uy0 = PHP_INT_MAX; $ux1 = $uy1 = PHP_INT_MIN;
	foreach ($frames as $g) foreach ($g as $f) { [$a, $b, $c, $e] = bbox($f); $ux0 = min($ux0, $a); $uy0 = min($uy0, $b); $ux1 = max($ux1, $c); $uy1 = max($uy1, $e); }
	$dx = (int) round($BASEX - ($bx0 + $bx1) / 2); $dy = 62 - $uy1;
	if ($ux1 + $dx > 63) $dx = 63 - $ux1;   // keep the right edge inside the frame (the base moves left of centre)
	if ($ux0 + $dx < 0 || $uy0 + $dy < 0) throw new Exception(sprintf("%s: the frames need x %d-%d, y %d-%d after a lean of %.2f; lower k", $d, $ux0 + $dx, $ux1 + $dx, $uy0 + $dy, $uy1 + $dy, $KALL));
	printf("%s: k %.2f, frames x %d-%d y %d-%d, the base x %d-%d (centre %.1f)\n", $d, $KALL, $ux0 + $dx, $ux1 + $dx, $uy0 + $dy, $uy1 + $dy, $bx0 + $dx, $bx1 + $dx, ($bx0 + $bx1) / 2 + $dx);
	foreach ($frames as $g => $list) foreach ($list as $p => $f) save(outlineOutside64(shift($f, $dx, $dy)), "$OUT/$g-$d-$p.png");
}
echo "frames -> $OUT\n";
