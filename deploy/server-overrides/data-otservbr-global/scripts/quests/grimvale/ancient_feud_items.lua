-- LunarisOT (2026-10-02): An Ancient Feud's items (data-otservbr-global/lib/quests/ancient_feud.lua,
-- deploy/LION-SANCTUM-DESIGN.md). TibiaWiki BR: everything but the cask can be prepared before Rhargu asks.
local AF = AncientFeud

local function effectAt(player, position, effect)
	if not position or position.x == CONTAINER_POSITION then
		position = player:getPosition()
	end
	position:sendMagicEffect(effect)
end

-- A net used on a cave rat catches it one time in five (TibiaWiki); a summoned one too. Said by the player
-- (TibiaWiki's screenshots: "You have caught a cave rat." / "The rat slips through the net's holes and escapes.").
local net = Action()

function net.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.isCreature or not target:isCreature() or not target:isMonster() then
		return false
	end
	if target:getName():lower() ~= "cave rat" then
		return false
	end
	if math.random(100) <= AF.NET_CHANCE then
		local pos = target:getPosition()
		target:remove()
		pos:sendMagicEffect(CONST_ME_POFF)
		player:addItem(AF.ITEM.CAVE_RAT, 1)
		player:say(AF.MSG.CAUGHT, TALKTYPE_MONSTER_SAY)
	else
		player:say(AF.MSG.ESCAPED, TALKTYPE_MONSTER_SAY)
	end
	return true
end

net:id(AF.ITEM.NET)
net:register()

-- Salt used on a caught cave rat salts it.
local salt = Action()

function salt.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.itemid or target.itemid ~= AF.ITEM.CAVE_RAT then
		return false
	end
	item:remove(1)
	target:transform(AF.ITEM.SALTED_RAT)
	effectAt(player, toPosition, CONST_ME_MAGIC_GREEN)
	return true
end

salt:id(AF.ITEM.SALT)
salt:register()

-- A salted cave rat used on Rhargu's cask goes in: empty -> one -> ... -> five, "full to the brim" (items.xml).
local caskStep = {}
for i, id in ipairs(AF.CASK) do
	caskStep[id] = i
end

local saltedRat = Action()

function saltedRat.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local step = target and target.itemid and caskStep[target.itemid]
	if not step or step >= #AF.CASK then
		return false
	end
	item:remove(1)
	target:transform(AF.CASK[step + 1])
	effectAt(player, toPosition, CONST_ME_MAGIC_GREEN)
	return true
end

saltedRat:id(AF.ITEM.SALTED_RAT)
saltedRat:register()

-- A hydra egg used on a campfire with a pot (the one in the Hyaena Lairs) or an oven is hard-boiled (TibiaWiki EN/BR).
local egg = Action()

function egg.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.itemid then
		return false
	end
	if target.itemid ~= AF.ITEM.POT_CAMPFIRE and ItemType(target.itemid):getName() ~= "oven" then
		return false
	end
	item:remove(1)
	player:addItem(AF.ITEM.BOILED_EGG, 1)
	effectAt(player, toPosition, CONST_ME_HITBYFIRE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.BOIL)
	return true
end

egg:id(AF.ITEM.HYDRA_EGG)
egg:register()
