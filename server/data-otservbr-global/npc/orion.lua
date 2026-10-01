-- TibiaOT: Orion the Moonhunter, LunarisOT's own NPC for Moon Hunts (Phase 3 #5, D27; data/libs/systems/moon_hunts.lua,
-- deploy/TASK-SYSTEM.md). In the Adventurers' Guild hall (reached from every major temple with the Adventurer's
-- Stone). Pick lists open as windows: "hunt" (hunts to take), "hunts" (yours: claim or drop), "shop" (Orion's shop,
-- bought after a yes/no window). "claim" claims every finished hunt in the dialogue too.
local internalNpcName = "Orion"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = "Orion the Moonhunter"

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 1

npcConfig.outfit = {
	lookType = 129,
	lookHead = 0,
	lookBody = 88,
	lookLegs = 95,
	lookFeet = 114,
	lookAddons = 3,
}

npcConfig.flags = {
	floorchange = false,
}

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

local MH = MoonHunts

-- window buttons only work near Orion (a window stays open when its player walks away)
local function orionFor(player)
	local npc = Npc(internalNpcName)
	if not npc then
		return nil
	end
	local from, to = player:getPosition(), npc:getPosition()
	if from.z ~= to.z or from:getDistance(to) > MH.settings.npcRange then
		player:sendCancelMessage("You are too far away from Orion.")
		return nil
	end
	return npc
end

local function answer(player, text)
	local npc = orionFor(player)
	if npc then
		npcHandler:say(text, npc, player)
	end
end

local showShop -- forward

local function showTake(player)
	local hunts, resting = MH.available(player)
	local s = MH.state(player)
	if not s then
		return false
	end
	local running = 0
	for slot = 1, MH.settings.slots do
		if s.slots[slot] then
			running = running + 1
		end
	end
	local lines = { "Pick a hunt to take.", "" }
	lines[#lines + 1] = string.format("Running: %d of %d", running, MH.settings.slots)
	if resting > 0 then
		lines[#lines + 1] = string.format("Resting: %d (%dh each)", resting, MH.settings.restSeconds / 3600)
	end
	local window = ModalWindow({ title = "Moon Hunts", message = table.concat(lines, "\n") })
	for _, hunt in ipairs(hunts) do
		window:addChoice(string.format("L%d %s: %d kills, %d %s", hunt.list, hunt.name, hunt.kills, hunt.marks, hunt.marks == 1 and "Mark" or "Marks"))
		window.choices[#window.choices].huntId = hunt.id
	end
	window:addButton("Take", function(p, button, choice)
		if choice and choice.huntId and orionFor(p) then
			local _, text = MH.take(p, choice.huntId)
			answer(p, text)
		end
		return true
	end)
	window:addButton("Close")
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(2)
	if #hunts == 0 then
		return false
	end
	window:sendToPlayer(player)
	return true
end

local function showMine(player)
	local s = MH.state(player)
	if not s then
		return false
	end
	local window = ModalWindow({ title = "Your Hunts", message = "Claim a finished hunt, or\ndrop one: its kills are kept." })
	local any = false
	for slot = 1, MH.settings.slots do
		local huntId = s.slots[slot]
		if huntId then
			any = true
			local hunt, e = MH.byId[huntId], s.hunts[huntId]
			window:addChoice(MH.isComplete(hunt, e) and string.format("%s: done!", hunt.name) or MH.progressText(hunt, e))
			window.choices[#window.choices].huntId = huntId
		end
	end
	if not any then
		return false
	end
	window:addButton("Claim", function(p, button, choice)
		if choice and choice.huntId and orionFor(p) then
			local _, text = MH.claim(p, choice.huntId)
			answer(p, text)
		end
		return true
	end)
	window:addButton("Drop", function(p, button, choice)
		if choice and choice.huntId and orionFor(p) then
			local _, text = MH.drop(p, choice.huntId)
			answer(p, text)
		end
		return true
	end)
	window:addButton("Close")
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(3)
	window:sendToPlayer(player)
	return true
end

local function confirmBuy(player, offer)
	local s = MH.state(player)
	local window = ModalWindow({
		title = "Orion's Shop",
		message = string.format("%s\n\nPrice: %s Moon Marks\nYou have: %s\n\nBuy it?", offer.name, MH.number(offer.price), MH.number(s.marks)),
	})
	window:addButton("Buy", function(p)
		if orionFor(p) then
			local _, text = MH.buy(p, offer.id)
			answer(p, text)
		end
		return true
	end)
	window:addButton("Back", function(p)
		showShop(p)
		return true
	end)
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(2)
	window:sendToPlayer(player)
end

showShop = function(player)
	local s = MH.state(player)
	if not s then
		return false
	end
	local rank = MH.rankIndex(s.earned)
	local message = string.format("Moon Marks: %s\nRank: %s\n\nA rank in brackets is\nstill to reach.", MH.number(s.marks), MH.ranks[rank].name)
	local window = ModalWindow({ title = "Orion's Shop", message = message })
	for _, offer in ipairs(MH.offers) do
		local note = ""
		if MH.ownsOffer(player, offer) then
			note = " (yours)"
		elseif rank < offer.rank then
			note = string.format(" (%s)", MH.ranks[offer.rank].name)
		end
		window:addChoice(string.format("%s: %s%s", offer.name, MH.number(offer.price), note))
		window.choices[#window.choices].offerId = offer.id
	end
	window:addButton("Buy", function(p, button, choice)
		if not (choice and choice.offerId and orionFor(p)) then
			return true
		end
		local offer = MH.offerById[choice.offerId]
		local reason = MH.cannotBuy(p, offer)
		if reason then
			answer(p, reason)
		else
			confirmBuy(p, offer)
		end
		return true
	end)
	window:addButton("Close")
	window:setDefaultEnterButton(1)
	window:setDefaultEscapeButton(2)
	window:sendToPlayer(player)
	return true
end

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end
	if not MH.state(player) then
		npcHandler:say("One moment, hunter. Speak to me again.", npc, creature)
		return true
	end

	if MsgContains(message, "hunts") or MsgContains(message, "progress") or MsgContains(message, "drop") then
		if not showMine(player) then
			npcHandler:say("You have no hunts right now. Ask me for a {hunt}.", npc, creature)
		end
	elseif MsgContains(message, "hunt") or MsgContains(message, "task") or MsgContains(message, "tasks") then
		local s = MH.state(player)
		if not MH.freeSlot(s) then
			npcHandler:say(string.format("You already have %d {hunts}. Finish or drop one first.", MH.settings.slots), npc, creature)
		elseif showTake(player) then
			npcHandler:say("Here are the hunts I can give you. Choose well.", npc, creature)
		else
			npcHandler:say("Every hunt you can take is resting or running. Come back later.", npc, creature)
		end
	elseif MsgContains(message, "claim") or MsgContains(message, "reward") or MsgContains(message, "rewards") then
		local lines = MH.claimAll(player)
		if #lines == 0 then
			npcHandler:say("None of your hunts is done yet. Your {hunts} show how far you are.", npc, creature)
		else
			npcHandler:say(lines, npc, creature)
		end
	elseif MsgContains(message, "shop") or MsgContains(message, "trade") or MsgContains(message, "offers") then
		showShop(player)
		npcHandler:say("Everything here is earned with Moon Marks, never with coins.", npc, creature)
	elseif MsgContains(message, "rank") or MsgContains(message, "marks") or MsgContains(message, "points") then
		npcHandler:say(MH.rankDescription(player), npc, creature)
	elseif MsgContains(message, "help") or MsgContains(message, "moon hunts") or MsgContains(message, "how") then
		npcHandler:say({
			"Take a {hunt} from my lists and kill its creatures, alone or in a party that shares experience. Up to three hunts can run at once.",
			string.format("Then come back to {claim}: experience, and Moon Marks. Marks raise your {rank} for life and buy things in my {shop}. A claimed hunt rests for %d hours.", MH.settings.restSeconds / 3600),
		}, npc, creature)
	end
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Welcome to the Moon Hunts, |PLAYERNAME|. Take a {hunt}, see your {hunts}, {claim} your rewards or visit my {shop}. Ask for {help} if this is new to you.")
npcHandler:setMessage(MESSAGE_FAREWELL, "Good hunting under the moon.")
npcHandler:setMessage(MESSAGE_WALKAWAY, "Good hunting under the moon.")

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)

keywordHandler:addKeyword({ "name" }, StdModule.say, { npcHandler = npcHandler, text = "I am Orion. Hunters call me the Moonhunter." })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I lead the Moon Hunts. Every hunting ground has a beast worth hunting, and every hunter a rank to earn." })

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

npcType:register(npcConfig)
