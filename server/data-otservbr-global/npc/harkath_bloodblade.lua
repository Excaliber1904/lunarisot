local internalNpcName = "Harkath Bloodblade"
local npcType = Game.createNpcType(internalNpcName)
local npcConfig = {}

npcConfig.name = internalNpcName
npcConfig.description = internalNpcName

npcConfig.health = 100
npcConfig.maxHealth = npcConfig.health
npcConfig.walkInterval = 2000
npcConfig.walkRadius = 2

npcConfig.outfit = {
	lookType = 131,
	lookHead = 76,
	lookBody = 38,
	lookLegs = 38,
	lookFeet = 76,
	lookAddons = 0,
}

npcConfig.flags = {
	floorchange = false,
	profession = "normal",
}
npcConfig.speechBubble = SPEECHBUBBLE_NORMAL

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

-- Dialogue from TibiaWiki's transcript (TibiaOT, NPC plan N2)
keywordHandler:addKeyword({
	callback = function(_, message)
		return MsgContains(message, "hi") or MsgContains(message, "hello")
	end,
}, StdModule.say, { npcHandler = npcHandler, onlyFocus = false, onlyUnfocus = true, text = "Address me with my title, commoner |PLAYERNAME|!" }) -- CipSoft transcript (TibiaOT A2: the line was missing)
keywordHandler:addGreetKeyword({ "hail general" }, { npcHandler = npcHandler, text = "Salutations, commoner |PLAYERNAME|!" })
keywordHandler:addGreetKeyword({ "salutations general" }, { npcHandler = npcHandler, text = "Salutations, commoner |PLAYERNAME|!" })
keywordHandler:addKeyword({ "how are you" }, StdModule.say, { npcHandler = npcHandler, text = "I'm in perfect condition." })
keywordHandler:addKeyword({ "news" }, StdModule.say, { npcHandler = npcHandler, text = "No news are good news." })
keywordHandler:addKeyword({ "enemy" }, StdModule.say, { npcHandler = npcHandler, text = "Evil has many faces. The servants of evil cannot always be recognized as easily as Ferumbras, for instance." })
keywordHandler:addKeyword({ "join army" }, StdModule.say, { npcHandler = npcHandler, text = "Sorry, we don't recruit today. Perhaps you can join later if you have fulfilled a mission for the king." })
keywordHandler:addKeyword({ "dogs of war" }, StdModule.say, { npcHandler = npcHandler, text = "They are our main army." })
keywordHandler:addKeyword({ "red guard" }, StdModule.say, { npcHandler = npcHandler, text = "They are our special forces. Some serve as city guards, others as secret police." })
keywordHandler:addKeyword({ "silver guard" }, StdModule.say, { npcHandler = npcHandler, text = "The best sorcerers, paladins, knights, and druids of our forces are chosen to serve as silver guards. They are the bodyguards of the king." })
keywordHandler:addKeyword({ "secret police" }, StdModule.say, { npcHandler = npcHandler, text = "The secret police is a branch of the Red Guards, better known as TBI." })
keywordHandler:addKeyword({ "battlegroup" }, StdModule.say, { npcHandler = npcHandler, text = "The battlegroups are the 'dogs of war', the 'red guards', and the 'silver guards'." })
keywordHandler:addKeyword({ "general" }, StdModule.say, { npcHandler = npcHandler, text = "It's my duty to lead the armed forces of our beloved city into battle against our enemies." })
keywordHandler:addKeyword({ "king" }, StdModule.say, { npcHandler = npcHandler, text = "HAIL TO KING TIBIANUS, OUR WISE LEADER!" })
keywordHandler:addKeyword({ "leader" }, StdModule.say, { npcHandler = npcHandler, text = "King Tibianus III is our wise and just leader." })
keywordHandler:addKeyword({ "%f[%a]god%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "I whorship Banor, the first warrior!" })
keywordHandler:addKeyword({ "job" }, StdModule.say, { npcHandler = npcHandler, text = "I am the general of the king's army." })
keywordHandler:addKeyword({ "mission" }, StdModule.say, { npcHandler = npcHandler, text = "Sometimes the king calls for heroes. Keep eyes and ears open! I also heared Baxter has some work for young adventurers." })
keywordHandler:addKeyword({ "quest" }, StdModule.say, { npcHandler = npcHandler, text = "Sometimes the king calls for heroes. Keep eyes and ears open! I also heared Baxter has some work for young adventurers." })
keywordHandler:addKeyword({ "%f[%a]tbi%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "The Tibian Bureau of Investigation. Kind of secret police. I don't bother much about such things, I prefer my fights eye to eye." })
keywordHandler:addKeyword({ "armor" }, StdModule.say, { npcHandler = npcHandler, text = "Sam is responsible to supply our troops with weapons and armor." })
keywordHandler:addKeyword({ "weapon" }, StdModule.say, { npcHandler = npcHandler, text = "Sam is responsible to supply our troops with weapons and armor." })
keywordHandler:addKeyword({ "castle" }, StdModule.say, { npcHandler = npcHandler, text = "The castle is prepared to withstand any direct assault." })
keywordHandler:addKeyword({ "city" }, StdModule.say, { npcHandler = npcHandler, text = "The rapid growth of the city makes it hard to patrol and vulnerable to attacks." })
keywordHandler:addKeyword({ "monster" }, StdModule.say, { npcHandler = npcHandler, text = "They seldom dare to attack the city itself." })
keywordHandler:addKeyword({ "excalibug" }, StdModule.say, { npcHandler = npcHandler, text = "In the legends it is told, that this weapon made its wielder able to fight the mightiest demons hand to hand." })
keywordHandler:addKeyword({ "ferumbras" }, StdModule.say, { npcHandler = npcHandler, text = "He is allied with evil itself! Each time we kill him he returns to take revenge." })
keywordHandler:addKeyword({ "banor" }, StdModule.say, { npcHandler = npcHandler, text = "He is the idol of all knights and paladins." })
keywordHandler:addKeyword({ "zathroth" }, StdModule.say, { npcHandler = npcHandler, text = "Don't mention the dark one!" })
keywordHandler:addKeyword({ "benjamin" }, StdModule.say, { npcHandler = npcHandler, text = "He was the king's general before I was promoted. Poor guy, lost his mind in a battle against the evil Ferumbras." })
keywordHandler:addKeyword({ "bozo" }, StdModule.say, { npcHandler = npcHandler, text = "I hardly know him." })
keywordHandler:addKeyword({ "chester" }, StdModule.say, { npcHandler = npcHandler, text = "I don't know much about him. He is a very secretive person." })
keywordHandler:addKeyword({ "eclesius" }, StdModule.say, { npcHandler = npcHandler, text = "I rarely see him. Been a long time since I last met him." })
keywordHandler:addKeyword({ "elane" }, StdModule.say, { npcHandler = npcHandler, text = "AH! WHAT A WOMAN!" })
keywordHandler:addKeyword({ "gorn" }, StdModule.say, { npcHandler = npcHandler, text = "He was an adventurer once. He was a fine fighter but lacked the discipline to serve in our army." })
keywordHandler:addKeyword({ "harsky" }, StdModule.say, { npcHandler = npcHandler, text = "He is one of our best men and serves in the silver guard." })
keywordHandler:addKeyword({ "stutch" }, StdModule.say, { npcHandler = npcHandler, text = "He is one of our best men and serves in the silver guard." })
keywordHandler:addKeyword({ "%f[%a]sam%f[%A]" }, StdModule.say, { npcHandler = npcHandler, text = "Sam is responsible to supply our troops with weapons and armor." })
keywordHandler:addKeyword({ "samuel" }, StdModule.say, { npcHandler = npcHandler, text = "Sam is responsible to supply our troops with weapons and armor." })
keywordHandler:addKeyword({ "army" }, StdModule.say, { npcHandler = npcHandler, text = "The army protects our city. I divided it into three {battlegroups}." })
keywordHandler:addKeyword({ "guard" }, StdModule.say, { npcHandler = npcHandler, text = "The army protects our city. I divided it into three {battlegroups}." })

local condition = Condition(CONDITION_FIRE)
condition:setParameter(CONDITION_PARAM_DELAYED, 1)
condition:addDamage(10, 1000, -10)

local function creatureSayCallback(npc, creature, type, message)
	local player = Player(creature)
	local playerId = player:getId()

	if not npcHandler:checkInteraction(npc, creature) then
		return false
	end

	if MsgContains(message, "sell") then
		npcHandler:say("Are you suggesting that I'm bribable?", npc, creature)
		npcHandler:setTopic(playerId, 1)
	elseif MsgContains(message, "yes") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say("Take this!", npc, creature)
		player:getPosition():sendMagicEffect(CONST_ME_EXPLOSIONAREA)
		player:addCondition(condition)
		npcHandler:setTopic(playerId, 0)
	elseif MsgContains(message, "no") and npcHandler:getTopic(playerId) == 1 then
		npcHandler:say("You should be careful with your words!", npc, creature)
		npcHandler:setTopic(playerId, 0)
	else
		npcHandler:setTopic(playerId, 0)
	end
	return true
end
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setMessage(MESSAGE_FAREWELL, "LONG LIVE THE KING!")
-- swearing in a conversation: "Take this!" and the burn of his bribe answer (TibiaWiki: 10 hit points every turn for
-- 10 turns), then the talk goes on (CipSoft transcript; TibiaOT A2)
TownGuard.listen(npcHandler, condition)

npcHandler:addModule(FocusModule:new(), npcConfig.name, true, true, true)

-- npcType registering the npcConfig table
npcType:register(npcConfig)
