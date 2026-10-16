<?php
// intros.php <dir>: put each part's intro in place of its INTRO_<code> line (the records housekeeping chat, 2026-10-16)
declare(strict_types=1);
$dir = $argv[1];
$cep = 'Part of [[canary-engine-pitfalls]], the index of the Canary pitfalls: split by topic on 2026-10-16 by the records housekeeping chat (owner D117). Every fact is word for word as it was in the old single file. Each bullet starts with its source, the date and the chat ("first block" = the file\'s first entries, 2026-09-28 to 09-30), so a note that names a chat ("P0-G", "engine chat M\'s part D") is found by searching for that name.';
$qbt = 'Part of [[quest-bot-testing]], the index of the quest bot testing notes: split by topic on 2026-10-16 by the records housekeeping chat (owner D117). Every fact is word for word as it was in the old single file. Each bullet starts with its source, the date and the chat, so a note that names a chat ("P0-G", "K14") is found by searching for that name.';
$intro = [
	'npc' => [$cep, 'Read with [[n3-dialogue-workflow]] (dialogue builds) and [[quest-bot-testing-npcs-and-clients]] (testing NPC talks).'],
	'items' => [$cep, 'Read with [[canary-pitfalls-kv-and-saves]] (what a save keeps) and [[canary-pitfalls-scripts-and-events]] (actions and moves).'],
	'kv' => [$cep, 'Read with [[quest-bot-testing-bot-safety]] (putting KV back) and [[outside-ai-review]] (race tests with a second connection).'],
	'scripts' => [$cep, 'Read with [[canary-pitfalls-npc-lib]] and [[canary-pitfalls-items-and-moves]].'],
	'combat' => [$cep, 'Read with [[canary-pitfalls-creatures-and-time]] and [[quest-bot-testing-fakes-and-handlers]] (fights without a fight).'],
	'creatures' => [$cep, 'Read with [[canary-pitfalls-combat-and-bosses]] and [[canary-pitfalls-map-and-houses]].'],
	'proto' => [$cep, 'Read with [[otclient-ltc]] (the Lunaris Client) and [[canary-pitfalls-creatures-and-time]].'],
	'map' => [$cep, 'Read with [[map-and-content-tooling]] and [[canary-pitfalls-scripts-and-events]] (actions on map items).'],
	'web' => [$cep, 'Read with [[website-page-design]] and [[tibiaot-project-basics]].'],
	'tools' => [$cep, 'Read with [[tibiaot-project-basics]] and [[quest-bot-testing-runners-and-servers]].'],
	'safe' => [$qbt, 'Read with [[quest-bot-testing-runners-and-servers]] and [[canary-pitfalls-kv-and-saves]] (how the KV store saves).'],
	'run' => [$qbt, 'Read with [[canary-pitfalls-build-tools-and-tests]] and [[tibiaot-project-basics]].'],
	'fake' => [$qbt, 'Read with [[canary-pitfalls-combat-and-bosses]] and [[canary-pitfalls-scripts-and-events]].'],
	'npc2' => [$qbt, 'Read with [[canary-pitfalls-npc-lib]] and [[n3-dialogue-workflow]].'],
];
function wrapP(string $t): string
{
	$out = []; $line = '';
	foreach (explode(' ', $t) as $w) {
		if ($line !== '' && mb_strlen("$line $w") > 118) { $out[] = $line; $line = $w; } else $line = $line === '' ? $w : "$line $w";
	}
	$out[] = $line;
	return implode("\n", $out);
}
foreach (glob("$dir/*.md") as $f) {
	$t = file_get_contents($f);
	if (!preg_match('/^INTRO_(\w+)$/m', $t, $m)) continue;
	$code = $m[1];
	if ($code === 'npc' && str_starts_with(basename($f), 'quest-bot-testing')) $code = 'npc2';
	if (!isset($intro[$code])) { echo "no intro for $code in " . basename($f) . "\n"; continue; }
	[$a, $b] = $intro[$code];
	$t = str_replace($m[0], wrapP($a) . "\n\n" . wrapP($b), $t);
	file_put_contents($f, $t);
	printf("%-44s %6d bytes\n", basename($f), strlen($t));
}
