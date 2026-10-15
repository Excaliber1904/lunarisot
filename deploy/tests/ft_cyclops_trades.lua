-- A Sweaty Cyclops' trades once friends (P0-C1, quest lane 1, 2026-10-07: the fixes after the batch's adversarial review;
-- truth sheet deploy/quests/truth/the-sweaty-cyclops.md). Bot Tester 1 and the cyclops (brought to the bot):
--   - a weapon question ("Do li'l one want to trade a dragon shield?", CipSoft's) replaces the trade he asked about
--     before: its "yes" takes nothing (review M2: "uth'kean", "dragon shield", "yes" took the crown armor); "no" to it
--     answers like his other questions;
--   - a "yes" without the item ends his question (it stayed open, and a later "yes" made the trade: review M2);
--   - he forges a spare from the backpack, not the helmet the player wears (review M3);
--   - soul orbs: no bolt falls on the floor: a free slot for every stack of 100 bolts (review M1), and his capacity rule
--     counts every bolt (ItemType:getWeight(count) read a 16-bit count: 21,846 orbs passed it; review M1);
--   - the plurals of his own questions ("bast skirts", "soul orbs") count (review L9).
-- Puts back: the Friends and Traders storages, items, the stubs, the quest tracker, the cyclops' place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 90 ft_cyclops_trades
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local FT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/ft_lib.lua")
local DJ = FT.DJ
local F = Storage.Quest.U7_8.FriendsAndTraders
local C = "A Sweaty Cyclops"
-- devil helmet, piece of hell steel (not in FT.ITEMS)
local EXTRA = { 3356, 5888 }

local saved
local stubs = {} -- { table, name, real }

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = C, say = say, expect = expect }
end

local function stub(tbl, name, fn)
	local real = rawget(tbl, name)
	stubs[#stubs + 1] = { tbl, name, real }
	rawset(tbl, name, function(...)
		return fn(real, ...)
	end)
end

local function unstub()
	for i = #stubs, 1, -1 do
		rawset(stubs[i][1], stubs[i][2], stubs[i][3])
	end
	stubs = {}
end

-- the bot's own bags only (other players' scripts keep the real answer; a bag on the floor has a tile on top)
local function ofBot(item, botId)
	local top = item:getTopParent()
	return top ~= nil and top.isPlayer ~= nil and top:isPlayer() and top:getId() == botId
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = { [C] = Position(32697, 31674, 3) },
		setup = function(t, bot)
			saved = FT.save(bot)
			saved.extra = {}
			for _, id in ipairs(EXTRA) do
				saved.extra[id] = bot:getItemCount(id)
			end
			FT.reset(bot)
			for _, id in ipairs({ 3381, 3416, 3356, 5944 }) do
				if bot:getItemCount(id) > 0 then
					bot:removeItem(id, bot:getItemCount(id)) -- given back at the end
				end
			end
			bot:setStorageValue(F.DefaultStart, 1)
			bot:setStorageValue(F.TheSweatyCyclops, 2) -- friends
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			unstub()
			-- (the helmet step puts the bot's own helmet back itself; this only covers a step that stopped half-way)
			local head = bot:getSlotItem(CONST_SLOT_HEAD)
			if head and head:getId() == 3356 and saved.ownHeadId ~= 3356 then
				head:remove()
				head = nil
			end
			if saved.ownHeadId and not head then
				local own = bot:getItemById(saved.ownHeadId, true)
				if own then
					own:moveTo(bot)
				end
			end
			local fixed = FT.restore(bot, saved, AFT.forgetTracker)
			for id, before in pairs(saved.extra) do
				local now = bot:getItemCount(id)
				if now > before then
					bot:removeItem(id, now - before)
					fixed = fixed .. string.format(", -%d x %d", now - before, id)
				elseif now < before then
					bot:addItem(id, before - now)
					fixed = fixed .. string.format(", +%d x %d", before - now, id)
				end
			end
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = {
			talk("hi", "Hum Humm! Welcume {here} li'l Bot Tester 1."),
			-- M2: a weapon question replaces the trade question
			act("a crown armor", function(t, bot)
				bot:addItem(3381, 1)
			end),
			talk("uth'kean", DJ.exactly("Very noble. Shiny. Me like. But breaks so fast. Me can make from shiny armour. Li'l one want to trade?")),
			talk("dragon shield", DJ.exactly("Do li'l one want to trade a dragon shield?")),
			talk("yes", false),
			act("the crown armor kept", function(t, bot)
				t.check(bot:getItemCount(3381) == 1 and bot:getItemCount(5887) == saved.items[5887], "\"dragon shield\", \"yes\": the crown armor he asked about before is not taken")
			end),
			talk("fire sword", DJ.exactly("Do li'l one want to trade a fire sword?")),
			talk("no", DJ.exactly("Silly li'l one you are.")),
			-- M2: a "yes" without the item ends the question
			act("no crown armor", function(t, bot)
				bot:removeItem(3381, 1)
			end),
			talk("uth'kean", "Very noble."),
			talk("yes", false),
			act("a crown armor after the yes", function(t, bot)
				bot:addItem(3381, 1)
			end),
			talk("yes", false),
			act("the question was over", function(t, bot)
				t.check(bot:getItemCount(3381) == 1 and bot:getItemCount(5887) == saved.items[5887], "a \"yes\" after a failed one makes no trade")
				bot:removeItem(3381, 1)
			end),
			-- M3: the spare, not the worn helmet. In one step (no item object kept across steps): the bot's own helmet
			-- into its backpack, a devil helmet on its head and a spare in the bag, "za'ralator", "yes" (in the NPC
			-- channel, the cyclops beside the bot and talking to it), then the bot's helmet back on its head
			act("a worn devil helmet and a spare: the spare is forged", function(t, bot)
				local bag = bot:getSlotItem(CONST_SLOT_BACKPACK)
				local own = bot:getSlotItem(CONST_SLOT_HEAD)
				saved.ownHeadId = own and own:getId() or nil
				if own and not t.check(bag ~= nil and own:moveTo(bag) == true, "the bot's own helmet into its backpack for the check") then
					return
				end
				bot:addItem(3356, 1, false, 1, CONST_SLOT_HEAD)
				bot:addItem(3356, 1)
				local steel = bot:getItemCount(5888)
				bot:say("za'ralator", TALKTYPE_PRIVATE_PN)
				bot:say("yes", TALKTYPE_PRIVATE_PN)
				local head = bot:getSlotItem(CONST_SLOT_HEAD)
				t.check(head ~= nil and head:getId() == 3356 and bot:getItemCount(3356) == 1 and bot:getItemCount(5888) == steel + 1, "za'ralator: the spare devil helmet forged, the worn one kept")
				if head and head:getId() == 3356 then
					head:remove()
				end
				if own then
					own:moveTo(bot)
					local back = bot:getSlotItem(CONST_SLOT_HEAD)
					t.check(back ~= nil and back:getId() == saved.ownHeadId, "the bot's own helmet back on its head")
				end
			end),
			act("no free slot for the bolts", function(t, bot)
				-- M1: no free slot for the bolts
				bot:addItem(5944, 10)
				saved.bolts = bot:getItemCount(6528)
				local botId = bot:getId()
				stub(Container, "getEmptySlots", function(real, self, ...)
					if ofBot(self, botId) then
						return 0
					end
					return real(self, ...)
				end)
			end),
			talk("soul orb", DJ.exactly("Uh. Me can make some nasty lil' bolt from soul orbs. Lil' one want to trade all?")),
			talk("yes", DJ.exactly("No can do. Make some room in your inventory first.")),
			act("no slot, nothing taken", function(t, bot)
				unstub()
				t.check(bot:getItemCount(5944) == 10 and bot:getItemCount(6528) == saved.bolts, "without a free slot for the bolts nothing is taken or made")
				local botId = bot:getId()
				stub(Container, "getEmptySlots", function(real, self, ...)
					if ofBot(self, botId) then
						return 1
					end
					return real(self, ...)
				end)
			end),
			talk("soul orbs", "Uh. Me can make"),
			talk("yes", DJ.exactly("Cling clang!")),
			act("one slot is enough for 30 bolts", function(t, bot)
				unstub()
				t.check(bot:getItemCount(5944) == 0 and bot:getItemCount(6528) == saved.bolts + 30, "a free slot: 10 soul orbs make 30 infernal bolts")
				-- M1: 21,846 orbs (65,538 bolts, 63,353 oz with the orbs) and 10,000 oz free: the old rule read the bolts'
				-- count as 16 bits (2 bolts) and let it through (4,371 oz)
				local botId = bot:getId()
				stub(Player, "getItemCount", function(real, self, id, ...)
					if self:getId() == botId and id == 5944 then
						return 21846
					end
					return real(self, id, ...)
				end)
				stub(Player, "getFreeCapacity", function(real, self, ...)
					if self:getId() == botId then
						return 1000000
					end
					return real(self, ...)
				end)
				stub(Container, "getEmptySlots", function(real, self, ...)
					if ofBot(self, botId) then
						return 1000
					end
					return real(self, ...)
				end)
			end),
			talk("soul orb", "Uh. Me can make"),
			talk("yes", DJ.exactly("No can do. Make some room in your inventory first.")),
			act("the capacity counts every bolt", function(t, bot)
				unstub()
				t.check(bot:getItemCount(5944) == 0 and bot:getItemCount(6528) == saved.bolts + 30, "21,846 orbs: refused by his capacity rule, nothing taken or made")
				-- L9: the plural of his own question
				bot:setStorageValue(F.TheSweatyCyclops, 1)
			end),
			talk("bast skirts", DJ.exactly("Lil' one bring three bast skirts?")),
			talk("no", DJ.exactly("Silly li'l one you are.")),
			talk("bye", "Good bye li'l one."),
		},
	})
end
