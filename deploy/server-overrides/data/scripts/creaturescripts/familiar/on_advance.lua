local familiarOnAdvance = CreatureEvent("FamiliarAdvance")

function familiarOnAdvance.onAdvance(player, skill, oldLevel, newLevel)
	local vocation = FAMILIAR_ID[player:getVocation():getBaseId()]
	-- LunarisOT (the reward wall chat, 2026-10-08; TibiaWiki "Familiars": premium characters from level 200): the familiar
	-- comes with the level, for premium only, as the login gives it (on_login.lua). "newLevel < 200 and not premium" gave it
	-- to every premium character at any advance, a skill's or a level lost by death too (advance events reach every
	-- player), and to a free account at level 200; the next login took it away again.
	if skill ~= SKILL_LEVEL or newLevel < 200 or not player:isPremium() then
		return true
	end

	if vocation then
		if player:getFamiliarLooktype() == 0 then
			player:setFamiliarLooktype(vocation.id)
		end
		if not player:hasFamiliar(vocation.id) then
			player:addFamiliar(vocation.id)
		end
	end
	return true
end

familiarOnAdvance:register()
