-- Makeshift Warrior Outfits (P0-H1, quest lane 1, 2026-10-14; truth sheet deploy/quests/truth/makeshift-warrior-outfits.md;
-- data/scripts/actions/items/usable_outfit_items.lua, the warzone bosses' loot).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 30 mw1_makeshift
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 and TibiaWiki's spoiler: the plan, the planks and the pot drop from the Warzone 4, 6 and 5 bosses (and
-- the Ancient Spawn of Morgathla); the planks refused before the outfit, kept; the plan: the outfit and its line; the
-- planks: the first addon and its line; a second addon item refused and kept; the pot: the second addon, its line and
-- Cobbled and Patched; a free account refused.
-- Puts back: the Makeshift Warrior outfits and addons, Cobbled and Patched, the three items, the stubs.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local SCRIPT = "data/scripts/actions/items/usable_outfit_items.lua"
local PLAN, POT, PLANKS = 27655, 27656, 27657
local LOOKS = { 1042, 1043 } -- male, female
local ITEMS = { PLAN, POT, PLANKS }

local saved
local cancels = {}

-- the character's Makeshift outfits as saved (lookType and addons): hasOutfit answers for the character's own sex only
-- and Canary keeps outfits out of the storage map (they load into a list, written to the keys from 10001001 at a save),
-- so the other sex's entry (the script adds both) is read from the database rows of the last save (= the login)
local function storedLooks(bot)
	local found = {}
	local res = db.storeQuery("SELECT `value` FROM `player_storage` WHERE `player_id` = " .. bot:getGuid() .. " AND `key` BETWEEN 10001001 AND 10001999")
	if res then
		repeat
			local v = Result.getNumber(res, "value")
			local lt = math.floor(v / 65536)
			if lt == 1042 or lt == 1043 then
				-- the addons of every row with this look (bit 1: the first, bit 2: the second)
				local a, b = found[lt] or 0, v % 4
				found[lt] = ((a % 2 == 1 or b % 2 == 1) and 1 or 0) + ((a >= 2 or b >= 2) and 2 or 0)
			end
		until not Result.next(res)
		Result.free(res)
	end
	return found
end

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function heardSince(text)
	return BBT.heardText(text, saved.heardAt)
end

local function mark()
	saved.heardAt = #BBT.heard + 1
	cancels = {}
end

local function cancelled(text)
	for _, c in ipairs(cancels) do
		if c == text then
			return true
		end
	end
	return false
end

local function look(bot)
	return bot:getSex() == PLAYERSEX_FEMALE and 1043 or 1042
end

local function use(t, bot, id)
	local handler = t.capture(SCRIPT)[1]
	local item = bot:getItemById(id, true)
	if not item then
		return false
	end
	mark()
	handler.onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
	return true
end

local function premium(bot, yes)
	local botId = bot:getId()
	BBT.stub("isPremium", function(real)
		return function(self, ...)
			if self:getId() == botId then
				return yes
			end
			return real(self, ...)
		end
	end)
end

local function inLoot(name, id)
	local mType = MonsterType(name)
	for _, entry in ipairs(mType and mType:getLoot() or {}) do
		if entry.itemId == id then
			return true
		end
	end
	return false
end

local steps = {
	act("the bosses' loot", function(t, bot)
		t.check(inLoot("The Baron from Below", PLAN), "The Baron from Below (Warzone 4) drops the plan for a makeshift armour")
		t.check(inLoot("The Duke of the Depths", PLANKS), "The Duke of the Depths (Warzone 6) drops the crude wood planks")
		t.check(inLoot("The Count of the Core", POT), "The Count of the Core (Warzone 5) drops the tinged pot")
		t.check(inLoot("Ancient Spawn of Morgathla", PLAN) and inLoot("Ancient Spawn of Morgathla", PLANKS) and inLoot("Ancient Spawn of Morgathla", POT), "the Ancient Spawn of Morgathla drops all three")
	end),
	act("the planks before the outfit", function(t, bot)
		-- only the character's own look is taken off (if it had it): the other sex's entry is never removed
		bot:removeOutfit(look(bot))
		bot:addItem(PLANKS, 1)
		premium(bot, true)
		use(t, bot, PLANKS)
		t.check(cancelled("You need the outfit for this part.") and bot:getItemCount(PLANKS) == saved.items[PLANKS] + 1, "refused, the planks kept")
		t.check(not bot:hasOutfit(look(bot)), "no outfit")
	end),
	act("a free account", function(t, bot)
		bot:addItem(PLAN, 1)
		premium(bot, false)
		use(t, bot, PLAN)
		t.check(cancelled(RETURNVALUE_YOUNEEDPREMIUMACCOUNT) and bot:getItemCount(PLAN) == saved.items[PLAN] + 1 and not bot:hasOutfit(look(bot)), "refused, the plan kept")
		premium(bot, true)
	end),
	act("the plan", function(t, bot)
		use(t, bot, PLAN)
		-- (the script adds both; hasOutfit answers for the character's own sex only)
		t.check(bot:hasOutfit(look(bot)), "the Makeshift Warrior outfit (" .. look(bot) .. ")")
		t.check(heardSince("By using the plan you knock together a makeshift armour out of wooden planks, rusty nails and leather rags."), "its line")
		t.check(bot:getItemCount(PLAN) == saved.items[PLAN], "the plan used up")
	end),
	act("the planks", function(t, bot)
		use(t, bot, PLANKS)
		t.check(bot:hasOutfit(look(bot), 1) and not bot:hasOutfit(look(bot), 2), "the first addon (shield and weapon)")
		t.check(heardSince("You use the wooden planks to knock up a makeshift shield and weapon."), "its line")
		t.check(bot:getItemCount(PLANKS) == saved.items[PLANKS], "the planks used up")
		bot:addItem(PLANKS, 1)
		use(t, bot, PLANKS)
		t.check(cancelled("You already own this outfit part.") and bot:getItemCount(PLANKS) == saved.items[PLANKS] + 1, "a second time refused, kept")
		bot:removeItem(PLANKS, 1)
	end),
	act("the tinged pot", function(t, bot)
		bot:addItem(POT, 1)
		use(t, bot, POT)
		t.check(bot:hasOutfit(look(bot), 3), "both addons (the pot as a helmet)")
		t.check(heardSince("You use the tinged pot as a makeshift helmet."), "its line")
		t.check(bot:getItemCount(POT) == saved.items[POT], "the pot used up")
		t.check(bot:hasAchievement("Cobbled and Patched"), "Cobbled and Patched")
	end),
}

return function(t)
	QW.run(t, {
		steps = steps,
		setup = function(t, bot)
			saved = { items = BBT.saveItems(bot, ITEMS), looks = {}, heardAt = 1 }
			local stored = storedLooks(bot)
			for _, lt in ipairs(LOOKS) do
				local addons = stored[lt]
				saved.looks[lt] = { base = addons ~= nil, [1] = addons ~= nil and addons % 2 == 1, [2] = addons ~= nil and addons >= 2 }
			end
			t.log(string.format("the Makeshift outfits before: male %s, female %s", tostring(stored[1042]), tostring(stored[1043])))
			saved.achievement = bot:hasAchievement("Cobbled and Patched")
			BBT.stubTimer()
			BBT.listen(bot)
			local botId = bot:getId()
			BBT.stub("sendCancelMessage", function(real)
				return function(self, message, ...)
					if self:getId() == botId then
						cancels[#cancels + 1] = message
					end
					return real(self, message, ...)
				end
			end)
		end,
		finish = function(t, bot)
			BBT.unstubAll()
			-- each outfit and addon as it was: an outfit the test added is taken off for good (Player.removeOutfitsForever:
			-- Canary never deletes the saved outfit keys past a shortened list, so a plain removeOutfit can come back at the
			-- next login; the tracker's rule); one the character had keeps its place in the list and gets its addons back
			for lt, had in pairs(saved.looks) do
				if not had.base then
					bot:removeOutfitsForever({ lt })
				else
					if lt == look(bot) and not bot:hasOutfit(lt) then
						bot:addOutfit(lt)
					end
					bot:removeOutfitAddon(lt, 3)
					for _, addon in ipairs({ 1, 2 }) do
						if had[addon] then
							bot:addOutfitAddon(lt, addon)
						end
					end
				end
			end
			if not saved.achievement and bot:hasAchievement("Cobbled and Patched") then
				bot:removeAchievement("Cobbled and Patched")
			end
			local log = BBT.restoreItems(bot, saved.items)
			t.log("put back: " .. (log ~= "" and log or "items as they were"))
		end,
	})
end
