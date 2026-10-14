local config = {
	-- (cobra: the Quest Log's "The Order of the Cobra", started at Gaffir's death and done at Scarlett Etzel's; LunarisOT,
	-- P0-F 2026-10-14: nothing wrote it)
	["gaffir"] = {
		stor = Storage.Quest.U12_20.GraveDanger.GaffirKilled,
		cobra = 1,
	},
	-- (pass: LunarisOT, P0-F 2026-10-14: each of his deaths gives one pass through the flames east of his room, which the
	-- flames use up; CustodianKilled stays set for good)
	["custodian"] = {
		stor = Storage.Quest.U12_20.GraveDanger.CustodianKilled,
		pass = Storage.Quest.U12_20.GraveDanger.CustodianPass,
	},
	["guard captain quaid"] = {
		stor = Storage.Quest.U12_20.GraveDanger.QuaidKilled,
	},
	["scarlett etzel"] = {
		stor = Storage.Quest.U12_20.GraveDanger.ScarlettKilled,
		cobra = 2,
	},
	["earl osam"] = {
		stor = Storage.Quest.U12_20.GraveDanger.Bosses.EarlOsam.Killed,
		extra = {
			stor = Storage.Quest.U12_20.GraveDanger.Graves.Cormaya,
			value = 1,
		},
	},
	["count vlarkorth"] = {
		stor = Storage.Quest.U12_20.GraveDanger.Bosses.CountVlarkorth.Killed,
		extra = {
			stor = Storage.Quest.U12_20.GraveDanger.Graves.Edron,
			value = 1,
		},
	},
	["sir baeloc"] = {
		stor = Storage.Quest.U12_20.GraveDanger.Bosses.BaelocNictros.Killed,
		extra = {
			stor = Storage.Quest.U12_20.GraveDanger.Graves.Darashia,
			value = 1,
		},
	},
	["duke krule"] = {
		stor = Storage.Quest.U12_20.GraveDanger.Bosses.DukeKrule.Killed,
		extra = {
			stor = Storage.Quest.U12_20.GraveDanger.Graves.Thais,
			value = 1,
		},
	},
	["lord azaram"] = {
		stor = Storage.Quest.U12_20.GraveDanger.Bosses.LordAzaram.Killed,
		extra = {
			stor = Storage.Quest.U12_20.GraveDanger.Graves.Ghostlands,
			value = 1,
		},
	},
	["king zelos"] = {
		stor = Storage.Quest.U12_20.GraveDanger.Bosses.KingZelos.Killed,
	},
}

local grave_danger_death = CreatureEvent("grave_danger_death")

function grave_danger_death.onDeath(creature, corpse, killer, mostDamageKiller)
	local bossConfig = config[creature:getName():lower()]

	if not bossConfig then
		return true
	end

	local attackers = creature:getDamageMap()
	for attackerId, _ in pairs(attackers) do
		local player = Player(attackerId)
		if player and player:getStorageValue(bossConfig.stor) < 1 then
			player:setStorageValue(bossConfig.stor, 1)

			if creature:getName():lower() == "scarlett etzel" then
				player:addAchievement("A Study in Scarlett")
			end
		end

		if player and bossConfig.pass then
			player:setStorageValue(bossConfig.pass, 1)
		end

		if player and bossConfig.cobra and player:getStorageValue(Storage.Quest.U12_20.GraveDanger.Cobra) < bossConfig.cobra then
			player:setStorageValue(Storage.Quest.U12_20.GraveDanger.Cobra, bossConfig.cobra)
		end

		-- the boss's grave counts once the quest has started (Jack Springer's "late" resets the graves): it used to count
		-- only on the first kill ever, so a boss killed before the quest could never count and 12 graves were unreachable
		if player and bossConfig.extra and player:getStorageValue(Storage.Quest.U12_20.GraveDanger.Questline) >= 1 and player:getStorageValue(bossConfig.extra.stor) < bossConfig.extra.value then
			player:setStorageValue(bossConfig.extra.stor, bossConfig.extra.value)
			local graves = math.max(player:getStorageValue(Storage.Quest.U12_20.GraveDanger.Graves.Progress), 0)
			player:setStorageValue(Storage.Quest.U12_20.GraveDanger.Graves.Progress, graves + 1)
		end
	end

	return true
end

grave_danger_death:register()
