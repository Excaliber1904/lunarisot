<?php
// LunarisOT (P0-G2, quest lane 1, 2026-10-08): writes world/custom/real-roshamuul.otbm and the four files its header
// names, in both datapack copies: the Roshamuul places real Tibia has and our map lacks (D-QC3: the main map is never
// edited; custom maps load with toggleMapCustom).
//   Morax's dream (owner D-RS3): the dreaming Morax's place in CipSoft's client data, 33670,32217,15. Nothing is there on
//   our map (nor on Crystal Server's), so the place is built from TibiaWiki BR's screenshot "Sonhomorax.png" (A Cup of
//   Tea): a floating island of Roshamuul's brown earth and pebbles in the dark, thorny poison spines, gaunt briars and
//   cypresses floating around it, a ruined wall at the pebbles' east edge, Morax on the pebbles' north lobe. The view's
//   15x11 squares are copied square by square (the player's square 33666,32218); beyond them the island is ours (closed
//   off), and so are the way in (the bed sends the player to 33662,32222) and the way out (a strange vortex at
//   33663,32224, action id 41211: back to the bed). Every walkable square is a protection zone.
//   The first mate's cave (owner D-RS4): under The First Mate's dig spot, 33677,32511,8 (see $cave below).
// Edges: Roshamuul's earth (19271-19278) and pebbles (19825-19832) take their edge pieces on the squares next to them
// (19279-19290 and 19849-19860: north, south, west, east, the small corners SE, SW, NW, NE, the big corners N+E, N+W,
// E+S, S+W), as CipSoft's map has them (counted on our map's Roshamuul, floors 5-7, 2026-10-08). Pebbles border onto
// earth and onto the dark; earth only onto the dark.
// Usage:
//   tools\php\php.exe deploy\maps\roshamuul\rs_maps.php           write the five files into both datapack copies
//   tools\php\php.exe deploy\maps\roshamuul\rs_maps.php --check   write nothing; fail when a written file is not current
//   (--dump=<file>: also write the squares as mapaudit's DUMPBOX lines, to draw them)
declare(strict_types=1);

$repo = dirname(__DIR__, 3);
$dirs = [
	"$repo/server/data-otservbr-global/world/custom",
	"$repo/deploy/server-overrides/data-otservbr-global/world/custom",
];
$check = false;
$dumpFile = null;
foreach (array_slice($argv, 1) as $arg) {
	if ($arg === '--check') {
		$check = true;
	} elseif (str_starts_with($arg, '--dump=')) {
		$dumpFile = substr($arg, 7);
	} else {
		fwrite(STDERR, "unknown option: $arg\n");
		exit(2);
	}
}
const NAME = 'real-roshamuul';

const EARTH = [19271, 19278];
const PEBBLES = [19825, 19832];
// edge pieces in the order N, S, W, E, small SE, SW, NW, NE, big N+E, N+W, E+S, S+W (the side the area lies on)
const EARTH_EDGES = [19279, 19280, 19281, 19282, 19283, 19284, 19285, 19286, 19287, 19288, 19289, 19290];
const PEBBLE_EDGES = [19849, 19850, 19851, 19852, 19853, 19854, 19855, 19856, 19857, 19858, 19859, 19860];

const TILE_PZ = 1; // OTBM tile flag: protection zone

// ---------------------------------------------------------------- the places

// Morax's dream: rows north to south from y = 32211, columns west to east from x = 33659.
// e = earth, c = pebbles, . = the dark (no square). Rows 2-12 and columns 0-14 are the screenshot's view.
$dream = [
	'x' => 33659, 'y' => 32211, 'z' => 15,
	'rows' => [
		'.................', // 32211
		'.................', // 32212
		'.................', // 32213  view row 0
		'.................', // 32214
		'.................', // 32215
		'.................', // 32216
		'........cccc.....', // 32217  Morax at 33670 (view 11,4)
		'....eeeecccc.....', // 32218  the player's square 33666 (view 7,5)
		'e...eeecccc......', // 32219
		'e.eeeeeccc.......', // 32220
		'e.eee..ccc.......', // 32221
		'.eeee...cc.......', // 32222  the way in: 33662 (view 3,9)
		'.eeeeeeecc.......', // 32223  view row 10
		'..eeeeeccc.......', // 32224  ours from here: the island closed off; the way out at 33663
		'...eeeecc........', // 32225
		'.................', // 32226
		'.................', // 32227
	],
	// [x, y, item id(s)]: things on squares (a square of the dark keeps only these)
	'things' => [
		// the dark's floating plants as in the view (light: the spines 2-3, the briars 5), and splinters of wood
		[33665, 32214, 19759], [33666, 32213, 19760], [33659, 32214, 19761], [33672, 32215, 19761],
		[33672, 32218, 19759], [33673, 32218, 19760], [33672, 32219, 19761], [33673, 32222, 19759],
		[33672, 32223, 19760], [33670, 32223, 19761], [33662, 32214, 19675], [33670, 32214, 19737],
		[33671, 32223, 19741], [33673, 32217, 19671], [33668, 32214, 19757], [33673, 32213, 19758],
		[33660, 32213, 19519], [33661, 32214, 19520], [33663, 32214, 19519], [33663, 32215, 19520],
		[33659, 32218, 9823], [33660, 32219, 9823],
		// ours, beyond the view: more of them around the island's west and south, for light
		[33658, 32216, 19757], [33658, 32222, 19759], [33660, 32226, 19758], [33664, 32227, 19760],
		[33668, 32226, 19761],
		// on the island: grass and orange plants, the ruined wall at the pebbles' east edge (view column 9)
		[33659, 32220, 9822], [33665, 32220, 9823], [33665, 32223, 9822], [33666, 32222, 9821], [33668, 32222, 9821],
		[33668, 32220, 19546], [33668, 32221, 19547], [33668, 32222, 19547], [33668, 32223, 19547],
		// the way out (ours)
		[33663, 32224, [20121, 'aid' => 41211]],
	],
	'npcs' => [['Morax (Dream)', 33670, 32217, 2]], // name, x, y, direction (2 = south)
];

$places = [$dream];

// The first mate's cave (owner D-RS4; The First Mate, lib/quests/roshamuul_firstmate.lua): under the dig spot
// 33677,32511,7, where our map has only the grey rock fill (1128). After TibiaWiki BR's screenshot "Cavernarosha.jpg": a
// cave of Roshamuul's earth walled by its brown mountain, Han's chained skeleton at the east wall with his parchments, a
// quill in its ink beside them, a pile of bones, cobwebs in the corners. The cave's shape is ours (the screenshot shows
// part of it), so are the ladder up under the dig spot (the way out) and the brown fill over the whole view.
// f = floor; any other square next to a floor square (8 directions) is a wall: earth with the mountain's wall piece for
// the side the floor lies on (CipSoft's map: 16806 floor east, 16808 floor west, 16811 floor south, 16818 floor north,
// 16805 elsewhere; counted next to the brown fill 16866 on Roshamuul's surface, 2026-10-14); the rest of the view is
// the brown fill.
const BROWN_FILL = 16866;
$cave = [
	'x' => 33673, 'y' => 32506, 'z' => 8,
	'view' => [33664, 32499, 33695, 32521], // the fill's box (a player's view from every cave square)
	'rows' => [
		'..............', // 32506
		'....fffff.....', // 32507
		'...ffffffff...', // 32508
		'..ffffffffff..', // 32509
		'..ffffffffff..', // 32510  Han at 33684
		'..ffffffffff..', // 32511  the ladder at 33677 (under the dig spot)
		'...fffffffff..', // 32512
		'....ffffff....', // 32513
		'..............', // 32514
	],
	'things' => [
		[33677, 32511, 1948], // the ladder up (ours)
		[33683, 32509, [28517, 'uid' => 41220]], // Han's skeleton, chained at the east rock (the last square the rock does not cover)
		[33682, 32511, 21425], [33683, 32511, 21425], // his parchments (scenery: they cannot be taken)
		[33682, 32510, [3509, 'uid' => 41223]], // the quill in its ink (a unique id keeps it in place)
		[33676, 32512, 4285], // a pile of bones (cannot be moved)
		[33677, 32507, 185], [33676, 32508, 184], [33677, 32513, 184], // cobwebs in the corners
	],
];

// ---------------------------------------------------------------- building the squares

// a fixed pick among a ground's variants (the same map every run)
function variant(array $range, int $x, int $y): int
{
	$h = crc32("$x,$y");
	return $range[0] + $h % ($range[1] - $range[0] + 1);
}

// the edge pieces for one square: $has(dx, dy) says whether the area lies on that neighbour
function edges(callable $has, array $set): array
{
	$n = $has(0, -1);
	$s = $has(0, 1);
	$w = $has(-1, 0);
	$e = $has(1, 0);
	$out = [];
	$used = ['n' => false, 's' => false, 'w' => false, 'e' => false];
	foreach ([['n', 'e', 8], ['n', 'w', 9], ['e', 's', 10], ['s', 'w', 11]] as [$a, $b, $k]) {
		if (${$a} && ${$b} && !$used[$a] && !$used[$b]) {
			$out[] = $set[$k];
			$used[$a] = $used[$b] = true;
		}
	}
	foreach ([['n', 0], ['s', 1], ['w', 2], ['e', 3]] as [$a, $k]) {
		if (${$a} && !$used[$a]) {
			$out[] = $set[$k];
			$used[$a] = true;
		}
	}
	// a small corner only where neither side next to it has the area
	foreach ([[1, 1, 's', 'e', 4], [-1, 1, 's', 'w', 5], [-1, -1, 'n', 'w', 6], [1, -1, 'n', 'e', 7]] as [$dx, $dy, $a, $b, $k]) {
		if ($has($dx, $dy) && !${$a} && !${$b}) {
			$out[] = $set[$k];
		}
	}
	return $out;
}

// [z => ["x,y" => ['ground' => id|null, 'items' => [[id, aid, uid], ...], 'pz' => bool]]]
$squares = [];
$npcs = [];
foreach ($places as $p) {
	$kind = [];
	foreach ($p['rows'] as $r => $row) {
		foreach (str_split($row) as $c => $ch) {
			if ($ch !== '.') {
				$kind[($p['x'] + $c) . ',' . ($p['y'] + $r)] = $ch;
			}
		}
	}
	$z = $p['z'];
	$h = count($p['rows']);
	$w = strlen($p['rows'][0]);
	for ($y = $p['y'] - 1; $y <= $p['y'] + $h; $y++) {
		for ($x = $p['x'] - 1; $x <= $p['x'] + $w; $x++) {
			$k = $kind["$x,$y"] ?? '.';
			$items = [];
			if ($k !== 'c') {
				$items = array_merge($items, edges(fn($dx, $dy) => ($kind[($x + $dx) . ',' . ($y + $dy)] ?? '.') === 'c', PEBBLE_EDGES));
			}
			if ($k === '.') {
				$items = array_merge(edges(fn($dx, $dy) => ($kind[($x + $dx) . ',' . ($y + $dy)] ?? '.') === 'e', EARTH_EDGES), $items);
			}
			$ground = match ($k) { 'e' => variant(EARTH, $x, $y), 'c' => variant(PEBBLES, $x, $y), default => null };
			if ($ground === null && !$items) {
				continue;
			}
			$squares[$z]["$x,$y"] = ['ground' => $ground, 'items' => array_map(fn($id) => [$id, 0, 0], $items), 'pz' => $ground !== null];
		}
	}
	foreach ($p['things'] as [$x, $y, $what]) {
		$list = is_array($what) ? $what : [$what];
		$id = $list[0];
		if (!isset($squares[$z]["$x,$y"])) {
			$squares[$z]["$x,$y"] = ['ground' => null, 'items' => [], 'pz' => false];
		}
		$squares[$z]["$x,$y"]['items'][] = [$id, $list['aid'] ?? 0, $list['uid'] ?? 0];
	}
	foreach ($p['npcs'] as [$name, $x, $y, $dir]) {
		if (($squares[$z]["$x,$y"]['ground'] ?? null) === null) {
			fwrite(STDERR, "$name stands in the dark at $x,$y,$z\n");
			exit(1);
		}
		$npcs[] = [$name, $x, $y, $z, $dir];
	}
}

// the cave: floor, walls by the floor's side, the brown fill over the view, then its things
$floor = [];
foreach ($cave['rows'] as $r => $row) {
	foreach (str_split($row) as $c => $ch) {
		if ($ch === 'f') {
			$floor[($cave['x'] + $c) . ',' . ($cave['y'] + $r)] = true;
		}
	}
}
$z = $cave['z'];
[$vx1, $vy1, $vx2, $vy2] = $cave['view'];
for ($y = $vy1; $y <= $vy2; $y++) {
	for ($x = $vx1; $x <= $vx2; $x++) {
		$isFloor = fn($dx, $dy) => isset($floor[($x + $dx) . ',' . ($y + $dy)]);
		if ($isFloor(0, 0)) {
			$squares[$z]["$x,$y"] = ['ground' => variant(EARTH, $x, $y), 'items' => [], 'pz' => false];
			continue;
		}
		$near = false;
		foreach ([[0, -1], [0, 1], [-1, 0], [1, 0], [-1, -1], [1, -1], [-1, 1], [1, 1]] as [$dx, $dy]) {
			$near = $near || $isFloor($dx, $dy);
		}
		if (!$near) {
			$squares[$z]["$x,$y"] = ['ground' => BROWN_FILL, 'items' => [], 'pz' => false];
			continue;
		}
		$sides = ($isFloor(1, 0) ? 'E' : '') . ($isFloor(-1, 0) ? 'W' : '') . ($isFloor(0, 1) ? 'S' : '') . ($isFloor(0, -1) ? 'N' : '');
		$piece = match ($sides) { 'E' => 16806, 'W' => 16808, 'S' => 16811, 'N' => 16818, default => 16805 };
		$squares[$z]["$x,$y"] = ['ground' => variant(EARTH, $x, $y), 'items' => [[$piece, 0, 0]], 'pz' => false];
	}
}
foreach ($cave['things'] as [$x, $y, $what]) {
	$list = is_array($what) ? $what : [$what];
	if (!isset($squares[$z]["$x,$y"]) || $squares[$z]["$x,$y"]['ground'] === BROWN_FILL) {
		fwrite(STDERR, "the cave's item {$list[0]} stands in the rock at $x,$y,$z\n");
		exit(1);
	}
	$squares[$z]["$x,$y"]['items'][] = [$list[0], $list['aid'] ?? 0, $list['uid'] ?? 0];
}

// ---------------------------------------------------------------- the files

// OTBM: nodes are 0xFE <type> <data> <children> 0xFF; 0xFD escapes those three bytes inside node data
function esc(string $data): string
{
	return preg_replace('/[\xFD\xFE\xFF]/', "\xFD\$0", $data);
}
function node(int $type, string $data, string $children = ''): string
{
	return "\xFE" . chr($type) . esc($data) . $children . "\xFF";
}
function str(string $s): string
{
	return pack('v', strlen($s)) . $s;
}

$areas = '';
$dump = '';
foreach ($squares as $z => $list) {
	// one tile area per 256x256 block
	$blocks = [];
	foreach ($list as $key => $sq) {
		[$x, $y] = array_map('intval', explode(',', $key));
		$blocks[($x & ~0xFF) . ',' . ($y & ~0xFF)][$key] = $sq;
	}
	ksort($blocks);
	foreach ($blocks as $bk => $tiles) {
		[$bx, $by] = array_map('intval', explode(',', $bk));
		uksort($tiles, function ($a, $b) {
			[$ax, $ay] = array_map('intval', explode(',', $a));
			[$cx, $cy] = array_map('intval', explode(',', $b));
			return [$ay, $ax] <=> [$cy, $cx];
		});
		$nodes = '';
		foreach ($tiles as $key => $sq) {
			[$x, $y] = array_map('intval', explode(',', $key));
			$data = chr($x - $bx) . chr($y - $by);
			if ($sq['pz']) {
				$data .= chr(3) . pack('V', TILE_PZ); // OTBM_ATTR_TILE_FLAGS
			}
			if ($sq['ground'] !== null) {
				$data .= chr(9) . pack('v', $sq['ground']); // OTBM_ATTR_ITEM: the ground
				$dump .= "TILE $x,$y,$z item {$sq['ground']} unpass=false\n";
			}
			$children = '';
			foreach ($sq['items'] as [$id, $aid, $uid]) {
				$attr = pack('v', $id);
				if ($aid) {
					$attr .= chr(4) . pack('v', $aid); // OTBM_ATTR_ACTION_ID
				}
				if ($uid) {
					$attr .= chr(5) . pack('v', $uid); // OTBM_ATTR_UNIQUE_ID
				}
				$children .= node(6, $attr); // OTBM_ITEM
				$dump .= "TILE $x,$y,$z item $id unpass=false\n";
			}
			$nodes .= node(5, $data, $children); // OTBM_TILE
		}
		$areas .= node(4, pack('vvC', $bx, $by, $z), $nodes); // OTBM_TILE_AREA
	}
}
$mapData = chr(1) . str('LunarisOT: real Roshamuul places our map lacks (P0-G2, deploy/maps/roshamuul/rs_maps.php)')
	. chr(11) . str(NAME . '-monster.xml') . chr(13) . str(NAME . '-house.xml')
	. chr(23) . str(NAME . '-npc.xml') . chr(24) . str(NAME . '-zones.xml');
$files = [];
$files[NAME . '.otbm'] = "\0\0\0\0" . node(0, pack('VvvVV', 4, 35143, 34812, 4, 4), // root: version, width, height, items major/minor (the main map's)
	node(2, $mapData, $areas . node(12, '') . node(15, ''))); // OTBM_MAP_DATA; OTBM_TOWNS and OTBM_WAYPOINTS (Canary requires both)
$npcXml = "<?xml version=\"1.0\"?>\n<npcs>\n";
foreach ($npcs as [$name, $x, $y, $z, $dir]) {
	$npcXml .= "\t<npc centerx=\"$x\" centery=\"$y\" centerz=\"$z\" radius=\"1\">\n"
		. "\t\t<npc name=\"" . htmlspecialchars($name, ENT_XML1) . "\" x=\"0\" y=\"0\" z=\"$z\" spawntime=\"60\" direction=\"$dir\" />\n\t</npc>\n";
}
$files[NAME . '-npc.xml'] = $npcXml . "</npcs>\n";
$files[NAME . '-monster.xml'] = "<?xml version=\"1.0\"?>\n<monsters />\n";
$files[NAME . '-house.xml'] = "<?xml version=\"1.0\"?>\n<houses />\n";
$files[NAME . '-zones.xml'] = "<?xml version=\"1.0\"?>\n<zones />\n";

if ($dumpFile !== null) {
	file_put_contents($dumpFile, $dump);
}
$stale = 0;
foreach ($dirs as $dir) {
	if (!is_dir($dir)) {
		fwrite(STDERR, "no folder $dir\n");
		exit(2);
	}
	foreach ($files as $f => $bytes) {
		$path = "$dir/$f";
		$same = is_file($path) && file_get_contents($path) === $bytes;
		if ($check) {
			if (!$same) {
				echo "NOT CURRENT: $path\n";
				$stale++;
			}
			continue;
		}
		if (!$same) {
			file_put_contents($path, $bytes);
		}
		printf("%s %s (%d bytes)\n", $same ? 'same' : 'wrote', $path, strlen($bytes));
	}
}
$count = 0;
foreach ($squares as $list) {
	$count += count($list);
}
echo "$count squares, " . count($npcs) . " NPC(s)\n";
exit($stale ? 1 : 0);
