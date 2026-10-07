<?php
// Antirra Grayhound's signature effect "The Moon's Mark" (effect 1000; brief deploy/assets/briefs/antirra-grayhound.md,
// approved by the owner 2026-10-07): a moon-phase sigil on the marked square that fills from a thin crescent to a full
// disc in 12 frames of 250 ms, the fight's 3-second warning. Drawn by this script (no AI, no reference art), so it can
// be remade exactly: tools\php\php.exe deploy\assets\lunaris\antirra-moon-mark\make.php
// Rules (deploy/BOSS-SPRITES.md): hard pixels only (no half transparency), never pure magenta, light from the top left,
// the brief's moon-glow ramp.
$dir = __DIR__ . '/frames';
@mkdir($dir, 0777, true);
$N = 12; $S = 32;
$C = [ // the brief's moon glow and mirror ramps
	'core' => [0xe6, 0xff, 0xf8], 'light' => [0x9f, 0xf0, 0xdc], 'mid' => [0x4f, 0xbf, 0xaa], 'dark' => [0x23, 0x76, 0x6a],
	'deep' => [0x12, 0x3c, 0x37],
];
$cx = 15.5; $cy = 15.5;          // the square's centre
$rRing = 13.0; $rDisc = 9.0;      // the ring and the moon disc
for ($f = 0; $f < $N; $f++) {
	$img = imagecreatetruecolor($S, $S);
	imagealphablending($img, false);
	imagesavealpha($img, true);
	$clear = imagecolorallocatealpha($img, 0, 0, 0, 127);
	imagefill($img, 0, 0, $clear);
	$col = [];
	foreach ($C as $k => $rgb) $col[$k] = imagecolorallocatealpha($img, $rgb[0], $rgb[1], $rgb[2], 0);
	$t = $f / ($N - 1);               // 0 .. 1 over the warning
	$appear = min(1, ($f + 1) / 3);   // the ring draws itself in over the first three frames
	$last = $f === $N - 1;
	for ($y = 0; $y < $S; $y++) {
		for ($x = 0; $x < $S; $x++) {
			$dx = $x - $cx; $dy = $y - $cy;
			$d = sqrt($dx * $dx + $dy * $dy);
			$ang = atan2($dy, $dx);   // -pi .. pi, 0 = east
			// the ring: one pixel wide, a darker pixel outside it for contrast on light floors; it closes clockwise
			$a01 = fmod($ang + M_PI / 2 + 2 * M_PI, 2 * M_PI) / (2 * M_PI); // 0 at north, growing clockwise
			if ($a01 <= $appear) {
				if (abs($d - $rRing) < 0.55) { imagesetpixel($img, $x, $y, $col[$last ? 'core' : (($dx + $dy) < 0 ? 'light' : 'mid')]); continue; }
				if (abs($d - ($rRing + 1)) < 0.5) { imagesetpixel($img, $x, $y, $col['deep']); continue; }
			}
			// four ticks on the ring (north, east, south, west: the four mirrors) from the third frame
			if ($f >= 2) {
				foreach ([[0, -1], [1, 0], [0, 1], [-1, 0]] as [$tx, $ty]) {
					$px = $cx + $tx * ($rRing - 2.2); $py = $cy + $ty * ($rRing - 2.2);
					if (abs($x - $px) < 0.6 && abs($y - $py) < 0.6 || abs($x - $px - $tx) < 0.6 && abs($y - $py - $ty) < 0.6) {
						imagesetpixel($img, $x, $y, $col[$last ? 'core' : 'light']);
						continue 2;
					}
				}
			}
			// the moon disc: the unlit part dark teal, the lit part growing from the east (a waxing moon) to full
			if ($d <= $rDisc + 0.25) {
				// the shadow is a disc of the same size, sliding west as the moon fills (gone at the end)
				$shift = 0.35 * $rDisc + $t * 1.75 * $rDisc;
				$sx = $dx + $shift;
				$inShadow = sqrt($sx * $sx + $dy * $dy) <= $rDisc;
				if ($last) { $c = ($d > $rDisc - 1.2) ? 'light' : 'core'; }
				elseif ($inShadow) { $c = ($d > $rDisc - 1.0) ? 'dark' : 'deep'; }
				else {
					// a round highlight from the top left (a lit sphere, not a flat band), darker at the far rim
					$hx = $dx + 3.5; $hy = $dy + 3.5;
					$h = sqrt($hx * $hx + $hy * $hy);
					$c = $h < 3.2 ? 'core' : ($h < 8.5 && $d < $rDisc - 0.8 ? 'light' : 'mid');
				}
				imagesetpixel($img, $x, $y, $col[$c]);
			}
		}
	}
	// twinkles: small crosses just outside the ring on the diagonals, each lit for two frames as the moon fills
	foreach ([[4, -1, -1], [6, 1, 1], [8, 1, -1], [10, -1, 1]] as [$from, $sxg, $syg]) {
		if ($f < $from || $f > $from + 1) continue;
		$px = (int) round($cx + $sxg * 11.2); $py = (int) round($cy + $syg * 11.2);
		$px = max(1, min($S - 2, $px)); $py = max(1, min($S - 2, $py));
		imagesetpixel($img, $px, $py, $col['core']);
		if ($f === $from) foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$ox, $oy]) imagesetpixel($img, $px + $ox, $py + $oy, $col['light']);
	}
	imagepng($img, sprintf('%s/%d.png', $dir, $f));
	imagedestroy($img);
}
echo "written $N frames to $dir\n";
