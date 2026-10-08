<?php
// Builds the N3 spec of batch P0-G (Roshamuul repair; quest lane 1, 2026-10-07): the plain topics of Lower Roshamuul's
// camp (Sandomo, Mortis, Maun, Gederas) from CipSoft's transcripts in deploy/n3/src/roshamuul/ (SOURCES.txt there), so
// no line is retyped. Same rules as deploy/n3/p0d_build.php:
//   tools\php\php.exe deploy\n3\p0g_build.php                 (writes deploy/n3/roshamuul_camp.json)
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\roshamuul_camp.json
// Per NPC: "topics" maps a transcript keyword (as it stands after "Player: ", split at "/" and ",") to the whole words
// that ask for it; "br" topics come from TibiaWiki BR's newer recording (Sandomo_BR.txt: "mortar" with "a pick or
// similar tool", "wall" after the breach: our island is open from day one, owner D-RS2). Quest words (Sandomo's
// gratitude, repairs, books, trade and record; Maun's trade words, which open his filtered trade windows) are NOT here:
// each NPC's quest code answers them, and an N3 keyword would answer first. A word the NPC file already answers outside
// the N3 block is left to it (listed when the script runs).
declare(strict_types=1);

// transcript -> [ [keywords...], [answer lines...] ] in file order (only the lines `speaker` says). The speaker's
// greeting said again outside a greeting starts a new talk: a recording's second talk without its "Player: hi"
// (TibiaWiki BR's two Sandomo transcripts; the greeting was the mortar answer's last message)
function exchanges(string $file, string $speaker): array
{
	$out = [];
	$cur = null;
	$greeting = null;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = rtrim($line);
		if (preg_match('/^(?:\d+:\d+\s+)?Player:\s*(.*)$/i', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [array_map(fn($k) => strtolower(trim($k)), preg_split('#[/,]#', $m[1])), []];
		} elseif ($cur && stripos($line, $speaker . ':') === 0) {
			$text = trim(substr($line, strlen($speaker) + 1));
			$greetingTalk = (bool)array_intersect($cur[0], ['hi', 'hello']);
			if ($greeting !== null && $text === $greeting && !$greetingTalk) {
				if ($cur[1]) {
					$out[] = $cur;
				}
				$cur = [['hi'], [$text]];
				continue;
			}
			if ($greeting === null && $greetingTalk) {
				$greeting = $text;
			}
			$cur[1][] = $text;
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
			return str_replace('Player', '|PLAYERNAME|', implode("\n", $lines));
		}
	}
	fwrite(STDERR, "no answer to \"$keyword\" in $file\n");
	exit(1);
}

$src = 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Roshamuul/Lower_Roshamuul/%s.txt; copy in deploy/n3/src/roshamuul)';
$npcs = [
	'Sandomo' => [
		'greet' => 'hi',
		'farewell' => 'bye',
		'topics' => [
			'mission' => ['mission', 'command'],
			'bridge' => ['bridge', 'traverse'],
			'bucket' => ['bucket', 'supplies'],
			'maun' => ['maun'],
			'monster' => ['monster', 'monsters', 'critters'],
			'surroundings' => ['surroundings'],
			'job' => ['job'],
			'inquisition' => ['inquisition'],
			'henricus' => ['henricus'],
			'roshamuul' => ['roshamuul'],
			'prospect' => ['prospect'],
			'demonic' => ['demonic', 'demon', 'demons'],
			'gold' => ['gold'],
			'cluster' => ['cluster'],
			'frazzlemaws' => ['frazzlemaw', 'frazzlemaws'],
			'guzzlemaw' => ['guzzlemaw', 'guzzlemaws'],
			'overmaw' => ['overmaw'],
			'sight of surrender' => ['sight of surrender', 'sights of surrender'],
			'silencer' => ['silencer', 'silencers'],
			'shock head' => ['shock head', 'shock heads'],
			'morax' => ['morax'],
		],
		'br' => ['mortar' => ['mortar'], 'wall' => ['wall']],
		'source' => sprintf($src, 'Sandomo') . ' and TibiaWiki BR\'s "Roshamuul Quest" (2025-07-23: "mortar", "wall" after the breach; copy Sandomo_BR.txt): his plain topics (P0-G); gratitude, repairs, books, trade and record stay in his quest code',
	],
	'Mortis' => [
		'greet' => 'hi',
		'farewell' => 'bye',
		'topics' => [
			'inquisition' => ['inquisition'],
			'henricus' => ['henricus'],
			'isle' => ['isle'],
			'demonic' => ['demonic'],
			'bridge' => ['bridge'],
			'mortar' => ['mortar', 'chalk', 'gravel'],
			'troughs' => ['troughs', 'trough'],
			'bucket' => ['bucket'],
			'pay' => ['pay'],
			'gods' => ['gods'],
			'dream' => ['dream'],
		],
		'source' => sprintf($src, 'Mortis') . ': all his lines (P0-G; N3 batch 15 missed the transcript folder\'s sub-folders)',
	],
	'Maun' => [
		'greet' => 'hi',
		'farewell' => 'bye',
		'topics' => [
			'roshamuul' => ['roshamuul'],
			'isles' => ['isles', 'isle'],
			'bucket' => ['bucket'],
			'gods' => ['gods'],
			'book' => ['book'],
			'demon' => ['demon'],
			'dream' => ['dream'],
			'nightmare' => ['nightmare'],
			'henricus' => ['henricus'],
			'inquisition' => ['inquisition'],
		],
		'source' => sprintf($src, 'Maun') . ': his plain topics (P0-G); trade, supplies, ammunition and runes open his trade windows (his quest code)',
	],
	'Gederas' => [
		'greet' => 'hi',
		'farewell' => 'bye',
		'topics' => [
			'roshamuul' => ['roshamuul'],
			'henricus' => ['henricus'],
			'inquisition' => ['inquisition'],
			'studies' => ['studies'],
			'yalahari' => ['yalahari'],
			'research' => ['research'],
			'demons' => ['demons', 'demon'],
			'gods' => ['gods'],
			'book' => ['book'],
			'dreams' => ['dreams', 'dream'],
			'isle' => ['isle'],
			'nightmare' => ['nightmare'],
		],
		'source' => sprintf($src, 'Gederas') . ': all his lines (P0-G; N3 batch 15 missed the transcript folder\'s sub-folders)',
	],
];

// a word the NPC file already answers outside the N3 block (an addKeyword or a MsgContains with that word): its own
// code keeps it (quest and trade code must not be shadowed)
function ownWords(string $file): array
{
	$base = __DIR__ . '/../../deploy/server-overrides/data-otservbr-global/npc/';
	if (!is_file($base . $file)) {
		$base = __DIR__ . '/../../server/data-otservbr-global/npc/';
	}
	$src = preg_replace('/-- N3 BEGIN.*?-- N3 END/s', '', (string)@file_get_contents($base . $file));
	preg_match_all('/(?:addKeyword\(\s*\{|MsgContains\([^,]+,)\s*"([^"]+)"/', $src, $m);
	preg_match_all('/addKeyword\(\s*\{\s*((?:"[^"]+",?\s*)+)/', $src, $m2);
	$words = array_map('strtolower', $m[1]);
	foreach ($m2[1] as $list) {
		preg_match_all('/"([^"]+)"/', $list, $w);
		$words = array_merge($words, array_map('strtolower', $w[1]));
	}
	return array_unique($words);
}

// a word inside one of the NPC's own phrases: an N3 keyword would answer that phrase first, so its own code keeps it
function insideOwn(string $word, array $own): bool
{
	foreach ($own as $phrase) {
		if ($phrase !== $word && preg_match('/(^|[^a-z])' . preg_quote($word, '/') . '([^a-z]|$)/', $phrase)) {
			return true;
		}
	}
	return false;
}

$spec = [
	'city' => 'Roshamuul camp',
	'note' => 'Built by deploy/n3/p0g_build.php from CipSoft\'s transcripts in deploy/n3/src/roshamuul (P0-G, quest lane 1, 2026-10-07): the plain topics only; the quest steps and the trades are in each NPC\'s quest code, tested by the batch\'s quest tests. Edit the build script, not this file.',
	'npcs' => [],
];
$skipped = [];
foreach ($npcs as $name => $cfg) {
	$path = __DIR__ . "/src/roshamuul/$name.txt";
	$file = strtolower($name) . '.lua';
	$own = ownWords($file);
	$ex = exchanges($path, $name);
	$entry = ['name' => $name, 'file' => $file, 'source' => $cfg['source'], 'greet' => answer($ex, $cfg['greet'], $path), 'farewell' => answer($ex, $cfg['farewell'], $path), 'keywords' => []];
	$sources = [[$cfg['topics'], $ex, $path]];
	if (!empty($cfg['br'])) {
		$brPath = __DIR__ . "/src/roshamuul/{$name}_BR.txt";
		$sources[] = [$cfg['br'], exchanges($brPath, $name), $brPath];
	}
	foreach ($sources as [$topics, $exs, $p]) {
		foreach ($topics as $key => $words) {
			$keep = array_values(array_filter($words, fn($w) => !in_array(strtolower($w), $own, true) && !insideOwn(strtolower($w), $own)));
			foreach (array_diff($words, $keep) as $w) {
				$skipped[] = "$name: \"$w\" (its own code answers it)";
			}
			if ($keep) {
				$entry['keywords'][] = ['words' => $keep, 'text' => answer($exs, (string)$key, $p)];
			}
		}
	}
	$spec['npcs'][] = $entry;
}

$json = json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n";
file_put_contents(__DIR__ . '/roshamuul_camp.json', $json);
echo 'written deploy/n3/roshamuul_camp.json: ' . count($spec['npcs']) . " NPCs\n";
foreach ($skipped as $s) {
	echo "  kept by the NPC's code: $s\n";
}
