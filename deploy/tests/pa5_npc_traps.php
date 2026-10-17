<?php
// A5 (playtest chat A, chat N1's prompt deploy/quest-chats/N1-NPC-TALK-FIXES.md): two traps in how the NPC library
// holds a talk, shown with the real library (server/data/npclib, or the folder in A5_NPCLIB) in LuaJIT with stand-ins
// for the engine (no server):
//   trap 1: a refused greeting still started the talk (NpcHandler:greet set it whatever the greeting callback
//   returned), so the player's next lines reached the NPC's quest code (a djinn's refused human took its missions).
//   Now the talk starts when the callback accepts (true), or when a callback that says its own greeting starts it
//   itself (setInteraction); a refusal leaves no dialog-window entry;
//   trap 2: a keyword's yes/no question stayed open after a word only the NPC's own code answers, so the next "yes"
//   answered it instead of the code's question (King Tibianus: "promotion", then a quest word, then "yes": the
//   promotion). Now a word that is not the question's answer closes it, as in Tibia (anything but yes/no closes the
//   topic); a keyword's own question still gets its "yes", and an NPC whose code re-asks the question itself keeps it
//   (keepsKeywordQuestion: Captain Dreadnought);
//   and a player in no talk who leaves the game leaves nothing in the NPC's tables (onDisappear: forgetPlayer); a
//   one-line answer for a player who left out of the NPC's sight is said to no one, with no error (SayEvent, L17).
//   The A5 review's cases (2026-10-15): a greeting callback that returns nothing refuses with a warning (a forgotten
//   return sent everyone away without a trace); only the NPC in the talk closes a question, not another NPC of its kind
//   in sight (they share one handler; guards the reset itself); the dialog window's list (the real
//   data/modules/scripts/npc/npc_dialog.lua, or A5_DIALOG) keeps no entry after a farewell (it kept an empty one) nor
//   after a talk the NPC's own code ended (N1's item 5: until chat G's G3, 2026-10-16, it kept that one until the logout).
//   tools\php\php.exe deploy\tests\pa5_npc_traps.php            (in deploy/tests/tools-suite.ps1)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$luajit = "$R\\tools\\vcpkg\\packages\\luajit_x64-windows-static-release\\tools\\luajit\\luajit.exe";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

$lib = str_replace('\\', '/', getenv('A5_NPCLIB') ?: "$R/server/data/npclib");
$dialog = str_replace('\\', '/', getenv('A5_DIALOG') ?: "$R/server/data/modules/scripts/npc/npc_dialog.lua");
$lua = <<<LUA
local now, pending, nextId = 0, {}, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	pending[nextId] = { at = now + delay, fn = fn, args = { ... }, n = select("#", ...) }
	return nextId
end
function stopEvent(id)
	if id then
		pending[id] = nil
	end
end
local function advance(to)
	while true do
		local bestId, best
		for id, ev in pairs(pending) do
			if ev.at <= to and (not best or ev.at < best.at or (ev.at == best.at and id < bestId)) then
				bestId, best = id, ev
			end
		end
		if not best then
			break
		end
		pending[bestId] = nil
		now = best.at
		best.fn(unpack(best.args, 1, best.n))
	end
	now = to
end
function systemTime() return now end
logger = { error = function(...) print("LOGGER_ERROR " .. tostring(select(1, ...))) end, warn = function(...) print("LOGGER_WARN " .. tostring(select(1, ...))) end, info = function() end, debug = function() end }
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 4, 5
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }
IsTravelFree = function() return false end

local players, said = {}, {}
local function newPlayer(id, name)
	local p = { uid = id }
	function p:getId() return id end
	function p:getName() return name end
	function p:getLevel() return 100 end
	function p:getSex() return PLAYERSEX_MALE end
	function p:getPosition() return {} end
	function p:getClient() return { version = 1511 } end
	players[id] = p
	return p
end
local anna = newPlayer(100, "Anna")
Player = function(x)
	if type(x) == "table" then
		return x
	end
	return players[x]
end

local interacting = {}
Npc = {}
local npc = setmetatable({ uid = 200 }, { __index = Npc })
function npc:getId() return 200 end
function npc:getName() return "Trap NPC" end
function npc:getPosition() return {} end
function npc:isInteractingWithPlayer(p) return interacting[p:getId()] == true end
function npc:removePlayerInteraction(p) interacting[p:getId()] = nil end
function npc:setPlayerInteraction(p) interacting[p:getId()] = true end
function npc:turnToCreature() return true end
function npc:isMerchant() return false end
function npc:isInTalkRange() return true end
function npc:say(text) said[#said + 1] = type(text) == "string" and text or "<" .. type(text) .. ">" end
-- a second NPC of the same kind in sight (the same handler; Npc(id) still finds the first)
local interactingB = {}
local npcB = setmetatable({ uid = 201 }, { __index = Npc })
function npcB:getId() return 201 end
function npcB:getName() return "Trap NPC" end
function npcB:getPosition() return {} end
function npcB:isInteractingWithPlayer(p) return interactingB[p:getId()] == true end
function npcB:removePlayerInteraction(p) interactingB[p:getId()] = nil end
function npcB:setPlayerInteraction(p) interactingB[p:getId()] = true end
function npcB:turnToCreature() return true end
function npcB:isMerchant() return false end
function npcB:isInTalkRange() return true end
function npcB:say(text) said[#said + 1] = "B:" .. tostring(text) end

dofile("$dialog")
dofile("$lib/npc.lua")
dofile("$lib/npc_system/keyword_handler.lua")
dofile("$lib/npc_system/npc_handler.lua")
dofile("$lib/npc_system/modules.lua")
NpcDialog = NpcDialog or {}
NpcDialog.add = NpcDialog.add or function() end
NpcDialog.remove = NpcDialog.remove or function() end
NpcDialog.sendWindow = NpcDialog.sendWindow or function() end
setmetatable(Npc, { __call = function() return npc end })
local function out(name, value) print(name .. "=" .. tostring(value)) end

-- an NPC with a keyword question ("promotion": "Do you want to be promoted?" / yes / no) and quest code of its own
-- ("mission": "Will you help me?" and its "yes": "Thank you, the quest is yours.", topic 1). The code returns what the
-- datapack's callbacks return (the N1 sweep of 495: most end in an unconditional true, said or not; King Tibianus'
-- returns nothing after his answer): `returns` "true" (default), "nil" or "false" after an answer; "hmm" is answered
-- with nothing but returns true.
local function newNpc(returns)
	local kh = KeywordHandler:new()
	local h = NpcHandler:new(kh)
	local node = kh:addKeyword({ "promotion" }, StdModule.say, { npcHandler = h, text = "Do you want to be promoted?" })
	node:addChildKeyword({ "yes" }, StdModule.say, { npcHandler = h, text = "You are promoted.", reset = true })
	node:addChildKeyword({ "no" }, StdModule.say, { npcHandler = h, text = "Then not.", reset = true })
	local function answered()
		if returns == "nil" then
			return nil
		end
		return returns ~= "false"
	end
	h:setCallback(CALLBACK_MESSAGE_DEFAULT, function(n, creature, msgtype, message)
		local p = Player(creature)
		if MsgContains(message, "mission") then
			h:say("Will you help me?", n, p)
			h:setTopic(p:getId(), 1)
			return answered()
		elseif MsgContains(message, "yes") and h:getTopic(p:getId()) == 1 then
			h:say("Thank you, the quest is yours.", n, p)
			h:setTopic(p:getId(), 0)
			return answered()
		elseif MsgContains(message, "hmm") then
			return true
		end
		return false
	end)
	return h
end
local function talk(h, ...)
	said = {}
	for _, line in ipairs({ ... }) do
		h:onSay(npc, anna, TALKTYPE_PRIVATE_PN, line)
		advance(now + 10000)
	end
	return table.concat(said, "|")
end

-- 1. the trap: the keyword's question, the code's question, then "yes"
local h = newNpc()
interacting[100] = true
out("TRAP2", talk(h, "promotion", "mission", "yes"))
-- 2. the keyword's own question still gets its "yes"
h = newNpc()
interacting[100] = true
out("OWN_YES", talk(h, "promotion", "yes"))
-- 3. the code's question first, then the keyword's question asked again: "yes" is the keyword's
h = newNpc()
interacting[100] = true
out("AGAIN_YES", talk(h, "mission", "promotion", "yes"))
-- 4. a word nobody answers (the code returns false) closes the keyword's question too: anything but its answer does
h = newNpc()
interacting[100] = true
out("UNKNOWN_YES", talk(h, "promotion", "flibbertigibbet", "yes"))
-- 5. code that answers and returns nothing (King Tibianus) or false: its answer still ends the keyword's question
h = newNpc("nil")
interacting[100] = true
out("TRAP2_NIL", talk(h, "promotion", "mission", "yes"))
h = newNpc("false")
interacting[100] = true
out("TRAP2_FALSE", talk(h, "promotion", "mission", "yes"))
-- 6. code that returns true having said nothing (most of the datapack's): the question closes the same way
h = newNpc()
interacting[100] = true
out("SILENT_TRUE_YES", talk(h, "promotion", "hmm", "yes"))
-- 7. an NPC whose own code re-asks the open question (Captain Dreadnought: "answer with a clear yes or no") keeps it
local kh7 = KeywordHandler:new()
local h7 = NpcHandler:new(kh7)
h7.keepsKeywordQuestion = true
local node7 = kh7:addKeyword({ "ready" }, StdModule.say, { npcHandler = h7, text = "Are you ready?" })
node7:addChildKeyword({ "yes" }, StdModule.say, { npcHandler = h7, text = "Then let us go.", reset = true })
h7:setCallback(CALLBACK_MESSAGE_DEFAULT, function(n, creature)
	if #kh7:getLastNode(creature).children > 0 then
		h7:say("Could you just answer with a clear {yes} or {no}?", n, creature)
	end
	return true
end)
interacting[100] = true
out("KEEPS", talk(h7, "ready", "what", "yes"))
-- 8. two NPCs of one kind in sight share the handler: the player talks with the first, and the other one hears the
-- "yes" first and, in no talk, answers nothing; it must not close the first one's question
h = newNpc()
interacting = { [100] = true }
interactingB = {}
said = {}
h:onSay(npc, anna, TALKTYPE_PRIVATE_PN, "promotion")
advance(now + 10000)
h:onSay(npcB, anna, TALKTYPE_PRIVATE_PN, "yes")
h:onSay(npc, anna, TALKTYPE_PRIVATE_PN, "yes")
advance(now + 10000)
out("TWO_SAME", table.concat(said, "|"))

-- trap 1: greetings. An NPC with FocusModule (its "hi"), a greeting callback by case, and quest code that answers
-- "mission" only in a talk (the datapack's usual guard)
local dialogAdds = 0
local realDialogAdd = NpcDialog.add
NpcDialog.add = function(...)
	dialogAdds = dialogAdds + 1
	return realDialogAdd(...)
end
local function greeter(greetCallback)
	local kh = KeywordHandler:new()
	local h = NpcHandler:new(kh)
	h:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|.")
	if greetCallback then
		h:setCallback(CALLBACK_GREET, function(n, creature, message) return greetCallback(h, n, creature, message) end)
	end
	h:setCallback(CALLBACK_MESSAGE_DEFAULT, function(n, creature, msgtype, message)
		if not h:checkInteraction(n, creature) then
			return false
		end
		if MsgContains(message, "mission") then
			h:say("Will you help me?", n, creature)
			return true
		end
		return false
	end)
	h:addModule(FocusModule:new(), "Trap NPC", true, true, true)
	return h
end
local function greetCase(name, greetCallback)
	interacting = {}
	dialogAdds = 0
	local h = greeter(greetCallback)
	said = {}
	h:onSay(npc, anna, TALKTYPE_SAY, "hi")
	advance(now + 5000)
	local inTalk = interacting[100] == true
	local greeting = table.concat(said, "|")
	said = {}
	h:onSay(npc, anna, TALKTYPE_PRIVATE_PN, "mission")
	advance(now + 5000)
	out(name, greeting .. "#talk=" .. tostring(inTalk) .. "#mission=" .. table.concat(said, "|") .. "#dialog=" .. dialogAdds)
end
-- (A) a refusal: its line, no talk, so its quest code is not reached
greetCase("T1_REFUSED", function(h, n, creature)
	h:say("Go away, stranger.", n, creature)
	return false
end)
-- (B) a greeting of its own that goes on: the callback starts the talk itself
greetCase("T1_OWN", function(h, n, creature)
	h:say("Welcome, friend.", n, creature)
	h:setInteraction(n, creature)
	return false
end)
-- (C) the default greeting: the callback accepts
greetCase("T1_DEFAULT", function() return true end)
-- (D) no callback at all
greetCase("T1_NONE", nil)
-- (E) a callback that returns nothing (a forgotten return): refused, with a warning in the log
greetCase("T1_NIL", function() end)

-- a player in no talk who leaves the game (Canary: onDisappear on removal): words said without a greeting leave a
-- topic, a talk start, a queued line and an open keyword question in the NPC's tables; nothing of them may stay
interacting = {}
local kh2 = KeywordHandler:new()
local h2 = NpcHandler:new(kh2)
h2:setCallback(CALLBACK_MESSAGE_DEFAULT, function(n, creature, msgtype, message)
	if MsgContains(message, "listen") then
		h2:setTopic(creature:getId(), 3)
		h2:say("Hm?", n, creature)
		return true
	end
	return false
end)
local node = kh2:addKeyword({ "promotion" }, StdModule.say, { npcHandler = h2, text = "Do you want to be promoted?", onlyFocus = false })
node:addChildKeyword({ "yes" }, StdModule.say, { npcHandler = h2, text = "You are promoted.", onlyFocus = false, reset = true })
h2:onSay(npc, anna, TALKTYPE_SAY, "listen")
h2:onSay(npc, anna, TALKTYPE_SAY, "promotion")
local before = (h2.eventSay[100] ~= nil or h2.eventDelayedSay[100] ~= nil) and h2.topic[100] == 3 and h2.talkStart[100] ~= nil and kh2.lastNode[100] ~= nil
h2:onDisappear(npc, anna)
local after = h2.eventSay[100] == nil and h2.eventDelayedSay[100] == nil and h2.topic[100] == nil and h2.talkStart[100] == nil and kh2.lastNode[100] == nil
out("FORGOTTEN", tostring(before) .. "," .. tostring(after))
-- (a line the old code left queued for Anna is said now, not in the next case)
advance(now + 10000)
-- a one-line answer queued for a player who left out of the NPC's sight (so no onDisappear for it): said to no one and
-- no error (SayEvent logged one: L17)
local gone = newPlayer(101, "Bert")
interacting[101] = true
said = {}
h2:say("One moment.", npc, gone)
players[101] = nil
advance(now + 5000)
out("GONE", "[" .. table.concat(said, "|") .. "]")
-- the dialog window's list (npc_dialog.lua): nothing left after a farewell, nor after a talk the NPC's own code ended
-- (removeInteraction: since chat G's G3 the talk's end takes the NPC out there; it kept its entry until the logout)
interacting = {}
local h3 = greeter(function() return true end)
h3:onSay(npc, anna, TALKTYPE_SAY, "hi")
advance(now + 5000)
local listed = NpcDialog._stateByPlayerId[100] ~= nil
h3:onSay(npc, anna, TALKTYPE_PRIVATE_PN, "bye")
advance(now + 5000)
out("DIALOG_BYE", tostring(listed) .. "," .. tostring(NpcDialog._stateByPlayerId[100] == nil) .. "," .. tostring(interacting[100] == true))
h3:onSay(npc, anna, TALKTYPE_SAY, "hi")
advance(now + 5000)
h3:removeInteraction(npc, anna)
local kept = NpcDialog._stateByPlayerId[100] ~= nil
h3:onDisappear(npc, anna)
out("DIALOG_LOGOUT", tostring(kept) .. "," .. tostring(NpcDialog._stateByPlayerId[100] == nil))
LUA;

$tmp = sys_get_temp_dir() . '/pa5-' . getmypid() . '.lua';
file_put_contents($tmp, $lua);
$output = shell_exec('"' . $luajit . '" "' . $tmp . '" 2>&1') ?? '';
@unlink($tmp);
$v = [];
foreach (explode("\n", $output) as $line) {
	if (preg_match('/^([A-Z0-9_]+)=(.*)$/', trim($line), $m)) {
		$v[$m[1]] = $m[2];
	}
}
$check(isset($v['TRAP2']), 'the library loaded and the cases ran' . (isset($v['TRAP2']) ? '' : ': ' . trim(substr($output, 0, 600))));
$check(($v['TRAP2'] ?? '') === 'Do you want to be promoted?|Will you help me?|Thank you, the quest is yours.', 'trap 2: after the code\'s own question, "yes" answers it, not the keyword\'s earlier question (' . ($v['TRAP2'] ?? '') . ')');
$check(($v['OWN_YES'] ?? '') === 'Do you want to be promoted?|You are promoted.', 'a keyword\'s own question still gets its "yes" (' . ($v['OWN_YES'] ?? '') . ')');
$check(($v['AGAIN_YES'] ?? '') === 'Will you help me?|Do you want to be promoted?|You are promoted.', 'the keyword\'s question asked after the code\'s answer: "yes" is the keyword\'s (' . ($v['AGAIN_YES'] ?? '') . ')');
$check(($v['UNKNOWN_YES'] ?? '') === 'Do you want to be promoted?', 'a word nobody answers closes the keyword\'s question, as in Tibia: the next \"yes\" promotes no one (' . ($v['UNKNOWN_YES'] ?? '') . ')');
$check(($v['TRAP2_NIL'] ?? '') === 'Do you want to be promoted?|Will you help me?|Thank you, the quest is yours.', 'trap 2: code that answers and returns nothing (King Tibianus) ends the keyword\'s question too (' . ($v['TRAP2_NIL'] ?? '') . ')');
$check(($v['TRAP2_FALSE'] ?? '') === 'Do you want to be promoted?|Will you help me?|Thank you, the quest is yours.', 'trap 2: ... and so does code that answers and returns false (' . ($v['TRAP2_FALSE'] ?? '') . ')');
$check(($v['SILENT_TRUE_YES'] ?? '') === 'Do you want to be promoted?', 'code that returns true having said nothing closes it the same way (' . ($v['SILENT_TRUE_YES'] ?? '') . ')');
$check(($v['KEEPS'] ?? '') === 'Are you ready?|Could you just answer with a clear {yes} or {no}?|Then let us go.', 'an NPC whose code re-asks the open question (keepsKeywordQuestion) keeps it (' . ($v['KEEPS'] ?? '') . ')');
$check(($v['TWO_SAME'] ?? '') === 'Do you want to be promoted?|You are promoted.', 'two NPCs of one kind in sight: the other one hearing the "yes" first does not close the question of the one in the talk (' . ($v['TWO_SAME'] ?? '') . ')');
$check(($v['T1_REFUSED'] ?? '') === 'Go away, stranger.#talk=false#mission=#dialog=0', 'trap 1: a refused greeting says its line, starts no talk (no dialog entry), and its quest code is not reached (' . ($v['T1_REFUSED'] ?? '') . ')');
$check(($v['T1_OWN'] ?? '') === 'Welcome, friend.#talk=true#mission=Will you help me?#dialog=1', 'a greeting of its own that starts the talk itself: the talk goes on (' . ($v['T1_OWN'] ?? '') . ')');
$check(($v['T1_DEFAULT'] ?? '') === 'Greetings, Anna.#talk=true#mission=Will you help me?#dialog=1', 'a callback that accepts: the default greeting and the talk (' . ($v['T1_DEFAULT'] ?? '') . ')');
$check(($v['T1_NONE'] ?? '') === 'Greetings, Anna.#talk=true#mission=Will you help me?#dialog=1', 'no greeting callback: the default greeting and the talk (' . ($v['T1_NONE'] ?? '') . ')');
$check(($v['T1_NIL'] ?? '') === '#talk=false#mission=#dialog=0' && str_contains($output, 'LOGGER_WARN [NpcHandler:greet]'), 'a greeting callback that returns nothing: no talk, and a warning in the log (' . ($v['T1_NIL'] ?? '') . ')');
$check(($v['FORGOTTEN'] ?? '') === 'true,true', 'a player in no talk who leaves the game leaves nothing in the NPC\'s tables: a topic, a talk start, a queued line, an open question (before, after: ' . ($v['FORGOTTEN'] ?? '') . ')');
$check(($v['GONE'] ?? '') === '[]', 'a one-line answer for a player who left unseen is said to no one (' . ($v['GONE'] ?? '') . ')');
$check(($v['DIALOG_BYE'] ?? '') === 'true,true,false', 'the dialog window\'s list: an entry in the talk, none left after the farewell (listed, gone, talk: ' . ($v['DIALOG_BYE'] ?? '') . ')');
$check(($v['DIALOG_LOGOUT'] ?? '') === 'false,true', 'the dialog window\'s list: a talk the NPC\'s own code ended leaves no entry, and none at the logout (kept, gone: ' . ($v['DIALOG_LOGOUT'] ?? '') . ')');
$check(!str_contains($output, 'LOGGER_ERROR') && !preg_match('/\berror\b/i', preg_replace('/^[A-Z0-9_]+=.*$/m', '', $output)), 'no error while the NPCs talk, also for the player who left (L17)' . (str_contains($output, 'LOGGER_ERROR') ? ': ' . trim(implode(' / ', preg_grep('/LOGGER_ERROR/', explode("\n", $output)))) : ''));
echo $fail === 0 ? "pa5_npc_traps: all passed\n" : "pa5_npc_traps: $fail failed\n";
exit($fail === 0 ? 0 : 1);
