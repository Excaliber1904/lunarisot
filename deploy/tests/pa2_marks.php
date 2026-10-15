<?php
// The N3 keyword highlights (playtest chat A, part A2; owner D108, 2026-10-14): tools/npc-audit/n3-marks-lib.php's
// rules and tools/npc-audit/n3-marks.php / n3-apply.php end to end, without a server. The owner's playtest: our N3 NPCs
// highlighted no word (s2ward's transcripts are client logs with the braces removed), so a player could not see which
// words go on (Milos' "notes"). D108: CipSoft's marks where TibiaWiki records them, else the NPC's own words ("ours").
//   1. n3m_put_marks: the first whole word outside a mark, a name's 's, the longer run first, "{trade}" only in "ask me
//      for a trade";
//   2. n3m_source_of: a line TibiaWiki records with marks decides its part (marks of every page that has it); a line without
//      a mark does not;
//   3. n3m_mark_text: CipSoft's marks alone in a decided part; ours leaves out the topic just asked, marks a word once
//      an answer (none where CipSoft marks it in another part) and never beside another mark; the spec's own braces
//      kept and listed;
//   4. n3m_mark_entry: no word of ours in a line that ends the talk; a dialogue question's own answers only; the
//      entry's test lines (answers and a Lua check's string) follow their texts; a text marked two ways is a problem;
//   5. the spec file is edited where each string is (its own escapes kept: PowerShell's '), its "ours" list after
//      the NPC's name;
//   6. end to end in a scratch repository: n3-apply refuses a spec without its marks (the old n3-apply wrote it: the
//      check that fails on the old code), n3-marks apply marks it and nothing else, again changes nothing, the check
//      passes and n3-apply writes the marked lines; an unlisted or a missing mark, or a page never looked up, fails it.
// Usage: tools\php\php.exe deploy\tests\pa2_marks.php [<the n3-apply.php to test>]
// Run by deploy/tests/tools-suite.ps1. Exit code 1 on a failure.
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$apply = $argv[1] ?? ($root . '/tools/npc-audit/n3-apply.php');
$php = $root . '/tools/php/php.exe';
require $root . '/tools/npc-audit/n3-marks-lib.php';
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
function removeTree(string $dir): void
{
	if (!is_dir($dir)) {
		return;
	}
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
		$f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname());
	}
	rmdir($dir);
}
$w = fn(string ...$list): array => array_map('n3m_words', $list);

// 1. n3m_put_marks
[$p] = n3m_put_marks("Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?", $w('crunor', 'warehouse'));
check($p === "Salutation, |PLAYERNAME|! What brings you to {Crunor}'s Finest {Warehouse}?", "1. a name's 's stays outside its mark: $p");
[$p] = n3m_put_marks('the demon hunter outfit and the hunter outfit', $w('hunter', 'demon hunter'));
check($p === 'the {demon hunter} outfit and the {hunter} outfit', "1. the longer run first, the shorter one where it stands alone: $p");
[$p, $missing] = n3m_put_marks('the {demon hunter} outfit', $w('hunter'));
check($p === 'the {demon hunter} outfit' && $missing === ['hunter'], '1. never a mark inside a mark');
[$p] = n3m_put_marks('I trade with all. Ask me for a trade.', $w('trade'), N3M_PHRASED['trade']);
check($p === 'I trade with all. Ask me for a {trade}.', "1. trade only in \"ask me for a trade\": $p");
[$p, $missing] = n3m_put_marks('Do you want to trade?', $w('trade'), N3M_PHRASED['trade']);
check($p === 'Do you want to trade?' && $missing === ['trade'], '1. not in "want to trade" (CipSoft leaves it)');
[$p] = n3m_put_marks("Let's trade, then.", $w('trade'), N3M_PHRASED['trade']);
check($p === "Let's {trade}, then.", "1. \"let's trade\": $p");
// (Paladin Narai's greeting: the N3 regression of 2026-10-15 heard "you're a |{VOCATION}| now")
[$p, $missing] = n3m_put_marks("Hello |PLAYERNAME|! As I can see, you're a |VOCATION| now.", $w('vocation'));
check($p === "Hello |PLAYERNAME|! As I can see, you're a |VOCATION| now." && $missing === ['vocation'], "1. never a mark inside a placeholder: $p");
[$p] = n3m_put_marks("You're a |VOCATION| now. A vocation is a choice.", $w('vocation'));
check($p === "You're a |VOCATION| now. A {vocation} is a choice.", "1. the word's next occurrence outside the placeholder: $p");

// 2. n3m_source_of
$page = "Talia: Salutation, ''Player''! What brings you to {Crunor}'s Finest {Warehouse}?<br>\n''Player'': '''job'''<br>\nTalia: I keep the warehouse.<br>\n";
$other = "Talia: I keep the '''warehouse'''.<br>\n";
$sets = [n3m_npc_lines($page)];
[$line, $marks, $decided] = n3m_source_of("Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?", $sets);
check($decided && $marks === $w('crunor', 'warehouse'), '2. a line recorded with marks decides its part');
[, , $decided] = n3m_source_of('I keep the warehouse.', $sets);
check(!$decided, '2. a line recorded without a mark does not (an old transcript line)');
[, $marks, $decided] = n3m_source_of('I keep the warehouse.', [n3m_npc_lines($page), n3m_npc_lines($other)]);
check($decided && $marks === $w('warehouse'), '2. the marks of every page that has the line');
check(n3m_npc_lines("''Player'': '''job'''<br>\n") === [], "2. the player's bold words are not NPC lines");

// 3. n3m_mark_text
$ours = [];
$t = n3m_mark_text("Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?", $sets, $w('salutation', 'brings'), $ours);
check($t === "Salutation, |PLAYERNAME|! What brings you to {Crunor}'s Finest {Warehouse}?" && $ours === [], '3. a decided part: CipSoft\'s marks alone');
$ours = [];
$t = n3m_mark_text('We have the knight outfit and the hunter outfit.', [], $w('outfit', 'knight', 'hunter'), $ours, [n3m_words('free outfit')]);
check($t === 'We have the {knight} outfit and the {hunter} outfit.', "3. not the topic just asked (\"free outfit\"): $t");
$ours = [];
$t = n3m_mark_text("The knight is strong.\nEvery knight is brave.", [], $w('knight'), $ours);
check($t === "The {knight} is strong.\nEvery knight is brave.", '3. a word once an answer, in its first part');
$ours = [];
$t = n3m_mark_text('the nightmare knight outfit', [], $w('knight', 'nightmare'), $ours);
check($t === 'the {nightmare} knight outfit', "3. never two marks side by side: $t");
$ours = [];
$t = n3m_mark_text('Ask me about the {stars}.', [], $w('moon'), $ours);
check($t === 'Ask me about the {stars}.' && $ours === ['stars'], "3. the spec's own braces kept and listed as ours");
$ours = [];
$t = n3m_mark_text('I keep the warehouse and its goods.', $sets, $w('goods'), $ours);
check($t === 'I keep the warehouse and its {goods}.' && $ours === ['goods'], '3. a part recorded without a mark takes ours');
// (playtest chat A, A4: Daniel Steelsoul's "another problem: Cormaya. ..." before CipSoft's "The curse reached {Cormaya}")
$ours = [];
$t = n3m_mark_text("My warehouse is the finest. ...\nSalutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?", $sets, $w('warehouse'), $ours);
check($t === "My warehouse is the finest. ...\nSalutation, |PLAYERNAME|! What brings you to {Crunor}'s Finest {Warehouse}?" && $ours === [], "3. a word CipSoft marks in a later part of the answer: no mark of ours for it in an earlier part: $t");

$aw = array_map(fn($x) => implode(' ', $x), n3m_answered_words(['name' => 'X', 'file' => 'none.lua', 'keywords' => [['words' => ['information'], 'text' => '.'], ['words' => ['free', 'all'], 'text' => '.'], ['words' => ['hunter'], 'text' => '.']]], $root . '/no-such-repo'));
check($aw === ['hunter'], '3. words CipSoft leaves plain where it marks a line (information, free, all) are not ours: ' . implode(', ', $aw));
// 4. n3m_mark_entry (no repository: no NPC file, no page)
$entry = [
	'name' => 'Test Npc', 'file' => 'no_such_npc_file.lua',
	'greet' => 'Hello! Ask me about the knight.',
	'farewell' => 'Good bye, knight.',
	'keywords' => [
		['words' => ['knight'], 'text' => 'A knight fights with a sword.'],
		['words' => ['sword'], 'text' => 'A sword for a knight.'],
		['words' => ['blade'], 'text' => 'A sword for a knight.'],
	],
	'dialogue' => [
		'greet' => ['none' => 'Welcome! Do you want to hear about our vocation?'],
		'entries' => [['words' => ['vocation'], 'text' => 'The short or the detailed version?', 'next' => 'lecture']],
		'states' => ['lecture' => ['answers' => [
			['words' => ['short'], 'text' => 'In short: the knight fights.', 'close' => true],
			['words' => ['detailed', 'long'], 'text' => 'Knights fight up close. Shall I go on, short or detailed?', 'next' => 'lecture'],
		]]],
	],
	'test' => [
		['knight', 'A knight fights with a sword.'],
		['sword', 'A sword for a knight.'],
		['vocation', ['lua' => 'function(a) return a[1] == "The short or the detailed version?" end']],
	],
];
$marked = $entry;
$problems = n3m_mark_entry($marked, [], $root . '/no-such-repo', []);
check($marked['greet'] === 'Hello! Ask me about the {knight}.', '4. the greeting takes the NPC\'s words: ' . $marked['greet']);
check($marked['farewell'] === 'Good bye, knight.', '4. no word of ours in a line that ends the talk (the farewell)');
check($marked['keywords'][0]['text'] === 'A knight fights with a {sword}.', '4. a keyword\'s answer: ' . $marked['keywords'][0]['text']);
check($marked['dialogue']['entries'][0]['text'] === 'The {short} or the {detailed} version?', '4. a dialogue question: its own answers marked: ' . $marked['dialogue']['entries'][0]['text']);
check($marked['dialogue']['states']['lecture']['answers'][0]['text'] === 'In short: the knight fights.', '4. a dialogue answer that closes the talk: no mark');
check($marked['dialogue']['states']['lecture']['answers'][1]['text'] === 'Knights fight up close. Shall I go on, {short} or detailed?', '4. a question\'s answer leading back to it: the other answers, not its own words ("detailed"): ' . $marked['dialogue']['states']['lecture']['answers'][1]['text']);
check($marked['dialogue']['greet']['none'] === 'Welcome! Do you want to hear about our {vocation}?', '4. a dialogue greeting without a question of its own: the words that start the questions: ' . $marked['dialogue']['greet']['none']);
check(($marked['ours'] ?? []) === ['detailed', 'knight', 'short', 'sword', 'vocation'], '4. the "ours" list: ' . implode(', ', $marked['ours'] ?? []));
check($marked['test'][0][1] === 'A knight fights with a {sword}.', '4. a test line follows its text');
check($marked['test'][2][1]['lua'] === 'function(a) return a[1] == "The {short} or the {detailed} version?" end', '4. a Lua check\'s string follows its text');
// the same text under two keywords, marked two ways ("knight" left out under "sword" only): told apart by the word
check($marked['keywords'][1]['text'] === 'A {sword} for a knight.' || $marked['keywords'][1]['text'] === 'A sword for a {knight}.', '4. a text under the topic "sword": ' . $marked['keywords'][1]['text']);
check($problems === [] && $marked['test'][1][1] === $marked['keywords'][1]['text'], '4. a test line of a text marked two ways: the one its word asks for (' . implode('; ', $problems) . ')');
$twice = $entry;
$twice['test'][1][0] = 'nothing';
$problems = n3m_mark_entry($twice, [], $root . '/no-such-repo', []);
check(count($problems) === 1 && str_contains($problems[0], 'marked two ways'), '4. ... and a problem when its word does not tell: ' . implode('; ', $problems));

// 5. the file is edited where each string is
$raw = "{\n    \"npcs\":  [\n                 {\n                     \"name\":  \"Talia\",\n                     \"greet\":  \"It\\u0027s the warehouse \\ud83d\\ude00\\nyes\"\n                 }\n             ]\n}";
$spans = n3m_json_spans($raw);
$key = "npcs\x1f0\x1fgreet";
$old = json_decode(substr($raw, $spans[$key][0], $spans[$key][1] - $spans[$key][0]));
$new = n3m_raw_with_braces(substr($raw, $spans[$key][0], $spans[$key][1] - $spans[$key][0]), $old, str_replace('warehouse', '{warehouse}', $old));
check($new === "\"It\\u0027s the {warehouse} \\ud83d\\ude00\\nyes\"", "5. PowerShell's escapes kept: $new");
check(n3m_raw_with_braces('"abc"', 'abc', 'abd') === null, '5. anything but added braces is refused');
$edit = n3m_ours_edit($raw, $spans, ['npcs', '0'], ['warehouse']);
$withOurs = substr_replace($raw, $edit[2], $edit[0], $edit[1] - $edit[0]);
$decoded = json_decode($withOurs, true);
check(($decoded['npcs'][0]['ours'] ?? null) === ['warehouse'] && str_contains($withOurs, "\"name\":  \"Talia\",\n                     \"ours\": [\"warehouse\"],\n"), '5. the "ours" list on its own line after the name, indented as it');
$compact = '{"templates":{"guard":{"greet":"Hi."}},"npcs":[{"name":"A","greet":"Hi."}]}';
$s2 = n3m_json_spans($compact);
$e1 = n3m_ours_edit($compact, $s2, ['templates', 'guard'], ['x']);
$e2 = n3m_ours_edit($compact, $s2, ['npcs', '0'], ['y']);
$both = $compact;
foreach ([$e2, $e1] as $e) {
	$both = substr_replace($both, $e[2], $e[0], $e[1] - $e[0]);
}
$d2 = json_decode($both, true);
check(($d2['templates']['guard']['ours'] ?? null) === ['x'] && ($d2['npcs'][0]['ours'] ?? null) === ['y'] && $d2['npcs'][0]['greet'] === 'Hi.', '5. a template\'s list before its first key; one-line JSON too');

// 6. end to end in a scratch repository
$repo = sys_get_temp_dir() . '/pa2-marks-' . getmypid();
removeTree($repo);
foreach (['server/data-otservbr-global/npc', 'deploy/server-overrides/data-otservbr-global/npc', 'deploy/tests', 'deploy/n3/src/tibiawiki'] as $d) {
	@mkdir("$repo/$d", 0777, true);
}
file_put_contents("$repo/deploy/n3/src/tibiawiki/Talia__Transcripts.wiki", $page);
file_put_contents("$repo/deploy/n3/src/tibiawiki/SOURCES.tsv", "title\tpage\trevision\ttimestamp\tsha256\nTalia/Transcripts\tTalia/Transcripts\t1\t2026-10-14T00:00:00Z\t" . hash('sha256', $page) . "\nBorin/Transcripts\t\tmissing\t2026-10-14T00:00:00Z\t\n");
$lua = fn(string $name, string $extra) => "local npcConfig = { name = \"$name\" }\n$extra\nlocal keywordHandler = KeywordHandler:new()\nlocal npcHandler = NpcHandler:new(keywordHandler)\nnpcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)\n";
foreach (['server', 'deploy/server-overrides'] as $base) {
	file_put_contents("$repo/$base/data-otservbr-global/npc/talia.lua", $lua('Talia', "npcConfig.shop = {\n\t{ itemName = \"torch\", clientId = 2920, buy = 2 },\n}"));
	file_put_contents("$repo/$base/data-otservbr-global/npc/borin.lua", $lua('Borin', "-- quests:\nlocal function x(message) return MsgContains(message, \"mission\") end"));
}
$specRaw = <<<'JSON'
{
	"city": "Marks test",
	"npcs": [
		{
			"name": "Talia",
			"greet": "Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?",
			"farewell": "Good bye. Come back to the warehouse.",
			"keywords": [
				{ "words": ["warehouse"], "text": "This is the warehouse. Ask me for a trade if you want my goods." },
				{ "words": ["goods"], "text": "Goods from Crunor's warehouse." }
			]
		},
		{
			"name": "Borin",
			"greet": "Hello. I have a mission for brave souls.",
			"keywords": [{ "words": ["job"], "text": "I give a mission now and then." }]
		}
	]
}
JSON;
file_put_contents("$repo/deploy/n3/marks.json", $specRaw);
$run = function (string $script, string ...$args) use ($php): array {
	$cmd = '"' . $php . '" "' . $script . '"';
	foreach ($args as $a) {
		$cmd .= ' "' . $a . '"';
	}
	exec($cmd . ' 2>&1', $out, $code);
	return [$code, implode("\n", $out)];
};
$marksTool = $root . '/tools/npc-audit/n3-marks.php';
$spec = "$repo/deploy/n3/marks.json";
[$code, $out] = $run($apply, $repo, $spec);
check($code !== 0 && !is_file("$repo/deploy/tests/n3_marks_test.lua") && !str_contains((string)file_get_contents("$repo/server/data-otservbr-global/npc/talia.lua"), 'N3 BEGIN'), '6. n3-apply refuses a spec without its marks and writes nothing (exit ' . $code . ')');
[$code, $out] = $run($marksTool, 'apply', $repo, $spec);
$markedRaw = (string)file_get_contents($spec);
$m = json_decode($markedRaw, true);
check($code === 0 && $m['npcs'][0]['greet'] === "Salutation, |PLAYERNAME|! What brings you to {Crunor}'s Finest {Warehouse}?", '6. n3-marks apply: TibiaWiki\'s marks in the greeting (' . str_replace("\n", '; ', $out) . ')');
check($m['npcs'][0]['keywords'][0]['text'] === 'This is the warehouse. Ask me for a {trade} if you want my {goods}.', '6. ours: the shop\'s "trade" and a word it answers, not the topic asked: ' . $m['npcs'][0]['keywords'][0]['text']);
check($m['npcs'][0]['farewell'] === 'Good bye. Come back to the warehouse.', '6. the farewell has no mark of ours');
check($m['npcs'][1]['greet'] === 'Hello. I have a {mission} for brave souls.' && ($m['npcs'][1]['ours'] ?? []) === ['mission'], '6. a word its own Lua answers (MsgContains): ' . $m['npcs'][1]['greet']);
$strip = function ($v) use (&$strip) {
	if (is_string($v)) {
		return str_replace(['{', '}'], '', $v);
	}
	if (is_array($v)) {
		unset($v['ours']);
		return array_map($strip, $v);
	}
	return $v;
};
check($strip(json_decode($specRaw, true)) === $strip($m), '6. nothing else in the spec changed');
check($m['npcs'][0]['keywords'][1]['text'] === "Goods from Crunor's {warehouse}.", '6. another topic\'s answer marks "warehouse": ' . $m['npcs'][0]['keywords'][1]['text']);
check(str_contains($markedRaw, "\t\t\t\"name\": \"Talia\",\n\t\t\t\"ours\": [\"goods\",\"trade\",\"warehouse\"],\n\t\t\t\"greet\""), '6. the file keeps its own layout (tabs), the list after the name');
[$code, $out] = $run($marksTool, 'apply', $repo, $spec);
check($code === 0 && str_contains($out, 'same     marks.json') && (string)file_get_contents($spec) === $markedRaw, '6. apply again changes nothing');
[$code, $out] = $run($marksTool, 'check', $repo, $spec);
check($code === 0, '6. the check passes (' . str_replace("\n", '; ', $out) . ')');
[$code, $out] = $run($apply, $repo, $spec);
$talia = (string)file_get_contents("$repo/server/data-otservbr-global/npc/talia.lua");
$test = (string)@file_get_contents("$repo/deploy/tests/n3_marks_test.lua");
check($code === 0 && str_contains($talia, "{Crunor}'s Finest {Warehouse}?") && str_contains($talia, 'Ask me for a {trade}'), '6. n3-apply writes the marked lines into the NPC file');
check(str_contains($test, "What brings you to {Crunor}'s Finest {Warehouse}?"), '6. and the test expects them word for word, braces kept');
// a hand-added unlisted mark, a missing one, a page never looked up
$bad = json_decode($markedRaw, true);
$bad['npcs'][1]['keywords'][0]['text'] = 'I give a {mission} now and {then}.';
file_put_contents($spec, json_encode($bad, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
[$code, $out] = $run($marksTool, 'check', $repo, $spec);
check($code !== 0 && str_contains($out, 'UNLISTED') && str_contains($out, '{then}'), '6. a mark that is neither TibiaWiki\'s nor ours fails the check');
[$code] = $run($apply, $repo, $spec);
check($code !== 0, '6. ... and n3-apply refuses it');
$bad = json_decode($markedRaw, true);
$bad['npcs'][0]['greet'] = "Salutation, |PLAYERNAME|! What brings you to {Crunor}'s Finest Warehouse?";
file_put_contents($spec, json_encode($bad, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
[$code, $out] = $run($marksTool, 'check', $repo, $spec);
check($code !== 0 && str_contains($out, 'MISSING') && str_contains($out, '{warehouse}'), '6. a mark TibiaWiki records but the line lacks fails the check');
$bad = json_decode($markedRaw, true);
$bad['npcs'][1]['greet'] = 'Hello. I have a mission for brave souls.';
file_put_contents($spec, json_encode($bad, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE));
[$code, $out] = $run($marksTool, 'check', $repo, $spec);
check($code !== 0 && str_contains($out, 'UNMARKED') && str_contains($out, 'Borin'), '6. a word the rules mark left unmarked fails the check (a build script\'s new spec)');
file_put_contents($spec, $markedRaw);
file_put_contents("$repo/deploy/n3/src/tibiawiki/SOURCES.tsv", "title\tpage\trevision\ttimestamp\tsha256\nTalia/Transcripts\tTalia/Transcripts\t1\t2026-10-14T00:00:00Z\t" . hash('sha256', $page) . "\n");
[$code, $out] = $run($marksTool, 'check', $repo, $spec);
check($code !== 0 && str_contains($out, 'NOT LOOKED UP') && str_contains($out, 'Borin'), '6. an NPC whose pages were never looked up fails the check');

// 7. a quest library's own lines: CipSoft's marks where TibiaWiki records the line, in both copies
$lits = n3m_lua_strings("-- \"a comment line here\"\nlocal a = \"It's the \\\"warehouse\\\"\\n\" .. 'two'\nlocal b = [[a long string]]\n--[[ \"in a block\" ]]\nlocal c = \"end\"");
check(array_column($lits, 2) === ["It's the \"warehouse\"\n", 'two', 'end'], '7. the literals outside comments and long strings, escapes read: ' . json_encode(array_column($lits, 2)));
check(n3m_lua_raw_with_braces('"It\'s the \\"warehouse\\""', "It's the \"warehouse\"", "It's the \"{warehouse}\"") === '"It\'s the \\"{warehouse}\\""', '7. a literal keeps its escapes');
$libRel = 'data-otservbr-global/lib/quests/marks_test.lua';
$lib = "-- LunarisOT test\nMarksTest = {\n\tgreet = { \"Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?\" },\n\tother = { \"Nothing to mark in this line at all.\" },\n}\n";
foreach (['server', 'deploy/server-overrides'] as $base) {
	@mkdir(dirname("$repo/$base/$libRel"), 0777, true);
	file_put_contents("$repo/$base/$libRel", $lib);
}
[$code, $out] = $run($marksTool, 'lua-check', $repo, "server/$libRel");
check($code !== 0 && str_contains($out, 'MISSING'), '7. lua-check: a line TibiaWiki records with marks but ours lacks');
[$code, $out] = $run($marksTool, 'lua', $repo, "server/$libRel");
$after = (string)file_get_contents("$repo/server/$libRel");
check($code === 0 && str_contains($after, "What brings you to {Crunor}'s Finest {Warehouse}?\" }") && str_contains($after, '"Nothing to mark in this line at all."'), '7. lua: the line marked, the other as it was (' . str_replace("\n", '; ', $out) . ')');
check($after === (string)file_get_contents("$repo/deploy/server-overrides/$libRel"), '7. both copies the same');
[$code, $out] = $run($marksTool, 'lua-check', $repo, "server/$libRel");
check($code === 0, '7. lua-check passes after');
file_put_contents("$repo/deploy/server-overrides/$libRel", $lib);
[$code, $out] = $run($marksTool, 'lua', $repo, "server/$libRel");
check($code !== 0 && str_contains($out, 'REFUSED') && (string)file_get_contents("$repo/server/$libRel") === $after, '7. copies that differ: refused, nothing written');
removeTree($repo);
echo $failed ? "pa2_marks: $failed failed\n" : "pa2_marks: all passed\n";
exit($failed ? 1 : 0);
