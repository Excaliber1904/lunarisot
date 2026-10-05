<?php
// The custom-map switch-on proof (Q0 quest foundation chat, 2026-10-05; deploy/quest-chats/Q0-FOUNDATION.md step 6,
// D-QC3): writes a tiny custom map, world/custom/lunaris-test.otbm, with the four files its header names. Canary reads
// all four for every custom map (a missing one is a startup warning, and a map without a zones file would reuse the
// previous map's):
//   lunaris-test.otbm          5x5 grass (4526) at 32200-32204, 33140-33144, z7: site E7 of
//                              deploy/content-research/G-mapspace.md, empty on every floor of every map, inside the real
//                              world's coordinates (the off-map login guard in tibiaot_map_fixes.lua leaves it alone)
//   lunaris-test-monster.xml   one Rabbit
//   lunaris-test-npc.xml       one Gnome Trooper (the main map already has six, so no script relies on there being one)
//   lunaris-test-house.xml     no houses (houses don't work in custom maps)
//   lunaris-test-zones.xml     no zones
// deploy/tests/q0_custom_map.lua checks it in game (toggleMapCustom on, Canary restarted). Remove it afterwards.
//   tools\php\php.exe deploy\tests\custom-map\make-test-map.php            write the five files
//   tools\php\php.exe deploy\tests\custom-map\make-test-map.php --remove   delete them again
//   (--dir=<folder> writes or removes them elsewhere, e.g. to open the map in the editor first)
// The map's header copies the main map's (OTBM version 4, items 4.4), so the map editor opens it too.

$repo = dirname(__DIR__, 3);
$dir = $repo . '/server/data-otservbr-global/world/custom';
$remove = false;
foreach (array_slice($argv, 1) as $arg) {
	if ($arg === '--remove') {
		$remove = true;
	} elseif (str_starts_with($arg, '--dir=')) {
		$dir = substr($arg, 6);
	} else {
		fwrite(STDERR, "unknown option: $arg\n");
		exit(2);
	}
}
const NAME = 'lunaris-test';
$files = [NAME . '.otbm', NAME . '-monster.xml', NAME . '-npc.xml', NAME . '-house.xml', NAME . '-zones.xml'];

if ($remove) {
	foreach ($files as $f) {
		if (is_file("$dir/$f")) {
			unlink("$dir/$f");
			echo "removed $dir/$f\n";
		}
	}
	exit(0);
}
if (!is_dir($dir)) {
	fwrite(STDERR, "no folder $dir\n");
	exit(2);
}

const X1 = 32200, Y1 = 33140, X2 = 32204, Y2 = 33144, Z = 7, GROUND = 4526;

// OTBM: nodes are 0xFE <type> <data> <children> 0xFF; 0xFD escapes those three bytes inside node data
function esc(string $data): string {
	return preg_replace('/[\xFD\xFE\xFF]/', "\xFD\$0", $data);
}
function node(int $type, string $data, string $children = ''): string {
	return "\xFE" . chr($type) . esc($data) . $children . "\xFF";
}
function str(string $s): string {
	return pack('v', strlen($s)) . $s;
}

$tiles = '';
$baseX = X1 & ~0xFF;
$baseY = Y1 & ~0xFF;
for ($x = X1; $x <= X2; $x++) {
	for ($y = Y1; $y <= Y2; $y++) {
		$tiles .= node(5, chr($x - $baseX) . chr($y - $baseY) . chr(9) . pack('v', GROUND)); // OTBM_TILE, ATTR_ITEM (the ground)
	}
}
$mapData = chr(1) . str('LunarisOT test map (Q0): the custom-map switch-on proof')
	. chr(11) . str(NAME . '-monster.xml') . chr(13) . str(NAME . '-house.xml')
	. chr(23) . str(NAME . '-npc.xml') . chr(24) . str(NAME . '-zones.xml');
$otbm = "\0\0\0\0" . node(0, pack('VvvVV', 4, 35143, 34812, 4, 4), // root: version, width, height, items major/minor
	node(2, $mapData, // OTBM_MAP_DATA
		node(4, pack('vvC', $baseX, $baseY, Z), $tiles) // OTBM_TILE_AREA
		. node(12, '') // OTBM_TOWNS (Canary requires the node)
		. node(15, '') // OTBM_WAYPOINTS (likewise)
	));

$cx = intdiv(X1 + X2, 2);
$cy = intdiv(Y1 + Y2, 2);
$xml = [
	NAME . '-monster.xml' => "<?xml version=\"1.0\"?>\n<monsters>\n\t<monster centerx=\"" . ($cx - 1) . "\" centery=\"" . ($cy - 1) . "\" centerz=\"" . Z . "\" radius=\"1\">\n"
		. "\t\t<monster name=\"Rabbit\" x=\"0\" y=\"0\" z=\"" . Z . "\" spawntime=\"60\" />\n\t</monster>\n</monsters>\n",
	NAME . '-npc.xml' => "<?xml version=\"1.0\"?>\n<npcs>\n\t<npc centerx=\"" . ($cx + 1) . "\" centery=\"" . ($cy + 1) . "\" centerz=\"" . Z . "\" radius=\"1\">\n"
		. "\t\t<npc name=\"Gnome Trooper\" x=\"0\" y=\"0\" z=\"" . Z . "\" spawntime=\"60\" direction=\"2\" />\n\t</npc>\n</npcs>\n",
	NAME . '-house.xml' => "<?xml version=\"1.0\"?>\n<houses />\n",
	NAME . '-zones.xml' => "<?xml version=\"1.0\"?>\n<zones />\n",
];
file_put_contents("$dir/" . NAME . '.otbm', $otbm);
foreach ($xml as $f => $text) {
	file_put_contents("$dir/$f", $text);
}
foreach ($files as $f) {
	printf("wrote %s (%d bytes)\n", "$dir/$f", filesize("$dir/$f"));
}
