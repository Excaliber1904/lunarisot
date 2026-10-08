-- Morax's talk and two of his tasks (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md;
-- npc/morax.lua, lib/quests/roshamuul_morax.lua): Bot Tester 1 on a quiet square, Morax brought to it (qw_lib bring mode).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 rs6_morax
-- Not Afraid of the Dark: "terrors" (CipSoft's offer), "killed" and "no", the task taken with "yes" (the Quest Log's
-- "Roshamuul" appears, the mission with the count), "killed" with the task taken (asked again, "no": still taken), the
-- report with 99 kills (ours: too few), 101 kills but no capacity (nothing taken, the engine's message), 101 kills: 2
-- essences of dread, 1 kill left, the wait (ours), the mission turned in. Ancient Dreams: "ancient" (the offer) and
-- "yes", "give" with none, two and three dreams ("give dreams": the hand-in, an essence of dread for three, the wait),
-- asked again after the wait (the mission active again) and the hand-in, and a hand-in by someone who never asked (the
-- report at once). His plain answers for tea, cup and leaves; "pendulum" only to a player who carries one; "bye".
-- Puts back: every P0-G2 storage, the essences, dreams and pendulum, the capacity stub, Morax's place, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local DREAD, DREAM, PENDULUM = 20138, 20047, 20141
-- (nil-safe: without Morax's lines the test still runs and fails line by line)
local L = RoshamuulLines and RoshamuulLines.morax or {}
local NPCS = { Morax = Position(33628, 32344, 6) }
local WAIT_TERRORS = "Not now... <mumble> ...sleep a little... chrzzz..."
local FEW_TERRORS = "Not enough... <mumble> ...the terror... still there... zzz..."
local WAIT_DREAMS = "Not now... <mumble> ...later... more dreams... zzz..."

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Morax", say = say, expect = expect }
end

local function line(lines)
	return lines and table.concat(lines, " ") or "(no such line in RoshamuulLines.morax)"
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

local function removeAll(bot, id)
	local n = bot:getItemCount(id)
	if n > 0 then
		bot:removeItem(id, n)
	end
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot) }
			t.check(RoshamuulLines ~= nil and RoshamuulLines.morax ~= nil, "Morax's lines are loaded (lib/quests/roshamuul_lines.lua)")
			RSU.clearKeys(bot)
			removeAll(bot, DREAD)
			removeAll(bot, DREAM)
			removeAll(bot, PENDULUM)
			local spot = RSU.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			if saved.capacity then
				rawset(Player, "getFreeCapacity", saved.capacity)
				saved.capacity = nil
			end
			RSU.restoreKeys(bot, saved.keys)
			t.log("items put back: " .. RSU.restoreItems(bot, saved.items))
		end,
		steps = {
			talk("hi", line(L.greet)),
			-- Not Afraid of the Dark
			talk("terrors", line(L.terrorsOffer)),
			talk("killed", line(L.terrorsAsk)),
			talk("no", line(L.terrorsNo)),
			act("nothing taken after no", function(t, bot)
				is(t, bot, K.NotAfraid, -1, "Not Afraid of the Dark after no")
				is(t, bot, K.Questline, -1, "the Quest Log's Roshamuul after no")
			end),
			talk("terror", line(L.terrorsOffer)),
			talk("yes", line(L.terrorsYes)),
			talk("killed", line(L.terrorsAsk)),
			talk("no", line(L.terrorsNo)),
			act("the task taken; 99 kills", function(t, bot)
				is(t, bot, K.NotAfraid, 1, "Not Afraid of the Dark taken (and still, after killed and no)")
				is(t, bot, K.Questline, 1, "the Quest Log's Roshamuul started")
				bot:setStorageValue(K.TerrorsleepKills, 99)
				local name, text = RSU.mission(bot, "Roshamuul", "Not Afraid of the Dark")
				t.check(name == "Not Afraid of the Dark" and text and text:find("Terrorsleeps killed: 99/100", 1, true) ~= nil, string.format("the Quest Log: %s: %s", tostring(name), tostring(text)))
			end),
			talk("terrors", line(L.terrorsReport)),
			talk("yes", FEW_TERRORS),
			act("99 kills: nothing changed; 101 kills and no capacity", function(t, bot)
				is(t, bot, K.TerrorsleepKills, 99, "the kills after too few")
				t.check(bot:getItemCount(DREAD) == 0, "no essence for too few")
				bot:setStorageValue(K.TerrorsleepKills, 101)
				saved.capacity = rawget(Player, "getFreeCapacity")
				local real = Player.getFreeCapacity
				local botId = bot:getId()
				rawset(Player, "getFreeCapacity", function(self, ...)
					if self:getId() == botId then
						return 0
					end
					return real(self, ...)
				end)
			end),
			talk("terrors", line(L.terrorsReport)),
			talk("yes", false),
			act("no capacity: nothing taken; capacity back", function(t, bot)
				rawset(Player, "getFreeCapacity", saved.capacity)
				saved.capacity = nil
				is(t, bot, K.TerrorsleepKills, 101, "the kills without room")
				is(t, bot, K.NotAfraid, 1, "the task without room")
				t.check(bot:getItemCount(DREAD) == 0, "no essence without room")
			end),
			talk("terrors", line(L.terrorsReport)),
			talk("yes", line(L.terrorsDone)),
			act("turned in: two essences, one kill left, the wait", function(t, bot)
				t.check(bot:getItemCount(DREAD) == 2, "two essences of dread (" .. bot:getItemCount(DREAD) .. ")")
				is(t, bot, K.TerrorsleepKills, 1, "the kills after the hand-in")
				is(t, bot, K.NotAfraid, 2, "Not Afraid of the Dark turned in")
				local next = bot:getStorageValue(K.NotAfraidNext) - os.time()
				t.check(next > 3 * 3600 - 60 and next <= 3 * 3600, "again in 3 hours (" .. next .. " s)")
				local name, text = RSU.mission(bot, "Roshamuul", "Not Afraid of the Dark")
				t.check(name == "Not Afraid of the Dark (completed)" and text and text:find("three hours", 1, true) ~= nil, string.format("the Quest Log: %s: %s", tostring(name), tostring(text)))
			end),
			talk("terrors", WAIT_TERRORS),
			act("the wait over", function(t, bot)
				bot:setStorageValue(K.NotAfraidNext, os.time() - 1)
			end),
			talk("terrors", line(L.terrorsOffer)),
			talk("no", line(L.terrorsNo)),
			-- Ancient Dreams
			talk("ancient", line(L.ancientOffer)),
			talk("yes", line(L.ancientYes)),
			act("asked", function(t, bot)
				is(t, bot, K.AncientDreams, 1, "Ancient Dreams asked")
				local name, text = RSU.mission(bot, "Roshamuul", "Ancient Dreams")
				t.check(name == "Ancient Dreams" and text and text:find("Bring him three", 1, true) ~= nil, string.format("the Quest Log: %s: %s", tostring(name), tostring(text)))
			end),
			talk("give", line(L.ancientTooFew)),
			act("two dreams", function(t, bot)
				bot:addItem(DREAM, 2)
			end),
			talk("dream", line(L.ancientReport)),
			talk("give", line(L.ancientTooFew)),
			act("three dreams", function(t, bot)
				t.check(bot:getItemCount(DREAM) == 2, "the two dreams kept")
				bot:addItem(DREAM, 1)
			end),
			talk("give dreams", line(L.ancientGive)),
			act("three dreams for an essence; the wait", function(t, bot)
				t.check(bot:getItemCount(DREAM) == 0 and bot:getItemCount(DREAD) == 3, string.format("dreams %d (want 0), essences %d (want 3)", bot:getItemCount(DREAM), bot:getItemCount(DREAD)))
				is(t, bot, K.AncientDreams, 2, "Ancient Dreams handed in")
				local next = bot:getStorageValue(K.AncientDreamsNext) - os.time()
				t.check(next > 3 * 3600 - 60 and next <= 3 * 3600, "again in 3 hours (" .. next .. " s)")
				bot:addItem(DREAM, 3)
			end),
			talk("ancient", WAIT_DREAMS),
			talk("give", WAIT_DREAMS),
			act("the wait over", function(t, bot)
				t.check(bot:getItemCount(DREAM) == 3, "no dream taken while he waits")
				bot:setStorageValue(K.AncientDreamsNext, os.time() - 1)
			end),
			talk("dreams", line(L.ancientReport)),
			act("asked again: the mission active again", function(t, bot)
				is(t, bot, K.AncientDreams, 1, "Ancient Dreams asked again")
				local name = RSU.mission(bot, "Roshamuul", "Ancient Dreams")
				t.check(name == "Ancient Dreams", "the Quest Log: " .. tostring(name))
			end),
			talk("give", line(L.ancientGive)),
			act("a hand-in by someone who never asked", function(t, bot)
				t.check(bot:getItemCount(DREAD) == 4, "a fourth essence (" .. bot:getItemCount(DREAD) .. ")")
				bot:setStorageValue(K.AncientDreams, -1)
				bot:setStorageValue(K.AncientDreamsNext, -1)
				bot:addItem(DREAM, 3)
			end),
			talk("ancient", line(L.ancientReport)),
			talk("give", line(L.ancientGive)),
			act("handed in at once", function(t, bot)
				is(t, bot, K.AncientDreams, 2, "Ancient Dreams handed in without asking")
				t.check(bot:getItemCount(DREAD) == 5 and bot:getItemCount(DREAM) == 0, "the fifth essence, no dream left")
			end),
			-- his plain answers that his tea and pendulum tasks build on; the pendulum's line only with one carried
			talk("tea", line(L.tea)),
			talk("cup", line(L.cup)),
			talk("leaves", line(L.leaves)),
			talk("pendulum", false),
			act("a pendulum carried", function(t, bot)
				t.check(bot:addItem(PENDULUM, 1) ~= nil, "a pendulum given")
			end),
			talk("pendulum", line(L.pendulum)),
			talk("bye", line(L.farewell)),
		},
	})
end
