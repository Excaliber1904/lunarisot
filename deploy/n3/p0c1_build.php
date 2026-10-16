<?php
// Builds the N3 specs of batch P0-C1 (Djinn factions + Friends and Traders; quest lane 1, 2026-10-07): the quest NPCs'
// plain topics, from CipSoft's transcripts in deploy/n3/src/<group folder>/ (SOURCES.txt there), so no line is retyped.
//   tools\php\php.exe deploy\n3\p0c1_build.php efreet|marid|friends   (writes deploy/n3/<spec>.json)
//   tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\djinn_efreet.json   (djinn_marid.json, friends_traders.json)
// Per NPC: "topics" maps a transcript keyword (as it stands after "Player: ") to the whole words that ask for it.
// "children" gives a topic's yes/no answers: [ word => [transcript keyword, its occurrence in the file (1 = first)] ].
// A topic key "ankrahmun#2" takes the keyword's second answer in the file (when a city list asked it first).
// Quest words (the missions, the trade and its permission, the greeting) are NOT here: each NPC's quest code answers
// them, and an N3 keyword would answer first (keywords are matched before the message callback). A word the NPC file
// already answers outside the N3 block is left to it (listed when the script runs).
// The djinns greet only those who know the word of greeting (lib/quests/the_djinn_war.lua): the generated n3 test
// cannot greet them with "hi", so every djinn has skipTest (Melchior, a human, is in it). deploy/tests/dj_n3_<group>.lua
// (written here too) holds the same lines for the quest's own tests, which greet each djinn as a member of its side.
declare(strict_types=1);


// transcript -> [ [keywords...], [answer lines...] ] in file order (only the lines `speaker` says)
function exchanges(string $file, string $speaker): array
{
	$out = [];
	$cur = null;
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = rtrim($line);
		// (one CipSoft file has a clock time before a line: "0:37 Player: king")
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
			return str_replace(['Simula', 'Ahnimone', 'Player'], '|PLAYERNAME|', implode("\n", $lines));
		}
	}
	fwrite(STDERR, "no answer to \"$keyword\" (#$occurrence) in $file\n");
	exit(1);
}

$cities = ['edron', 'venore', 'thais', 'carlin', 'kazordoon', "ab'dendriel"];
$groups = [
	'efreet' => [
		'city' => 'Djinn War Efreet', 'spec' => 'djinn_efreet', 'src' => 'djinn',
		'npcs' => [
			'Melchior' => [
				'name' => 'Melchior',
				'topics' => [
					'voice' => ['voice', 'job', 'darkness'], 'blind' => ['blind'], 'fate' => ['fate', 'story'],
					'djinn' => ['djinn', 'djinns'], 'marid' => ['marid'], 'efreet' => ['efreet'], 'pharaoh' => ['pharaoh', 'lurer'],
					'old pharaoh' => ['old pharaoh'], 'tibia' => ['tibia'], 'ankrahmun' => ['ankrahmun'], 'melchior' => ['melchior'],
					'rah' => ['rah'], 'uthun' => ['uthun'], 'akh' => ['akh'], 'ascension' => ['ascension'], 'arena' => ['arena'],
					'darashia' => ['darashia'], 'carlin' => $cities, 'mourned' => ['mourned'], 'temple' => ['temple'],
					'palace' => ['palace'], "kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"],
					"ashta'daramai" => ["ashta'daramai"], "mal'ouquah" => ["mal'ouquah"], 'gabel' => ['gabel'],
					'daraman' => ['daraman'], 'malor' => ['malor'], 'name' => ['name'], 'alesar' => ['alesar'],
					'scarab' => ['scarab', 'scarabs'], "fa'hradin" => ["fa'hradin"], "baa'leal" => ["baa'leal"],
					'haroun' => ['haroun'], "bas'saam" => ["bas'saam"], "bo'ques" => ["bo'ques"],
				],
				'children' => ['fate' => ['yes' => ['yes', 1], 'no' => ['no', 1]]],
				'n3Test' => true, // a human in Ankrahmun's streets: the generated n3 test greets him with hi
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Melchior.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the word of greeting stays in his quest code',
			],
			'Ubaid' => [
				'name' => 'Ubaid',
				'topics' => [
					'name' => ['name'], 'job' => ['job'], 'king' => ['king'], 'pharaoh' => ['pharaoh'], 'palace' => ['palace'],
					'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'], 'war' => ['war'], 'lamp' => ['lamp'],
					'djinn' => ['djinn'], 'efreet' => ['efreet'], 'marid' => ['marid'], 'human' => ['human', 'humans'],
					'scarab' => ['scarab', 'scarabs'], 'malor' => ['malor'], 'gabel' => ['gabel'], 'zathroth' => ['zathroth'],
					'daraman' => ['daraman'], "baa'leal" => ["baa'leal"], 'alesar' => ['alesar'], "fa'hradin" => ["fa'hradin"],
					'tibia' => ['tibia'], "mal'ouquah" => ["mal'ouquah"], "ashta'daramai" => ["ashta'daramai"],
					'darashia' => ['darashia'], 'ankrahmun' => ['ankrahmun'], 'edron' => $cities, "kha'zeel" => ["kha'zeel"],
					"kha'labal" => ["kha'labal"],
				],
				'extra' => ['farewell' => 'Hail King Malor! See you on the battlefield, human worm.', 'walkaway' => 'Why did you waste my time?'],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal\'ouquah/Ubaid.txt; copy in deploy/n3/src/djinn): his topics and goodbyes (P0-C1); the passage and the pledge stay in his quest code',
			],
			'Baa_leal' => [
				'name' => "Baa'leal",
				'file' => 'baa_leal.lua',
				'topics' => [
					'name' => ['name', 'general'], 'job' => ['job'], 'udla' => ['udla'], "baa'leal" => ["baa'leal"],
					'king' => ['king'], 'pharaoh' => ['pharaoh'], 'palace' => ['palace'], 'ascension' => ['ascension'],
					'akh' => ['akh', 'rah', 'uthun'], 'war' => ['war'], 'lamp' => ['lamp'], 'djinn' => ['djinn'],
					'efreet' => ['efreet'], 'marid' => ['marid'], 'human' => ['human', 'humans'], 'scarab' => ['scarab', 'scarabs'],
					'gabel' => ['gabel'], 'malor' => ['malor'], 'zathroth' => ['zathroth'], 'daraman' => ['daraman'],
					'melchior' => ['melchior'], 'alesar' => ['alesar'], "fa'hradin" => ["fa'hradin"],
					"mal'ouquah" => ["mal'ouquah"], "ashta'daramai" => ["ashta'daramai"], 'tibia' => ['tibia'],
					'darashia' => ['darashia'], 'ankrahmun' => ['ankrahmun'], 'edron' => $cities, "kha'zeel" => ["kha'zeel"],
					"kha'labal" => ["kha'labal"],
				],
				'extra' => ['walkaway' => 'Hail Malor!'],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal\'ouquah/Baa\'Leal.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the missions stay in his quest code',
			],
			'Alesar' => [
				'name' => 'Alesar',
				'topics' => [
					'name' => ['name'], 'job' => ['job'], 'alesar' => ['alesar'], 'wares' => ['wares'], 'weapon' => ['weapon', 'weapons'],
					'shield' => ['shield', 'shields'], 'armor' => ['armor', 'armors'], 'helmet' => ['helmet', 'helmets'],
					'trousers' => ['trousers', 'legs'], 'king' => ['king'], 'pharaoh' => ['pharaoh'], 'palace' => ['palace'],
					'ascension' => ['ascension', 'akh', 'rah', 'uthun'], 'daraman' => ['daraman'], 'gabel' => ['gabel'],
					'malor' => ['malor'], 'haroun' => ['haroun'], 'zathroth' => ['zathroth'], 'melchior' => ['melchior'],
					'djema' => ['djema'], "baa'leal" => ["baa'leal"], "bo'ques" => ["bo'ques"], "fa'hradin" => ["fa'hradin"],
					"mal'ouquah" => ["mal'ouquah"], 'tibia' => ['tibia'],
					'darashia' => ['darashia', 'ankrahmun', 'edron', 'carlin', 'venore', 'thais', "ab'dendriel"],
					"kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"], 'djinn' => ['djinn'], 'efreet' => ['efreet'],
					'marid' => ['marid'], 'scarab' => ['scarab', 'scarabs'],
				],
				'children' => ['haroun' => ['yes' => ['yes', 1], 'no' => ['no', 1]]],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal\'ouquah/Alesar.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the mission, the trade, its permission and Ashta\'daramai stay in his quest code',
			],
			'Malor' => [
				'name' => 'Malor',
				'topics' => [
					'name' => ['name'], 'job' => ['job'], 'malor' => ['malor'], 'wares' => ['wares'], 'king' => ['king'],
					'gods' => ['gods', 'god'], 'war' => ['war'], 'lamp' => ['lamp'], 'pharaoh' => ['pharaoh'],
					'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'], 'djinn' => ['djinn'], 'efreet' => ['efreet'],
					'marid' => ['marid'], 'human' => ['human', 'humans'], 'scarab' => ['scarab', 'scarabs'], 'gabel' => ['gabel'],
					'daraman' => ['daraman'], 'zathroth' => ['zathroth'], 'orc king' => ['orc king'], 'melchior' => ['melchior'],
					"baa'leal" => ["baa'leal"], 'alesar' => ['alesar'], "fa'hradin" => ["fa'hradin"],
					"mal'ouquah" => ["mal'ouquah"], "ashta'daramai" => ["ashta'daramai"], 'tibia' => ['tibia'],
					'darashia' => ['darashia'], 'edron' => $cities, 'ankrahmun' => ['ankrahmun'], "kha'zeel" => ["kha'zeel"],
					"kha'labal" => ["kha'labal"],
				],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal\'ouquah/Malor.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the missions stay in his quest code, the task in Killing in the Name of\'s (P0-C2)',
			],
			'Yaman' => [
				'name' => 'Yaman',
				'topics' => [
					'name' => ['name'], 'job' => ['job'], 'yaman' => ['yaman'], 'permission' => ['permission'],
					'offer' => ['offer', 'wares'], 'amulets' => ['amulets', 'amulet'], 'rings' => ['rings', 'ring'],
					'rods' => ['rods', 'rod'], 'wands' => ['wands', 'wand'], 'special' => ['special'], 'king' => ['king'],
					'war' => ['war'], 'pharaoh' => ['pharaoh'], 'palace' => ['palace'], 'ascension' => ['ascension', 'akh', 'rah', 'uthun'],
					'lamp' => ['lamp'], 'djinn' => ['djinn'], 'efreet' => ['efreet'], 'marid' => ['marid'],
					'human' => ['human', 'humans'], 'scarab' => ['scarab', 'scarabs'], 'gabel' => ['gabel'], 'malor' => ['malor'],
					'zathroth' => ['zathroth'], 'daraman' => ['daraman'], 'melchior' => ['melchior'], 'alesar' => ['alesar'],
					'haroun' => ['haroun'], "fa'hradin" => ["fa'hradin"], "bo'ques" => ["bo'ques"], "baa'leal" => ["baa'leal"],
					"mal'ouquah" => ["mal'ouquah"], "ashta'daramai" => ["ashta'daramai"], 'tibia' => ['tibia'],
					'darashia' => ['darashia'], 'ankrahmun' => ['ankrahmun'],
					'edron' => ['edron', 'thais', 'carlin', 'venore', 'kazordoon'], "ab'dendriel" => ["ab'dendriel"],
					"kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"],
				],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal\'ouquah/Yaman.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the trade and the extractions stay in his code',
			],
		],
	],
	'marid' => [
		'city' => 'Djinn War Marid', 'spec' => 'djinn_marid', 'src' => 'djinn',
		'npcs' => [
			'Umar' => [
				'name' => 'Umar',
				'topics' => [
					'name' => ['name'], 'job' => ['job'], 'philosopher' => ['philosopher'], 'things' => ['things'],
					'girls' => ['girls', 'girl'], "ashta'daramai" => ["ashta'daramai"], "mal'ouquah" => ["mal'ouquah"],
					"kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"], 'tibia' => ['tibia'], 'darashia' => ['darashia'],
					'edron' => $cities, 'ankrahmun' => ['ankrahmun'], 'gabel' => ['gabel'], 'malor' => ['malor'],
					"fa'hradin" => ["fa'hradin"], 'alesar' => ['alesar'], "bo'ques" => ["bo'ques"], 'djema' => ['djema'],
					'dwarf' => ['dwarf', 'dwarfs'], 'human' => ['human', 'humans'], 'djinn' => ['djinn'], 'efreet' => ['efreet'],
					'marid' => ['marid'], 'lamp' => ['lamp'], 'war' => ['war'], 'gods' => ['gods', 'god'], 'daraman' => ['daraman'],
					'zathroth' => ['zathroth'], 'scarab' => ['scarab', 'scarabs'], 'pharaoh' => ['pharaoh'], 'palace' => ['palace'],
					'temple' => ['temple'], 'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'],
				],
				'extra' => ['walkaway' => 'Back to work.'],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta\'daramai/Umar.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the passage, the gate words and the pledge stay in his quest code',
			],
			'Bo_ques' => [
				'name' => "Bo'ques",
				'file' => 'bo_ques.lua',
				'topics' => [
					'name' => ['name'], 'job' => ['job', 'kitchen'], 'human' => ['human', 'humans'], 'food' => ['food'],
					"ashta'daramai" => ["ashta'daramai"], 'chef' => ['chef'], 'tibia' => ['tibia'], "mal'ouquah" => ["mal'ouquah"],
					"kha'labal" => ["kha'labal"], "kha'zeel" => ["kha'zeel"], 'edron' => $cities, 'ankrahmun' => ['ankrahmun'],
					'darashia' => ['darashia'], "bo'ques" => ["bo'ques"], 'king' => ['king'], 'gabel' => ['gabel'],
					'connoisseur' => ['connoisseur'], 'djinn' => ['djinn'], 'efreet' => ['efreet'], 'marid' => ['marid'],
					'zathroth' => ['zathroth'], 'daraman' => ['daraman'], 'pharaoh' => ['pharaoh'], 'melchior' => ['melchior'],
					'alesar' => ['alesar'], "fa'hradin" => ["fa'hradin"], 'djema' => ['djema'], 'war' => ['war'],
					'palace' => ['palace'], 'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'], 'lamp' => ['lamp'],
				],
				'extra' => ['farewell' => "Goodbye. I'm sure you will come back for more. They all do.", 'walkaway' => "Goodbye. I'm sure you will come back for more. They all do."],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta\'daramai/Bo\'Ques.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the recipes, the cookbook and the mission stay in his quest code',
			],
			'Fa_hradin' => [
				'name' => "Fa'hradin",
				'file' => 'fa_hradin.lua',
				'topics' => [
					'name' => ['name'], "fa'hradin" => ["fa'hradin"], 'job' => ['job'], 'djinn' => ['djinn'], 'efreet' => ['efreet'],
					'marid' => ['marid'], 'human' => ['human', 'humans'], 'scarab' => ['scarab', 'scarabs'], 'gabel' => ['gabel'],
					'malor' => ['malor'], 'zathroth' => ['zathroth'], 'daraman' => ['daraman'], 'melchior' => ['melchior'],
					'alesar' => ['alesar'], "baa'leal" => ["baa'leal"], "rata'mari" => ["rata'mari"], "mal'ouquah" => ["mal'ouquah"],
					"ashta'daramai" => ["ashta'daramai"], "kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"],
					'edron' => $cities, 'darashia' => ['darashia'], 'ankrahmun' => ['ankrahmun'], 'tibia' => ['tibia'],
					'pharaoh' => ['pharaoh'], 'palace' => ['palace'], 'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'],
					'king' => ['king'], 'war' => ['war'], 'lamp' => ['lamp'], "fa'hradin lamp" => ["fa'hradin lamp"],
				],
				'extra' => ['walkaway' => 'Farewell, human.'],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta\'daramai/Fa\'Hradin.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the mission, report, spy and work stay in his quest code',
			],
			'Gabel' => [
				'name' => 'Gabel',
				'topics' => [
					'name' => ['name'], 'gabel' => ['gabel'], 'job' => ['job', 'welcome'], 'abode' => ['abode'],
					'permission' => ['permission'], 'king' => ['king', 'leader'], 'gods' => ['gods', 'god'], 'pharaoh' => ['pharaoh'],
					'palace' => ['palace'], 'temple' => ['temple'], 'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'],
					'war' => ['war'], 'malor' => ['malor'], 'daraman' => ['daraman'], 'zathroth' => ['zathroth'], 'djema' => ['djema'],
					"bo'ques" => ["bo'ques"], "baa'leal" => ["baa'leal"], 'alesar' => ['alesar'], "fa'hradin" => ["fa'hradin"],
					"fa'hradin lamp" => ["fa'hradin lamp"], 'lamp' => ['lamp'], "rata'mari" => ["rata'mari"],
					'orc king' => ['orc king'], "ashta'daramai" => ["ashta'daramai"], "mal'ouquah" => ["mal'ouquah"],
					"kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"], 'tibia' => ['tibia'], 'darashia' => ['darashia'],
					'edron' => $cities, 'ankrahmun' => ['ankrahmun'], 'djinn' => ['djinn'], 'marid' => ['marid'], 'efreet' => ['efreet'],
					'scarab' => ['scarab', 'scarabs'], 'human' => ['human', 'humans'],
				],
				'extra' => ['farewell' => "Farewell, stranger. May Uman open your mind and your heart to Daraman's wisdom!", 'walkaway' => "Farewell, stranger. May Uman open your mind and your heart to Daraman's wisdom!"],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta\'daramai/Gabel.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the missions stay in his quest code, the task in Killing in the Name of\'s (P0-C2)',
			],
			'Haroun' => [
				'name' => 'Haroun',
				'topics' => [
					'name' => ['name'], 'job' => ['job'], 'haroun' => ['haroun'], 'permission' => ['permission'],
					'sell' => ['sell', 'offer', 'wares'], 'extractions' => ['extractions', 'extraction'], 'king' => ['king'],
					'gabel' => ['gabel'], 'malor' => ['malor'], "fa'hradin" => ["fa'hradin"], 'alesar' => ['alesar'],
					'melchior' => ['melchior'], "bo'ques" => ["bo'ques"], 'zathroth' => ['zathroth'], 'daraman' => ['daraman'],
					'scarab' => ['scarab', 'scarabs'], 'lamp' => ['lamp'], 'djinn' => ['djinn'], 'efreet' => ['efreet'],
					'marid' => ['marid'], 'human' => ['human', 'humans'], 'edron' => $cities, 'darashia' => ['darashia'],
					'ankrahmun#2' => ['ankrahmun'], 'palace' => ['palace'], 'ascension' => ['ascension'], 'pharaoh' => ['pharaoh'],
					'akh' => ['akh', 'rah', 'uthun'], 'tibia' => ['tibia'], "kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"],
					"mal'ouquah" => ["mal'ouquah"], "ashta'daramai" => ["ashta'daramai"],
				],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta\'daramai/Haroun.txt; copy in deploy/n3/src/djinn): his topics (P0-C1); the trade and the extractions stay in his code',
			],
			'Nah_bob' => [
				'name' => "Nah'bob",
				'file' => 'nah_bob.lua',
				'topics' => [
					'name' => ['name'], "nah'bob" => ["nah'bob"], 'bob' => ['bob'], 'permission' => ['permission'],
					'customer' => ['customer', 'offer', 'wares'], 'gabel' => ['gabel'], 'malor' => ['malor'], 'daraman' => ['daraman'],
					'zathroth' => ['zathroth'], 'pharaoh' => ['pharaoh'], 'palace' => ['palace'], 'ascension' => ['ascension'],
					'melchior' => ['melchior'], 'alesar' => ['alesar'], 'brother' => ['brother'], 'haroun' => ['haroun'],
					"fa'hradin" => ["fa'hradin"], "bo'ques" => ["bo'ques"], 'djema' => ['djema'], "baa'leal" => ["baa'leal"],
					'king' => ['king'], 'djinn' => ['djinn'], 'human' => ['human', 'humans'], 'scarab' => ['scarab', 'scarabs'],
					'efreet' => ['efreet'], 'marid' => ['marid'], 'tibia' => ['tibia'], 'darashia' => ['darashia'],
					'ankrahmun' => ['ankrahmun'], 'edron' => ['edron', 'venore', 'thais', 'kazordoon', "ab'dendriel"],
					"kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"],
				],
				'children' => ['melchior' => ['yes' => ['yes', 1], 'no' => ['no', 1]]],
				'extra' => ['farewell' => 'Bye now, |PLAYERNAME|. Visit old Bob again one day!'],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Darashia/Ashta\'daramai/Nah\'Bob.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1; not his "job", which the recording addresses to a lady); the trade stays in his code',
			],
			'Rata_mari' => [
				'name' => "Rata'mari",
				'file' => 'rata_mari.lua',
				'topics' => [
					'name' => ['name'], "rata'mari" => ["rata'mari"], 'job' => ['job'], 'trade' => ['trade'], 'king' => ['king'],
					'pharaoh' => ['pharaoh'], 'palace' => ['palace'], 'ascension' => ['ascension'], 'akh' => ['akh', 'rah', 'uthun'],
					'lamp' => ['lamp'], 'password' => ['password'], 'human' => ['human', 'humans'], 'djinn' => ['djinn'],
					'efreet' => ['efreet'], 'marid' => ['marid'], 'scarab' => ['scarab', 'scarabs'], 'gabel' => ['gabel'],
					'malor' => ['malor'], 'daraman' => ['daraman'], "fa'hradin" => ["fa'hradin"], 'zathroth' => ['zathroth'],
					'melchior' => ['melchior'], 'alesar' => ['alesar'], "baa'leal" => ["baa'leal"], "mal'ouquah" => ["mal'ouquah"],
					"ashta'daramai" => ["ashta'daramai"], 'darashia' => ['darashia'], 'ankrahmun' => ['ankrahmun'],
					'tibia' => ['tibia'], 'edron' => $cities, "kha'zeel" => ["kha'zeel"], "kha'labal" => ["kha'labal"],
				],
				'extra' => ['farewell' => 'Remember - this conversation never took place!'],
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ankrahmun/Mal\'ouquah/Rata\'Mari.txt; copy in deploy/n3/src/djinn): his topics and goodbye (P0-C1); the password greeting and the spyreport stay in his quest code',
			],
		],
	],
	'friends' => [
		'city' => 'Friends and Traders', 'spec' => 'friends_traders', 'src' => 'friends_traders',
		'npcs' => [
			'A_Sweaty_Cyclops' => [
				'name' => 'A Sweaty Cyclops',
				'topics' => [
					'here' => ['here', 'job'], 'smith' => ['smith'], 'steel' => ['steel'], 'forge' => ['forge'],
					'ancient steel' => ['ancient steel'], 'mesh kaha rogh' => ['mesh kaha rogh'], "za'kalortith" => ["za'kalortith"],
					"uth'byth" => ["uth'byth"], "uth'morc" => ["uth'morc"], "uth'amon" => ["uth'amon"], "uth'maer" => ["uth'maer"],
					"uth'doon" => ["uth'doon"], 'zatragil' => ['zatragil'], 'name' => ['name'], 'humans' => ['humans', 'human'],
					'orcs' => ['orcs', 'orc'], 'elves' => ['elves', 'elf'], 'minotaurs' => ['minotaurs', 'minotaur'],
					'dwarfs' => ['dwarfs', 'dwarves', 'dwarf'], "ab'dendriel" => ["ab'dendriel"], 'cyclops' => ['cyclops'],
					'tibia' => ['tibia'], "lil' lil'" => ["lil' lil'", "li'l li'l"], 'teshial' => ['teshial', 'cenath', 'deraisim', 'kuridai'],
					'excalibug' => ['excalibug'], 'magic sword' => ['magic sword'],
					'gods' => ['gods', 'god'], 'big old one' => ['big old one'],
					// (his weapon questions, "Do li'l one want to trade a fire sword?" and six more, are in his quest code:
					// each one replaces the trade he asked about before, review M2)
				],
				'greetFrom' => 'hi', 'farewellFrom' => 'bye',
				'n3Test' => true, // in Ab'Dendriel, no monsters near: the generated n3 test greets him with hi
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Ab\'Dendriel/A_Sweaty_Cyclops.txt; copy in deploy/n3/src/friends_traders): his topics, greeting and goodbye (P0-C1); the forging, the favour, melting and the amulet stay in his quest code',
			],
			'Marina' => [
				'name' => 'Marina',
				'topics' => [
					'visitor' => ['visitor'], 'job' => ['job'], 'beautiful' => ['beautiful'], 'beauty' => ['beauty'],
					'calassa' => ['calassa'], 'comb' => ['comb'], 'djinn' => ['djinn'], 'people' => ['people'],
					'obligation' => ['obligation'], 'cult' => ['cult'], 'eleonore' => ['eleonore'], 'ferumbras' => ['ferumbras'],
					'governor' => ['governor'], 'king' => ['king'], 'liberty bay' => ['liberty bay'],
					'loveless' => ['loveless', 'theodore'], 'magic currents' => ['magic currents'], 'mermaid' => ['mermaid'],
					'pirate' => ['pirate', 'pirates'], 'pretty' => ['pretty'], 'quara' => ['quara'], 'spider' => ['spider'],
					'thais' => ['thais'], 'venore' => ['venore'], 'voodoo' => ['voodoo'], 'wyrmslicer' => ['wyrmslicer'],
				],
				'farewellFrom' => 'bye',
				'n3Test' => true, // on Meriana, no monsters at her place: the generated n3 test greets her with hi
				'source' => 'CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Liberty_Bay/Meriana/Marina.txt; copy in deploy/n3/src/friends_traders): her topics and goodbye (P0-C1); the yarn, the silk, the honeycombs, the date, Striker and the turtles stay in her quest code (they depend on the player)',
			],
		],
	],
];

$group = $argv[1] ?? '';
if (!isset($groups[$group])) {
	fwrite(STDERR, "usage: php p0c1_build.php " . implode('|', array_keys($groups)) . "\n");
	exit(2);
}

// a word the NPC file already answers outside the N3 block (an addKeyword or a MsgContains with that word): its own
// code keeps it (quest, shop and trade code must not be shadowed)
function ownWords(string $file): array
{
	$lua = __DIR__ . '/../../server/data-otservbr-global/npc/' . $file;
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

$spec = [
	'city' => $groups[$group]['city'],
	'note' => "Built by deploy/n3/p0c1_build.php $group from CipSoft's transcripts in deploy/n3/src/{$groups[$group]['src']} (P0-C1, quest lane 1, 2026-10-07): the plain topics only; the quest steps and the trades are in each NPC's quest code, tested by the batch's quest tests (dj_*, ft_*). Edit the build script, not this file.",
	'npcs' => [],
];
$luaLines = [];
$skipped = [];
foreach ($groups[$group]['npcs'] as $base => $cfg) {
	$path = __DIR__ . "/src/{$groups[$group]['src']}/$base.txt";
	$file = $cfg['file'] ?? (strtolower(str_replace(' ', '_', $cfg['name'])) . '.lua');
	$own = ownWords($file);
	$ex = exchanges($path, $cfg['name']);
	$entry = ['name' => $cfg['name'], 'file' => $file, 'source' => $cfg['source'], 'keywords' => []];
	if (empty($cfg['n3Test'])) {
		$entry['skipTest'] = true;
	}
	$lines = [];
	foreach ($cfg['topics'] as $key => $words) {
		$keep = array_values(array_filter($words, fn($w) => !in_array(strtolower($w), $own, true)));
		foreach (array_diff($words, $keep) as $w) {
			$skipped[] = "{$cfg['name']}: \"$w\" (its own code answers it)";
		}
		if (!$keep) {
			continue;
		}
		[$tkey, $nth] = array_pad(explode('#', (string)$key), 2, '1');
		$kw = ['words' => $keep, 'text' => answer($ex, $tkey, $path, (int)$nth)];
		$lines[] = [$keep[0], $kw['text']];
		foreach ($cfg['children'][$key] ?? [] as $childWord => [$childKey, $nth]) {
			$child = ['words' => [$childWord], 'text' => answer($ex, $childKey, $path, $nth)];
			$kw['children'][] = $child;
		}
		foreach ($kw['children'] ?? [] as $i => $child) {
			if ($i > 0) {
				$lines[] = [$keep[0], $kw['text']];
			}
			$lines[] = [$child['words'][0], $child['text']];
		}
		$entry['keywords'][] = $kw;
	}
	// greeting and goodbyes from the transcript ("hi"; "bye": the farewell, then the walk-away line when there are two)
	if (isset($cfg['greetFrom'])) {
		$entry['greet'] = explode("\n", answer($ex, $cfg['greetFrom'], $path))[0];
	}
	if (isset($cfg['farewellFrom'])) {
		$bye = explode("\n", answer($ex, $cfg['farewellFrom'], $path));
		$entry['farewell'] = $bye[0];
		if (isset($bye[1])) {
			$entry['walkaway'] = $bye[1];
		}
	}
	if (isset($cfg['extra'])) {
		$entry = array_merge($entry, $cfg['extra']);
	}
	$spec['npcs'][] = $entry;
	$luaLines[$cfg['name']] = $lines;
}

// the keyword highlights (owner D108; playtest chat A, part A2): CipSoft's marks where TibiaWiki records the line, else
// the NPC's own words (tools/npc-audit/n3-marks-lib.php); n3-apply refuses a spec without them. The quest tests' lines
// below are the marked ones, as the NPCs say them.
require_once dirname(__DIR__, 2) . '/tools/npc-audit/n3-marks-lib.php';
[$spec, $markProblems] = n3m_mark_spec($spec, dirname(__DIR__, 2));
foreach ($markProblems as $mp) {
	fwrite(STDERR, "highlights: $mp\n");
}
$luaLines = [];
foreach ($spec['npcs'] as $e) {
	$lines = [];
	foreach ($e['keywords'] as $kw) {
		$lines[] = [$kw['words'][0], $kw['text']];
		foreach ($kw['children'] ?? [] as $i => $child) {
			if ($i > 0) {
				$lines[] = [$kw['words'][0], $kw['text']];
			}
			$lines[] = [$child['words'][0], $child['text']];
		}
	}
	$luaLines[$e['name']] = $lines;
}
$json = json_encode($spec, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "\n";
file_put_contents(__DIR__ . "/{$groups[$group]['spec']}.json", $json);

// the same lines for the quest tests: { [npc] = { { said, answer (message parts joined with spaces, as heard) } } }
function luaStr(string $s): string
{
	return '"' . str_replace(["\\", '"', "\n"], ["\\\\", '\\"', '\\n'], $s) . '"';
}
$out = ["-- Tool: generated data (deploy/n3/p0c1_build.php); not a check.", "-- The plain topics ($group), as deploy/n3/{$groups[$group]['spec']}.json gives them to the NPC files (generated by",
	"-- deploy/n3/p0c1_build.php $group: edit the build script, not this file). Used by the batch's quest tests.",
	'return {'];
foreach ($luaLines as $name => $lines) {
	$out[] = "\t[" . luaStr($name) . '] = {';
	foreach ($lines as [$said, $text]) {
		$out[] = "\t\t{ " . luaStr($said) . ', ' . luaStr(str_replace("\n", ' ', $text)) . ' },';
	}
	$out[] = "\t},";
}
$out[] = '}';
// (the djinns only: Friends and Traders' NPCs greet with "hi", so the generated n3 test checks their lines)
if ($groups[$group]['src'] === 'djinn') {
	file_put_contents(__DIR__ . "/../tests/dj_n3_$group.lua", implode("\n", $out) . "\n");
	echo "written deploy/tests/dj_n3_$group.lua\n";
}

echo "written deploy/n3/{$groups[$group]['spec']}.json: " . count($spec['npcs']) . " NPCs\n";
foreach ($skipped as $s) {
	echo "  kept by the NPC's code: $s\n";
}
