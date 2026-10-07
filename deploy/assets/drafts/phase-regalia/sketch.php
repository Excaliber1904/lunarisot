<?php
// LunarisOT (S2, 2026-10-07): our own silhouette sketches of the Phase Regalia's pieces, drawn in code at 32 x 32 with
// the approved brief's ramps (BRIEF.md, D-S2.1): the starting pictures for the AI drafts (step 3), so a draft begins
// from our shape, never from CipSoft's. Rough on purpose: shape, light from the top left, the emblem's place.
// Run: tools\php\php.exe deploy\assets\drafts\phase-regalia\sketch.php <out folder> [piece ...]
declare(strict_types=1);

const RAMP = [ // night-blue metal, dark to light (BRIEF.md 1)
	'070b1d', '0e1430', '152049', '24346f', '31458c', '5a70b8', '9fb2e6'];
const GOLD = ['3a2a0c', '5a4316', 'a8822e', 'd9b45a', 'f0d68a'];
const MOON = ['a8822e', 'f0d68a', 'fff2c4', 'fffdf4']; // zenith's white-gold
const CLOTH = ['0b1028', '17204a', '22306a', '34478f', '4d63ad', '7488c8']; // moon-cloth
const PALE_BLUE = ['3b6fb0', '6fa3e0', 'a9d0ff', 'e3f0ff']; // ascendant
const VIOLET = ['0c0716', '1a0f2e', '3b2466', '6a4bb0']; // moonless
const STAR = 'e8f0ff';
const TEAL = ['0d3b3f', '1f6f72', '2fa3a0', '7fe0d6', 'd2fbf5']; // waning
const LIGHT = ['a8822e', 'f0d68a', 'fff2c4', 'fff7e0']; // meridian's lit half
const SHADOW = ['070b1d', '0e1430', '152049', '24346f']; // meridian's shadow half
const EDGE = '0a0a10';

/** a colour's brightness 0..1 */
function lum(string $hex): float
{
	return (0.299 * hexdec(substr($hex, 0, 2)) + 0.587 * hexdec(substr($hex, 2, 2)) + 0.114 * hexdec(substr($hex, 4, 2))) / 255;
}

/** the same brightness on another ramp (keeps the sketch's shading, changes its colours) */
function onRamp(string $hex, array $ramp): string
{
	$t = min(0.999, max(0.0, (lum($hex) - 0.05) / 0.55));
	return $ramp[(int)floor($t * count($ramp))];
}

final class Canvas
{
	/** @var array<int, array<int, string>> */
	public array $px = [];

	public function set(int $x, int $y, string $hex): void
	{
		if ($x >= 0 && $y >= 0 && $x < 32 && $y < 32) {
			$this->px[$y][$x] = $hex;
		}
	}

	public function has(int $x, int $y): bool
	{
		return isset($this->px[$y][$x]);
	}

	/** a filled ellipse lit from the top left: ramp index by the normal's dot with the light */
	public function ellipse(float $cx, float $cy, float $rx, float $ry, array $ramp, float $lift = 0.0): void
	{
		for ($y = 0; $y < 32; $y++) {
			for ($x = 0; $x < 32; $x++) {
				$dx = ($x + 0.5 - $cx) / $rx;
				$dy = ($y + 0.5 - $cy) / $ry;
				$d = $dx * $dx + $dy * $dy;
				if ($d > 1.0) {
					continue;
				}
				$nz = sqrt(max(0.0, 1.0 - $d));
				$lit = (-$dx * 0.55 - $dy * 0.6 + $nz * 0.6) * 0.5 + 0.5 + $lift; // light from the top left, a little front
				$this->set($x, $y, $ramp[(int)max(0, min(count($ramp) - 1, floor($lit * count($ramp))))]);
			}
		}
	}

	/** a filled polygon (scanline), shaded by height and x like a lit plate */
	public function poly(array $pts, array $ramp, float $lift = 0.0): void
	{
		$minY = (int)floor(min(array_column($pts, 1)));
		$maxY = (int)ceil(max(array_column($pts, 1)));
		$minX = min(array_column($pts, 0));
		$maxX = max(array_column($pts, 0));
		for ($y = max(0, $minY); $y <= min(31, $maxY); $y++) {
			$xs = [];
			$n = count($pts);
			for ($i = 0; $i < $n; $i++) {
				[$x1, $y1] = $pts[$i];
				[$x2, $y2] = $pts[($i + 1) % $n];
				$yy = $y + 0.5;
				if (($y1 <= $yy && $y2 > $yy) || ($y2 <= $yy && $y1 > $yy)) {
					$xs[] = $x1 + ($yy - $y1) / ($y2 - $y1) * ($x2 - $x1);
				}
			}
			sort($xs);
			for ($k = 0; $k + 1 < count($xs); $k += 2) {
				for ($x = (int)ceil($xs[$k] - 0.5); $x <= (int)floor($xs[$k + 1] - 0.5); $x++) {
					$t = 1.0 - (($x - $minX) / max(1, $maxX - $minX)) * 0.55 - (($y - $minY) / max(1, $maxY - $minY)) * 0.45 + $lift;
					$this->set($x, $y, $ramp[(int)max(0, min(count($ramp) - 1, floor($t * count($ramp))))]);
				}
			}
		}
	}

	/** a crescent: disc A minus disc B, lit from the top left */
	public function crescent(float $ax, float $ay, float $ar, float $bx, float $by, float $br, array $ramp): void
	{
		for ($y = 0; $y < 32; $y++) {
			for ($x = 0; $x < 32; $x++) {
				$px = $x + 0.5;
				$py = $y + 0.5;
				$inA = ($px - $ax) ** 2 + ($py - $ay) ** 2 <= $ar * $ar;
				$inB = ($px - $bx) ** 2 + ($py - $by) ** 2 <= $br * $br;
				if ($inA && !$inB) {
					$t = 1.0 - (($x + $y) / 62.0);
					$this->set($x, $y, $ramp[(int)max(0, min(count($ramp) - 1, floor($t * count($ramp) + 0.5)))]);
				}
			}
		}
	}

	/** recolour the drawn pixels inside a box with a function of x (light that fades to one side, a split) */
	public function tint(int $x0, int $y0, int $x1, int $y1, callable $f): void
	{
		for ($y = $y0; $y <= $y1; $y++) {
			for ($x = $x0; $x <= $x1; $x++) {
				if ($this->has($x, $y)) {
					$c = $f($x, $y, $this->px[$y][$x]);
					if ($c !== null) {
						$this->px[$y][$x] = $c;
					}
				}
			}
		}
	}

	public function line(int $x0, int $y0, int $x1, int $y1, string $hex): void
	{
		$dx = abs($x1 - $x0);
		$dy = -abs($y1 - $y0);
		$sx = $x0 < $x1 ? 1 : -1;
		$sy = $y0 < $y1 ? 1 : -1;
		$err = $dx + $dy;
		while (true) {
			$this->set($x0, $y0, $hex);
			if ($x0 === $x1 && $y0 === $y1) {
				break;
			}
			$e2 = 2 * $err;
			if ($e2 >= $dy) {
				$err += $dy;
				$x0 += $sx;
			}
			if ($e2 <= $dx) {
				$err += $dx;
				$y0 += $sy;
			}
		}
	}

	/**
	 * a straight bar of a given width from (x0, y0) to (x1, y1) with round ends (a blade, a shaft, a handle), shaded
	 * across its width: the side facing up and right lit (15.11's weapons lie from the top left to the bottom right,
	 * their light along the upper edge), the other side in shadow
	 */
	public function bar(float $x0, float $y0, float $x1, float $y1, float $w, array $ramp, float $lift = 0.0): void
	{
		$len = hypot($x1 - $x0, $y1 - $y0);
		[$ux, $uy] = [($x1 - $x0) / $len, ($y1 - $y0) / $len];
		for ($y = 0; $y < 32; $y++) {
			for ($x = 0; $x < 32; $x++) {
				[$px, $py] = [$x + 0.5 - $x0, $y + 0.5 - $y0];
				$along = max(0.0, min($len, $px * $ux + $py * $uy));
				[$qx, $qy] = [$px - $along * $ux, $py - $along * $uy];
				if (hypot($qx, $qy) > $w / 2) {
					continue;
				}
				$across = ($qx * $uy - $qy * $ux) / max(0.5, $w / 2); // +1 on the up-right side
				$t = 0.5 + 0.4 * $across + $lift;
				$this->set($x, $y, $ramp[(int)max(0, min(count($ramp) - 1, floor($t * count($ramp))))]);
			}
		}
	}

	/** CipSoft's outline: near-black on every drawn pixel that touches the outside (inside the silhouette) */
	public function outlineInside(): void
	{
		$edge = [];
		foreach ($this->px as $y => $row) {
			foreach ($row as $x => $hex) {
				foreach ([[-1, 0], [1, 0], [0, -1], [0, 1]] as [$dx, $dy]) {
					if (!$this->has($x + $dx, $y + $dy)) {
						$edge[] = [$x, $y];
						break;
					}
				}
			}
		}
		foreach ($edge as [$x, $y]) {
			$this->px[$y][$x] = EDGE;
		}
	}

	public function save(string $path): void
	{
		$img = imagecreatetruecolor(32, 32);
		imagealphablending($img, false);
		imagesavealpha($img, true);
		imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
		foreach ($this->px as $y => $row) {
			foreach ($row as $x => $hex) {
				imagesetpixel($img, $x, $y, imagecolorallocatealpha($img, hexdec(substr($hex, 0, 2)), hexdec(substr($hex, 2, 2)), hexdec(substr($hex, 4, 2)), 0));
			}
		}
		imagepng($img, $path);
	}
}

/** zenith helm: a closed, rounded great helm with a full-moon disc behind its crown like a halo; a lit visor slit */
function zenithHelm(): Canvas
{
	$c = new Canvas();
	$c->ellipse(16.0, 10.0, 11.0, 10.0, [GOLD[2], GOLD[3]], 0.0); // the halo's gold edge, behind the crown
	$c->ellipse(16.0, 10.0, 10.0, 9.0, MOON, 0.15);        // the full-moon halo
	$c->ellipse(16.0, 14.5, 7.5, 8.0, RAMP, 0.05);         // the rounded dome
	$c->poly([[9, 15], [23, 15], [22, 25], [18.5, 29], [13.5, 29], [10, 25]], RAMP, 0.0); // the tapered jaw
	for ($x = 9; $x <= 23; $x++) {                          // a gold band where the dome meets the face
		if ($c->has($x, 15)) {
			$c->set($x, 15, GOLD[$x < 16 ? 4 : 3]);
		}
	}
	for ($x = 11; $x <= 21; $x++) {                         // the visor slit, moonlight inside
		$c->set($x, 18, '070b1d');
		$c->set($x, 19, $x < 16 ? 'fff2c4' : 'f0d68a');
	}
	for ($y = 7; $y <= 27; $y++) {                          // the brow ridge
		if ($y !== 18 && $y !== 19) {
			$c->set(16, $y, $y < 15 ? '9fb2e6' : '31458c');
		}
	}
	for ($x = 14; $x <= 18; $x++) {                         // the gold rim at the chin
		$c->set($x, 28, GOLD[3]);
	}
	$c->outlineInside();
	return $c;
}

/** zenith plate: broad plate, round pauldrons, the full-moon disc on the chest, gold along the edges */
function zenithPlate(): Canvas
{
	$c = new Canvas();
	$c->poly([[10, 8], [22, 8], [23.5, 20], [21.5, 24], [10.5, 24], [8.5, 20]], RAMP, 0.08); // the breastplate, a waist
	$c->poly([[10.5, 24], [21.5, 24], [22.5, 29], [9.5, 29]], RAMP, -0.1); // the faulds
	foreach ([26, 28] as $y) {                               // their plate lines
		for ($x = 10; $x <= 22; $x++) {
			if ($c->has($x, $y)) {
				$c->set($x, $y, RAMP[2]);
			}
		}
	}
	$c->ellipse(8.5, 11.0, 5.0, 4.5, RAMP, 0.12);           // the round pauldrons
	$c->ellipse(23.5, 11.0, 5.0, 4.5, RAMP, -0.05);
	$c->line(4, 13, 7, 7, GOLD[4]);                          // their gold rims
	$c->line(28, 13, 25, 7, GOLD[3]);
	for ($x = 12; $x <= 20; $x++) {                          // the gorget, gold
		$c->set($x, 7, GOLD[3]);
		$c->set($x, 8, GOLD[2]);
	}
	$c->ellipse(16.0, 15.5, 4.0, 4.0, [GOLD[2], GOLD[3]], 0.0); // the full moon's gold ring
	$c->ellipse(16.0, 15.5, 3.0, 3.0, MOON, 0.25);          // the full moon on the chest
	for ($x = 10; $x <= 22; $x++) {                          // the belt, gold
		if ($c->has($x, 23)) {
			$c->set($x, 23, GOLD[$x < 16 ? 3 : 2]);
		}
	}
	$c->outlineInside();
	return $c;
}

/** two legs from a waist band (legs pieces); $ramp metal or cloth, $flare widens the hem */
function legs(Canvas $c, array $ramp, float $flare = 0.0): void
{
	$c->poly([[8, 4], [24, 4], [24, 8], [8, 8]], $ramp, 0.1);
	$c->poly([[8, 7], [15.5, 7], [15.2 - $flare * 0.2, 29], [8.5 - $flare, 29]], $ramp, 0.12);
	$c->poly([[16.5, 7], [24, 7], [23.5 + $flare, 29], [16.8 + $flare * 0.2, 29]], $ramp, -0.05);
}

/** zenith greaves: plate legs, round knee cops (two small discs), gold bands at the hips */
function zenithGreaves(): Canvas
{
	$c = new Canvas();
	legs($c, RAMP);
	for ($x = 8; $x <= 24; $x++) {
		if ($c->has($x, 5)) {
			$c->set($x, 5, GOLD[$x < 16 ? 4 : 3]);
			$c->set($x, 6, GOLD[2]);
		}
	}
	$c->ellipse(12.0, 17.5, 2.6, 2.6, MOON, 0.2);
	$c->ellipse(20.0, 17.5, 2.6, 2.6, MOON, 0.0);
	foreach ([[9, 15], [17, 23]] as [$a, $b]) {
		for ($x = $a; $x <= $b; $x++) {
			$c->set($x, 27, GOLD[3]);
		}
	}
	$c->outlineInside();
	return $c;
}

/** ascendant coif: a hooded coif with a crescent crest sweeping up from the brow */
function ascendantCoif(): Canvas
{
	$c = new Canvas();
	$c->poly([[8, 23], [24, 23], [26, 29.5], [6, 29.5]], RAMP, -0.15); // the mail falling on the shoulders
	$c->ellipse(16.0, 19.0, 8.0, 9.0, RAMP, -0.12);                  // the hood, darker so the crest stands out
	$c->ellipse(16.0, 21.0, 3.2, 3.6, ['070b1d', '0e1430'], 0.0);    // the face opening
	$c->crescent(16.0, 5.0, 6.2, 16.0, 1.8, 5.4, PALE_BLUE);         // the crest: a crescent, horns up, set on the brow
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => ($y > 9 && $y < 26 && ($x === 8 || $x === 9) && $h !== '070b1d') ? PALE_BLUE[1] : null); // a pale edge light
	$c->outlineInside();
	return $c;
}

/** ascendant mail: scale mail with a pale blue crescent across the chest, shoulder to hip, like a drawn bow */
function ascendantMail(): Canvas
{
	$c = new Canvas();
	$c->poly([[10, 8], [22, 8], [23, 21], [21, 28], [11, 28], [9, 21]], RAMP, 0.08);
	$c->ellipse(9.5, 10.5, 3.6, 3.4, RAMP, 0.1);
	$c->ellipse(22.5, 10.5, 3.6, 3.4, RAMP, -0.05);
	$c->tint(8, 8, 24, 28, fn($x, $y, $h) => ($y % 3 === 0 && ($x + intdiv($y, 3)) % 2 === 0) ? RAMP[1] : null); // scales
	$c->tint(8, 8, 24, 28, function ($x, $y, $h) {                  // the crescent, a bow from the left shoulder to the right hip
		$inA = ($x + 0.5 - 20.0) ** 2 + ($y + 0.5 - 13.0) ** 2 <= 10.5 ** 2;
		$inB = ($x + 0.5 - 22.5) ** 2 + ($y + 0.5 - 10.5) ** 2 <= 9.5 ** 2;
		return ($inA && !$inB && $x >= 10 && $x <= 22) ? PALE_BLUE[min(3, max(0, 3 - intdiv($x + $y - 18, 6)))] : null;
	});
	for ($x = 10; $x <= 22; $x++) {
		if ($c->has($x, 25)) {
			$c->set($x, 25, '5a4316');
		}
	}
	$c->outlineInside();
	return $c;
}

/** ascendant leggings: scaled legs with crescent knee guards */
function ascendantLeggings(): Canvas
{
	$c = new Canvas();
	legs($c, RAMP);
	$c->tint(8, 7, 24, 29, fn($x, $y, $h) => ($y % 3 === 0 && ($x + intdiv($y, 3)) % 2 === 0) ? RAMP[1] : null);
	$c->crescent(12.0, 18.5, 3.2, 12.0, 16.6, 2.8, PALE_BLUE);
	$c->crescent(20.0, 18.5, 3.2, 20.0, 16.6, 2.8, PALE_BLUE);
	for ($x = 8; $x <= 24; $x++) {
		if ($c->has($x, 5)) {
			$c->set($x, 5, '5a4316');
		}
	}
	$c->outlineInside();
	return $c;
}

/** moonless cowl: a deep hood, a dark face with two starlight points, the new-moon ring on the brow */
function moonlessCowl(): Canvas
{
	$c = new Canvas();
	$c->poly([[16, 2], [24, 12], [25.5, 24], [21, 29.5], [11, 29.5], [6.5, 24], [8, 12]], VIOLET, 0.25);
	$c->ellipse(16.0, 19.0, 5.0, 6.0, ['0c0716', '0c0716'], 0.0);
	$c->set(14, 19, STAR);
	$c->set(18, 19, STAR);
	$c->ellipse(16.0, 10.5, 2.6, 2.6, ['3b2466', '6a4bb0'], 0.2);
	$c->ellipse(16.0, 10.5, 1.3, 1.3, ['0c0716', '0c0716'], 0.0);
	$c->set(16, 10, STAR);
	$c->outlineInside();
	return $c;
}

/** moonless robe: a long night-sky robe, a few star pinpoints, the new-moon ring on the chest */
function moonlessRobe(): Canvas
{
	$c = new Canvas();
	$c->poly([[11, 4], [21, 4], [24, 11], [26, 29.5], [6, 29.5], [8, 11]], VIOLET, 0.3);
	$c->poly([[8, 9], [11, 9], [9.5, 22], [5, 22]], VIOLET, 0.25);
	$c->poly([[21, 9], [24, 9], [27, 22], [22.5, 22]], VIOLET, 0.1);
	for ($x = 12; $x <= 20; $x++) {
		$c->set($x, 4, GOLD[3]);
		$c->set($x, 5, GOLD[2]);
	}
	$c->ellipse(16.0, 12.5, 3.2, 3.2, ['3b2466', '6a4bb0'], 0.2);
	$c->ellipse(16.0, 12.5, 1.6, 1.6, ['0c0716', '0c0716'], 0.0);
	$c->set(16, 12, STAR);
	foreach ([[11, 20], [20, 23], [14, 26], [22, 17], [9, 26], [18, 19], [12, 15]] as [$x, $y]) {
		if ($c->has($x, $y)) {
			$c->set($x, $y, STAR);
		}
	}
	$c->outlineInside();
	return $c;
}

/** moonless leggings: dark trousers with a starry hem */
function moonlessLeggings(): Canvas
{
	$c = new Canvas();
	legs($c, VIOLET, 0.8);
	foreach ([[10, 27], [13, 26], [9, 24], [19, 27], [22, 26], [23, 24], [12, 22], [20, 21]] as [$x, $y]) {
		if ($c->has($x, $y)) {
			$c->set($x, $y, STAR);
		}
	}
	for ($x = 8; $x <= 24; $x++) {
		if ($c->has($x, 5)) {
			$c->set($x, 5, '3b2466');
		}
	}
	$c->outlineInside();
	return $c;
}

/** waning circlet: a thin circlet, a teal waning moon on the brow, its light fading east */
function waningCirclet(): Canvas
{
	$c = new Canvas();
	$c->ellipse(16.0, 19.0, 12.5, 6.5, RAMP, 0.1);
	foreach ($c->px as $y => $row) {                                 // keep only a band: remove the inner ellipse
		foreach ($row as $x => $h) {
			if ((($x + 0.5 - 16.0) / 10.5) ** 2 + (($y + 0.5 - 19.5) / 4.3) ** 2 < 1.0) {
				unset($c->px[$y][$x]);
			}
		}
	}
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => $y < 18 ? GOLD[$x < 16 ? 3 : 2] : null); // the band's gold top
	$c->ellipse(16.0, 13.0, 4.2, 4.2, TEAL, 0.3);                     // the waning moon
	$c->tint(11, 8, 21, 18, fn($x, $y, $h) => ($y >= 9 && $y <= 17 && $x >= 12 && $x <= 20) ? TEAL[max(0, min(4, 4 - intdiv($x - 12, 2)))] : null);
	$c->outlineInside();
	return $c;
}

/** waning mantle: a flowing mantle, its left side lit sea-teal, fading to night blue on the right */
function waningMantle(): Canvas
{
	$c = new Canvas();
	$c->poly([[12, 4], [20, 4], [25, 10], [27, 29.5], [5, 29.5], [7, 10]], CLOTH, 0.15);
	$c->ellipse(16.0, 6.0, 5.0, 3.0, CLOTH, 0.25);
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => $x < 13 ? onRamp($h, TEAL) : ($x < 17 ? onRamp($h, [TEAL[0], TEAL[1], CLOTH[3], CLOTH[4]]) : null));
	foreach ([11, 16, 21] as $fx) {                                  // the folds
		for ($y = 12; $y <= 28; $y++) {
			if ($c->has($fx, $y)) {
				$c->set($fx, $y, $fx < 13 ? TEAL[1] : CLOTH[1]);
			}
		}
	}
	$c->ellipse(16.0, 9.0, 2.4, 2.4, TEAL, 0.3);                      // the clasp: the waning moon
	$c->outlineInside();
	return $c;
}

/** waning sarong: a wrapped skirt with a wave-shaped hem, its teal fading east */
function waningSarong(): Canvas
{
	$c = new Canvas();
	$c->poly([[10, 4], [22, 4], [25.5, 24], [6.5, 24]], CLOTH, 0.15);
	for ($x = 6; $x <= 25; $x++) {                                   // the wave hem
		$bottom = 26 + (int)round(1.6 * sin($x * 0.75));
		for ($y = 24; $y <= $bottom; $y++) {
			if ($x >= 7 && $x <= 25) {
				$c->set($x, $y, $y === $bottom ? TEAL[3] : CLOTH[2]);
			}
		}
	}
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => $x < 13 ? onRamp($h, TEAL) : null);
	for ($x = 10; $x <= 22; $x++) {                                   // the sash
		$c->set($x, 5, GOLD[3]);
		$c->set($x, 6, GOLD[2]);
	}
	$c->line(18, 7, 14, 23, CLOTH[1]);                               // the wrap's edge
	$c->outlineInside();
	return $c;
}

/** meridian mengu: a face mask, the left half lit, the right half in shadow */
function meridianMengu(): Canvas
{
	$c = new Canvas();
	$c->ellipse(16.0, 16.0, 9.5, 11.5, RAMP, 0.1);
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => $x <= 15 ? onRamp($h, LIGHT) : onRamp($h, SHADOW));
	foreach ([[10, 14], [18, 22]] as [$a, $b]) {                     // the eye slits
		for ($x = $a; $x <= $b; $x++) {
			$c->set($x, 14, '070b1d');
		}
	}
	foreach ([20, 22, 24] as $y) {                                    // the mouth grille
		for ($x = 12; $x <= 20; $x++) {
			$c->set($x, $y, '0e1430');
		}
	}
	$c->ellipse(16.0, 8.0, 2.3, 2.3, ['f0d68a', 'fff7e0'], 0.3);     // the half moon on the brow
	$c->tint(16, 5, 19, 11, fn($x, $y, $h) => ($h === 'f0d68a' || $h === 'fff7e0') ? '152049' : null);
	$c->outlineInside();
	return $c;
}

/** meridian tanko: a breastplate split down the middle, light and shadow, the half-moon emblem at the centre */
function meridianTanko(): Canvas
{
	$c = new Canvas();
	$c->poly([[9, 5], [23, 5], [24, 23], [22, 29.5], [10, 29.5], [8, 23]], RAMP, 0.1);
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => $x <= 15 ? onRamp($h, LIGHT) : onRamp($h, SHADOW));
	foreach ([14, 18, 22, 26] as $y) {                                // the lames
		for ($x = 8; $x <= 24; $x++) {
			if ($c->has($x, $y)) {
				$c->set($x, $y, $x <= 15 ? 'a8822e' : '070b1d');
			}
		}
	}
	$c->ellipse(16.0, 10.0, 2.6, 2.6, ['f0d68a', 'fff7e0'], 0.3);
	$c->tint(16, 7, 19, 13, fn($x, $y, $h) => ($h === 'f0d68a' || $h === 'fff7e0') ? '24346f' : null);
	$c->outlineInside();
	return $c;
}

/** meridian hakama: wide trousers, one leg lit and one in shadow */
function meridianHakama(): Canvas
{
	$c = new Canvas();
	legs($c, CLOTH, 2.0);
	$c->tint(0, 0, 31, 31, fn($x, $y, $h) => $x <= 15 ? onRamp($h, LIGHT) : onRamp($h, SHADOW));
	foreach ([11, 13, 19, 21] as $px) {                              // the pleats
		for ($y = 9; $y <= 28; $y++) {
			if ($c->has($px, $y)) {
				$c->set($px, $y, $px <= 15 ? 'a8822e' : '070b1d');
			}
		}
	}
	for ($x = 8; $x <= 24; $x++) {
		if ($c->has($x, 5)) {
			$c->set($x, 5, GOLD[3]);
		}
	}
	$c->outlineInside();
	return $c;
}

// --- the weapons (S2, 2026-10-07): as 15.11's own lie in their square, the head or the blade's tip at the top left and
// the grip running to the bottom right (the bow a wide arc, the claws across the square)

/** a stamp of discs along a circle's arc from angle $a0 to $a1 (degrees, 0 = right, 90 = down), thickest in the middle */
function arc(Canvas $c, float $cx, float $cy, float $r, float $a0, float $a1, float $w0, float $w1, array $ramp,
	float $lift = 0.0): void
{
	for ($s = 0.0; $s <= 1.0001; $s += 0.01) {
		$a = deg2rad($a0 + ($a1 - $a0) * $s);
		$w = $w0 + ($w1 - $w0) * sin(M_PI * $s);
		$c->ellipse($cx + $r * cos($a), $cy + $r * sin($a), max(0.6, $w / 2), max(0.6, $w / 2), $ramp, $lift);
	}
}

/** the zenith emblem's place: a gold ring with the white-gold full moon in it */
function fullMoon(Canvas $c, float $cx, float $cy, float $r): void
{
	$c->ellipse($cx, $cy, $r, $r, [GOLD[2], GOLD[3]], 0.0);
	$c->ellipse($cx, $cy, $r - 0.9, $r - 0.9, MOON, 0.25);
}

/** zenith blade: a straight one-handed sword, night-blue steel with a pale edge, a round disc guard holding the emblem */
function zenithBlade(): Canvas
{
	$c = new Canvas();
	$c->bar(4.0, 4.0, 19.5, 19.5, 3.8, RAMP, 0.1);
	$c->line(5, 4, 19, 18, '9fb2e6');                                // the pale edge
	$c->bar(22.5, 22.5, 27.0, 27.0, 2.4, ['0e1430', '24346f'], 0.0);  // the grip
	fullMoon($c, 21.0, 21.0, 3.4);                                    // the disc guard
	$c->ellipse(28.0, 28.0, 1.7, 1.7, [GOLD[2], GOLD[3]], 0.1);      // the pommel
	$c->outlineInside();
	return $c;
}

/** zenith longsword: a long two-handed sword with a wider blade, the emblem in a round pommel and a disc guard */
function zenithLongsword(): Canvas
{
	$c = new Canvas();
	$c->bar(2.5, 2.5, 20.5, 20.5, 4.8, RAMP, 0.1);
	$c->line(4, 2, 20, 18, '9fb2e6');
	$c->bar(23.5, 23.5, 27.5, 27.5, 2.6, ['0e1430', '24346f'], 0.0);
	$c->ellipse(21.5, 21.5, 3.6, 3.6, [GOLD[2], GOLD[3]], 0.0);      // the disc guard
	fullMoon($c, 28.6, 28.6, 2.6);                                    // the round pommel with the emblem
	$c->outlineInside();
	return $c;
}

/** zenith hatchet: a one-handed axe whose head is a half disc; the emblem on the socket */
function zenithHatchet(): Canvas
{
	$c = new Canvas();
	$c->ellipse(9.0, 9.0, 7.0, 7.0, RAMP, 0.1);                       // the head: a disc ...
	foreach ($c->px as $y => $row) {                                  // ... cut across the haft: its top-left half kept
		foreach ($row as $x => $h) {
			if ($x + $y > 17) {
				unset($c->px[$y][$x]);
			}
		}
	}
	$c->bar(8.5, 8.5, 28.0, 28.0, 3.2, ['152049', '24346f', '31458c'], 0.0); // the haft, from inside the head
	fullMoon($c, 10.5, 10.5, 2.4);                                    // the emblem on the socket
	$c->outlineInside();
	return $c;
}

/** zenith greataxe: a two-handed axe, one broad crescent blade, the full-moon disc set into the blade by the socket */
function zenithGreataxe(): Canvas
{
	$c = new Canvas();
	$c->bar(9.0, 9.0, 29.0, 29.0, 3.4, ['152049', '24346f', '31458c'], 0.0);
	$c->crescent(9.5, 9.5, 9.0, 14.5, 14.5, 7.0, RAMP);              // the broad crescent blade, its edge to the top left
	fullMoon($c, 11.5, 11.5, 2.8);
	$c->outlineInside();
	return $c;
}

/** zenith mace: a one-handed mace with a round moon-orb head and a gold collar */
function zenithMace(): Canvas
{
	$c = new Canvas();
	$c->bar(13.0, 13.0, 28.0, 28.0, 3.2, ['152049', '24346f', '31458c'], 0.0);
	$c->ellipse(9.5, 9.5, 6.4, 6.4, MOON, 0.0);                       // the moon orb
	$c->ellipse(14.5, 14.5, 2.4, 2.4, [GOLD[2], GOLD[3]], 0.1);      // the collar
	$c->ellipse(28.0, 28.0, 1.6, 1.6, [GOLD[2], GOLD[3]], 0.1);
	$c->outlineInside();
	return $c;
}

/** zenith warhammer: a two-handed hammer with a disc-faced head; the emblem on both faces */
function zenithWarhammer(): Canvas
{
	$c = new Canvas();
	$c->bar(10.5, 10.5, 29.0, 29.0, 3.4, ['152049', '24346f', '31458c'], 0.0);
	$c->bar(3.5, 15.5, 15.5, 3.5, 5.4, RAMP, 0.1);                   // the head, across the haft
	fullMoon($c, 4.6, 14.4, 2.6);                                     // a full-moon face at each end
	fullMoon($c, 14.4, 4.6, 2.6);
	$c->outlineInside();
	return $c;
}

/** ascendant bow: the bow is the crescent itself, two pale blue limbs rising to fine gold tips, a night-blue grip */
function ascendantBow(): Canvas
{
	$c = new Canvas();
	$c->line(5, 27, 27, 5, PALE_BLUE[2]);                             // the string
	arc($c, 27.0, 27.0, 22.0, 180.0, 270.0, 2.2, 4.6, PALE_BLUE, 0.15); // the limbs: one crescent, thick at the grip
	$c->bar(10.5, 13.5, 13.5, 10.5, 3.4, ['152049', '24346f'], 0.0); // the night-blue grip
	$c->ellipse(5.5, 27.0, 1.2, 1.2, [GOLD[3], GOLD[4]], 0.2);       // the fine gold tips
	$c->ellipse(27.0, 5.5, 1.2, 1.2, [GOLD[3], GOLD[4]], 0.2);
	$c->outlineInside();
	return $c;
}

/** ascendant crossbow: a crossbow whose prod is a crescent; the emblem at the tip of a night-blue stock */
function ascendantCrossbow(): Canvas
{
	$c = new Canvas();
	$c->bar(9.0, 9.0, 28.5, 28.5, 3.4, RAMP, 0.0);                   // the stock
	$c->line(4, 17, 17, 4, PALE_BLUE[2]);                             // the string
	arc($c, 17.0, 17.0, 13.0, 180.0, 270.0, 2.2, 4.0, PALE_BLUE, 0.15); // the crescent prod
	$c->crescent(7.0, 7.0, 2.8, 8.4, 8.4, 2.4, [PALE_BLUE[2], PALE_BLUE[3]]); // the emblem at the stock's tip
	$c->outlineInside();
	return $c;
}

/** moonless wand: a slim black wand with an open ring head and a star inside the ring */
function moonlessWand(): Canvas
{
	$c = new Canvas();
	$c->bar(12.0, 12.0, 28.0, 28.0, 2.8, VIOLET, 0.0);
	$c->ellipse(8.0, 8.0, 5.2, 5.2, VIOLET, 0.15);                    // the ring head ...
	foreach ($c->px as $y => $row) {                                  // ... open in the middle
		foreach ($row as $x => $h) {
			if (($x + 0.5 - 8.0) ** 2 + ($y + 0.5 - 8.0) ** 2 < 2.9 ** 2) {
				unset($c->px[$y][$x]);
			}
		}
	}
	foreach ([[7, 7], [8, 7], [7, 8], [8, 8], [7, 6], [6, 7], [8, 9], [9, 8]] as [$x, $y]) { // the star inside the ring
		$c->set($x, $y, STAR);
	}
	$c->ellipse(12.5, 12.5, 1.8, 1.8, [GOLD[2], GOLD[3]], 0.1);      // a gold band under the ring
	$c->outlineInside();
	return $c;
}

/** waning rod: a pale driftwood rod with a teal waning moon at its head */
function waningRod(): Canvas
{
	$c = new Canvas();
	$c->bar(11.0, 11.0, 28.0, 28.0, 2.8, [CLOTH[3], CLOTH[4], CLOTH[5]], 0.1); // the pale rod
	foreach ([[15, 16], [20, 19], [24, 25]] as [$x, $y]) {            // a few knots in the wood
		$c->set($x, $y, CLOTH[2]);
	}
	$c->ellipse(8.5, 8.5, 5.4, 5.4, TEAL, 0.2);                       // the waning moon at its head
	$c->tint(3, 3, 14, 14, fn($x, $y, $h) => in_array($h, TEAL, true) ? TEAL[max(0, min(4, 4 - intdiv($x - 3, 2)))] : null);
	$c->outlineInside();
	return $c;
}

/** meridian claws: a pair of claws, one lit and one in shadow, joined by the emblem */
function meridianClaws(): Canvas
{
	$c = new Canvas();
	$c->bar(4.0, 12.0, 22.0, 9.0, 3.2, LIGHT, 0.1);                  // the lit claw
	$c->bar(4.0, 12.0, 2.5, 15.5, 2.0, LIGHT, 0.1);                  // its hooked tip
	$c->bar(6.0, 23.0, 23.0, 20.0, 3.2, SHADOW, 0.2);                // the claw in shadow
	$c->bar(6.0, 23.0, 4.5, 26.5, 2.0, SHADOW, 0.2);
	$c->ellipse(24.5, 15.5, 4.6, 4.6, [GOLD[2], GOLD[3]], 0.0);      // the emblem joining them: the half moon
	$c->ellipse(24.5, 15.5, 3.6, 3.6, LIGHT, 0.2);
	$c->tint(24, 11, 29, 20, fn($x, $y, $h) => in_array($h, LIGHT, true) ? SHADOW[2] : null);
	$c->bar(26.5, 15.5, 30.0, 15.5, 2.6, ['152049', '24346f'], 0.0); // the grip
	$c->outlineInside();
	return $c;
}

$out = $argv[1] ?? '';
if ($out === '' || !is_dir($out)) {
	fwrite(STDERR, "usage: sketch.php <out folder> [piece ...]\n");
	exit(2);
}
$pieces = ['zenith-helm' => 'zenithHelm', 'zenith-plate' => 'zenithPlate', 'zenith-greaves' => 'zenithGreaves',
	'ascendant-coif' => 'ascendantCoif', 'ascendant-mail' => 'ascendantMail', 'ascendant-leggings' => 'ascendantLeggings',
	'moonless-cowl' => 'moonlessCowl', 'moonless-robe' => 'moonlessRobe', 'moonless-leggings' => 'moonlessLeggings',
	'waning-circlet' => 'waningCirclet', 'waning-mantle' => 'waningMantle', 'waning-sarong' => 'waningSarong',
	'meridian-mengu' => 'meridianMengu', 'meridian-tanko' => 'meridianTanko', 'meridian-hakama' => 'meridianHakama',
	'zenith-blade' => 'zenithBlade', 'zenith-longsword' => 'zenithLongsword', 'zenith-hatchet' => 'zenithHatchet',
	'zenith-greataxe' => 'zenithGreataxe', 'zenith-mace' => 'zenithMace', 'zenith-warhammer' => 'zenithWarhammer',
	'ascendant-bow' => 'ascendantBow', 'ascendant-crossbow' => 'ascendantCrossbow', 'moonless-wand' => 'moonlessWand',
	'waning-rod' => 'waningRod', 'meridian-claws' => 'meridianClaws'];
$want = array_slice($argv, 2) ?: array_keys($pieces);
foreach ($want as $name) {
	if (!isset($pieces[$name])) {
		fwrite(STDERR, "no sketch for $name\n");
		exit(2);
	}
	$pieces[$name]()->save("$out/$name.png");
	echo "written $out/$name.png\n";
}
