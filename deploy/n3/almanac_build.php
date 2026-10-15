<?php
// Builds deploy/n3/almanac.json (the plain topics of Suhayla and Antaly of Drefia) from the Almanac's design, so every
// line is copied from deploy/quests/almanac-of-the-dark-orders.md (sections 4.1 and 4.2), never retyped. The words that
// depend on the quest's stage stay out (lib/quests/almanac.lua answers them: N3 keywords would answer first).
//   tools\php\php.exe deploy\n3\almanac_build.php      then   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\almanac.json
// C3 build chat, 2026-10-05.
$repo = dirname(__DIR__, 2);
$md = file_get_contents("$repo/deploy/quests/almanac-of-the-dark-orders.md");
$md = str_replace(['\\|'], ['|'], $md);

function section(string $md, string $from, string $to): string
{
	$a = strpos($md, $from);
	$b = strpos($md, $to, $a);
	if ($a === false || $b === false) {
		fwrite(STDERR, "section not found: $from\n");
		exit(1);
	}
	return substr($md, $a, $b - $a);
}

// a table row "| cells |" -> cells (the pipes inside quotes are the NPC tags, already unescaped: split on " | ")
function rows(string $text): array
{
	$out = [];
	foreach (explode("\n", $text) as $line) {
		if (!str_starts_with($line, '| ') || str_starts_with($line, '|---')) {
			continue;
		}
		$cells = array_map('trim', explode(' | ', trim($line, "| \r")));
		$out[] = $cells;
	}
	return $out;
}

// the quoted messages of an answer cell ("a ..." / "b"), without notes in brackets after them
function messages(string $cell): array
{
	preg_match_all('/"((?:[^"])*)"/', $cell, $m);
	return $m[1];
}

function words(string $cell): array
{
	return array_map('trim', explode(',', $cell));
}

$npcs = [];

// Suhayla (4.1): greeting, farewell, walk-away; the plain topics without a stage condition
$s = section($md, '### 4.1 Suhayla', '### 4.2');
$greet = section($s, '**Greeting, farewell, walk-away**', '**Plain topics');
$lines = [];
foreach (rows($greet) as $r) {
	$lines[$r[0]] = messages($r[1])[0] ?? null;
}
$plain = section($s, '**Plain topics (any stage)**', '**Quest topics by stage**');
$keywords = [];
foreach (rows($plain) as $r) {
	if ($r[0] === 'Keyword(s)' || str_contains($r[0], '(')) {
		continue; // the header, and the stage-dependent rows (almanac, domizian, antirra, antaly, howls)
	}
	$keywords[] = ['words' => words($r[0]), 'text' => implode("\n", messages($r[1]))];
}
$npcs[] = [
	'name' => 'Suhayla',
	'source' => 'ours (deploy/quests/almanac-of-the-dark-orders.md 4.1, D-AL20: the voice approved by the owner); her quest words by stage: Almanac.onSuhayla',
	'greet' => $lines['Greeting'],
	'farewell' => $lines['Farewell'],
	'walkaway' => $lines['Walk-away'],
	'keywords' => $keywords,
];

// Antaly of Drefia (4.2): the first table (greeting...), the second (topics) without "gate" (by Seal) and "antirra"
// (by stage); "grayhound" and "lich" keep the plain answer
$a = section($md, '### 4.2 The shade of Antaly', '### 4.3');
$tables = preg_split('/\n\n/', $a);
$lines = [];
$keywords = [];
foreach (rows($a) as $r) {
	if (in_array($r[0], ['Greeting', 'Farewell', 'Walk-away'], true)) {
		$lines[$r[0]] = messages($r[1])[0];
		continue;
	}
	if (in_array($r[0], ['When', 'Keyword(s)', 'Stage / condition'], true) || preg_match('/^\d|^\d+\+/', $r[0]) || count($r) > 2) {
		continue; // headers and the stage table
	}
	$w = words($r[0]);
	if ($w === ['gate']) {
		continue;
	}
	$w = array_values(array_filter($w, fn($x) => $x !== 'antirra'));
	$keywords[] = ['words' => $w, 'text' => implode("\n", messages($r[1]))];
}
$npcs[] = [
	'name' => 'Antaly of Drefia',
	'file' => 'antaly_of_drefia.lua',
	'source' => 'ours (deploy/quests/almanac-of-the-dark-orders.md 4.2, D-AL20: the voice approved by the owner); "mission", "antirra" and "gate": Almanac.onAntaly',
	'greet' => $lines['Greeting'],
	'farewell' => $lines['Farewell'],
	'walkaway' => $lines['Walk-away'],
	'keywords' => $keywords,
];

$spec = [
	'city' => 'Almanac',
	'note' => 'The Almanac of the Dark Orders (deploy/quests/almanac-of-the-dark-orders.md), 2026-10-05: the plain topics of its two new NPCs, built by deploy/n3/almanac_build.php from the design (every line ours, D-AL20). Their words that depend on the quest (mission, page, almanac, key, chart, slip, pieces, the lost things; Suhayla\'s domizian, antirra, antaly, howls; Antaly\'s antirra and gate) live in lib/quests/almanac.lua.',
	'npcs' => $npcs,
];
// the keyword highlights (owner D108; playtest chat A, part A2): the design's own braces kept and listed as ours, the
// NPC's other words marked by the same rule as every N3 spec (tools/npc-audit/n3-marks-lib.php); n3-apply refuses a
// spec without them
require_once "$repo/tools/npc-audit/n3-marks-lib.php";
[$spec, $markProblems] = n3m_mark_spec($spec, $repo);
foreach ($markProblems as $mp) {
	fwrite(STDERR, "highlights: $mp\n");
}
file_put_contents("$repo/deploy/n3/almanac.json", json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n");
foreach ($npcs as $n) {
	printf("%s: %d topics (%s)\n", $n['name'], count($n['keywords']), implode(', ', array_map(fn($k) => $k['words'][0], $n['keywords'])));
}
