<?php
// N3 (NPC dialogue, deploy/LAUNCH-PLAN.md): writes the dialogue of a city batch from its spec (deploy/n3/<city>.json)
// into the NPC files - server/ and deploy/server-overrides/ - and writes the batch test deploy/tests/n3_<city>.lua.
//   tools\php\php.exe tools\npc-audit\n3-apply.php <repo> deploy\n3\venore.json [--dry-run]
// A spec's texts carry the words the NPC highlights, {word} (D108): tools/npc-audit/n3-marks.php fetch, then apply,
// before this tool, which refuses a spec whose marks are missing or unlisted (n3m_check_spec).
// Spec, per NPC (texts as in the transcript; a line break splits an answer into several messages like CipSoft's NPCs;
// "|PLAYERNAME|" and "|TIME|" are filled in by the NPC library):
//   name       the name players see (npcConfig.name); file: the npc/*.lua file (default: name in lower case, "_")
//   greet      greeting ("|PLAYERNAME|" = the player's name); farewell, walkaway: the goodbye lines
//   busy       too busy to talk: this line answers a greeting and no conversation starts (addBusyGreetKeyword)
//   silent     true: never answers (no greeting words)
//   any        answers anything said after the greeting with this line and ends the talk (no farewell word)
//   default    answers a word it has no answer for with this line (the talk goes on)
//   greetWords more words that greet it (with the greeting); farewellWords: [ { "word": "asha thrazi", "text": "..." } ]
//   extraKeywords  keywords of this NPC on top of its template's
//   keywords   [ { "words": ["dog races", "dograces"], "text": "..." } ]  (each word a whole-word keyword); a question
//              gets "children": [ { "words": ["yes"], "text": "..." }, ... ] (answers that only count right after it)
//   voices     lines the NPC says on its own (added only when the file has none)
//   healer     heals like the temple NPCs (fire, poison, energy, below 40 health); the value: its line when not hurt
//   guard      punishes swearing in a conversation (custom_modules.lua TownGuard: "Take this!", a burn; the talk goes on)
//   template   name of an entry in the spec's "templates" whose fields this NPC shares (e.g. a city's guards)
//   dialogue   a greeting by the player's vocation and questions answered step by step (yes/no chains, quizzes, an
//              item handed over): IsleOfDestiny.dialogue (data-otservbr-global/lib/others/isle_of_destiny.lua says
//              the format); its answers come before the keywords
//   test       extra test lines [ ["say", "expected answer" or false or { "lua": "function(answers, bot) ... end" }] ];
//              skipTest: true leaves the NPC out of the test; handWritten: true = only the test lines (the NPC file is by hand)
//   testAt     [x, y, z]: where the test's bot stands instead of beside the NPC (n3_lib's `at`), for an NPC whose
//              squares around it run a step-in script the bot must not trigger (testAtWhy says which; playtest chat A)
// The generated block sits between "-- N3 BEGIN" and "-- N3 END" right before the FocusModule line; running the tool
// again replaces it. A deploy/server-overrides copy that differs from server/ (before the change) is never overwritten.
declare(strict_types=1);

$repo = rtrim($argv[1] ?? '', '\\/');
$specFile = $argv[2] ?? '';
$dry = in_array('--dry-run', $argv, true);
if ($repo === '' || !is_file($specFile)) {
	fwrite(STDERR, "usage: php n3-apply.php <repo> <deploy/n3/city.json> [--dry-run]\n");
	exit(2);
}
$spec = json_decode((string)file_get_contents($specFile), true, 512, JSON_THROW_ON_ERROR);
// the keyword highlights first (owner D108; playtest chat A, part A2, 2026-10-14): no NPC file or test is written from
// a spec whose marks are not right (tools/npc-audit/n3-marks.php check); n3-marks.php apply puts them in
require __DIR__ . '/n3-marks-lib.php';
$marks = n3m_check_spec($spec, $repo, basename($specFile));
if ($marks !== []) {
	fwrite(STDERR, implode("\n", $marks) . "\nn3-apply: the spec's keyword highlights are not right (" . count($marks) . " problems): run\n"
		. "  tools\\php\\php.exe tools\\npc-audit\\n3-marks.php fetch $repo $specFile   (an NPC whose pages were never looked up)\n"
		. "  tools\\php\\php.exe tools\\npc-audit\\n3-marks.php apply $repo $specFile\nthen n3-apply again\n");
	exit(1);
}
$city = $spec['city'];
$slug = strtolower(preg_replace('/[^a-z0-9]+/i', '_', $city));
$npcDir = 'data-otservbr-global/npc';

function lua(string $s): string
{
	return '"' . str_replace(["\\", '"', "\n"], ["\\\\", '\\"', '\\n'], $s) . '"';
}

// a line break in the spec's text starts a new message, as CipSoft's NPCs do (each part written as in the transcript,
// usually ending in " ...")
function parts(string $text): array
{
	return explode("\n", $text);
}

function luaText(string $text): string
{
	$p = parts($text);
	return count($p) === 1 ? lua($p[0]) : '{ ' . implode(', ', array_map('lua', $p)) . ' }';
}

// a spec value as a Lua value (the "dialogue" tables): texts as luaText, lists and objects as tables
function luaData(mixed $v, string $indent = ''): string
{
	if (is_string($v)) {
		return luaText($v);
	}
	if (is_bool($v)) {
		return $v ? 'true' : 'false';
	}
	if (is_int($v) || is_float($v)) {
		return (string)$v;
	}
	$inner = $indent . "\t";
	$items = [];
	foreach ($v as $k => $x) {
		$value = luaData($x, $inner);
		$items[] = array_is_list($v) ? $value : (preg_match('/^[A-Za-z_]\w*$/', (string)$k) ? $k : '[' . lua((string)$k) . ']') . ' = ' . $value;
	}
	$one = '{ ' . implode(', ', $items) . ' }';
	return $items === [] ? '{}' : (strlen($one) <= 110 && !str_contains($one, "\n") ? $one : "{\n" . $inner . implode(",\n" . $inner, $items) . ",\n" . $indent . '}');
}

// what the test hears: NpcHandler:say gets the parts and the test joins them with spaces
function heard(string $text): string
{
	return str_replace('|PLAYERNAME|', 'Bot Tester 1', implode(' ', parts($text)));
}

$tests = [];
$problems = 0;
foreach ($spec['npcs'] as $npc) {
	// the words it highlights on our own (D108: where no source marks them; its own and its template's), for the owner
	$oursWords = array_values(array_unique(array_merge(isset($npc['template']) ? ($spec['templates'][$npc['template']]['ours'] ?? []) : [], $npc['ours'] ?? [])));
	sort($oursWords);
	// a template (spec "templates") gives shared lines, e.g. a city's guards
	if (isset($npc['template'])) {
		$npc = array_merge($spec['templates'][$npc['template']], $npc);
	}
	// lines of this NPC on top of the template's (e.g. its own name)
	if (isset($npc['extraKeywords'])) {
		$npc['keywords'] = array_merge($npc['extraKeywords'], $npc['keywords'] ?? []);
	}
	// written by hand (the spec only adds its test lines)
	if (!empty($npc['handWritten'])) {
		$tests[] = [$npc['name'], array_map(fn($x) => [$x[0], $x[1]], $npc['test'] ?? [])];
		echo "by hand  {$npc['name']} (test only)\n";
		continue;
	}
	$file = $npc['file'] ?? (strtolower(str_replace(' ', '_', $npc['name'])) . '.lua');
	$path = "$repo/server/$npcDir/$file";
	$override = "$repo/deploy/server-overrides/$npcDir/$file";
	if (!is_file($path)) {
		echo "MISSING  $file\n";
		$problems++;
		continue;
	}
	$before = (string)file_get_contents($path);
	$src = preg_replace('/\n?-- N3 BEGIN.*?-- N3 END\n/s', "\n", $before);
	// a guard gets TownGuard (custom_modules.lua); the old copy-pasted swear check (a burn condition and a message callback
	// that only reacted to a message that was exactly one of the words) goes, but only when that is all the callback does
	if (!empty($npc['guard']) && preg_match('/\nlocal function creatureSayCallback\(npc, creature, type, message\)\n(.*?)\nend\n/s', $src, $cb)
		&& str_contains($cb[1], 'table.contains({ "fuck"') && !preg_match('/MsgContains|MsgFind|getTopic|setTopic|addKeyword/', $cb[1])) {
		$src = str_replace($cb[0], "\n", $src);
		$src = preg_replace('/\nlocal condition = Condition\(CONDITION_FIRE\)\ncondition:setParameter\(CONDITION_PARAM_DELAYED, 1\)\ncondition:addDamage\(10, 1000, -10\)\n/', "\n", $src);
		$src = preg_replace('/^npcHandler:setCallback\(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback\)\n/m', '', $src);
	}
	// the file's own greeting/farewell keyword for a word the spec defines would answer first (keywords registered
	// earlier win): it goes (Lavirias greeted "ashari" with "Greetings, |PLAYERNAME|." instead of the transcript's line)
	foreach ([['addGreetKeyword', $npc['greetWords'] ?? []], ['addFarewellKeyword', array_column($npc['farewellWords'] ?? [], 'word')]] as [$fn, $words]) {
		foreach ($words as $w) {
			$src = preg_replace('/^keywordHandler:' . $fn . '\(\{ ' . preg_quote(lua(strtolower($w)), '/') . ' \}, .*\n/m', '', $src);
		}
	}
	if (!preg_match('/^npcHandler:addModule\(FocusModule:new\(\), npcConfig\.name(, (true|false)){3}\)\s*$/m', $src, $m, PREG_OFFSET_CAPTURE)) {
		echo "NO FOCUS LINE  $file (write this NPC by hand)\n";
		$problems++;
		continue;
	}

	$lines = ['-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/' . basename($specFile) . ': edit the JSON, not this block)'];
	$lines[] = '-- ' . ($npc['source'] ?? 'CipSoft transcript (github.com/s2ward/tibia) and TibiaWiki');
	if ($oursWords !== []) {
		$lines[] = '-- highlights of ours (D108, for the owner to confirm): ' . implode(', ', $oursWords);
	}
	$keywords = $npc['keywords'] ?? [];
	// longer phrases first ("dog races" before "races"), as the first matching keyword answers
	// more greeting words (e.g. the elves' "ashari") and words that end the talk with their own line ("asha thrazi")
	foreach ($npc['greetWords'] ?? [] as $gw) {
		$lines[] = 'keywordHandler:addGreetKeyword({ ' . lua(strtolower($gw)) . ' }, { npcHandler = npcHandler, text = ' . lua($npc['greet']) . ' })';
	}
	foreach ($npc['farewellWords'] ?? [] as $fw) {
		$lines[] = 'keywordHandler:addFarewellKeyword({ ' . lua(strtolower($fw['word'])) . ' }, { npcHandler = npcHandler, text = ' . lua($fw['text']) . ' })';
	}
	$flat = [];
	foreach ($keywords as $k) {
		foreach ($k['words'] as $w) {
			$flat[] = [$w, $k['text'], $k['children'] ?? []];
		}
	}
	usort($flat, fn($a, $b) => strlen($b[0]) <=> strlen($a[0]));
	$node = 0;
	foreach ($flat as [$w, $text, $children]) {
		// whole words only (FocusModule.messageMatcherDefault, MsgContains): the default matcher is a substring search
		$call = 'keywordHandler:addKeyword({ ' . lua(strtolower($w)) . ', callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = ' . luaText($text) . ' })';
		if (!$children) {
			$lines[] = $call;
			continue;
		}
		// a question: its answers ("yes", "no") only count right after it; an answer can ask again (children of children)
		$var = 'n3Question' . (++$node);
		$lines[] = "local $var = $call";
		$emit = function (string $parent, array $children) use (&$emit, &$lines, &$node): void {
			foreach ($children as $child) {
				foreach ($child['words'] as $cw) {
					$params = '{ npcHandler = npcHandler, text = ' . luaText($child['text']) . (empty($child['children']) ? ', reset = true' : '') . ' }';
					$childCall = "$parent:addChildKeyword({ " . lua(strtolower($cw)) . ', callback = FocusModule.messageMatcherDefault }, StdModule.say, ' . $params . ')';
					if (empty($child['children'])) {
						$lines[] = $childCall;
					} else {
						$sub = 'n3Question' . (++$node);
						$lines[] = "local $sub = $childCall";
						$emit($sub, $child['children']);
					}
				}
			}
		};
		$emit($var, $children);
	}
	// the NPC's own trade flag stays (P0-G, 2026-10-07): false means its own code answers "trade" (Sandomo's clusters);
	// the library's trade keyword would answer first and, without a shop, say nothing. ($m[2]: the line's last flag)
	$flags = 'true, true, ' . $m[2][0];
	if (isset($npc['busy'])) {
		$lines[] = 'keywordHandler:addBusyGreetKeyword(' . lua($npc['busy']) . ', npcHandler)';
		$flags = 'false, false, false';
	} elseif (!empty($npc['silent'])) {
		$flags = 'false, false, false';
	} elseif (isset($npc['any'])) {
		$lines[] = 'npcHandler:setAnyMessageAnswer(' . lua($npc['any']) . ')';
		$flags = 'true, false, false';
	}
	if (isset($npc['default'])) {
		$lines[] = 'npcHandler:setDefaultAnswer(' . lua($npc['default']) . ')';
	}
	if (!empty($npc['guard'])) {
		$lines[] = 'TownGuard.listen(npcHandler)';
	}
	// a healer (as the temple NPCs): cures fire, poison and energy, heals a player below 40 health, else its own line
	if (isset($npc['healer'])) {
		$lines[] = 'registerHealKeyword(keywordHandler, npcHandler, "You are burning. Let me quench those flames.", CONDITION_FIRE, CONST_ME_MAGIC_GREEN, nil)';
		$lines[] = 'registerHealKeyword(keywordHandler, npcHandler, "You are poisoned. Let me soothe your pain.", CONDITION_POISON, CONST_ME_MAGIC_RED, nil)';
		$lines[] = 'registerHealKeyword(keywordHandler, npcHandler, "You are electrified, my child. Let me help you to stop trembling.", CONDITION_ENERGY, CONST_ME_MAGIC_GREEN, nil)';
		$lines[] = 'keywordHandler:addKeyword({ "heal" }, StdModule.say, { npcHandler = npcHandler, text = "You are hurt, my child. I will heal your wounds." }, function(player) return player:getHealth() < 40 end, function(player) player:addHealth(40 - player:getHealth()) player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN) end)';
		$lines[] = 'keywordHandler:addKeyword({ "heal" }, StdModule.say, { npcHandler = npcHandler, text = ' . lua($npc['healer']) . ' })';
	}
	foreach (['greet' => 'MESSAGE_GREET', 'farewell' => 'MESSAGE_FAREWELL', 'walkaway' => 'MESSAGE_WALKAWAY'] as $key => $const) {
		if (isset($npc[$key])) {
			$lines[] = "npcHandler:setMessage($const, " . lua($npc[$key]) . ')';
		}
	}
	// after the greeting above: a vocation without a line of its own keeps it
	if (isset($npc['dialogue'])) {
		$lines[] = 'IsleOfDestiny.dialogue(npcHandler, ' . luaData($npc['dialogue']) . ')';
	}
	$lines[] = '-- N3 END';
	$focus = "npcHandler:addModule(FocusModule:new(), npcConfig.name, $flags)";
	$src = substr($src, 0, $m[0][1]) . implode("\n", $lines) . "\n" . $focus . substr($src, $m[0][1] + strlen(rtrim($m[0][0])));

	if (!empty($npc['voices']) && !preg_match('/npcConfig\.voices\s*=/', $src)) {
		$v = "npcConfig.voices = {\n\tinterval = 15000,\n\tchance = 50,\n";
		foreach ($npc['voices'] as $voice) {
			$v .= "\t{ text = " . lua($voice) . " },\n";
		}
		$v .= "}\n\n";
		$src = preg_replace('/^local keywordHandler = KeywordHandler:new\(\)/m', $v . 'local keywordHandler = KeywordHandler:new()', $src, 1);
	}
	$src = preg_replace("/\n{3,}/", "\n\n", $src);

	if (is_file($override) && file_get_contents($override) !== $before && file_get_contents($override) !== $src) {
		echo "REFUSED  $file (the override differs from server/: merge by hand)\n";
		$problems++;
		continue;
	}
	if (!$dry) {
		file_put_contents($path, $src);
		@mkdir(dirname($override), 0777, true);
		file_put_contents($override, $src);
	}
	echo ($src === $before ? 'same     ' : 'written  ') . "$file\n";

	if (empty($npc['skipTest'])) {
		$t = [];
		if (isset($npc['busy'])) {
			$t[] = ['hi', heard($npc['busy'])];
			$t[] = ['bye', false];
		} elseif (!empty($npc['silent'])) {
			$t[] = ['hi', false];
		} else {
			// (a greeting by vocation: any answer, the test lines check each case)
			$greet = $npc['greet'] ?? ($npc['dialogue']['greet']['all'] ?? null);
			$t[] = ['hi', $greet !== null ? heard($greet) : null];
			foreach ($keywords as $k) {
				$t[] = [$k['words'][0], heard($k['text'])];
				// every path through the questions: ask, answer (and answer the follow-up question)
				$paths = function (array $children, array $prefix) use (&$paths): array {
					$out = [];
					foreach ($children as $child) {
						$step = array_merge($prefix, [[$child['words'][0], heard($child['text'])]]);
						$out = array_merge($out, empty($child['children']) ? [$step] : $paths($child['children'], $step));
					}
					return $out;
				};
				foreach ($paths($k['children'] ?? [], []) as $i => $path) {
					if ($i > 0) {
						$t[] = [$k['words'][0], heard($k['text'])];
					}
					foreach ($path as $step) {
						$t[] = $step;
					}
				}
			}
			if (isset($npc['default'])) {
				$t[] = ['flibbertigibbet', heard($npc['default'])];
			}
			if (isset($npc['healer'])) {
				$t[] = ['heal', heard($npc['healer'])];
			}
			foreach ($npc['test'] ?? [] as $extra) {
				$t[] = [$extra[0], is_string($extra[1]) ? heard($extra[1]) : $extra[1]];
			}
			foreach ($npc['greetWords'] ?? [] as $gw) {
				$t[] = ['bye', isset($npc['farewell']) ? heard($npc['farewell']) : null];
				$t[] = [$gw, heard($npc['greet'])];
			}
			foreach ($npc['farewellWords'] ?? [] as $fw) {
				$t[] = [$fw['word'], heard($fw['text'])];
				$t[] = ['hi', heard($npc['greet'])];
			}
			if (isset($npc['any'])) {
				$t[] = ['bye', heard($npc['any'])];
			} elseif (isset($npc['farewell'])) {
				$t[] = ['bye', heard($npc['farewell'])];
			}
			if (!empty($npc['guard'])) {
				// swearing in a conversation: "Take this!" and a burn; the talk goes on (CipSoft: "bye" is still answered)
				$t[] = ['hi', isset($npc['greet']) ? heard($npc['greet']) : null];
				$t[] = ['you stupid IDIOTS', ['lua' => 'function(answers, bot) local said = false for _, a in ipairs(answers) do said = said or a == "Take this!" end local burning = bot ~= nil and bot:getCondition(CONDITION_FIRE) ~= nil return said and burning, table.concat(answers, " | ") .. (burning and " (burning)" or " (not burning)") end']];
				// the farewell (any answer when the spec has none); then the burn is put out, so the next guard's check sees a new one
				$want = isset($npc['farewell']) ? 'a == ' . lua(heard($npc['farewell'])) : 'true';
				$t[] = ['bye', ['lua' => 'function(answers, bot) if bot then bot:removeCondition(CONDITION_FIRE) end for _, a in ipairs(answers) do if ' . $want . ' then return true, a end end return false, #answers == 0 and "no answer: the talk ended" or table.concat(answers, " | ") end']];
			}
		}
		$tests[] = [$npc['name'], $t, $npc['testAt'] ?? null];
	}
}

// the batch test
$out = ["-- N3 batch $city (generated by tools/npc-audit/n3-apply.php from deploy/n3/" . basename($specFile) . "): every NPC says its",
	'-- greeting, transcript answers and farewell word for word (deploy/tests/n3_lib.lua). Needs 1 bot.',
	'return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({'];
foreach ($tests as [$name, $t, $at]) {
	$out[] = "\t{ npc = " . lua($name) . ', lines = {';
	foreach ($t as [$say, $expect]) {
		if (is_array($expect) && isset($expect['lua'])) {
			// a Lua check: function(answers, bot) return ok, detail end
			$check = $expect['lua'];
		} elseif (is_string($expect) && str_contains($expect, '|TIME|')) {
			// the game time: any time in its place
			$pattern = '^' . str_replace('|TIME|', '.+', preg_replace('/([\^\$\(\)\%\.\[\]\*\+\-\?])/', '%$1', $expect)) . '$';
			$check = 'function(a) return #a == 1 and a[1]:match(' . lua($pattern) . ') ~= nil, table.concat(a, " | ") end';
		} else {
			$check = $expect === false ? 'false' : ($expect === null ? 'function(a) return #a > 0, table.concat(a, " | ") end' : lua($expect));
		}
		$out[] = "\t\t{ " . lua($say) . ', ' . $check . ' },';
	}
	$out[] = is_array($at) && count($at) === 3 ? "\t}, at = Position(" . implode(', ', array_map('intval', $at)) . ') },' : "\t} },";
}
$out[] = '})';
if (!$dry) {
	file_put_contents("$repo/deploy/tests/n3_$slug.lua", implode("\n", $out) . "\n");
}
echo "test     deploy/tests/n3_$slug.lua (" . count($tests) . " NPCs)\n";
exit($problems > 0 ? 1 : 0);
