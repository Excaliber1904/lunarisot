<?php
// The quest audit's checks from the owner's playtest of 2026-10-14 (playtest chat A, part A6; lesson L80), on small
// sources, without a server or the map dumps: tools/quest-audit/checks.php's qaLuaBranches and qaFunctionBody (the
// block reading they rest on), pitfall-handin-kept, pitfall-kv-progress-no-log and pitfall-npc-no-highlight (a line
// TibiaWiki records with marks; the N3 specs through tools/npc-audit/n3-marks-lib.php), and from A5's reviews
// pitfall-npc-no-talk-check (an NPC's own code that answers players who never greeted) and pitfall-alias-before-answers.
// The run over the whole datapack is the audit itself (tools\php\php.exe tools\quest-audit\quest-audit.php: "0 new
// problems").
//   tools\php\php.exe deploy\tests\pa6_audit_checks.php [<the checks.php to test>]
// Run by deploy/tests/tools-suite.ps1. Exit code 1 on a failure.
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$checks = $argv[1] ?? "$root/tools/quest-audit/checks.php";
function say(string $s): void { echo "$s\n"; }
require $checks;
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
$has = fn(string $fn) => function_exists($fn);
foreach (['qaLuaBranches', 'qaFunctionBody', 'qaCheckHandins', 'qaCheckQuestLogProgress', 'qaCheckNpcHighlights', 'qaCheckNpcTalkGuard', 'qaCheckAliasAnswers'] as $fn) {
	check($has($fn), "checks.php has $fn");
}
if ($failed) {
	echo "pa6_audit_checks: $failed failed\n";
	exit(1);
}

// the block reading: strings with Lua's words in them, nested blocks, loops, elseif
$src = qaStripLua(<<<'LUA'
local function talk(npc, player, message)
	if MsgContains(message, "end") then -- a word in a string is no block
		npcHandler:say("If you do this, then the end is near.", npc, player)
	elseif player:getItemCount(100) >= 2 then
		for i = 1, 3 do
			x = i
		end
		player:setStorageValue(1, 2)
	else
		while false do end
	end
	return true
end
LUA);
$b = qaLuaBranches($src);
check(count($b) === 2 && $b[0][0] === 'MsgContains(message, "end")' && $b[1][0] === 'player:getItemCount(100) >= 2', 'qaLuaBranches: the if and the elseif with their conditions (' . json_encode(array_column($b, 0)) . ')');
check(isset($b[1]) && str_contains($b[1][1], 'setStorageValue') && !str_contains($b[1][1], 'while') && $b[1][3] === 'talk', "qaLuaBranches: the elseif's body to the else, in function talk");
$body = qaFunctionBody($src, strpos($src, 'function'));
check(str_ends_with(rtrim($body), 'return true'), 'qaFunctionBody: to the function\'s own end, past the strings and loops');

// pitfall-handin-kept
$D = ['src' => [
	'data-otservbr-global/npc/keeper.lua' => qaStripLua("local function cb(npc, creature, type, message)\n\tlocal player = Player(creature)\n\tif MsgContains(message, \"report\") and player:getItemCount(5000) >= 3 then\n\t\tplayer:setStorageValue(7000, 2)\n\t\tnpcHandler:say(\"Well done.\", npc, creature)\n\tend\nend\n"),
	'data-otservbr-global/npc/taker.lua' => qaStripLua("local function cb(npc, creature, type, message)\n\tlocal player = Player(creature)\n\tif player:getItemCount(5000) >= 3 and player:removeItem(5000, 3) then\n\t\tplayer:setStorageValue(7000, 2)\n\tend\n\tif player:getItemCount(5001) > 0 then\n\t\tplayer:removeItem(5001, 1)\n\t\tplayer:addItem(5002, 1)\n\tend\n\tif player:getItemCount(5003) == 0 then\n\t\tplayer:addItem(5003, 1)\n\tend\nend\n"),
	'data-otservbr-global/lib/quests/q.lua' => qaStripLua("function Q.onNpc(npcHandler, npc, creature)\n\tif hasAllPieces(player) then\n\t\tplayer:addItem(6000, 1)\n\t\tnpcHandler:say(\"Here.\", npc, creature)\n\tend\nend\n"),
	'data-otservbr-global/scripts/actions/door.lua' => qaStripLua("function door.onUse(player, item)\n\tif player:getItemCount(7000) >= 1 then\n\t\tplayer:setStorageValue(1, 1)\n\tend\nend\n"),
]];
$P = [];
qaCheckHandins($D, $P);
$keys = array_map(fn($p) => explode(' | ', $p['key'])[0], array_values($P));
check(in_array('data-otservbr-global/npc/keeper.lua', $keys, true), 'handin: an NPC that moves the quest on with the items left in the bag is listed');
check(!in_array('data-otservbr-global/npc/taker.lua', $keys, true), 'handin: taken in the condition, taken in the body, or given when missing: not listed');
check(in_array('data-otservbr-global/lib/quests/q.lua', $keys, true), 'handin: a has-all helper (hasAllPieces) in a quest library where an NPC speaks');
check(!in_array('data-otservbr-global/scripts/actions/door.lua', $keys, true), 'handin: a door that wants an item carried is no hand-in');

// pitfall-kv-progress-no-log
$D = ['src' => [
	'data-otservbr-global/lib/core/quests/catalog/900_x.lua' => qaStripLua("Quests[900] = { missions = { { description = function(player) return XQuest.questLog(player) end } } }\n"),
	'data-otservbr-global/lib/quests/x.lua' => qaStripLua("function XQuest.questLog(player)\n\treturn \"Done: \" .. (player:kv():scoped(\"x-quest\"):get(\"step\") or 0)\nend\n"),
	'data-otservbr-global/scripts/quests/x/step.lua' => qaStripLua("function step.onUse(player)\n\tplayer:kv():scoped(\"x-quest\"):set(\"step\", 2)\nend\n"),
	'data-otservbr-global/scripts/quests/x/step2.lua' => qaStripLua("function step2.onUse(player)\n\tplayer:kv():scoped(\"x-quest\"):set(\"step\", 3)\n\tplayer:sendQuestLogUpdate()\nend\n"),
]];
$P = [];
qaCheckQuestLogProgress($D, $P);
$keys = array_map(fn($p) => $p['key'], array_values($P));
check(in_array('data-otservbr-global/scripts/quests/x/step.lua | kv x-quest', $keys, true), 'kv: a writer of the KV the Quest Log shows that sends no questlog message is listed (' . implode('; ', $keys) . ')');
check(!in_array('data-otservbr-global/scripts/quests/x/step2.lua | kv x-quest', $keys, true), 'kv: a writer that sends the message is not');

// pitfall-npc-no-talk-check (A5's reviews)
$D = ['src' => [
	'data-otservbr-global/npc/open.lua' => qaStripLua("local function creatureSayCallback(npc, creature, type, message)\n\tif MsgContains(message, \"mission\") then\n\t\tPlayer(creature):setStorageValue(1, 1)\n\tend\n\treturn true\nend\nnpcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)\nlocal function donate(npc, creature, message, keywords, parameters, node)\n\tPlayer(creature):removeMoney(100)\n\treturn true\nend\nkeywordHandler:addKeyword({ \"donate\" }, donate, {})\n"),
	'data-otservbr-global/npc/guarded.lua' => qaStripLua("local function creatureSayCallback(npc, creature, type, message)\n\tif not npcHandler:checkInteraction(npc, creature) then\n\t\treturn false\n\tend\n\treturn true\nend\nnpcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)\nkeywordHandler:addKeyword({ \"job\" }, StdModule.say, { npcHandler = npcHandler, text = \"x\" })\nlocal function sell(npc, creature, message, keywords, parameters, node)\n\tif not npc:isInteractingWithPlayer(creature) then\n\t\treturn false\n\tend\n\treturn true\nend\nkeywordHandler:addKeyword({ \"sell\" }, sell, {})\n"),
	'data-otservbr-global/npc/inline.lua' => qaStripLua("npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, function(npc, creature, type, message)\n\tPlayer(creature):addItem(1, 1)\n\treturn true\nend)\n"),
], 'folderRows' => [], 'labelRows' => [], 'register' => []];
$P = [];
qaCheckNpcTalkGuard($D, $P);
$keys = array_map(fn($p) => $p['key'], array_values($P));
check(in_array('data-otservbr-global/npc/open.lua | message callback creatureSayCallback', $keys, true), 'talk check: a message callback that never checks the talk is listed (' . implode('; ', $keys) . ')');
check(in_array('data-otservbr-global/npc/open.lua | keyword handler donate', $keys, true), 'talk check: a keyword handler of the NPC\'s own that never checks it too (Captain Dreadnought\'s donation)');
check(in_array('data-otservbr-global/npc/inline.lua | message callback (inline)', $keys, true), 'talk check: an inline message callback too');
check(count(array_filter($keys, fn($k) => str_starts_with($k, 'data-otservbr-global/npc/guarded.lua'))) === 0, 'talk check: code that checks the talk (checkInteraction, isInteractingWithPlayer) and StdModule\'s handlers are not listed');

// pitfall-alias-before-answers (A5's reviews)
$D = ['src' => [
	'data-otservbr-global/npc/early.lua' => qaStripLua("local offer = keywordHandler:addKeyword({ \"yes\" }, StdModule.say, { npcHandler = npcHandler, text = \"Do you want it?\" })\nkeywordHandler:addAliasKeyword({ \"mission\" })\noffer:addChildKeyword({ \"yes\" }, StdModule.say, { npcHandler = npcHandler, text = \"Here.\" })\n"),
	'data-otservbr-global/npc/fixed.lua' => qaStripLua("local offer = keywordHandler:addKeyword({ \"yes\" }, StdModule.say, { npcHandler = npcHandler, text = \"Do you want it?\" })\nlocal alias = keywordHandler:addAliasKeyword({ \"mission\" })\noffer:addChildKeyword({ \"yes\" }, StdModule.say, { npcHandler = npcHandler, text = \"Here.\" })\nfor _, a in ipairs(offer.children) do\n\talias:addChildKeywordNode(a)\nend\n"),
	'data-otservbr-global/npc/after.lua' => qaStripLua("local offer = keywordHandler:addKeyword({ \"yes\" }, StdModule.say, { npcHandler = npcHandler, text = \"Do you want it?\" })\noffer:addChildKeyword({ \"yes\" }, StdModule.say, { npcHandler = npcHandler, text = \"Here.\" })\nkeywordHandler:addAliasKeyword({ \"mission\" })\n"),
], 'folderRows' => [], 'labelRows' => [], 'register' => []];
$P = [];
qaCheckAliasAnswers($D, $P);
$keys = array_map(fn($p) => explode(' | ', $p['key'])[0], array_values($P));
check(in_array('data-otservbr-global/npc/early.lua', $keys, true), 'alias: an alias made before its node\'s answers is listed (Tom\'s "mission" before A5)');
check(!in_array('data-otservbr-global/npc/fixed.lua', $keys, true) && !in_array('data-otservbr-global/npc/after.lua', $keys, true), 'alias: an alias given the answers, or made after them, is not (' . implode('; ', $keys) . ')');

// pitfall-npc-no-highlight: a scratch repository with one page and one spec
$repo = sys_get_temp_dir() . '/pa6-' . getmypid();
foreach (['deploy/n3/src/tibiawiki', 'server/data-otservbr-global/npc', 'server/data-otservbr-global/lib/quests'] as $d) {
	@mkdir("$repo/$d", 0777, true);
}
file_put_contents("$repo/deploy/n3/src/tibiawiki/Talia__Transcripts.wiki", "Talia: Salutation, ''Player''! What brings you to {Crunor}'s Finest {Warehouse}?<br>\n");
file_put_contents("$repo/deploy/n3/src/tibiawiki/SOURCES.tsv", "title\tpage\trevision\ttimestamp\tsha256\nTalia/Transcripts\tTalia/Transcripts\t1\t2026-10-14T00:00:00Z\tx\n");
file_put_contents("$repo/server/data-otservbr-global/lib/quests/talia_lines.lua", "TaliaLines = { greet = \"Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?\", ok = \"Salutation, |PLAYERNAME|! What brings you to {Crunor}'s Finest {Warehouse}?\" }\n");
file_put_contents("$repo/deploy/n3/talia.json", json_encode(['city' => 'T', 'npcs' => [['name' => 'Talia', 'file' => 'talia.lua', 'greet' => "Salutation, |PLAYERNAME|! What brings you to Crunor's Finest Warehouse?"]]]));
$D = ['root' => $repo, 'server' => "$repo/server", 'loaded' => ['data-otservbr-global/lib/quests/talia_lines.lua'], 'src' => [], 'folderRows' => [], 'labelRows' => [], 'register' => []];
$P = [];
qaCheckNpcHighlights($D, $P);
$keys = array_map(fn($p) => $p['key'], array_values($P));
$lib = array_values(array_filter($keys, fn($k) => str_starts_with($k, 'data-otservbr-global/lib/quests/talia_lines.lua')));
check(count($lib) === 1, 'highlights: the library line without TibiaWiki\'s marks is listed, the marked one not (' . implode('; ', $lib) . ')');
check(count(array_filter($keys, fn($k) => str_starts_with($k, 'MISSING') && str_contains($k, 'talia.json'))) >= 1, 'highlights: the spec without its marks is listed (n3m_check_spec)');
// ... an NPC's own keyword before its N3 block with the spec's line unmarked (Garamond's "main", the N3 regression of
// 2026-10-15): listed; the same line in another NPC's file is that NPC's own business (its words differ): not listed
file_put_contents("$repo/deploy/n3/dawn.json", json_encode(['city' => 'D', 'npcs' => [['name' => 'Garamond Test', 'ours' => ['spell'], 'keywords' => [['words' => ['mainland'], 'text' => 'The Mainland offers many more adventures and also has {spell} teachers for you.']]]]]));
$block = "-- N3 BEGIN (test)\nkeywordHandler:addKeyword({ \"mainland\" }, StdModule.say, { npcHandler = npcHandler, text = \"The Mainland offers many more adventures and also has {spell} teachers for you.\" })\n-- N3 END\n";
file_put_contents("$repo/server/data-otservbr-global/npc/garamond_test.lua", "local internalNpcName = \"Garamond Test\"\nkeywordHandler:addKeyword({ \"main\" }, StdModule.say, { npcHandler = npcHandler, text = \"The Mainland offers many more adventures and also has spell teachers for you.\" })\n" . $block);
file_put_contents("$repo/server/data-otservbr-global/npc/other_test.lua", "local internalNpcName = \"Other Test\"\nkeywordHandler:addKeyword({ \"main\" }, StdModule.say, { npcHandler = npcHandler, text = \"The Mainland offers many more adventures and also has spell teachers for you.\" })\n");
$D['loaded'] = ['data-otservbr-global/npc/garamond_test.lua', 'data-otservbr-global/npc/other_test.lua'];
$P = [];
qaCheckNpcHighlights($D, $P);
$own = array_values(array_filter(array_map(fn($p) => $p['key'], array_values($P)), fn($k) => str_contains($k, ' | own | ')));
check(count($own) === 1 && str_starts_with($own[0], 'data-otservbr-global/npc/garamond_test.lua | own | '), 'highlights: an own copy of the NPC\'s spec line without its marks is listed, another NPC\'s same line not (' . implode('; ', $own) . ')');
foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($repo, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST) as $f) {
	$f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname());
}
rmdir($repo);
echo $failed ? "pa6_audit_checks: $failed failed\n" : "pa6_audit_checks: all passed\n";
exit($failed ? 1 : 0);
