<?php
// Builds deploy/n3/dawnport.json (the Dawnport NPCs' plain topics) from CipSoft's transcripts in deploy/n3/src/dawnport/
// (SOURCES.txt there), so no line is retyped. P0-A2 Dawnport start (quest lane 1, 2026-10-05).
//   tools\php\php.exe deploy\n3\dawnport_build.php            (writes deploy/n3/dawnport.json)
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\dawnport.json
// Per NPC: "topics" maps a transcript keyword (as it stands after "Player: ") to the whole words that ask for it (CipSoft
// matches the start of a word: "adventur" answers "adventurer"; our N3 keywords are whole words, so each form is listed).
// Quest words (the steps and the answers that depend on the player) are NOT here: the NPC file's quest code answers them,
// and an N3 keyword would answer first (keywords are matched before the message callback).
declare(strict_types=1);

$dir = __DIR__ . '/src/dawnport';

// transcript -> [ [keywords...], [answer lines...] ] in file order: only the lines `speaker` says (quest-steps.txt holds
// several NPCs); "## ..." lines are headings
function exchanges(string $file, string $speaker): array
{
	$out = [];
	$cur = null;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = rtrim($line);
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

$npcs = [
	'Mr_Morris' => [
		'name' => 'Mr Morris',
		'topics' => [
			'adventur' => ['adventure', 'adventures', 'adventurer', 'adventurers'],
			'guild' => ['guild'],
			'stone' => ['stone'],
			'Coltrayne' => ['coltrayne'],
			'dawnport' => ['dawnport'],
			'archeo' => ['archeology', 'archeological', 'archaeology', 'archaeological'],
			'cult' => ['cult', 'cults'],
			'Garamond' => ['garamond'],
			'Hamish' => ['hamish'],
			'Inigo' => ['inigo'],
			'job' => ['job'],
			'Menesto' => ['menesto'],
			'mission' => ['mission', 'missions', 'quest', 'quests'],
			'fetch' => ['fetch'],
			'kill' => ['kill'],
			'Woblin' => ['woblin'],
			'Morris' => ['morris'],
			'Mr Morris' => ['mr morris'],
			'name' => ['name'],
			'first name' => ['first name'],
			'sloppy' => ['sloppy'],
			'Plunderpurse' => ['plunderpurse'],
			'Oressa' => ['oressa'],
			'Richard' => ['richard'],
			'rookgaard' => ['rookgaard'],
			'Tybald' => ['tybald'],
			'Wentworth' => ['wentworth'],
		],
		'farewell' => 'bye',
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Mr_Morris.txt; copy in deploy/n3/src/dawnport); the Dawnport Quest steps and the after-quest answers are the quest code above (P0-A2)',
	],
	'Woblin' => [
		'name' => 'Woblin',
		'topics' => [
			'fish' => ['fish'],
			'goblin' => ['goblin', 'goblins'],
			'quest' => ['quest', 'quests', 'mission'],
			'mino' => ['mino', 'minos', 'minotaur', 'minotaurs'],
			'troll' => ['troll', 'trolls'],
			'cyclop' => ['cyclop', 'cyclops'],
			'dwarf' => ['dwarf', 'dwarfs', 'dwarves'],
		],
		'farewell' => 'bye',
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Woblin.txt; copy in deploy/n3/src/dawnport); his key, reward and Old Nasty are the quest code above (P0-A2)',
	],
	'Oressa' => [
		'name' => 'Oressa',
		'topics' => [
			'name' => ['name'],
			'job' => ['job'],
			'healer' => ['healer'],
			'doors' => ['door', 'doors'],
			'inigo' => ['inigo'],
			'richard' => ['richard'],
			'coltrayne' => ['coltrayne'],
			'morris' => ['morris', 'mr morris'],
			'hamish' => ['hamish'],
			'dawnport' => ['dawnport'],
			'rookgaard' => ['rookgaard'],
			// TibiaWiki BR "Oressa" (quest-steps.txt): topics the s2ward transcript lacks
			'oressa' => ['oressa'],
			'garamond' => ['garamond'],
			'spell' => ['spell', 'spells'],
			'menesto' => ['menesto'],
			'plunderpurse' => ['plunderpurse'],
			'tybald' => ['tybald', 'ser tybald'],
			'portal' => ['portal'],
			// TibiaWiki "Dawnport Quest/Spoiler" (the dorm key)
			'key' => ['key'],
		],
		'greet' => false, // by level: the file's greeting callback
		'farewell' => 'bye',
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Oressa.txt) and TibiaWiki BR "Oressa" (copies in deploy/n3/src/dawnport); healing, the vocations and the choice are the code above (P0-A2)',
	],
	'Captain_Dreadnought' => [
		'name' => 'Captain Dreadnought',
		'topics' => [
			'vocation' => ['vocation', 'vocations'],
			'knight' => ['knight', 'knights'],
			'paladin' => ['paladin', 'paladins'],
			'druid' => ['druid', 'druids'],
			'sorcerer' => ['sorcerer', 'sorcerers'],
			'dreadnought' => ['dreadnought'],
			'main' => ['main', 'continent'],
			'adventurer guild' => ['adventurer guild', "adventurer's guild"],
			'zao' => ['zao'],
			'farmine' => ['farmine'],
			'oramond' => ['oramond'],
			'rathleton' => ['rathleton'],
			'roshamuul' => ['roshamuul'],
			'krailos' => ['krailos'],
			'issavi' => ['issavi'],
		],
		'greet' => false, // by vocation: the file's greeting callback
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Captain_Dreadnought.txt; copy in deploy/n3/src/dawnport): the topics her file lacked; the voyage, her cities and the other topics are the code above (P0-A2)',
	],
	// The other Dawnport NPCs: only the topics their files lack ("ownCheck": a word their code answers stays with it).
	// Never here: their bank, shop and spell words, Inigo's Rookgaard and hints, and words that sit inside such
	// sentences ("deposit 100 gold", "change platinum"). Their "key" keeps TibiaWiki's first answer (CipSoft's transcripts
	// recorded the second: "I told you everything ...").
	'Garamond' => [
		'name' => 'Garamond', 'ownCheck' => true, 'checkOwn' => ['rookgaard' => 'Rookgaard', 'mainland' => 'Mainland', 'tibian' => 'Tibian', 'vocations' => 'Vocation'], 'farewell' => 'bye',
		'topics' => ['Mainland' => ['mainland', 'main'], 'Name' => ['name'], 'Job' => ['job'], 'Rookgaard' => ['rookgaard'], 'Dawnport' => ['dawnport'],
			'Tibian' => ['tibian', 'tibia'], 'Vocation' => ['vocation', 'vocations'], 'Oressa' => ['oressa'], 'Inigo' => ['inigo'], 'Coltrayne' => ['coltrayne'],
			'Garamond' => ['garamond'], 'Hamish' => ['hamish'], 'Mr Morris' => ['mr morris', 'morris'], 'Plunderpurse' => ['plunderpurse'], 'Richard' => ['richard'],
			'Ser Tybald' => ['ser tybald', 'tybald'], 'Wentworth' => ['wentworth']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Garamond.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his spells stay with his code',
	],
	'Ser_Tybald' => [
		'name' => 'Ser Tybald', 'ownCheck' => true, 'checkOwn' => ['job' => 'Job', 'dawnport' => 'Dawnport', 'tibian mainland' => 'Tibian mainland'], 'farewell' => 'bye',
		'topics' => ['Tibian mainland' => ['tibian mainland', 'mainland', 'main'], 'Rookgaard' => ['rookgaard'], 'Dawnport' => ['dawnport'], 'Tibia' => ['tibia'],
			'Coltrayne' => ['coltrayne'], 'Hamish' => ['hamish'], 'Inigo' => ['inigo'], 'Mr Morris' => ['mr morris', 'morris'], 'Oressa' => ['oressa'],
			'Plunderpurse' => ['plunderpurse'], 'Richard' => ['richard'], 'Ser Tybald' => ['ser tybald', 'tybald'], 'Name' => ['name'], 'Job' => ['job']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Ser_Tybald.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his spells stay with his code',
	],
	'Richard' => [
		'name' => 'Richard', 'ownCheck' => true, 'checkOwn' => ['dawnport' => 'dawnport', 'squirrels' => 'squirrel'], 'farewell' => 'bye',
		'topics' => ['job' => ['job'], 'squirrel' => ['squirrel', 'squirrels', 'eat', 'cheese', 'ham'], 'name' => ['name'], 'Coltrayne' => ['coltrayne'],
			'dawnport' => ['dawnport'], 'rope' => ['rope'], 'shovel' => ['shovel'], 'meat' => ['meat'], 'Garamond' => ['garamond'], 'Hamish' => ['hamish'],
			'quest' => ['quest', 'mission'], 'Inigo' => ['inigo'], 'Morris' => ['morris', 'mr morris'], 'Oressa' => ['oressa'], 'Plunderpurse' => ['plunderpurse'],
			'rookgaard' => ['rookgaard'], 'Tybald' => ['tybald', 'ser tybald']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Richard.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his trade words stay with his shop',
	],
	'Coltrayne' => [
		'name' => 'Coltrayne', 'ownCheck' => true,
		'topics' => ['job' => ['job'], 'name' => ['name'], 'rookgaard' => ['rookgaard'], 'Coltrayne' => ['coltrayne'], 'Garamond' => ['garamond'],
			'Hamish' => ['hamish'], 'Inigo' => ['inigo'], 'Mr Morris' => ['mr morris', 'morris'], 'Oressa' => ['oressa'], 'Plunderpurse' => ['plunderpurse'],
			'Richard' => ['richard'], 'Ser Tybald' => ['ser tybald', 'tybald']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Coltrayne.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2)',
	],
	'Wentworth' => [
		'name' => 'Wentworth', 'ownCheck' => true, 'checkOwn' => ['job' => 'job'], 'farewell' => 'bye', 'greet' => false,
		'topics' => ['advance' => ['advance', 'advanced'], 'creature' => ['creature', 'creatures', 'product', 'products'], 'death' => ['death', 'die', 'dying'],
			'function' => ['function', 'functions', 'account', 'help'], 'job' => ['job'], 'Keeran' => ['keeran'], 'main' => ['main', 'mainland'],
			'name' => ['name'], 'pirate' => ['pirate', 'pirates'], 'shang' => ['shanghaied', 'shanghai'], 'Wentworth' => ['wentworth']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Wentworth.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his bank words stay with his code',
	],
	'Plunderpurse' => [
		'name' => 'Plunderpurse', 'ownCheck' => true, 'checkOwn' => ['inigo' => 'Inigo', 'vocations' => 'vocation'], 'farewell' => 'bye',
		'topics' => ['Abram' => ['abram'], 'advance' => ['advance', 'advanced'], 'Coltrayne' => ['coltrayne'], 'dawn' => ['dawn', 'dawnport'],
			'death' => ['death', 'die', 'dying'], 'function' => ['function', 'functions', 'account', 'help'], 'Garamond' => ['garamond'], 'Hamish' => ['hamish'],
			'Inigo' => ['inigo'], 'job' => ['job'], 'main' => ['main', 'mainland'], 'Menesto' => ['menesto'], 'Morris' => ['morris', 'mr morris'],
			'name' => ['name'], 'Oressa' => ['oressa'], 'Plunderpurse' => ['plunderpurse'], 'quest' => ['quest', 'mission'], 'Richard' => ['richard'],
			'rookgaard' => ['rookgaard'], 'Tybald' => ['tybald', 'ser tybald'], 'vocation' => ['vocation', 'vocations'], 'Wentworth' => ['wentworth']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Plunderpurse.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his bank words stay with his code',
	],
	'Hamish' => [
		'name' => 'Hamish', 'ownCheck' => true, 'checkOwn' => ['dawnport' => 'dawnport', 'mainland' => 'main'], 'farewell' => 'bye',
		'topics' => ['job' => ['job'], 'name' => ['name'], 'wand' => ['wand', 'wands', 'rod', 'rods'], 'potion' => ['potion', 'potions'], 'rune' => ['rune', 'runes'],
			'mana' => ['mana'], 'fluid' => ['fluid', 'fluids'], 'Coltrayne' => ['coltrayne'], 'dawnport' => ['dawnport'], 'Garamond' => ['garamond'],
			'Menesto' => ['menesto'], 'quest' => ['quest', 'mission'], 'Inigo' => ['inigo'], 'Morris' => ['morris', 'mr morris'], 'Oressa' => ['oressa'],
			'Plunderpurse' => ['plunderpurse'], 'Richard' => ['richard'], 'rookgaard' => ['rookgaard'], 'spell' => ['spell', 'spells'], 'Tybald' => ['tybald', 'ser tybald'],
			'Wentworth' => ['wentworth'], 'main' => ['main', 'mainland'], 'Tibia' => ['tibia'], 'vocations' => ['vocation', 'vocations']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Hamish.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his trade words stay with his shop',
	],
	'Inigo' => [
		'name' => 'Inigo', 'ownCheck' => true, 'greet' => false,
		'topics' => ['adventure' => ['adventure', 'adventures'], 'armor' => ['armor', 'shield', 'shields'], 'balanced' => ['balanced'], 'bless' => ['bless', 'blessing', 'blessings'],
			'Coltrayne' => ['coltrayne'], 'combat' => ['combat'], 'creature' => ['creature', 'creatures', 'product', 'products'], 'dawnport' => ['dawnport'],
			'death' => ['death', 'dying'], 'defensive' => ['defensive'], 'depot' => ['depot'], 'destiny' => ['destiny'], 'die' => ['die'], 'druid' => ['druid'],
			'explore' => ['explore'], 'fight' => ['fight'], 'fishing rod' => ['fishing rod'], 'food' => ['food'], 'Garamond' => ['garamond'], 'god' => ['god', 'gods'],
			'gold' => ['gold', 'money'], 'Hamish' => ['hamish'], 'help' => ['help'], 'hunt' => ['hunt', 'hunting'], 'Inigo' => ['inigo'], 'job' => ['job'],
			'knight' => ['knight'], 'legion' => ['legion'], 'machete' => ['machete'], 'main' => ['main', 'mainland'], 'mana' => ['mana'], 'Menesto' => ['menesto'],
			'merchant' => ['merchant', 'merchants', 'supplies'], 'mission' => ['mission', 'quest'], 'monster' => ['monster', 'monsters'], 'Morris' => ['morris', 'mr morris'],
			'name' => ['name'], 'NPC' => ['npc', 'talk'], 'offensive' => ['offensive'], 'Oressa' => ['oressa'], 'paladin' => ['paladin'], 'people' => ['people'],
			'play' => ['play'], 'player' => ['player'], 'poison' => ['poison'], 'portal' => ['portal'], 'premium' => ['premium'], 'PvP' => ['pvp'],
			'question' => ['question', 'direction', 'directions'], 'questlog' => ['questlog', 'quest log'], 'Richard' => ['richard'], 'rope' => ['rope'],
			'rules' => ['rules'], 'salamander' => ['salamander', 'salamanders'], 'scythe' => ['scythe'], 'ship' => ['ship', 'travel', 'transport'], 'shop' => ['shop'],
			'shovel' => ['shovel'], 'skill' => ['skill', 'skills'], 'skull' => ['skull'], 'sorcerer' => ['sorcerer'], 'spell' => ['spell', 'spells'],
			'spider' => ['spider', 'spiders'], 'temple' => ['temple'], 'Tibia' => ['tibia'], 'tools' => ['tools'], 'train' => ['train', 'training'],
			'vocation' => ['vocation', 'vocations'], 'weapon' => ['weapon', 'weapons']],
		'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Dawnport/Inigo.txt; copy in deploy/n3/src/dawnport): the topics his file lacked (P0-A2); his Rookgaard trip, hints and trade stay with his code',
	],
];

$spec = [
	'city' => 'Dawnport',
	'note' => 'Built by deploy/n3/dawnport_build.php from CipSoft\'s transcripts in deploy/n3/src/dawnport (P0-A2, quest lane 1, 2026-10-05): the plain topics only; quest steps and answers that depend on the player are in each NPC\'s quest code, tested by deploy/tests/dp_*.lua. Edit the build script, not this file.',
	'npcs' => [],
];
// a word the NPC file already answers outside the N3 block (an addKeyword or a MsgContains with that word): its own code
// keeps it (a keyword registered earlier answers first, and quest/shop/bank code must not be shadowed); listed below
function ownWords(string $name): array
{
	$lua = __DIR__ . '/../../server/data-otservbr-global/npc/' . strtolower(str_replace(' ', '_', $name)) . '.lua';
	$src = preg_replace('/-- N3 BEGIN.*?-- N3 END/s', '', (string)@file_get_contents($lua));
	preg_match_all('/(?:addKeyword\(\s*\{|MsgContains\([^,]+,)\s*"([^"]+)"/', $src, $m);
	preg_match_all('/addKeyword\(\s*\{\s*((?:"[^"]+",?\s*)+)/', $src, $m2);
	$words = array_map('strtolower', $m[1]);
	foreach ($m2[1] as $list) {
		preg_match_all('/"([^"]+)"/', $list, $w);
		$words = array_merge($words, array_map('strtolower', $w[1]));
	}
	return array_unique($words);
}
$skipped = [];

foreach ($npcs as $file => $cfg) {
	$path = "$dir/$file.txt";
	$own = empty($cfg['ownCheck']) ? [] : ownWords($cfg['name']);
	// the NPC's own transcript first, then the quest-step lines (TibiaWiki EN/BR) for topics it does not record
	$ex = array_merge(exchanges($path, $cfg['name']), exchanges("$dir/quest-steps.txt", $cfg['name']));
	$entry = ['name' => $cfg['name'], 'source' => $cfg['source']];
	$entry['keywords'] = [];
	foreach ($cfg['topics'] as $key => $words) {
		$keep = array_values(array_filter($words, fn($w) => !in_array(strtolower($w), $own, true)));
		foreach (array_diff($words, $keep) as $w) {
			$skipped[] = "{$cfg['name']}: \"$w\" (its own code answers it)";
		}
		if ($keep) {
			$entry['keywords'][] = ['words' => $keep, 'text' => str_replace('<player>', '|PLAYERNAME|', answer($ex, $key, $path))];
		}
	}
	// greeting and farewell from the transcript ("hi / hello" and "bye / farewell"), unless the NPC file sets them
	// (a greeting that depends on the player)
	if (!isset($cfg['greet']) || $cfg['greet'] !== false) {
		$entry['greet'] = str_replace('<player>', '|PLAYERNAME|', answer($ex, 'hi', $path));
	}
	if (isset($cfg['farewell'])) {
		$entry['farewell'] = str_replace('<player>', '|PLAYERNAME|', answer($ex, $cfg['farewell'], $path));
	}
	// own keywords whose text was set to CipSoft's by hand (P0-A2): the generated test checks them too
	foreach ($cfg['checkOwn'] ?? [] as $word => $key) {
		$entry['test'][] = [$word, str_replace("\n", ' ', answer($ex, $key, $path))];
	}
	if (isset($cfg['extra'])) {
		$entry = array_merge($entry, $cfg['extra']);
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
file_put_contents(__DIR__ . '/dawnport.json', $json);
echo 'written deploy/n3/dawnport.json: ' . count($spec['npcs']) . " NPCs\n";
foreach ($skipped as $s) {
	echo "  kept by the NPC's code: $s\n";
}
