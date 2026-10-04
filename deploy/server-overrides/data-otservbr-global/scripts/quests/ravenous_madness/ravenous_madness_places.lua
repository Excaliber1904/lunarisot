-- LunarisOT (2026-10): Ravenous Madness in the Thais Wolf Den (data-otservbr-global/lib/quests/ravenous_madness.lua,
-- deploy/quests/ravenous-madness.md): the remains of Scholar Thimos, the four vocation gates and the two brass-shod
-- chests by position (squares nobody can stand on; the same items stand elsewhere on the map, untouched), the four piles
-- of bones by the action id set at startup (their squares are walkable). Canary looks a position action up before an
-- item's id action, so the two horizontal vocation gates are ours while the den gate (the same item) keeps the quest
-- door. A position action fires for any item used on its square: each checks the item first. Never pass an item id to
-- :position (it would create the item).
local RM = RavenousMadness

local places = {}
places[#places + 1] = {
	pos = RM.POS.remains,
	itemId = RM.ITEM.REMAINS,
	use = function(player)
		return RM.onRemains(player)
	end,
}
for _, gate in ipairs(RM.GATES) do
	places[#places + 1] = {
		pos = gate.pos,
		itemId = gate.itemId,
		use = function(player)
			return RM.onGate(player, gate)
		end,
	}
end
places[#places + 1] = {
	pos = RM.POS.chestUpper,
	itemId = RM.ITEM.CHEST_UPPER,
	use = function(player)
		return RM.onChest(player, RM.STORAGE.ChestUpper)
	end,
}
places[#places + 1] = {
	pos = RM.POS.chestLower,
	itemId = RM.ITEM.CHEST_LOWER,
	use = function(player)
		return RM.onChest(player, RM.STORAGE.ChestLower)
	end,
}

local byPos = {}
local action = Action()

function action.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local pos = item:getPosition()
	local place = byPos[string.format("%d,%d,%d", pos.x, pos.y, pos.z)]
	if not place or item.itemid ~= place.itemId then
		return false
	end
	return place.use(player)
end

for _, place in ipairs(places) do
	byPos[string.format("%d,%d,%d", place.pos.x, place.pos.y, place.pos.z)] = place
	action:position(place.pos)
end
action:register()

-- the piles of bones (action id from RM.startup)
local bonesAction = Action()

function bonesAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local bones = item.itemid == RM.ITEM.BONES and RM.bonesAt(item:getPosition())
	if not bones then
		return false
	end
	return RM.onBones(player, bones)
end

bonesAction:aid(RM.AID.BONES)
bonesAction:register()

local startup = GlobalEvent("RavenousMadnessStartup")

function startup.onStartup()
	RM.startup()
	return true
end

startup:register()
