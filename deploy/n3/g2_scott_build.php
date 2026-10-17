<?php
// G2 (chat G, the owner's D113, 2026-10-16): Scott's rumours as CipSoft's Scott tells them, copied by script from his
// transcript (deploy/n3/src/scott/Scott.txt, s2ward's: one CipSoft message a line; SOURCES.txt there) into
// server/data-otservbr-global/npc/scott.lua and its override. CipSoft's Scott answers each "rumour" with one rumour, in
// its parts; OTServBR's one line held pieces of nine of them. Running it again rewrites the same block (the second run
// says "same").
//   tools\php\php.exe deploy\n3\g2_scott_build.php [--dry-run]
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$dry = in_array('--dry-run', $argv, true);
$lines = preg_split('/\r?\n/', (string)file_get_contents("$R/deploy/n3/src/scott/Scott.txt"));
$rumours = [];
for ($i = 0; $i < count($lines); $i++) {
	if (!preg_match('/^Player: rumou?r\s*$/', rtrim($lines[$i]))) continue;
	$parts = [];
	for ($j = $i + 1; $j < count($lines) && !str_starts_with($lines[$j], 'Player:'); $j++) {
		if (preg_match('/^Scott: (.*?)\s*$/', $lines[$j], $m)) $parts[] = $m[1];
	}
	if ($parts) $rumours[] = $parts;
}
if (count($rumours) !== 19) {
	fwrite(STDERR, 'the transcript has ' . count($rumours) . " rumours, not 19: nothing written\n");
	exit(1);
}
$q = fn(string $s): string => '"' . strtr($s, ['\\' => '\\\\', '"' => '\\"']) . '"';
$block = "-- LunarisOT (chat G, part G2; D113): Scott tells one rumour a time, in its parts, as CipSoft's Scott does (s2ward's\n"
	. "-- transcript, deploy/n3/src/scott/Scott.txt: " . count($rumours) . " rumours, one for each \"rumour\"; copied by\n"
	. "-- deploy/n3/g2_scott_build.php); OTServBR said pieces of nine of them as one line. Which one CipSoft's Scott tells next is\n"
	. "-- not recorded: one at random.\n"
	. "local RUMOURS = {\n";
foreach ($rumours as $parts) {
	$block .= "\t{ " . implode(', ', array_map($q, $parts)) . " },\n";
}
$block .= "}\n"
	. "keywordHandler:addKeyword({ \"rumour\" }, function(npc, creature)\n"
	. "\tif not npcHandler:checkInteraction(npc, creature) then\n"
	. "\t\treturn false\n"
	. "\tend\n"
	. "\tnpcHandler:say(RUMOURS[math.random(#RUMOURS)], npc, creature)\n"
	. "\treturn true\n"
	. "end)\n";
// OTServBR's keyword (the first run), or this script's block (a later run)
$patterns = [
	'/keywordHandler:addKeyword\(\{ "rumour" \}, StdModule\.say, \{\n\tnpcHandler = npcHandler,\n\ttext = "[^\n]*",\n\}\)\n/',
	'/-- LunarisOT \(chat G, part G2; D113\): Scott tells one rumour.*?\nend\)\n/s',
];
$status = 0;
foreach (['server', 'deploy/server-overrides'] as $base) {
	$file = "$R/$base/data-otservbr-global/npc/scott.lua";
	$src = (string)file_get_contents($file);
	$new = null;
	foreach ($patterns as $p) {
		if (preg_match($p, $src, $m) === 1) {
			$new = str_replace($m[0], $block, $src);
			break;
		}
	}
	if ($new === null) {
		fwrite(STDERR, "$base: Scott's rumour keyword was not found: nothing written\n");
		$status = 1;
		continue;
	}
	if ($new === $src) {
		echo "$base: same\n";
	} elseif ($dry) {
		echo "$base: would write\n";
	} else {
		file_put_contents($file, $new);
		echo "$base: written\n";
	}
}
exit($status);
