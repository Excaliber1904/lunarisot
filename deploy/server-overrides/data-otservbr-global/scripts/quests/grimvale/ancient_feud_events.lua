-- LunarisOT (2026-10-02): An Ancient Feud's events (data-otservbr-global/lib/quests/ancient_feud.lua,
-- deploy/LION-SANCTUM-DESIGN.md).

-- Domizian's phrase opens the Lion Sanctum's door: "The sun guides our hearts. The moon guards our dreams", said in
-- normal chat next to the door (AncientFeud.onPhrase). Canary hands a message to a talkaction by its first word, so
-- this listens to messages starting with "the" (also in quotes) and always lets them through: nothing else changes.
-- The same words on the mosaic before the altar of the sun and the moon bless the lion ring for The Almanac of the Dark
-- Orders (Almanac.onAltarPhrase, deploy/quests/almanac-of-the-dark-orders.md 3.9).
local phrase = TalkAction("The", "the", "'The", "'the", '"The', '"the')

function phrase.onSay(player, words, param, type)
	if not AncientFeud.onPhrase(player, words, type) and Almanac then
		Almanac.onAltarPhrase(player, words, type)
	end
	return false
end

phrase:separator(" ")
phrase:groupType("normal")
phrase:register()

-- Domizian's three hundred: werehyaena and werehyaena shaman deaths, credited by the Moon Hunts rule
-- (AncientFeud.onKill). Registered on both creature types at startup (MonsterType:registerEvent also reaches the
-- creatures already spawned).
local death = CreatureEvent("AncientFeudWerehyaenaDeath")

function death.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if monster then
		AncientFeud.onKill(monster)
	end
	return true
end

death:register()

local startup = GlobalEvent("AncientFeudKillsStartup")

function startup.onStartup()
	local types = Game.getMonsterTypes()
	for _, name in ipairs(AncientFeud.KILL_CREATURES) do
		local mType = types[name]
		if mType then
			mType:registerEvent("AncientFeudWerehyaenaDeath")
		else
			logger.warn("[AncientFeud] creature '{}' for the kill counter does not exist", name)
		end
	end
	return true
end

startup:register()
