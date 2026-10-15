<?php
// Builds batch P0-G2's NPC lines (Upper Roshamuul; quest lane 1, 2026-10-08) from the sources in deploy/n3/src/roshamuul/
// (their hashes: SOURCES.txt there), so no line is retyped:
//   tools\php\php.exe deploy\n3\p0g2_build.php           writes data-otservbr-global/lib/quests/roshamuul_lines.lua (both
//                                                         copies), deploy/n3/roshamuul_upper.json (the plain topics) and
//                                                         deploy/tests/rs9_dream_topics.lua (the dreaming Morax's, for
//                                                         rs9_dream.lua: the N3 test cannot reach him)
//   tools\php\php.exe deploy\n3\p0g2_build.php --check   writes nothing; fails when a written file is not current
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\roshamuul_upper.json
// Sources: CipSoft's transcripts (s2ward: Morax.txt, Morax_Dream.txt, Dream_Butterfly.txt), TibiaWiki's spoiler
// (Roshamuul_Quest_Spoiler_EN.wiki, rev 1104388: its "Transcripts" section) and TibiaWiki BR's quest page
// (Roshamuul_Quest_BR.wiki, rev 428136: its "transcrições" blocks). A line keeps its source's text; BR's keyword marks
// ('''word''' in an NPC's line) become CipSoft's {word}, its "Jogador" is "Player", wiki markup goes.
// The quest lines (each task's steps) go to RoshamuulLines; the plain topics (no quest meaning) go to the N3 spec. A word
// the NPC file answers in its own code is left out of the spec (listed when the script runs).
declare(strict_types=1);

$src = __DIR__ . '/src/roshamuul';
$repo = dirname(__DIR__, 2);
$check = in_array('--check', $argv, true);

// ---------------------------------------------------------------- reading the sources

// s2ward: "Player: a / b" opens an exchange, "<Name>: text" lines answer it (trailing spaces are Markdown line breaks)
function s2ward(string $file, string $speaker): array
{
	$out = [];
	$cur = null;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = rtrim($line);
		if (preg_match('/^Player:\s*(.*)$/i', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [array_map(fn($k) => strtolower(trim($k)), preg_split('#[/,]#', $m[1])), []];
		} elseif ($cur && stripos($line, $speaker . ':') === 0) {
			$cur[1][] = trim(substr($line, strlen($speaker) + 1));
		}
	}
	if ($cur && $cur[1]) {
		$out[] = $cur;
	}
	return $out;
}

// one transcript's text (already split into "Player: ..." and "<Name>: ..." lines) -> exchanges
function exchangesOf(array $lines, string $speaker): array
{
	$out = [];
	$cur = null;
	foreach ($lines as $line) {
		$line = trim($line);
		if (preg_match('/^Player:\s*(.*)$/', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [array_map(fn($k) => strtolower(trim($k)), preg_split('#[/,]#', $m[1])), []];
		} elseif (str_starts_with($line, $speaker . ':')) {
			$text = trim(substr($line, strlen($speaker) + 1));
			if ($cur === null) {
				$cur = [[''], []];
			}
			$cur[1][] = $text;
		}
	}
	if ($cur && $cur[1]) {
		$out[] = $cur;
	}
	return $out;
}

// TibiaWiki's spoiler: each {{Infobox Transcript|...}} of its Transcripts section, in order
function enTranscripts(string $file): array
{
	$t = file_get_contents($file);
	$t = substr($t, strpos($t, '== Transcripts =='));
	preg_match_all('/\{\{Infobox Transcript\|(.*?)\}\}/s', $t, $m);
	$blocks = [];
	foreach ($m[1] as $body) {
		$body = str_replace(["<br />", "<br/>", "<br>"], "\n", $body);
		$body = str_replace("''", '', $body);
		$blocks[] = array_values(array_filter(array_map('trim', explode("\n", $body)), 'strlen'));
	}
	return $blocks;
}

// TibiaWiki BR: each {{transcrições|npc=X|texto=...}} block, in order: [npc, lines]
function brTranscripts(string $file): array
{
	$t = file_get_contents($file);
	preg_match_all('/\{\{transcrições\|npc=([^|]+)\|texto=(.*?)\}\}/su', $t, $m, PREG_SET_ORDER);
	$blocks = [];
	foreach ($m as [$all, $npc, $body]) {
		$lines = [];
		foreach (preg_split('#</br>|<br\s*/?>|\n#', $body) as $line) {
			$line = trim($line);
			if ($line === '') {
				continue;
			}
			if (preg_match("/^''Jogador:''\s*(.*)$/u", $line, $p)) {
				$lines[] = 'Player: ' . trim(str_replace("'''", '', $p[1]));
			} elseif (preg_match("/^'''([^']+):'''\s*(.*)$/u", $line, $p)) {
				// an NPC's line: its keyword marks are CipSoft's {braces}
				$lines[] = $p[1] . ': ' . preg_replace("/'''([^']+)'''/u", '{$1}', trim($p[2]));
			}
		}
		$blocks[] = [trim($npc), $lines];
	}
	return $blocks;
}

$S2 = [
	'Morax' => s2ward("$src/Morax.txt", 'Morax'),
	'MoraxDream' => s2ward("$src/Morax_Dream.txt", 'Morax'),
	'Dream Butterfly' => s2ward("$src/Dream_Butterfly.txt", 'Dream Butterfly'),
];
$EN = enTranscripts("$src/Roshamuul_Quest_Spoiler_EN.wiki");
$BR = brTranscripts("$src/Roshamuul_Quest_BR.wiki");

function fail(string $why): never
{
	fwrite(STDERR, "p0g2_build: $why\n");
	exit(1);
}

// the answer lines to <keyword> in a list of exchanges (the nth such exchange, 1-based)
function pickEx(array $ex, string $keyword, int $nth, string $what): array
{
	$n = 0;
	foreach ($ex as [$keys, $lines]) {
		if (in_array(strtolower($keyword), $keys, true) && ++$n === $nth) {
			return $lines;
		}
	}
	fail("no answer to \"$keyword\" (#$nth) in $what");
}

// s2(<npc key>, <keyword>, [nth]): CipSoft's transcript
function s2(string $npc, string $keyword, int $nth = 1): array
{
	global $S2;
	return pickEx($S2[$npc], $keyword, $nth, "s2ward $npc");
}

// en(<block index, 1-based, in the spoiler's Transcripts section>, <speaker>, <keyword>)
function en(int $block, string $speaker, string $keyword): array
{
	global $EN;
	if (!isset($EN[$block - 1])) {
		fail("no TibiaWiki transcript block $block");
	}
	return pickEx(exchangesOf($EN[$block - 1], $speaker), $keyword, 1, "TibiaWiki block $block");
}

// br(<npc>, <nth block of that npc on the page, 1-based>, <keyword>)
function br(string $npc, int $nth, string $keyword): array
{
	global $BR;
	$n = 0;
	foreach ($BR as [$who, $lines]) {
		if ($who === $npc && ++$n === $nth) {
			return pickEx(exchangesOf($lines, $npc), $keyword, 1, "TibiaWiki BR $npc block $nth");
		}
	}
	fail("no TibiaWiki BR block $nth for $npc");
}

// ---------------------------------------------------------------- the quest lines

$lines = [
	'morax' => [
		// TibiaWiki's spoiler marks his keyword (s2ward's recording writes it plain)
		'greet' => en(5, 'Morax', 'hi'),
		'farewell' => s2('Morax', 'bye'),
		// Not Afraid of the Dark (TibiaWiki's spoiler; s2ward for "killed" and "no")
		'terrorsOffer' => en(5, 'Morax', 'terrors'),
		'terrorsAsk' => s2('Morax', 'killed'),
		'terrorsYes' => en(5, 'Morax', 'yes'),
		'terrorsNo' => s2('Morax', 'no'),
		'terrorsReport' => en(6, 'Morax', 'terrors'),
		'terrorsDone' => en(6, 'Morax', 'yes'),
		// Ancient Dreams (TibiaWiki BR; s2ward for too few)
		'ancientOffer' => br('Morax', 2, 'ancient'),
		'ancientYes' => br('Morax', 2, 'yes'),
		'ancientReport' => br('Morax', 3, 'ancient'),
		'ancientGive' => br('Morax', 3, 'give'),
		'ancientTooFew' => s2('Morax', 'give'),
		// Waters of Life (TibiaWiki BR; s2ward once the task is taken)
		'watersOffer' => br('Morax', 4, 'waters'),
		'watersYes' => br('Morax', 4, 'yes'),
		'watersTaken' => s2('Morax', 'water'),
		// A Cup of Tea (s2ward: "tea", the lost cup and leaves)
		'tea' => s2('Morax', 'tea'),
		'cup' => s2('Morax', 'cup'),
		'leaves' => s2('Morax', 'leaves'),
		'pendulum' => s2('Morax', 'pendulum'),
	],
	'moraxDream' => [
		'greetParched' => br('Morax', 1, 'hi'),
		'parched' => br('Morax', 1, 'parched'),
		'greet' => s2('MoraxDream', 'hi'),
		'farewell' => s2('MoraxDream', 'bye'),
		'tradeYes' => s2('MoraxDream', 'yes', 1),
		'tradeSmall' => s2('MoraxDream', 'yes', 2),
		'tradeNo' => s2('MoraxDream', 'no'),
		'pendulum' => s2('MoraxDream', 'pendulum'),
		'trick' => s2('MoraxDream', 'trick (see \'yes\')'),
	],
	'butterfly' => [
		'greet' => s2('Dream Butterfly', 'hi'),
		'mission' => br('Dream Butterfly', 1, 'mission'),
		'help' => en(3, 'Dream Butterfly', 'help'),
		'horrorsStart' => br('Dream Butterfly', 1, 'horrors'),
		'horrorsReport' => en(1, 'Dream Butterfly', 'horrors'),
		'horrorsDone' => en(1, 'Dream Butterfly', 'yes'),
		'horrorsFew' => s2('Dream Butterfly', 'yes', 3),
		'horrorsNo' => s2('Dream Butterfly', 'no', 3),
		'horrorsMumble' => s2('Dream Butterfly', 'random word'),
		'fearsStart' => br('Dream Butterfly', 3, 'fears'),
		'fearsReport' => en(2, 'Dream Butterfly', 'fears'),
		'fearsDone' => s2('Dream Butterfly', 'yes', 1),
		'fearsAgain' => s2('Dream Butterfly', 'fear', 1),
		'fearsAgainYes' => s2('Dream Butterfly', 'again'),
		'fearsAgainNo' => s2('Dream Butterfly', 'no', 1),
		'fearsMumble' => s2('Dream Butterfly', 'any word'),
		'fearsRest' => s2('Dream Butterfly', 'fears'),
		'mendStart' => br('Dream Butterfly', 5, 'mend'),
		'mendFree' => br('Dream Butterfly', 5, 'free'),
		'mendAgain' => s2('Dream Butterfly', 'mend', 1),
		'mendAgainYes' => s2('Dream Butterfly', 'yes', 2),
		'mendNotYet' => s2('Dream Butterfly', 'mend', 2),
		'mendDone' => en(4, 'Dream Butterfly', 'mend'),
		'sootheStart' => br('Dream Butterfly', 7, 'soothe'),
		'sootheAgain' => en(3, 'Dream Butterfly', 'soothe'),
		'sootheYes' => en(3, 'Dream Butterfly', 'yes'),
		'sootheHelp' => s2('Dream Butterfly', 'soothe'),
		'panWait' => s2('Dream Butterfly', 'pan'),
		'panNew' => s2('Dream Butterfly', 'mission'),
	],
];
// s2ward's "mission" answer is two lines recorded at two times: a new pan, then "you have one"
$lines['butterfly']['panHave'] = [array_pop($lines['butterfly']['panNew'])];

// ---------------------------------------------------------------- the plain topics (N3)

$s2src = 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Upper_Roshamuul/%s.txt; copy in deploy/n3/src/roshamuul)';
$plain = [
	'Morax' => [
		'file' => 'morax.lua', 'ex' => 'Morax',
		'topics' => [
			'job' => ['job'],
			'name' => ['name'],
			'morax' => ['morax'],
			'mission' => ['mission', 'quest', 'task'],
			'roshamuul' => ['roshamuul', 'city'],
			'shiversleeps' => ['shiversleeps', 'shiversleep'],
			'horror' => ['horror'],
			'sandomo' => ['sandomo', 'inquisition', 'tibia'],
			'bed' => ['bed'],
			'nightmare' => ['nightmare'],
			'solace' => ['solace'],
			'essence of wishful thinking' => ['essence of wishful thinking'],
			'essence of dread' => ['essence of dread'],
			'levers' => ['levers'],
			'guardians' => ['guardians'],
		],
		'source' => sprintf($s2src, 'Morax') . ': his plain topics (P0-G2); tea, cup, leaves, spoon, terrors, killed, ancient, dream, give, waters, water, guardian and pendulum are his quest code',
	],
	'Morax (Dream)' => [
		'file' => 'morax_dream.lua', 'ex' => 'MoraxDream',
		'topics' => [
			'name' => ['name'],
			'city' => ['city'],
			'job' => ['job'],
			'catalogue' => ['catalogue'],
			'tea' => ['tea'],
			'help' => ['help'],
			'thais' => ['thais'],
			'roshamuul' => ['roshamuul'],
			'mine' => ['mine', 'mines'],
			'henricus' => ['henricus'],
			'them' => ['them'],
			'sandomo' => ['sandomo'],
			'inquisition' => ['inquisition'],
			'sleep' => ['sleep'],
			'sleepwalking' => ['sleepwalking'],
		],
		'source' => sprintf($s2src, 'Morax_Dream') . ': the dreaming Morax\'s plain topics (P0-G2); parched, yes, no, pendulum and trick are his quest code',
	],
	'Dream Butterfly' => [
		'file' => 'dream_butterfly.lua', 'ex' => 'Dream Butterfly',
		'topics' => [
			'name' => ['name'],
			'job' => ['job'],
			'dream' => ['dream'],
			'sleepwalking' => ['sleepwalking'],
			'dance' => ['dance'],
			'pendulum' => ['pendulum'],
			'sing' => ['sing'],
			'morax' => ['morax'],
			'sand' => ['sand'],
			'blossoms' => ['blossoms', 'blossom'],
		],
		'source' => sprintf($s2src, 'Dream_Butterfly') . ': its plain topics (P0-G2); the words of its four tasks (mission, help, horrors, fears, fear, again, mend, free, soothe, pan) are not among them',
	],
];

// a word the NPC file answers outside the N3 block: its own code keeps it (see deploy/n3/p0g_build.php)
function ownWords(string $file): array
{
	global $repo;
	$f = "$repo/deploy/server-overrides/data-otservbr-global/npc/$file";
	if (!is_file($f)) {
		$f = "$repo/server/data-otservbr-global/npc/$file";
	}
	$code = preg_replace('/-- N3 BEGIN.*?-- N3 END/s', '', (string)@file_get_contents($f));
	preg_match_all('/(?:addKeyword\(\s*\{|MsgContains\([^,]+,)\s*"([^"]+)"/', $code, $m);
	return array_unique(array_map('strtolower', $m[1]));
}

$spec = ['city' => 'Roshamuul Upper', 'note' => 'Built by deploy/n3/p0g2_build.php from CipSoft\'s transcripts in deploy/n3/src/roshamuul (P0-G2, quest lane 1, 2026-10-08): the plain topics only; the tasks are in the NPCs\' quest code (their lines in lib/quests/roshamuul_lines.lua), tested by the batch\'s tests. Edit the build script, not this file.', 'npcs' => []];
$skipped = [];
foreach ($plain as $name => $cfg) {
	if (!is_file("$repo/server/data-otservbr-global/npc/{$cfg['file']}")) {
		echo "  no npc/{$cfg['file']} yet: $name left out of the spec\n";
		continue;
	}
	$own = ownWords($cfg['file']);
	$greetLines = $cfg['ex'] === 'Morax' ? $lines['morax']['greet'] : ($cfg['ex'] === 'MoraxDream' ? $lines['moraxDream']['greet'] : $lines['butterfly']['greet']);
	// no farewell in a transcript (the Dream Butterfly's): the NPC keeps the default one
	$farewell = $cfg['ex'] === 'Morax' ? $lines['morax']['farewell'] : ($cfg['ex'] === 'MoraxDream' ? $lines['moraxDream']['farewell'] : null);
	$entry = ['name' => $name, 'file' => $cfg['file'], 'source' => $cfg['source']];
	// the dreaming Morax greets by the tea (before it: "...I'm parched."; after: "Ah, it's you again..."): his own code
	// sets the greeting (npc/morax_dream.lua), so the block sets none and the generated test takes either
	if ($cfg['ex'] !== 'MoraxDream') {
		$entry['greet'] = implode("\n", $greetLines);
	} else {
		// the generated N3 test finds an NPC by the name it shows, and both Moraxes show "Morax": rs9_dream.lua says his
		// topics instead (rs9_dream_topics.lua, written below)
		$entry['skipTest'] = true;
	}
	if ($farewell) {
		$entry['farewell'] = implode("\n", $farewell);
	}
	$entry['keywords'] = [];
	foreach ($cfg['topics'] as $key => $words) {
		$keep = array_values(array_filter($words, fn($w) => !in_array(strtolower($w), $own, true)));
		foreach (array_diff($words, $keep) as $w) {
			$skipped[] = "$name: \"$w\" (its own code answers it)";
		}
		if ($keep) {
			$entry['keywords'][] = ['words' => $keep, 'text' => str_replace('Player', '|PLAYERNAME|', implode("\n", s2($cfg['ex'], (string)$key)))];
		}
	}
	$spec['npcs'][] = $entry;
}

// ---------------------------------------------------------------- writing

function luaString(string $s): string
{
	return '"' . addcslashes($s, "\\\"\n") . '"';
}

$lua = "-- GENERATED by deploy/n3/p0g2_build.php from deploy/n3/src/roshamuul/ (the sources' hashes: SOURCES.txt there).\n"
	. "-- Do not edit by hand: change the build script or its sources and run it again (--check proves the file is current).\n"
	. "-- LunarisOT (P0-G2): Upper Roshamuul's NPC quest lines as CipSoft wrote them (s2ward's transcripts, TibiaWiki's and\n"
	. "-- TibiaWiki BR's). |PLAYERNAME| stands for the player's name.\n"
	. "RoshamuulLines = {\n";
foreach ($lines as $npc => $keys) {
	$lua .= "\t$npc = {\n";
	foreach ($keys as $key => $text) {
		$parts = array_map(fn($l) => luaString(str_replace('Player', '|PLAYERNAME|', $l)), $text);
		$lua .= "\t\t$key = { " . implode(', ', $parts) . " },\n";
	}
	$lua .= "\t},\n";
}
$lua .= "}\n";
// the keyword highlights (owner D108; playtest chat A, part A2): CipSoft's marks where TibiaWiki records the line, else
// the NPC's own words (tools/npc-audit/n3-marks-lib.php); n3-apply refuses a spec without them
require_once $repo . '/tools/npc-audit/n3-marks-lib.php';
[$spec, $markProblems] = n3m_mark_spec($spec, $repo);
foreach ($markProblems as $mp) {
	fwrite(STDERR, "highlights: $mp\n");
}
$json = json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n";

// the dreaming Morax's plain topics for rs9_dream.lua (each group's first word, its answer's lines joined by spaces as
// the tests compare a table answer)
$dreamTopics = "-- GENERATED by deploy/n3/p0g2_build.php from deploy/n3/src/roshamuul/Morax_Dream.txt (s2ward): the dreaming Morax's\n"
	. "-- plain topics (his N3 block). The N3 test cannot reach him (it finds an NPC by the name it shows, and both Moraxes\n"
	. "-- show \"Morax\"), so deploy/tests/rs9_dream.lua says each word to him. Do not edit by hand.\n"
	. "return {\n";
foreach ($spec['npcs'] as $npc) {
	if ($npc['file'] !== 'morax_dream.lua') {
		continue;
	}
	foreach ($npc['keywords'] as $k) {
		$dreamTopics .= "\t{ " . luaString($k['words'][0]) . ', ' . luaString(str_replace("\n", ' ', $k['text'])) . " },\n";
	}
}
$dreamTopics .= "}\n";

$targets = [
	"$repo/server/data-otservbr-global/lib/quests/roshamuul_lines.lua" => $lua,
	"$repo/deploy/server-overrides/data-otservbr-global/lib/quests/roshamuul_lines.lua" => $lua,
	__DIR__ . '/roshamuul_upper.json' => $json,
];
if (is_file("$repo/server/data-otservbr-global/npc/morax_dream.lua")) {
	$targets["$repo/deploy/tests/rs9_dream_topics.lua"] = $dreamTopics;
}
$stale = 0;
foreach ($targets as $path => $content) {
	if ($check) {
		if (@file_get_contents($path) !== $content) {
			echo "NOT CURRENT: $path\n";
			$stale++;
		}
		continue;
	}
	file_put_contents($path, $content);
	echo "written $path\n";
}
foreach ($skipped as $s) {
	echo "  kept by the NPC's code: $s\n";
}
exit($stale > 0 ? 1 : 0);
