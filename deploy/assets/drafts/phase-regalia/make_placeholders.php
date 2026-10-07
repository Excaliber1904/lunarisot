<?php
// LunarisOT (S2, 2026-10-07): the Phase Regalia's 26 PLACEHOLDER objects (deploy/quest-chats/S2-PHASE-REGALIA-ART.md
// step 1), so C4 can build and test the real items before the art exists. Each placeholder is its 15.11 reference item
// (the same list as deploy/content-research/phase-regalia/regalia-items.php) recoloured into its set's colours, with a
// "?" tag in the top-left corner so nobody takes it for the finished picture. Temporary: step 5 replaces every frame
// under the same id; never shown in marketing.
//
// Writes deploy/assets/lunaris/regalia-<name>/object.json and frames/0.png for the boss-sprites pipeline
// (deploy/BOSS-SPRITES.md section 4). The reference pictures come from the 15.11 client's own sheets: pass the folder
// holding <reference id>-0.png (S2's scratch extractor wrote them to deploy\out\s2\ref). Run with tools\php\php.exe:
//   make_placeholders.php <reference picture folder> [<sources root, default deploy/assets/lunaris>]
declare(strict_types=1);

$root = dirname(__DIR__, 4);
$refDir = $argv[1] ?? '';
$outRoot = $argv[2] ?? "$root/deploy/assets/lunaris";
if ($refDir === '' || !is_dir($refDir)) {
	fwrite(STDERR, "usage: make_placeholders.php <reference picture folder> [<sources root>]\n");
	exit(2);
}

// the set: client vocation (appearances PLAYER_PROFESSION), light colour (PhaseRegalia.SETS, 216-colour index) and the
// placeholder's ramp: night-blue metal into the set's accent (the plan, section 5)
const SETS = [
	'zenith' => ['vocation' => 1, 'light' => 213, 'accent' => [250, 236, 170]], // full white-gold disc
	'ascendant' => ['vocation' => 2, 'light' => 137, 'accent' => [170, 210, 255]], // pale blue rising crescent
	'moonless' => ['vocation' => 3, 'light' => 125, 'accent' => [168, 128, 240]], // deep violet-black, starlight
	'waning' => ['vocation' => 4, 'light' => 64, 'accent' => [96, 214, 204]], // sea-teal fading to one side
	'meridian' => ['vocation' => 5, 'light' => 179, 'accent' => [232, 236, 246]], // one half lit, one half shadow
];

// the plan's order: the armor by vocation (helmet, armor, legs), then the weapons. [id, name, reference id, reference
// name, Market category, imbuement slots (0 = none, as the reference legs), body armor (light 2)]
const PIECES = [
	[64000, 'zenith helm', 49531, 'maliceforged helmet', 7, 2, false],
	[64001, 'zenith plate', 28719, 'falcon plate', 1, 2, true],
	[64002, 'zenith greaves', 28720, 'falcon greaves', 8, 0, false],
	[64003, 'ascendant coif', 49532, 'hellstalker visor', 7, 2, false],
	[64004, 'ascendant mail', 44622, 'unerring dragon scale armor', 1, 2, true],
	[64005, 'ascendant leggings', 28720, 'falcon greaves', 8, 0, false],
	[64006, 'moonless cowl', 49533, 'dreadfire headpiece', 7, 2, false],
	[64007, 'moonless robe', 44623, 'arcane dragon robe', 1, 2, true],
	[64008, 'moonless leggings', 39166, 'dawnfire pantaloons', 8, 0, false],
	[64009, 'waning circlet', 49534, 'demonfang mask', 7, 2, false],
	[64010, 'waning mantle', 44624, 'mystical dragon robe', 1, 2, true],
	[64011, 'waning sarong', 40595, 'mutant bone kilt', 8, 0, false],
	[64012, 'meridian mengu', 50189, 'demon mengu', 7, 2, false],
	[64013, 'meridian tanko', 50264, 'merudri battle mail', 1, 2, true],
	[64014, 'meridian hakama', 50184, 'mutant hide trousers', 8, 0, false],
	[64015, 'zenith blade', 49527, 'inferniarch blade', 20, 2, false],
	[64016, 'zenith longsword', 49530, 'inferniarch slayer', 20, 2, false],
	[64017, 'zenith hatchet', 49523, 'inferniarch battleaxe', 17, 2, false],
	[64018, 'zenith greataxe', 49524, 'inferniarch greataxe', 17, 2, false],
	[64019, 'zenith mace', 49525, 'inferniarch flail', 18, 2, false],
	[64020, 'zenith warhammer', 49526, 'inferniarch warhammer', 18, 2, false],
	[64021, 'ascendant bow', 49520, 'inferniarch bow', 19, 3, false],
	[64022, 'ascendant crossbow', 39159, 'naga crossbow', 19, 3, false],
	[64023, 'moonless wand', 49528, 'inferniarch wand', 21, 2, false],
	[64024, 'waning rod', 49529, 'inferniarch rod', 21, 2, false],
	[64025, 'meridian claws', 50250, 'inferniarch claws', 27, 2, false],
];

const DARK = [18, 22, 48];
const MID = [52, 66, 128];
const TAG = [250, 244, 214];
const TAG_EDGE = [8, 8, 12];

function mix(array $a, array $b, float $t): array
{
	return [(int)round($a[0] + ($b[0] - $a[0]) * $t), (int)round($a[1] + ($b[1] - $a[1]) * $t), (int)round($a[2] + ($b[2] - $a[2]) * $t)];
}

/** One picture: the reference's shading kept as lightness, the colours the set's; CipSoft's near-black outline kept. */
function recolour(GdImage $src, string $set): array
{
	$accent = SETS[$set]['accent'];
	$px = [];
	for ($y = 0; $y < 32; $y++) {
		for ($x = 0; $x < 32; $x++) {
			$c = imagecolorat($src, $x, $y);
			$a = ($c >> 24) & 0x7f;
			if ($a === 127) {
				continue;
			}
			if ($a !== 0) {
				throw new RuntimeException("reference pixel $x,$y is half transparent");
			}
			$r = ($c >> 16) & 0xff;
			$g = ($c >> 8) & 0xff;
			$b = $c & 0xff;
			if (max($r, $g, $b) <= 40) {
				$px[$y][$x] = [$r, $g, $b]; // the outline stays as CipSoft drew it
				continue;
			}
			$t = (0.299 * $r + 0.587 * $g + 0.114 * $b) / 255;
			$t = min(1.0, max(0.0, ($t - 0.12) / 0.8));
			$col = $t < 0.5 ? mix(DARK, MID, $t * 2) : mix(MID, $accent, ($t - 0.5) * 2);
			if ($set === 'meridian' && $x >= 16) {
				$col = mix($col, DARK, 0.45); // the half moon: one half in shadow
			}
			$px[$y][$x] = $col;
		}
	}
	// the tag: a "?" in the top-left corner (3 x 6 pixels with a near-black edge), the same on all 26
	$q = ['.X.', 'X.X', '..X', '.X.', '...', '.X.'];
	$tag = [];
	foreach ($q as $ty => $row) {
		foreach (str_split($row) as $tx => $ch) {
			if ($ch === 'X') {
				$tag[$ty + 1][$tx + 1] = true;
			}
		}
	}
	for ($y = 0; $y <= 7; $y++) {
		for ($x = 0; $x <= 4; $x++) {
			if (isset($tag[$y][$x])) {
				$px[$y][$x] = TAG;
				continue;
			}
			foreach ([[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]] as [$dx, $dy]) {
				if (isset($tag[$y + $dy][$x + $dx])) {
					$px[$y][$x] = TAG_EDGE;
					break;
				}
			}
		}
	}
	return $px;
}

function savePicture(array $px, string $path): void
{
	$img = imagecreatetruecolor(32, 32);
	imagealphablending($img, false);
	imagesavealpha($img, true);
	imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
	foreach ($px as $y => $row) {
		foreach ($row as $x => [$r, $g, $b]) {
			if ($r === 255 && $g === 0 && $b === 255) {
				throw new RuntimeException('pure magenta is the clients\' transparent colour');
			}
			imagesetpixel($img, $x, $y, imagecolorallocatealpha($img, $r, $g, $b, 0));
		}
	}
	if (!imagepng($img, $path)) {
		throw new RuntimeException("cannot write $path");
	}
}

$written = 0;
foreach (PIECES as [$id, $name, $refId, $refName, $category, $slots, $body]) {
	$set = strtok($name, ' ');
	$ref = "$refDir/$refId-0.png";
	$src = @imagecreatefrompng($ref);
	if (!$src || imagesx($src) !== 32 || imagesy($src) !== 32) {
		throw new RuntimeException("$name: the reference picture $ref is missing or not 32 x 32");
	}
	$dir = "$outRoot/regalia-" . str_replace(' ', '-', $name);
	if (!is_dir("$dir/frames") && !mkdir("$dir/frames", 0777, true)) {
		throw new RuntimeException("cannot make $dir/frames");
	}
	savePicture(recolour($src, $set), "$dir/frames/0.png");
	$flags = ['market' => ['category' => $category], 'classification' => 4, 'vocations' => [SETS[$set]['vocation']], 'minLevel' => 300];
	if ($slots > 0) {
		$flags['imbuementSlots'] = $slots;
	}
	if ($body) {
		$flags['light'] = ['level' => 2, 'color' => SETS[$set]['light']];
	}
	$spec = [
		'kind' => 'object',
		'id' => $id,
		'name' => $name,
		'size' => 32,
		'copyFlagsFrom' => $refId,
		'flags' => $flags,
		// the owner's R12 (2026-10-07): no Market trade id on the server until the outdated-client check (D-S1.3) is
		// live; tools/boss-sprites refuses to turn it back on unless -allow-server-market names it
		'serverMarket' => false,
		'note' => "Phase Regalia PLACEHOLDER (S2 step 1, 2026-10-07): the $refName ($refId) recoloured, with a ? tag; flags copied from it. Step 5 replaces the picture under this id",
	];
	$json = json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR) . "\n";
	if (file_put_contents("$dir/object.json", $json) === false) {
		throw new RuntimeException("cannot write $dir/object.json");
	}
	$written++;
}
echo "$written placeholders written to $outRoot\n";
