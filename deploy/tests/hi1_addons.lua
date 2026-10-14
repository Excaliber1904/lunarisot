-- The Hand of the Inquisition Outfits Quest (P0-F, quest lane 2, 2026-10-14; TibiaWiki "Hand of the Inquisition Outfits
-- Quest/Spoiler" rev 770853: "Use a Final Judgement", "Use a Shadow Cowl"; the base outfits from the Grave Danger Quest,
-- gd2_jack; truth sheet deploy/quests/truth/grave-danger-quest.md). Canary's usable_outfit_items.lua, checked as it is
-- (no change): the Final Judgement (31738) gives the first addon and the Shadow Cowl (31737) the second, each used up,
-- only to a player with the outfits ("You need the outfit for this part."), not twice ("You already own this outfit
-- part."); both addons: the achievement Inquisition's Arm. Bot Tester 1, through the items' own Action with the
-- engine's call; the other sex's looktype recorded instead of given (Canary's hasOutfit answers for the player's own
-- sex only). Everything is put back (the outfit for good, the achievement, the items, the stubs). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 30 hi1_addons
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

local JUDGEMENT, COWL = 31738, 31737
local OUTFIT = { MALE = 1243, FEMALE = 1244 }
local ACHIEVEMENT = "Inquisition's Arm"

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local own = bot:getSex() == PLAYERSEX_FEMALE and OUTFIT.FEMALE or OUTFIT.MALE
	local other = own == OUTFIT.FEMALE and OUTFIT.MALE or OUTFIT.FEMALE
	if bot:hasOutfit(own) or bot:hasAchievement(ACHIEVEMENT) then
		t.check(false, "Bot Tester 1 has the Hand of the Inquisition outfit or Inquisition's Arm: the test cannot put that back")
		return t.done()
	end
	local had = { [JUDGEMENT] = bot:getItemCount(JUDGEMENT), [COWL] = bot:getItemCount(COWL) }
	local cancels = {}
	local real = { addOutfit = rawget(Player, "addOutfit"), addOutfitAddon = rawget(Player, "addOutfitAddon"), sendCancelMessage = rawget(Player, "sendCancelMessage") }
	local addOutfit, addOutfitAddon, sendCancelMessage = Player.addOutfit, Player.addOutfitAddon, Player.sendCancelMessage
	local otherGrants = {}
	local function isBot(self)
		local ok, yes = pcall(function()
			return self:getId() == botId
		end)
		return ok and yes
	end
	rawset(Player, "addOutfit", function(self, look, ...)
		if look == other and isBot(self) then
			otherGrants[#otherGrants + 1] = "outfit"
			return true
		end
		return addOutfit(self, look, ...)
	end)
	rawset(Player, "addOutfitAddon", function(self, look, addon, ...)
		if look == other and isBot(self) then
			otherGrants[#otherGrants + 1] = "addon " .. tostring(addon)
			return true
		end
		return addOutfitAddon(self, look, addon, ...)
	end)
	rawset(Player, "sendCancelMessage", function(self, message, ...)
		if isBot(self) then
			cancels[#cancels + 1] = message
		end
		return sendCancelMessage(self, message, ...)
	end)

	local ok, err = pcall(function()
		local objects = t.capture("data/scripts/actions/items/usable_outfit_items.lua")
		local action = KM.captured(objects, "Action", "id", JUDGEMENT)
		t.check(action ~= nil, "the outfit items' Action holds the Final Judgement (31738)")
		local function use(id)
			local item = bot:addItem(id, 1, false) -- (never onto the floor: with full bags the test stops here)
			if not item then
				error("no room in Bot Tester 1's bags for item " .. id)
			end
			cancels = {}
			local result = KM.onUse(t, action, bot, item)
			return result, bot:getItemCount(id) - had[id]
		end
		local result, left = use(JUDGEMENT)
		t.check(result == true and cancels[1] == "You need the outfit for this part." and left == 1, "without the outfits: \"You need the outfit for this part.\", the Final Judgement kept")
		bot:removeItem(JUDGEMENT, 1)
		bot:addOutfit(own) -- (the base outfits come from Jack Springer: gd2_jack)
		result, left = use(JUDGEMENT)
		t.check(result == true and bot:hasOutfit(own, 1) and left == 0 and not bot:hasAchievement(ACHIEVEMENT), "the Final Judgement: the first addon, the item used up")
		result, left = use(JUDGEMENT)
		t.check(cancels[1] == "You already own this outfit part." and left == 1, "a second Final Judgement: \"You already own this outfit part.\", kept")
		bot:removeItem(JUDGEMENT, 1)
		result, left = use(COWL)
		t.check(result == true and bot:hasOutfit(own, 2) and left == 0 and bot:hasAchievement(ACHIEVEMENT), "the Shadow Cowl: the second addon, the item used up, Inquisition's Arm")
		local grants = table.concat(otherGrants, ",")
		t.check(grants == "addon 1,addon 2", "the other sex's looktype gets the same addons: " .. grants)
	end)
	for name, fn in pairs({ addOutfit = true, addOutfitAddon = true, sendCancelMessage = true }) do
		rawset(Player, name, real[name])
	end
	-- (removeOutfitsForever: should a save have run during the test, the engine's saved outfit keys would bring a plain
	-- removeOutfit's outfit back at the next login)
	bot:removeOutfitsForever({ own })
	if bot:hasAchievement(ACHIEVEMENT) then
		bot:removeAchievement(ACHIEVEMENT)
	end
	for id, n in pairs(had) do
		local extra = bot:getItemCount(id) - n
		if extra > 0 then
			bot:removeItem(id, extra)
		end
	end
	t.check(ok, "no Lua error" .. (ok and "" or (" (" .. tostring(err) .. ")")))
	t.check(not bot:hasOutfit(own) and not bot:hasAchievement(ACHIEVEMENT) and bot:getItemCount(JUDGEMENT) == had[JUDGEMENT] and bot:getItemCount(COWL) == had[COWL], "the bot as before (no outfit, no achievement, its items)")
	t.done()
end
