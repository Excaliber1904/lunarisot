<?php
// A1 (playtest chat A, the owner's playtest of 2026-10-14: NPC answers in several parts arrived "all at once"): WHEN
// each part of an NPC answer is said, not only what the script handed over (lesson L64: tests that hook NpcHandler.say
// see calls, not what the player gets). Loads the NPC library (server/data/npclib, or the folder in A1_NPCLIB) in
// LuaJIT with stand-ins for the engine: addEvent runs on a simulated clock, and every line the NPC says is recorded
// with its time. Checks:
//   - the parts of a five-part answer follow NpcTalkPace (fixed pause; pause by the length of the part before);
//   - a caller's own delay (the bankers' 3 s) is for that answer only: upstream kept it for every later answer of the
//     NPC, to every player (npc_handler.lua doNPCTalkALot: "self.talkDelay = delay"); a shorter one than the pace (the
//     10 ms many OTServBR NPC files pass) gives way to the pace;
//   - the NPC removed while its parts come: no more parts, no error per part; NpcTalkPace set to nonsense: the 2 s pace;
//   - a second player talking to the same NPC meanwhile keeps his own pacing, and neither cancels the other;
//   - a new answer, a farewell or walking away still cancels the parts not yet said (lesson L64's cases kept);
//   - a part for a player who logged out meanwhile is said to nobody (npc.lua's sayFunction; the engine would say it to
//     everyone around the NPC);
//   - setMessage's delay is that NPC's own pause and leaves the walk-away line's delay alone;
//   - a second load of the file (as `/reload npcs`) sets NpcTalkPace again and keeps NpcHandler's methods;
//   - the cost: one timer per part, no database query.
//   tools\php\php.exe deploy\tests\pa1_npc_pacing.php            (in deploy/tests/tools-suite.ps1)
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

$lib = str_replace('\\', '/', getenv('A1_NPCLIB') ?: "$R/server/data/npclib");
$lua = <<<LUA
-- a simulated clock: addEvent(fn, delay) runs fn at now + delay when the test moves the clock on
local now, pending, nextId, timers = 0, {}, 0, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	timers = timers + 1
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

local queries, errors = 0, 0
db = setmetatable({}, { __index = function() return function() queries = queries + 1 end end })
logger = { error = function() errors = errors + 1 end, warn = function() end, info = function() end, debug = function() end }
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 4, 5
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }

local players, said = {}, {}
local function newPlayer(id, name)
	local p = { uid = id }
	function p:getId() return id end
	function p:getName() return name end
	function p:getLevel() return 100 end
	function p:getSex() return PLAYERSEX_MALE end
	players[id] = p
	return p
end
local anna, bert = newPlayer(100, "Anna"), newPlayer(101, "Bert")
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
function npc:getName() return "Pacing NPC" end
function npc:getPosition() return {} end
function npc:isInteractingWithPlayer(p) return interacting[p:getId()] == true end
function npc:removePlayerInteraction(p) interacting[p:getId()] = nil end
function npc:setPlayerInteraction(p) interacting[p:getId()] = true end
function npc:turnToCreature() return true end
function npc:isMerchant() return false end
-- every line the NPC says, with its time and whom it reaches. As the engine does (npc_functions.cpp luaNpcSay and
-- Game::internalCreatureSay): the target is a player object or a creature id; an id whose player is gone finds no
-- creature, and a line with no creature to say it to is said to everyone in view (to = nil, "aloud")
function npc:say(text, kind, ghost, target)
	local who
	if type(target) == "table" then
		who = target:getId()
	elseif type(target) == "number" and players[target] then
		who = target
	end
	said[#said + 1] = { at = now, to = who, text = type(text) == "string" and text or ("<" .. type(text) .. ">") }
end

dofile("$lib/npc.lua")
dofile("$lib/npc_system/keyword_handler.lua")
dofile("$lib/npc_system/npc_handler.lua")
-- the file's own setting, before any case changes it
print("FILE_PACE=" .. (NpcTalkPace and (tostring(NpcTalkPace.mode) .. "," .. tostring(NpcTalkPace.gap)) or "none"))
NpcDialog.remove = NpcDialog.remove or function() end
NpcDialog.sendWindow = NpcDialog.sendWindow or function() end
-- npc.lua finds the NPC again by its id when a line is due (npcGone: it was removed meanwhile)
local npcGone = false
setmetatable(Npc, { __call = function() if npcGone then return nil end return npc end })

local function reset()
	now, pending, said, timers, queries = 0, {}, {}, 0, 0
	interacting = {}
end
local function times(to)
	local list = {}
	for _, s in ipairs(said) do
		if s.to == to then
			list[#list + 1] = tostring(s.at)
		end
	end
	return table.concat(list, ",")
end
local function texts(to)
	local list = {}
	for _, s in ipairs(said) do
		if s.to == to then
			list[#list + 1] = s.text
		end
	end
	return table.concat(list, "|")
end
local function out(name, value)
	print(name .. "=" .. tostring(value))
end
local FIVE = { "One, |PLAYERNAME|. ...", "Two. ...", "Three. ...", "Four. ...", "Five." }

-- 1. a fixed pause of 2 s
reset()
NpcTalkPace = { mode = "fixed", gap = 2000 }
local h = NpcHandler:new(KeywordHandler:new())
interacting[100] = true
h:say(FIVE, npc, anna)
out("FIXED_TIMERS", timers)
advance(20000)
out("FIXED_TIMES", times(100))
out("FIXED_TEXTS", texts(100))
out("FIXED_QUERIES", queries)

-- 2. a pause by the length of the part before (1 s + 15 ms a letter, within 2-5 s; braces are not letters)
reset()
NpcTalkPace = { mode = "length", base = 1000, perChar = 15, min = 2000, max = 5000 }
h = NpcHandler:new(KeywordHandler:new())
interacting[100] = true
h:say({ string.rep("a", 40), string.rep("b", 116) .. "{xy}", string.rep("c", 300), string.rep("d", 10), "e" }, npc, anna)
advance(30000)
out("LENGTH_TIMES", times(100))

-- 3. a caller's own delay (the bankers' sendMessages: 3 s) is for that answer only
reset()
NpcTalkPace = { mode = "fixed", gap = 2000 }
h = NpcHandler:new(KeywordHandler:new())
interacting[100], interacting[101] = true, true
h:say({ "Bank one. ...", "Bank two." }, npc, anna, 3000)
advance(10000)
out("OWN_DELAY_TIMES", times(100))
said = {}
now = 0
h:say({ "Later one. ...", "Later two. ...", "Later three." }, npc, anna)
h:say({ "Bert one. ...", "Bert two. ...", "Bert three." }, npc, bert)
advance(20000)
out("AFTER_OWN_DELAY_SAME", times(100))
out("AFTER_OWN_DELAY_OTHER", times(101))
out("WALKAWAY_DELAY_AFTER_OWN", h.talkDelay)

-- 4. two players at one NPC: Bert's answer 2.5 s into Anna's does not touch hers
reset()
NpcTalkPace = { mode = "fixed", gap = 2000 }
h = NpcHandler:new(KeywordHandler:new())
interacting[100], interacting[101] = true, true
h:say(FIVE, npc, anna)
advance(2500)
h:say({ "Bert one. ...", "Bert two. ...", "Bert three." }, npc, bert)
advance(30000)
out("TWO_ANNA", times(100))
out("TWO_BERT", times(101))

-- 5. a new answer to the same player cancels the parts not yet said (upstream's way, kept)
reset()
h = NpcHandler:new(KeywordHandler:new())
interacting[100] = true
h:say(FIVE, npc, anna)
advance(4000)
h:say("A new line.", npc, anna)
advance(30000)
out("CANCEL_TEXTS", texts(100))
out("CANCEL_TIMES", times(100))

-- 6. "bye" during an answer: the farewell (one line) is said, the rest of the answer is not
reset()
h = NpcHandler:new(KeywordHandler:new())
h:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.")
interacting[100] = true
h:say(FIVE, npc, anna)
advance(4000)
h:unGreet(npc, anna)
advance(30000)
out("BYE_TEXTS", texts(100))

-- 7. walking away during an answer: the walk-away line (aloud, after talkDelay) is said, the rest is not
reset()
h = NpcHandler:new(KeywordHandler:new())
h:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")
interacting[100] = true
h:say(FIVE, npc, anna)
advance(4000)
h:onWalkAway(npc, anna)
advance(30000)
out("WALK_TEXTS", texts(100) .. "#aloud:" .. texts(nil))
local aloud = {}
for _, s in ipairs(said) do
	if s.to == nil then
		aloud[#aloud + 1] = tostring(s.at)
	end
end
out("WALK_ALOUD_AT", table.concat(aloud, ","))

-- 8. setMessage's delay: that NPC's own pause; the walk-away line's delay stays
reset()
NpcTalkPace = { mode = "fixed", gap = 2000 }
h = NpcHandler:new(KeywordHandler:new())
h:setMessage(MESSAGE_GREET, "Hello.", 2500)
interacting[100] = true
h:say({ "Own one. ...", "Own two. ...", "Own three." }, npc, anna)
advance(20000)
out("NPC_OWN_TIMES", times(100))
out("NPC_OWN_WALKAWAY_DELAY", h.talkDelay)
local other = NpcHandler:new(KeywordHandler:new())
reset()
interacting[100] = true
other:say({ "Other one. ...", "Other two." }, npc, anna)
advance(20000)
out("OTHER_NPC_TIMES", times(100))

-- 10. a player who logs out while the parts come, not in the talk (an answer to a word said without a greeting, so
-- nothing cancels the parts): the parts left are said to nobody (upstream: to everyone around the NPC)
reset()
NpcTalkPace = { mode = "fixed", gap = 2000 }
h = NpcHandler:new(KeywordHandler:new())
h:say(FIVE, npc, anna)
advance(4000)
players[100] = nil
advance(30000)
players[100] = anna
out("LOGOUT_TO_HER", texts(100))
out("LOGOUT_ALOUD", texts(nil))

-- 11. a caller's shorter pause (OTServBR's NPC files pass 10 ms to many answers, Inigo's): the 2 s pace, not 10 ms
reset()
NpcTalkPace = { mode = "fixed", gap = 2000 }
h = NpcHandler:new(KeywordHandler:new())
interacting[100] = true
h:say(FIVE, npc, anna, 10)
advance(20000)
out("SHORT_DELAY_TIMES", times(100))

-- 12. the NPC removed while its parts come (a hireling sent away): no more parts, no error per part
reset()
h = NpcHandler:new(KeywordHandler:new())
interacting[100] = true
h:say(FIVE, npc, anna)
advance(4000)
npcGone = true
errors = 0
advance(30000)
npcGone = false
out("NPC_GONE", times(100) .. "#errors:" .. errors)

-- 13. NpcTalkPace set to nonsense by a test or a reload: no Lua error, the 2 s pace
local bad = { { "a number", 5 }, { "a word for the gap", { gap = "x" } }, { "a negative gap", { gap = -5 } }, { "not a number", { gap = 0 / 0 } }, { "a huge gap", { gap = 1e9 } }, { "nothing", nil }, { "length with words", { mode = "length", base = "a", perChar = "b", min = "c", max = "d" } } }
local results = {}
for _, b in ipairs(bad) do
	reset()
	NpcTalkPace = b[2]
	h = NpcHandler:new(KeywordHandler:new())
	interacting[100] = true
	local ok = pcall(function() h:say({ "First. ...", "Second." }, npc, anna) end)
	advance(20000)
	results[#results + 1] = b[1] .. ":" .. (ok and times(100) or "error")
end
out("BAD_PACE", table.concat(results, ";"))
NpcTalkPace = { mode = "fixed", gap = 2000 }

-- 9. a second load of the file (as `/reload npcs`): NpcTalkPace is set again, NpcHandler keeps its methods
NpcTalkPace = { mode = "fixed", gap = 1234 }
local sayBefore = NpcHandler.say
dofile("$lib/npc_system/npc_handler.lua")
out("RELOAD_PACE_SET", NpcTalkPace ~= nil and NpcTalkPace.gap ~= 1234)
out("RELOAD_SAME_METHODS", NpcHandler.say == sayBefore)
LUA;
$base = tempnam(sys_get_temp_dir(), 'pa1'); // (tempnam makes the file: both go at the end)
$tmp = $base . '.lua';
file_put_contents($tmp, $lua);
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
@unlink($base);
$text = implode("\n", $out);
$check($code === 0, 'the NPC library loads under LuaJIT with stand-ins' . ($code === 0 ? '' : ': ' . substr($text, 0, 600)));
$got = [];
foreach ($out as $l) {
	if (preg_match('/^([A-Z_]+)=(.*)$/', $l, $m)) {
		$got[$m[1]] = $m[2];
	}
}
$g = fn(string $k): string => $got[$k] ?? '(none)';
$check($g('FILE_PACE') === 'fixed,2000', 'the library\'s own pause is the owner\'s pick, a fixed 2 s (D107; got ' . $g('FILE_PACE') . ')');
$check($g('FIXED_TIMES') === '1000,3000,5000,7000,9000', 'a five-part answer with a 2 s pause: the parts at 1, 3, 5, 7 and 9 s (got ' . $g('FIXED_TIMES') . ' ms)');
$check($g('FIXED_TEXTS') === 'One, Anna. ...|Two. ...|Three. ...|Four. ...|Five.', 'the parts in their order, the name filled in: ' . $g('FIXED_TEXTS'));
$check($g('FIXED_TIMERS') === '5' && $g('FIXED_QUERIES') === '0', 'the cost of a five-part answer: 5 timers, no database query (got ' . $g('FIXED_TIMERS') . ' timers, ' . $g('FIXED_QUERIES') . ' queries)');
// 40 letters -> 1.6 s, raised to 2 s; 116 + "xy" = 118 letters -> 2.77 s; 300 -> 5.5 s, cut to 5 s; 10 -> 2 s
$check($g('LENGTH_TIMES') === '1000,3000,5770,10770,12770', 'a pause by the length of the part before (1 s + 15 ms a letter, 2-5 s, braces not counted): 1, 3, 5.77, 10.77, 12.77 s (got ' . $g('LENGTH_TIMES') . ' ms)');
$check($g('OWN_DELAY_TIMES') === '1000,4000', 'a caller\'s own delay (3 s, as the bankers\') paces its own answer: ' . $g('OWN_DELAY_TIMES'));
$check($g('AFTER_OWN_DELAY_SAME') === '1000,3000,5000', 'the same NPC\'s next answer to the same player follows NpcTalkPace again, not the 3 s (got ' . $g('AFTER_OWN_DELAY_SAME') . ')');
$check($g('AFTER_OWN_DELAY_OTHER') === '1000,3000,5000', 'another player\'s answer from that NPC follows NpcTalkPace, not the 3 s (got ' . $g('AFTER_OWN_DELAY_OTHER') . ')');
$check($g('WALKAWAY_DELAY_AFTER_OWN') === '300', 'the walk-away line\'s delay stays 300 ms after a caller\'s own delay (got ' . $g('WALKAWAY_DELAY_AFTER_OWN') . ')');
$check($g('TWO_ANNA') === '1000,3000,5000,7000,9000', 'two players at one NPC: Anna\'s parts keep their times while Bert is answered (got ' . $g('TWO_ANNA') . ')');
$check($g('TWO_BERT') === '3500,5500,7500', 'two players at one NPC: Bert\'s parts 1 s after his line, then 2 s apart (got ' . $g('TWO_BERT') . ')');
$check($g('CANCEL_TEXTS') === 'One, Anna. ...|Two. ...|A new line.' && $g('CANCEL_TIMES') === '1000,3000,5000', 'a new answer cancels the parts not yet said (upstream\'s way): ' . $g('CANCEL_TEXTS') . ' at ' . $g('CANCEL_TIMES'));
$check($g('BYE_TEXTS') === 'One, Anna. ...|Two. ...|Good bye, Anna.', '"bye" during an answer: the farewell is said, the rest of the answer is not: ' . $g('BYE_TEXTS'));
$check($g('WALK_TEXTS') === 'One, Anna. ...|Two. ...#aloud:Well, bye then.' && $g('WALK_ALOUD_AT') === '4300', 'walking away during an answer: the walk-away line aloud 300 ms later, the rest not said: ' . $g('WALK_TEXTS') . ' at ' . $g('WALK_ALOUD_AT'));
$check($g('NPC_OWN_TIMES') === '1000,3500,6000', 'setMessage\'s delay (2.5 s) is that NPC\'s own pause (got ' . $g('NPC_OWN_TIMES') . ')');
$check($g('NPC_OWN_WALKAWAY_DELAY') === '300', 'setMessage\'s delay leaves the walk-away line\'s delay at 300 ms (got ' . $g('NPC_OWN_WALKAWAY_DELAY') . ')');
$check($g('OTHER_NPC_TIMES') === '1000,3000', 'another NPC keeps NpcTalkPace (got ' . $g('OTHER_NPC_TIMES') . ')');
$check($g('LOGOUT_TO_HER') === 'One, Anna. ...|Two. ...' && $g('LOGOUT_ALOUD') === '', 'a player who logs out while the parts come: the parts left are said to nobody, not to everyone around the NPC (to her: ' . $g('LOGOUT_TO_HER') . '; to everyone: ' . ($g('LOGOUT_ALOUD') === '' ? 'nothing' : $g('LOGOUT_ALOUD')) . ')');
$check($g('SHORT_DELAY_TIMES') === '1000,3000,5000,7000,9000', 'a caller\'s shorter pause (10 ms, as many OTServBR NPC files pass) gives way to the 2 s pace (got ' . $g('SHORT_DELAY_TIMES') . ')');
$check($g('NPC_GONE') === '1000,3000#errors:0', 'the NPC removed while its parts come: no more parts and no error logged (' . $g('NPC_GONE') . ')');
$wantBad = 'a number:1000,3000;a word for the gap:1000,3000;a negative gap:1000,3000;not a number:1000,3000;a huge gap:1000,3000;nothing:1000,3000;length with words:1000,3000';
$check($g('BAD_PACE') === $wantBad, 'NpcTalkPace set to nonsense (a number, a word, negative, NaN, huge, nothing, words in length mode): no Lua error, the 2 s pace (' . $g('BAD_PACE') . ')');
$check($g('RELOAD_PACE_SET') === 'true' && $g('RELOAD_SAME_METHODS') === 'true', 'a second load of the file (as /reload npcs) sets NpcTalkPace again and keeps NpcHandler\'s methods (' . $g('RELOAD_PACE_SET') . ', ' . $g('RELOAD_SAME_METHODS') . ')');
echo $fail === 0 ? "pa1_npc_pacing: PASS\n" : "pa1_npc_pacing: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
