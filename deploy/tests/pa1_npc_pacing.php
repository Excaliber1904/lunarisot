<?php
// A1 (playtest chat A, 2026-10-14), D113 (chat G, 2026-10-16): WHEN and HOW each part of an NPC answer reaches the
// player, not only what the script handed over (lesson L64: tests that hook NpcHandler.say see calls, not what the player
// gets). Loads the NPC library (server/data/npclib, or the folder in A1_NPCLIB) in LuaJIT with stand-ins for the engine:
// addEvent runs on a simulated clock (at least 100 ms, as Canary's), and timers due at the same time run in the REVERSE
// of the order they were made (Canary's dispatcher keeps its timers in a btree ordered by time only, so equal times have
// no promised order: the parts' order must not hang on it); every line the NPC says (Npc.say) and every packet it sends
// (NetworkMessage) is recorded with its time. Checks:
//   - D113, the library's own mode "together": every part of a five-part answer 1 s after the player's line, in order,
//     from one timer; the first as message mode 10 with the NPC's place (Npc.say), the others as CipSoft's NPC_FROM, mode
//     11, the NPC's name and no place (0xAA, a statement id of our own range, the name, 0x00, level 0, 11, the text);
//   - the pauses callers pass are not taken (OTServBR's 10 ms and 100 ms, Jack's 1 s, the bankers' 3 s, the Flickering
//     Soul's 4 s, Lynda's 10 s; setMessage's): 10.36 covers every NPC and no later update brings a pause back
//     (L82's sweep of TibiaWiki's Updates pages, the library's comment), and Carlos' end (talkGap) follows;
//   - a new answer, a farewell or walking away before the parts are said: none of them said; after: all of them; walking
//     away before a one-line answer is said: nor that one (finding (128) of P0-G2: it came after the walk-away line),
//     while an NPC's line before its own code ends the talk (Carlos) or before it teleports the player in the same
//     moment (the riddler) is still said;
//   - a player streaming to viewers: every part as mode 10 (the livestream keeps the private modes from viewers, and 11
//     is not one);
//   - a second player talking to the same NPC meanwhile gets his own answer, and neither cancels the other;
//   - a player gone or the NPC removed before the parts are due: nothing said, to nobody, no error;
//   - a client on the old protocol (no mode 11): every part as mode 10; an empty part is skipped and the next starts;
//   - NpcTalkPace set to nonsense: the "together" mode; the modes "fixed" (2 s a part, D107) and "length" are kept,
//     each part its own mode-10 line there, with a caller's longer pause for its answer only;
//   - a second load of the file (as `/reload npcs`) sets NpcTalkPace again and keeps NpcHandler's methods;
//   - the real NPC files: Inigo's "portal" (it passes 10 ms) and the Flickering Soul's "Goshnar" (4 s) come at once;
//   - the cost: one timer an answer, no database query.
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
$npcDir = str_replace('\\', '/', getenv('A1_NPCDIR') ?: "$R/server/data-otservbr-global/npc");

// the engine's stand-ins, shared by both scripts: the clock, the players, the NPCs, the packets
$engine = <<<'LUA'
local now, pending, nextId, timers = 0, {}, 0, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	timers = timers + 1
	pending[nextId] = { at = now + math.max(100, delay or 0), fn = fn, args = { ... }, n = select("#", ...) }
	return nextId
end
function stopEvent(id)
	if id then
		pending[id] = nil
	end
end
-- the earliest timer first; of timers due at the same time, the one made LAST first
local function advance(to)
	while true do
		local bestId, best
		for id, ev in pairs(pending) do
			if ev.at <= to and (not best or ev.at < best.at or (ev.at == best.at and id > bestId)) then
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

local queries, errors = 0, 0
db = setmetatable({}, { __index = function() return function() queries = queries + 1 end end })
logger = { error = function() errors = errors + 1 end, warn = function() end, info = function() end, debug = function() end }
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 12, 10
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }

local players, said = {}, {}
local function newPlayer(id, name)
	local p = { uid = id, client = { version = 1511, os = 11 } }
	function p:getId() return id end
	function p:getName() return name end
	function p:getLevel() return 100 end
	function p:getSex() return PLAYERSEX_MALE end
	function p:getPosition() return { x = 100, y = 100, z = 7 } end
	function p:getClient() return self.client end
	function p:isPlayer() return true end
	function p:getStorageValue() return -1 end
	function p:setStorageValue() end
	players[id] = p
	return p
end
Player = function(x)
	if type(x) == "table" then
		return x
	end
	return players[x]
end

-- every line an NPC says to whom, with its mode, as the engine does (npc_functions.cpp luaNpcSay and
-- Game::internalCreatureSay): the target is a player object or a creature id; an id whose player is gone finds no
-- creature, and a line with no creature to say it to is said to everyone in view (to = nil, "aloud"); an empty text is
-- not said
local function sayAsEngine(npc, text, kind, ghost, target, pos)
	if type(text) ~= "string" or text == "" then
		return false
	end
	local who
	if type(target) == "table" then
		who = target:getId()
	elseif type(target) == "number" and players[target] then
		who = target
	end
	said[#said + 1] = { at = now, to = who, kind = kind or TALKTYPE_PRIVATE_NP, place = true, text = text, npc = npc:getName() }
	return true
end

-- a packet the NPC library builds itself: 0xAA (a creature's speech) in CipSoft's NPC_FROM layout is recorded as a line
-- (the name, the mode, the text, no place); any other layout as "BAD"
local function readSpeech(fields)
	local layout = {}
	for i, f in ipairs(fields) do
		layout[i] = f[1]
	end
	local shape = table.concat(layout, ",")
	if shape ~= "byte,u32,string,byte,u16,byte,string" or fields[1][2] ~= 0xAA or fields[4][2] ~= 0 or fields[5][2] ~= 0 then
		return nil, shape
	end
	return { statement = fields[2][2], name = fields[3][2], kind = fields[6][2], text = fields[7][2] }
end
local packets = 0
NetworkMessage = function()
	local m = { fields = {} }
	function m:addByte(v) self.fields[#self.fields + 1] = { "byte", v } end
	function m:addU16(v) self.fields[#self.fields + 1] = { "u16", v } end
	function m:addU32(v) self.fields[#self.fields + 1] = { "u32", v } end
	function m:addString(v) self.fields[#self.fields + 1] = { "string", v } end
	function m:addPosition(v) self.fields[#self.fields + 1] = { "position", v } end
	function m:sendToPlayer(p)
		packets = packets + 1
		local who = type(p) == "table" and p:getId() or p
		local s, shape = readSpeech(self.fields)
		if not s then
			said[#said + 1] = { at = now, to = who, kind = -1, place = false, text = "BAD " .. tostring(shape) }
			return true
		end
		said[#said + 1] = { at = now, to = who, kind = s.kind, place = false, text = s.text, npc = s.name, statement = s.statement }
		return true
	end
	return m
end

-- the parts one player got: times, modes (with "p" for a place), texts
local function got(to, field)
	local list = {}
	for _, s in ipairs(said) do
		if s.to == to then
			if field == "at" then
				list[#list + 1] = tostring(s.at)
			elseif field == "kind" then
				list[#list + 1] = tostring(s.kind) .. (s.place and "p" or "")
			else
				list[#list + 1] = s.text
			end
		end
	end
	return table.concat(list, field == "text" and "|" or ",")
end
local function out(name, value)
	print(name .. "=" .. tostring(value))
end
LUA;

$lua = $engine . <<<'LUA'

local anna, bert = newPlayer(100, "Anna"), newPlayer(101, "Bert")
local interacting = {}
Npc = {}
local npc = setmetatable({ uid = 200 }, { __index = Npc })
function npc:getId() return 200 end
function npc:getName() return "Pacing NPC" end
function npc:getPosition() return { x = 101, y = 100, z = 7 } end
function npc:isInteractingWithPlayer(p) return interacting[p:getId()] == true end
function npc:removePlayerInteraction(p) interacting[p:getId()] = nil end
function npc:setPlayerInteraction(p) interacting[p:getId()] = true end
function npc:turnToCreature() return true end
function npc:isMerchant() return false end
function npc:say(text, kind, ghost, target, pos) return sayAsEngine(self, text, kind, ghost, target, pos) end

dofile(LIB .. "/npc.lua")
dofile(LIB .. "/npc_system/keyword_handler.lua")
dofile(LIB .. "/npc_system/npc_handler.lua")
-- the file's own setting, before any case changes it
print("FILE_PACE=" .. (type(NpcTalkPace) == "table" and tostring(NpcTalkPace.mode) or "none"))
local FILE_PACE = NpcTalkPace
NpcDialog.remove = NpcDialog.remove or function() end
NpcDialog.sendWindow = NpcDialog.sendWindow or function() end
-- npc.lua finds the NPC again by its id when a line is due (npcGone: it was removed meanwhile)
local npcGone = false
setmetatable(Npc, { __call = function() if npcGone then return nil end return npc end })

local function reset(pace)
	now, pending, said, timers, queries, packets, errors = 0, {}, {}, 0, 0, 0, 0
	interacting = {}
	anna.client, bert.client = { version = 1511, os = 11 }, { version = 1511, os = 11 }
	NpcTalkPace = pace or FILE_PACE
	local h = NpcHandler:new(KeywordHandler:new())
	interacting[100], interacting[101] = true, true
	return h
end
local FIVE = { "One, |PLAYERNAME|. ...", "Two. ...", "Three. ...", "Four. ...", "Five." }

-- 1. D113: a five-part answer, all at once 1 s after the line, in order, the first with the NPC's place
local h = reset()
h:say(FIVE, npc, anna)
out("TOGETHER_TIMERS", timers)
advance(20000)
out("TOGETHER_TIMES", got(100, "at"))
out("TOGETHER_KINDS", got(100, "kind"))
out("TOGETHER_TEXTS", got(100, "text"))
out("TOGETHER_QUERIES", queries)
local names, statements, inRange = {}, {}, true
for _, s in ipairs(said) do
	if s.kind == 11 then
		names[s.npc] = true
		statements[#statements + 1] = s.statement
		inRange = inRange and s.statement >= 0x40000000 and s.statement <= 0x7FFFFFFF
	end
end
local distinct = {}
for _, st in ipairs(statements) do distinct[st] = true end
local nDistinct = 0
for _ in pairs(distinct) do nDistinct = nDistinct + 1 end
out("TOGETHER_NAME", names["Pacing NPC"] == true and "Pacing NPC" or "?")
out("TOGETHER_STATEMENTS", #statements .. " in range " .. tostring(inRange) .. ", distinct " .. nDistinct)

-- 2. the pauses callers pass, and an NPC's own (setMessage): all at once
local delays = {}
for _, d in ipairs({ 10, 100, 1000, 3000, 4000, 10000 }) do
	h = reset()
	h:say({ "First. ...", "Second. ...", "Third." }, npc, anna, d)
	advance(40000)
	delays[#delays + 1] = d .. ":" .. got(100, "at")
end
out("CALLER_DELAYS", table.concat(delays, ";"))
h = reset()
h:setMessage(MESSAGE_GREET, "Hello.", 2500)
h:say({ "Own one. ...", "Own two." }, npc, anna)
advance(20000)
out("NPC_OWN_TIMES", got(100, "at"))
-- the bankers' sendMessages (3 s): "bank account" is two parts
h = reset()
h:sendMessages("bank account", { ["bank account"] = { "Every Tibian has one. ...", "Would you like to know more?" } }, npc, anna, true, 3000)
advance(20000)
out("BANKER_TIMES", got(100, "at") .. "#" .. got(100, "kind"))
-- Carlos ends his talk after talkGap's pauses (carlos.lua releaseAfter): none now
h = reset()
out("TALKGAP", tostring(h:talkGap("A part. ...", 4000)) .. "," .. tostring(h:talkGap("A part. ...")))

-- 3. a new answer, "bye", walking away before the parts are said: none said
h = reset()
h:say(FIVE, npc, anna)
advance(500)
h:say("A new line.", npc, anna)
advance(20000)
out("CANCEL_NEW", got(100, "text") .. "@" .. got(100, "at"))
h = reset()
h:say(FIVE, npc, anna)
advance(1500)
h:say("A new line.", npc, anna)
advance(20000)
out("AFTER_PARTS", got(100, "text"))
h = reset()
h:setMessage(MESSAGE_FAREWELL, "Good bye, |PLAYERNAME|.")
h:say(FIVE, npc, anna)
advance(500)
h:unGreet(npc, anna)
advance(20000)
out("BYE", got(100, "text"))
h = reset()
h:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")
h:say(FIVE, npc, anna)
advance(500)
h:onWalkAway(npc, anna)
advance(20000)
out("WALK", got(100, "text") .. "#aloud:" .. got(nil, "text") .. "@" .. got(nil, "at"))
-- an answer of one line, then walking away before it is said (finding (128) of P0-G2): it came after the walk-away line
h = reset()
h:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")
h:say("One line.", npc, anna)
advance(500)
h:onWalkAway(npc, anna)
advance(20000)
out("WALK_ONE_LINE", got(100, "text") .. "#aloud:" .. got(nil, "text"))
-- an NPC's line, then it teleports the player in the same moment (the riddler, Captain Waverider, the Gate Guardian):
-- the move ends the talk through onCloseChannel and the walk-away, and the line is still said (the review of chat G)
h = reset()
h:setMessage(MESSAGE_WALKAWAY, "Well, bye then.")
h:say("WRONG!", npc, anna)
h:onCloseChannel(npc, anna)
advance(20000)
out("LINE_THEN_TELEPORT", got(100, "text") .. "@" .. got(100, "at") .. "#aloud:" .. got(nil, "text"))
-- an NPC's line, then its code ends the talk (Carlos' way): the line is still said
h = reset()
h:say("A last line.", npc, anna)
h:removeInteraction(npc, anna)
advance(20000)
out("LINE_THEN_END", got(100, "text") .. "@" .. got(100, "at"))

-- 4. two players at one NPC: Bert's answer 2.5 s into Anna's
h = reset()
h:say(FIVE, npc, anna)
advance(2500)
h:say({ "Bert one. ...", "Bert two. ...", "Bert three." }, npc, bert)
advance(20000)
out("TWO_ANNA", got(100, "at") .. "#" .. got(100, "kind"))
out("TWO_BERT", got(101, "at") .. "#" .. got(101, "kind"))
h = reset()
h:say(FIVE, npc, anna)
advance(500)
h:say({ "Bert one. ...", "Bert two." }, npc, bert)
advance(20000)
out("TWO_SAME_SECOND", #got(100, "text") > 0 and got(100, "at") .. "/" .. got(101, "at") or "anna none")

-- 5. a player gone (an answer to a word said without a greeting: nothing cancels it) or the NPC removed before the parts
h = reset()
interacting[100] = nil
h:say(FIVE, npc, anna)
advance(500)
players[100] = nil
advance(20000)
players[100] = anna
out("LOGOUT", "#" .. #said .. "#packets:" .. packets)
h = reset()
h:say(FIVE, npc, anna)
advance(500)
npcGone = true
advance(20000)
npcGone = false
out("NPC_GONE", "#" .. #said .. "#errors:" .. errors)

-- 6. a player streaming to viewers (the livestream forwards every speech but the private modes, 10 and not 11), an
-- old-protocol client, and an empty part
h = reset()
anna.getLivestreamViewersCount = function() return 2 end
h:say(FIVE, npc, anna)
advance(20000)
anna.getLivestreamViewersCount = function() return 0 end
out("STREAMER", got(100, "at") .. "#" .. got(100, "kind"))
h = reset()
h:say({ "No viewers. ...", "None." }, npc, anna)
advance(20000)
anna.getLivestreamViewersCount = nil
out("STREAMER_NO_VIEWERS", got(100, "kind"))
h = reset()
anna.client = { version = 1098, os = 2 }
h:say(FIVE, npc, anna)
advance(20000)
out("OLD_CLIENT", got(100, "at") .. "#" .. got(100, "kind"))
h = reset()
h:say({ "", "Two. ...", "Three." }, npc, anna)
advance(20000)
out("EMPTY_PART", got(100, "text") .. "#" .. got(100, "kind"))

-- 7. NpcTalkPace set to nonsense by a test or a reload: no Lua error, at once
local bad = { { "a number", 5 }, { "a word for the mode", { mode = "x" } }, { "no mode", { gap = 2000 } }, { "nothing", nil } }
local results = {}
for _, b in ipairs(bad) do
	h = reset()
	NpcTalkPace = b[2]
	local ok = pcall(function() h:say({ "First. ...", "Second." }, npc, anna) end)
	advance(20000)
	results[#results + 1] = b[1] .. ":" .. (ok and got(100, "at") or "error")
end
out("BAD_PACE", table.concat(results, ";"))

-- 8. the modes kept for a step back (D107's 2 s, the pause by length): each part its own line with the NPC's place
h = reset({ mode = "fixed", gap = 2000 })
h:say(FIVE, npc, anna)
out("FIXED_TIMERS", timers)
advance(20000)
out("FIXED_TIMES", got(100, "at") .. "#" .. got(100, "kind"))
h = reset({ mode = "length", base = 1000, perChar = 15, min = 2000, max = 5000 })
h:say({ string.rep("a", 40), string.rep("b", 116) .. "{xy}", string.rep("c", 300), string.rep("d", 10), "e" }, npc, anna)
advance(30000)
out("LENGTH_TIMES", got(100, "at"))
h = reset({ mode = "fixed", gap = 2000 })
h:say({ "Bank one. ...", "Bank two." }, npc, anna, 3000)
advance(20000)
out("FIXED_OWN_DELAY", got(100, "at"))
h = reset({ mode = "fixed", gap = 2000 })
h:say({ "Short one. ...", "Short two." }, npc, anna, 10)
advance(20000)
out("FIXED_SHORT_DELAY", got(100, "at"))

-- 9. a second load of the file (as `/reload npcs`): NpcTalkPace is set again, NpcHandler keeps its methods
NpcTalkPace = { mode = "fixed", gap = 1234 }
local sayBefore = NpcHandler.say
dofile(LIB .. "/npc_system/npc_handler.lua")
out("RELOAD_PACE_SET", type(NpcTalkPace) == "table" and NpcTalkPace.gap ~= 1234 and NpcTalkPace.mode == FILE_PACE.mode)
out("RELOAD_SAME_METHODS", NpcHandler.say == sayBefore)
LUA;

// the real NPC files (Inigo passes 10 ms, the Flickering Soul 4 s), with the real library and its modules
$real = $engine . <<<'LUA'

SPEECHBUBBLE_SAILOR, SPEECHBUBBLE_BANKER, SPEECHBUBBLE_TRADE = 1, 2, 3
table.contains = table.contains or function(list, value)
	for _, v in pairs(list) do
		if v == value then
			return true
		end
	end
	return false
end
configKeys = setmetatable({}, { __index = function(_, k) return k end })
configManager = { getBoolean = function() return false end, getNumber = function() return 0 end, getString = function() return "" end }
local npcs, npcByName, npcIds = {}, {}, 1000
Npc = {}
local function newNpc(name)
	npcIds = npcIds + 1
	local id = npcIds
	local n = setmetatable({ uid = id, interacting = {} }, { __index = Npc })
	function n:getId() return id end
	function n:getName() return name end
	function n:getPosition() return { x = 101, y = 100, z = 7 } end
	function n:isInteractingWithPlayer(p) return self.interacting[p:getId()] ~= nil end
	function n:removePlayerInteraction(p) self.interacting[p:getId()] = nil end
	function n:setPlayerInteraction(p, topic) self.interacting[p:getId()] = topic or 0 end
	function n:turnToCreature() return true end
	function n:isMerchant() return false end
	function n:closeShopWindow() end
	function n:isInTalkRange() return true end
	function n:getSpeechBubble() return 0 end
	function n:say(text, kind, ghost, target, pos) return sayAsEngine(self, text, kind, ghost, target, pos) end
	npcs[id], npcByName[name] = n, n
	return n
end
setmetatable(Npc, { __call = function(_, x)
	if type(x) == "table" then
		return x
	end
	return type(x) == "string" and npcByName[x] or npcs[x]
end })
Game = { createNpcType = function(name) return { name = name, register = function() end } end }

dofile(NPCDIR .. "/../lib/core/storages.lua")
dofile(LIB .. "/npc.lua")
dofile(LIB .. "/npc_system/keyword_handler.lua")
dofile(LIB .. "/npc_system/npc_handler.lua")
dofile(LIB .. "/npc_system/modules.lua")
dofile(LIB .. "/npc_system/custom_modules.lua")

local function loadNpc(file, name)
	local caught
	local realCreate = Game.createNpcType
	Game.createNpcType = function(n)
		caught = realCreate(n)
		return caught
	end
	dofile(NPCDIR .. "/" .. file)
	Game.createNpcType = realCreate
	return newNpc(name), caught
end
local nextPlayer = 300
-- "hi", then the word once the greeting is said; what the player got from the word on (ms after it), from the NPC
local function answer(file, name, word)
	local ok, result = pcall(function()
		local n, t = loadNpc(file, name)
		nextPlayer = nextPlayer + 1
		local p = newPlayer(nextPlayer, "Bot " .. nextPlayer)
		function p:soulWarQuestKV() return { get = function() return nil end, set = function() end } end
		t.onSay(n, p, TALKTYPE_SAY, "hi")
		advance(now + 3000)
		local from, start = #said, now
		t.onSay(n, p, TALKTYPE_PRIVATE_PN, word)
		advance(now + 20000)
		local times, kinds, count = {}, {}, 0
		for i = from + 1, #said do
			local s = said[i]
			if s.to == p:getId() then
				count = count + 1
				times[#times + 1] = tostring(s.at - start)
				kinds[#kinds + 1] = tostring(s.kind) .. (s.place and "p" or "")
			end
		end
		return table.concat(times, ",") .. "#" .. table.concat(kinds, ",")
	end)
	return ok and result or ("ERROR " .. tostring(result):gsub("\n", " "))
end
out("INIGO_PORTAL", answer("inigo.lua", "Inigo", "portal"))
out("SOUL_GOSHNAR", answer("flickering_soul.lua", "Flickering Soul", "Goshnar"))
LUA;

$run = function (string $code) use ($luajit, $lib, $npcDir): array {
	$head = sprintf("local LIB, NPCDIR = %s, %s\n", json_encode($lib, JSON_UNESCAPED_SLASHES), json_encode($npcDir, JSON_UNESCAPED_SLASHES));
	$base = tempnam(sys_get_temp_dir(), 'pa1'); // (tempnam makes the file: both go at the end)
	$tmp = $base . '.lua';
	file_put_contents($tmp, $head . $code);
	$out = [];
	exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
	@unlink($tmp);
	@unlink($base);
	return [$code, $out];
};
$got = [];
foreach (['the library' => $lua, 'the real NPC files' => $real] as $label => $code) {
	[$exit, $out] = $run($code);
	$check($exit === 0, "$label load under LuaJIT with stand-ins" . ($exit === 0 ? '' : ': ' . substr(implode("\n", $out), 0, 600)));
	foreach ($out as $l) {
		if (preg_match('/^([A-Z_]+)=(.*)$/', $l, $m)) {
			$got[$m[1]] = $m[2];
		}
	}
}
$g = fn(string $k): string => $got[$k] ?? '(none)';
$five = 'One, Anna. ...|Two. ...|Three. ...|Four. ...|Five.';
$check($g('FILE_PACE') === 'together', 'the library\'s own mode is "together": every part at once, as 15.11 (D113; got ' . $g('FILE_PACE') . ')');
$check($g('TOGETHER_TIMES') === '1000,1000,1000,1000,1000', 'a five-part answer: every part 1 s after the line (got ' . $g('TOGETHER_TIMES') . ' ms)');
$check($g('TOGETHER_TEXTS') === $five, 'the parts in their order, the name filled in, though the clock runs timers due together in reverse (' . $g('TOGETHER_TEXTS') . ')');
$check($g('TOGETHER_KINDS') === '10p,11,11,11,11', 'the first part with the NPC\'s place (mode 10), the others as CipSoft\'s NPC_FROM (mode 11, no place) (' . $g('TOGETHER_KINDS') . ')');
$check($g('TOGETHER_NAME') === 'Pacing NPC' && $g('TOGETHER_STATEMENTS') === '4 in range true, distinct 4', 'the mode-11 packets: 0xAA, the NPC\'s name, a suffix byte 0 and level 0, a statement id of our own range each (' . $g('TOGETHER_STATEMENTS') . ')');
$check($g('TOGETHER_TIMERS') === '1' && $g('TOGETHER_QUERIES') === '0', 'the cost: one timer for the answer, no database query (got ' . $g('TOGETHER_TIMERS') . ' timers, ' . $g('TOGETHER_QUERIES') . ' queries)');
$want = '10:1000,1000,1000;100:1000,1000,1000;1000:1000,1000,1000;3000:1000,1000,1000;4000:1000,1000,1000;10000:1000,1000,1000';
$check($g('CALLER_DELAYS') === $want, 'the pauses callers pass (10 ms, 100 ms, Jack\'s 1 s, the bankers\' 3 s, the Flickering Soul\'s 4 s, Lynda\'s 10 s) are not taken (' . $g('CALLER_DELAYS') . ')');
$check($g('NPC_OWN_TIMES') === '1000,1000', 'an NPC\'s own pause (setMessage\'s delay) is not taken (' . $g('NPC_OWN_TIMES') . ')');
$check($g('BANKER_TIMES') === '1000,1000#10p,11', 'the bankers\' "bank account" (sendMessages, 3 s): both parts at once (' . $g('BANKER_TIMES') . ')');
$check($g('TALKGAP') === '0,0', 'talkGap is 0 in "together" (Carlos ends his talk 0.5 s after his parts): ' . $g('TALKGAP'));
$check($g('CANCEL_NEW') === 'A new line.@1500', 'a new answer within the second: the first answer\'s parts are never said (' . $g('CANCEL_NEW') . ')');
$check($g('AFTER_PARTS') === $five . '|A new line.', 'a new answer after the parts were said: all of them, then the new line (' . $g('AFTER_PARTS') . ')');
$check($g('BYE') === 'Good bye, Anna.', '"bye" before the parts are said: the farewell only (' . $g('BYE') . ')');
$check($g('WALK') === '#aloud:Well, bye then.@800', 'walking away before the parts are said: the walk-away line aloud 300 ms later, no part (' . $g('WALK') . ')');
$check($g('WALK_ONE_LINE') === '#aloud:Well, bye then.', 'walking away before a one-line answer is said: the walk-away line only, as for an answer\'s parts (finding (128) of P0-G2; ' . $g('WALK_ONE_LINE') . ')');
$check($g('LINE_THEN_TELEPORT') === 'WRONG!@1000#aloud:Well, bye then.', 'an NPC\'s line, then it teleports the player in the same moment (the walk-away through onCloseChannel): the line is still said (' . $g('LINE_THEN_TELEPORT') . ')');
$check($g('STREAMER') === '1000,1000,1000,1000,1000#10p,10p,10p,10p,10p' && $g('STREAMER_NO_VIEWERS') === '10p,11', 'a player streaming to viewers: every part as mode 10, which the livestream keeps from them (mode 11 would reach them); with no viewers, mode 11 (' . $g('STREAMER') . '; ' . $g('STREAMER_NO_VIEWERS') . ')');
$check($g('LINE_THEN_END') ==='A last line.@1000', 'an NPC\'s line, then its code ends the talk (Carlos\' way): the line is still said (' . $g('LINE_THEN_END') . ')');
$check($g('TWO_ANNA') ==='1000,1000,1000,1000,1000#10p,11,11,11,11' && $g('TWO_BERT') === '3500,3500,3500#10p,11,11', 'two players at one NPC: each gets his own answer at once, 1 s after his line (Anna ' . $g('TWO_ANNA') . '; Bert ' . $g('TWO_BERT') . ')');
$check($g('TWO_SAME_SECOND') === '1000,1000,1000,1000,1000/1500,1500', 'Bert\'s line in the second Anna waits: neither cancels the other (' . $g('TWO_SAME_SECOND') . ')');
$check($g('LOGOUT') === '#0#packets:0', 'a player gone before the parts are due: nothing said, to nobody (' . $g('LOGOUT') . ')');
$check($g('NPC_GONE') === '#0#errors:0', 'the NPC removed before the parts are due: nothing said, no error (' . $g('NPC_GONE') . ')');
$check($g('OLD_CLIENT') === '1000,1000,1000,1000,1000#10p,10p,10p,10p,10p', 'a client on the old protocol (no mode 11): every part as mode 10, at once (' . $g('OLD_CLIENT') . ')');
$check($g('EMPTY_PART') === 'Two. ...|Three.#10p,11', 'an empty part is skipped and the next one starts the answer (' . $g('EMPTY_PART') . ')');
$check($g('BAD_PACE') === 'a number:1000,1000;a word for the mode:1000,1000;no mode:1000,1000;nothing:1000,1000', 'NpcTalkPace set to nonsense: no Lua error, at once (' . $g('BAD_PACE') . ')');
$check($g('FIXED_TIMES') === '1000,3000,5000,7000,9000#10p,10p,10p,10p,10p' && $g('FIXED_TIMERS') === '5', 'the mode "fixed" kept (D107): 2 s a part, each its own mode-10 line, a timer each (' . $g('FIXED_TIMES') . ', ' . $g('FIXED_TIMERS') . ' timers)');
$check($g('LENGTH_TIMES') === '1000,3000,5770,10770,12770', 'the mode "length" kept: 1 s + 15 ms a letter of the part before, 2-5 s (' . $g('LENGTH_TIMES') . ')');
$check($g('FIXED_OWN_DELAY') === '1000,4000' && $g('FIXED_SHORT_DELAY') === '1000,3000', 'in "fixed", a caller\'s longer pause paces its answer and a shorter one gives way (' . $g('FIXED_OWN_DELAY') . '; ' . $g('FIXED_SHORT_DELAY') . ')');
$check($g('RELOAD_PACE_SET') === 'true' && $g('RELOAD_SAME_METHODS') === 'true', 'a second load of the file (as /reload npcs) sets NpcTalkPace again and keeps NpcHandler\'s methods (' . $g('RELOAD_PACE_SET') . ', ' . $g('RELOAD_SAME_METHODS') . ')');
$check($g('INIGO_PORTAL') === '1000,1000,1000#10p,11,11', 'Inigo\'s real "portal" (he passes 10 ms): three parts at once, 1 s after the word (' . $g('INIGO_PORTAL') . ')');
$check($g('SOUL_GOSHNAR') === '1000,1000#10p,11', 'the Flickering Soul\'s real "Goshnar" (it passes 4 s): two parts at once (' . $g('SOUL_GOSHNAR') . ')');
echo $fail === 0 ? "pa1_npc_pacing: PASS\n" : "pa1_npc_pacing: FAIL ($fail)\n";
exit($fail === 0 ? 0 : 1);
