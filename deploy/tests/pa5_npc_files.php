<?php
// A5 (playtest chat A, chat N1's prompt deploy/quest-chats/N1-NPC-TALK-FIXES.md, and the A5 review of 2026-10-15): the
// NPCs N1's two traps reach, in their real files (server/data-otservbr-global/npc, or the folder in A5_NPCDIR) with the
// real library (server/data/npclib, or A5_NPCLIB), in LuaJIT with stand-ins for the engine (no server, and no gold or
// paws on a bot):
//   - Captain Dreadnought's donation: "donate", then any other word, or "no", then "yes" gave the gold away (her open
//     questions are hers to close, keepsKeywordQuestion, and only her first two are asked again); "donate", "yes" still
//     gives it, and her first question still stays open after a word she asks again for;
//   - Tom: the paws question gets its "yes" on mission 6's first step (his mission's root "yes" took it); any other
//     word drops it first ("paws", "how are you", "yes" handed the paws in); "mission" gets the offer's answers
//     ("mission", "no" declined the start; "mission", "yes" made the offer again);
//   - a refused greeting starts no talk, so quest words sent at once move nothing: Vascalir (too experienced), Atrad,
//     Emperor Rehal, Kazzan (the scare), Maryza, Vescu, Jean Pierre outside August, Charos (no attunement left), the
//     Oracle (below level 8); a greeting accepted within the second after a refusal is not ended by the refusal's old
//     delayed goodbye (Emperor Rehal);
//   - an NPC's own greeting keeps its line and the talk (Kazzan, Jean Pierre in August), and Carlos sends a player on
//     with his line and no talk at steps 6 (no food), 7 and 8.
//   tools\php\php.exe deploy\tests\pa5_npc_files.php            (in deploy/tests/tools-suite.ps1)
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

$path = fn (string $env, string $default): string => str_replace('\\', '/', getenv($env) ?: $default);
$lib = $path('A5_NPCLIB', "$R/server/data/npclib");
$npcDir = $path('A5_NPCDIR', "$R/server/data-otservbr-global/npc");
$dp = "$R/server/data-otservbr-global";
$quote = fn (string $s): string => json_encode($s, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
$head = sprintf("local LIB, NPCDIR, DP = %s, %s, %s\n", $quote($lib), $quote($npcDir), $quote(str_replace('\\', '/', $dp)));
$lua = $head . <<<'LUA'
local now, pending, nextId = 0, {}, 0
function addEvent(fn, delay, ...)
	nextId = nextId + 1
	pending[nextId] = { at = now + (delay or 0), fn = fn, args = { ... }, n = select("#", ...) }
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
logger = {
	error = function(...) print("LOGGER_ERROR " .. tostring(select(1, ...))) end,
	warn = function(...) print("LOGGER_WARN " .. tostring(select(1, ...))) end,
	info = function() end,
	debug = function() end,
}
-- Jean Pierre talks in August only: the month he sees
local realDate = os.date
local fakeMonth
os.date = function(fmt, t)
	local d = realDate(fmt, t)
	if fmt == "*t" and fakeMonth and type(d) == "table" then
		d.month = fakeMonth
	end
	return d
end
TALKTYPE_SAY, TALKTYPE_PRIVATE_PN, TALKTYPE_PRIVATE_NP = 1, 4, 5
PLAYERSEX_FEMALE, PLAYERSEX_MALE = 0, 1
MAPMARK_GREENSOUTH, MAPMARK_FLAG, MAPMARK_BAG = 1, 2, 3
CONST_ME_MAGIC_BLUE, CONST_ME_TELEPORT, CONST_ME_POFF = 1, 2, 3
CONST_SLOT_WHEREEVER = 0
CONDITION_FIRE, CONDITION_DRUNK = 1, 2
SPEECHBUBBLE_TRADE = 2
MESSAGE_TRADE, MESSAGE_EVENT_ADVANCE, MESSAGE_INFO_DESCR = 1, 2, 3
VOCATION = { ID = { NONE = 0 }, BASE_ID = { NONE = 0, SORCERER = 1, DRUID = 2, PALADIN = 3, KNIGHT = 4, MONK = 9 } }
getFormattedWorldTime = function() return "12:00" end
Blessings = { getBlessingCost = function() return 0 end, getPvpBlessingCost = function() return 0 end }
IsTravelFree = function() return false end
IsRunningGlobalDatapack = function() return true end
configKeys = { LEARN_SPELLS = 1 }
configManager = { getBoolean = function() return false end, getNumber = function() return 0 end }
Position = function(x, y, z) return { x = x, y = y, z = z, sendMagicEffect = function() end } end
CONST_ME_TUTORIALARROW, MESSAGE_GAME_HIGHLIGHT = 4, 4
table.contains = table.contains or function(list, value)
	for _, v in pairs(list) do
		if v == value then
			return true
		end
	end
	return false
end
-- the libraries two refusing NPCs ask: no cobra's mark, no parcel delivered
TheAncientTombs = { cobraMarked = function() return false end, useCobraMark = function() end }
initializeParcelDelivery = function() return {} end
-- a condition (Markwin's file makes one at load): every method does nothing
Condition = function() return setmetatable({}, { __index = function() return function() end end }) end
CONDITION_PARAM_TICKS, CONDITION_OUTFIT = 1, 1
TOWNS_LIST = setmetatable({}, { __index = function(t, k)
	local v = (rawget(t, "__n") or 0) + 1
	rawset(t, "__n", v)
	rawset(t, k, v)
	return v
end })
Town = function(id) return { getId = function() return id end } end
-- the packets the library builds itself (npc.lua: an answer's further parts as CipSoft's NPC_FROM, chat G, D113): this
-- test reads what NpcHandler.say got, so they go nowhere
NetworkMessage = function() return setmetatable({}, { __index = function() return function() return true end end }) end

dofile(DP .. "/lib/core/storages.lua")
-- the Oracle's lines and her journey (lib/quests/child_of_destiny.lua needs half the datapack): a line is its key
ChildOfDestiny = { T = setmetatable({}, { __index = function(_, key) return "<" .. key .. ">" end }), toIsle = function() end }
-- the Almanac's lines (Kazzan's file reads them at load)
Almanac = { LINES = setmetatable({}, { __index = function(_, key) return "<" .. tostring(key) .. ">" end }) }

-- players
local players = {}
local function newPlayer(id, name, level)
	local p = { uid = id, storage = {}, items = {}, outfit = { lookType = 128 }, level = level or 100, money = 0, bank = 0, conditions = {} }
	function p:getId() return id end
	function p:getGuid() return id end
	function p:getPlayer() return self end
	function p:getName() return name end
	function p:getLevel() return self.level end
	function p:getSex() return PLAYERSEX_MALE end
	function p:getPosition() return { x = 0, y = 0, z = 7, sendMagicEffect = function() end } end
	function p:getStorageValue(k) return self.storage[k] or -1 end
	function p:setStorageValue(k, v) self.storage[k] = v end
	function p:getItemCount(item) return self.items[item] or 0 end
	function p:addItem(item, n) self.items[item] = (self.items[item] or 0) + (n or 1) return true end
	function p:addItemEx() return true end
	function p:removeItem(item, n)
		n = n or 1
		if (self.items[item] or 0) < n then
			return false
		end
		self.items[item] = self.items[item] - n
		return true
	end
	function p:getOutfit() return self.outfit end
	function p:hasOutfit(lookType) return self.outfits ~= nil and self.outfits[lookType] == true end
	function p:addOutfit() end
	function p:addOutfitAddon() end
	function p:getCondition(kind) return self.conditions[kind] end
	function p:isPremium() return true end
	function p:isPlayer() return true end
	function p:addMapMark() end
	function p:getMoney() return self.money end
	function p:removeMoney(n)
		if self.money < n then
			return false
		end
		self.money = self.money - n
		return true
	end
	function p:getBankBalance() return self.bank end
	function p:removeMoneyBank(n)
		if self.money + self.bank < n then
			return false
		end
		local carried = math.min(self.money, n)
		self.money = self.money - carried
		self.bank = self.bank - (n - carried)
		return true
	end
	function p:sendTextMessage() end
	function p:teleportTo() return true end
	function p:setTown() end
	function p:getClient() return { version = 1511 } end
	function p:getVocation()
		return { getName = function() return "Knight" end, getBaseId = function() return 4 end, getId = function() return 0 end }
	end
	players[id] = p
	return p
end
Player = function(x)
	if type(x) == "table" then
		return x
	end
	return players[x]
end

-- the old free functions (the old code's callbacks call them)
getPlayerStorageValue = function(cid, key) return Player(cid):getStorageValue(key) end
setPlayerStorageValue = function(cid, key, value) return Player(cid):setStorageValue(key, value) end
getPlayerItemCount = function(cid, item) return Player(cid):getItemCount(item) end
doPlayerRemoveItem = function(cid, item, n) return Player(cid):removeItem(item, n) end
doPlayerAddOutfit = function() return true end
getPlayerSex = function(cid) return Player(cid):getSex() end

-- NPCs
local npcs, npcByName = {}, {}
local npcIds = 1000
Npc = {}
local function newNpc(name)
	npcIds = npcIds + 1
	local id = npcIds
	local n = setmetatable({ uid = id, interacting = {}, name = name }, { __index = Npc })
	function n:getId() return id end
	function n:getName() return name end
	function n:getPosition() return { x = 0, y = 0, z = 7 } end
	function n:isInteractingWithPlayer(p) return self.interacting[p:getId()] ~= nil end
	function n:removePlayerInteraction(p) self.interacting[p:getId()] = nil end
	function n:setPlayerInteraction(p, topic) self.interacting[p:getId()] = topic or 0 end
	function n:turnToCreature() return true end
	function n:isMerchant() return true end
	function n:closeShopWindow() end
	function n:openShopWindow() end
	function n:isInTalkRange() return true end
	function n:getSpeechBubble() return 0 end
	function n:say() end
	npcs[id] = n
	npcByName[name] = n
	return n
end
setmetatable(Npc, { __call = function(_, x)
	if type(x) == "table" then
		return x
	end
	if type(x) == "string" then
		return npcByName[x]
	end
	return npcs[x]
end })

local monstersMade = 0
Game = {
	createNpcType = function(name)
		local t = { name = name }
		function t:register() end
		return t
	end,
	createMonster = function() monstersMade = monstersMade + 1 end,
	createItem = function(id) return { getId = function() return id end } end,
	getWorldType = function() return 1 end,
}

dofile(LIB .. "/npc.lua")
dofile(LIB .. "/npc_system/keyword_handler.lua")
dofile(LIB .. "/npc_system/npc_handler.lua")
dofile(LIB .. "/npc_system/modules.lua")
dofile(LIB .. "/npc_system/custom_modules.lua")

-- what NpcHandler.say got for a player (qw_lib's hook), in order
local heard = {}
local realSay = NpcHandler.say
NpcHandler.say = function(self, message, npc, player, ...)
	if player then
		heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
	end
	return realSay(self, message, npc, player, ...)
end

-- an NPC file, its npcType caught as it registers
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

local printed = {}
local function out(name, value)
	printed[name] = true
	print(name .. "=" .. tostring(value))
end
-- one NPC's cases: an error in them is their result (the old code reaches lines that never run now), the rest go on
local function cases(names, fn)
	local ok, err = pcall(fn)
	if not ok then
		for _, name in ipairs(names) do
			if not printed[name] then
				out(name, "ERROR " .. (tostring(err):gsub("\n", " ")))
			end
		end
	end
end
local function last() return heard[#heard] or "" end
local function inTalk(npc, p) return npc:isInteractingWithPlayer(p) end

-- a line, then the time for every part of its answer (15 s: at once since D113, 2 s a part in the library's mode "fixed")
local function talk(npc, t, p, line, kind)
	heard = {}
	t.onSay(npc, p, kind or TALKTYPE_PRIVATE_PN, line)
	advance(now + 15000)
	return last()
end
-- a conversation: the greeting in Default chat, the rest in the NPC channel, each line answered first
local function chat(npc, t, p, lines)
	local answers = {}
	for i, line in ipairs(lines) do
		answers[i] = talk(npc, t, p, line, i == 1 and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
	end
	return answers
end
-- the same lines sent at once (no time between them), then the time for the answers
local function atOnce(npc, t, p, lines)
	heard = {}
	t.onSay(npc, p, TALKTYPE_SAY, lines[1])
	for i = 2, #lines do
		t.onSay(npc, p, TALKTYPE_PRIVATE_PN, lines[i])
	end
	advance(now + 15000)
	return table.concat(heard, " | ")
end

local nextPlayer = 1
local function player(level)
	nextPlayer = nextPlayer + 1
	return newPlayer(nextPlayer, "Bot " .. nextPlayer, level)
end

-- Captain Dreadnought: 5000 gold carried, 500 may be taken along (she asks for the rest)
cases({ "DREAD_OTHER", "DREAD_NO", "DREAD_YES", "DREAD_KEEPS" }, function()
	local dread, dreadType = loadNpc("captain_dreadnought.lua", "Captain Dreadnought")
	for _, case in ipairs({
		{ "DREAD_OTHER", { "hi", "donate", "hmm", "yes" } },
		{ "DREAD_NO", { "hi", "donate", "no", "yes" } },
		{ "DREAD_YES", { "hi", "donate", "yes" } },
	}) do
		local p = player()
		p.money = 5000
		local answers = chat(dread, dreadType, p, case[2])
		out(case[1], p.money .. "#" .. answers[#answers])
	end
	local answers = chat(dread, dreadType, player(), { "hi", "yes", "banana", "yes" })
	out("DREAD_KEEPS", answers[3] .. "#" .. answers[4])
end)

-- Tom (Rookgaard): mission 6 of The Rookie Guard, and the bear paws (50 bear paws, 50 wolf paws)
local RG = Storage.Quest.U9_1.TheRookieGuard
local PAWS = Storage.Quest.U7_8.DruidOutfitsRook.DruidBodyAddonRook
cases({ "TOM_PAWS_YES", "TOM_PAWS_OTHER", "TOM_PAWS_MISSION", "TOM_MISSION_NO", "TOM_MISSION_YES" }, function()
	local tom, tomType = loadNpc("tom.lua", "Tom")
	local function pawsPlayer(mission)
		local p = player()
		p:setStorageValue(RG.Mission06, mission)
		p:setStorageValue(PAWS, 1)
		p:addItem(5896, 50)
		p:addItem(5897, 50)
		return p
	end
	local p = pawsPlayer(1)
	local answers = chat(tom, tomType, p, { "hi", "paws", "yes" })
	out("TOM_PAWS_YES", p:getItemCount(5896) .. "/" .. p:getItemCount(5897) .. "#" .. p:getStorageValue(PAWS) .. "#" .. answers[3])
	p = pawsPlayer(-1)
	answers = chat(tom, tomType, p, { "hi", "paws", "how are you", "yes" })
	out("TOM_PAWS_OTHER", p:getItemCount(5896) .. "/" .. p:getItemCount(5897) .. "#" .. p:getStorageValue(PAWS))
	p = pawsPlayer(1)
	answers = chat(tom, tomType, p, { "hi", "paws", "mission" })
	out("TOM_PAWS_MISSION", answers[3])
	p = player()
	p:setStorageValue(RG.Mission06, 1)
	answers = chat(tom, tomType, p, { "hi", "mission", "no" })
	out("TOM_MISSION_NO", p:getStorageValue(RG.Mission06) .. "#" .. answers[3])
	p = player()
	p:setStorageValue(RG.Mission06, 1)
	answers = chat(tom, tomType, p, { "hi", "mission", "yes" })
	out("TOM_MISSION_YES", p:getStorageValue(RG.Mission06) .. "#" .. answers[3])
end)

-- refused greetings, the quest words sent at once
cases({ "VASC_REFUSED" }, function()
	local npc, t = loadNpc("vascalir.lua", "Vascalir")
	local p = player(48)
	atOnce(npc, t, p, { "hi", "yes", "yes" })
	out("VASC_REFUSED", p:getStorageValue(RG.Questline) .. "/" .. p:getStorageValue(RG.Mission02) .. "#" .. tostring(inTalk(npc, p)))
end)
-- (the quality gate chat, 2026-10-15; its luacheck found it, W113 'npc') mission 3's "yes" before the 5 rats: his line,
-- no Lua error (the action named an npc it was never given, since 070a71b8; the library passes it as the 4th argument)
cases({ "VASC_RATS" }, function()
	local npc, t = loadNpc("vascalir.lua", "Vascalir")
	local p = player(5)
	-- (a player on mission 3: the quest line started, mission 2 done)
	p:setStorageValue(RG.Questline, 1)
	p:setStorageValue(RG.Mission02, 5)
	p:setStorageValue(RG.Mission03, 1)
	p:setStorageValue(RG.RatKills, 2)
	local answers = chat(npc, t, p, { "hi", "yes" })
	out("VASC_RATS", answers[2])
end)
cases({ "ATRAD" }, function()
	local npc, t = loadNpc("atrad.lua", "Atrad")
	local p = player()
	local said = atOnce(npc, t, p, { "hi", "addon", "yes", "yes" })
	out("ATRAD", p:getStorageValue(Storage.Atrad) .. "#" .. tostring(inTalk(npc, p)) .. "#" .. said)
end)
local BER = Storage.Quest.U8_4.TheHiddenCityOfBeregar
cases({ "REHAL", "REHAL_RACE" }, function()
	local npc, t = loadNpc("emperor_rehal.lua", "Emperor Rehal")
	local p = player()
	p:setStorageValue(BER.JusticeForAll, 5)
	local said = atOnce(npc, t, p, { "hi", "mission", "yes" })
	out("REHAL", p:getStorageValue(BER.RoyalRescue) .. "#" .. tostring(inTalk(npc, p)) .. "#" .. said)
	-- a refused "hi", then "hail emperor" half a second later: the talk he starts then stays
	p = player()
	heard = {}
	t.onSay(npc, p, TALKTYPE_SAY, "hi")
	advance(now + 500)
	t.onSay(npc, p, TALKTYPE_SAY, "hail emperor")
	advance(now + 700)
	local at12 = inTalk(npc, p)
	advance(now + 3000)
	out("REHAL_RACE", tostring(at12) .. "," .. tostring(inTalk(npc, p)) .. "#" .. table.concat(heard, " | "))
end)
cases({ "KAZZAN_SCARE", "KAZZAN_OWN" }, function()
	local npc, t = loadNpc("kazzan.lua", "Kazzan")
	local WAFQ = Storage.Quest.U8_1.WhatAFoolishQuest
	local p = player()
	p:setStorageValue(WAFQ.Questline, 35)
	p.outfit = { lookType = 65 }
	local said = talk(npc, t, p, "hi", TALKTYPE_SAY)
	local scared = p:getStorageValue(WAFQ.ScaredKazzan)
	local mission = talk(npc, t, p, "mission")
	out("KAZZAN_SCARE", said .. "#" .. scared .. "#" .. tostring(inTalk(npc, p)) .. "#" .. mission)
	p = player()
	talk(npc, t, p, "hi", TALKTYPE_SAY)
	out("KAZZAN_OWN", #heard .. "#" .. last() .. "#" .. tostring(inTalk(npc, p)))
end)
cases({ "MARYZA" }, function()
	local npc, t = loadNpc("maryza.lua", "Maryza")
	local p = player()
	p.money = 1000
	local said = atOnce(npc, t, p, { "hi", "cookbook", "yes" })
	out("MARYZA", p.money .. "#" .. p:getItemCount(3234) .. "#" .. tostring(inTalk(npc, p)) .. "#" .. said)
end)
cases({ "VESCU" }, function()
	local npc, t = loadNpc("vescu.lua", "Vescu")
	local p = player()
	local said = atOnce(npc, t, p, { "hi", "secret", "yes" })
	out("VESCU", tostring(inTalk(npc, p)) .. "#" .. said)
end)
cases({ "JP_OCTOBER", "JP_AUGUST" }, function()
	local npc, t = loadNpc("jean_pierre.lua", "Jean Pierre")
	fakeMonth = 10
	local p = player()
	local said = atOnce(npc, t, p, { "hi", "cook", "yes" })
	out("JP_OCTOBER", tostring(inTalk(npc, p)) .. "#" .. said)
	fakeMonth = 8
	p = player()
	talk(npc, t, p, "hi", TALKTYPE_SAY)
	out("JP_AUGUST", tostring(inTalk(npc, p)) .. "#" .. last())
	fakeMonth = nil
end)
cases({ "CHAROS" }, function()
	local npc, t = loadNpc("charos.lua", "Charos")
	local p = player()
	p:setStorageValue(Storage.Quest.U9_80.AdventurersGuild.CharosTrav, 7)
	local said = atOnce(npc, t, p, { "hi", "yes" })
	out("CHAROS", tostring(inTalk(npc, p)) .. "#" .. said)
end)
cases({ "ORACLE" }, function()
	local npc, t = loadNpc("the_oracle.lua", "The Oracle")
	local p = player(5)
	local said = atOnce(npc, t, p, { "hi", "yes", "yes" })
	out("ORACLE", tostring(inTalk(npc, p)) .. "#" .. said)
end)
-- Carlos (the tutorial island), his last steps
cases({ "CARLOS_6", "CARLOS_7", "CARLOS_8", "CARLOS_6_MEAT" }, function()
	local npc, t = loadNpc("carlos.lua", "Carlos")
	local TB = Storage.Quest.U8_2.TheBeginningQuest
	for _, step in ipairs({ 6, 7, 8 }) do
		local p = player()
		p:setStorageValue(TB.CarlosNpcGreetStorage, step)
		talk(npc, t, p, "hi", TALKTYPE_SAY)
		out("CARLOS_" .. step, tostring(inTalk(npc, p)) .. "#" .. p:getStorageValue(TB.CarlosNpcGreetStorage) .. "#" .. #heard .. "#" .. last())
	end
	local p = player()
	p:setStorageValue(TB.CarlosNpcGreetStorage, 6)
	p:addItem(3577, 1)
	talk(npc, t, p, "hi", TALKTYPE_SAY)
	out("CARLOS_6_MEAT", tostring(inTalk(npc, p)) .. "#" .. last())
end)
-- Dreadnought and a player who never greeted her (Default chat, 5000 gold carried): her donation's question and its
-- "yes" (the second review: 4500 gold taken without a talk)
cases({ "DREAD_UNGREETED" }, function()
	local dread, dreadType = loadNpc("captain_dreadnought.lua", "Captain Dreadnought")
	local p = player()
	p.money = 5000
	local said = {}
	for _, line in ipairs({ "should i donate to the orphans?", "lol", "yes" }) do
		talk(dread, dreadType, p, line, TALKTYPE_SAY)
		for _, h in ipairs(heard) do
			said[#said + 1] = h
		end
	end
	out("DREAD_UNGREETED", p.money .. "#" .. table.concat(said, " | "))
end)
-- Tom on mission 6's last step, the war wolf skin carried: "paws", "yes" hands in the paws and keeps the skin
cases({ "TOM_PAWS_SKIN" }, function()
	local tom, tomType = loadNpc("tom.lua", "Tom")
	local p = player()
	p:setStorageValue(RG.Mission06, 6)
	p:setStorageValue(PAWS, 1)
	p:addItem(5896, 50)
	p:addItem(5897, 50)
	p:addItem(12740, 1)
	chat(tom, tomType, p, { "hi", "paws", "yes" })
	out("TOM_PAWS_SKIN", p:getItemCount(5896) .. "/" .. p:getItemCount(5897) .. "#" .. p:getStorageValue(PAWS) .. "#" .. p:getItemCount(12740) .. "#" .. p:getStorageValue(RG.Mission06))
end)
-- a refusal, then a greeting accepted within half a second: the talk stays (the refusals' old goodbye a second later
-- ended it)
local function race(npc, t, p, first, change, second)
	heard = {}
	t.onSay(npc, p, TALKTYPE_SAY, first)
	advance(now + 500)
	change(p)
	t.onSay(npc, p, TALKTYPE_SAY, second)
	advance(now + 700)
	local at12 = inTalk(npc, p)
	advance(now + 3000)
	return tostring(at12) .. "," .. tostring(inTalk(npc, p))
end
cases({ "RACE_ATRAD" }, function()
	local npc, t = loadNpc("atrad.lua", "Atrad")
	out("RACE_ATRAD", race(npc, t, player(), "hi", function(p)
		p.conditions[CONDITION_FIRE] = true
		p.outfits = { [152] = true, [156] = true }
	end, "hi"))
end)
cases({ "RACE_KAZZAN" }, function()
	local npc, t = loadNpc("kazzan.lua", "Kazzan")
	local p = player()
	p:setStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.Questline, 35)
	p.outfit = { lookType = 65 }
	out("RACE_KAZZAN", race(npc, t, p, "hi", function() end, "hi"))
end)
cases({ "RACE_MARYZA" }, function()
	local npc, t = loadNpc("maryza.lua", "Maryza")
	out("RACE_MARYZA", race(npc, t, player(), "hi", function() end, "hi maryza"))
end)
cases({ "RACE_VESCU" }, function()
	local npc, t = loadNpc("vescu.lua", "Vescu")
	out("RACE_VESCU", race(npc, t, player(), "hi", function(p)
		p.conditions[CONDITION_DRUNK] = true
	end, "hi"))
end)
cases({ "RACE_JEAN_PIERRE" }, function()
	local npc, t = loadNpc("jean_pierre.lua", "Jean Pierre")
	fakeMonth = 10
	local result = race(npc, t, player(), "hi", function()
		fakeMonth = 8
	end, "hi")
	fakeMonth = nil
	out("RACE_JEAN_PIERRE", result)
end)
-- Menesto (Dawnport's cave): his four-part greeting, the talk on; Gamel's call to the bandits, no talk
cases({ "MENESTO" }, function()
	local npc, t = loadNpc("menesto.lua", "Menesto")
	local p = player()
	talk(npc, t, p, "hi", TALKTYPE_SAY)
	local greeting, step = table.concat(heard, " | "), p:getStorageValue(Storage.Dawnport.Tutorial)
	local ready = talk(npc, t, p, "ready")
	out("MENESTO", tostring(inTalk(npc, p)) .. "#" .. step .. "#" .. greeting .. "#" .. ready)
end)
cases({ "GAMEL" }, function()
	local npc, t = loadNpc("gamel.lua", "Gamel")
	local p = player()
	p:setStorageValue(Storage.Quest.U8_1.SecretService.AVINMission01, 1)
	p:addItem(402, 1)
	local before = monstersMade
	talk(npc, t, p, "hi", TALKTYPE_SAY)
	out("GAMEL", tostring(inTalk(npc, p)) .. "#" .. (monstersMade - before) .. "#" .. p:getStorageValue(Storage.Quest.U8_1.SecretService.AVINMission01) .. "#" .. table.concat(heard, " | "))
end)
-- the other refusing greetings of N1's sweep: the refusal, then the NPC's quest words sent at once
for _, a in ipairs({
	{ "OLD_DRAGON_LORD", "an_old_dragon_lord.lua", { [Storage.Dragonfetish] = 1 }, { "hi", "yes", "mushrooms" } },
	{ "WARWOLF", "a_majestic_warwolf.lua", {}, { "hi", "addon", "yes" } },
	{ "RESTLESS_SOUL", "a_restless_soul.lua", {}, { "hi", "story", "yes" } },
	{ "COBRA", "cobra.lua", {}, { "hi", "yes" } },
	{ "EDRON_GUARDSMAN", "edron_guardsman.lua", {}, { "hi", "yes" } },
	{ "GNOME_TROOPER", "gnome_trooper.lua", {}, { "hi", "something", "yes" } },
	{ "MARKWIN", "markwin.lua", {}, { "hi", "letter", "yes" } },
	{ "NURIK", "nurik.lua", {}, { "hi", "dwarven bridge", "yes" } },
	{ "SANTIAGO", "santiago.lua", { [Storage.Quest.U8_2.TheBeginningQuest.SantiagoNpcGreetStorage] = 2 }, { "hi", "hurt", "yes" } },
	{ "ORC_KING", "the_orc_king.lua", {}, { "hi", "lamp", "yes" } },
}) do
	cases({ "A_" .. a[1] }, function()
		local npc, t = loadNpc(a[2], a[1])
		local p = player()
		for key, value in pairs(a[3]) do
			p:setStorageValue(key, value)
		end
		local said = atOnce(npc, t, p, a[4])
		out("A_" .. a[1], tostring(inTalk(npc, p)) .. "#" .. said)
	end)
end
print("DONE_CASES=1")
LUA;

$tmp = sys_get_temp_dir() . '/pa5f-' . getmypid() . '.lua';
file_put_contents($tmp, $lua);
$output = shell_exec('"' . $luajit . '" "' . $tmp . '" 2>&1') ?? '';
@unlink($tmp);
$v = [];
foreach (explode("\n", $output) as $line) {
	if (preg_match('/^([A-Z0-9_]+)=(.*)$/', trim($line), $m)) {
		$v[$m[1]] = $m[2];
	}
}
$get = fn (string $k): string => $v[$k] ?? '(missing)';
$check(isset($v['DONE_CASES']), 'the library and the NPC files loaded and every case ran' . (isset($v['DONE_CASES']) ? '' : ': ' . trim(substr($output, 0, 800))));

// Captain Dreadnought
$check(str_starts_with($get('DREAD_OTHER'), '5000#Good. Got all you want to take to the mainland'), 'Dreadnought: "donate", another word, then "yes": no gold taken, the "yes" answers her first question (' . $get('DREAD_OTHER') . ')');
$check(str_starts_with($get('DREAD_NO'), '5000#Good. Got all you want to take to the mainland'), 'Dreadnought: "donate", "no", then "yes": no gold taken (' . $get('DREAD_NO') . ')');
$check(str_starts_with($get('DREAD_YES'), '500#Well, that\'s really generous of you.'), 'Dreadnought: "donate", "yes" still gives the 4500 gold (' . $get('DREAD_YES') . ')');
$check(str_starts_with($get('DREAD_KEEPS'), 'Errr... was that a foreign language?') && str_contains($get('DREAD_KEEPS'), '#Quick learner, good answer.'), 'Dreadnought: her first question stays open after a word she asks again for (' . $get('DREAD_KEEPS') . ')');
// Tom
$check(str_starts_with($get('TOM_PAWS_YES'), '0/0#2#Excellent! Like promised, here are your bear paws.'), 'Tom: on mission 6\'s first step, "paws", "yes" hands the paws in (his mission\'s "yes" took it: ' . $get('TOM_PAWS_YES') . ')');
$check($get('TOM_PAWS_OTHER') === '50/50#1', 'Tom: "paws", a word a keyword answers, then "yes": the paws stay with the player (' . $get('TOM_PAWS_OTHER') . ')');
$check(str_starts_with($get('TOM_PAWS_MISSION'), 'I can help you get boots, but'), 'Tom: "paws", then "mission" gets the mission\'s offer (' . $get('TOM_PAWS_MISSION') . ')');
$check($get('TOM_MISSION_NO') === '1#Well, then walk Rookgaard barefoot. It\'s up to you!', 'Tom: "mission", "no" declines the offer (it declined the start: ' . $get('TOM_MISSION_NO') . ')');
$check(str_starts_with($get('TOM_MISSION_YES'), '2#That\'s what I thought. I marked the wolf den'), 'Tom: "mission", "yes" takes the mission (it made the offer again: ' . $get('TOM_MISSION_YES') . ')');
// refused greetings
$check($get('VASC_REFUSED') === '-1/-1#false', 'Vascalir: a refused level 48 player\'s "yes", "yes" sent at once start no Rookie Guard, no talk (' . $get('VASC_REFUSED') . ')');
$check(str_starts_with($get('VASC_RATS'), 'You still need to kill 3 more rats.'), 'Vascalir: mission 3\'s "yes" with 2 of 5 rats gets his line (it was a Lua error: ' . $get('VASC_RATS') . ')');
$check(str_starts_with($get('ATRAD'), '-1#false#') && !str_contains($get('ATRAD'), 'task'), 'Atrad: refused (no fire, no outfit), "addon", "yes", "yes" at once: no task, no talk (' . $get('ATRAD') . ')');
$check(str_starts_with($get('REHAL'), '-1#false#'), 'Emperor Rehal: "hi" instead of "hail emperor", the mission words at once: no Royal Rescue, no talk (' . $get('REHAL') . ')');
$check(str_starts_with($get('REHAL_RACE'), 'true,true#') && !str_contains($get('REHAL_RACE'), 'Good bye'), 'Emperor Rehal: a refused "hi", then "hail emperor" half a second later: the talk stays (the old delayed goodbye ended it: ' . $get('REHAL_RACE') . ')');
$check($get('KAZZAN_SCARE') === 'WAAAAAHHH!!!#1#false#', 'Kazzan: the scare (his scream, the quest\'s mark, no talk, then "mission" gets no answer: ' . $get('KAZZAN_SCARE') . ')');
$check($get('KAZZAN_OWN') === '1#Feel welcome in the lands of the children of the enlightened Daraman, |PLAYERNAME|.#true', 'Kazzan: his own welcome, once, the talk on (' . $get('KAZZAN_OWN') . ')');
$check(str_starts_with($get('MARYZA'), '1000#0#false#'), 'Maryza: "hi" instead of "hi maryza", "cookbook", "yes" at once: no 150 gold taken, no cookbook, no talk (' . $get('MARYZA') . ')');
$check(str_starts_with($get('VESCU'), 'false#Oh, two t-trolls.') && substr_count($get('VESCU'), ' | ') === 0, 'Vescu: sober, his trolls, no talk, the quest words get no answer (' . $get('VESCU') . ')');
$check($get('JP_OCTOBER') === 'false#', 'Jean Pierre in October: no greeting, no talk, the cooking words get no answer (' . $get('JP_OCTOBER') . ')');
$check(preg_match('/^true#Greetings, Bot \d+\. What are you doing out here\?$/', $get('JP_AUGUST')) === 1,'Jean Pierre in August: his greeting and the talk (' . $get('JP_AUGUST') . ')');
$check($get('CHAROS') === 'false#Sorry, you have traveled a lot.', 'Charos: no attunement left, "yes" at once: his refusal, no talk, no answer (' . $get('CHAROS') . ')');
$check(preg_match('/^false#[^|]+$/', $get('ORACLE')) === 1, 'the Oracle: below level 8, "yes", "yes" at once: her refusal only, no talk (' . $get('ORACLE') . ')');
// Carlos
$check($get('CARLOS_6') === 'false#6#1#Welcome back, |PLAYERNAME|! Where did you put that delicious piece of food? Did you eat it yourself? Well, if you find another one, please come back.', 'Carlos at step 6 with no food: his line, no talk (' . $get('CARLOS_6') . ')');
$check($get('CARLOS_7') === 'false#8#1#Hey there, |PLAYERNAME|! Well, that\'s how trading with NPCs like me works. I think you are ready now to cross the bridge to Rookgaard! Take care!', 'Carlos at step 7: his last words, step 8, no talk (' . $get('CARLOS_7') . ')');
$check($get('CARLOS_8') === 'false#8#1#Hello again, |PLAYERNAME|! What are you still doing here? You should head over the bridge to Rookgaard village now!', 'Carlos at step 8: his line, no talk (' . $get('CARLOS_8') . ')');
$check(preg_match('/^true#Welcome back, Bot \d+! Do you still have/', $get('CARLOS_6_MEAT')) === 1, 'Carlos at step 6 with meat: his greeting with the player\'s name, the talk on (' . $get('CARLOS_6_MEAT') . ')');
$check($get('DREAD_UNGREETED') === '5000#', 'Dreadnought: a player who never greeted her says "donate" in a line, then "lol", then "yes": no question, no gold taken (' . $get('DREAD_UNGREETED') . ')');
$check($get('TOM_PAWS_SKIN') === '0/0#2#1#6', 'Tom on mission 6\'s last step with the war wolf skin: "paws", "yes" hands in the paws, keeps the skin and the step (paws, addon, skin, step: ' . $get('TOM_PAWS_SKIN') . ')');
foreach (['ATRAD' => 'Atrad (no fire, then fire and the outfit)', 'KAZZAN' => 'Kazzan (the scare, then "hi")', 'MARYZA' => 'Maryza ("hi", then "hi maryza")', 'VESCU' => 'Vescu (sober, then drunk)', 'JEAN_PIERRE' => 'Jean Pierre (October, then August)'] as $key => $who) {
	$check($get("RACE_$key") === 'true,true', "$who: a greeting accepted half a second after a refusal keeps its talk at 1.2 s and 4.2 s (the refusal's old goodbye a second later ended it: " . $get("RACE_$key") . ')');
}
$check(preg_match('/^true#1#Finally, reinforcements - oh but no.*Tell me when you\'re \{ready\}\.#/', $get('MENESTO')) === 1 && !str_contains($get('MENESTO'), 'Greetings,'), 'Menesto: his four-part greeting (not the default one), the tutorial\'s first step, the talk on, and an answer to "ready" (' . $get('MENESTO') . ')');
$check($get('GAMEL') === 'false#2#2#I don\'t like the way you look. Help me boys!', 'Gamel: his call to the bandits, two bandits, the mission\'s next step, no talk, no greeting of the library\'s (' . $get('GAMEL') . ')');
// the other refusing greetings: the refusal's own line (or none), no talk, the quest words get no answer
foreach ([
	'OLD_DRAGON_LORD' => ['An Old Dragonlord, the mushrooms given', 'LEAVE THE DRAGONS\' CEMETERY AT ONCE!'],
	'WARWOLF' => ['A Majestic Warwolf, the druid hat\'s tasks not done', 'GRRRRRRRRRRRRR'],
	'RESTLESS_SOUL' => ['A Restless Soul, before The Ice Islands\' step 37', ''],
	'COBRA' => ['the cobra, no mark of the cobra', 'Begone! Hissssss! You bear not the mark of the cobra!'],
	'EDRON_GUARDSMAN' => ['an Edron guardsman (CipSoft\'s line, N3)', 'Move on. If you need help or have questions, talk to Sir Daniel Steelsoul south of here.'],
	'GNOME_TROOPER' => ['a gnome trooper, no parcel to deliver', ''],
	'MARKWIN' => ['Markwin, a first visit', 'No! The hornless have reached my city! BODYGUARDS TO ME!'],
	'NURIK' => ['Nurik, not the one he waits for', 'Excuse me, but I\'m waiting for someone important!'],
	'SANTIAGO' => ['Santiago, the player sent to his house', 'Oh, what\'s wrong? As I said, simply go to my house south of here and go upstairs. Then come back and we\'ll continue our chat.'],
	'ORC_KING' => ['the Orc King, a first visit', 'Arrrrgh! A dirty paleskin! To me my children! Kill them my guards!'],
] as $key => [$who, $line]) {
	// (the Old Dragonlord shouts his line at every word but a greeting, in his own onSay: every answer is the refusal)
	[$talk, $said] = array_pad(explode('#', $get("A_$key"), 2), 2, '');
	$answers = $said === '' ? [] : explode(' | ', $said);
	$ok = $talk === 'false' && ($line === '' ? $answers === [] : $answers !== [] && array_unique($answers) === [$line]);
	$check($ok, "$who: the refusal" . ($line === '' ? ' (it says nothing)' : '') . ', no talk, the quest words sent at once get no other answer (' . $get("A_$key") . ')');
}
$check(!str_contains($output, 'LOGGER_ERROR') && !str_contains($output, 'LOGGER_WARN') && !preg_match('/\berror\b/i', preg_replace('/^[A-Z0-9_]+=.*$/m', '', $output)), 'no error or warning while they talk' . (preg_match('/LOGGER_(ERROR|WARN)/', $output) ? ': ' . trim(implode(' / ', preg_grep('/LOGGER_/', explode("\n", $output)))) : ''));
echo $fail === 0 ? "pa5_npc_files: all passed\n" : "pa5_npc_files: $fail failed\n";
exit($fail === 0 ? 0 : 1);
