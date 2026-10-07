-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): The Travelling Trader Quest (truth sheet
-- deploy/quests/truth/the-travelling-trader.md). Rashid stands in another city every day, and his day changes at the
-- server save as in Tibia (TibiaWiki: "Players must start the quest on Monday (after server save)"), not at midnight.
-- Each mission belongs to one day: Monday the deer trophy ... Saturday the goldfish, Sunday the declaration.
TravellingTrader = {}

-- where Rashid stands each day (os.date wday: 1 = Sunday), in the taverns TibiaWiki names (Rashid's walk radius is 3)
TravellingTrader.places = {
	[1] = { position = Position(32328, 31782, 6), city = "Carlin" }, -- the depot, one floor up
	[2] = { position = Position(32207, 31155, 7), city = "Svargrond" }, -- Dankwart's tavern
	[3] = { position = Position(32300, 32837, 7), city = "Liberty Bay" }, -- Lyonel's tavern
	[4] = { position = Position(32577, 32753, 7), city = "Port Hope" }, -- Clyde's tavern
	[5] = { position = Position(33066, 32879, 6), city = "Ankrahmun" }, -- Arito's tavern, above the post office
	[6] = { position = Position(33235, 32483, 7), city = "Darashia" }, -- Miraia's tavern
	[7] = { position = Position(33166, 31810, 6), city = "Edron" }, -- Mirabell's tavern, above the depot
}

-- the mission Rashid gives or takes on each day (wday -> mission 1-7)
TravellingTrader.missionOfDay = { [2] = 1, [3] = 2, [4] = 3, [5] = 4, [6] = 5, [7] = 6, [1] = 7 }

-- the fine vase Briasol sells for the fourth mission breaks when it is moved (TibiaWiki "Fine Vase": "It will break
-- if you move it", the sound "Oh no! Your broken the vase!" and the trembling effect). Only Briasol's vases carry the
-- mark: The Thieves Guild Quest hands out the same item and is left alone.
TravellingTrader.VASE = 227
TravellingTrader.BROKEN_VASE = 3113 -- broken pottery
TravellingTrader.VASE_MARK = "lunaris-rashid-vase"
TravellingTrader.VASE_SOUND = "Oh no! Your broken the vase!"

-- the scarab cheese of the third mission. TibiaWiki: it rots in 30 minutes (items.xml), "You cannot use boats", and
-- Rashid does not take it when it was bought before he asked, sent by parcel or carried by a temple teleport. How
-- CipSoft checks that is not known; ours (owner, 2026-10-07: "Captains refuse"): Miraia marks the cheese she sells
-- with the buyer, Rashid takes only a marked one, putting it into a parcel or a Temple Teleport removes the mark, and
-- no ship, carpet or steamboat takes a player who carries scarab cheese (StdModule.travel). Both lines are ours.
TravellingTrader.CHEESE = 169
TravellingTrader.CHEESE_MARK = "lunaris-rashid-cheese"
TravellingTrader.PARCELS = { [3503] = true, [3504] = true } -- parcel, stamped parcel
TravellingTrader.CHEESE_NO_PASSAGE = "Phew! What is that stench? I won't take you anywhere with that cheese!"
TravellingTrader.CHEESE_REFUSED = "This cheese didn't come here the way I asked. Get another one from Miraia and carry it here yourself."

-- every scarab cheese the player carries (worn slots and every bag inside them)
function TravellingTrader.carriedCheeses(player)
	local found = {}
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			if item:getId() == TravellingTrader.CHEESE then
				found[#found + 1] = item
			end
			if item:isContainer() then
				for _, inner in ipairs(item:getItems(true)) do
					if inner:getId() == TravellingTrader.CHEESE then
						found[#found + 1] = inner
					end
				end
			end
		end
	end
	return found
end

-- for the travel NPCs: does the player carry scarab cheese?
function TravellingTrader.carriesCheese(player)
	return player:getItemCount(TravellingTrader.CHEESE) > 0
end

-- Miraia's cheese, marked with its buyer
function TravellingTrader.markCheese(player, item)
	if item then
		item:setCustomAttribute(TravellingTrader.CHEESE_MARK, player:getGuid())
	end
end

-- a cheese Rashid takes from this player: bought by this player from Miraia, never in a parcel, no Temple Teleport since
function TravellingTrader.goodCheese(player)
	for _, item in ipairs(TravellingTrader.carriedCheeses(player)) do
		if item:getCustomAttribute(TravellingTrader.CHEESE_MARK) == player:getGuid() then
			return item
		end
	end
	return nil
end

-- a Temple Teleport: every cheese the player carries loses its mark
function TravellingTrader.spoilCarriedCheese(player)
	for _, item in ipairs(TravellingTrader.carriedCheeses(player)) do
		item:removeCustomAttribute(TravellingTrader.CHEESE_MARK)
	end
end

-- the item lies in a parcel (or in anything inside one)
function TravellingTrader.insideParcel(item)
	local parent = item:getParent()
	while parent and parent.isItem and parent:isItem() do
		if TravellingTrader.PARCELS[parent:getId()] then
			return true
		end
		parent = parent:getParent()
	end
	return false
end

-- a cheese the player moved: in a parcel it loses its mark
function TravellingTrader.onCheeseMoved(item)
	if TravellingTrader.insideParcel(item) then
		item:removeCustomAttribute(TravellingTrader.CHEESE_MARK)
		return true
	end
	return false
end

-- a moved bag: when it went into a parcel, every cheese in it loses its mark too (other bag moves look no further)
function TravellingTrader.onContainerMoved(container)
	if not TravellingTrader.insideParcel(container) then
		return
	end
	for _, inner in ipairs(container:getItems(true)) do
		if inner:getId() == TravellingTrader.CHEESE then
			inner:removeCustomAttribute(TravellingTrader.CHEESE_MARK)
		end
	end
end

-- seconds after midnight when the daily server save happens: globalServerSaveTime plus the minutes of its warnings
-- (data/scripts/globalevents/global_server_save.lua saves at the end of them)
function TravellingTrader.saveSeconds()
	local h, m, s = string.match(configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME) or "", "^(%d+):(%d+):?(%d*)$")
	if not h then
		return 0
	end
	local warnings = configManager.getNumber(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_DURATION) or 0
	return tonumber(h) * 3600 + tonumber(m) * 60 + (tonumber(s) or 0) + warnings * 60
end

-- Rashid's day (os.date wday, 1 = Sunday): the day that began at the last server save. Read from the local clock (a
-- fixed number of seconds back put the turn an hour off on the two daylight-saving Sundays)
function TravellingTrader.weekday(now)
	local t = os.date("*t", now or os.time())
	if t.hour * 3600 + t.min * 60 + t.sec < TravellingTrader.saveSeconds() then
		return (t.wday + 5) % 7 + 1 -- before today's save: still yesterday
	end
	return t.wday
end

-- today's place { position = ..., city = ... }
function TravellingTrader.today()
	return TravellingTrader.places[TravellingTrader.weekday()]
end

-- the mission Rashid gives or takes today (1-7)
function TravellingTrader.missionToday()
	return TravellingTrader.missionOfDay[TravellingTrader.weekday()]
end

-- moves Rashid to today's place (after a server save without a shutdown); returns the NPC or nil
function TravellingTrader.travel()
	local place = TravellingTrader.today()
	local rashid = Npc("Rashid")
	if not rashid then
		return nil
	end
	if rashid:getPosition() ~= place.position then
		rashid:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		rashid:teleportTo(place.position)
		rashid:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	end
	rashid:setMasterPos(place.position)
	return rashid
end

-- a fine vase from Briasol (the fourth mission); Briasol marks it when he sells it
function TravellingTrader.isRashidVase(item)
	return item and item:getId() == TravellingTrader.VASE and item:getCustomAttribute(TravellingTrader.VASE_MARK) ~= nil
end

-- the marked vase the player carries (Rashid takes only that one: The Thieves Guild's vase is the same item)
function TravellingTrader.carriedVase(player)
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			if TravellingTrader.isRashidVase(item) then
				return item
			end
			if item:isContainer() then
				for _, inner in ipairs(item:getItems(true)) do
					if TravellingTrader.isRashidVase(inner) then
						return inner
					end
				end
			end
		end
	end
	return nil
end

-- the vase was moved: it breaks into broken pottery where it now lies
function TravellingTrader.breakVase(player, item)
	local position = item:getPosition()
	item:removeCustomAttribute(TravellingTrader.VASE_MARK)
	item:transform(TravellingTrader.BROKEN_VASE, 1) -- one piece (broken pottery stacks: without a count it took the vase's subtype)
	position:sendMagicEffect(CONST_ME_HITAREA)
	player:say(TravellingTrader.VASE_SOUND, TALKTYPE_MONSTER_SAY, false, nil, position)
end
