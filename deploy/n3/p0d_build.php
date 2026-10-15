<?php
// Builds the N3 specs of batch P0-D (Travel and access gates II: The Explorer Society, The Shattered Isles, the Barbarian
// Test; quest lane 1, 2026-10-07): the quest NPCs' plain topics, from CipSoft's transcripts in deploy/n3/src/<group
// folder>/ (SOURCES.txt there), so no line is retyped. Same rules as deploy/n3/p0c1_build.php:
//   tools\php\php.exe deploy\n3\p0d_build.php explorer   (writes deploy/n3/explorer_society.json)
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\explorer_society.json
// Per NPC: "topics" maps a transcript keyword (as it stands after "Player: ") to the whole words that ask for it;
// "children" gives a topic's yes/no answers: [ word => [transcript keyword, its occurrence in the file (1 = first)] ];
// "from" names another NPC's transcript (Mortimer has none: Angus's lines name no base of their own).
// Quest words (missions, ranks, joining, the trades and buy questions) are NOT here: each NPC's quest code answers them,
// and an N3 keyword would answer first. A word the NPC file already answers outside the N3 block is left to it (listed
// when the script runs). The NPC files are read from deploy/server-overrides (this batch edits them there first).
declare(strict_types=1);

// transcript -> [ [keywords...], [answer lines...] ] in file order (only the lines `speaker` says)
function exchanges(string $file, string $speaker): array
{
	$out = [];
	$cur = null;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = rtrim($line);
		if (preg_match('/^(?:\d+:\d+\s+)?Player:\s*(.*)$/i', $line, $m)) {
			if ($cur && $cur[1]) {
				$out[] = $cur;
			}
			$cur = [array_map(fn($k) => strtolower(trim($k)), explode('/', $m[1])), []];
		} elseif ($cur && stripos($line, $speaker . ':') === 0) {
			$cur[1][] = trim(substr($line, strlen($speaker) + 1));
		}
	}
	if ($cur && $cur[1]) {
		$out[] = $cur;
	}
	return $out;
}

// the answer to a transcript keyword (its n-th occurrence), message parts joined by line breaks as n3-apply wants
function answer(array $ex, string $keyword, string $file, int $occurrence = 1): string
{
	$seen = 0;
	foreach ($ex as [$keys, $lines]) {
		if (in_array(strtolower($keyword), $keys, true) && $lines && ++$seen === $occurrence) {
			$text = implode("\n", $lines);
			$text = str_replace('Player', '|PLAYERNAME|', $text);
			// a clock time in the recording -> the NPC library's |TIME|
			return preg_replace('/\b\d{1,2}:\d{2} ?(?:am|pm)\b/i', '|TIME|', $text);
		}
	}
	fwrite(STDERR, "no answer to \"$keyword\" (#$occurrence) in $file\n");
	exit(1);
}

$groups = [
	'explorer' => [
		'city' => 'Explorer Society', 'spec' => 'explorer_society', 'src' => 'explorer_society',
		'npcs' => [
			'Angus' => [
				'name' => 'Angus',
				'topics' => ['job' => ['job'], 'explorer society' => ['explorer society'], 'base' => ['base']],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Port_Hope/Angus.txt; copy in deploy/n3/src/explorer_society): his plain topics (P0-D); the joining, the missions, the portals and the buy-back topics stay in lib/quests/the_explorer_society.lua',
			],
			'Mortimer' => [
				'name' => 'Mortimer', 'from' => 'Angus',
				'topics' => ['job' => ['job'], 'explorer society' => ['explorer society'], 'base' => ['base']],
				'source' => 'CipSoft transcript of Angus (github.com/s2ward/tibia, data/npcs/text/Port_Hope/Angus.txt; copy in deploy/n3/src/explorer_society): Mortimer has none, and these lines name no base of their own (P0-D); his quest topics are in lib/quests/the_explorer_society.lua',
			],
			'Lurik' => [
				'name' => 'Lurik',
				'topics' => [
					'how are you' => ['how are you'], 'name' => ['name'], 'job' => ['job'], 'news' => ['news'], 'rumours' => ['rumours', 'rumors'],
					'city' => ['city'], 'explorer society' => ['explorer society', "explorer's society"], 'remote' => ['remote'],
					'honourary' => ['honourary', 'honorary'], 'barbarian' => ['barbarian'], 'barbarian test' => ['barbarian test'],
					'santa claus' => ['santa claus'], 'ice dragons' => ['ice dragons', 'ice dragon'], 'yeti' => ['yeti', 'yetis'],
					'chakoya' => ['chakoya', 'chakoyas'], 'elf' => ['elf', 'elves'], 'dwarf' => ['dwarf', 'dwarfs', 'dwarves'],
					'monster' => ['monster', 'monsters'], 'enemies' => ['enemies', 'enemy'], 'thais' => ['thais'], 'carlin' => ['carlin'],
					'venore' => ['venore'], 'port hope' => ['port hope', 'edron'], 'camps' => ['camps', 'camp'], 'nibelor' => ['nibelor'],
					'people' => ['people'], 'leader' => ['leader', 'jarl'], 'king' => ['king', 'queen'], 'druids' => ['druids', 'shamans', 'druid', 'shaman'],
					'cult' => ['cult'], 'mines' => ['mines'], 'chyll' => ['chyll'], 'years of the serpents' => ['years of the serpents', 'years of serpents'],
					'gods' => ['gods', 'god'], 'zathroth' => ['zathroth'], 'uman' => ['uman'], 'banor' => ['banor'], 'ferumbras' => ['ferumbras'],
					'excalibug' => ['excalibug'], 'everspring' => ['everspring'], 'raiders' => ['raiders', 'raider'], 'sell' => ['sell'],
				],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Svargrond/Lurik.txt; copy in deploy/n3/src/explorer_society): his plain topics (P0-D); the missions, "join", "rank", "badge" and the pearls stay in his quest code (lib/quests/the_explorer_society.lua, The Ice Islands Quest)',
			],
			'Berenice' => [
				'name' => 'Berenice',
				'topics' => [
					'job' => ['job'], 'base' => ['base'], 'explorer society' => ['explorer society'], 'liberty bay' => ['liberty bay'],
					'outpost' => ['outpost', 'governor'], 'researches' => ['researches', 'research'], 'cult' => ['cult'],
					'pirate' => ['pirate', 'pirates'], 'quara' => ['quara'], 'sugar' => ['sugar'], 'rum' => ['rum'],
					'plantation' => ['plantation', 'plantations'], 'venore' => ['venore'], 'thais' => ['thais'], 'king' => ['king'],
					'djinn' => ['djinn', 'djinns'], 'ferumbras' => ['ferumbras'], 'wyrmslicer' => ['wyrmslicer'], 'charlotta' => ['charlotta'],
					'chondur' => ['chondur'], 'eleonore' => ['eleonore'], 'voodoo' => ['voodoo'], 'loveless' => ['loveless', 'theodore'],
					'raymond striker' => ['raymond striker', 'striker'],
				],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Liberty_Bay/Berenice.txt; copy in deploy/n3/src/explorer_society): her plain topics (P0-D); Calassa, the mission, "join", "rank" and the trade stay in her quest code',
			],
			'Uzgod' => [
				'name' => 'Uzgod',
				'topics' => [
					'weapon' => ['weapon', 'weapons'], 'name' => ['name'], 'job' => ['job'], 'mines' => ['mines'], 'time' => ['time'],
					'monster' => ['monster', 'monsters'], 'excalibug' => ['excalibug'], 'dungeon' => ['dungeon'], 'poem' => ['poem'],
					'prison' => ['prison', 'prison isle'], 'armor' => ['armor', 'shield', 'helmet', 'legs'],
					'equipment' => ['equipment', 'ware', 'wares', 'buy', 'sell', 'offer'],
					'ammunition' => ['ammunition', 'bolt', 'bolts', 'arrow', 'arrows', 'distance'],
					'bow' => ['bow'], 'crossbow' => ['crossbow'], 'help' => ['help'], 'thanks' => ['thanks', 'thank you'],
				],
				'children' => ['excalibug' => ['yes' => ['yes', 3], 'no' => ['no', 2]]],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Kazordoon/Uzgod.txt; copy in deploy/n3/src/explorer_society): his plain topics (P0-D); the pickaxe, the brooch, the crimson sword and the obsidian knife stay in his quest code',
			],
		],
	],
];

$groups['barbarian'] = [
	'city' => 'Barbarian Test', 'spec' => 'barbarian_test', 'src' => 'barbarian_test',
	'npcs' => [
		'Sven' => [
			'name' => 'Sven',
			'topics' => [
				'army' => ['army', 'guard'], 'banor' => ['banor'], 'bonelord' => ['bonelord', 'bonelords'], 'bones' => ['how are you', 'bones'],
				'camps' => ['camps', 'camp'], 'carlin' => ['carlin'], 'chakoya' => ['chakoya', 'chakoyas'], 'chyll' => ['chyll'], 'city' => ['city'],
				'cult' => ['cult'], 'druid' => ['druid', 'shaman', 'druids', 'shamans'], 'dwarfs' => ['dwarfs', 'dwarf', 'dwarves'], 'elf' => ['elf', 'elves'],
				'enemy' => ['enemy', 'enemies'], 'everspring' => ['everspring'], 'excalibug' => ['excalibug'], 'ferumbras' => ['ferumbras'],
				'god' => ['god', 'gods'], 'here' => ['here', 'job'], 'ice dragons' => ['ice dragons', 'ice dragon'], 'jarl' => ['jarl', 'leader'],
				'king' => ['king', 'queen'], 'mines' => ['mines'], 'monster' => ['monster', 'monsters'], 'mother' => ['mother'], 'name' => ['name'],
				'news' => ['news'], 'nibelor' => ['nibelor'], 'people' => ['people'], 'port hope' => ['port hope', 'edron'], 'raiders' => ['raiders', 'raider'],
				'rumours' => ['rumours', 'rumors'], 'santa claus' => ['santa claus'], 'sell' => ['sell'], 'thais' => ['thais'], 'uman' => ['uman'],
				'venore' => ['venore'], 'years of serpents' => ['years of serpents', 'years of the serpents'], 'yeti' => ['yeti', 'yetis'],
			],
			'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Svargrond/Sven.txt; copy in deploy/n3/src/barbarian_test): his plain topics (P0-D); the barbarian test, "join", the huskies and "barbarian" stay in his quest code',
		],
	],
];

// The Shattered Isles: every plain topic of the transcript ('auto'), less the words in 'deny' (quest steps, travel, the
// trade window's words, words whose answer depends on the quest: their NPC's code answers them) and any line marked with
// a place or a state in brackets. Jack Fate (one transcript for his two ships), Klaus (the Treasure Hunt and his dice),
// Sandra, Zoltan, Karl and Eremo are not here.
$trade = ['trade', 'offer', 'buy', 'sell', 'goods', 'equipment', 'stuff', 'ware', 'wares'];
$si = fn(string $name, string $file, string $src, array $deny) => [
	'name' => $name, 'speaker' => $name, 'from' => $src, 'file' => $file, 'auto' => true, 'deny' => array_merge($deny, $trade),
	'source' => "CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/.../$src.txt; copy in deploy/n3/src/shattered_isles): the plain topics (P0-D); the quest's words stay in the NPC's quest code (lib/quests/the_shattered_isles.lua)",
];
$groups['shattered'] = [
	'city' => 'The Shattered Isles', 'spec' => 'shattered_isles', 'src' => 'shattered_isles',
	'npcs' => [
		'Eleonore' => $si('Eleonore', 'eleonore.lua', 'Eleonore', ['errand', 'peg leg', 'ring', 'mermaid', 'striker']),
		'Captain Waverider' => $si('Captain Waverider', 'captain_waverider.lua', 'Captain_Waverider', ['meriana', 'peg leg', 'passage']),
		'Raymond Striker' => $si('Raymond Striker', 'raymond_striker.lua', 'Raymond_Striker', ['outfit', 'eleonore', 'mermaid', 'marina', 'task', 'pirate']),
		'Ocelus' => $si('Ocelus', 'ocelus.lua', 'Ocelus', ['eleonore', 'raymond striker', 'mermaid', 'marina', 'date']),
		'Chondur' => $si('Chondur', 'chondur.lua', 'Chondur', ['counterspell', 'ritual', 'mission', 'stake', 'outfit', 'addon', 'task', 'mandrake', 'doll', 'no', 'barrier', 'energy', 'banana', 'tribal mask']),
		'Ariella' => $si('Ariella', 'ariella.lua', 'Ariella', ['mission', 'addon', 'outfit', 'hat', 'task']),
		'Duncan' => $si('Duncan', 'duncan.lua', 'Duncan', ['mission', 'addon', 'outfit', 'sabre', 'task']),
		'Vulturenose' => $si('Vulturenose', 'vulturenose.lua', 'Vulturenose', ['enter']),
		'Charlotta' => $si('Charlotta', 'charlotta.lua', 'Charlotta', ['spell', 'light healing', 'errand', 'gold']),
		'Morgan' => $si('Morgan', 'morgan.lua', 'Morgan', ['mission', 'addon', 'outfit', 'crude iron', 'royal steel', 'firebird', 'weapon', 'forge', 'knight', 'warrior', 'iron ore']),
		'Sebastian' => $si('Sebastian', 'sebastian.lua', 'Sebastian', ['passage', 'go', 'transport', 'destination', 'liberty bay', 'nargor', 'meriana']),
	],
];

$group = $argv[1] ?? '';
if (!isset($groups[$group])) {
	fwrite(STDERR, "usage: php p0d_build.php " . implode('|', array_keys($groups)) . "\n");
	exit(2);
}

// a word the NPC file already answers outside the N3 block (an addKeyword or a MsgContains with that word): its own
// code keeps it (quest, shop and trade code must not be shadowed)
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

$spec = [
	'city' => $groups[$group]['city'],
	'note' => "Built by deploy/n3/p0d_build.php $group from CipSoft's transcripts in deploy/n3/src/{$groups[$group]['src']} (P0-D, quest lane 1, 2026-10-07): the plain topics only; the quest steps and the trades are in each NPC's quest code, tested by the batch's quest tests. Edit the build script, not this file.",
	'npcs' => [],
];
$skipped = [];
// a word inside one of the NPC's own phrases ("voodoo" in "dworc voodoo doll"): an N3 keyword would answer that phrase
// first (keywords answer before the NPC's code), so its own code keeps it
function insideOwn(string $word, array $own): bool
{
	foreach ($own as $phrase) {
		if ($phrase !== $word && preg_match('/(^|[^a-z])' . preg_quote($word, '/') . '([^a-z]|$)/', $phrase)) {
			return true;
		}
	}
	return false;
}

foreach ($groups[$group]['npcs'] as $base => $cfg) {
	$from = $cfg['from'] ?? $base;
	$path = __DIR__ . "/src/{$groups[$group]['src']}/$from.txt";
	$file = $cfg['file'] ?? (strtolower(str_replace(' ', '_', $cfg['name'])) . '.lua');
	$own = ownWords($file);
	$ex = exchanges($path, $cfg['speaker'] ?? $from);
	if (!empty($cfg['auto'])) {
		// every exchange of the transcript, first answer per keyword, less the denied words and bracketed lines
		$cfg['topics'] = [];
		$taken = [];
		foreach ($ex as [$keys, $lines]) {
			if (preg_grep('/[()]/', $keys)) {
				continue;
			}
			$words = array_values(array_filter($keys, fn($k) => $k !== '' && !in_array($k, $cfg['deny'], true) && !in_array($k, ['hi', 'hello', 'bye', 'farewell'], true) && !isset($taken[$k])));
			if (!$words) {
				continue;
			}
			foreach ($words as $w) {
				$taken[$w] = true;
			}
			$cfg['topics'][$words[0]] = $words;
		}
	}
	$entry = ['name' => $cfg['name'], 'file' => $file, 'source' => $cfg['source'], 'keywords' => []];
	foreach ($cfg['topics'] as $key => $words) {
		$keep = array_values(array_filter($words, fn($w) => !in_array(strtolower($w), $own, true) && !insideOwn(strtolower($w), $own)));
		foreach (array_diff($words, $keep) as $w) {
			$skipped[] = "{$cfg['name']}: \"$w\" (its own code answers it)";
		}
		if (!$keep) {
			continue;
		}
		$kw = ['words' => $keep, 'text' => answer($ex, (string)$key, $path)];
		foreach ($cfg['children'][$key] ?? [] as $childWord => [$childKey, $nth]) {
			$kw['children'][] = ['words' => [$childWord], 'text' => answer($ex, $childKey, $path, $nth)];
		}
		$entry['keywords'][] = $kw;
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
file_put_contents(__DIR__ . "/{$groups[$group]['spec']}.json", $json);
echo "written deploy/n3/{$groups[$group]['spec']}.json: " . count($spec['npcs']) . " NPCs\n";
foreach ($skipped as $s) {
	echo "  kept by the NPC's code: $s\n";
}
