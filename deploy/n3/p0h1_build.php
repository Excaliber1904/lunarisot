<?php
// Builds batch P0-H1's NPC lines (Bigfoot's Burden, Dangerous Depths; quest lane 1, 2026-10-14) from the sources in
// deploy/n3/src/gnomes/ (their hashes: SOURCES.txt there), so no line is retyped:
//   tools\php\php.exe deploy\n3\p0h1_build.php           writes data-otservbr-global/lib/quests/bigfoots_burden_lines.lua
//                                                         (both copies) and deploy/n3/bigfoots_burden.json (the plain
//                                                         topics)
//   tools\php\php.exe deploy\n3\p0h1_build.php --check   writes nothing; fails when a written file is not current
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\bigfoots_burden.json
// Sources, in this order:
//   1. CipSoft's transcripts (s2ward, s2ward/*.txt, Xelvar.txt): what the NPCs say now (the recordings are of a character
//      who finished the recruitment, so an NPC's first-time lines are often not in them); they carry no keyword marks;
//   2. TibiaWiki's spoiler (Bigfoots_Burden_Quest_Spoiler_EN.wiki, rev 1131838: its "Transcripts" section; rev 444871 of
//      2012 for Gnomerik's answers to four wrong test answers) and "Xelvar/Transcripts": the first-time lines, and
//      CipSoft's keyword marks ('''word''' or {word}): a CipSoft line that TibiaWiki records word for word takes
//      TibiaWiki's marks;
//   3. TibiaWiki BR's quest page: Gnomally's greeting and mission crystal with their marks.
// ''Player'' and s2ward's "Player" in an NPC's line are the player's name (|PLAYERNAME|); wiki markup goes. Marks no
// source has but that the owner's rule asks for (every word that continues the talk) are listed as ours.
// The quest lines (each step) go to BigfootsBurdenLines; the plain topics (no quest meaning) go to the N3 spec. A word
// the NPC file answers in its own code is left out of the spec (listed when the script runs).
declare(strict_types=1);

$src = __DIR__ . '/src/gnomes';
$repo = dirname(__DIR__, 2);
$check = in_array('--check', $argv, true);

function fail(string $why): never
{
	fwrite(STDERR, "p0h1_build: $why\n");
	exit(1);
}

// ---------------------------------------------------------------- reading the sources

// an NPC line's TibiaWiki markup -> CipSoft's text: '''word''' -> {word}, ''Player'' -> Player, other '' marks go
function npcText(string $s): string
{
	$s = preg_replace("/''(Player|player)''/", 'Player', $s);
	$s = preg_replace("/'''(.+?)'''/", '{$1}', $s);
	$s = str_replace("''", '', $s);
	return trim(html_entity_decode($s, ENT_QUOTES | ENT_HTML5, 'UTF-8'));
}

// TibiaWiki's spoiler: each {{Infobox Transcript|...}} / {{Server Message|...}} of its Transcripts section (or of the whole
// page when it has none), in order; a block = its lines as "Player: <words>" or "<Speaker>: <text>"
function enBlocks(string $file): array
{
	$t = file_get_contents($file);
	$at = strpos($t, '== Transcripts ==');
	preg_match_all('/\{\{(Infobox Transcript|Server Message)\|(.*?)\}\}/s', $at === false ? $t : substr($t, $at), $m, PREG_SET_ORDER);
	$blocks = [];
	foreach ($m as [$all, $kind, $body]) {
		$lines = [];
		foreach (preg_split('#<br\s*/?>|\n#', $body) as $line) {
			$line = trim($line);
			// empty lines, the wiki's gaps, the client's own questlog message, and stage notes in italics
			// (''if your level is less than 80'') are no NPC's words
			if ($line === '' || str_contains($line, '<missing transcripts>') || $line === 'Your questlog has been updated.'
				|| (str_starts_with($line, "''") && !preg_match("/^''Player''\s*:/", $line))) {
				continue;
			}
			if (preg_match("/^(?:''Player''|Player)\s*:\s*(.*)$/", $line, $p)) {
				$lines[] = 'Player: ' . trim(str_replace("'", '', $p[1]));
			} elseif (preg_match("/^(?:\[\[)?([A-Z][A-Za-z ]+?)(?:\]\])?:\s*(.*)$/", $line, $p)) {
				if (trim($p[2]) !== '') {
					$lines[] = $p[1] . ': ' . npcText($p[2]);
				}
			} elseif ($kind === 'Infobox Transcript' && $lines) {
				// "I suggest you relax a bit ..." (Gnomerik's fail block): the line before goes on
				$last = array_key_last($lines);
				$speaker = substr($lines[$last], 0, strpos($lines[$last], ': '));
				$lines[] = $speaker . ': ' . npcText($line);
			} else {
				// a server message with no speaker ("You have hit enough targets. Report back!")
				$lines[] = npcText($line);
			}
		}
		$blocks[] = $lines;
	}
	return $blocks;
}

function keysOf(string $said): array
{
	$said = preg_replace('/\[[^\]]*\]/', '', $said); // s2ward's notes: "yes [bug]", "[hidden] global warming"
	return array_values(array_filter(array_map(fn($k) => strtolower(trim($k)), preg_split('#[/,]| or #', $said)), 'strlen'));
}

// s2ward: "Player: a / b" opens an exchange, "<Name>: text" lines answer it (trailing spaces are Markdown line breaks);
// $aliases: other spellings of the speaker in the file (Gnomewart's is "Gnomeward" in places)
function s2ward(string $file, string $speaker, array $aliases = []): array
{
	$out = [];
	$cur = null;
	$names = array_merge([$speaker], $aliases);
	$raw = [];
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		// a line with the next exchange glued on ("... from Gnomally.07:21 Player: missions", Gnomission's file; "... into
		// that again? Player: Yes", Klom Stonecutter's): two lines, the time stamp dropped
		foreach (preg_split('/(?<=\S)(?=\d\d:\d\d Player:)|(?<=[?.!])\s+(?=Player:\s)/', rtrim($line)) as $part) {
			$raw[] = preg_replace('/^\d\d:\d\d\s+(?=Player:)/', '', $part);
		}
	}
	foreach ($raw as $line) {
		// the recording character's name is the player's ("Hello Simula.")
		$line = preg_replace('/\bSimula\b/', 'Player', $line);
		if (preg_match('/^Player:\s*(.*)$/i', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [keysOf($m[1]), []];
			continue;
		}
		foreach ($names as $name) {
			if ($cur && stripos($line, $name . ':') === 0) {
				$cur[1][] = trim(substr($line, strlen($name) + 1));
				break;
			}
		}
	}
	if ($cur && $cur[1]) {
		$out[] = $cur;
	}
	return $out;
}

// one block's lines -> exchanges [keys, answer lines]; a speaker's lines before any "Player:" belong to key ''
function exchangesOf(array $lines, string $speaker): array
{
	$out = [];
	$cur = null;
	foreach ($lines as $line) {
		if (preg_match('/^Player:\s*(.*)$/', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [keysOf($m[1]), []];
		} elseif (str_starts_with($line, $speaker . ':')) {
			if ($cur === null) {
				$cur = [[''], []];
			}
			$cur[1][] = trim(substr($line, strlen($speaker) + 1));
		}
	}
	if ($cur && $cur[1]) {
		$out[] = $cur;
	}
	return $out;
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

// TibiaWiki BR: each {{transcrições|npc=X|texto=...}} block, in order: [npc, lines] (its keyword marks are CipSoft's
// {braces}; "Jogador" is the player)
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
				$lines[] = $p[1] . ': ' . preg_replace("/'''([^']+)'''/u", '{$1}', trim($p[2]));
			}
		}
		$blocks[] = [trim($npc), $lines];
	}
	return $blocks;
}

$EN = enBlocks("$src/Bigfoots_Burden_Quest_Spoiler_EN.wiki");
$XELVAR_EN = enBlocks("$src/Xelvar_Transcripts_EN.wiki")[0] ?? [];
$BR = brTranscripts("$src/Bigfoots_Burden_Quest_BR.wiki");
$S2 = ['Xelvar' => s2ward("$src/Xelvar.txt", 'Xelvar')];
foreach (['Gnomerik', 'Gnominus', 'Gnomespector', 'Gnomaticus', 'Gnomelvis', 'Commander Stone', 'Gnomeral', 'Gnomally', 'Gnomission', 'Gnomette'] as $name) {
	$S2[$name] = s2ward("$src/s2ward/Gnomegate__" . str_replace(' ', '_', $name) . '.txt', $name);
}
$S2['Gnomewart'] = s2ward("$src/s2ward/Gnomegate__Gnomewart.txt", 'Gnomewart', ['Gnomeward']);
$S2['Doctor Gnomedix'] = s2ward("$src/s2ward/Gnomegate__Doctor_Gnomedix.txt", 'Doctor Gnomedix');

// Dangerous Depths: CipSoft's transcripts of the Gnome Deep Hub (s2ward), TibiaWiki's spoiler (its Transcripts section)
$DDEN = enBlocks("$src/Dangerous_Depths_Quest_Spoiler_EN.wiki");
foreach (['Gnomus', 'Klom Stonecutter', 'Lardoc Bashsmite'] as $name) {
	$S2[$name] = s2ward("$src/s2ward/Gnome_Deep_Hub__" . str_replace(' ', '_', $name) . '.txt', $name);
}

// TibiaWiki BR's NPC pages keep a transcript in the infobox ("falas"): "''Jogador:'' '''word'''</br>" (or "''Jogador'':")
// and "'''Name:''' text</br>" (or "[[Name]]: text <br />"); the first-time lines a recording of a veteran lacks
function brNpcPage(string $file, string $speaker): array
{
	$t = (string)file_get_contents($file);
	$at = strpos($t, 'falas');
	$lines = [];
	foreach (preg_split('#</br>|<br\s*/?>|\n#', $at === false ? $t : substr($t, $at)) as $line) {
		$line = trim($line);
		if (preg_match("/^''Jogador:?'':?\s*(.*)$/u", $line, $p)) {
			$lines[] = 'Player: ' . trim(str_replace("'''", '', $p[1]));
		} elseif (preg_match("/^(?:'''" . preg_quote($speaker, '/') . ":'''|\[\[" . preg_quote($speaker, '/') . "\]\]:)\s*(.*)$/u", $line, $p) && trim($p[1]) !== '') {
			$lines[] = $speaker . ': ' . npcText($p[1]);
		}
	}
	return exchangesOf($lines, $speaker);
}
$BRNPC = [
	'Gnomus' => brNpcPage("$src/Gnomus_BR.wiki", 'Gnomus'),
	'Klom Stonecutter' => brNpcPage("$src/Klom_Stonecutter_BR.wiki", 'Klom Stonecutter'),
	'Lardoc Bashsmite' => brNpcPage("$src/Lardoc_Bashsmite_BR.wiki", 'Lardoc Bashsmite'),
];

// every line TibiaWiki gives a speaker, marks and all (the spoilers' blocks and the transcript pages)
function twLines(string $speaker): array
{
	global $EN, $XELVAR_EN, $DDEN;
	$out = [];
	foreach (array_merge($EN, [$XELVAR_EN], $DDEN) as $block) {
		foreach ($block as $line) {
			if (str_starts_with($line, $speaker . ': ')) {
				$out[] = substr($line, strlen($speaker) + 2);
			}
		}
	}
	return $out;
}

// a CipSoft line with TibiaWiki's marks when TibiaWiki records the same words
function withMarks(string $speaker, array $text): array
{
	$tw = twLines($speaker);
	foreach ($text as $i => $line) {
		foreach ($tw as $marked) {
			if (str_replace(['{', '}'], '', $marked) === $line && $marked !== $line) {
				$text[$i] = $marked;
				break;
			}
		}
	}
	return $text;
}

// s2(<npc>, <keyword>, [nth]): CipSoft's transcript, with TibiaWiki's marks where it records the same words
function s2(string $npc, string $keyword, int $nth = 1): array
{
	global $S2;
	return withMarks($npc, pickEx($S2[$npc], $keyword, $nth, "s2ward $npc"));
}

// en(<block, 1-based, in the spoiler's Transcripts section>, <speaker>, <keyword>, [nth])
function en(int $block, string $speaker, string $keyword, int $nth = 1): array
{
	global $EN;
	if (!isset($EN[$block - 1])) {
		fail("no TibiaWiki transcript block $block");
	}
	return pickEx(exchangesOf($EN[$block - 1], $speaker), $keyword, $nth, "TibiaWiki block $block ($speaker)");
}

// enAny(<speaker>, <keyword>, [nth]): the nth answer to <keyword> in any of the spoiler's blocks, in page order
function enAny(string $speaker, string $keyword, int $nth = 1): array
{
	global $EN;
	$all = [];
	foreach ($EN as $block) {
		$all = array_merge($all, exchangesOf($block, $speaker));
	}
	return pickEx($all, $keyword, $nth, "TibiaWiki's spoiler ($speaker)");
}

// ddEn(<speaker>, <keyword>, [nth]): the nth answer to <keyword> in Dangerous Depths' spoiler, in page order
function ddEn(string $speaker, string $keyword, int $nth = 1): array
{
	global $DDEN;
	$all = [];
	foreach ($DDEN as $block) {
		$all = array_merge($all, exchangesOf($block, $speaker));
	}
	return pickEx($all, $keyword, $nth, "Dangerous Depths' spoiler ($speaker)");
}

// brp(<speaker>, <keyword>, [nth]): TibiaWiki BR's NPC page, with TibiaWiki's marks where it records the same words
function brp(string $speaker, string $keyword, int $nth = 1): array
{
	global $BRNPC;
	return withMarks($speaker, pickEx($BRNPC[$speaker], $keyword, $nth, "TibiaWiki BR $speaker"));
}

// the lines of a server-message block (no "Player:")
function enMessages(int $block): array
{
	global $EN;
	if (empty($EN[$block - 1])) {
		fail("no TibiaWiki message block $block");
	}
	return $EN[$block - 1];
}

function xelvarEn(string $keyword): array
{
	global $XELVAR_EN;
	return pickEx(exchangesOf($XELVAR_EN, 'Xelvar'), $keyword, 1, 'TibiaWiki Xelvar/Transcripts');
}

// br(<npc>, <nth block of that npc on the page, 1-based>, <keyword>, [nth])
function br(string $npc, int $nthBlock, string $keyword, int $nth = 1): array
{
	global $BR;
	$n = 0;
	foreach ($BR as [$who, $lines]) {
		if ($who === $npc && ++$n === $nthBlock) {
			return pickEx(exchangesOf($lines, $npc), $keyword, $nth, "TibiaWiki BR $npc block $nthBlock");
		}
	}
	fail("no TibiaWiki BR block $nthBlock for $npc");
}

// the line of TibiaWiki's 2012 recording (rev 444871: Gnomerik's lines only, in the test's order) that starts with
// $start: his answer to a wrong test answer (the recorded player gave four)
function en2012(string $start): array
{
	global $src;
	// that revision keeps its lines as plain text ("Gnomerik: ...<br />"), outside any transcript template
	foreach (preg_split('#<br\s*/?>|\n#', file_get_contents("$src/Bigfoots_Burden_Quest_Spoiler_EN_rev444871.wiki")) as $line) {
		$line = trim($line);
		if (str_starts_with($line, 'Gnomerik: ' . $start)) {
			return [npcText(substr($line, strlen('Gnomerik: ')))];
		}
	}
	fail("no 2012 line starting \"$start\"");
}

// ---------------------------------------------------------------- the owner's marks and the numbers

// The owner's rule (playtest of 2026-10-14, LAUNCH-PLAN "Findings (the owner's playtest)" (6)): every word that continues
// the talk is highlighted. Where no source marks a word the NPC answers, it gets braces here (ours, listed in the
// generated file's header).
$oursMarks = [];
$mark = function (array $text, array $words, string $what) use (&$oursMarks): array {
	foreach ($words as $w) {
		$done = false;
		foreach ($text as $i => $line) {
			if (str_contains($line, '{' . $w . '}')) {
				$done = true;
				break;
			}
		}
		foreach ($text as $i => $line) {
			if ($done) {
				break;
			}
			$new = preg_replace('/(?<![{\w])' . preg_quote($w, '/') . '(?![}\w])/', '{' . $w . '}', $line, 1, $n);
			if ($n === 1) {
				$text[$i] = $new;
				$done = true;
				$oursMarks[] = "$what: {" . $w . '}';
			}
		}
		if (!$done) {
			fail("$what: no word \"$w\" to mark");
		}
	}
	return $text;
};

// a number a recording holds that is the player's: replaced by %d (fails when the words are not there)
$fill = function (array $text, array $pairs, string $what): array {
	foreach ($pairs as $from => $to) {
		$found = false;
		foreach ($text as $i => $line) {
			if (str_contains($line, $from)) {
				$text[$i] = str_replace($from, $to, $line);
				$found = true;
			}
		}
		if (!$found) {
			fail("$what: no \"$from\"");
		}
	}
	return $text;
};

// ---------------------------------------------------------------- the quest lines

// the test: block 2 holds "test" sixteen times (each a question) and the sixteen right answers after them, in order
$answers = ['A', 'C', 'B', 'D', 'D', 'D', 'B', 'D', 'A', 'A', 'C', 'C', 'D', 'A', 'A', 'D'];
$count = [];
$gnomerikQuestions = $gnomerikRight = [];
for ($q = 1; $q <= 16; $q++) {
	$gnomerikQuestions[] = en(2, 'Gnomerik', 'test', $q);
	$letter = strtolower($answers[$q - 1]);
	$count[$letter] = ($count[$letter] ?? 0) + 1;
	$gnomerikRight[] = en(2, 'Gnomerik', $letter, $count[$letter]);
}

$lines = [
	'xelvar' => [
		// TibiaWiki's transcript page has CipSoft's keyword marks; s2ward's recording (a joined character) has every topic
		'greet' => xelvarEn('hi'),
		'adventures' => xelvarEn('adventures'),
		'recruiting' => xelvarEn('recruiting'),
		'recruitingDone' => s2('Xelvar', 'recruiting'),
		'partners' => xelvarEn('partners'),
		'gnomes' => xelvarEn('gnomes'),
		'existence' => xelvarEn('existence'),
		'help' => xelvarEn('help'),
		'joinLow' => xelvarEn('join'),
		// the join itself (TibiaWiki's transcript page leaves the level 80 answer empty; its spoiler has it)
		'join' => en(1, 'Xelvar', 'join'),
		'joinDone' => s2('Xelvar', 'join'),
		'farewell' => s2('Xelvar', 'bye'),
		'trade' => s2('Xelvar', 'trade'),
	],
	'gnomerik' => [
		'greet' => en(2, 'Gnomerik', 'hi'),
		'recruitment' => en(2, 'Gnomerik', 'recruitment'),
		'yes' => en(2, 'Gnomerik', 'yes'),
		'passed' => en(3, 'Gnomerik', 'result'),
		'failed' => en(4, 'Gnomerik', 'result'),
		// once the test is passed (s2ward)
		'recruitmentDone' => s2('Gnomerik', 'recruitment'),
		'testDone' => s2('Gnomerik', 'test'),
		'resultDone' => s2('Gnomerik', 'result'),
		// four answers to wrong ones (TibiaWiki 2012): question 8 B, 11 B, 14 D, 15 C
		'wrong8b' => en2012('Of course it is important'),
		'wrong11b' => en2012('So it\'s true what they say'),
		'wrong14d' => en2012('Now you show your true colours'),
		'wrong15c' => en2012('A Montpiff you say?'),
	],
	'gnominus' => [
		'greet' => en(5, 'Gnominus', 'hi'),
		'tavern' => en(5, 'Gnominus', 'tavern'),
		'beer' => en(5, 'Gnominus', 'beer'),
		'beerYes' => en(5, 'Gnominus', 'yes'),
		'beerNo' => s2('Gnominus', 'no'),
	],
	'gnomespector' => [
		'greet' => en(6, 'Gnomespector', 'hi'),
		'recruit' => en(6, 'Gnomespector', 'recruit'),
		'apparatus' => en(6, 'Gnomespector', 'apparatus'),
		'recruitDone' => s2('Gnomespector', 'recruit'),
	],
	'gnomedix' => [
		'greet' => en(7, 'Doctor Gnomedix', 'hi'),
		// his greeting to anyone not due for the examination (s2ward)
		'greetNotDue' => s2('Doctor Gnomedix', 'hi'),
		// the platform's eight messages ("Gnomedix: ..." in the server log), then "Your questlog has been updated."
		'examination' => array_values(array_map(fn($l) => substr($l, strlen('Gnomedix: ')), array_filter(enMessages(8), fn($l) => str_starts_with($l, 'Gnomedix:')))),
	],
	'gnomaticus' => [
		'greet' => en(9, 'Gnomaticus', 'hi'),
		'shooting' => en(9, 'Gnomaticus', 'shooting'),
		'enough' => enMessages(10),
		'report' => en(11, 'Gnomaticus', 'report'),
		'passed' => s2('Gnomaticus', 'shooting'),
	],
	'gnomewart' => [
		'greet' => en(12, 'Gnomewart', 'hi'),
		'endurance' => en(12, 'Gnomewart', 'endurance'),
		'passed' => en(13, 'Gnomewart', 'endurance'),
		'passedAgain' => s2('Gnomewart', 'endurance'),
	],
	'gnomelvis' => [
		'greet' => en(14, 'Gnomelvis', 'hi'),
		'looking' => en(14, 'Gnomelvis', 'looking'),
		'musical' => en(14, 'Gnomelvis', 'musical'),
		'found' => en(15, 'Gnomelvis', 'musical'),
		'foundAgain' => s2('Gnomelvis', 'musical'),
	],
	// the daily tasks: CipSoft's lines (s2ward) with TibiaWiki's marks; TibiaWiki's blocks 16-22 where s2ward has none
	'stone' => [
		'greet' => s2('Commander Stone', 'hi'),
		'missions' => s2('Commander Stone', 'mission'),
		'rank' => s2('Commander Stone', 'rank'),
		'keeper' => s2('Commander Stone', 'keeper'),
		'spark' => s2('Commander Stone', 'spark'),
		'extermination' => s2('Commander Stone', 'extermination'),
		'digging' => s2('Commander Stone', 'digging'),
		'report' => s2('Commander Stone', 'report'),
		'notDone' => s2('Commander Stone', 'keeper', 2),
		'taken' => s2('Commander Stone', 'spark', 2),
		'reportDone' => s2('Commander Stone', 'spark', 3),
	],
	'gnomeral' => [
		'greet' => en(22, 'Gnomeral', 'hi'),
		'missions' => s2('Gnomeral', 'recruit'),
		'matchmaker' => s2('Gnomeral', 'matchmaker'),
		'repair' => s2('Gnomeral', 'repair'),
		'spore' => s2('Gnomeral', 'spore'),
		'grindstone' => s2('Gnomeral', 'grindstone'),
		'report' => en(21, 'Gnomeral', 'report'),
		'reportMatchmaker' => en(21, 'Gnomeral', 'matchmaker', 2),
		'reportRepair' => en(22, 'Gnomeral', 'repair', 2),
	],
	'gnomally' => [
		'greet' => br('Gnomally', 1, 'hi'),
		'relations' => s2('Gnomally', 'relations'),
		'relationsYes' => s2('Gnomally', 'yes', 2),
		'relationsCount' => en(16, 'Gnomally', '2'),
		'relationsDone' => en(16, 'Gnomally', 'yes', 2),
		'relationsTooMany' => s2('Gnomally', '5'),
		'other' => s2('Gnomally', 'randomword'),
		'items' => s2('Gnomally', 'items'),
		'itemsYes' => s2('Gnomally', 'yes', 1),
		'itemsNo' => s2('Gnomally', 'no'),
		'missionCrystal' => br('Gnomally', 1, 'mission'),
		'missionCrystalYes' => br('Gnomally', 1, 'yes'),
		'statues' => s2('Gnomally', 'statues'),
		'statueNoParts' => s2('Gnomally', 'gnomevil'),
		// the token trade (s2ward; TibiaWiki BR's marks): her lists and an offer per word
		'equipment' => br('Gnomally', 1, 'equipment'),
		'minor' => br('Gnomally', 1, 'minor'),
		'major' => s2('Gnomally', 'major'),
		'offerSupply' => s2('Gnomally', 'supply'),
		'offerMuck' => s2('Gnomally', 'muck'),
		'offerLamp' => s2('Gnomally', 'lamp'),
		'offerBackpack' => s2('Gnomally', 'backpack'),
		'offerSoilAddition' => s2('Gnomally', 'addition to the soil guardian'),
		'offerWarlordAddition' => s2('Gnomally', 'addition to the crystal warlord'),
		'offerGillGugel' => s2('Gnomally', 'gill gugel'),
		'offerGillCoat' => s2('Gnomally', 'gill coat'),
		'offerGillLegs' => s2('Gnomally', 'gill legs'),
		'offerPrismaticHelmet' => s2('Gnomally', 'prismatic helmet'),
		'offerPrismaticArmor' => s2('Gnomally', 'prismatic armor'),
		'offerPrismaticLegs' => s2('Gnomally', 'prismatic legs'),
		'offerPrismaticBoots' => s2('Gnomally', 'prismatic boots'),
		'offerPrismaticShield' => s2('Gnomally', 'prismatic shield'),
		'offerSoilOutfit' => s2('Gnomally', 'soil guardian outfit'),
		'offerWarlordOutfit' => s2('Gnomally', 'crystal warlord outfit'),
		'offerLoadstone' => s2('Gnomally', 'iron loadstone'),
		'offerGlowWine' => s2('Gnomally', 'glow wine'),
		// a plain topic her code answers after the offers ("crystal warlord outfit" holds the word: L47)
		'crystal' => s2('Gnomally', 'crystal'),
	],
	// the warzones' door: CipSoft's lines (s2ward, a character with every permission) with TibiaWiki's marks; the
	// permission and the three trades from TibiaWiki's spoiler (their first time)
	'gnomission' => [
		'greet' => s2('Gnomission', 'hi'),
		'warzones' => s2('Gnomission', 'warzones'),
		'missionGranted' => enAny('Gnomission', 'mission'),
		'missionDone' => s2('Gnomission', 'mission'),
		'heroes' => s2('Gnomission', 'heroes'),
		'heroSnippet' => enAny('Gnomission', 'snippet'),
		'heroHat' => enAny('Gnomission', 'hat'),
		'heroLash' => enAny('Gnomission', 'lash'),
		'heroDone' => s2('Gnomission', 'hat'),
		'trade' => s2('Gnomission', 'trade'),
	],
];
for ($q = 1; $q <= 16; $q++) {
	$lines['gnomerik']["question$q"] = $gnomerikQuestions[$q - 1];
	$lines['gnomerik']["right$q"] = $gnomerikRight[$q - 1];
}

// the numbers a recording holds that are the player's
$lines['gnomerik']['passed'] = $fill($lines['gnomerik']['passed'], ['with 112 of 112' => 'with %d of 112'], 'Gnomerik passed');
$lines['gnomerik']['failed'] = $fill($lines['gnomerik']['failed'], ['with 91 of 112' => 'with %d of 112'], 'Gnomerik failed');
$lines['stone']['rank'] = $fill($lines['stone']['rank'], ['grade 4 of 4' => 'grade %d of 4'], 'Commander Stone rank');
$lines['gnomally']['relations'] = $fill($lines['gnomally']['relations'], ['is currently 2015.' => 'is currently %d.'], 'Gnomally relations');
$lines['gnomally']['relationsCount'] = $fill($lines['gnomally']['relationsCount'], ['trade 2 minor tokens for 10 renown' => 'trade %d minor tokens for %d renown'], 'Gnomally count');
$lines['gnomally']['relationsDone'] = $fill($lines['gnomally']['relationsDone'], ['renown is 30.' => 'renown is %d.'], 'Gnomally done');

// the owner's marks on words the NPC answers that no source marks
$lines['stone']['missions'] = $mark($lines['stone']['missions'], ['keeper', 'spark', 'extermination', 'digging'], 'Commander Stone missions');
$lines['stone']['extermination'] = $mark($lines['stone']['extermination'], ['Report'], 'Commander Stone extermination');
$lines['stone']['taken'] = $mark($lines['stone']['taken'], ['report'], 'Commander Stone taken');
$lines['gnomeral']['missions'] = $mark($lines['gnomeral']['missions'], ['matchmaker', 'repair', 'spore', 'grindstone'], 'Gnomeral missions');
$lines['gnomeral']['report'] = $mark($lines['gnomeral']['report'], ['matchmaker', 'repair', 'spore', 'grindstone'], 'Gnomeral report');
$lines['gnomeral']['matchmaker'] = $mark($lines['gnomeral']['matchmaker'], ['Report'], 'Gnomeral matchmaker');
$lines['gnomeral']['repair'] = $mark($lines['gnomeral']['repair'], ['Report'], 'Gnomeral repair');
$lines['gnomally']['statues'] = $mark($lines['gnomally']['statues'], ['Deathstrike', 'Gnomevil', 'Abyssador'], 'Gnomally statues');
$lines['gnomally']['major'] = $mark($lines['gnomally']['major'], ['gill gugel', 'gill coat', 'gill legs', 'spellbook', 'prismatic helmet', 'prismatic armor', 'prismatic legs', 'prismatic boots', 'prismatic shield', 'basic soil guardian outfit', 'basic crystal warlord outfit', 'iron loadstone', 'glow wine'], 'Gnomally major');

// ---------------------------------------------------------------- Dangerous Depths' lines
// Each task has a first offer (TibiaWiki BR's NPC pages: a newcomer's recording), a later one (CipSoft's transcript of a
// veteran, s2ward), CipSoft's "yes" and reports (TibiaWiki's spoiler) and, for Gnomus, his line while a task is open
// (s2ward). Lines no source has stay OTServBR's, in lib/quests/dangerous_depths.lua.
$ddLines = [
	'gnomus' => [
		'greet' => s2('Gnomus', 'hi'),
		'help' => s2('Gnomus', 'help'),
		'worthy' => s2('Gnomus', 'worthy'),
		'devices' => s2('Gnomus', 'suspicious devices'),
		'devicesCount' => brp('Gnomus', '1'),
		'status' => s2('Gnomus', 'status'),
		'statusGnomes' => brp('Gnomus', 'gnomes'),
		'statusDwarves' => brp('Gnomus', 'dwarves'),
		'statusScouts' => brp('Gnomus', 'scouts'),
		'ordnanceFirst' => brp('Gnomus', 'ordnance'),
		'ordnance' => s2('Gnomus', 'ordnance', 1),
		'ordnanceYes' => ddEn('Gnomus', 'yes', 1),
		'ordnanceTaken' => s2('Gnomus', 'ordnance', 2),
		'ordnanceDoneBonus' => ddEn('Gnomus', 'ordnance', 2),
		'ordnanceDone' => ddEn('Gnomus', 'ordnance', 3),
		'measurementsFirst' => brp('Gnomus', 'measurements'),
		'measurements' => s2('Gnomus', 'measurements', 1),
		'measurementsYes' => ddEn('Gnomus', 'yes', 2),
		'measurementsTaken' => s2('Gnomus', 'measurements', 2),
		'measurementsDone' => ddEn('Gnomus', 'measurements', 2),
		'chartingFirst' => brp('Gnomus', 'charting'),
		'charting' => s2('Gnomus', 'charting', 1),
		'chartingYes' => ddEn('Gnomus', 'yes', 3),
		'chartingTaken' => s2('Gnomus', 'charting', 2),
		'chartingDoneBonus' => ddEn('Gnomus', 'charting', 2),
	],
	'klom' => [
		'greet' => s2('Klom Stonecutter', 'hi'),
		'help' => s2('Klom Stonecutter', 'help'),
		'worth' => s2('Klom Stonecutter', 'worth'),
		'devices' => s2('Klom Stonecutter', 'suspicious devices'),
		'status' => s2('Klom Stonecutter', 'status'),
		'statusGnomes' => brp('Klom Stonecutter', 'gnomes'),
		'statusDwarves' => brp('Klom Stonecutter', 'dwarves'),
		'statusScouts' => brp('Klom Stonecutter', 'scouts'),
		'homeFirst' => brp('Klom Stonecutter', 'home'),
		'home' => s2('Klom Stonecutter', 'home'),
		'homeYes' => ddEn('Klom Stonecutter', 'yes', 1),
		'homeDoneBonus' => ddEn('Klom Stonecutter', 'home', 2),
		'subterraneansFirst' => brp('Klom Stonecutter', 'subterraneans'),
		'subterraneans' => s2('Klom Stonecutter', 'subterraneans'),
		'subterraneansYes' => s2('Klom Stonecutter', 'yes'),
		'subterraneansDone' => ddEn('Klom Stonecutter', 'subterraneans', 2),
	],
	'lardoc' => [
		'greet' => s2('Lardoc Bashsmite', 'hi'),
		'work' => s2('Lardoc Bashsmite', 'work'),
		'worth' => s2('Lardoc Bashsmite', 'worth'),
		'devices' => s2('Lardoc Bashsmite', 'suspicious devices'),
		'status' => s2('Lardoc Bashsmite', 'status'),
		'statusGnomes' => brp('Lardoc Bashsmite', 'gnomes'),
		'statusDwarves' => brp('Lardoc Bashsmite', 'dwarves'),
		'statusScouts' => brp('Lardoc Bashsmite', 'scouts'),
		'growthFirst' => brp('Lardoc Bashsmite', 'growth'),
		'growth' => s2('Lardoc Bashsmite', 'growth'),
		'growthYes' => ddEn('Lardoc Bashsmite', 'yes', 1),
		'growthDone' => ddEn('Lardoc Bashsmite', 'growth', 2),
		'diremawsFirst' => brp('Lardoc Bashsmite', 'diremaws'),
		'diremaws' => s2('Lardoc Bashsmite', 'diremaws'),
		'diremawsYes' => brp('Lardoc Bashsmite', 'yes', 1),
	],
];
// (the marks below are Dangerous Depths' own: its file lists them, Bigfoot's Burden's does not)
$ddMarksFrom = count($oursMarks);
// the numbers the recordings hold: the device count, the points against the access's points
$ddLines['gnomus']['devicesCount'] = $fill($ddLines['gnomus']['devicesCount'], ['offer 1 suspicious devices' => 'offer %d suspicious devices'], 'Gnomus devices count');
foreach (['gnomus', 'klom', 'lardoc'] as $npc) {
	foreach (['statusGnomes', 'statusDwarves', 'statusScouts'] as $key) {
		$ddLines[$npc][$key] = $fill($ddLines[$npc][$key], ['(0/10)' => '(%d/%d)'], "$npc $key");
	}
	// the owner's marks: the faction words the status and device answers wait for
	$ddLines[$npc]['status'] = $mark($ddLines[$npc]['status'], ['gnomes', 'dwarves', 'scouts'], "$npc status");
	$ddLines[$npc][$npc === 'gnomus' ? 'worthy' : 'worth'] = $mark($ddLines[$npc][$npc === 'gnomus' ? 'worthy' : 'worth'], ['suspicious devices', 'status'], "$npc worth");
}
$ddLines['gnomus']['devicesCount'] = $mark($ddLines['gnomus']['devicesCount'], ['gnomes', 'dwarves', 'scouts'], 'Gnomus devices count');
$ddLines['klom']['help'] = $mark($ddLines['klom']['help'], ['subterraneans', 'home'], 'Klom help');
$ddLines['lardoc']['work'] = $mark($ddLines['lardoc']['work'], ['diremaws', 'growth'], 'Lardoc work');
$ddLines['gnomus']['help'] = $mark($ddLines['gnomus']['help'], ['ordnance', 'charting', 'measurements'], 'Gnomus help');
$ddLines['gnomus']['greet'] = $mark($ddLines['gnomus']['greet'], ['help', 'worthy'], 'Gnomus greet');
$ddLines['klom']['greet'] = $mark($ddLines['klom']['greet'], ['help', 'worth'], 'Klom greet');
$ddLines['lardoc']['greet'] = $mark($ddLines['lardoc']['greet'], ['work', 'worth'], 'Lardoc greet');
$ddMarks = array_slice($oursMarks, $ddMarksFrom);
array_splice($oursMarks, $ddMarksFrom);

// ---------------------------------------------------------------- the plain topics (N3)

$s2src = 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Kazordoon/%s; copy in deploy/n3/src/gnomes)';
// every topic of an NPC's s2ward file except the words the quest code answers (those are listed in ownWords below);
// $skip: words of the file that are quest steps or need a state (they stay out of the spec even if the code lacks them)
$plain = [
	'Xelvar' => ['file' => 'xelvar.lua', 'src' => 'Xelvar.txt', 'skip' => ['recruiting', 'join', 'trade', 'hi', 'bye'],
		// TibiaWiki's transcript page for the words it records (with CipSoft's marks)
		'tw' => ['adventures' => 'adventures', 'job' => 'adventures', 'partner' => 'partners', 'gnomes' => 'gnomes', 'help' => 'help'],
		'extraWords' => ['partner' => 'partners']],
	'Gnomerik' => ['file' => 'gnomerik.lua', 'src' => 'Gnomegate/Gnomerik.txt', 'skip' => ['hi', 'bye', 'recruitment', 'test', 'result']],
	'Gnominus' => ['file' => 'gnominus.lua', 'src' => 'Gnomegate/Gnominus.txt', 'skip' => ['hi', 'bye', 'tavern', 'beer', 'yes', 'no']],
	'Gnomespector' => ['file' => 'gnomespector.lua', 'src' => 'Gnomegate/Gnomespector.txt', 'skip' => ['hi', 'bye', 'recruit', 'apparatus']],
	'Gnomaticus' => ['file' => 'gnomaticus.lua', 'src' => 'Gnomegate/Gnomaticus.txt', 'skip' => ['hi', 'bye', 'shooting', 'report', 'yes']],
	'Gnomewart' => ['file' => 'gnomewart.lua', 'src' => 'Gnomegate/Gnomewart.txt', 'skip' => ['hi', 'bye', 'endurance', 'yes']],
	'Gnomelvis' => ['file' => 'gnomelvis.lua', 'src' => 'Gnomegate/Gnomelvis.txt', 'skip' => ['hi', 'bye', 'looking', 'musical', 'yes']],
	'Commander Stone' => ['file' => 'commander_stone.lua', 'src' => 'Gnomegate/Commander_Stone.txt', 'skip' => ['hi', 'bye', 'mission', 'rank', 'keeper', 'spark', 'extermination', 'digging', 'report'],
		'extraWords' => ['tokens' => 'token']],
	'Gnomeral' => ['file' => 'gnomeral.lua', 'src' => 'Gnomegate/Gnomeral.txt', 'skip' => ['hi', 'bye', 'matchmaker', 'repair', 'spore', 'grindstone', 'business', 'recruit']],
	'Gnomally' => ['file' => 'gnomally.lua', 'src' => 'Gnomegate/Gnomally.txt', 'skip' => ['hi', 'bye', 'equipment', 'minor', 'major', 'supply', 'muck', 'mission', 'lamp', 'backpack', 'addition to the soil guardian', 'addition to the crystal warlord', 'gill gugel', 'gill coat', 'gill legs', 'spellbook', 'prismatic helmet', 'prismatic armor', 'prismatic legs', 'prismatic boots', 'prismatic shield', 'soil guardian outfit', 'crystal warlord outfit', 'iron loadstone', 'glow wine', 'statues', 'randomword', 'gnomevil', 'deathstrike', 'abyssador', 'items', 'no', 'yes', 'relations', '5', 'crystal']],
	'Gnomission' => ['file' => 'gnomission.lua', 'src' => 'Gnomegate/Gnomission.txt', 'skip' => ['hi', 'bye', 'trade', 'warzones', 'missions', 'mission', 'heroes', 'hat', 'lash', 'snippet'],
		// his name line holds the job line's words: the job line's marks (TibiaWiki's) on them
		'marks' => ['name' => ['missions', 'trade', 'heroes', 'warzones']]],
];

// a word the NPC file answers outside the N3 block: its own code keeps it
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

$skipped = [];
// the plain topics of a group of NPCs: every s2ward topic but the skipped words and those the NPC's own code answers
$plainSpec = function (array $plain, string $libNote) use (&$skipped, $S2, $mark, $s2src): array {
	$npcs = [];
	foreach ($plain as $name => $cfg) {
		$own = ownWords($cfg['file']);
		$entry = ['name' => $name, 'file' => $cfg['file'], 'source' => sprintf($s2src, $cfg['src']) . ': the plain topics (P0-H1); its quest words are its quest code (' . $libNote . ')'];
		$farewell = null;
		$walkaway = null;
		foreach ($S2[$name] as [$keys, $text]) {
			if (in_array('bye', $keys, true)) {
				$farewell = $text;
			}
			if (in_array('(vanish)', $keys, true)) {
				$walkaway = $text;
			}
		}
		if ($farewell) {
			$entry['farewell'] = implode("\n", withMarks($name, $farewell));
		}
		if ($walkaway) {
			$entry['walkaway'] = implode("\n", withMarks($name, $walkaway));
		}
		$entry['keywords'] = [];
		$seen = [];
		foreach ($S2[$name] as [$keys, $text]) {
			$words = array_values(array_filter($keys, fn($k) => !in_array($k, $cfg['skip'], true) && $k !== ''));
			foreach ($words as $w) {
				if (isset($cfg['extraWords'][$w])) {
					$words[] = $cfg['extraWords'][$w];
				}
			}
			$words = array_values(array_unique(array_filter($words, fn($w) => !isset($seen[$w]))));
			if (!$words) {
				continue;
			}
			$keep = array_values(array_filter($words, fn($w) => !in_array(strtolower($w), $own, true)));
			foreach (array_diff($words, $keep) as $w) {
				$skipped[] = "$name: \"$w\" (its own code answers it)";
			}
			if (!$keep) {
				continue;
			}
			foreach ($keep as $w) {
				$seen[$w] = true;
			}
			$answer = withMarks($name, $text);
			if (isset($cfg['tw'][$keep[0]])) {
				$answer = xelvarEn($cfg['tw'][$keep[0]]);
			}
			if (isset($cfg['marks'][$keep[0]])) {
				$answer = $mark($answer, $cfg['marks'][$keep[0]], "$name {$keep[0]}");
			}
			$entry['keywords'][] = ['words' => $keep, 'text' => str_replace('Player', '|PLAYERNAME|', implode("\n", $answer))];
		}
		$npcs[] = $entry;
	}
	return $npcs;
};
$spec = ['city' => 'Bigfoots Burden', 'note' => 'Built by deploy/n3/p0h1_build.php from the sources in deploy/n3/src/gnomes (P0-H1, quest lane 1, 2026-10-14): the plain topics only; the quest steps are in the NPCs\' quest code (their lines in lib/quests/bigfoots_burden_lines.lua), tested by the batch\'s tests. Edit the build script, not this file.', 'npcs' => $plainSpec($plain, 'lib/quests/bigfoots_burden.lua, BigfootsBurdenLines')];

// the Gnome Deep Hub's task leaders (Dangerous Depths)
$plainDD = [
	'Gnomus' => ['file' => 'gnomus.lua', 'src' => 'Gnome_Deep_Hub/Gnomus.txt', 'skip' => ['hi', 'bye', 'help', 'missions', 'ordnance', 'measurements', 'charting', 'worthy', 'suspicious devices', 'status', 'yes', 'no']],
	'Klom Stonecutter' => ['file' => 'klom_stonecutter.lua', 'src' => 'Gnome_Deep_Hub/Klom_Stonecutter.txt', 'skip' => ['hi', 'bye', 'help', 'mission', 'home', 'subterraneans', 'worth', 'suspicious devices', 'status', 'yes', 'no', '(vanish)']],
	'Lardoc Bashsmite' => ['file' => 'lardoc_bashsmite.lua', 'src' => 'Gnome_Deep_Hub/Lardoc_Bashsmite.txt', 'skip' => ['hi', 'bye', 'work', 'mission', 'growth', 'diremaws', 'worth', 'suspicious devices', 'status', 'yes', 'no']],
];
$specDD = ['city' => 'Dangerous Depths', 'note' => 'Built by deploy/n3/p0h1_build.php from the sources in deploy/n3/src/gnomes (P0-H1, quest lane 1, 2026-10-14): the plain topics of the Gnome Deep Hub\'s three task leaders; the tasks are in their quest code (lines in lib/quests/dangerous_depths_lines.lua), tested by the batch\'s tests. Edit the build script, not this file.', 'npcs' => $plainSpec($plainDD, 'lib/quests/dangerous_depths.lua, DangerousDepthsLines')];
// ---------------------------------------------------------------- writing

function luaString(string $s): string
{
	return '"' . addcslashes($s, "\\\"\n") . '"';
}

$lua = "-- GENERATED by deploy/n3/p0h1_build.php from deploy/n3/src/gnomes/ (the sources' hashes: SOURCES.txt there).\n"
	. "-- Do not edit by hand: change the build script or its sources and run it again (--check proves the file is current).\n"
	. "-- LunarisOT (P0-H1): the gnome quests' NPC lines as CipSoft wrote them (s2ward's transcripts, TibiaWiki's spoiler and\n"
	. "-- transcript pages, TibiaWiki BR). |PLAYERNAME| stands for the player's name; %d for a number the code fills in.\n"
	. ($oursMarks ? "-- Highlights that are ours (the owner's rule: every word that continues the talk; the sources show it plain):\n--   " . implode("\n--   ", $oursMarks) . "\n" : '')
	. "BigfootsBurdenLines = {\n";
foreach ($lines as $npc => $keys) {
	$lua .= "\t$npc = {\n";
	foreach ($keys as $key => $text) {
		$parts = array_map(fn($l) => luaString(str_replace('Player', '|PLAYERNAME|', $l)), $text);
		$lua .= "\t\t$key = { " . implode(', ', $parts) . " },\n";
	}
	$lua .= "\t},\n";
}
$lua .= "}\n";
// the keyword highlights in the two specs (owner D108; playtest chat A, part A2): CipSoft's marks where TibiaWiki
// records the line, else the NPC's own words (tools/npc-audit/n3-marks-lib.php); n3-apply refuses a spec without them
require_once $repo . '/tools/npc-audit/n3-marks-lib.php';
[$spec, $markProblems] = n3m_mark_spec($spec, $repo);
[$specDD, $markProblemsDD] = n3m_mark_spec($specDD, $repo);
foreach (array_merge($markProblems, $markProblemsDD) as $mp) {
	fwrite(STDERR, "highlights: $mp\n");
}
$json = json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n";

$luaDD = "-- GENERATED by deploy/n3/p0h1_build.php from deploy/n3/src/gnomes/ (the sources' hashes: SOURCES.txt there).\n"
	. "-- Do not edit by hand: change the build script or its sources and run it again (--check proves the file is current).\n"
	. "-- LunarisOT (P0-H1): Dangerous Depths' task leaders as CipSoft wrote them: the first offers from TibiaWiki BR's NPC pages,\n"
	. "-- the later ones and Gnomus' open-task lines from CipSoft's transcripts (s2ward), the yes and the reports from\n"
	. "-- TibiaWiki's spoiler. |PLAYERNAME| stands for the player's name; %d for a number the code fills in.\n"
	. ($ddMarks ? "-- Highlights that are ours (the owner's rule: every word that continues the talk; the sources show it plain):\n--   " . implode("\n--   ", $ddMarks) . "\n" : '')
	. "DangerousDepthsLines = {\n";
foreach ($ddLines as $npc => $keys) {
	$luaDD .= "\t$npc = {\n";
	foreach ($keys as $key => $text) {
		$parts = array_map(fn($l) => luaString(str_replace('Player', '|PLAYERNAME|', $l)), $text);
		$luaDD .= "\t\t$key = { " . implode(', ', $parts) . " },\n";
	}
	$luaDD .= "\t},\n";
}
$luaDD .= "}\n";
$jsonDD = json_encode($specDD, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n";

$targets = [
	"$repo/server/data-otservbr-global/lib/quests/bigfoots_burden_lines.lua" => $lua,
	"$repo/deploy/server-overrides/data-otservbr-global/lib/quests/bigfoots_burden_lines.lua" => $lua,
	__DIR__ . '/bigfoots_burden.json' => $json,
	"$repo/server/data-otservbr-global/lib/quests/dangerous_depths_lines.lua" => $luaDD,
	"$repo/deploy/server-overrides/data-otservbr-global/lib/quests/dangerous_depths_lines.lua" => $luaDD,
	__DIR__ . '/dangerous_depths.json' => $jsonDD,
];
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
