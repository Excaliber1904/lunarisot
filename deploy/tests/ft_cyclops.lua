-- The Sweaty Cyclops Quest end to end (P0-C1, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-sweaty-cyclops.md). Bot Tester 1 and A Sweaty Cyclops (brought to the bot, qw_lib bring mode):
--   the favour asked after a metal (Uth'Lokr, as TibiaWiki's walkthrough; Uth'Kean too), "no" to his question, the
--   three bast skirts asked with "bast skirt" (TibiaWiki's way: there was no such keyword), refused without them, then
--   given; the Quest Log;
--   the forging: Uth'Lokr from a dragon shield; soul orbs: 3 infernal bolts each (the file gave 100 or 200), and "No can
--   do" when the bolts and the orbs would not fit his capacity rule (nothing taken).
-- Puts back: the Friends and Traders storages, items, the quest tracker, the cyclops' place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 90 ft_cyclops
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local FT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/ft_lib.lua")
local DJ = FT.DJ
local F = Storage.Quest.U7_8.FriendsAndTraders
local C = "A Sweaty Cyclops"

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = C, say = say, expect = expect }
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = { [C] = Position(32697, 31674, 3) },
		setup = function(t, bot)
			saved = FT.save(bot)
			FT.reset(bot)
			for _, id in ipairs({ 3560, 3416, 5944 }) do
				if bot:getItemCount(id) > 0 then
					bot:removeItem(id, bot:getItemCount(id)) -- given back at the end
				end
			end
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			if saved.realCap then
				rawset(Player, "getFreeCapacity", saved.realCap)
			end
			local fixed = FT.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = {
			talk("hi", "Hum Humm! Welcume {here} li'l Bot Tester 1."),
			talk("uth'kean", "Very noble. Shiny. Me like. But breaks so fast. Me can make from shiny armour. Li'l one want to trade?"),
			talk("no", DJ.exactly("Silly li'l one you are.")),
			talk("uth'lokr", DJ.exactly("Firy steel it is. Need green ones' breath to melt. Or red even better. Me can make from shield. Li'l one want to trade?")),
			talk("yes", DJ.exactly("Wait. Me work no cheap is. Do favour for me first, yes?")),
			talk("yes", DJ.exactly("Me need gift for woman. We dance, so me want to give her bast skirt. But she big is. So I need many to make big one. Bring three okay? Me wait.")),
			act("the favour", function(t, bot)
				t.check(bot:getStorageValue(F.TheSweatyCyclops) == 1 and bot:getStorageValue(F.DefaultStart) == 1, "the favour taken (TheSweatyCyclops 1, DefaultStart 1)")
				FT.logIs(t, bot, 1, "Big Ben, the cyclops in Ab'Dendriel sends you to bring him 3 bast skirts for his woman. After this he will help you to forge different steel.", "1")
			end),
			talk("bast skirt", DJ.exactly("Lil' one bring three bast skirts?")),
			talk("yes", DJ.exactly("Lil' one bring three bast skirts.")),
			act("the skirts", function(t, bot)
				t.check(bot:getStorageValue(F.TheSweatyCyclops) == 1, "without the skirts nothing changes")
				bot:addItem(3560, 3)
			end),
			talk("bast skirt", DJ.exactly("Lil' one bring three bast skirts?")),
			talk("yes", DJ.exactly("Good good! Woman happy will be. Now me happy too and help you.")),
			act("friends", function(t, bot)
				t.check(bot:getStorageValue(F.TheSweatyCyclops) == 2 and bot:getItemCount(3560) == 0, "the skirts taken, friends (TheSweatyCyclops 2)")
				FT.logIs(t, bot, 1, "Big Ben, the cyclops in Ab'Dendriel will help you to forge different steel now. Just ask him if you need something.", "2")
				bot:addItem(3416, 1)
			end),
			talk("uth'lokr", DJ.exactly("Firy steel it is. Need green ones' breath to melt. Or red even better. Me can make from shield. Li'l one want to trade?")),
			talk("yes", DJ.exactly("Cling clang!")),
			act("the draconian steel", function(t, bot)
				t.check(bot:getItemCount(3416) == 0 and bot:getItemCount(5889) == saved.items[5889] + 1, "the dragon shield forged into a piece of draconian steel")
				saved.bolts = bot:getItemCount(6528)
				bot:addItem(5944, 10)
			end),
			talk("soul orb", DJ.exactly("Uh. Me can make some nasty lil' bolt from soul orbs. Lil' one want to trade all?")),
			talk("yes", DJ.exactly("Cling clang!")),
			act("the infernal bolts", function(t, bot)
				local got = bot:getItemCount(6528) - saved.bolts
				t.check(bot:getItemCount(5944) == 0 and got == 30, "10 soul orbs make 30 infernal bolts (got " .. got .. ")")
				bot:addItem(5944, 5)
				saved.bolts = bot:getItemCount(6528)
				saved.realCap = rawget(Player, "getFreeCapacity")
				rawset(Player, "getFreeCapacity", function(self, ...)
					if self:getId() == bot:getId() then
						return 1449 -- 15 bolts (1350) and 5 orbs (100) need 1450
					end
					return saved.realCap(self, ...)
				end)
			end),
			talk("soul orb", "Uh. Me can make some nasty lil' bolt"),
			talk("yes", DJ.exactly("No can do. Make some room in your inventory first.")),
			act("no room", function(t, bot)
				rawset(Player, "getFreeCapacity", saved.realCap)
				saved.realCap = nil
				t.check(bot:getItemCount(5944) == 5 and bot:getItemCount(6528) == saved.bolts, "without room nothing is taken or made")
			end),
			talk("bye", "Good bye li'l one."),
		},
	})
end
