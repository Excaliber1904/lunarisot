<?php
// LunarisOT (S2, 2026-10-07): the Phase Regalia's pieces, from the owner's picked PixelLab drafts (SOURCES.txt 2c) to
// finished 32 x 32 base pictures (S2 step 4). S1d's method for Antirra (make_frames.php version 3 in
// deploy/assets/drafts/antirra-grayhound/; deploy/BOSS-SPRITES.md section 7): our own scripted steps, each reviewable,
// then hand maps for what a script cannot judge. The steps, in order:
//   1. the set's palette: every pixel to the nearest colour of the set's forced palette (armor/palette-<set>.png, the
//      approved brief's ramps), so each pixel is a material and a step of that material's ramp;
//   2. CipSoft's size (BRIEF.md section 1, measured on the 91 real pieces): a draft narrower or shorter than the
//      smallest real piece of its kind grows by repeating its quietest columns or rows (where the picture changes
//      least from one to the next), taken in turn left and right of its middle so it stays balanced; never by
//      resampling, so every pixel stays a drawn colour; then it is centred in the square;
//   3. light from the top left: a pixel on the top or left edge of its material, darker than the material around it,
//      one step lighter; one on the bottom or right edge, lighter than the material around it, one step darker (only
//      where the part is 3 px or thicker; the drafts' own shading stays where it already agrees with the light);
//   4. the outline completed inside the silhouette (S1d's rule): a light edge pixel of a part 2 px or wider becomes
//      the near-black outline itself, so the silhouette stays as drawn; a 1-px part gets it on its open sides;
//   5. the tidy: a near-black pixel sticking out of the silhouette (one drawn neighbour or none in 8 directions) goes;
//      in a 2 x 2 block of outline the pixel furthest inside takes its neighbours' colour; a pixel of one material
//      alone among another takes its neighbours' most common colour;
//   6. and 7. the emblem (emblems.php) and the hand finishing: hand/<piece>-<draft>.txt (the format above handFinish);
//   8. the seal: the outline completed once more and its strays removed.
// Run: tools\php\php.exe deploy\assets\drafts\phase-regalia\make_items.php <out folder> [--drafts picks|compare|all]
//        [--pieces zenith-helm,...] [--until <step 1-8>] [--dump]
// Writes <out>/<piece>.png (the picks) or <out>/<piece>-<draft>.png (compare: the pick and its alternative; all: every
// draft), each with its gleam spec <name>.json beside it (tools/item-gleam), and prints each picture's size; --dump
// also prints the picture in the hand maps' cells.
declare(strict_types=1);
require __DIR__ . '/emblems.php';

// each set's materials: their ramps dark to light, together exactly the set's forced palette (armor/palette-<set>.png).
// M night-blue metal, C moon-cloth, G gold (zenith's white-gold moonlight on top of it), P ascendant's pale blue,
// V moonless violet-black, S starlight, N moonless night blue, T waning's sea-teal, L meridian's lit half
const SETS = [
	'zenith' => ['M' => ['070b1d', '0e1430', '152049', '24346f', '31458c', '5a70b8', '9fb2e6'],
		'G' => ['3a2a0c', '5a4316', 'a8822e', 'd9b45a', 'f0d68a', 'fff2c4', 'fffdf4']],
	'ascendant' => ['M' => ['070b1d', '0e1430', '152049', '24346f', '31458c', '5a70b8'],
		'P' => ['3b6fb0', '6fa3e0', 'a9d0ff', 'e3f0ff'], 'G' => ['5a4316', 'a8822e']],
	'moonless' => ['V' => ['0c0716', '1a0f2e', '3b2466', '6a4bb0'], 'S' => ['e8f0ff'], 'N' => ['0e1430', '152049'],
		'G' => ['a8822e', 'd9b45a']],
	'waning' => ['C' => ['0b1028', '17204a', '22306a', '34478f', '4d63ad', '7488c8'],
		'T' => ['0d3b3f', '1f6f72', '2fa3a0', '7fe0d6', 'd2fbf5'], 'G' => ['a8822e', 'd9b45a', 'f0d68a']],
	'meridian' => ['M' => ['070b1d', '0e1430', '152049', '24346f', '31458c', '5a70b8'],
		'L' => ['a8822e', 'f0d68a', 'fff2c4', 'fff7e0']],
];
const OUTLINE = 0x0a0a10; // the brief's near-black edge (CipSoft's item outlines: #000000 to #0d0d0c, 84% of them)

// the pieces: set, kind (CipSoft's sizes below), the owner's pick (SOURCES.txt 2c and 2d: after the first clean-up pass
// the owner took the front-view helm "with more detail", kept the leggings and took the cowl's fourth draft), and for
// the pieces the owner wants to compare finished ("Show me alternatives first"), the closest alternative draft
const PIECES = [
	'zenith-helm' => ['set' => 'zenith', 'kind' => 'helmet', 'pick' => 's2027'],
	'zenith-plate' => ['set' => 'zenith', 'kind' => 'armor', 'pick' => 's2027', 'alt' => 'words'],
	'zenith-greaves' => ['set' => 'zenith', 'kind' => 'legs', 'pick' => 's2027', 'alt' => 's2028'],
	'ascendant-coif' => ['set' => 'ascendant', 'kind' => 'helmet', 'pick' => 's2026', 'alt' => 's2029'],
	'ascendant-mail' => ['set' => 'ascendant', 'kind' => 'armor', 'pick' => 's2028', 'alt' => 's2029'],
	'ascendant-leggings' => ['set' => 'ascendant', 'kind' => 'legs', 'pick' => 's2026'],
	'moonless-cowl' => ['set' => 'moonless', 'kind' => 'helmet', 'pick' => 's2029'],
	'moonless-robe' => ['set' => 'moonless', 'kind' => 'armor', 'pick' => 's2028', 'alt' => 's2026'],
	'moonless-leggings' => ['set' => 'moonless', 'kind' => 'legs', 'pick' => 's2028', 'alt' => 's2029'],
	'waning-circlet' => ['set' => 'waning', 'kind' => 'circlet', 'pick' => 's2028', 'alt' => 's2026'],
	'waning-mantle' => ['set' => 'waning', 'kind' => 'armor', 'pick' => 's2026', 'alt' => 's2027'],
	'waning-sarong' => ['set' => 'waning', 'kind' => 'legs', 'pick' => 's2026', 'alt' => 's2029'],
	'meridian-mengu' => ['set' => 'meridian', 'kind' => 'helmet', 'pick' => 's2026', 'alt' => 's2029'],
	'meridian-tanko' => ['set' => 'meridian', 'kind' => 'armor', 'pick' => 's2027', 'alt' => 's2029'],
	'meridian-hakama' => ['set' => 'meridian', 'kind' => 'legs', 'pick' => 's2027', 'alt' => 's2028'],
];
// CipSoft's pieces of each kind among the 91 measured (frame 0, the drawn box): helmets 21-32 px wide (the spiritthorn
// helmet the narrowest) and mostly 24-32 tall, armors 26-32 wide and mostly 29-32 tall, legs 23-29 wide and mostly
// 30-32 tall (the bone kilt 24), the falcon circlet 30 x 20. A piece smaller than most of its kind looks small in a
// backpack (the owner, 2026-10-07: detail and size up to the real pieces). The minimum a piece grows to: [width, height]
const KIND_SIZE = ['helmet' => [22, 26], 'circlet' => [27, 17], 'armor' => [26, 29], 'legs' => [23, 30]];

// --- pictures as [y][x] => 0xRRGGBB (opaque pixels only: alpha 128 or more of 255)
function loadPx(string $path): array
{
	$img = imagecreatefrompng($path);
	if ($img === false || imagesx($img) !== 32 || imagesy($img) !== 32) {
		throw new RuntimeException("$path: not a 32 x 32 PNG");
	}
	$px = [];
	for ($y = 0; $y < 32; $y++) {
		for ($x = 0; $x < 32; $x++) {
			$c = imagecolorat($img, $x, $y);
			if ((($c >> 24) & 0x7f) < 64) {
				$px[$y][$x] = $c & 0xffffff;
			}
		}
	}
	return $px;
}

function savePx(array $px, string $path): void
{
	$img = imagecreatetruecolor(32, 32);
	imagealphablending($img, false);
	imagesavealpha($img, true);
	imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			imagesetpixel($img, $x, $y, imagecolorallocatealpha($img, $c >> 16, ($c >> 8) & 0xff, $c & 0xff, 0));
		}
	}
	imagepng($img, $path);
}

function has(array $px, int $x, int $y): bool
{
	return isset($px[$y][$x]);
}

/** @return array{int,int,int,int} x0, y0, x1, y1 of the drawn pixels */
function bbox(array $px): array
{
	$x0 = $y0 = 99;
	$x1 = $y1 = -1;
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			[$x0, $y0, $x1, $y1] = [min($x0, $x), min($y0, $y), max($x1, $x), max($y1, $y)];
		}
	}
	return [$x0, $y0, $x1, $y1];
}

function hexToInt(string $h): int
{
	return (int)hexdec($h);
}

function nearBlack(int $c): bool
{
	return max($c >> 16, ($c >> 8) & 0xff, $c & 0xff) <= 40;
}

function luma(int $c): float
{
	return 0.299 * ($c >> 16) + 0.587 * (($c >> 8) & 0xff) + 0.114 * ($c & 0xff);
}

// the tool's colour distance (`boss-sprites art palette`: red 2, green 4, blue 3)
function dist(int $a, int $b): float
{
	$dr = ($a >> 16) - ($b >> 16);
	$dg = (($a >> 8) & 0xff) - (($b >> 8) & 0xff);
	$db = ($a & 0xff) - ($b & 0xff);
	return 2 * $dr * $dr + 4 * $dg * $dg + 3 * $db * $db;
}

// --- 1. the palette: a colour's material and step (0 = its ramp's darkest), the outline as material E
final class Palette
{
	/** @var array<string, list<int>> */
	public array $ramps = [];
	/** @var array<int, array{string,int}> */
	public array $of = [];

	public function __construct(string $set)
	{
		$this->of[OUTLINE] = ['E', 0];
		foreach (SETS[$set] as $m => $ramp) {
			$this->ramps[$m] = array_map('hexToInt', $ramp);
			foreach ($this->ramps[$m] as $i => $c) {
				$this->of[$c] ??= [$m, $i];
			}
		}
	}

	public function snap(int $c): int
	{
		$best = OUTLINE;
		$bd = INF;
		foreach (array_keys($this->of) as $p) {
			if (($d = dist($c, $p)) < $bd) {
				[$best, $bd] = [$p, $d];
			}
		}
		return $best;
	}

	public function mat(int $c): string
	{
		return $this->of[$c][0] ?? '?';
	}

	public function step(int $c): int
	{
		return $this->of[$c][1] ?? 0;
	}

	public function tone(string $m, int $step): int
	{
		$r = $this->ramps[$m];
		return $r[max(0, min(count($r) - 1, $step))];
	}
}

function palettize(array $px, Palette $pal): array
{
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			$px[$y][$x] = $pal->snap($c);
		}
	}
	return $px;
}

// --- 2. CipSoft's size: repeat the quietest column (or row) until the piece is wide (tall) enough
/** how much the picture changes from column $x to column $x + 1 (rows: transpose first) */
function seamCost(array $px, int $x, int $y0, int $y1): float
{
	$e = 0.0;
	for ($y = $y0; $y <= $y1; $y++) {
		$a = $px[$y][$x] ?? null;
		$b = $px[$y][$x + 1] ?? null;
		if ($a === null && $b === null) {
			continue;
		}
		// a change of silhouette costs most: repeating it would stretch a slanted edge
		$e += ($a === null || $b === null) ? 3.0 : min(2.0, sqrt(dist($a, $b)) / 120);
	}
	return $e;
}

function transpose(array $px): array
{
	$o = [];
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			$o[$x][$y] = $c;
		}
	}
	return $o;
}

/** repeat columns until the drawn box is $target wide; the repeated column and its neighbours are not taken again */
function growColumns(array $px, int $target): array
{
	$blocked = [];
	$side = 0; // 0 left of the middle, 1 right of it, in turn
	for ([$x0, $y0, $x1, $y1] = bbox($px); $x1 - $x0 + 1 < $target; [$x0, $y0, $x1, $y1] = bbox($px)) {
		$mid = ($x0 + $x1) / 2;
		$best = null;
		$bestE = INF;
		foreach ([$side, 1 - $side] as $s) { // the other side only when this one has no free column
			for ($x = $x0 + 1; $x < $x1 - 1; $x++) {
				if (isset($blocked[$x]) || ($s === 0 ? $x + 0.5 > $mid : $x + 0.5 < $mid)) {
					continue;
				}
				if (($e = seamCost($px, $x, $y0, $y1)) < $bestE) {
					[$best, $bestE] = [$x, $e];
				}
			}
			if ($best !== null) {
				break;
			}
		}
		if ($best === null) {
			if ($blocked === []) {
				break; // nothing left to repeat: the piece stays as wide as it is
			}
			$blocked = []; // every column taken once: a narrow piece may repeat one a second time
			continue;
		}
		$o = [];
		foreach ($px as $y => $row) {
			foreach ($row as $x => $c) {
				$o[$y][$x > $best ? $x + 1 : $x] = $c;
			}
			if (isset($row[$best])) {
				$o[$y][$best + 1] = $row[$best];
			}
		}
		$px = $o;
		$nb = [];
		foreach ($blocked as $x => $_) {
			$nb[$x > $best ? $x + 1 : $x] = true;
		}
		foreach ([$best - 1, $best, $best + 1, $best + 2] as $x) {
			$nb[$x] = true;
		}
		$blocked = $nb;
		$side = 1 - $side;
	}
	return $px;
}

/** the piece at CipSoft's size for its kind, centred in the 32 x 32 square */
function toSize(array $px, string $kind): array
{
	[$minW, $minH] = KIND_SIZE[$kind];
	[$x0, $y0, $x1, $y1] = bbox($px);
	if ($x1 - $x0 + 1 < $minW) {
		$px = growColumns($px, min(32, $minW));
	}
	[$x0, $y0, $x1, $y1] = bbox($px);
	if ($minH > 0 && $y1 - $y0 + 1 < $minH) {
		$px = transpose(growColumns(transpose($px), min(32, $minH)));
	}
	[$x0, $y0, $x1, $y1] = bbox($px);
	$dx = intdiv(32 - ($x1 - $x0 + 1), 2) - $x0;
	$dy = intdiv(32 - ($y1 - $y0 + 1), 2) - $y0;
	$o = [];
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			if ($x + $dx < 0 || $x + $dx > 31 || $y + $dy < 0 || $y + $dy > 31) {
				throw new RuntimeException('the piece no longer fits the 32 x 32 square');
			}
			$o[$y + $dy][$x + $dx] = $c;
		}
	}
	return $o;
}

// --- 3. light from the top left (only where a draft's own shading disagrees with it)
function relight(array $px, Palette $pal): array
{
	$o = $px;
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			$m = $pal->mat($c);
			if ($m === 'E' || $m === 'S' || count($pal->ramps[$m] ?? []) < 3) {
				continue;
			}
			$same = fn($xx, $yy) => isset($px[$yy][$xx]) && $pal->mat($px[$yy][$xx]) === $m;
			// the material's mean step in the 5 x 5 around
			$sum = 0;
			$n = 0;
			for ($dy = -2; $dy <= 2; $dy++) {
				for ($dx = -2; $dx <= 2; $dx++) {
					if ($same($x + $dx, $y + $dy)) {
						$sum += $pal->step($px[$y + $dy][$x + $dx]);
						$n++;
					}
				}
			}
			$mean = $sum / $n;
			$s = $pal->step($c);
			$litEdge = (!$same($x, $y - 1) && $same($x, $y + 1) && $same($x, $y + 2))
				|| (!$same($x - 1, $y) && $same($x + 1, $y) && $same($x + 2, $y));
			$shadeEdge = (!$same($x, $y + 1) && $same($x, $y - 1) && $same($x, $y - 2))
				|| (!$same($x + 1, $y) && $same($x - 1, $y) && $same($x - 2, $y));
			if ($litEdge && !$shadeEdge && $s < $mean) {
				$o[$y][$x] = $pal->tone($m, $s + 1);
			} elseif ($shadeEdge && !$litEdge && $s > $mean && $s > 1) {
				$o[$y][$x] = $pal->tone($m, $s - 1);
			}
		}
	}
	return $o;
}

// --- 4. the outline completed inside the silhouette
function isEdge(array $px, int $x, int $y): bool
{
	return !has($px, $x - 1, $y) || !has($px, $x + 1, $y) || !has($px, $x, $y - 1) || !has($px, $x, $y + 1);
}

function outlineInside(array $px): array
{
	$o = $px;
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			if (nearBlack($c) || !isEdge($px, $x, $y)) {
				continue;
			}
			// the part's width across each open side: 2 px or more when the pixel behind this one is drawn
			$thin = false;
			foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$dx, $dy]) {
				if (!has($px, $x + $dx, $y + $dy) && !has($px, $x - $dx, $y - $dy)) {
					$thin = true;
				}
			}
			if (!$thin) {
				$o[$y][$x] = OUTLINE;
				continue;
			}
			foreach ([[1, 0], [-1, 0], [0, 1], [0, -1]] as [$dx, $dy]) {
				$nx = $x + $dx;
				$ny = $y + $dy;
				if (!has($px, $nx, $ny) && $nx >= 0 && $ny >= 0 && $nx < 32 && $ny < 32) {
					$o[$ny][$nx] = OUTLINE;
				}
			}
		}
	}
	return $o;
}

// --- 5. the tidy
function neighbours8(array $px, int $x, int $y): array
{
	$n = [];
	foreach ([[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]] as [$dx, $dy]) {
		if (has($px, $x + $dx, $y + $dy)) {
			$n[] = $px[$y + $dy][$x + $dx];
		}
	}
	return $n;
}

function mostCommon(array $cols, callable $keep): ?int
{
	$count = [];
	foreach ($cols as $c) {
		if ($keep($c)) {
			$count[$c] = ($count[$c] ?? 0) + 1;
		}
	}
	if ($count === []) {
		return null;
	}
	arsort($count);
	return (int)array_key_first($count);
}

function tidy(array $px, Palette $pal): array
{
	// outline strays: near-black with one drawn neighbour or none
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			if (nearBlack($c) && count(neighbours8($px, $x, $y)) <= 1) {
				unset($px[$y][$x]);
			}
		}
	}
	// doubled corners: in a 2 x 2 block of near-black edge pixels, the one with the most drawn neighbours (furthest
	// inside) takes the most common colour of its neighbours that is not near-black
	$out = fn($x, $y) => has($px, $x, $y) && nearBlack($px[$y][$x]) && isEdge($px, $x, $y);
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			if (!($out($x, $y) && $out($x + 1, $y) && $out($x, $y + 1) && $out($x + 1, $y + 1))) {
				continue;
			}
			$best = null;
			$bn = -1;
			foreach ([[0, 0], [1, 0], [0, 1], [1, 1]] as [$dx, $dy]) {
				if (($k = count(neighbours8($px, $x + $dx, $y + $dy))) > $bn) {
					[$best, $bn] = [[$x + $dx, $y + $dy], $k];
				}
			}
			$fill = mostCommon(neighbours8($px, $best[0], $best[1]), fn($n) => !nearBlack($n));
			if ($fill !== null) {
				$px[$best[1]][$best[0]] = $fill;
			}
		}
	}
	// a pixel of one material alone among another (the glints of starlight and the outline stay)
	$o = $px;
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			$m = $pal->mat($c);
			if ($m === 'E' || $m === 'S' || nearBlack($c)) {
				continue;
			}
			$n = neighbours8($px, $x, $y);
			if (count($n) < 6) {
				continue;
			}
			$alone = true;
			foreach ($n as $nc) {
				if ($pal->mat($nc) === $m) {
					$alone = false;
					break;
				}
			}
			if ($alone && ($fill = mostCommon($n, fn($nc) => !nearBlack($nc))) !== null) {
				$o[$y][$x] = $fill;
			}
		}
	}
	return $o;
}

// --- 6. and 7. the emblem and the hand finishing: hand/<piece>-<draft>.txt, one operation a line ("#" starts a
// comment), on the picture as steps 1-5 left it (so their coordinates hold only while steps 1-5 stay as they are):
//   emblem <x> <y>                    the set's emblem (emblems.php: 5 x 5 in its near-black edge), its 7 x 7 box from x, y
//   px <x> <y> <cell>                 one pixel
//   rect <x0> <y0> <x1> <y1> <cell>   a filled box
//   recolor <x0> <y0> <x1> <y1> <cell> <cell>   inside the box, the first colour becomes the second
//   map <x0> <y0>                     rows of 2-character cells from x0, y0, until a line "end"
//   disc <cx> <cy> <r> <material> <lightest> <darkest> behind|over   a round disc lit from the top left like a
//                                     sphere, its steps from <lightest> to <darkest>; "behind" fills only empty pixels
//   outline                           step 4 again on the picture as it is now (a part's new edge outlined)
//   ring <cx> <cy> <r> <cell>         a 1-px ring of radius r (an emblem's or a disc's near-black edge)
//   rim <material> <lighter> <darker> the material's pixels against the outline or the air: on a part's top and left
//                                     edges lighter, on its bottom and right edges darker
//   mirror <axis2>                    the right half made the left half's mirror image, x' = axis2 - x (axis2 = twice
//                                     the middle: 31 for a piece centred between columns 15 and 16), so a front view
//                                     is symmetric; the light from the top left is then put back with shade
//   flipruns <x0> <y0> <x1> <y1>      inside the box, each row's runs of pixels (not the outline) in reverse order:
//                                     a mirrored leg lit from its own left again
//   mirrorshape <axis2>               the silhouette mirrored but each side's colours kept (a piece whose two halves
//                                     differ by design: waning's light fading east, meridian's split)
//   shade <x0> <y0> <x1> <y1> <steps> [material]   inside the box, every material pixel (not the outline; only that
//                                     material's when one is named) that many steps darker (negative: lighter)
//   swap <x0> <y0> <x1> <y1> <from> <to> <offset>   inside the box, material <from> becomes material <to>, step k
//                                     its step k + offset (a split piece: meridian's lit half from its shadow half)
// A cell: a material letter and a step, 1 = the lightest (M1 the brightest metal; SETS has each ramp), ## the outline,
// .. an empty pixel, __ the pixel kept as it is.
// 8. the seal, after the hand: step 4 once more and the outline's strays, so whatever the hand drew ends in the outline.
const SET_EMBLEM = ['zenith' => 'zenith (full moon)', 'ascendant' => 'ascendant (waxing crescent, a drawn bow)',
	'moonless' => 'moonless (new moon, starlight)', 'waning' => 'waning (waning moon, light fading east)',
	'meridian' => 'meridian (half moon, split)'];
// the materials the moonlight gleam brightens (tools/item-gleam): each set's metal or cloth, its trim and its accent
const SET_GLEAM = ['zenith' => ['M', 'G'], 'ascendant' => ['M', 'P', 'G'], 'moonless' => ['V', 'N', 'G', 'S'],
	'waning' => ['C', 'T', 'G'], 'meridian' => ['M', 'L']];

/** a cell's colour: an int, null for an empty pixel, false to keep the pixel */
function cell(string $cell, Palette $pal, string $where): int|null|false
{
	if ($cell === '##') {
		return OUTLINE;
	}
	if ($cell === '..') {
		return null;
	}
	if ($cell === '__') {
		return false;
	}
	$m = $cell[0];
	$k = (int)substr($cell, 1);
	$ramp = $pal->ramps[$m] ?? null;
	if ($ramp === null || $k < 1 || $k > count($ramp) || !ctype_digit(substr($cell, 1))) {
		throw new RuntimeException("$where: no colour '$cell' in this set");
	}
	return $ramp[count($ramp) - $k];
}

function put(array &$px, int $x, int $y, int|null|false $c): void
{
	if ($c === false || $x < 0 || $y < 0 || $x > 31 || $y > 31) {
		return;
	}
	if ($c === null) {
		unset($px[$y][$x]);
	} else {
		$px[$y][$x] = $c;
	}
}

function handFinish(array $px, string $file, Palette $pal, string $set, ?array &$emblem = null): array
{
	$lines = file($file, FILE_IGNORE_NEW_LINES);
	for ($i = 0; $i < count($lines); $i++) {
		$where = basename($file) . ':' . ($i + 1);
		$t = preg_split('/\s+/', trim(preg_replace('/(^|\s)#(\s.*)?$/', '', $lines[$i]))); // "#" then a space: a comment
		if ($t === [''] || $t === false) {
			continue;
		}
		$n = fn(int $k) => (int)($t[$k] ?? throw new RuntimeException("$where: too few values"));
		switch ($t[0]) {
			case 'emblem':
				$emblem = [$n(1), $n(2), 7, 7]; // its 7 x 7 box, for the gleam (tools/item-gleam)
				foreach (emblemPixels(SET_EMBLEM[$set]) as $ey => $row) {
					foreach ($row as $ex => $hex) {
						put($px, $n(1) + $ex, $n(2) + $ey, hexToInt($hex));
					}
				}
				break;
			case 'px':
				put($px, $n(1), $n(2), cell($t[3] ?? '', $pal, $where));
				break;
			case 'rect':
				for ($y = $n(2); $y <= $n(4); $y++) {
					for ($x = $n(1); $x <= $n(3); $x++) {
						put($px, $x, $y, cell($t[5] ?? '', $pal, $where));
					}
				}
				break;
			case 'recolor':
				$from = cell($t[5] ?? '', $pal, $where);
				$to = cell($t[6] ?? '', $pal, $where);
				for ($y = $n(2); $y <= $n(4); $y++) {
					for ($x = $n(1); $x <= $n(3); $x++) {
						if (($px[$y][$x] ?? null) === $from) {
							put($px, $x, $y, $to);
						}
					}
				}
				break;
			case 'map':
				[$x0, $y0] = [$n(1), $n(2)];
				for ($row = 0, $i++; $i < count($lines) && trim($lines[$i]) !== 'end'; $i++, $row++) {
					$s = trim($lines[$i]);
					if (strlen($s) % 2 !== 0) {
						throw new RuntimeException(basename($file) . ':' . ($i + 1) . ': a map row has whole cells');
					}
					foreach (str_split($s, 2) as $k => $c) {
						put($px, $x0 + $k, $y0 + $row, cell($c, $pal, basename($file) . ':' . ($i + 1)));
					}
				}
				if ($i >= count($lines)) {
					throw new RuntimeException("$where: a map without its end line");
				}
				break;
			case 'disc':
				[$cx, $cy, $r] = [(float)$t[1], (float)$t[2], (float)$t[3]];
				$lo = $n(5);
				$hi = $n(6);
				$behind = ($t[7] ?? '') === 'behind';
				[$lx, $ly, $lz] = [-0.55, -0.6, 0.6]; // the light: top left and a little in front (sketch.php's)
				$ll = sqrt($lx * $lx + $ly * $ly + $lz * $lz);
				for ($y = 0; $y < 32; $y++) {
					for ($x = 0; $x < 32; $x++) {
						$dx = ($x + 0.5 - $cx) / $r;
						$dy = ($y + 0.5 - $cy) / $r;
						if ($dx * $dx + $dy * $dy > 1.0 || ($behind && has($px, $x, $y))) {
							continue;
						}
						// the sphere's normal (dx, dy, nz) against the direction towards the light
						$lit = ($dx * $lx + $dy * $ly + sqrt(max(0.0, 1 - $dx * $dx - $dy * $dy)) * $lz) / $ll;
						// lit 0.75 or more: the lightest step; 0 or less: the darkest
						$k = (int)round($hi - max(0.0, min(1.0, $lit / 0.75)) * ($hi - $lo));
						put($px, $x, $y, cell($t[4] . $k, $pal, $where));
					}
				}
				break;
			case 'outline':
				$px = outlineInside($px);
				break;
			case 'ring':
				// a 1-px ring: the pixels whose centre lies between r - 1 and r from the ring's centre
				[$cx, $cy, $r] = [(float)$t[1], (float)$t[2], (float)$t[3]];
				$c = cell($t[4] ?? '', $pal, $where);
				for ($y = 0; $y < 32; $y++) {
					for ($x = 0; $x < 32; $x++) {
						$d = hypot($x + 0.5 - $cx, $y + 0.5 - $cy);
						if ($d > $r - 1 && $d <= $r) {
							put($px, $x, $y, $c);
						}
					}
				}
				break;
			case 'rim':
				// rim light (S1d's step 8 for Antirra): every pixel of the material whose neighbour above or to the left
				// is the outline or the air (the edge of its part) <lighter> steps lighter; one whose neighbour below or to
				// the right is, <darker> steps darker; a pixel on both edges stays (a 1-px line). Another material beside
				// it (a scale's highlight, a gold trim) is the same part and changes nothing.
				$m = $t[1] ?? '';
				[$up, $dn] = [$n(2), $n(3)];
				if (!isset($pal->ramps[$m])) {
					throw new RuntimeException("$where: no material '$m' in this set");
				}
				$isM = fn($x, $y) => isset($px[$y][$x]) && ($pal->of[$px[$y][$x]][0] ?? '') === $m;
				$edge = fn($x, $y) => !isset($px[$y][$x]) || nearBlack($px[$y][$x]);
				$o = $px;
				foreach ($px as $y => $row) {
					foreach ($row as $x => $c) {
						if (!$isM($x, $y) || nearBlack($c)) {
							continue;
						}
						$lit = $edge($x, $y - 1) || $edge($x - 1, $y);
						$dark = $edge($x, $y + 1) || $edge($x + 1, $y);
						if ($lit && !$dark) {
							$o[$y][$x] = $pal->tone($m, $pal->of[$c][1] + $up);
						} elseif ($dark && !$lit) {
							$o[$y][$x] = $pal->tone($m, $pal->of[$c][1] - $dn);
						}
					}
				}
				$px = $o;
				break;
			case 'mirror':
				$axis2 = $n(1);
				for ($y = 0; $y < 32; $y++) {
					for ($x = 0; $x < 32; $x++) {
						if (2 * $x > $axis2) {
							put($px, $x, $y, $px[$y][$axis2 - $x] ?? null);
						}
					}
				}
				break;
			case 'flipruns':
				// each row's runs of drawn pixels that are not the outline, inside the box, in reverse order: after a
				// mirror a pair's right leg is lit from its right; reversed, each leg is lit from its own left as
				// CipSoft's legs are (the art review, 2026-10-07: the falcon greaves' right thigh is brightest at its
				// inner left edge), while the silhouette stays the mirror's
				for ($y = $n(2); $y <= $n(4); $y++) {
					$x = $n(1);
					while ($x <= $n(3)) {
						$c = $px[$y][$x] ?? null;
						if ($c === null || nearBlack($c)) {
							$x++;
							continue;
						}
						$run = [];
						while ($x <= $n(3) && ($c = $px[$y][$x] ?? null) !== null && !nearBlack($c)) {
							$run[$x] = $c;
							$x++;
						}
						$xs = array_keys($run);
						foreach (array_reverse(array_values($run)) as $k => $cc) {
							$px[$y][$xs[$k]] = $cc;
						}
					}
				}
				break;
			case 'mirrorshape':
				// the silhouette mirrored, the colours kept: on the right half a pixel exists exactly where its mirror
				// image does, the outline where the mirror image is the outline; a new pixel takes the colour of the
				// nearest pixel of the same row on the right half that is not the outline (towards the middle first)
				$axis2 = $n(1);
				$o = $px;
				for ($y = 0; $y < 32; $y++) {
					for ($x = 0; $x < 32; $x++) {
						if (2 * $x <= $axis2) {
							continue;
						}
						$src = $px[$y][$axis2 - $x] ?? null;
						$cur = $px[$y][$x] ?? null;
						if ($src === null) {
							unset($o[$y][$x]);
						} elseif (nearBlack($src)) {
							$o[$y][$x] = $src;
						} elseif ($cur === null || nearBlack($cur)) {
							$fill = null;
							for ($k = 1; $k < 32 && $fill === null; $k++) {
								foreach ([$x - $k, $x + $k] as $xx) {
									$c = $px[$y][$xx] ?? null;
									if ($fill === null && 2 * $xx > $axis2 && $c !== null && !nearBlack($c)) {
										$fill = $c;
									}
								}
							}
							$o[$y][$x] = $fill ?? $src;
						}
					}
				}
				$px = $o;
				break;
			case 'shade':
				$d = $n(5);
				$only = $t[6] ?? null;
				for ($y = $n(2); $y <= $n(4); $y++) {
					for ($x = $n(1); $x <= $n(3); $x++) {
						$c = $px[$y][$x] ?? null;
						if ($c === null || $c === OUTLINE || !isset($pal->of[$c])) {
							continue;
						}
						[$m, $k] = $pal->of[$c];
						if ($only !== null && $m !== $only) {
							continue;
						}
						$px[$y][$x] = $pal->tone($m, $k - $d); // a ramp runs dark to light: darker = a lower index
					}
				}
				break;
			case 'swap':
				[$from, $to, $off] = [$t[5] ?? '', $t[6] ?? '', $n(7)];
				if (!isset($pal->ramps[$from], $pal->ramps[$to])) {
					throw new RuntimeException("$where: no material '$from' or '$to' in this set");
				}
				for ($y = $n(2); $y <= $n(4); $y++) {
					for ($x = $n(1); $x <= $n(3); $x++) {
						$c = $px[$y][$x] ?? null;
						if ($c === null || ($pal->of[$c][0] ?? '') !== $from) {
							continue;
						}
						// steps counted from the lightest (1), as in the cells
						$k = count($pal->ramps[$from]) - $pal->of[$c][1];
						$px[$y][$x] = cell($to . max(1, min(count($pal->ramps[$to]), $k + $off)), $pal, $where);
					}
				}
				break;
			default:
				throw new RuntimeException("$where: unknown operation '{$t[0]}'");
		}
	}
	return $px;
}

// --- the run
function refine(string $piece, string $draft, int $until, ?array &$emblem = null): array
{
	$cfg = PIECES[$piece];
	$pal = new Palette($cfg['set']);
	$px = palettize(loadPx(__DIR__ . "/armor/$piece-$draft.png"), $pal);
	if ($until >= 2) {
		$px = toSize($px, $cfg['kind']);
	}
	if ($until >= 3) {
		$px = relight($px, $pal);
	}
	if ($until >= 4) {
		$px = outlineInside($px);
	}
	if ($until >= 5) {
		$px = tidy($px, $pal);
	}
	$hand = __DIR__ . "/hand/$piece-$draft.txt";
	if ($until >= 6 && is_file($hand)) {
		$px = handFinish($px, $hand, $pal, $cfg['set'], $emblem);
	}
	if ($until >= 8) {
		$px = seal($px);
	}
	return $px;
}

// --- 8. the seal: the outline completed once more, and its strays (a near-black pixel with one drawn neighbour or
// none) removed; nothing else, so the hand's single pixels (rivets, stars, glints) stay
function seal(array $px): array
{
	$px = outlineInside($px);
	foreach ($px as $y => $row) {
		foreach ($row as $x => $c) {
			if (nearBlack($c) && count(neighbours8($px, $x, $y)) <= 1) {
				unset($px[$y][$x]);
			}
		}
	}
	return $px;
}

/** a picture in the hand maps' cells, with column numbers, for writing hand/<piece>-<draft>.txt */
function dumpCells(array $px, Palette $pal): string
{
	$s = '    ' . implode('', array_map(fn($x) => sprintf('%-2d', $x), range(0, 31))) . "\n";
	for ($y = 0; $y < 32; $y++) {
		$s .= sprintf('%2d  ', $y);
		for ($x = 0; $x < 32; $x++) {
			$c = $px[$y][$x] ?? null;
			if ($c === null) {
				$s .= '..';
			} elseif ($c === OUTLINE) {
				$s .= '##';
			} else {
				[$m, $k] = $pal->of[$c] ?? ['?', -1];
				$s .= $m === '?' ? '??' : $m . (count($pal->ramps[$m]) - $k);
			}
		}
		$s .= "\n";
	}
	return $s;
}

$args = $argv;
array_shift($args);
$out = '';
$drafts = 'picks';
$only = [];
$until = 8;
$dump = false;
while ($args) {
	$a = array_shift($args);
	match ($a) {
		'--drafts' => $drafts = (string)array_shift($args),
		'--pieces' => $only = explode(',', (string)array_shift($args)),
		'--until' => $until = (int)array_shift($args),
		'--dump' => $dump = true,
		default => $out = $a,
	};
}
if ($out === '' || !is_dir($out) || !in_array($drafts, ['picks', 'compare', 'all'], true)) {
	fwrite(STDERR, "usage: make_items.php <out folder> [--drafts picks|compare|all] [--pieces a,b] [--until 1-8]\n");
	exit(2);
}
foreach (PIECES as $piece => $cfg) {
	if ($only && !in_array($piece, $only, true)) {
		continue;
	}
	$list = match ($drafts) {
		'picks' => [$cfg['pick']],
		'compare' => array_values(array_filter([$cfg['pick'], $cfg['alt'] ?? null])),
		'all' => array_map(fn($f) => preg_replace('/^.*-(s\d{4}|words)\.png$/', '$1', $f),
			glob(__DIR__ . "/armor/$piece-*.png") ?: []),
	};
	foreach ($list as $d) {
		$emblem = null;
		$px = refine($piece, $d, $until, $emblem);
		$name = $drafts === 'picks' ? $piece : "$piece-$d";
		savePx($px, "$out/$name.png");
		// the gleam's spec beside the picture (tools/item-gleam/gleam.php <spec> <frames folder>)
		$spec = ['base' => "$name.png", 'ramps' => SETS[$cfg['set']], 'gleam' => SET_GLEAM[$cfg['set']]];
		if ($emblem !== null) {
			$spec['emblem'] = $emblem;
		}
		file_put_contents("$out/$name.json", json_encode($spec, JSON_UNESCAPED_SLASHES) . "\n");
		[$x0, $y0, $x1, $y1] = bbox($px);
		printf("%-26s %2d x %2d at %2d,%2d\n", $name, $x1 - $x0 + 1, $y1 - $y0 + 1, $x0, $y0);
		if ($dump) {
			echo dumpCells($px, new Palette($cfg['set']));
		}
	}
}
