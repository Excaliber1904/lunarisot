-- A5 (2026-10-01): broken staff commands, called as the god does (t.capture loads each script without registering it).
-- Every change to the bot is undone at the end. Needs 1 bot (run.ps1 -Bots 1 -Seconds 50 a5_broken_commands).
return function(t)
	local god, bot = t.player, Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local name = bot:getName()

	local messages, dialogs = {}, {}
	local realText, realCancel, realDialog = Player.sendTextMessage, Player.sendCancelMessage, Player.showTextDialog
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == god:getId() and type(text) == "string" then
			messages[#messages + 1] = text
		end
		return realText(self, kind, text, ...)
	end
	Player.sendCancelMessage = function(self, text, ...)
		if self:getId() == god:getId() and type(text) == "string" then
			messages[#messages + 1] = text
		end
		return realCancel(self, text, ...)
	end
	Player.showTextDialog = function(self, itemId, text, ...)
		if self:getId() == god:getId() then
			dialogs[#dialogs + 1] = text
		end
		return realDialog(self, itemId, text, ...)
	end
	local function last()
		return messages[#messages] or "(nothing)"
	end
	local function talk(file, words)
		for _, c in ipairs(t.capture(file)) do
			for _, arg in ipairs(c.args) do
				if arg == words then
					return c
				end
			end
		end
	end

	local cleanup = {}
	local ok, err = pcall(function()
		-- /removetaint, /changeflowmap (Soul War)
		local removeTaint = talk("data-otservbr-global/scripts/quests/soul_war/soul_war_mechanics.lua", "/removetaint")
		local kv = bot:soulWarQuestKV()
		local taint = bot:getTaintNameByNumber(1, true)
		local had = kv:get(taint)
		kv:set(taint, true)
		removeTaint.onSay(god, "/removetaint", name .. ", 1")
		t.check(not kv:get(taint) and last():find("Removed taint level: 1", 1, true) == 1, "/removetaint: the player's taint 1 removed (" .. last() .. ")")
		removeTaint.onSay(god, "/removetaint", name .. ", 1")
		t.check(last() == name .. " has no taint level 1.", "/removetaint again: says there is none (" .. last() .. ")")
		removeTaint.onSay(god, "/removetaint", name)
		t.check(last():find("Usage: /removetaint", 1, true) == 1, "/removetaint without a level: usage")
		if had then
			kv:set(taint, had)
		end
		t.check(type(SoulWarQuest.ebbAndFlow.mapsPath.ebbFlow) == "string", "/changeflowmap ebb: the map path exists (" .. tostring(SoulWarQuest.ebbAndFlow.mapsPath.ebbFlow) .. ")")
		local flowMap = talk("data-otservbr-global/scripts/quests/soul_war/soul_war_mechanics.lua", "/changeflowmap")
		flowMap.onSay(god, "/changeflowmap", "high tide")
		t.check(last() == "Usage: /changeflowmap empty, inundate or ebb", "/changeflowmap with an unknown word: usage")

		-- /zones
		local zones = talk("data/scripts/talkactions/god/zones.lua", "/zones")
		zones.onSay(god, "/zones", "size")
		t.check(last():find("Usage: /zones size, <zone name>", 1, true) == 1, "/zones size without a zone: usage (" .. last() .. ")")
		zones.onSay(god, "/zones", "size, no such zone")
		t.check(last():find("Zone not found: no such zone", 1, true) == 1, "/zones with an unknown zone: not found")

		-- /vip
		local vip = talk("data/scripts/talkactions/god/manage_vip.lua", "/vip")
		vip.onSay(god, "/vip", "check")
		t.check(last():find("Command invalid.", 1, true) == 1, "/vip check without a name: usage")
		vip.onSay(god, "/vip", "")
		t.check(last():find("Command invalid.", 1, true) == 1, "/vip without anything: usage")

		-- /inbox
		local inbox = talk("data/scripts/talkactions/god/inbox_command.lua", "/inbox")
		local function inboxCount(id)
			local n, box = 0, bot:getStoreInbox()
			for i = 0, box:getSize() - 1 do
				local item = box:getItem(i)
				if item and item:getId() == id then
					n = n + 1
				end
			end
			return n
		end
		local before = inboxCount(3046)
		inbox.onSay(god, "/inbox", name .. ", add, 3046")
		inbox.onSay(god, "/inbox", name .. ", add, 3046")
		t.check(inboxCount(3046) == before + 2, "/inbox add: two magic light wands in the Store inbox (" .. last() .. ")")
		inbox.onSay(god, "/inbox", name .. ", remove, 3046")
		t.check(inboxCount(3046) == 0 and last():find("Removed " .. (before + 2) .. " item(s)", 1, true) == 1, "/inbox remove: all of them gone (" .. last() .. ")")
		inbox.onSay(god, "/inbox", name)
		t.check(last():find("Usage: /inbox", 1, true) == 1, "/inbox without a word: usage")

		-- /attr (the bot in front of the god). P0-E2 (2026-10-05): the god goes to an open square outside the Thais temple
		-- and faces east, the bot stands there; both go back afterwards. Wherever the god stood after the tests before, the
		-- square he faced could be blocked, a house's (no entry), a stair or a field: the bot did not get there and /attr
		-- said "Creature not found." (seen twice)
		local home, godHome, facing = bot:getPosition(), god:getPosition(), god:getDirection()
		local spot, front = Position(32312, 32122, 7), Position(32313, 32122, 7)
		cleanup[#cleanup + 1] = function()
			bot:teleportTo(home)
			god:teleportTo(godHome)
			god:setDirection(facing)
		end
		god:teleportTo(spot)
		god:setDirection(DIRECTION_EAST)
		local tile = Tile(front)
		local busy = tile and tile:getTopCreature()
		if busy and busy:isMonster() then
			busy:remove() -- (a wandering rat or the like)
		end
		local moved = bot:teleportTo(front, true)
		local function where(p)
			return string.format("%d,%d,%d", p.x, p.y, p.z)
		end
		t.check(god:getPosition() == spot and moved and bot:getPosition() == front, string.format("/attr: the bot stands in front of the god (god %s, bot %s)", where(god:getPosition()), where(bot:getPosition())))
		local attr = talk("data/scripts/talkactions/god/attributes.lua", "/attr")
		local maxHealth, maxMana = bot:getMaxHealth(), bot:getMaxMana()
		attr.onSay(god, "/attr", "maxHealth, " .. (maxHealth + 5))
		attr.onSay(god, "/attr", "MAXMANA, " .. (maxMana + 5))
		t.check(bot:getMaxHealth() == maxHealth + 5 and bot:getMaxMana() == maxMana + 5, string.format("/attr maxHealth and MAXMANA work (health %d, mana %d)", bot:getMaxHealth(), bot:getMaxMana()))
		bot:setMaxHealth(maxHealth)
		bot:setMaxMana(maxMana)

		-- /getstorage, /setstorage by the script path
		t.capture("data/scripts/talkactions/god/manage_storage.lua")
		local key = Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard
		local value = bot:getStorageValue(key)
		god:setStorageValueTalkaction("Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard, 7, " .. name)
		t.check(bot:getStorageValue(key) == 7, "/setstorage by path: set (" .. last() .. ")")
		god:getStorageValueTalkaction(name .. ", Quest.U8_2.TheInquisitionQuest.WalterGuard")
		t.check(last():find("(" .. key .. ") of player " .. name .. " is: 7.", 1, true) ~= nil, "/getstorage by path: " .. last())
		god:getStorageValueTalkaction(name .. ", Storage.No.Such.Thing")
		t.check(last():find("Unknown storage", 1, true) == 1, "/getstorage with an unknown path: says so")
		bot:setStorageValue(key, value)

		-- /gotohouse
		local gotoHouse = talk("data/scripts/talkactions/god/goto_house.lua", "/gotohouse")
		local godPos = god:getPosition()
		gotoHouse.onSay(god, "/gotohouse", name)
		t.check(last() == name .. " has no house." and god:getPosition() == godPos, "/gotohouse <player without a house>: the god is told, nobody moves (" .. last() .. ")")

		-- /spy with a bag inside the backpack
		local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
		if t.check(backpack ~= nil, "the bot has a backpack") then
			local bag = Container(backpack:addItem(2853, 1):getUniqueId())
			bag:addItem(3031, 5)
			cleanup[#cleanup + 1] = function()
				bag:remove()
			end
			local spy = talk("data/scripts/talkactions/gm/spy.lua", "/spy")
			spy.onSay(god, "/spy", name)
			local text = dialogs[#dialogs] or ""
			t.check(text:find("bag", 1, true) ~= nil and text:find("gold coin (5x)", 1, true) ~= nil, "/spy lists a bag inside the backpack and its gold")
		end

		-- /addmount all, /addaddon all (undone below)
		local mountsBefore = {}
		for id = 1, 300 do
			mountsBefore[id] = bot:hasMount(id)
		end
		local addMount = talk("data/scripts/talkactions/god/add_mount.lua", "/addmount")
		addMount.onSay(god, "/addmount", name .. ", all")
		local newest = true
		for id = 232, 236 do
			newest = newest and bot:hasMount(id)
		end
		t.check(newest, "/addmount all: the mounts 232-236 too")
		for id = 1, 300 do
			if not mountsBefore[id] and bot:hasMount(id) then
				bot:removeMount(id)
			end
		end
		local missing = { 1808, 1809, 1824, 1825, 1831, 1832, 1837, 1838, 1860, 1861 }
		local file = io.open(CORE_DIRECTORY .. "/XML/outfits.xml", "r")
		local xml = file:read("*a")
		file:close()
		local owned = {}
		for lookType in xml:gmatch('<outfit[^>]-%slooktype="(%d+)"') do
			owned[tonumber(lookType)] = bot:hasOutfit(tonumber(lookType))
		end
		cleanup[#cleanup + 1] = function()
			local added = {}
			for lookType, had in pairs(owned) do
				if not had and bot:hasOutfit(lookType) then
					added[#added + 1] = lookType
				end
			end
			bot:removeOutfitsForever(added)
		end
		local addAddon = talk("data/scripts/talkactions/god/add_addon.lua", "/addaddon")
		addAddon.onSay(god, "/addaddon", name .. ", all, 0")
		-- an outfit belongs to one sex (outfits.xml type 0 female, 1 male): the bot can own only its own sex's ones
		local sexOf = {}
		for sex, lookType in xml:gmatch('<outfit type="(%d)" looktype="(%d+)"') do
			sexOf[tonumber(lookType)] = tonumber(sex)
		end
		local all, checked = true, {}
		for _, lookType in ipairs(missing) do
			if sexOf[lookType] == bot:getSex() then
				all = all and bot:hasOutfit(lookType)
				checked[#checked + 1] = lookType
			end
		end
		t.check(all and #checked == 5, "/addaddon all: Fiend Slayer, Winged Druid, Monk, Martial Artist and Illuminator too (" .. table.concat(checked, ", ") .. ")")
	end)
	for i = #cleanup, 1, -1 do
		pcall(cleanup[i])
	end
	Player.sendTextMessage, Player.sendCancelMessage, Player.showTextDialog = realText, realCancel, realDialog
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
