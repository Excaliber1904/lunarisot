-- Phase 3 #5 (D27): Orion's shop (MoonHunts.cannotBuy / buy). Rank locks, not enough Marks, addons only after the
-- outfit, every outfit, addon and mount once (then "already"), the Moon Backpack bound in the Store inbox, prey
-- wildcards (10 a week, never above 50; the game's wildcard count is stood in for, so the bot keeps its own), every
-- purchase in the log, Marks spent saved. Everything Bot Tester 1 did not own before is taken back. Needs 1 bot.
return function(t)
	local MH = MoonHunts
	local a = Player("Bot Tester 1")
	if not t.check(a ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local aId = a:getGuid()
	local function wipe()
		db.query("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` = " .. aId)
		db.query("DELETE FROM `lunaris_hunts_players` WHERE `player_id` = " .. aId)
		db.query("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = " .. aId)
		MH.players[aId] = nil
	end
	local function count(query)
		local resultId = db.storeQuery(query)
		local n = 0
		if resultId then
			n = Result.getNumber(resultId, "n")
			Result.free(resultId)
		end
		return n
	end
	local function backpacks()
		local list = {}
		for _, item in ipairs(a:getStoreInbox():getItems()) do
			if item:getId() == 9604 then
				list[#list + 1] = item
			end
		end
		return list
	end
	wipe()
	MH.load(a)
	local s = MH.state(a)
	local had = {}
	for _, offer in ipairs(MH.offers) do
		had[offer.id] = MH.ownsOffer(a, offer)
	end
	local packsBefore = #backpacks()

	-- locks
	s.earned, s.marks = 0, 1000
	local reason = MH.cannotBuy(a, MH.offerById["boisterous-bull"])
	t.check(reason and reason:find("Tracker") ~= nil, "a Wanderer cannot buy the Boisterous Bull: " .. tostring(reason))
	s.earned, s.marks = 2000, 10
	reason = MH.cannotBuy(a, MH.offerById["crimson-fang"])
	t.check(reason and reason:find("1,000") ~= nil and reason:find("You have 10") ~= nil, "not enough Marks: " .. tostring(reason))
	s.marks = 6000
	if not had["darklight-evoker"] then
		reason = MH.cannotBuy(a, MH.offerById["darklight-evoker-1"])
		t.check(reason and reason:find("outfit itself") ~= nil, "an addon before its outfit: " .. tostring(reason))
	end

	-- every outfit, addon, mount and the backpack, in the shop's order
	local spent, bought, allOk = 0, 0, true
	for _, offer in ipairs(MH.offers) do
		if not offer.wildcards and not had[offer.id] then
			local ok, text = MH.buy(a, offer.id)
			local owns = offer.item and true or MH.ownsOffer(a, offer)
			if not (ok and owns) then
				allOk = false
				t.log("could not buy " .. offer.id .. ": " .. text)
			else
				spent = spent + offer.price
				bought = bought + 1
			end
		end
	end
	t.check(allOk and s.spent == spent and s.marks == 6000 - spent, string.format("bought %d offers for %s Moon Marks; %s left", bought, MH.number(spent), MH.number(s.marks)))
	local look = a:getSex() == PLAYERSEX_FEMALE and 2 or 1
	t.check(a:hasOutfit(MH.offerById["darklight-evoker"].outfit[look], 3) and a:hasOutfit(MH.offerById["doom-knight"].outfit[look], 3), "both outfits with both addons")
	t.check(a:hasMount(213) and a:hasMount(214) and a:hasMount(215) and a:hasMount(228) and a:hasMount(229) and a:hasMount(230), "all six mounts")
	local packs = backpacks()
	local pack = packs[#packs]
	t.check(#packs == packsBefore + 1 and pack and pack:hasAttribute(ITEM_ATTRIBUTE_STORE), "the Moon Backpack is in the Store inbox as a store item (cannot be traded or sold)")
	local ok, text = MH.buy(a, "glacier-wyrm")
	t.check(not ok and text:find("already") ~= nil, "a mount twice: " .. text)

	-- prey wildcards: the game's count is stood in for (the bot keeps its real wildcards)
	local cards = 40
	local realGet, realAdd = Player.getPreyCards, Player.addPreyCards
	Player.getPreyCards = function(self)
		if self:getId() == a:getId() then
			return cards
		end
		return realGet(self)
	end
	Player.addPreyCards = function(self, amount)
		if self:getId() == a:getId() then
			cards = cards + amount
			return true
		end
		return realAdd(self, amount)
	end
	local first = select(1, MH.buy(a, "wildcards"))
	local second = select(1, MH.buy(a, "wildcards"))
	local third, thirdText = MH.buy(a, "wildcards")
	s.wildcardWeek = 0 -- a new week, but 50 held
	local fourth, fourthText = MH.buy(a, "wildcards")
	cards = 0
	local fifth = select(1, MH.buy(a, "wildcards"))
	Player.getPreyCards, Player.addPreyCards = realGet, realAdd
	t.check(first and second and cards == 5 and not third and thirdText:find("10 prey wildcards a week") ~= nil, "wildcards: 5 + 5 this week, the third refused: " .. thirdText)
	t.check(not fourth and fourthText:find("at most 50") ~= nil and fifth and s.wildcardsBought == 5 and s.wildcardWeek == MH.weekId(), "a new week but 50 held: refused (" .. fourthText .. "); with none held: bought")
	spent = spent + 3 * 20

	t.after(1500, function(t)
		local a = Player("Bot Tester 1")
		local logged = count(string.format("SELECT COUNT(*) AS n FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'buy'", aId))
		local sum = count(string.format("SELECT COALESCE(SUM(`marks`), 0) AS n FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'buy'", aId))
		local saved = count(string.format("SELECT `spent` AS n FROM `lunaris_hunts_players` WHERE `player_id` = %d", aId))
		t.check(logged == bought + 3 and sum == -spent and saved == spent, string.format("%d purchases in the log, %d Moon Marks; %d spent saved", logged, sum, saved))

		-- take back what the bot did not own
		for _, offer in ipairs(MH.offers) do
			if not had[offer.id] then
				if offer.mount then
					a:removeMount(offer.mount)
				elseif offer.outfit and not offer.addon then
					a:removeOutfitsForever(offer.outfit)
				end
			end
		end
		for i = packsBefore + 1, #backpacks() do
			local list = backpacks()
			list[#list]:remove()
		end
		if a.syncStoreInboxCapacity then
			a:syncStoreInboxCapacity()
		end
		wipe()
		MH.load(a)
		t.check(not a:hasMount(230) or had["crimson-fang"], "the purchases are taken back")
		t.done()
	end)
end
