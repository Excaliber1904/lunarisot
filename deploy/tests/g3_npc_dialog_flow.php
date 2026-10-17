<?php
// G3 (chat G, 2026-10-16; the owner's D113): when the NPC library opens and closes the dialog window (packet 0x1C), with
// the real library (server/data/npclib, or the folder in G3_NPCLIB), the real modules/scripts/npc/npc_dialog.lua (or the
// file in G3_DIALOG) and two NPCs built as OTServBR builds them (a captain's travel question, whose "no" is a keyword
// with `reset`, and a banker), in LuaJIT with stand-ins for the engine. Checks (G3's review found the first two):
//   - "no" to the captain's question starts his keywords over and the talk goes on: the window stays open (it was
//     closed: the window shut in the middle of a talk, about 2,200 such keywords in OTServBR's NPC files);
//   - a farewell and a walk-away close it once (they closed it twice);
//   - two NPCs in one talk: a farewell to one sends the window with the other; to the last one, the close;
//   - an NPC's code that ends a talk that never began sends nothing; a talk the engine ended by itself (the NPC moved
//     out of reach, no removeInteraction) is closed by its walk-away (G3's second review);
//   - CipSoft's 15.11 client gets no 0x1C at any step.
// The client in these cases is a 15.13 one (Canary's own rule), so the old files can run it too; the Lunaris Client's
// word is g3_npc_dialog_gate.php's.
//   tools\php\php.exe deploy\tests\g3_npc_dialog_flow.php            (in deploy/tests/tools-suite.ps1)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$luajit = "$R\\tools\\vcpkg\\packages\\luajit_x64-windows-static-release\\tools\\luajit\\luajit.exe";
$lib = str_replace('\\', '/', getenv('G3_NPCLIB') ?: "$R/server/data/npclib");
$dialog = str_replace('\\', '/', getenv('G3_DIALOG') ?: "$R/server/data/modules/scripts/npc/npc_dialog.lua");
$npcDir = str_replace('\\', '/', getenv('G3_NPCDIR') ?: "$R/server/data-otservbr-global/npc");
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

$lua = sprintf("local LIB, DIALOG, NPCDIR = %s, %s, %s\n", json_encode($lib, JSON_UNESCAPED_SLASHES), json_encode($dialog, JSON_UNESCAPED_SLASHES), json_encode($npcDir, JSON_UNESCAPED_SLASHES)) . <<<'LUA'
local now, pending, nextId = 0, {}, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	pending[nextId] = { at = now + math.max(100, delay or 0), fn = fn, args = { ... }, n = select("#", ...) }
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
db = setmetatable({}, { __index = function() return function() end end })
logger = { error = function() end, warn = function() end, info = function() end, debug = function() end }
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 12, 10
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
CLIENTOS_OTCLIENT_LINUX, CLIENTOS_OTCLIENT_WINDOWS, CLIENTOS_OTCLIENT_MAC = 10, 11, 12
SPEECHBUBBLE_SAILOR, SPEECHBUBBLE_BANKER, SPEECHBUBBLE_TRADE, SPEECHBUBBLE_HIRELING = 1, 2, 3, 7
getFormattedWorldTime = function() return "12:00" end
IsTravelFree = function() return false end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }
configKeys = setmetatable({}, { __index = function(_, k) return k end })
configManager = { getBoolean = function() return false end, getNumber = function() return 0 end, getString = function() return "" end }
table.contains = table.contains or function(list, value)
	for _, v in pairs(list) do
		if v == value then
			return true
		end
	end
	return false
end

local players = {}
local function newPlayer(id, name, version, os)
	local p = { uid = id }
	function p:getId() return id end
	function p:getName() return name end
	function p:getLevel() return 100 end
	function p:getSex() return PLAYERSEX_MALE end
	function p:getPosition() return { x = 100, y = 100, z = 7 } end
	function p:getClient() return { version = version, os = os } end
	function p:getLastLoginSaved() return 5000 end
	function p:isPlayer() return true end
	function p:getStorageValue() return -1 end
	function p:setStorageValue() end
	function p:kv() return { scoped = function() return { get = function() return nil end } end } end
	players[id] = p
	return p
end
Player = function(x)
	if type(x) == "table" then
		return x
	end
	return players[x]
end

-- what each player got: the lines (by Npc.say or a hand-built 0xAA) and the dialog window packets
local said, windows = {}, {}
local function record0x1C(fields, to)
	local open = fields[2][2] == 0
	local entry = { at = now, to = to, open = open, ids = {}, buttons = {} }
	if open then
		local count = fields[3][2]
		for i = 1, count do
			entry.ids[#entry.ids + 1] = fields[3 + i][2]
		end
		for i = 5 + count, #fields, 2 do
			entry.buttons[#entry.buttons + 1] = fields[i + 1] and fields[i + 1][2] or "?"
		end
	end
	windows[#windows + 1] = entry
end
NetworkMessage = function()
	local m = { fields = {} }
	function m:addByte(v) self.fields[#self.fields + 1] = { "byte", v } end
	function m:addU16(v) self.fields[#self.fields + 1] = { "u16", v } end
	function m:addU32(v) self.fields[#self.fields + 1] = { "u32", v } end
	function m:addString(v) self.fields[#self.fields + 1] = { "string", v } end
	function m:addPosition(v) self.fields[#self.fields + 1] = { "position", v } end
	function m:sendToPlayer(p)
		local who = type(p) == "table" and p:getId() or p
		if self.fields[1] and self.fields[1][2] == 0x1C then
			record0x1C(self.fields, who)
		else
			said[#said + 1] = { at = now, to = who, text = self.fields[#self.fields] and self.fields[#self.fields][2] }
		end
		return true
	end
	return m
end

local npcs, npcByName, npcIds = {}, {}, 0x80000000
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
	function n:say(text, kind, ghost, target)
		if type(text) == "string" and text ~= "" then
			said[#said + 1] = { at = now, to = type(target) == "table" and target:getId() or target, text = text }
		end
		return true
	end
	npcs[id], npcByName[name] = n, n
	return n
end
setmetatable(Npc, { __call = function(_, x)
	if type(x) == "table" then
		return x
	end
	return type(x) == "string" and npcByName[x] or npcs[x]
end })

pcall(dofile, NPCDIR .. "/../lib/core/storages.lua")
dofile(LIB .. "/npc.lua")
dofile(DIALOG)
dofile(LIB .. "/npc_system/keyword_handler.lua")
dofile(LIB .. "/npc_system/npc_handler.lua")
dofile(LIB .. "/npc_system/modules.lua")
dofile(LIB .. "/npc_system/custom_modules.lua")
NpcDialogProfessionByName = { ["test captain"] = "sailor", ["test banker"] = "banker" }

-- a captain as OTServBR's captains are built (captain_bluebear.lua: the travel question, its "no" with `reset`)
local function newCaptain()
	local npc = newNpc("Test Captain")
	local kh = KeywordHandler:new()
	local h = NpcHandler:new(kh)
	h:setMessage(MESSAGE_GREET, "Welcome on board, |PLAYERNAME|.")
	h:setMessage(MESSAGE_FAREWELL, "Good bye.")
	h:setMessage(MESSAGE_WALKAWAY, "Good bye then.")
	local node = kh:addKeyword({ "carlin" }, StdModule.say, { npcHandler = h, text = "Do you seek a passage to Carlin for 110 gold?" })
	node:addChildKeyword({ "no" }, StdModule.say, { npcHandler = h, text = "We would like to serve you some time.", reset = true })
	h:addModule(FocusModule:new(), "Test Captain", true, true, true)
	return npc, h
end
local function newBanker()
	local npc = newNpc("Test Banker")
	local kh = KeywordHandler:new()
	local h = NpcHandler:new(kh)
	h:setMessage(MESSAGE_GREET, "Yes? What may I do for you?")
	h:setMessage(MESSAGE_FAREWELL, "Good bye.")
	h:addModule(FocusModule:new(), "Test Banker", true, true, true)
	return npc, h
end

local function windowsFor(p, from)
	local list = {}
	for i = (from or 0) + 1, #windows do
		local w = windows[i]
		if w.to == p:getId() then
			list[#list + 1] = w.open and ("open:" .. #w.ids .. ":" .. table.concat(w.buttons, ",")) or "close"
		end
	end
	return table.concat(list, " | ")
end
local function line(h, npc, p, text, kind)
	h:onSay(npc, p, kind or TALKTYPE_PRIVATE_PN, text)
	advance(now + 3000)
end
local function lastSaid(p)
	for i = #said, 1, -1 do
		if said[i].to == p:getId() then
			return said[i].text
		end
	end
	return ""
end
local function out(k, v) print(k .. "=" .. tostring(v)) end

local function flow(p)
	local captain, h = newCaptain()
	local mark = #windows
	line(h, captain, p, "hi", TALKTYPE_SAY)
	out("GREET", windowsFor(p, mark))
	line(h, captain, p, "carlin")
	mark = #windows
	line(h, captain, p, "no")
	out("NO_SAID", lastSaid(p))
	out("NO_WINDOW", windowsFor(p, mark))
	out("NO_TALK", h:checkInteraction(captain, p) and "on" or "off")
	mark = #windows
	line(h, captain, p, "bye")
	out("BYE_SAID", lastSaid(p))
	out("BYE_WINDOW", windowsFor(p, mark))
	line(h, captain, p, "hi", TALKTYPE_SAY)
	mark = #windows
	h:onWalkAway(captain, p)
	advance(now + 3000)
	out("WALK_WINDOW", windowsFor(p, mark))
	-- two NPCs
	local banker, hb = newBanker()
	local captain2, h2 = newCaptain()
	mark = #windows
	line(h2, captain2, p, "hi", TALKTYPE_SAY)
	line(hb, banker, p, "hi", TALKTYPE_SAY)
	out("TWO_GREET", windowsFor(p, mark))
	mark = #windows
	line(hb, banker, p, "bye")
	out("TWO_BYE_ONE", windowsFor(p, mark))
	mark = #windows
	line(h2, captain2, p, "bye")
	out("TWO_BYE_LAST", windowsFor(p, mark))
	-- an NPC's code that ends a talk that never began (a greeting callback that refuses calls removeInteraction), while
	-- the window shows another NPC: nothing sent
	local captain3, h3 = newCaptain()
	local banker2, hb2 = newBanker()
	line(h3, captain3, p, "hi", TALKTYPE_SAY)
	mark = #windows
	hb2:removeInteraction(banker2, p)
	advance(now + 1000)
	out("NO_TALK_END", windowsFor(p, mark))
	-- a talk the engine ended by itself (the NPC moved out of reach: no removeInteraction), then its walk-away: one close
	captain3.interacting[p:getId()] = nil
	mark = #windows
	h3:onWalkAway(captain3, p)
	advance(now + 1000)
	out("ENGINE_END", windowsFor(p, mark))
end

out("ANNA", "start")
flow(newPlayer(100, "Anna", 1513, 5))
local cip = newPlayer(101, "Cip", 1511, 5)
local cipMark = #windows
flow(cip)
local cipWindows = 0
for i = cipMark + 1, #windows do
	if windows[i].to == 101 then
		cipWindows = cipWindows + 1
	end
end
out("CIP_WINDOWS", cipWindows)
LUA;

$tmpBase = tempnam(sys_get_temp_dir(), 'g3f');
$tmp = $tmpBase . '.lua';
file_put_contents($tmp, $lua);
$out = [];
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
@unlink($tmpBase);
$got = [];
foreach ($out as $l) {
	if (preg_match('/^([A-Z_]+)=(.*)$/', $l, $m)) {
		if (!isset($got[$m[1]])) {
			$got[$m[1]] = $m[2];
		}
	} else {
		echo "  lua: $l\n";
	}
}
$g = fn(string $k): string => $got[$k] ?? '(none)';
$check($code === 0, 'the library, npc_dialog.lua and two NPCs load and run under LuaJIT (exit ' . $code . ')');
$check($g('GREET') === 'open:1:yes,no,bye,sail', 'a greeting opens the window with the captain\'s buttons (' . $g('GREET') . ')');
$check($g('NO_SAID') === 'We would like to serve you some time.' && $g('NO_TALK') === 'on', '"no" to his question: his answer, and the talk goes on (' . $g('NO_SAID') . ', ' . $g('NO_TALK') . ')');
$check($g('NO_WINDOW') === '', '... and the window stays open: nothing sent (' . ($g('NO_WINDOW') ?: 'nothing') . ')');
$check($g('BYE_SAID') === 'Good bye.' && $g('BYE_WINDOW') === 'close', '"bye": the farewell and one close (' . $g('BYE_WINDOW') . ')');
$check($g('WALK_WINDOW') === 'close', 'walking away: one close (' . $g('WALK_WINDOW') . ')');
$check($g('TWO_GREET') === 'open:1:yes,no,bye,sail | open:2:yes,no,bye,deposit all,withdraw,balance', 'two NPCs: the window with one, then both, the last one\'s buttons (' . $g('TWO_GREET') . ')');
$check($g('TWO_BYE_ONE') === 'open:1:yes,no,bye,sail', 'a farewell to one: the window with the other (' . $g('TWO_BYE_ONE') . ')');
$check($g('TWO_BYE_LAST') === 'close', 'a farewell to the last: one close (' . $g('TWO_BYE_LAST') . ')');
$check($g('NO_TALK_END') === '', 'an NPC\'s code ending a talk that never began, the window open for another NPC: nothing sent (' . ($g('NO_TALK_END') ?: 'nothing') . ')');
$check($g('ENGINE_END') === 'close', 'a talk the engine ended by itself: its walk-away closes the window (' . ($g('ENGINE_END') ?: 'nothing') . ')');
$check($g('CIP_WINDOWS') === '0', 'CipSoft\'s 15.11 client gets no 0x1C at any step (' . $g('CIP_WINDOWS') . ')');
echo $fail === 0 ? "g3_npc_dialog_flow: all passed\n" : "g3_npc_dialog_flow: $fail failed\n";
exit($fail === 0 ? 0 : 1);
