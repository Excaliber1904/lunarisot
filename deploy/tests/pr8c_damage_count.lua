-- The Phase Regalia: a boss fight's damage dealt counted once (deploy/quests/phase-regalia.md 13.1; with pr8_drop). The
-- reward chest's damage dealt is what logout.lua banked at each logout plus the boss's damage map at the kill, and the map
-- keeps the whole fight's total under the same player id, so Canary counted the damage before a relog twice (the share
-- of the Phase Regalia's roll and the loot's score read it). Proves, with the real logout.lua and reward_chest.lua loaded
-- from disk into a sandbox of stand-ins (no real player, boss, event or record is touched): a relog without new damage
-- banks nothing more; new damage is banked once; a map that started again (the boss went idle) counts in full; at the
-- kill the chest adds only what came after the last logout. Needs no bot (run.ps1 -Seconds 15 pr8c_damage_count).
local PID, GUID, BOSS = 0x7FFFFF01, 0x7FFFFF01, 0x7FFFFF02 -- ids no real player or creature has

-- loads a script file with its globals in a sandbox: the script's CreatureEvent handlers come back by name
local function sandboxLoad(t, path, globals)
	local chunk, err = loadfile(path)
	if not chunk then
		t.check(false, "loads " .. path .. ": " .. tostring(err))
		return nil
	end
	local handlers = {}
	local env = setmetatable({}, { __index = _G })
	env.CreatureEvent = function(name)
		local h = { register = function() end }
		handlers[name] = h
		return h
	end
	env.logger = setmetatable({}, {
		__index = function()
			return function() end
		end,
	})
	for k, v in pairs(globals) do
		env[k] = v
	end
	setfenv(chunk, env)
	chunk()
	return handlers
end

return function(t)
	local damageMap = {}
	local boss = {
		getDamageMap = function()
			return damageMap
		end,
	}
	-- logout.lua: the boss part of PlayerLogout
	local stats = { bossId = BOSS, damageIn = 0, healing = 0, active = true, playerId = PID }
	local player = {
		getId = function()
			return PID
		end,
		getGuid = function()
			return GUID
		end,
		inBossFight = function()
			return stats
		end,
		getStamina = function()
			return 2520
		end,
	}
	local logout = sandboxLoad(t, CORE_DIRECTORY .. "/scripts/creaturescripts/player/logout.lua", {
		Monster = function(id)
			return id == BOSS and boss or nil
		end,
	})
	if logout and logout.PlayerLogout then
		local onLogout = logout.PlayerLogout.onLogout
		damageMap[PID] = { total = 100 }
		onLogout(player)
		t.check(stats.damageOut == 100, "the first logout banks the 100 dealt so far (" .. tostring(stats.damageOut) .. ")")
		onLogout(player)
		t.check(stats.damageOut == 100, "a relog without new damage banks nothing more: 100 (Canary's own code made it 200; now " .. tostring(stats.damageOut) .. ")")
		damageMap[PID] = { total = 150 }
		onLogout(player)
		t.check(stats.damageOut == 150, "50 more dealt, then a logout: 150 (" .. tostring(stats.damageOut) .. ")")
		damageMap[PID] = { total = 30 }
		onLogout(player)
		t.check(stats.damageOut == 180, "the boss went idle (its map started again) and 30 more were dealt: counted in full, 180 (" .. tostring(stats.damageOut) .. ")")
	else
		t.check(false, "logout.lua registers PlayerLogout")
	end

	-- reward_chest.lua: the damage dealt the chest hands to the share and the loot's score
	local seenCon
	local function chest(banked, seen, mapTotal)
		local fightStats = { bossId = BOSS, damageOut = banked, damageSeen = seen, damageIn = -50, healing = 0, active = true, playerId = PID }
		local reward = {
			addRewardBossItems = function() end,
			getContentDescription = function()
				return ""
			end,
		}
		local fighter = {
			getReward = function()
				return reward
			end,
			getStamina = function()
				return 2520
			end,
			getSlotBossId = function()
				return 0
			end,
			getBossBonus = function()
				return 0
			end,
			getClient = function()
				return { version = 1511 }
			end,
			sendTextMessage = function() end,
			getName = function()
				return "Stand-in"
			end,
			save = function() end,
		}
		local monsterType = {
			isRewardBoss = function()
				return true
			end,
			raceId = function()
				return 0
			end,
			getBossReward = function(_, _, _, _, loot)
				return loot or {}
			end,
		}
		local creature = {
			isPlayer = function()
				return false
			end,
			getMaster = function()
				return nil
			end,
			getType = function()
				return monsterType
			end,
			getId = function()
				return BOSS
			end,
			getName = function()
				return "Stand-in Boss"
			end,
			getMaxHealth = function()
				return 1000
			end,
			getDamageMap = function()
				return { [PID] = { total = mapTotal } }
			end,
			generateGemAtelierLoot = function()
				return {}
			end,
		}
		local corpse = {
			isContainer = function()
				return true
			end,
			registerReward = function() end,
			getAttribute = function()
				return 12345
			end,
		}
		local env = {
			GlobalBosses = { [BOSS] = { [GUID] = fightStats } },
			ResetAndSetTargetList = function() end,
			Player = function(id)
				return id == PID and fighter or nil
			end,
			Game = {
				getBoostedBoss = function()
					return ""
				end,
				getMonsterTypes = function()
					return {}
				end,
			},
			HallOfFame = false,
			AncientFeud = false,
			CurseSpreads = false,
			Almanac = false,
			PhaseRegalia = {
				shareOf = function(con)
					seenCon = con
					return 1
				end,
				onBossReward = function() end,
			},
		}
		env._G = env -- the chest reads `_G.GlobalBosses`: the sandbox's
		local handlers = sandboxLoad(t, CORE_DIRECTORY .. "/scripts/systems/reward_chest.lua", env)
		seenCon = nil
		if handlers and handlers.BossDeath then
			handlers.BossDeath.onDeath(creature, corpse, nil, nil, false, false)
		end
		return seenCon and seenCon.damageOut
	end
	local out = chest(100, 100, 150)
	t.check(out == 150, "the kill after one relog: 100 banked + the 50 dealt since = 150 (Canary's own code made it 250; now " .. tostring(out) .. ")")
	out = chest(0, 0, 150)
	t.check(out == 150, "the kill without a relog: the map's 150 (" .. tostring(out) .. ")")
	out = chest(150, 150, 30)
	t.check(out == 180, "the kill after the map started again: 150 banked + 30 = 180 (" .. tostring(out) .. ")")
	t.done()
end
