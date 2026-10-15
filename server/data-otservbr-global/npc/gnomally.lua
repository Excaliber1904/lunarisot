local internalNpcName = "Gnomally"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

-- LunarisOT (2026-10, owner rule 2026-10-04): TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was 52/90/90/90, addons 0)
npcConfig.outfit = {
	lookType = 507,
	lookHead = 14,
	lookBody = 91,
	lookLegs = 77,
	lookFeet = 94,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "trader",
}
npcConfig.speechBubble = SPEECHBUBBLE_TRADE

npcConfig.shop = {
	{ itemName = "bell", clientId = 15832, buy = 50 },
	{ itemName = "gnomish crystal package", clientId = 15802, buy = 1000 },
	{ itemName = "gnomish extraction crystal", clientId = 15696, buy = 50 },
	{ itemName = "gnomish repair crystal", clientId = 15703, buy = 50 },
	{ itemName = "gnomish spore gatherer", clientId = 15817, buy = 50 },
	{ itemName = "little pig", clientId = 15828, buy = 150 },
}
-- On buy npc shop message
npcType.onBuyItem = function(npc, player, itemId, subType, amount, ignore, inBackpacks, totalCost)
	npc:sellItem(player, itemId, amount, subType, 0, ignore, inBackpacks)
end
-- On sell npc shop message
npcType.onSellItem = function(npc, player, itemId, subtype, amount, ignore, name, totalCost)
	player:sendTextMessage(MESSAGE_TRADE, string.format("Sold %ix %s for %i gold.", amount, name, totalCost))
end
-- On check npc shop message (look item)
npcType.onCheckItem = function(npc, player, clientId, subType) end

local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)

npcType.onThink = function(npc, interval)
	npcHandler:onThink(npc, interval)
end

npcType.onAppear = function(npc, creature)
	npcHandler:onAppear(npc, creature)
end

npcType.onDisappear = function(npc, creature)
	npcHandler:onDisappear(npc, creature)
end

npcType.onMove = function(npc, creature, fromPosition, toPosition)
	npcHandler:onMove(npc, creature, fromPosition, toPosition)
end

npcType.onSay = function(npc, creature, type, message)
	npcHandler:onSay(npc, creature, type, message)
end

npcType.onCloseChannel = function(npc, creature)
	npcHandler:onCloseChannel(npc, creature)
end

-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): Gnomally with CipSoft's lines (BigfootsBurdenLines.gnomally: s2ward, with
-- TibiaWiki BR's marks): the token trade answers her highlighted words in any case ("addition to the soil guardian" as she
-- marks it; the old words still work) with her own offer for each; renown for minor tokens (5 each, any rank, the amount
-- checked: a whole number the player owns) with her lines; the mission items; the bosses' statues reassembled from
-- their three pieces (the warzone reward chests' parts; nothing could assemble them). Her plain topics are the N3 block.
local topic = {}
local chosen = {}

-- the token trade: her words, the item, the token (minor 16128 / major 16129) and count, her offer line
local OFFERS = {
	{ words = { "supply", "supply package", "gnomish supply package" }, item = 15698, minor = true, count = 2, line = "offerSupply" },
	{ words = { "muck", "muck remover" }, item = 16101, minor = true, count = 8, line = "offerMuck" },
	{ words = { "mission", "mission crystal" }, item = 16242, minor = true, count = 10, line = "missionCrystal" },
	{ words = { "lamp", "crystal lamp" }, item = 16094, minor = true, count = 15, line = "offerLamp" },
	{ words = { "backpack", "mushroom backpack" }, item = 16099, minor = true, count = 15, line = "offerBackpack" },
	{ words = { "addition to the soil guardian", "addition to the soil guardian outfit" }, item = 16253, minor = true, count = 70, line = "offerSoilAddition" },
	{ words = { "addition to the crystal warlord", "addition to the crystal warlord armor outfit", "addition to the crystal warlord outfit" }, item = 16256, minor = true, count = 70, line = "offerWarlordAddition" },
	{ words = { "gill gugel" }, item = 16104, count = 10, line = "offerGillGugel" },
	{ words = { "gill coat" }, item = 16105, count = 10, line = "offerGillCoat" },
	{ words = { "gill legs" }, item = 16106, count = 10, line = "offerGillLegs" },
	-- no recording has her offer for the spellbook: her pattern, ours
	{ words = { "spellbook", "spellbook of vigilance" }, item = 16107, count = 10, text = "Do you want to trade a spellbook of vigilance for ten major tokens?" },
	{ words = { "prismatic helmet" }, item = 16109, count = 10, line = "offerPrismaticHelmet" },
	{ words = { "prismatic armor" }, item = 16110, count = 10, line = "offerPrismaticArmor" },
	{ words = { "prismatic legs" }, item = 16111, count = 10, line = "offerPrismaticLegs" },
	{ words = { "prismatic boots" }, item = 16112, count = 10, line = "offerPrismaticBoots" },
	{ words = { "prismatic shield" }, item = 16116, count = 10, line = "offerPrismaticShield" },
	{ words = { "soil guardian outfit", "basic soil guardian outfit" }, item = 16252, count = 20, line = "offerSoilOutfit" },
	{ words = { "crystal warlord outfit", "basic crystal warlord outfit" }, item = 16255, count = 20, line = "offerWarlordOutfit" },
	{ words = { "iron loadstone" }, item = 16153, count = 20, line = "offerLoadstone" },
	{ words = { "glow wine" }, item = 16154, count = 20, line = "offerGlowWine" },
}
local MINOR, MAJOR = 16128, 16129

-- the bosses' statues: their three pieces (the warzone reward chests) and the statue
local STATUES = {
	deathstrike = { pieces = { 16233, 16234, 16235 }, statue = 16236 },
	gnomevil = { pieces = { 16237, 16238, 16239 }, statue = 16240 },
	abyssador = { pieces = { 16229, 16230, 16231 }, statue = 16232 },
}

local T_TRADE, T_RELATIONS, T_COUNT, T_CONFIRM, T_ITEMS, T_STATUES = 1, 2, 3, 4, 5, 6

-- (the talk type is `talkType`: a parameter named `type` hides Lua's type(), which the trade uses)
local function creatureSayCallback(npc, creature, talkType, message)
	local player = Player(creature)
	if not player then
		return false
	end

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	local playerId = player:getId()
	local lines = BigfootsBurdenLines.gnomally
	-- (her offers by their words: "supply?" or "gill  coat" are the same words)
	local said = message:lower():gsub("[%?!%.,]+%s*$", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	local current = topic[playerId] or 0
	local say = function(text)
		npcHandler:say(text, npc, creature)
	end

	if MsgContains(message, "equipment") then
		say(lines.equipment)
		topic[playerId] = 0
		return true
	elseif MsgContains(message, "minor") and current ~= T_COUNT then
		say(lines.minor)
		topic[playerId] = 0
		return true
	elseif MsgContains(message, "major") then
		say(lines.major)
		topic[playerId] = 0
		return true
	end

	for _, offer in ipairs(OFFERS) do
		if table.contains(offer.words, said) then
			say(offer.text or lines[offer.line])
			chosen[playerId] = offer
			topic[playerId] = T_TRADE
			return true
		end
	end

	if MsgContains(message, "relations") then
		if not BigfootsBurden.isRecruit(player) then
			-- OTServBR's line (no source records hers for someone not recruited)
			say("You are not even a recruit of the Bigfoots. Sorry I can't help you.")
			topic[playerId] = 0
		else
			say({ lines.relations[1], string.format(lines.relations[2], BigfootsBurden.renown(player)) })
			topic[playerId] = T_RELATIONS
		end
		return true
	elseif MsgContains(message, "crystal") then
		-- her plain topic, after the offers: an N3 keyword would answer "crystal warlord outfit" before them (L47)
		say(lines.crystal)
		topic[playerId] = 0
		return true
	elseif MsgContains(message, "items") then
		say(lines.items)
		topic[playerId] = T_ITEMS
		return true
	elseif MsgContains(message, "statues") or MsgContains(message, "statue") then
		say(lines.statues)
		topic[playerId] = T_STATUES
		return true
	end

	if current == T_STATUES then
		local statue = STATUES[said]
		topic[playerId] = 0
		if not statue then
			say(lines.other)
			return true
		end
		for _, piece in ipairs(statue.pieces) do
			if player:getItemCount(piece) < 1 then
				say(lines.statueNoParts)
				return true
			end
		end
		-- the statue first (a full backpack keeps the pieces), then the pieces; a piece that cannot be taken undoes it all
		local made = player:addItem(statue.statue, 1, false)
		if not made then
			-- OTServBR's room line
			say("First make sure you have enough space in your inventory.")
			return true
		end
		local taken = {}
		for _, piece in ipairs(statue.pieces) do
			if not player:removeItem(piece, 1) then
				made:remove()
				for _, back in ipairs(taken) do
					player:addItem(back, 1)
				end
				say(lines.statueNoParts)
				return true
			end
			taken[#taken + 1] = piece
		end
		-- no recording has her line for a statue made: her line for a trade done (TibiaWiki BR)
		say(lines.missionCrystalYes)
		return true
	elseif current == T_COUNT then
		local amount = said:match("^%d+$") and tonumber(said) or nil
		if not amount or amount < 1 then
			say(lines.other)
			topic[playerId] = 0
		elseif player:getItemCount(MINOR) < amount then
			say(lines.relationsTooMany)
			topic[playerId] = 0
		else
			chosen[playerId] = amount
			say(string.format(lines.relationsCount[1], amount, amount * 5))
			topic[playerId] = T_CONFIRM
		end
		return true
	end

	if MsgContains(message, "yes") then
		if current == T_TRADE and type(chosen[playerId]) == "table" then
			local offer = chosen[playerId]
			local token = offer.minor and MINOR or MAJOR
			topic[playerId] = 0
			if player:getItemCount(token) < offer.count then
				-- OTServBR's line
				say("Sorry, you don't have enough " .. (offer.minor and "minor" or "major") .. " tokens with you.")
				return true
			end
			local before = player:getItemCount(offer.item)
			local item = Game.createItem(offer.item, 1)
			if not item then
				return true
			end
			if player:addItemEx(item) ~= RETURNVALUE_NOERROR then
				-- OTServBR's lines
				if player:getFreeCapacity() < ItemType(offer.item):getWeight() then
					say("First make sure you have enough capacity to hold it.")
				else
					say("First make sure you have enough space in your inventory.")
				end
				return true
			end
			-- the tokens, checked: if they cannot be taken, the item goes back (by count: a stackable one may have merged)
			if not player:removeItem(token, offer.count) then
				local added = player:getItemCount(offer.item) - before
				if added > 0 then
					player:removeItem(offer.item, added)
				end
				say("Sorry, you don't have enough " .. (offer.minor and "minor" or "major") .. " tokens with you.")
				return true
			end
			say(lines.missionCrystalYes)
		elseif current == T_RELATIONS then
			say(lines.relationsYes)
			topic[playerId] = T_COUNT
		elseif current == T_CONFIRM and type(chosen[playerId]) == "number" then
			local amount = chosen[playerId]
			topic[playerId] = 0
			if player:removeItem(MINOR, amount) then
				BigfootsBurden.addRenown(player, amount * 5)
				say(string.format(lines.relationsDone[1], BigfootsBurden.renown(player)))
			else
				say(lines.relationsTooMany)
			end
		elseif current == T_ITEMS then
			npc:openShopWindow(creature)
			say(lines.itemsYes)
			topic[playerId] = 0
		end
		return true
	elseif MsgContains(message, "no") and current ~= 0 then
		say(current == T_ITEMS and lines.itemsNo or "As you like.")
		topic[playerId] = 0
		return true
	end
	return true
end

local function onReleaseFocus(npc, creature)
	local playerId = creature:getId()
	topic[playerId], chosen[playerId] = nil, nil
end

if BigfootsBurdenLines then
	npcHandler:setMessage(MESSAGE_GREET, BigfootsBurdenLines.gnomally.greet)
end
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_REMOVE_INTERACTION, onReleaseFocus)
-- N3 BEGIN (generated by tools/npc-audit/n3-apply.php from deploy/n3/bigfoots_burden.json: edit the JSON, not this block)
-- CipSoft transcript (github.com/s2ward/tibia, data/npcs/text/Kazordoon/Gnomegate/Gnomally.txt; copy in deploy/n3/src/gnomes): the plain topics (P0-H1); its quest words are its quest code (lib/quests/bigfoots_burden.lua, BigfootsBurdenLines)
-- highlights of ours (D108, for the owner to confirm): global warming, major, mushrooms, surface, those below
keywordHandler:addKeyword({ "global warming", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "{Those below} are heating up the earth. Probably to burn everything but themselves." })
keywordHandler:addKeyword({ "those below", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We know only little about our {major} enemy. All we know is that they are cruel slavers and responsible for the {global warming}." })
keywordHandler:addKeyword({ "mushrooms", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Ha! What you have seen so far can hardly be called mushrooms. If you ever enter one of the ancient gnomish holds, you could see mushrooms so big that entire gnomish armies are garrisoned in there." })
keywordHandler:addKeyword({ "surface", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "For all I heard it has to be a place of incredible poverty! They say peole there are so poor, that they even are often out of doors!" })
keywordHandler:addKeyword({ "gnome", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We gnomes are masters of growing and working crystals and we also mastered the raising of a variety of {mushrooms} for different purposes." })
keywordHandler:addKeyword({ "dwarf", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "Technically dwarfs are {surface} dwellers too" })
keywordHandler:addKeyword({ "thais", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "We have established a teleport outpost somewhere near the city, although not many gnomes use it at the moment to visit this strange city." })
keywordHandler:addKeyword({ "sky", callback = FocusModule.messageMatcherDefault }, StdModule.say, { npcHandler = npcHandler, text = "My mother warned me not to look up to the sky because the neck could get permanently locked in that position." })
npcHandler:setMessage(MESSAGE_FAREWELL, "Good bye and come again.")
-- N3 END
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
