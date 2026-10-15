<?php
// Builds deploy/n3/blue_valley.json (the Blue Valley NPCs' plain topics) from the transcripts in deploy/n3/src/blue_valley/
// (SOURCES.txt there), so no line is retyped. P0-B The Way of the Monk + Blue Valley (quest lane 2, 2026-10-05).
//   tools\php\php.exe deploy\n3\blue_valley_build.php            (writes deploy/n3/blue_valley.json)
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\blue_valley.json
// Per NPC: "topics" maps a transcript keyword (as it stands after "Player: ") to the whole words that ask for it.
// Not here, on purpose:
// - the quest words: Enpa-Deia Pema's "pilgrimage", "healing" and "equipment" (the trade window) are her file's code
//   (lib/quests/the_way_of_the_monk.lua); an N3 keyword would answer first (keywords are matched before the callback);
// - the greetings: every file keeps its own (Dajcho greets monks and others apart; the others keep the transcript's
//   words with our {keyword} marks), and the farewells (Dajcho's "Save passage" stays "Safe passage", see the truth sheet);
// - Ambassador Manop (his topics are already the transcript's words, the rest is quest code), Dahr-Enpa Rahng (he
//   answers monks only: his file's code), Chesa and Saih (no transcript anywhere).
declare(strict_types=1);

$dir = __DIR__ . '/src/blue_valley';

// transcript -> [ [keywords...], [answer lines...] ] in file order: only the lines `speaker` says, only in its own
// section ("## <speaker> | ..." headings)
function exchanges(string $file, string $speaker): array
{
	$out = [];
	$cur = null;
	$inSection = false;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = rtrim($line);
		if (str_starts_with($line, '## ')) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = null;
			$inSection = str_starts_with($line, '## ' . $speaker . ' |');
			continue;
		}
		if (!$inSection) {
			continue;
		}
		if (preg_match('/^Player:\s*(.*)$/i', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [array_map(fn($k) => strtolower(trim($k)), explode('/', $m[1])), []];
		} elseif ($cur && str_starts_with($line, $speaker . ':')) {
			$cur[1][] = trim(substr($line, strlen($speaker) + 1));
		}
	}
	if ($cur && $cur[1]) {
		$out[] = $cur;
	}
	return $out;
}

// the answer to a transcript keyword (its first occurrence), message parts joined by line breaks as n3-apply wants
function answer(array $ex, string $keyword, string $file): string
{
	foreach ($ex as [$keys, $lines]) {
		if (in_array(strtolower($keyword), $keys, true) && $lines) {
			return implode("\n", $lines);
		}
	}
	fwrite(STDERR, "no answer to \"$keyword\" in $file\n");
	exit(1);
}

$file = "$dir/br_transcripts.txt";
$npcs = [
	[
		'name' => 'Enpa-Deia Pema',
		'speaker' => 'Enpa-Deia Pema',
		'topics' => [
			// (longer words first: "blue valley" before "valley", "enpa-deia" before "enpa")
			'Blue Valley' => ['blue valley'],
			'valley' => ['valley'],
			'name' => ['name'],
			'job' => ['job'],
			'Enpa-Deia' => ['enpa-deia'],
			'Enpa' => ['enpa'],
			'Kan' => ['kan'],
			'Three-Fold Path' => ['three-fold path'],
			'King' => ['king'],
			'Queen' => ['queen'],
		],
		'source' => 'TibiaWiki BR "Enpa-Deia Pema" (revid 435644; copy in deploy/n3/src/blue_valley); "pilgrimage", "healing" and "equipment" are the quest code above (P0-B)',
	],
	[
		'name' => 'Enpa Rudra',
		'speaker' => 'Enpa Rudra',
		'topics' => [
			'Seek' => ['seek'],
			'Three-Fold Path' => ['three-fold path'],
			'King' => ['king'],
			'Hierarchies' => ['hierarchies'],
			'Legacy' => ['legacy'],
			'Enpa-Deia' => ['enpa-deia'],
			'Sempi-Enpa' => ['sempi-enpa'],
			'Yng' => ['yng'],
			'Dhar-Enpa' => ['dhar-enpa'],
		],
		'source' => 'TibiaWiki BR "Enpa Rudra" (revid 424117, 2025-04-20; copy in deploy/n3/src/blue_valley); his spells, promotion, name and job stay as written in the file (P0-B)',
	],
	[
		'name' => 'Bodh The Kan',
		'speaker' => 'Bodh the Kan',
		'topics' => [
			'Name' => ['name'],
			'Job' => ['job', 'kan'],
			'Enpa-Deia' => ['enpa-deia', 'enpa'],
			'rice' => ['rice', 'zao'],
			'Blue valley' => ['blue valley'],
			'King' => ['king'],
		],
		// "Gardens": a question, its "yes" answer only right after it
		'question' => ['Gardens' => [['gardens', 'garden'], 'Yes']],
		'source' => 'TibiaWiki BR "Bodh the Kan" (revid 433462; copy in deploy/n3/src/blue_valley) (P0-B)',
	],
	[
		'name' => 'Dajcho The Monk',
		'speaker' => 'Dajcho the Monk',
		'topics' => [
			'name' => ['name'],
			'Blue valley' => ['blue valley'],
			'job' => ['job'],
			'Pilgrimage' => ['pilgrimage', 'three-fold path'],
			'Experiences' => ['experiences'],
			'Enpa-Deia' => ['enpa-deia', 'pema'],
			'King' => ['king'],
			'shrines' => ['shrines', 'shrine'],
		],
		'source' => 'TibiaWiki BR "Dajcho the Monk" (revid 433458; copy in deploy/n3/src/blue_valley); his greeting (monks and others) is the file\'s (P0-B)',
	],
];

$spec = [
	'city' => 'Blue Valley',
	'note' => 'Built by deploy/n3/blue_valley_build.php from the transcripts in deploy/n3/src/blue_valley (P0-B, quest lane 2, 2026-10-05): the plain topics only; The Way of the Monk\'s quest words are in lib/quests/the_way_of_the_monk.lua and the NPC files, tested by deploy/tests/wotm_*.lua. Edit the build script, not this file.',
	'npcs' => [],
];
foreach ($npcs as $cfg) {
	$ex = exchanges($file, $cfg['speaker']);
	if (!$ex) {
		fwrite(STDERR, "no section for {$cfg['speaker']} in $file\n");
		exit(1);
	}
	$entry = ['name' => $cfg['name'], 'source' => $cfg['source'], 'keywords' => []];
	foreach ($cfg['topics'] as $key => $words) {
		$entry['keywords'][] = ['words' => $words, 'text' => answer($ex, $key, $file)];
	}
	foreach ($cfg['question'] ?? [] as $key => [$words, $yesKey]) {
		$entry['keywords'][] = [
			'words' => $words,
			'text' => answer($ex, $key, $file),
			'children' => [['words' => ['yes'], 'text' => answer($ex, $yesKey, $file)]],
		];
	}
	$spec['npcs'][] = $entry;
}
// the keyword highlights (owner D108; playtest chat A, part A2): CipSoft's marks where TibiaWiki records the line, else
// the NPC's own words (tools/npc-audit/n3-marks-lib.php); n3-apply refuses a spec without them
require_once dirname(__DIR__, 2) . '/tools/npc-audit/n3-marks-lib.php';
[$spec, $markProblems] = n3m_mark_spec($spec, dirname(__DIR__, 2));
foreach ($markProblems as $mp) {
	fwrite(STDERR, "highlights: $mp\n");
}
$json = json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n";
file_put_contents(__DIR__ . '/blue_valley.json', $json);
echo 'written deploy/n3/blue_valley.json: ' . count($spec['npcs']) . " NPCs\n";
