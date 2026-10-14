-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the spore gatherer as TibiaWiki's spoiler tells it: "Use Puffball Mushrooms
-- to make coloured spores appear ... If you use your kit on the wrong colour spore you will ruin it and need to start over
-- ... The game only cares that you have the complete spore package ... you can collect spores 5-6 times per mushroom.
-- This makes bulk gathering very efficient. The spore gatherers do not expire". Progress lives in the gatherer itself
-- (its stage), so several are filled in bulk; Gnomeral's report takes a complete one (BigfootsBurden.finishTask).
-- OTServBR counted one per-player storage across any gatherers (four kits on red spores finished the task), stopped at
-- four, and "ruined" the collection on any target that was no spores (the floor, a wall).
local STAGES = {
	[15817] = { spores = 15705, next = 15818 }, -- red
	[15818] = { spores = 15706, next = 15819 }, -- green
	[15819] = { spores = 15707, next = 15820 }, -- blue
	[15820] = { spores = 15708, next = 15821 }, -- yellow: complete
}
local SPORES = { [15705] = true, [15706] = true, [15707] = true, [15708] = true }

local bigfootSpores = Action()
function bigfootSpores.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local stage = STAGES[item.itemid]
	if not stage or type(target) ~= "userdata" or not target:isItem() or not SPORES[target.itemid] then
		return false
	end

	if target.itemid ~= stage.spores then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have gathered the wrong spores. You ruined your collection.")
		item:transform(15817)
		toPosition:sendMagicEffect(CONST_ME_POFF)
		return true
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have gathered the correct spores.")
	item:transform(stage.next)
	toPosition:sendMagicEffect(CONST_ME_GREEN_RINGS)
	return true
end

bigfootSpores:id(15817, 15818, 15819, 15820)
bigfootSpores:register()
