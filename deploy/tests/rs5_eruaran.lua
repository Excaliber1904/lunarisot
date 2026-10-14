-- Eruaran (P0-G, quest lane 1, 2026-10-08; truth sheets deploy/quests/truth/roshamuul-quest.md, dream-warden-outfits.md;
-- npc/eruaran.lua, lib/quests/roshamuul.lua: RS.umbralStep, RS.dreamWardenAddon). The runner reads the run line below
-- from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 rs5_eruaran
-- 1. RS.umbralStep with the bot's real items and the dice (in one pcall): create (the crude piece at 63 of 100, none
--    at 64: the 20 clusters gone, the dream matter kept; a katar too), improve (the umbral piece at 39, failed at 40:
--    the crude piece gone, or the clusters, half each), transform (the master piece at 8; failed: the umbral piece
--    gone, or crude again for 75), too few materials (no dream matter, too few clusters), only forged pieces (tier 1,
--    wherever they are), no room for a created piece (a stub player with a full backpack: nothing taken);
-- 2. RS.dreamWardenAddon with stub players: with the base outfit the mask's addon at once on both looks; a gamemaster
--    (who can wear every outfit) still the mask first;
-- 3. the talk, Bot Tester 1 beside him: CipSoft's greeting, create with "sword" and "axes" asked one or two handed and
--    "bows" at once, improve and transform with the forge's line, "two handed" naming the second piece, the questions'
--    numbers, the answers to "yes" (the step's chance set to 100 or 0 for it, so the result is known; the pieces,
--    dream matter and clusters counted), a forged piece refused, "no", the outfit (base, the claw before the mask,
--    "dream warden mask" reaching his quest code, no mask, the mask taken and kept, again, the claw), "bye".
-- Puts back on every exit (also when the test ends early: t.done is wrapped): the dice, the chances, the say hook, every
-- Umbral piece, cluster, dream matter, mask and claw the test gave or made, the two Dream Warden storages, the bot's
-- place and health (its outfits are never touched).
local GAP = 1200
local CLUSTER, DREAM_MATTER, MASK, CLAW = 20062, 20063, 20276, 20275
local KEYS = { mask = 44411, claw = 44412 } -- Storage.Quest.U10_30.DreamWardenOutfits
local LOOKS = { 577, 578 } -- the Dream Warden outfit, male and female
local BLADE, SLAYER, AXE, BOW, KATAR = { 20064, 20065, 20066 }, { 20067, 20068, 20069 }, { 20070, 20071, 20072 }, { 20082, 20083, 20084 }, { 50163, 50164, 50165 }
local UMBRAL = { 20064, 20065, 20066, 20067, 20068, 20069, 20070, 20071, 20072, 20073, 20074, 20075, 20076, 20077, 20078, 20079, 20080, 20081, 20082, 20083, 20084, 20085, 20086, 20087, 20088, 20089, 20090, 50163, 50164, 50165 }
local IMPROVE = "The raw object is nothing but a pale shadow of its potential. As unsafe and unpredictable the improvement is, it might boot the powers of your item immensely. You can try to improve {swords}, {axes}, {clubs}, {bows}, {crossbows}, {spellbooks} and {katars}. ... But please know that this is possible only for unfused equipment that has not been treated at the Exaltation Forge."
local TRANSFORM = "From time to time fate smiles upon those who take great risks and have strong dreams! If you have the {ingredients}, we can try to give the ultimate refinement to {swords}, {axes}, {clubs}, {bows}, {crossbows}, {spellbooks} and {katars}. ... But please know that this is possible only for unfused equipment that has not been treated at the Exaltation Forge."
local CREATE = "Know this: the creation is an unsecure and dubious procedure. You can try to obtain {swords}, {axes}, {clubs}, {bows}, {crossbows}, {spellbooks} and {katars}."
local ASK_CREATE = "Do you want to spend your dream matter with those 20 clusters of solace and give it a shot. {Yes} or {no}?"

local function beside(bot, npc)
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			bot:teleportTo(pos)
			if bot:getPosition() == pos then
				return true
			end
		end
	end
	return false
end

-- runs fn while math.random(100) / (1, 100) answer `face` and math.random(2) / (1, 2) answer `half`; always puts it back
local function withDice(face, half, fn)
	local real = math.random
	math.random = function(a, b)
		if (a == 100 and b == nil) or (a == 1 and b == 100) then
			return face
		elseif (a == 2 and b == nil) or (a == 1 and b == 2) then
			return half
		end
		return real(a, b)
	end
	local ok, err = pcall(fn)
	math.random = real
	if not ok then
		error(err, 0)
	end
end

-- every item of that id the player holds (in its slots and in every container there)
local function itemsOf(player, itemId)
	local found = {}
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			if item:getId() == itemId then
				found[#found + 1] = item
			end
			if item:isContainer() then
				for _, inner in ipairs(item:getItems(true)) do
					if inner:getId() == itemId then
						found[#found + 1] = inner
					end
				end
			end
		end
	end
	return found
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local RS = rawget(_G, "Roshamuul") or {}
	local botId, home = bot:getId(), bot:getPosition()
	local before = {}
	for _, id in ipairs(UMBRAL) do
		before[id] = bot:getItemCount(id)
	end
	for _, id in ipairs({ CLUSTER, DREAM_MATTER, MASK, CLAW }) do
		before[id] = bot:getItemCount(id)
	end
	local savedKeys = { mask = bot:getStorageValue(KEYS.mask), claw = bot:getStorageValue(KEYS.claw) }
	local chances = RS.UMBRAL_CHANCE and { create = RS.UMBRAL_CHANCE.create, improve = RS.UMBRAL_CHANCE.improve, transform = RS.UMBRAL_CHANCE.transform }
	local own = 0
	for _, id in ipairs(UMBRAL) do
		own = own + before[id]
	end
	if not t.check(own == 0 and before[CLUSTER] == 0 and before[DREAM_MATTER] == 0 and before[MASK] == 0 and before[CLAW] == 0 and not bot:hasOutfit(LOOKS[1]) and not bot:hasOutfit(LOOKS[2]), "the bot holds no Umbral piece, cluster, dream matter, mask or claw of its own and cannot wear the Dream Warden outfit (the test would use them)") then
		return t.done()
	end

	local function count(b, id)
		return b:getItemCount(id)
	end
	-- clusters the bot holds beyond its own
	local function extra(b)
		return b:getItemCount(CLUSTER) - before[CLUSTER]
	end

	local heard, realSay = {}, NpcHandler.say
	-- the items, storages, chances and outfits back as they were (the hook and the place: restoreAll)
	local function putBack()
		if chances then
			RS.UMBRAL_CHANCE.create, RS.UMBRAL_CHANCE.improve, RS.UMBRAL_CHANCE.transform = chances.create, chances.improve, chances.transform
		end
		local b = Player(botId)
		if not b then
			return
		end
		for id, n in pairs(before) do
			local more = b:getItemCount(id) - n
			if more > 0 then
				b:removeItem(id, more)
			end
		end
		b:setStorageValue(KEYS.mask, savedKeys.mask)
		b:setStorageValue(KEYS.claw, savedKeys.claw)
	end
	local restored = false
	local function restoreAll()
		if restored then
			return
		end
		restored = true
		NpcHandler.say = realSay
		putBack()
		local b = Player(botId)
		if b then
			b:teleportTo(home)
			b:addHealth(b:getMaxHealth())
		end
	end
	-- the harness ends a test early through t.done (the god logged out, a Lua error): put everything back then too
	local done = t.done
	t.done = function(...)
		restoreAll()
		t.done = done
		return done(...)
	end

	local function part(name, fn)
		local ok, err = pcall(fn)
		if not ok then
			t.check(false, name .. ": Lua error: " .. tostring(err))
		end
	end

	-- 1. the Umbral steps with the real items
	part("1. RS.umbralStep", function()
		local step = RS.umbralStep
		local r = step(bot, "create", "blade")
		t.check(r == "materials", "create without dream matter: too few materials (" .. tostring(r) .. ")")
		bot:addItem(CLUSTER, 20)
		bot:addItem(DREAM_MATTER, 1)
		withDice(63, 1, function()
			r = step(bot, "create", "blade")
		end)
		t.check(r == "success" and count(bot, BLADE[1]) == 1 and count(bot, DREAM_MATTER) == 0 and extra(bot) == 0, string.format("create at 63 of 100: a crude umbral blade, the dream matter and 20 clusters used (%s)", tostring(r)))
		bot:addItem(CLUSTER, 20)
		bot:addItem(DREAM_MATTER, 1)
		withDice(64, 1, function()
			r = step(bot, "create", "blade")
		end)
		t.check(r == "failed" and count(bot, BLADE[1]) == 1 and count(bot, DREAM_MATTER) == 1 and extra(bot) == 0, string.format("create failed at 64 of 100: nothing made, the clusters gone, the dream matter kept (%s, dream matter %d)", tostring(r), count(bot, DREAM_MATTER)))
		bot:addItem(CLUSTER, 20)
		withDice(1, 1, function()
			r = step(bot, "create", "katar")
		end)
		t.check(r == "success" and count(bot, KATAR[1]) == 1 and count(bot, DREAM_MATTER) == 0 and extra(bot) == 0, string.format("create a katar: a crude umbral katar (%s)", tostring(r)))
		r = step(bot, "improve", "blade")
		t.check(r == "materials" and count(bot, BLADE[1]) == 1, "improve with too few clusters: refused, the blade kept (" .. tostring(r) .. ")")
		bot:addItem(CLUSTER, 75)
		withDice(39, 1, function()
			r = step(bot, "improve", "blade")
		end)
		t.check(r == "success" and count(bot, BLADE[1]) == 0 and count(bot, BLADE[2]) == 1 and extra(bot) == 0, string.format("improve at 39 of 100: the crude blade is an umbral blade, 75 clusters used (%s)", tostring(r)))
		bot:addItem(BLADE[1], 1)
		bot:addItem(CLUSTER, 75)
		withDice(40, 1, function()
			r = step(bot, "improve", "blade")
		end)
		t.check(r == "lost-piece" and count(bot, BLADE[1]) == 0 and extra(bot) == 75, string.format("improve failed at 40, one half: the crude blade gone, the clusters kept (%s)", tostring(r)))
		bot:addItem(BLADE[1], 1)
		withDice(100, 2, function()
			r = step(bot, "improve", "blade")
		end)
		t.check(r == "lost-clusters" and count(bot, BLADE[1]) == 1 and extra(bot) == 0, string.format("improve failed, the other half: the clusters gone, the crude blade kept (%s)", tostring(r)))
		r = step(bot, "transform", "blade")
		t.check(r == "materials" and count(bot, BLADE[2]) == 1, "transform with too few clusters: refused, the umbral blade kept (" .. tostring(r) .. ")")
		bot:addItem(CLUSTER, 150)
		withDice(8, 1, function()
			r = step(bot, "transform", "blade")
		end)
		t.check(r == "success" and count(bot, BLADE[2]) == 0 and count(bot, BLADE[3]) == 1 and extra(bot) == 0, string.format("transform at 8 of 100: the umbral blade is an umbral masterblade, 150 clusters used (%s)", tostring(r)))
		bot:addItem(BLADE[2], 1)
		bot:addItem(CLUSTER, 150)
		withDice(9, 1, function()
			r = step(bot, "transform", "blade")
		end)
		t.check(r == "lost-umbral" and count(bot, BLADE[2]) == 0 and extra(bot) == 150, string.format("transform failed at 9 of 100, one half: the umbral blade gone, the clusters kept (%s)", tostring(r)))
		bot:addItem(BLADE[2], 1)
		withDice(100, 2, function()
			r = step(bot, "transform", "blade")
		end)
		t.check(r == "downgraded" and count(bot, BLADE[2]) == 0 and count(bot, BLADE[1]) == 2 and extra(bot) == 75, string.format("transform failed, the other half: a crude blade again, half the clusters (75) gone (%s)", tostring(r)))
		-- only forged crude blades now: both of the bot's to tier 1, wherever they are
		local forged = 0
		for _, item in ipairs(itemsOf(bot, BLADE[1])) do
			item:setTier(1)
			forged = forged + 1
		end
		withDice(1, 1, function()
			r = step(bot, "improve", "blade")
		end)
		t.check(forged == 2 and r == "fused" and count(bot, BLADE[1]) == 2 and count(bot, BLADE[2]) == 0 and extra(bot) == 75, string.format("improve with only forged crude blades (tier 1): refused, nothing used (%s, %d forged)", tostring(r), forged))
		-- no room: a stub player (enough of everything, a full backpack)
		local full = { getId = function()
			return 2854
		end, isContainer = function()
			return true
		end, getEmptySlots = function()
			return 0
		end, getItems = function()
			return {}
		end }
		local stub = { getItemCount = function()
			return 1000
		end, getSlotItem = function()
			return full
		end, getFreeCapacity = function()
			return 10 ^ 9
		end, removeItem = function()
			error("the stub's items were taken")
		end, addItem = function()
			error("the stub was given a piece")
		end }
		withDice(1, 1, function()
			r = step(stub, "create", "bow")
		end)
		t.check(r == "room", "create with a full backpack: no room, nothing taken or given (" .. tostring(r) .. ")")
	end)
	putBack()

	-- 2. the mask with the base outfit there already, and a gamemaster: stub players (never the bot's own outfits: Canary's
	-- hasOutfit sees only the player's own sex's look, so a test cannot tell which looks the bot holds and put them back)
	part("2. RS.dreamWardenAddon with the base outfit", function()
		local function stubPlayer(access, outfits)
			local p = { st = {}, outfits = outfits, items = { [MASK] = 1, [CLAW] = 1 } }
			function p.getGroup()
				return { getAccess = function()
					return access
				end }
			end
			function p.getStorageValue(self, k)
				return self.st[k] or -1
			end
			function p.setStorageValue(self, k, v)
				self.st[k] = v
			end
			-- as Player::canWear: staff wear everything; else the look's entry with those addons
			function p.hasOutfit(self, look, addon)
				if access then
					return true
				end
				local has = self.outfits[look]
				return has ~= nil and bit.band(has, addon or 0) == (addon or 0)
			end
			function p.getItemCount(self, id)
				return self.items[id] or 0
			end
			function p.removeItem(self, id, n)
				self.items[id] = (self.items[id] or 0) - n
				return true
			end
			function p.addOutfitAddon(self, look, addon)
				self.outfits[look] = bit.bor(self.outfits[look] or 0, addon)
			end
			-- the achievement Dream Warden (P0-G2: RS.checkDreamWarden)
			p.achievements = {}
			function p.hasAchievement(self, name)
				return self.achievements[name] == true
			end
			function p.addAchievement(self, name)
				self.achievements[name] = true
			end
			return p
		end
		local based = stubPlayer(false, { [LOOKS[1]] = 0 })
		local r = RS.dreamWardenAddon(based, 1)
		t.check(r == "given" and based.items[MASK] == 0 and based.st[KEYS.mask] == 1 and based:hasOutfit(LOOKS[1], 1) and based:hasOutfit(LOOKS[2], 1), string.format("with the base outfit the mask's addon comes at once, on both looks (%s)", tostring(r)))
		t.check(not based:hasAchievement("Dream Warden"), "one addon: no Dream Warden")
		r = RS.dreamWardenAddon(based, 2)
		t.check(r == "given" and based:hasOutfit(LOOKS[1], 3) and based:hasAchievement("Dream Warden"), string.format("the claw after it: both addons and Dream Warden (%s)", tostring(r)))
		local staff = stubPlayer(true, {})
		local s = RS.dreamWardenAddon(staff, 2)
		t.check(s == "need-mask" and staff.items[CLAW] == 1, string.format("a gamemaster (who can wear every outfit) brings the claw first: the mask first all the same, the claw kept (%s)", tostring(s)))
	end)

	-- 3. the talk
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	local function give(b, id, n)
		b:addItem(id, n)
	end
	local steps = {
		{ npc = "Eruaran" },
		{ "hi", "Ashari Bot Tester 1, so we meet {again}! What brings you here this time, general {information}, {transform}, {improve}, {create}, {outfit} or {talk}?" },
		{ "create", CREATE },
		{ "sword", "One handed or two handed?" },
		{ "two handed", ASK_CREATE },
		{ "yes", "Ah, it looks like you forgot to bring enough materials!" },
		{ lua = function(b)
			give(b, CLUSTER, 20)
			give(b, DREAM_MATTER, 1)
			RS.UMBRAL_CHANCE.create = 100
		end },
		{ "create", CREATE },
		{ "axes", "One handed or two handed?" },
		{ "one handed", ASK_CREATE },
		{ "yes", function(answers, b)
			local ok = answers[1] == "Your dreams are strong, the creation was successful. Take your crude umbral axe." and count(b, AXE[1]) == 1 and count(b, DREAM_MATTER) == 0 and extra(b) == 0
			return ok, string.format("created: a crude umbral axe, the materials used (axes %d): %s", count(b, AXE[1]), tostring(answers[1]))
		end },
		{ lua = function(b)
			give(b, CLUSTER, 20)
			give(b, DREAM_MATTER, 1)
			RS.UMBRAL_CHANCE.create = 0
		end },
		{ "create", CREATE },
		{ "bows", ASK_CREATE },
		{ "yes", function(answers, b)
			local ok = answers[1] == "Oh no! The process failed. The clusters of solace dissolved into the realm of dreams, but your dream matter is still whole." and count(b, BOW[1]) == 0 and count(b, DREAM_MATTER) == 1 and extra(b) == 0
			return ok, "failed: no bow, the clusters gone, the dream matter kept: " .. tostring(answers[1])
		end },
		{ lua = function(b)
			give(b, CLUSTER, 75)
			RS.UMBRAL_CHANCE.improve = 100
		end },
		{ "improve", IMPROVE },
		{ "axe", "Do you want to spend your crude umbral axe with those 75 clusters of solace and give it a shot. {Yes} or {no}?" },
		{ "yes", function(answers, b)
			local ok = answers[1] == "Your dreams are strong, the improvement was successful. Take your umbral axe." and count(b, AXE[1]) == 0 and count(b, AXE[2]) == 1 and extra(b) == 0
			return ok, "improved: an umbral axe: " .. tostring(answers[1])
		end },
		{ lua = function(b)
			give(b, CLUSTER, 150)
			RS.UMBRAL_CHANCE.transform = 0
		end },
		{ "transform", TRANSFORM },
		{ "axe", "Do you want to spend your umbral axe with those 150 clusters of solace and give it a shot. {Yes} or {no}?" },
		{ "yes", function(answers, b)
			local lost = answers[1] == "Oh no! The process failed. Your umbral axe shattered." and count(b, AXE[2]) == 0 and count(b, AXE[1]) == 0 and extra(b) == 150
			local fell = answers[1] == "Oh no! The process failed. Your umbral axe fell back to a crude one, and half of the clusters of solace dissolved." and count(b, AXE[2]) == 0 and count(b, AXE[1]) == 1 and extra(b) == 75
			return lost or fell, string.format("failed: what the line says happened (clusters +%d, crude %d): %s", extra(b), count(b, AXE[1]), tostring(answers[1]))
		end },
		{ "improve", IMPROVE },
		{ "sword", "One handed or two handed?" },
		{ "two handed", "Do you want to spend your crude umbral slayer with those 75 clusters of solace and give it a shot. {Yes} or {no}?" },
		{ "no", "No? Really? So be it." },
		{ lua = function(b)
			local blade = b:addItem(BLADE[1], 1)
			if blade then
				blade:setTier(1)
			end
			give(b, CLUSTER, 75)
			RS.UMBRAL_CHANCE.improve = 100
		end },
		{ "improve", IMPROVE },
		{ "blade", "Do you want to spend your crude umbral blade with those 75 clusters of solace and give it a shot. {Yes} or {no}?" },
		{ "yes", function(answers, b)
			local ok = answers[1] == "I can only shape what the Exaltation Forge has not touched. Bring me an unfused piece." and count(b, BLADE[1]) == 1 and count(b, BLADE[2]) == 0
			return ok, "a forged blade refused, nothing used: " .. tostring(answers[1])
		end },
		{ "transform", TRANSFORM },
		{ "spellbook", "Do you want to spend your umbral spellbook with those 150 clusters of solace and give it a shot. {Yes} or {no}?" },
		{ "no", "No? Really? So be it." },
		{ "outfit", "For your noble deeds, I can offer you to make some of your dreams come true. I sense the potential of an unique outfit in your mind. You can make it real! ... Are you interested?" },
		{ "yes", "The dream warden outfit! Let's see if you are worthy. Tell me: {base}, {claw} or {mask}?" },
		{ "base", "In order to get the dream warden outfit, you have to prove yourself worthy, Bot Tester 1." },
		{ "claw", "The claw comes after the mask. Bring me a dream warden {mask} first." },
		{ "dream warden mask", "You have to find a dream warden mask in order to wear it!" },
		{ lua = function(b)
			give(b, MASK, 1)
		end },
		{ "mask", function(answers, b)
			local ok = answers[1] == "Receive the mask, Bot Tester 1." and count(b, MASK) == 0 and b:getStorageValue(KEYS.mask) == 1 and not b:hasOutfit(LOOKS[1]) and not b:hasOutfit(LOOKS[2])
			return ok, "the mask taken and kept for the base outfit (no outfit given): " .. tostring(answers[1])
		end },
		{ "mask", "It seems you already have this addon. Don't you try to mock me!" },
		{ "claw", "You have to find a dream warden claw in order to wear it!" },
		{ lua = function(b)
			give(b, CLAW, 1)
		end },
		{ "claw", function(answers, b)
			local ok = answers[1] == "Receive the claw, Bot Tester 1." and count(b, CLAW) == 0 and b:getStorageValue(KEYS.claw) == 1
			return ok, "the claw taken and kept: " .. tostring(answers[1])
		end },
		{ "bye", "Yes, yes. Goodbye, Bot Tester 1." },
	}

	local pending
	local function checkPending()
		if not pending then
			return
		end
		local p = pending
		pending = nil
		local got = #heard == 0 and "(nothing)" or table.concat(heard, " | ")
		local label = string.format('Eruaran, "%s"', p.text)
		if type(p.expect) == "function" then
			local ok, detail = p.expect(heard, Player(botId))
			t.check(ok, label .. ": " .. tostring(detail))
		else
			t.check(heard[1] == p.expect, label .. (heard[1] == p.expect and (": " .. got) or (': expected "' .. p.expect .. '", got ' .. got)))
		end
	end

	local function finish(t)
		restoreAll()
		local b = Player(botId)
		local same = b ~= nil
		for id, n in pairs(before) do
			same = same and b:getItemCount(id) == n
		end
		t.check(same and b:getStorageValue(KEYS.mask) == savedKeys.mask and b:getStorageValue(KEYS.claw) == savedKeys.claw and not b:hasOutfit(LOOKS[1]) and not b:hasOutfit(LOOKS[2]), "Bot Tester 1's items and Dream Warden storages put back, no Dream Warden outfit to wear, home again")
		t.done()
	end
	local function run(i)
		return function(t)
			local b = Player(botId)
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return finish(t)
			end
			local ok, err = pcall(function()
				checkPending()
				local s = steps[i]
				if not s then
					return
				end
				b:addHealth(b:getMaxHealth())
				if s.npc then
					local npc = Npc(s.npc)
					t.check(npc ~= nil and beside(b, npc), s.npc .. " is spawned and the bot stands beside him")
				elseif s.lua then
					s.lua(b)
				else
					heard = {}
					pending = { text = s[1], expect = s[2] }
					b:say(s[1], s[1] == "hi" and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
				end
			end)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
			end
			if i > #steps then
				return finish(t)
			end
			local s = steps[i]
			t.after((s.npc or s.lua) and 300 or GAP, run(i + 1))
		end
	end
	run(1)(t)
end
