<?php
// Antirra Grayhound: the PixelLab drafts to finished 64 x 64 frames (S1b, 2026-10-07). Our own scripted clean-up, every
// step reviewable (deploy/BOSS-SPRITES.md section 3 step 4):
//   1. per direction: the standing picture and its 8 walking frames (the walk aligned to the standing picture by the
//      best overlap of frame 0, the same shift for all 8 so the bob stays);
//   2. west = east mirrored (one walk for both sides; the skull always in front of the mane);
//   3. the locked palette (palette-ext.png: the brief's ramps with mixes), the tool's own colour distance;
//   4. Tibia's lean, x' = x - round(k * (feet row - y)), one feet row per direction so the walk keeps its bob;
//   5. the outline: every outer pixel near-black (#0b0908), so the lean's row steps leave no light edge;
//   6. placed as real tall bosses sit (the lich: bottom row 61-62, right edge 61-62);
//   7. standing: 8 frames, the moon glow (eyes, mirror) pulsed along its own ramp (the brief: 8 frames at 120 ms).
//   tools\php\php.exe deploy\assets\drafts\antirra-grayhound\make_frames.php [--k n=0.45,e=0.4,s=0.4,w=0.4] [--out <dir>]
$D = __DIR__;
$opt = getopt('', ['k:', 'out:']);
$K = ['n' => 0.40, 'e' => 0.40, 's' => 0.40, 'w' => 0.40];
foreach (explode(',', $opt['k'] ?? '') as $kv) if (str_contains($kv, '=')) { [$a, $b] = explode('=', $kv); $K[$a] = (float) $b; }
$OUT = $opt['out'] ?? realpath("$D/../../lunaris") . '/antirra-grayhound/frames';
@mkdir($OUT, 0777, true);
$SRC = [
	's' => ['idle' => 'pl-r2d-pixen-44x64.png', 'walk' => 'r6c-walk-south-pixminimax/south-%d.png'],
	'e' => ['idle' => 'pl-r4b-pixen-east.png', 'walk' => 'r6b-walk-east-pixminimax/east-%d.png'],
	'n' => ['idle' => 'r3a-v3/north.png', 'walk' => 'r5-walk/north-%d.png'],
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
function nearestIdx($c) {
	global $PAL; $best = 0; $bd = PHP_INT_MAX;
	foreach ($PAL as $i => $p) { $d = 2 * ($p[0] - $c[0]) ** 2 + 4 * ($p[1] - $c[1]) ** 2 + 3 * ($p[2] - $c[2]) ** 2; if ($d < $bd) { $bd = $d; $best = $i; } }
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
function lean($px, $k, $base) { $o = []; foreach ($px as $y => $row) foreach ($row as $x => $c) $o[$y][$x - (int) round($k * ($base - $y))] = $c; return $o; }
function outline($px) {
	$o = $px;
	foreach ($px as $y => $row) foreach ($row as $x => $c) {
		if (isset($px[$y - 1][$x], $px[$y + 1][$x], $px[$y][$x - 1], $px[$y][$x + 1])) continue;
		if (max($c) > 40) $o[$y][$x] = OUTLINE;
	}
	return $o;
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

// --- 1-2: sources per direction, the walk aligned to the standing picture
$set = [];
foreach ($SRC as $d => $s) {
	$idle = load("$D/{$s['idle']}");
	$walk = []; for ($p = 0; $p < 8; $p++) $walk[] = load(sprintf("$D/{$s['walk']}", $p));
	[$dx, $dy] = align($idle, $walk[0]);
	foreach ($walk as $p => $w) $walk[$p] = shift($w, $dx, $dy);
	printf("%s: walk aligned by %+d,%+d\n", $d, $dx, $dy);
	$set[$d] = ['idle' => $idle, 'walk' => $walk];
}
$set['w'] = ['idle' => mirror($set['e']['idle']), 'walk' => array_map('mirror', $set['e']['walk'])];
// --- 3-6 per direction
$PULSE = [0, -1, -2, -3, -2, -1, 0, 1]; // ramp steps per standing phase (negative = brighter), 8 x 120 ms
foreach (['n', 'e', 's', 'w'] as $d) {
	$k = $K[$d];
	$base = bbox($set[$d]['idle'])[3];
	$frames = ['idle' => [], 'walk' => []];
	$idleP = palettize($set[$d]['idle']);
	foreach ($PULSE as $p => $step) $frames['idle'][$p] = outline(lean(pulse($idleP, $step), $k, $base));
	foreach ($set[$d]['walk'] as $p => $w) $frames['walk'][$p] = outline(lean(palettize($w), $k, $base));
	// one placement for all 16 frames of the direction: the union's bottom row at 62, its right edge at 62
	$ux0 = $uy0 = PHP_INT_MAX; $ux1 = $uy1 = PHP_INT_MIN;
	foreach ($frames as $g) foreach ($g as $f) { [$a, $b, $c, $e] = bbox($f); $ux0 = min($ux0, $a); $uy0 = min($uy0, $b); $ux1 = max($ux1, $c); $uy1 = max($uy1, $e); }
	$w = $ux1 - $ux0 + 1; $h = $uy1 - $uy0 + 1;
	if ($w > 63) throw new Exception("$d: the frames need {$w} px across after a lean of $k; lower k");
	// taller than 63 rows (the walk swings the staff past her feet): the top on row 0, and what falls below row 63 is
	// trimmed and reported (a staff foot or a claw tip in a swing frame, checked by eye)
	$dx = 62 - $ux1; $dy = $h <= 63 ? 62 - $uy1 : -$uy0;
	printf("%s: k %.2f, all 16 frames within %d x %d, placed x %d-%d, y %d-%d\n", $d, $k, $w, $h, $ux0 + $dx, $ux1 + $dx, $uy0 + $dy, $uy1 + $dy);
	foreach ($frames as $g => $list) foreach ($list as $p => $f) {
		$f = shift($f, $dx, $dy);
		$cut = [];
		foreach ($f as $y => $row) if ($y > 63) { foreach ($row as $x => $_) $cut[] = "$x,$y"; unset($f[$y]); }
		if ($cut) printf("  %s-%s-%d: trimmed %d px below row 63 (%s)\n", $g, $d, $p, count($cut), implode(' ', $cut));
		save(outline($f), "$OUT/$g-$d-$p.png");
	}
}
echo "frames -> $OUT\n";
