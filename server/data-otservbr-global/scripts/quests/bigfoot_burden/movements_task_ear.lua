-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the eight lines are CipSoft's (BigfootsBurdenLines.gnomedix.examination,
-- TibiaWiki's spoiler, its server log: "Gnomedix: ..."); the effects are OTServBR's
local effects = { CONST_ME_LOSEENERGY, nil, CONST_ME_POFF, nil, nil, CONST_ME_STUN, nil, CONST_ME_BLOCKHIT }
local messages = {}
for i, text in ipairs(BigfootsBurdenLines.gnomedix.examination) do
	messages[i] = { "Gnomedix: " .. text, effects[i] }
end

-- LunarisOT (P0-H1): each step onto the platform starts one examination (`runs[cid]`): a step off and back on used to
-- leave the first run's timers going beside the new one's, and a line came twice
local runs = {}

local function sendTextMessages(cid, index, run)
	local player = Player(cid)
	if not player then
		runs[cid] = nil
		return true
	end

	if runs[cid] ~= run or index ~= player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.GnomedixMsg) then
		return false
	end

	if player:getPosition() ~= Position({ x = 32767, y = 31771, z = 10 }) then
		return false
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, messages[index][1])
	if messages[index][2] then
		player:getPosition():sendMagicEffect(messages[index][2])
	end
	player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.GnomedixMsg, player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.GnomedixMsg) + 1)
	if index == 8 then
		runs[cid] = nil
		Game.createMonster("Strange Slime", Position(32767, 31772, 10))
		player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.QuestLine, 11)
	end
end

local taskEar = MoveEvent()
function taskEar.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.QuestLine) ~= 10 then
		return true
	end
	player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.GnomedixMsg, 1)
	position:sendMagicEffect(CONST_ME_LOSEENERGY)

	local cid = player:getId()
	local run = (runs[cid] or 0) + 1
	runs[cid] = run
	for i = 1, #messages do
		addEvent(sendTextMessages, (i - 1) * 4000, cid, i, run)
	end
	return true
end

taskEar:position({ x = 32767, y = 31771, z = 10 })
taskEar:register()
