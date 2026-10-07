<?php
// Antirra Grayhound's signature effect "The Moon's Mark" (effect 1000; brief deploy/assets/briefs/antirra-grayhound.md,
// approved by the owner 2026-10-07): a moon-phase sigil on the marked square that fills from a thin crescent to a full
// disc in 12 frames of 250 ms, the fight's 3-second warning. Drawn by this script (no AI, no reference art), so it can
// be remade exactly: tools\php\php.exe deploy\assets\lunaris\antirra-moon-mark\make.php
// Rules (deploy/BOSS-SPRITES.md): hard pixels only (no half transparency), never pure magenta, light from the top left,
// the brief's moon-glow and mirror ramps.
// S1b (2026-10-07), after the art review: drawn like Tibia's own effects, not a reticle: no dark outline ring, a ring of
// moonlight motes that wobbles and draws itself in clockwise, the four mirrors as tiny moon-phase glyphs (new, crescent,
// half, full), twinkles every frame, the mirror's blue around her moon's teal-white, and a last frame with a white core
// and a blue rim (S1's first version: a solid ring with four crosshair ticks and a flat white disc).
$dir = __DIR__ . '/frames';
@mkdir($dir, 0777, true);
$N = 12; $S = 32;
$C = [ // the brief's moon glow and mirror ramps
	'core' => [0xe6, 0xff, 0xf8], 'light' => [0x9f, 0xf0, 0xdc], 'mid' => [0x4f, 0xbf, 0xaa], 'dark' => [0x23, 0x76, 0x6a],
	'glass' => [0xbf, 0xe6, 0xef], 'blue' => [0x6a, 0xa9, 0xbd], 'deep' => [0x2e, 0x5a, 0x6e],
];
$cx = 15.5; $cy = 15.5;          // the square's centre
$rRing = 12.6; $rDisc = 8.0;      // the ring of motes and the moon disc
mt_srand(1012);
// the ring's wobble: one radius offset (-1, 0, +1) per 1/48 of the turn, fixed for all frames (a hand-drawn circle)
$wob = [];
for ($i = 0; $i < 48; $i++) $wob[$i] = [-1, 0, 0, 0, 1][mt_rand(0, 4)] * 0.6;
// twinkles: 3 per frame at fixed random spots just outside or inside the ring
$tw = [];
for ($f = 0; $f < $N; $f++) for ($k = 0; $k < 3; $k++) { $a = mt_rand(0, 359) * M_PI / 180; $r = $rRing + [-3.2, 2.2, 2.6][$k]; $tw[$f][] = [(int) round($cx + cos($a) * $r), (int) round($cy + sin($a) * $r), $k === 0]; }
// the four mirrors (north, east, south, west) as 3 x 3 moon-phase glyphs: new, crescent, half, full
$glyph = [
	'new' => ["...", ".#.", "..."], 'crescent' => ["..#", ".##", "..#"], 'half' => [".##", ".##", ".##"], 'full' => ["###", "###", "###"],
];
$mirrors = [[0, -1, 'new'], [1, 0, 'crescent'], [0, 1, 'full'], [-1, 0, 'half']];
for ($f = 0; $f < $N; $f++) {
	$img = imagecreatetruecolor($S, $S);
	imagealphablending($img, false);
	imagesavealpha($img, true);
	imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
	$col = [];
	foreach ($C as $k => $rgb) $col[$k] = imagecolorallocatealpha($img, $rgb[0], $rgb[1], $rgb[2], 0);
	$t = $f / ($N - 1);               // 0 .. 1 over the warning
	$appear = min(1, ($f + 1) / 4);   // the ring draws itself in over the first four frames
	$last = $f === $N - 1;
	$set = function ($x, $y, $c) use ($img, $col, $S) { if ($x >= 0 && $y >= 0 && $x < $S && $y < $S) imagesetpixel($img, $x, $y, $col[$c]); };
	for ($y = 0; $y < $S; $y++) {
		for ($x = 0; $x < $S; $x++) {
			$dx = $x - $cx; $dy = $y - $cy;
			$d = sqrt($dx * $dx + $dy * $dy);
			$a01 = fmod(atan2($dy, $dx) + M_PI / 2 + 2 * M_PI, 2 * M_PI) / (2 * M_PI); // 0 at north, clockwise
			// the moon disc: the shadow a deep blue, the lit part growing from the east (a waxing moon) to full
			if ($d <= $rDisc + 0.25) {
				$shift = 0.35 * $rDisc + $t * 1.75 * $rDisc;
				$sx = $dx + $shift;
				$inShadow = sqrt($sx * $sx + $dy * $dy) <= $rDisc;
				if ($last) {
					$c = $d > $rDisc - 0.9 ? 'blue' : ($d > $rDisc - 2.6 ? 'glass' : 'core');
				} elseif ($inShadow) {
					// the dark part: deep blue with a dotted rim so it reads as glass, not a hole
					$c = ($d > $rDisc - 0.9 && (($x + $y) % 2 === 0)) ? 'blue' : 'deep';
				} else {
					$hx = $dx + 3.0; $hy = $dy + 3.0; // a lit sphere: the highlight to the top left
					$h = sqrt($hx * $hx + $hy * $hy);
					$c = $h < 2.8 ? 'core' : ($h < 7.5 && $d < $rDisc - 0.8 ? 'light' : 'mid');
				}
				imagesetpixel($img, $x, $y, $col[$c]);
				continue;
			}
			// the ring of motes: every other step of the circle, the wobble per sector, drawn in clockwise
			$rr = $rRing + $wob[(int) floor($a01 * 48) % 48];
			if ($a01 <= $appear && abs($d - $rr) < 0.5) {
				$step = (int) floor($a01 * 64);
				if ($step % 2 === 0) imagesetpixel($img, $x, $y, $col[$last ? 'core' : (($dx + $dy) < 0 ? 'glass' : 'blue')]);
			}
		}
	}
	// the four mirrors' glyphs on the ring, from the third frame (bright when the moon is full)
	if ($f >= 2) foreach ($mirrors as [$mx, $my, $g]) {
		$gx = (int) round($cx + $mx * $rRing) - 1; $gy = (int) round($cy + $my * $rRing) - 1;
		foreach ($glyph[$g] as $j => $row) for ($i = 0; $i < 3; $i++) {
			if ($row[$i] === '#') $set($gx + $i, $gy + $j, $last ? 'core' : 'glass');
			elseif ($g === 'new' && !($i === 1 && $j === 1)) $set($gx + $i, $gy + $j, 'blue'); // the new moon: a dark disc's rim
		}
	}
	// twinkles: a bright point each, the first of each frame with a small cross
	foreach ($tw[$f] as [$px, $py, $cross]) {
		$set($px, $py, 'core');
		if ($cross) foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$ox, $oy]) $set($px + $ox, $py + $oy, 'glass');
	}
	imagepng($img, sprintf('%s/%d.png', $dir, $f));
	imagedestroy($img);
}
echo "written $N frames to $dir\n";
