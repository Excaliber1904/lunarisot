-- LunarisOT (engine chat J, 2026-10-05): the 21st Bestiary class, Inkborn (15.10, in 15.11): the engine's BestiaryType_t 21,
-- which Canary v3.6.1 gives no Lua name. The creatures CipSoft moved there use it in their monster files.
BESTY_RACE_INKBORN = BESTY_RACE_INKBORN or 21

if not monsterStorage then
	monsterStorage = { [0] = { [0] = 0 } }
end

function Monster.getStorageValue(self, key)
	if not self:isMonster() then
		return -1
	end
	local ret = -1
	for id, pid in pairs(monsterStorage) do
		if id == self:getId() then
			for key1, value in pairs(pid) do
				if key1 == key then
					ret = value
					break
				end
			end
		end
	end
	return ret
end

function Monster.setStorageValue(self, key, value)
	if not self:isMonster() then
		return false
	end
	if not monsterStorage[self:getId()] then
		monsterStorage[self:getId()] = {}
	end
	if not monsterStorage[self:getId()][key] then
		monsterStorage[self:getId()][key] = value
	else
		monsterStorage[self:getId()][key] = value
	end
	return true
end

function Monster.getStorage(self, key)
	return self:getStorageValue(key)
end

function Monster.setStorage(self, key, value)
	return self:setStorageValue(key, value)
end

if not hpCompartilhada then
	hpCompartilhada = { [0] = { hp = 0, monsters = {} } }
end

function Monster.beginSharedLife(self, hpid)
	if not self:isMonster() then
		return false
	end
	if not hpCompartilhada[hpid] then
		-- LunarisOT: the pool starts at the first creature's health, not its maximum: the Sandking's copies start at half
		-- (creaturescripts_sandking.lua), and their first hit set them all back near full (lesson L32's sweep)
		hpCompartilhada[hpid] = { hp = self:getHealth(), monsters = {} }
	end
	table.insert(hpCompartilhada[hpid].monsters, self:getId())
	self:setStorageValue("shared_storage", hpid)
end

function Monster.inSharedLife(self)
	if not self:isMonster() then
		return false
	end
	local storage = self:getStorageValue("shared_storage")
	if storage < 1 then
		return false
	end
	for id, pid in pairs(hpCompartilhada) do
		if storage == id then
			for _id, mid in pairs(pid.monsters) do
				local mtemp = Monster(mid)
				if mtemp and mtemp:getId() == self:getId() then
					return true
				end
			end
		end
	end
	return false
end

function updateMonstersSharedLife(hpid, amount, orign, _type, kill)
	if not hpCompartilhada[hpid] then
		return false
	end
	if _type == "healing" then
		hpCompartilhada[hpid].hp = hpCompartilhada[hpid].hp + amount
		-- LunarisOT: never above the creature's maximum (the event sees a heal before Canary caps it: heals at full
		-- health filled the pool past it, and the next hit set the others back to full)
		local origin = Monster(orign)
		if origin then
			hpCompartilhada[hpid].hp = math.min(hpCompartilhada[hpid].hp, origin:getMaxHealth())
		end
	else
		hpCompartilhada[hpid].hp = hpCompartilhada[hpid].hp - amount
	end
	if hpCompartilhada[hpid].hp < 0 then
		hpCompartilhada[hpid].hp = 0
	end
	-- LunarisOT: an empty pool kills them all: setHealth(0) left a creature at 0 health that never died (Canary schedules
	-- a death only when health drops through a change, not when it is set)
	if hpCompartilhada[hpid].hp <= 0 then
		kill = true
	end
	for _, monster in pairs(hpCompartilhada[hpid].monsters) do
		local mt = Monster(monster)
		if mt and mt:getId() ~= orign then
			if kill then
				mt:addHealth(-mt:getHealth())
			else
				mt:setHealth(hpCompartilhada[hpid].hp)
			end
		end
	end
	return true
end

function Monster.onReceivDamageSL(self, damage, tp, killer)
	if not self:inSharedLife() then
		return true
	end
	local storage = self:getStorageValue("shared_storage")
	if storage < 1 then
		return false
	end
	updateMonstersSharedLife(storage, damage, self:getId(), tp, killer)
	return true
end

function Monster.setFiendish(self, position, player)
	if not self or not self:isForgeable() then
		player:sendCancelMessage("Only allowed monsters can be fiendish.")
		return false
	end

	local monsterType = self:getType()
	local fiendishMonster = Monster(ForgeMonster:pickFiendish())
	if monsterType then
		if not monsterType:isForgeCreature() then
			player:sendCancelMessage("Only allowed monsters can be fiendish.")
			return false
		end
	end
	if fiendishMonster and fiendishMonster:getId() == self:getId() then
		player:sendCancelMessage("This monster is already fiendish.")
		return false
	end
	position:sendMagicEffect(CONST_ME_MAGIC_RED)
	self:clearFiendishStatus()
	local success
	if fiendishMonster then
		Game.removeFiendishMonster(fiendishMonster:getId())
	end
	if Game.makeFiendishMonster(self:getId(), false) ~= 0 then
		success = "set sucessfully a new fiendish monster"
	else
		success = "have error to set fiendish monster"
		player:sendCancelMessage("This monster is not forgeable, fiendish not added.")
	end

	logger.info("Player {} {} with name {} and id {} on position {}", player:getName(), success, self:getName(), self:getId(), self:getPosition():toString())
	return true
end

function Monster.setReward(self, enable)
	if enable then
		if not self:getType():isRewardBoss() then
			error("Rewards can only be enabled to rewards bosses.")
			return false
		end
		-- keep the participants when it is enabled again: many bosses call this in onAppear, which runs for every
		-- creature placed in their view (summons, logins), and wiped the reward list mid-fight
		_G.GlobalBosses[self:getId()] = _G.GlobalBosses[self:getId()] or {}
		self:registerEvent("BossDeath")
		self:registerEvent("BossThink")
	else
		_G.GlobalBosses[self:getId()] = nil
		self:unregisterEvent("BossDeath")
		self:unregisterEvent("BossThink")
	end
	return true
end

function Monster:setRewardBoss()
	if self:getType():isRewardBoss() then
		self:setReward(true)
	end
end

local equipmentBags = {
	BAG_YOU_DESIRE,
	PRIMAL_BAG,
	BAG_YOU_COVET,
}
do
	local function isEquipment(itemType)
		if table.contains(equipmentBags, itemType:getId()) then
			return true
		end

		local t = itemType:getType()
		local equipmentTypes = {
			ITEM_TYPE_ARMOR,
			ITEM_TYPE_AMULET,
			ITEM_TYPE_BOOTS,
			ITEM_TYPE_HELMET,
			ITEM_TYPE_LEGS,
			ITEM_TYPE_RING,
			ITEM_TYPE_SHIELD,
			ITEM_TYPE_AXE,
			ITEM_TYPE_CLUB,
			ITEM_TYPE_DISTANCE,
			ITEM_TYPE_SWORD,
			ITEM_TYPE_WAND,
			ITEM_TYPE_QUIVER,
		}
		return table.contains(equipmentTypes, t)
	end

	function MonsterType.getBossReward(self, lootFactor, topScore, equipmentOnly, lootTable, player)
		if configManager.getNumber(configKeys.RATE_LOOT) <= 0 then
			return lootTable or {}
		end

		return self:generateLootRoll({
			factor = lootFactor,
			gut = false,
			filter = function(itemType, unique)
				if unique and not topScore then
					return false
				end
				if equipmentOnly then
					return not unique and isEquipment(itemType)
				end
				return true
			end,
		}, lootTable, player)
	end
end
