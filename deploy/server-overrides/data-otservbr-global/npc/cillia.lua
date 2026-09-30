local internalNpcName = "Cillia"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 137,
	lookHead = 115,
	lookBody = 94,
	lookLegs = 78,
	lookFeet = 114,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "banker",
}
npcConfig.speechBubble = SPEECHBUBBLE_BANKER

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

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "yes") then
		local player = Player(creature)
		if not player:removeMoneyBank(50) then
			npcHandler:say("The exhibition is not for free. You have to pay 50 Gold to get in. Next please!", npc, creature)
			return true
		end

		npcHandler:say("And here we go!", npc, creature)
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		local exhibitionPosition = Position(32390, 32195, 8)
		player:teleportTo(exhibitionPosition)
		exhibitionPosition:sendMagicEffect(CONST_ME_TELEPORT)
	else
		npcHandler:say("Then not.", npc, creature)
	end
	npcHandler:removeInteraction(npc, creature)
	npcHandler:resetNpc(npc, creature)
	return true
end

npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- Trade window: the real NPC's offers (CipSoft's data in the 15.11 client, tools/npc-shops.php)
npcConfig.shop = {
	{ itemName = "earth barbaric axe replica", clientId = 25950, buy = 500 },
	{ itemName = "earth basher replica", clientId = 25957, buy = 500 },
	{ itemName = "earth blacksteel replica", clientId = 25948, buy = 500 },
	{ itemName = "earth cleric mace replica", clientId = 25955, buy = 500 },
	{ itemName = "earth crystal mace replica", clientId = 25956, buy = 500 },
	{ itemName = "earth headchopper replica", clientId = 25953, buy = 500 },
	{ itemName = "earth heroic axe replica", clientId = 25952, buy = 500 },
	{ itemName = "earth knight axe replica", clientId = 25951, buy = 500 },
	{ itemName = "earth mystic blade replica", clientId = 25947, buy = 500 },
	{ itemName = "earth orcish maul replica", clientId = 25958, buy = 500 },
	{ itemName = "earth relic sword replica", clientId = 25946, buy = 500 },
	{ itemName = "earth slayer replica", clientId = 25949, buy = 500 },
	{ itemName = "earth spike sword replica", clientId = 25945, buy = 500 },
	{ itemName = "earth war axe replica", clientId = 25954, buy = 500 },
	{ itemName = "earth war hammer replica", clientId = 25959, buy = 500 },
	{ itemName = "energy axe replica", clientId = 25965, buy = 500 },
	{ itemName = "energy basher replica", clientId = 25972, buy = 500 },
	{ itemName = "energy blacksteel replica", clientId = 25963, buy = 500 },
	{ itemName = "energy blade replica", clientId = 25962, buy = 500 },
	{ itemName = "energy cleric mace replica", clientId = 25970, buy = 500 },
	{ itemName = "energy headchopper replica", clientId = 25968, buy = 500 },
	{ itemName = "energy heroic axe replica", clientId = 25967, buy = 500 },
	{ itemName = "energy knight axe replica", clientId = 25966, buy = 500 },
	{ itemName = "energy mace replica", clientId = 25971, buy = 500 },
	{ itemName = "energy orcish maul replica", clientId = 25973, buy = 500 },
	{ itemName = "energy relic sword replica", clientId = 25961, buy = 500 },
	{ itemName = "energy slayer replica", clientId = 25964, buy = 500 },
	{ itemName = "energy spike sword replica", clientId = 25960, buy = 500 },
	{ itemName = "energy war axe replica", clientId = 25969, buy = 500 },
	{ itemName = "energy war hammer replica", clientId = 25974, buy = 500 },
	{ itemName = "fiery barbarian axe replica", clientId = 25920, buy = 500 },
	{ itemName = "fiery basher replica", clientId = 25927, buy = 500 },
	{ itemName = "fiery clerical mace replica", clientId = 25925, buy = 500 },
	{ itemName = "fiery crystal mace replica", clientId = 25926, buy = 500 },
	{ itemName = "fiery dragon slayer replica", clientId = 25919, buy = 500 },
	{ itemName = "fiery headchopper replica", clientId = 25923, buy = 500 },
	{ itemName = "fiery heroic axe replica", clientId = 25922, buy = 500 },
	{ itemName = "fiery knight axe replica", clientId = 25921, buy = 500 },
	{ itemName = "fiery mystic blade replica", clientId = 25917, buy = 500 },
	{ itemName = "fiery orcish maul replica", clientId = 25928, buy = 500 },
	{ itemName = "fiery relic sword replica", clientId = 25916, buy = 500 },
	{ itemName = "fiery spike sword replica", clientId = 25915, buy = 500 },
	{ itemName = "fiery war axe replica", clientId = 25924, buy = 500 },
	{ itemName = "fiery war hammer replica", clientId = 25929, buy = 500 },
	{ itemName = "fire blacksteel replica", clientId = 25918, buy = 500 },
	{ itemName = "icy barbarian axe replica", clientId = 25935, buy = 500 },
	{ itemName = "icy blacksteel replica", clientId = 25933, buy = 500 },
	{ itemName = "icy clerical mace replica", clientId = 25940, buy = 500 },
	{ itemName = "icy cranial basher replica", clientId = 25942, buy = 500 },
	{ itemName = "icy crystal mace replica", clientId = 25941, buy = 500 },
	{ itemName = "icy dragon slayer replica", clientId = 25934, buy = 500 },
	{ itemName = "icy headchopper replica", clientId = 25938, buy = 500 },
	{ itemName = "icy heroic axe replica", clientId = 25937, buy = 500 },
	{ itemName = "icy knight axe replica", clientId = 25936, buy = 500 },
	{ itemName = "icy mystic blade replica", clientId = 25932, buy = 500 },
	{ itemName = "icy orcish maul replica", clientId = 25943, buy = 500 },
	{ itemName = "icy relic sword replica", clientId = 25931, buy = 500 },
	{ itemName = "icy spike sword replica", clientId = 25930, buy = 500 },
	{ itemName = "icy war axe replica", clientId = 25939, buy = 500 },
	{ itemName = "icy war hammer replica", clientId = 25944, buy = 500 },
	{ itemName = "ornate carving axe", clientId = 26052, buy = 500 },
	{ itemName = "ornate carving blade", clientId = 26046, buy = 500 },
	{ itemName = "ornate carving bow", clientId = 26064, buy = 500 },
	{ itemName = "ornate carving chopper", clientId = 26055, buy = 500 },
	{ itemName = "ornate carving crossbow", clientId = 26067, buy = 500 },
	{ itemName = "ornate carving hammer", clientId = 26061, buy = 500 },
	{ itemName = "ornate carving mace", clientId = 26058, buy = 500 },
	{ itemName = "ornate carving rod", clientId = 26073, buy = 500 },
	{ itemName = "ornate carving slayer", clientId = 26049, buy = 500 },
	{ itemName = "ornate carving wand", clientId = 26070, buy = 500 },
	{ itemName = "ornate mayhem axe", clientId = 25991, buy = 500 },
	{ itemName = "ornate mayhem blade", clientId = 25985, buy = 500 },
	{ itemName = "ornate mayhem bow", clientId = 26003, buy = 500 },
	{ itemName = "ornate mayhem chopper", clientId = 25994, buy = 500 },
	{ itemName = "ornate mayhem crossbow", clientId = 26006, buy = 500 },
	{ itemName = "ornate mayhem hammer", clientId = 26000, buy = 500 },
	{ itemName = "ornate mayhem mace", clientId = 25997, buy = 500 },
	{ itemName = "ornate mayhem rod", clientId = 26012, buy = 500 },
	{ itemName = "ornate mayhem slayer", clientId = 25988, buy = 500 },
	{ itemName = "ornate mayhem wand", clientId = 26009, buy = 500 },
	{ itemName = "ornate remedy axe", clientId = 26022, buy = 500 },
	{ itemName = "ornate remedy blade", clientId = 26016, buy = 500 },
	{ itemName = "ornate remedy bow", clientId = 26034, buy = 500 },
	{ itemName = "ornate remedy chopper", clientId = 26025, buy = 500 },
	{ itemName = "ornate remedy crossbow", clientId = 26037, buy = 500 },
	{ itemName = "ornate remedy hammer", clientId = 26031, buy = 500 },
	{ itemName = "ornate remedy mace", clientId = 26028, buy = 500 },
	{ itemName = "ornate remedy rod", clientId = 26043, buy = 500 },
	{ itemName = "ornate remedy slayer", clientId = 26019, buy = 500 },
	{ itemName = "ornate remedy wand", clientId = 26040, buy = 500 },
	{ itemName = "plain carving axe", clientId = 26050, buy = 500 },
	{ itemName = "plain carving blade", clientId = 26044, buy = 500 },
	{ itemName = "plain carving bow", clientId = 26062, buy = 500 },
	{ itemName = "plain carving chopper", clientId = 26053, buy = 500 },
	{ itemName = "plain carving crossbow", clientId = 26065, buy = 500 },
	{ itemName = "plain carving hammer", clientId = 26059, buy = 500 },
	{ itemName = "plain carving mace", clientId = 26056, buy = 500 },
	{ itemName = "plain carving rod", clientId = 26071, buy = 500 },
	{ itemName = "plain carving slayer", clientId = 26047, buy = 500 },
	{ itemName = "plain carving wand", clientId = 26068, buy = 500 },
	{ itemName = "plain mayhem axe", clientId = 25989, buy = 500 },
	{ itemName = "plain mayhem blade", clientId = 25983, buy = 500 },
	{ itemName = "plain mayhem bow", clientId = 26001, buy = 500 },
	{ itemName = "plain mayhem chopper", clientId = 25992, buy = 500 },
	{ itemName = "plain mayhem crossbow", clientId = 26004, buy = 500 },
	{ itemName = "plain mayhem hammer", clientId = 25998, buy = 500 },
	{ itemName = "plain mayhem mace", clientId = 25995, buy = 500 },
	{ itemName = "plain mayhem rod", clientId = 26010, buy = 500 },
	{ itemName = "plain mayhem slayer", clientId = 25986, buy = 500 },
	{ itemName = "plain mayhem wand", clientId = 26007, buy = 500 },
	{ itemName = "plain remedy axe", clientId = 26020, buy = 500 },
	{ itemName = "plain remedy blade", clientId = 26014, buy = 500 },
	{ itemName = "plain remedy bow", clientId = 26032, buy = 500 },
	{ itemName = "plain remedy chopper", clientId = 26023, buy = 500 },
	{ itemName = "plain remedy crossbow", clientId = 26035, buy = 500 },
	{ itemName = "plain remedy hammer", clientId = 26029, buy = 500 },
	{ itemName = "plain remedy mace", clientId = 26026, buy = 500 },
	{ itemName = "plain remedy rod", clientId = 26041, buy = 500 },
	{ itemName = "plain remedy slayer", clientId = 26017, buy = 500 },
	{ itemName = "plain remedy wand", clientId = 26038, buy = 500 },
	{ itemName = "valuable carving axe", clientId = 26051, buy = 500 },
	{ itemName = "valuable carving blade", clientId = 26045, buy = 500 },
	{ itemName = "valuable carving bow", clientId = 26063, buy = 500 },
	{ itemName = "valuable carving chopper", clientId = 26054, buy = 500 },
	{ itemName = "valuable carving crossbow", clientId = 26066, buy = 500 },
	{ itemName = "valuable carving hammer", clientId = 26060, buy = 500 },
	{ itemName = "valuable carving mace", clientId = 26057, buy = 500 },
	{ itemName = "valuable carving rod", clientId = 26072, buy = 500 },
	{ itemName = "valuable carving slayer", clientId = 26048, buy = 500 },
	{ itemName = "valuable carving wand", clientId = 26069, buy = 500 },
	{ itemName = "valuable mayhem axe", clientId = 25990, buy = 500 },
	{ itemName = "valuable mayhem blade", clientId = 25984, buy = 500 },
	{ itemName = "valuable mayhem bow", clientId = 26002, buy = 500 },
	{ itemName = "valuable mayhem chopper", clientId = 25993, buy = 500 },
	{ itemName = "valuable mayhem crossbow", clientId = 26005, buy = 500 },
	{ itemName = "valuable mayhem hammer", clientId = 25999, buy = 500 },
	{ itemName = "valuable mayhem mace", clientId = 25996, buy = 500 },
	{ itemName = "valuable mayhem rod", clientId = 26011, buy = 500 },
	{ itemName = "valuable mayhem slayer", clientId = 25987, buy = 500 },
	{ itemName = "valuable mayhem wand", clientId = 26008, buy = 500 },
	{ itemName = "valuable remedy axe", clientId = 26021, buy = 500 },
	{ itemName = "valuable remedy blade", clientId = 26015, buy = 500 },
	{ itemName = "valuable remedy bow", clientId = 26033, buy = 500 },
	{ itemName = "valuable remedy chopper", clientId = 26024, buy = 500 },
	{ itemName = "valuable remedy crossbow", clientId = 26036, buy = 500 },
	{ itemName = "valuable remedy hammer", clientId = 26030, buy = 500 },
	{ itemName = "valuable remedy mace", clientId = 26027, buy = 500 },
	{ itemName = "valuable remedy rod", clientId = 26042, buy = 500 },
	{ itemName = "valuable remedy slayer", clientId = 26018, buy = 500 },
	{ itemName = "valuable remedy wand", clientId = 26039, buy = 500 },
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

-- npcType registering the npcConfig table
npcType:register(npcConfig)
