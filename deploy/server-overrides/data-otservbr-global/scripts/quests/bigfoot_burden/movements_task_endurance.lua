-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the endurance hallway as TibiaWiki's spoiler tells it: "tiles that
-- teleport you back a few tiles. These tiles will only do so 20 times before they finally let you through (at the 10th
-- time you will see <gasp>). At the very end there are tiles that are incredibly slow to run on." OTServBR pushed back
-- at random (3 steps in 5, on every one of the 105 squares) and said "<gasp>" at random. Now: each run counts its
-- push-backs (BigfootsBurden.ENDURANCE_PUSHES, set to 0 at the entrance); the first 20 steps onto the hallway's squares
-- (aid 7816) push back to the square before, the 10th with "<gasp>". A push's own arrival square does not push again (the
-- engine refuses a teleport made inside a teleport's step-in). The slow tiles need no script: the map's crystal glass
-- floor 16174 beside the hallway's last rows has CipSoft's ground speed 850 (the hallway's 15472: 100), which the engine
-- applies to whoever walks it. OTServBR's paralyze condition here was never used.
local pushing = {}

local taskEndurance = MoveEvent()

function taskEndurance.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local BB = BigfootsBurden
	if item.actionid == 7816 then
		local playerId = player:getId()
		if pushing[playerId] then
			return true
		end
		local pushes = math.max(0, player:getStorageValue(BB.ENDURANCE_PUSHES))
		if pushes < BB.ENDURANCE_PUSH_COUNT then
			pushes = pushes + 1
			player:setStorageValue(BB.ENDURANCE_PUSHES, pushes)
			if pushes == BB.ENDURANCE_GASP_AT then
				fromPosition:sendMagicEffect(CONST_ME_STUN)
				player:say("<gasp>", TALKTYPE_MONSTER_SAY)
			end
			pushing[playerId] = true
			player:teleportTo(fromPosition)
			pushing[playerId] = nil
		end
	elseif item.actionid == 7817 then --finish of the test
		-- (only the test's own step: a recruit with a rank there, brought by a GM, keeps it)
		if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.QuestLine) == 17 then
			player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.QuestLine, 18)
		end
		player:teleportTo(Position(32760, 31811, 10))
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	elseif item.actionid == 7818 then -- entrance to the test
		if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.QuestLine) == 17 then
			player:setStorageValue(BB.ENDURANCE_PUSHES, 0)
			player:teleportTo(Position(32759, 31812, 11))
			player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		else
			local backPos = Position(32760, 31811, 10)
			player:teleportTo(backPos)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Luckily you do not have to take the endurance at this time.")
			backPos:sendMagicEffect(CONST_ME_TELEPORT)
		end
	end
	return true
end

taskEndurance:type("stepin")
taskEndurance:aid(7816, 7817, 7818)
taskEndurance:register()
