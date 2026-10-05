<?php
// Writes an empty custom map for Canary's Map Editor and Canary (C2 map chat, 2026-10-05): <name>.otbm with the four
// files its header names (<name>-monster.xml, -npc.xml, -house.xml, -zones.xml), all empty. The editor opens it and
// saves into it with File > Save (no Save As dialog), keeping the header's file names (Map > Properties shows them).
// The header copies the main map's (OTBM version 4, 35143 x 34812, items 4.4), as deploy/tests/custom-map does.
//   tools\php\php.exe tools\rme-bridge\new-map.php --dir=<folder> --name=lunaris-<area> [--desc="..."] [--force]
// Without --force it refuses to overwrite an existing map.

$dir = null;
$name = null;
$desc = '';
$force = false;
foreach (array_slice($argv, 1) as $arg) {
	if (str_starts_with($arg, '--dir=')) {
		$dir = rtrim(substr($arg, 6), '/\\');
	} elseif (str_starts_with($arg, '--name=')) {
		$name = substr($arg, 7);
	} elseif (str_starts_with($arg, '--desc=')) {
		$desc = substr($arg, 7);
	} elseif ($arg === '--force') {
		$force = true;
	} else {
		fwrite(STDERR, "unknown option: $arg\n");
		exit(2);
	}
}
if (!$dir || !$name || !preg_match('/^(lunaris|real)-[a-z0-9-]+$/', $name)) {
	fwrite(STDERR, "usage: new-map.php --dir=<folder> --name=lunaris-<area>|real-<area> [--desc=...] [--force]\n");
	exit(2);
}
if (!is_dir($dir)) {
	fwrite(STDERR, "no folder $dir\n");
	exit(2);
}
if (is_file("$dir/$name.otbm") && !$force) {
	fwrite(STDERR, "$dir/$name.otbm exists (use --force to overwrite)\n");
	exit(1);
}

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

$mapData = chr(1) . str($desc !== '' ? $desc : "LunarisOT custom map $name")
	. chr(11) . str("$name-monster.xml") . chr(13) . str("$name-house.xml")
	. chr(23) . str("$name-npc.xml") . chr(24) . str("$name-zones.xml");
$otbm = "\0\0\0\0" . node(0, pack('VvvVV', 4, 35143, 34812, 4, 4), // root: version, width, height, items major/minor
	node(2, $mapData, node(12, '') . node(15, ''))); // OTBM_MAP_DATA with empty OTBM_TOWNS and OTBM_WAYPOINTS
file_put_contents("$dir/$name.otbm", $otbm);
$xml = [
	"$name-monster.xml" => "<?xml version=\"1.0\"?>\n<monsters />\n",
	"$name-npc.xml" => "<?xml version=\"1.0\"?>\n<npcs />\n",
	"$name-house.xml" => "<?xml version=\"1.0\"?>\n<houses />\n",
	"$name-zones.xml" => "<?xml version=\"1.0\"?>\n<zones />\n",
];
foreach ($xml as $f => $text) {
	if (!is_file("$dir/$f") || $force) {
		file_put_contents("$dir/$f", $text);
	}
}
foreach (array_merge(["$name.otbm"], array_keys($xml)) as $f) {
	printf("%s (%d bytes)\n", "$dir/$f", filesize("$dir/$f"));
}
