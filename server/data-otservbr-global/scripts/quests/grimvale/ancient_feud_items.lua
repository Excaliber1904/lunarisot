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
-- LunarisOT (P0-F, 2026-10-08): the same net on the water, a scorpion or a bat is the Kilmaresh Quest's (the animals
-- Alyxo petrifies: lib/quests/kilmaresh_boards.lua); an item has one Action, so this one hands those over.
local net = Action()

function net.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.isCreature or not target:isCreature() or not target:isMonster() then
		return Kilmaresh.Boards.onNet(player, item, target, toPosition)
	end
	if target:getName():lower() ~= "cave rat" then
		return Kilmaresh.Boards.onNet(player, item, target, toPosition)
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

-- The bone shrine: the stones with the skull at the dragon skeleton in the Hyaena Lairs.
local function isShrine(target, toPosition)
	local s = AF.SHRINE
	if not target or not target.itemid or not toPosition or toPosition.z ~= s.from.z then
		return false
	end
	if toPosition.x < s.from.x or toPosition.x > s.to.x or toPosition.y < s.from.y or toPosition.y > s.to.y then
		return false
	end
	return table.contains(s.items, target.itemid)
end

-- Rhargu's torch does not burn it (TibiaWiki's screenshot); Domizian knows what to do.
local torch = Action()

function torch.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not isShrine(target, toPosition) then
		return false
	end
	toPosition:sendMagicEffect(CONST_ME_POFF)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.SHRINE_FAILS)
	if AF.stage(player) == AF.STAGE.TORCH then
		AF.setStage(player, AF.STAGE.TORCH_FAILED)
	end
	return true
end

torch:id(AF.ITEM.TORCH)
torch:register()

-- The blessed (sparkling) torch burns it down; the torch stays with the player (a reward, TibiaWiki).
local sparkling = Action()

function sparkling.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not isShrine(target, toPosition) or AF.stage(player) < AF.STAGE.RITUAL then
		return false
	end
	toPosition:sendMagicEffect(CONST_ME_HITBYFIRE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.SHRINE_BURNS)
	if AF.stage(player) == AF.STAGE.RITUAL then
		AF.setStage(player, AF.STAGE.SHRINE_BURNT)
	end
	return true
end

sparkling:id(AF.ITEM.SPARKLING_TORCH)
sparkling:register()

-- A cleaver or a small axe chops a lion's mane flower (TibiaWiki; the kitchen knife and the secret agent tools in
-- onUseKitchenKnife, the obsidian knife in skinning.lua).
local chop = Action()

function chop.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return AF.chopFlower(player, target, toPosition)
end

chop:id(3471, 3462)
chop:register()

-- The chopped petals sprinkled into the torch's flame bless it, but only on the mosaic square in front of the book altar
-- in the sanctum; anywhere else they are lost (TibiaWiki).
local petals = Action()

function petals.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target.itemid or target.itemid ~= AF.ITEM.TORCH then
		return false
	end
	item:remove(1)
	if player:getPosition() == AF.POS.altar then
		target:transform(AF.ITEM.SPARKLING_TORCH)
		player:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.SPRINKLE)
	else
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, AF.MSG.WRONG_PLACE)
	end
	return true
end

petals:id(AF.ITEM.PETALS)
petals:register()

-- Rhargu's reward, the cask with a goblin zombie: used, it comes alive for a moment (TibiaWiki: "Cask (Takable,
-- Active)"; items.xml turns 34078 back into 33948 after 3 seconds).
local goblinCask = Action()

function goblinCask.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	item:transform(AF.ITEM.GOBLIN_CASK_ACTIVE)
	item:decay()
	return true
end

goblinCask:id(AF.ITEM.GOBLIN_CASK)
goblinCask:register()
