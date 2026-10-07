local function sendSleepEffect(position)
	position:sendMagicEffect(CONST_ME_SLEEP)
end

-- LunarisOT (P0-D): the horn is filled only at the mead bucket behind Sven, and the full horn knocks out only the sleeping
-- bear it is used on (TibiaWiki "Barbarian Test Quest/Spoiler", "Mead Horn (Empty)": "You can only fill it with mead from
-- the bucket near Sven"). Both worked from anywhere: the script looked at the bucket's and the bear's squares, not at what
-- the horn was used on.
local MEAD_BUCKET = 7142
local SLEEPING_BEAR, UNCONSCIOUS_BEAR = 7174, 7175

local barbarianHorn = Action()

function barbarianHorn.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- a plain Use (the bears and the mammoth are not multi-use) passes a plain table as the target, not an item
	local targetId = 0
	if type(target) == "userdata" and target:isItem() then
		targetId = target:getId()
	end
	if item.itemid == 7140 then
		if targetId == MEAD_BUCKET then
			player:say("You fill your horn with ale.", TALKTYPE_MONSTER_SAY)
			item:transform(7141)
			toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
		end
	elseif item.itemid == 7141 then
		if targetId == SLEEPING_BEAR then
			player:say("The bear is now unconscious.", TALKTYPE_MONSTER_SAY)
			target:transform(UNCONSCIOUS_BEAR) -- it wakes up by itself (items.xml: 7175 decays to 7174 after 5 s)
			toPosition:sendMagicEffect(CONST_ME_STUN)
		end
	elseif item.itemid == UNCONSCIOUS_BEAR then
		if player:getStorageValue(Storage.Quest.U8_0.BarbarianTest.Questline) == 4 then
			player:say("You hug the unconcious bear.", TALKTYPE_MONSTER_SAY)
			player:setStorageValue(Storage.Quest.U8_0.BarbarianTest.Questline, 5)
			player:setStorageValue(Storage.Quest.U8_0.BarbarianTest.Mission02, 2) -- Questlog Barbarian Test Quest Barbarian Test 2: The Bear Hugging
			player:addAchievement("Bearhugger")
			item:transform(SLEEPING_BEAR)
			toPosition:sendMagicEffect(CONST_ME_SLEEP)
		else
			player:say("You don't feel like hugging an unconcious bear.", TALKTYPE_MONSTER_SAY)
		end
	elseif item.itemid == SLEEPING_BEAR then
		player:say("Grr.", TALKTYPE_MONSTER_SAY)
		player:say("The bear is not amused by the disturbance.", TALKTYPE_MONSTER_SAY)
		doAreaCombatHealth(player, COMBAT_PHYSICALDAMAGE, player:getPosition(), 0, -10, -30, CONST_ME_POFF)
	elseif item.itemid == 7176 then
		if player:getStorageValue(Storage.Quest.U8_0.BarbarianTest.Questline) == 6 then
			if player:getCondition(CONDITION_DRUNK) then
				player:say("You hustle the mammoth. What a fun. *hicks*.", TALKTYPE_MONSTER_SAY)
				player:setStorageValue(Storage.Quest.U8_0.BarbarianTest.Questline, 7)
				player:setStorageValue(Storage.Quest.U8_0.BarbarianTest.Mission03, 2) -- Questlog Barbarian Test Quest Barbarian Test 3: The Mammoth Pushing
				item:transform(7177)
				item:decay()
				addEvent(sendSleepEffect, 60 * 1000, toPosition)
				toPosition:sendMagicEffect(CONST_ME_SLEEP)
			else
				player:say("You are not drunk enought to hustle a mammoth.", TALKTYPE_MONSTER_SAY)
			end
		end
	end
	return true
end

barbarianHorn:id(7140, 7141, 7174, 7175, 7176)
barbarianHorn:register()
