<?php
// Writes the Hall of Phases' spawn file from the 60 planned squares of deploy/quests/almanac-map-notes.md section 7
// (the C2 map chat's list; w moonbound werehyaena, s moonbound shaman, k phase keeper, m moonwailer), into both copies
// of world/custom/lunaris-hall-of-phases-monster.xml. One block per square (radius 3, as OTServBR's hunting grounds);
// respawn 90-120 s (design 7.5). C3 build chat, 2026-10-05. tools\php\php.exe deploy\maps\hall-of-phases\spawns.php
$repo = dirname(__DIR__, 3);
$notes = file_get_contents("$repo/deploy/quests/almanac-map-notes.md");
$from = strpos($notes, '## 7. Planned spawn squares');
$section = substr($notes, $from);
$creatures = [
	'w' => ['Moonbound Werehyaena', 90],
	's' => ['Moonbound Shaman', 90],
	'k' => ['Phase Keeper', 120],
	'm' => ['Moonwailer', 100],
];
preg_match_all('/\b([wskm]) (33\d\d\d),(33\d\d\d)\b/', $section, $m, PREG_SET_ORDER);
if (count($m) !== 60) {
	fwrite(STDERR, "expected the notes' 60 squares, found " . count($m) . "\n");
	exit(1);
}
$count = ['w' => 0, 's' => 0, 'k' => 0, 'm' => 0];
$lines = ["<?xml version=\"1.0\"?>", "<monsters>"];
foreach ($m as $r) {
	[$name, $time] = $creatures[$r[1]];
	$count[$r[1]]++;
	$lines[] = "\t<monster centerx=\"{$r[2]}\" centery=\"{$r[3]}\" centerz=\"11\" radius=\"3\">";
	$lines[] = "\t\t<monster name=\"$name\" x=\"0\" y=\"0\" z=\"11\" spawntime=\"$time\" />";
	$lines[] = "\t</monster>";
}
$lines[] = "</monsters>";
$xml = implode("\n", $lines) . "\n";
foreach (["$repo/server", "$repo/deploy/server-overrides"] as $base) {
	file_put_contents("$base/data-otservbr-global/world/custom/lunaris-hall-of-phases-monster.xml", $xml);
}
printf("%d spawns: %d moonbound werehyaenas, %d moonbound shamans, %d phase keepers, %d moonwailers\n", count($m), $count['w'], $count['s'], $count['k'], $count['m']);
