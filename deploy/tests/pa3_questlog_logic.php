<?php
// A3 (playtest chat A, 2026-10-14): "Your questlog has been updated." after the NPC's answer that moved the quest, as
// in real Tibia. Loads the NPC library (server/data/npclib, or the folder in A3_NPCLIB) and Player.updateStorage with
// Player.sendQuestLogUpdate from server/data/libs/functions/quests.lua (or A3_QUESTS) in LuaJIT with stand-ins for the
// engine: a simulated clock (systemTime() fixed within a moment, as the engine caches it per dispatcher cycle; addEvent
// at least 100 ms, as Canary's Lua addEvent), NpcHandler:onSay called as the engine does, and a quest step as the
// engine reports it (the storage event: Player.updateStorage with the dispatcher cycle). Checks:
//   - the quest moves before the NPC's five-part answer in the same callback, or after it: the message 100 ms after the
//     last part; a one-line answer: 100 ms after it; the NPC says nothing: at the end of the handling;
//   - two steps in one line: one message; outside any NPC talk (a chest, a kill): at once, as before; while the NPC still
//     says an earlier answer's parts (no line handled now): at once; an unchanged write of the quest's key before the
//     move in the same moment does not take the move's message (playtest chat A's A4 cs8_full found it, 2026-10-15);
//   - the answer cut short ("bye", another word, a second line within 100 ms): the message when it is cut, not seconds
//     after the parts that are never said;
//   - one NPC's handling inside another's (a callback that makes the player speak): the outer one's step still waits for
//     the outer answer; a handling that errors leaves nothing that holds back a later message;
//   - the player gone when it is due: nothing; nothing is kept once the messages are out;
//   - D113 (chat G, 2026-10-16), the library's mode "together": every part of the answer in one moment (the first by
//     Npc.say, the others as CipSoft's NPC_FROM packets), the message 100 ms after it; "bye" before the parts: the
//     message at the cut. The other cases run in the mode "fixed" (D107's 2 s), which the library keeps.
//   tools\php\php.exe deploy\tests\pa3_questlog_logic.php            (in deploy/tests/tools-suite.ps1)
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

$lib = str_replace('\\', '/', getenv('A3_NPCLIB') ?: "$R/server/data/npclib");
$questsFile = getenv('A3_QUESTS') ?: "$R/server/data/libs/functions/quests.lua";
$quests = (string)file_get_contents($questsFile);
$take = fn(string $name): string => preg_match('/\nfunction ' . preg_quote($name, '/') . '\(self[^)]*\)\n.*?\nend\n/s', $quests, $m) ? $m[0] : '';
$update = $take('Player.updateStorage');
$send = $take('Player.sendQuestLogUpdate');
$check($update !== '', 'quests.lua has Player.updateStorage (' . basename($questsFile) . ')');

$lua = <<<LUA
local now, pending, nextId = 0, {}, 0
function systemTime() return now end
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	pending[nextId] = { at = now + math.max(100, delay), fn = fn, args = { ... }, n = select("#", ...) }
	return nextId
end
function stopEvent(id) if id then pending[id] = nil end end
local function advance(to)
	while true do
		local bestId, best
		for id, ev in pairs(pending) do
			if ev.at <= to and (not best or ev.at < best.at or (ev.at == best.at and id < bestId)) then
				bestId, best = id, ev
			end
		end
		if not best then break end
		pending[bestId] = nil
		now = best.at
		best.fn(unpack(best.args, 1, best.n))
	end
	now = to
end
logger = { error = function() end, warn = function() end, info = function() end, debug = function() end }
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 4, 5
MESSAGE_EVENT_ADVANCE = 19
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }
-- the quest catalog: one quest key the Quest Log knows
local QUEST_KEY = 45164
Game = Game or {}
function Game.isQuestStorage(key, value, oldValue) return key == QUEST_KEY end
function Game.isQuestStorageKey(key) return key == QUEST_KEY end
LastQuestlogUpdate = {}

local events = {}
local players = {}
Player = {}
setmetatable(Player, { __call = function(_, x) if type(x) == "table" then return x end return players[x] end })
local function newPlayer(id, name)
	local p = setmetatable({ uid = id, storage = {} }, { __index = Player })
	function p:getId() return id end
	function p:getName() return name end
	function p:getLevel() return 100 end
	function p:getSex() return PLAYERSEX_MALE end
	function p:getPosition() return {} end
	function p:sendTextMessage(kind, text) events[#events + 1] = { at = now, what = "msg", text = text } end
	function p:getClient() return { version = 1511, os = 11 } end
	function p:refreshTrackedMissions() end
	function p:processAutomaticQuestTracker() end
	players[id] = p
	return p
end
local anna = newPlayer(100, "Anna")
$update
$send
Npc = {}
local interacting = {}
local npc = setmetatable({ uid = 200 }, { __index = Npc })
function npc:getId() return 200 end
function npc:getName() return "Quest NPC" end
function npc:getPosition() return {} end
function npc:isInteractingWithPlayer(p) return interacting[p:getId()] == true end
function npc:removePlayerInteraction(p) interacting[p:getId()] = nil end
function npc:setPlayerInteraction(p) interacting[p:getId()] = true end
function npc:turnToCreature() return true end
function npc:isMerchant() return false end
function npc:isInTalkRange() return true end
function npc:say(text, kind, ghost, target) events[#events + 1] = { at = now, what = "line", text = text } end
-- an answer's further parts as CipSoft's NPC_FROM (npc.lua builds the packet itself): a line too, its text the last string
NetworkMessage = function()
	local m = { strings = {} }
	function m:addByte() end
	function m:addU16() end
	function m:addU32() end
	function m:addString(v) self.strings[#self.strings + 1] = v end
	function m:sendToPlayer() events[#events + 1] = { at = now, what = "line", text = self.strings[#self.strings] } end
	return m
end

dofile("$lib/npc.lua")
dofile("$lib/npc_system/keyword_handler.lua")
dofile("$lib/npc_system/npc_handler.lua")
setmetatable(Npc, { __call = function() return npc end })
NpcTalkPace = { mode = "fixed", gap = 2000 }

-- a quest step as the engine reports it: the storage event, with the dispatcher cycle of the player's packet
local cycle, value = 0, 0
local function step(p)
	value = value + 1
	p:updateStorage(QUEST_KEY, value, value - 1, cycle)
end
local FIVE = { "One. ...", "Two. ...", "Three. ...", "Four. ...", "Five." }
local function handler(react)
	local h = NpcHandler:new(KeywordHandler:new())
	h:setCallback(CALLBACK_MESSAGE_DEFAULT, function(n, creature, kind, message)
		react(h, n, creature)
		return true
	end)
	return h
end
-- the player's line, handled by `h` (a new packet: a new dispatcher cycle)
local function line(h, p)
	cycle = cycle + 1
	h:onSay(npc, p, TALKTYPE_PRIVATE_PN, "word")
end
local function result()
	local list = {}
	for _, e in ipairs(events) do
		list[#list + 1] = (e.what == "msg" and "MSG" or "L") .. "@" .. (e.at - 1000)
	end
	return table.concat(list, ",")
end
local function begin()
	now, pending, events = 1000, {}, {}
	interacting[100] = true
end
local function run(name, react, later)
	begin()
	local h = handler(react)
	line(h, anna)
	if later then later(h) end
	advance(40000)
	print(name .. "=" .. result())
end

run("BEFORE_ANSWER", function(h, n, p) step(p); h:say(FIVE, n, p) end)
run("AFTER_ANSWER", function(h, n, p) h:say(FIVE, n, p); step(p) end)
run("ONE_LINE", function(h, n, p) step(p); h:say("Done. Well done!", n, p) end)
run("NO_ANSWER", function(h, n, p) step(p) end)
run("TWO_STEPS", function(h, n, p) step(p); h:say(FIVE, n, p); step(p) end)
-- an unchanged write of the quest's key, then the quest moves, in one moment (a quest's refresh writes the stage it has,
-- then the stage moves): the move still gets its message (the unchanged write took the moment's one message)
run("SAME_THEN_MOVE", function(h, n, p) p:updateStorage(QUEST_KEY, value, value, cycle); step(p); h:say("Done. Well done!", n, p) end)
begin()
cycle = cycle + 1
anna:updateStorage(QUEST_KEY, value, value, cycle)
step(anna)
print("SAME_THEN_MOVE_OUTSIDE=" .. result())
-- outside any NPC talk (a chest, a kill: a new cycle, no handling): at once
begin()
cycle = cycle + 1
step(anna)
print("OUTSIDE=" .. result())
-- a later moment, while the NPC still says an earlier answer's parts (no line handled now): at once
run("DURING_PARTS", function(h, n, p) h:say(FIVE, n, p) end, function(h)
	advance(3500)
	cycle = cycle + 1
	step(anna)
end)
-- "bye" while the parts come: the message when the answer is cut, the farewell after
run("CUT_BYE", function(h, n, p) step(p); h:say(FIVE, n, p) end, function(h)
	h:setMessage(MESSAGE_FAREWELL, "Good bye.")
	advance(3500)
	h:unGreet(npc, anna)
end)
-- another word while the parts come (the NPC answers it): the message when the first answer is cut
run("CUT_WORD", function(h, n, p) step(p); h:say(FIVE, n, p) end, function(h)
	advance(3500)
	local h2 = handler(function(hh, n, p) h:say("The job line.", n, p) end)
	line(h2, anna)
end)
-- a second line 50 ms after the first (within Canary's 100 ms timer floor): the first answer is cut at once
run("TWO_LINES_FAST", function(h, n, p) step(p); h:say({ "A one. ...", "A two." }, n, p) end, function(h)
	advance(1050)
	now = 1050
	local h2 = handler(function(hh, n, p) h:say({ "B one. ...", "B two." }, n, p) end)
	line(h2, anna)
end)
-- an NPC's handling inside another's (its callback makes the player speak to other NPCs), then the step and the answer
run("NESTED", function(h, n, p)
	local inner = handler(function() end)
	inner:onSay(npc, p, TALKTYPE_PRIVATE_PN, "word")
	step(p)
	h:say({ "Outer one. ...", "Outer two. ...", "Outer three." }, n, p)
end)
-- a handling that errors half-way, then a step in a later moment (no handling): at once; then a normal handling
begin()
local hErr = handler(function(h, n, p) error("a script error") end)
local okErr = pcall(line, hErr, anna)
advance(1500)
cycle = cycle + 1
step(anna)
local h3 = handler(function(h, n, p) step(p); h:say({ "After one. ...", "After two." }, n, p) end)
advance(2000)
line(h3, anna)
advance(40000)
print("AFTER_ERROR=" .. (okErr and "no error" or "error") .. ":" .. result())
-- the player gone when the message is due
begin()
local hGone = handler(function(h, n, p) step(p); h:say(FIVE, n, p) end)
line(hGone, anna)
advance(5000)
players[100] = nil
advance(40000)
players[100] = anna
local gone = 0
for _, e in ipairs(events) do if e.what == "msg" then gone = gone + 1 end end
print("GONE=" .. gone)
-- D113: the library's mode "together" (every part in one moment)
NpcTalkPace = { mode = "together" }
run("TOGETHER", function(h, n, p) step(p); h:say(FIVE, n, p) end)
run("TOGETHER_BYE", function(h, n, p) step(p); h:say(FIVE, n, p) end, function(h)
	h:setMessage(MESSAGE_FAREWELL, "Good bye.")
	advance(1500)
	h:unGreet(npc, anna)
end)
NpcTalkPace = { mode = "fixed", gap = 2000 }
-- nothing kept
local frames, waiting = 0, 0
if NpcTalk then
	frames = #(NpcTalk.frames or {})
	for _ in pairs(NpcTalk.pending or {}) do waiting = waiting + 1 end
end
print("KEPT=" .. frames .. "," .. waiting)
LUA;
$base = tempnam(sys_get_temp_dir(), 'pa3'); // (tempnam makes the file: both go at the end)
$tmp = $base . '.lua';
file_put_contents($tmp, $lua);
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
@unlink($base);
$text = implode("\n", $out);
$check($code === 0, 'the NPC library and quests.lua\'s functions load under LuaJIT with stand-ins' . ($code === 0 ? '' : ': ' . substr($text, 0, 600)));
$got = [];
foreach ($out as $l) {
	if (preg_match('/^([A-Z_]+)=(.*)$/', $l, $mm)) {
		$got[$mm[1]] = $mm[2];
	}
}
$g = fn(string $k): string => $got[$k] ?? '(none)';
$five = 'L@1000,L@3000,L@5000,L@7000,L@9000,MSG@9100';
$check($g('BEFORE_ANSWER') === $five, 'the quest moves, then the NPC\'s five-part answer: the message 100 ms after the last part (' . $g('BEFORE_ANSWER') . ')');
$check($g('AFTER_ANSWER') === $five, 'the answer, then the quest moves: the same (' . $g('AFTER_ANSWER') . ')');
$check($g('ONE_LINE') === 'L@1000,MSG@1100', 'a one-line answer: the message 100 ms after it (' . $g('ONE_LINE') . ')');
$check($g('NO_ANSWER') === 'MSG@0', 'the NPC says nothing: the message at the end of the handling (' . $g('NO_ANSWER') . ')');
$check($g('TWO_STEPS') === $five, 'two steps in one line: one message, after the answer (' . $g('TWO_STEPS') . ')');
$check($g('SAME_THEN_MOVE') === 'L@1000,MSG@1100', 'an unchanged write of the quest\'s key, then the quest moves, in one line: the move still gets its message (' . $g('SAME_THEN_MOVE') . ')');
$check($g('SAME_THEN_MOVE_OUTSIDE') === 'MSG@0', '... and outside any NPC talk, in one moment (' . $g('SAME_THEN_MOVE_OUTSIDE') . ')');
$check($g('OUTSIDE') === 'MSG@0', 'outside any NPC talk (a chest, a kill): at once, as before (' . $g('OUTSIDE') . ')');
$check($g('DURING_PARTS') === 'L@1000,L@3000,MSG@2500,L@5000,L@7000,L@9000' || $g('DURING_PARTS') === 'L@1000,MSG@2500,L@3000,L@5000,L@7000,L@9000', 'while the NPC still says an earlier answer\'s parts: at once (' . $g('DURING_PARTS') . ')');
$check($g('CUT_BYE') === 'L@1000,MSG@2500,L@3500', '"bye" while the parts come: the message when the answer is cut, then the farewell (' . $g('CUT_BYE') . ')');
$check($g('CUT_WORD') === 'L@1000,MSG@2500,L@3500', 'another word answered while the parts come: the message when the first answer is cut (' . $g('CUT_WORD') . ')');
$check($g('TWO_LINES_FAST') === 'MSG@50,L@1050,L@3050', 'a second line 50 ms after the first: the first answer is cut, its message comes before the second answer (' . $g('TWO_LINES_FAST') . ')');
$check($g('NESTED') === 'L@1000,L@3000,L@5000,MSG@5100', 'one NPC\'s handling inside another\'s: the outer step still waits for the outer answer (' . $g('NESTED') . ')');
$check($g('AFTER_ERROR') === 'error:MSG@500,L@2000,L@4000,MSG@4100', 'a handling that errors: a later step at once, the next handling as usual (' . $g('AFTER_ERROR') . ')');
$check($g('GONE') === '0', 'the player gone when the message is due: nothing sent (' . $g('GONE') . ')');
$check($g('TOGETHER') === 'L@1000,L@1000,L@1000,L@1000,L@1000,MSG@1100', 'D113\'s "together": the five parts in one moment, the message 100 ms after it (' . $g('TOGETHER') . ')');
$check($g('TOGETHER_BYE') === 'MSG@500,L@1500', 'D113\'s "together", "bye" before the parts are said: the message at the cut, then the farewell (' . $g('TOGETHER_BYE') . ')');
$check($g('KEPT') === '0,0', 'nothing kept once the messages are out (frames, waiting messages: ' . $g('KEPT') . ')');
echo $fail === 0 ? "pa3_questlog_logic: PASS\n" : "pa3_questlog_logic: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
