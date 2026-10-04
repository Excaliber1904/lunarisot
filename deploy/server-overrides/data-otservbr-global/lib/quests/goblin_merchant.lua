-- LunarisOT (2026-10-04): the Goblin Merchant Quest, Rafzan's six daily tasks in the Venore swamp (TibiaWiki "Goblin
-- Merchant Quest" and its spoiler, CipSoft's Rafzan transcript; design, sources and the choices to confirm:
-- deploy/quests/goblin-merchant.md). Shared by Rafzan (npc/rafzan.lua), the five tools and the marsh stalker counter
-- (scripts/quests/goblin_merchant/*.lua) and the Quest Log (lib/core/quests/catalog/057_goblin_merchant.lua).
-- Each task: state -1 never taken, 1 running, 2 done (report to Rafzan), 3 paid; it can be taken again 20 hours after
-- it was paid (owner 2026-10-04, D-GM1). Nothing happens at the server save.
GoblinMerchant = {}
local GM = GoblinMerchant

GM.STORAGE = Storage.Quest.U9_80.GoblinMerchant
GM.COOLDOWN = 20 * 60 * 60
GM.STATE = { RUNNING = 1, DONE = 2, PAID = 3 }

GM.ITEM = {
	SIGN = 17668,
	SIGN_PLACED = 17680, -- the sign on a cracked stone; decays back to the stone (items.xml, 240 s)
	STONE = 17679,
	CATCHER = 17669,
	GATHERER = 17670, -- empty
	GATHERER_1 = 17672, -- slug slime
	GATHERER_2 = 17673, -- black swamp gas
	GATHERER_3 = 17674, -- a rotworm's fart
	GATHERER_FULL = 17675, -- mouldy cheese: the full one Rafzan takes
	URINE = 17671,
	HAMMER = 17676,
	TRUNK = 17677,
	TRUNK_SMASHED = 17678, -- decays back to the junk trunk (items.xml, 240 s)
	GAS = 17681,
	SLUG_FRESH = 12526, -- a slug's corpse, its first 10 s
	SLUG = 12533, -- then 300 s with the slime
	CHEESE = 3120,
	WATER = 622,
}

-- the rat pond deep in the Venore corym cave (its 60 water squares)
GM.POND = { from = Position(33138, 32090, 10), to = Position(33145, 32098, 10) }

GM.FART_CHANCE = 26 -- percent: TibiaWiki's 3.85 tries on average (D-GM6)
GM.GUARD_CHANCE = 50 -- percent: one hit in two (owner 2026-10-04, D-GM5)
GM.ANGRY_LIFETIME = 10 * 60 * 1000 -- an angry adventurer still alive after this is removed (it has no spawn)

-- CipSoft's and TibiaWiki's lines, copied by script (no line retyped)
GoblinMerchant.T = {
	["Rafzan:55"] = "Me need to get well known all over the swamp. Cheapest prices, best service in whole swamp. Me need you to place some advertisement signs in the swamp. Are you helping poor me?",
	["Rafzan:57"] = "Oh, so thankful me be! So take these three signs and place them on cracked stones you find all over the swamp. There they stay at least for a while before getting stolen or blown away.",
	["Rafzan:59"] = "Me mostly deal with ratmen for old stuff they collected. Nothing to make any profit, nonono. But me need stuff to keep alive. Ratmen are fond of perfume I invented. ...",
	["Rafzan:60"] = "I need you to create more of it. Are you helping poor me?",
	["Rafzan:62"] = "Oh, so thankful me be! Use this container in the correct order on the following: ...",
	["Rafzan:63"] = "First, FRESH snail slime from a slain snail. Any snail you find will do. You will have to wait a little before its corpse will allow you to gather the slime. ...",
	["Rafzan:64"] = "Second, add a sample black swamp gas that can be found in some remote areas of the swamp. ...",
	["Rafzan:65"] = "Third, the fart of a rotworm. Rotworms eat the strangest things and their farts have a special ... odour. Use the container on a living rotworm. With some luck you catch a fart. ...",
	["Rafzan:66"] = "Last, you need to use the container on mouldy cheese, this is what ratmen love most! You might find some in possession of goblins. If you are done, return the container to me.",
	["Rafzan:68"] = "Me little, me weak. Me need strong guys to protect me. Sadly humans love more be adventurers than protecting poor goblin. Me think they think adventuring is more fun and safe. ...",
	["Rafzan:69"] = "Me think when something bad would happen to them, that would teach them. Are you helping poor me?",
	["Rafzan:71"] = "Oh, so thankful me be! Take this bow and secretly shoot them with it. It's only little bow, won't do much harm. Some of them might reconsider becoming me guard.",
	["Rafzan:73"] = "Ratmen always bickering and fighting each other. Keeps them occupied from stealing me stuff and makes them want to buy better stuff from me than the other ratmen have. ...",
	["Rafzan:74"] = "Me need you to ... place some stuff of hostile rat clan in rat cave to make them angry. ...",
	["Rafzan:75"] = "But ratmen are STRONG and DANGEROUS!!! (Not recommended for levels below 35) Better not go alone when you are inexperienced. Are you helping poor me?",
	["Rafzan:77"] = "Oh, so thankful me be! Take bottle of urine, me got it from rival clan, no ask how! Sneak into their pond cave and use this urine on the pond.",
	["Rafzan:79"] = "Ratmen often make deal with poor me. Sad story short, they always make profit, me never. If stuff they buy is destroyed, they have to buy new stuff. I need you to destroy stuff they bought from me. ...",
	["Rafzan:80"] = "But ratmen are STRONG and DANGEROUS!!! (Not recommended for levels below 35) Better not go alone when you are inexperienced. Are you helping poor me?",
	["Rafzan:82"] = "Oh, so thankful me be! Take this hammer and use it on the crates they got from me. Me sure they not yet unpacked it, you find it in some storage area.",
	["Rafzan:84"] = "Mean marsh stalkers are threatening me little shop. They are the woodpeckers of swamp! Constantly hacking at me precious little building. Soon me be ruined. Are you helping poor me?",
	["Rafzan:86"] = "Oh, so thankful me be! You must kill five of this horrible goblin hut gnawers to teach them a lesson! CAN YOU HEAR ME MARSH STALKERS?! SWEET GOBLIN REVENGE IS ON ITS WAY!",
	["TW:bowBreaks"] = "Luckily the makeshift bow breaks as you hit the last adventurer you needed and not earlier!",
	["TW:fiend"] = "You fiend! I will get you, servant of evil!",
	["TW:knee"] = "Arrrgh! Not my knee!",
	["TW:noFart"] = "Darn! It didn't fart!",
	["TW:perfume1"] = "You gather the first part of the rat perfume!",
	["TW:perfume2"] = "You gather the second part of the rat perfume!",
	["TW:perfume3"] = "You gather the third part of the rat perfume!",
	["TW:pond"] = "The keen noses of the ratmen will smell the mark of their rivals!",
	["TW:report"] = "You did not too bad me guess. Though me children will starve, I give you biggest reward, don't tell others. Only you get good reward. You are me best.",
}
local T = GM.T

-- lines written by us where no source has one (D-GM14; deploy/quests/goblin-merchant.md "Lines written by us")
GM.OURS = {
	no = "No? Poor me. Maybe another time, then.",
	notFinished = "Me think you not finished yet. Come back when job is done.",
	resting = "You already helped poor me with this today. Come back tomorrow, me sure there is more to do.",
	slimeNotReady = "The slime is not ready yet. Wait a moment.",
	perfume4 = "You gather the final part of the rat perfume!",
}

-- the six tasks in Rafzan's order (the topic of an open offer is the task's index)
GM.TASKS = {
	{
		name = "Goblin Advertisement", words = { "advertising", "advertisement" },
		key = "Advertising", counter = "AdvertisingSigns", done = "AdvertisingDone", need = 3,
		tool = { GM.ITEM.SIGN, 3 }, exp = 600, gold = 100,
		offer = T["Rafzan:55"], yes = T["Rafzan:57"],
	},
	{
		name = "Rattraction", words = { "perfume" },
		key = "Perfume", done = "PerfumeDone",
		tool = { GM.ITEM.GATHERER, 1 }, exp = 1000, gold = 200,
		offer = { T["Rafzan:59"], T["Rafzan:60"] },
		yes = { T["Rafzan:62"], T["Rafzan:63"], T["Rafzan:64"], T["Rafzan:65"], T["Rafzan:66"] },
	},
	{
		name = "Guardian Angel - Kind Of", words = { "guard", "guards" },
		key = "Guards", counter = "GuardsHit", done = "GuardsDone", need = 3,
		tool = { GM.ITEM.CATCHER, 1 }, exp = 600, gold = 100,
		offer = { T["Rafzan:68"], T["Rafzan:69"] }, yes = T["Rafzan:71"],
	},
	{
		name = "To Piss Off Some Rats", words = { "busy" },
		key = "Busy", done = "BusyDone",
		tool = { GM.ITEM.URINE, 1 }, exp = 1200, gold = 300,
		offer = { T["Rafzan:73"], T["Rafzan:74"], T["Rafzan:75"] }, yes = T["Rafzan:77"],
	},
	{
		name = "Business Opportunities", words = { "destroy", "destroyed" },
		key = "Destroy", counter = "DestroyTrunks", done = "DestroyDone", need = 3,
		tool = { GM.ITEM.HAMMER, 1 }, exp = 1200, gold = 300,
		offer = { T["Rafzan:79"], T["Rafzan:80"] }, yes = T["Rafzan:82"],
	},
	{
		name = "Hungry Birds", words = { "kill", "killing" },
		key = "Kill", counter = "KillCount", done = "KillDone", need = 5,
		exp = 600, gold = 100,
		offer = T["Rafzan:84"], yes = T["Rafzan:86"],
	},
}
GM.TASK = {} -- by key
for index, task in ipairs(GM.TASKS) do
	task.index = index
	GM.TASK[task.key] = task
end

-- ------------------------------------------------------------------------------------------------- the state

function GM.state(player, task)
	return player:getStorageValue(GM.STORAGE[task.key])
end

function GM.count(player, task)
	return task.counter and math.max(0, player:getStorageValue(GM.STORAGE[task.counter])) or 0
end

--- Seconds since the task was last paid (nil: never paid).
function GM.sincePaid(player, task)
	local paid = player:getStorageValue(GM.STORAGE[task.done])
	if paid <= 0 then
		return nil
	end
	return os.time() - paid
end

--- Never taken, or paid at least 20 hours ago (a running task never expires: D-GM19).
function GM.canTake(player, task)
	local state = GM.state(player, task)
	if state <= 0 then
		return true
	end
	if state ~= GM.STATE.PAID then
		return false
	end
	local since = GM.sincePaid(player, task)
	return since == nil or since >= GM.COOLDOWN
end

--- The Quest Log shows a counter: set the state again with the same value (as AncientFeud.refresh).
function GM.refresh(player, task)
	local state = GM.state(player, task)
	if state > 0 then
		player:setStorageValue(GM.STORAGE[task.key], state)
	end
end

local function setState(player, task, state)
	player:setStorageValue(GM.STORAGE[task.key], state)
end

--- One more sign, hit, trunk or kill; the last one finishes the task. Returns the new count.
local function addCount(player, task)
	local count = GM.count(player, task) + 1
	player:setStorageValue(GM.STORAGE[task.counter], count)
	if count >= task.need then
		setState(player, task, GM.STATE.DONE)
	else
		GM.refresh(player, task)
	end
	return count
end

--- The task one of whose words the message holds (Rafzan's order), or nil.
function GM.taskForMessage(message)
	for _, task in ipairs(GM.TASKS) do
		for _, word in ipairs(task.words) do
			if MsgContains(message, word) then
				return task
			end
		end
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------- Rafzan

function GM.accept(player, task)
	if task.tool then
		-- every accept gives the tool (TibiaWiki; D-GM11); it falls at the player's feet when it does not fit
		player:addItem(task.tool[1], task.tool[2])
	end
	if task.counter then
		player:setStorageValue(GM.STORAGE[task.counter], 0)
	end
	if player:getStorageValue(GM.STORAGE.Questline) ~= 1 then
		player:setStorageValue(GM.STORAGE.Questline, 1)
	end
	setState(player, task, GM.STATE.RUNNING)
end

--- Rafzan's reward (D-GM2): fixed experience (no stage), gold, one step towards Task Manager (500 tasks, D-GM3).
function GM.pay(player, task)
	if task.key == "Perfume" then
		player:removeItem(GM.ITEM.GATHERER_FULL, 1)
	end
	player:addExperience(task.exp, true)
	player:addMoney(task.gold)
	player:setStorageValue(GM.STORAGE[task.done], os.time())
	setState(player, task, GM.STATE.PAID)
	player:addAchievementProgress("Task Manager", 500)
end

--- Whether Rafzan pays for the task now (Perfume: a full gatherer carried while the task runs).
function GM.canReport(player, task)
	local state = GM.state(player, task)
	if task.key == "Perfume" then
		return (state == GM.STATE.RUNNING or state == GM.STATE.DONE) and player:getItemCount(GM.ITEM.GATHERER_FULL) > 0
	end
	return state == GM.STATE.DONE
end

--- An open offer is dropped by anything but its answer or another task's word (the NPC's other keywords then answer
--- as usual). Called from Rafzan's CALLBACK_ON_SAY.
function GM.dropQuestion(npcHandler, player, message)
	local topic = npcHandler:getTopic(player:getId())
	if topic >= 1 and topic <= #GM.TASKS and not MsgContains(message, "yes") and not MsgContains(message, "no") and not GM.taskForMessage(message) then
		npcHandler:setTopic(player:getId(), 0)
	end
end

--- Rafzan's quest talk (CALLBACK_MESSAGE_DEFAULT, after his N3 keywords): the six task words, "yes" and "no" to an
--- offer. Returns true when it answered.
function GM.onRafzan(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId)
	local offered = topic >= 1 and topic <= #GM.TASKS and GM.TASKS[topic] or nil
	if offered and MsgContains(message, "yes") then
		npcHandler:setTopic(playerId, 0)
		if GM.canTake(player, offered) then
			GM.accept(player, offered)
			npcHandler:say(offered.yes, npc, creature)
		end
		return true
	end
	if offered and MsgContains(message, "no") then
		npcHandler:setTopic(playerId, 0)
		npcHandler:say(GM.OURS.no, npc, creature)
		return true
	end
	local task = GM.taskForMessage(message)
	if not task then
		return false -- "yes" with no open offer: no answer (D-GM21)
	end
	npcHandler:setTopic(playerId, 0)
	if GM.canReport(player, task) then
		GM.pay(player, task)
		npcHandler:say(T["TW:report"], npc, creature)
	elseif GM.state(player, task) == GM.STATE.RUNNING or GM.state(player, task) == GM.STATE.DONE then
		npcHandler:say(GM.OURS.notFinished, npc, creature)
	elseif GM.canTake(player, task) then
		npcHandler:say(task.offer, npc, creature)
		npcHandler:setTopic(playerId, task.index)
	else
		npcHandler:say(GM.OURS.resting, npc, creature)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the tools

local function isItem(thing, id)
	return thing and thing.isItem and thing:isItem() and thing:getId() == id
end

local function monsterNamed(thing, name)
	local monster = thing and thing.isMonster and thing:isMonster() and Monster(thing:getId())
	return monster and not monster:getMaster() and monster:getName():lower() == name and monster or nil
end

local function running(player, task)
	return GM.state(player, task) == GM.STATE.RUNNING and (not task.counter or GM.count(player, task) < task.need)
end

--- An advertisement sign on a cracked stone (Advertisement running): the sign stays on the stone for a while.
function GM.onSign(player, item, target)
	local task = GM.TASK.Advertising
	if not isItem(target, GM.ITEM.STONE) or not running(player, task) then
		return false
	end
	target:transform(GM.ITEM.SIGN_PLACED)
	target:decay()
	item:remove(1)
	addCount(player, task)
	return true
end

local function removeAngry(creatureId)
	local monster = Monster(creatureId)
	if monster then
		monster:getPosition():sendMagicEffect(CONST_ME_POFF)
		monster:remove()
	end
end

--- The guardcatcher on an adventurer (Guards running): one time in two the adventurer gives up, else it turns angry.
function GM.onCatcher(player, item, target)
	local task = GM.TASK.Guards
	local adventurer = monsterNamed(target, "adventurer")
	if not adventurer or not running(player, task) then
		return false
	end
	local pos = adventurer:getPosition()
	player:getPosition():sendDistanceEffect(pos, CONST_ANI_ARROW)
	if math.random(100) <= GM.GUARD_CHANCE then
		adventurer:say(T["TW:knee"], TALKTYPE_MONSTER_SAY)
		adventurer:remove()
		if addCount(player, task) >= task.need then
			item:remove(1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:bowBreaks"])
		end
		return true
	end
	adventurer:remove()
	local angry = Game.createMonster("Angry Adventurer", pos, false, true)
	if angry then
		angry:say(T["TW:fiend"], TALKTYPE_MONSTER_SAY)
		addEvent(removeAngry, GM.ANGRY_LIFETIME, angry:getId())
	end
	return true
end

--- The perfume gatherer, step by step (with or without the task, D-GM7): slug slime, black swamp gas, a rotworm's
--- fart, mouldy cheese. The full one finishes a running Perfume task.
function GM.onGatherer(player, item, target)
	local id = item:getId()
	local task = GM.TASK.Perfume
	local function step(newId, text)
		item:transform(newId)
		if newId == GM.ITEM.GATHERER_FULL and GM.state(player, task) == GM.STATE.RUNNING then
			setState(player, task, GM.STATE.DONE)
		else
			GM.refresh(player, task)
		end
		-- after the state: the engine's "Your questlog has been updated." would replace it on the screen
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
		return true
	end
	if id == GM.ITEM.GATHERER then
		if isItem(target, GM.ITEM.SLUG) then
			return step(GM.ITEM.GATHERER_1, T["TW:perfume1"])
		elseif isItem(target, GM.ITEM.SLUG_FRESH) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, GM.OURS.slimeNotReady)
			return true
		end
	elseif id == GM.ITEM.GATHERER_1 then
		if isItem(target, GM.ITEM.GAS) then
			return step(GM.ITEM.GATHERER_2, T["TW:perfume2"])
		end
	elseif id == GM.ITEM.GATHERER_2 then
		if monsterNamed(target, "rotworm") then
			if math.random(100) <= GM.FART_CHANCE then
				return step(GM.ITEM.GATHERER_3, T["TW:perfume3"])
			end
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:noFart"])
			return true
		end
	elseif id == GM.ITEM.GATHERER_3 then
		if isItem(target, GM.ITEM.CHEESE) then
			target:remove(1)
			return step(GM.ITEM.GATHERER_FULL, GM.OURS.perfume4)
		end
	end
	return false
end

local function inPond(pos)
	return pos and pos.z == GM.POND.from.z and pos.x >= GM.POND.from.x and pos.x <= GM.POND.to.x and pos.y >= GM.POND.from.y and pos.y <= GM.POND.to.y
end

--- The bottle of rat urine on the rat pond (Busy running), from the shore.
function GM.onUrine(player, item, target, toPosition)
	local task = GM.TASK.Busy
	if not isItem(target, GM.ITEM.WATER) or not inPond(toPosition) or not running(player, task) then
		return false
	end
	item:remove(1)
	toPosition:sendMagicEffect(CONST_ME_WATERSPLASH)
	setState(player, task, GM.STATE.DONE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:pond"]) -- after the state (the questlog message)
	return true
end

--- The trunkhammer on a junk trunk (Destroy running); the hammer is gone after the third.
function GM.onHammer(player, item, target, toPosition)
	local task = GM.TASK.Destroy
	if not isItem(target, GM.ITEM.TRUNK) or not running(player, task) then
		return false
	end
	target:transform(GM.ITEM.TRUNK_SMASHED)
	target:decay()
	toPosition:sendMagicEffect(CONST_ME_BLOCKHIT)
	if addCount(player, task) >= task.need then
		item:remove(1)
	end
	return true
end

--- A marsh stalker died: each player the Moon Hunts rule credits (Kill running) counts it (D-GM4).
function GM.onKill(monster)
	if monster:getMaster() or (monster.soulPit and monster:soulPit()) then
		return
	end
	if not MoonHunts or not MoonHunts.creditedPlayers then
		return
	end
	local task = GM.TASK.Kill
	for _, player in ipairs(MoonHunts.creditedPlayers(monster)) do
		if running(player, task) then
			addCount(player, task)
		end
	end
end

-- ------------------------------------------------------------------------------------------------- Quest Log

--- "You can do it again in about N hours." (rounded up), the same wording as the Venore Daily Tasks.
function GM.timeLeftText(seconds)
	if seconds <= 0 then
		return "You can do it again. Ask Rafzan."
	end
	if seconds < 3600 then
		return "You can do it again in less than an hour."
	end
	local hours = math.ceil(seconds / 3600)
	return string.format("You can do it again in about %d hour%s.", hours, hours == 1 and "" or "s")
end

local RUNNING_LOG = {
	Advertising = "Rafzan wants his advertisement signs on cracked stones in the swamp around Venore. Use a sign on a cracked stone.",
	Perfume = "Fill Rafzan's perfume gatherer in this order: slime from a slain slug (wait a moment after the kill), black swamp gas from the swamp, the fart of a living rotworm (it may take a few tries) and mouldy cheese. Then bring the full gatherer to Rafzan.",
	Guards = "Use Rafzan's guardcatcher on adventurers in the swamp. Some of them get angry and attack you.",
	Busy = "Use the bottle of rat urine on the pond deep in the corym cave north-east of Rafzan's shop: go east, down the hole and far east. You can use it from the shore.",
	Destroy = "Smash three junk trunks in the corym cave north-east of Rafzan's shop with the trunkhammer.",
	Kill = "Kill five marsh stalkers.",
}
local COUNT_LOG = { Advertising = "Signs placed", Guards = "Hits", Destroy = "Smashed", Kill = "Killed" }
local LOST_LOG = {
	Advertising = "Lost the signs? Rafzan sells more.",
	Perfume = "Lost the gatherer? Rafzan sells another.",
	Guards = "Lost the guardcatcher? Rafzan sells another.",
	Busy = "Lost the bottle? Rafzan sells another.",
	Destroy = "Lost the hammer? Rafzan sells another.",
}

local function perfumeNext(player)
	if player:getItemCount(GM.ITEM.GATHERER_FULL) > 0 then
		return "Your gatherer is full. Bring it to Rafzan."
	elseif player:getItemCount(GM.ITEM.GATHERER_3) > 0 then
		return "Next: mouldy cheese."
	elseif player:getItemCount(GM.ITEM.GATHERER_2) > 0 then
		return "Next: a rotworm's fart."
	elseif player:getItemCount(GM.ITEM.GATHERER_1) > 0 then
		return "Next: black swamp gas."
	end
	return "Next: slug slime."
end

--- The Quest Log text of mission `n` (lib/core/quests/catalog/057_goblin_merchant.lua).
function GM.questLog(player, n)
	local task = GM.TASKS[n]
	local state = GM.state(player, task)
	if state == GM.STATE.DONE then
		return "Done. Tell Rafzan in his shop east of Venore."
	elseif state == GM.STATE.PAID then
		return "Rafzan paid you.\n\n" .. GM.timeLeftText(GM.COOLDOWN - (GM.sincePaid(player, task) or GM.COOLDOWN))
	end
	local parts = { RUNNING_LOG[task.key] }
	if task.key == "Perfume" then
		parts[#parts + 1] = perfumeNext(player)
	elseif COUNT_LOG[task.key] then
		parts[#parts + 1] = string.format("%s: %d of %d.", COUNT_LOG[task.key], GM.count(player, task), task.need)
	end
	if LOST_LOG[task.key] then
		parts[#parts + 1] = LOST_LOG[task.key]
	end
	return table.concat(parts, "\n\n")
end
