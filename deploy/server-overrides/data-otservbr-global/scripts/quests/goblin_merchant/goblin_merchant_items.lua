-- LunarisOT (2026-10-04): the Goblin Merchant Quest's five tools (data-otservbr-global/lib/quests/goblin_merchant.lua,
-- deploy/quests/goblin-merchant.md). Each returns the lib's answer; false = the engine's "You cannot use this object.".
local GM = GoblinMerchant

local sign = Action()

function sign.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return GM.onSign(player, item, target)
end

sign:id(GM.ITEM.SIGN)
sign:register()

-- used from a distance, like a bow
local catcher = Action()

function catcher.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return GM.onCatcher(player, item, target)
end

catcher:id(GM.ITEM.CATCHER)
catcher:allowFarUse(true)
catcher:register()

local gatherer = Action()

function gatherer.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return GM.onGatherer(player, item, target)
end

gatherer:id(GM.ITEM.GATHERER, GM.ITEM.GATHERER_1, GM.ITEM.GATHERER_2, GM.ITEM.GATHERER_3)
gatherer:register()

-- used on the pond from its shore, like a fishing rod
local urine = Action()

function urine.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return GM.onUrine(player, item, target, toPosition)
end

urine:id(GM.ITEM.URINE)
urine:allowFarUse(true)
urine:register()

local hammer = Action()

function hammer.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return GM.onHammer(player, item, target, toPosition)
end

hammer:id(GM.ITEM.HAMMER)
hammer:register()
