-- A player's corpse text and the death list's names as real Tibia (the reward wall chat, 2026-10-08; owner D98 (3);
-- in-game captures of real Tibia, TibiaWiki "Something Evil", tibia.com death lists): "You recognize <Name>. <He> was
-- killed by <the last hitter>[ and <the most damage, if another>][ and others]." The death script
-- (data/scripts/creaturescripts/player/death.lua) is loaded from disk in a sandbox (its CreatureEvent and the Creature
-- lookup stood in for), so an old copy can be tested without a restart, and its own functions are called with stand-in
-- creatures and damage maps: a creature alone (the engine said "a hero and others"), two and three creatures, a player
-- and a creature, a player's summon alone (the engine named its master), a summon and its master (a named summon's
-- master is not one of the others), a field or poison with nobody behind it (no last hitter, no damage), a last hitter
-- that is gone (a spider that poisoned, then was killed: "something evil", alone or with others), the dead player's own
-- damage, damage older than the engine's window, each pronoun (the engine wrote it in lower case); the death list's names:
-- a player's summon "of" its master (killed_by_summon, mostdamage_by_summon), a staff character's summon as a plain
-- creature, a creature's summon by its own name (the engine passes its master as the most damage). Nothing of the server
-- is changed (the script's ALTER TABLE ... IF NOT EXISTS runs as at a start). Server 2 (or server 1: it needs no bot);
-- the real death: kt_corpse_death.
-- Run: run.ps1 -Server 2 -Seconds 15 kt_corpse_text
local function loadDeath(path, creatures)
	local env = setmetatable({}, { __index = _G })
	env.CreatureEvent = function(name)
		local event = { name = name }
		function event.register() end
		return event
	end
	env.Creature = function(id)
		return creatures[type(id) == "number" and id or 0]
	end
	local chunk = assert(loadfile(path))
	setfenv(chunk, env)
	chunk()
	return env
end

return function(t)
	local window = configManager.getNumber(configKeys.PZ_LOCKED)
	local now = systemTime()
	local creatures = {}
	local function creature(id, name, opts)
		opts = opts or {}
		local c = {}
		c.getId = function()
			return id
		end
		c.isPlayer = function()
			return opts.player == true
		end
		c.isMonster = function()
			return not opts.player
		end
		c.getName = function()
			return name
		end
		c.getType = function()
			return {
				getNameDescription = function()
					return "a " .. name
				end,
			}
		end
		c.getMaster = function()
			return opts.master
		end
		c.getGroup = function()
			return {
				getId = function()
					return opts.group or 1
				end,
			}
		end
		c.getAccountType = function()
			return opts.accountType or ACCOUNT_TYPE_NORMAL
		end
		creatures[id] = c
		return c
	end
	local function victim(damage, sex, pronoun)
		local v = creature(1, "Tester", { player = true })
		v.getDamageMap = function()
			local map = {}
			for id, d in pairs(damage) do
				map[id] = { total = d[1], ticks = d[2] or now }
			end
			return map
		end
		v.getSex = function()
			return sex or PLAYERSEX_MALE
		end
		v.getPronoun = function()
			return pronoun or PLAYERPRONOUN_UNSET
		end
		return v
	end
	local hero = creature(101, "hero")
	local dragon = creature(102, "dragon")
	creature(103, "rat")
	local bob = creature(201, "Bob", { player = true })
	local elemental = creature(301, "fire elemental", { master = bob })
	local gm = creature(202, "Gamemaster Jo", { player = true, group = 4 })
	local gmSummon = creature(302, "demon", { master = gm })
	local demon = creature(106, "demon")
	local demonsElemental = creature(303, "fire elemental", { master = demon })
	-- (ids 104 and 105: creatures gone before the death, a spider and a wasp; Creature(id) finds nothing)

	local ok, err = pcall(function()
		local env = loadDeath("data/scripts/creaturescripts/player/death.lua", creatures)
		local D = rawget(env, "TibiaOTDeath")
		if not t.check(D ~= nil and D.corpseText ~= nil, "the death script's corpse text is reachable") then
			return
		end
		local cases = {
			{ "a hero alone", victim({ [101] = { 500 } }), hero, "He was killed by a hero." },
			{ "a hero's last hit, a dragon's most damage", victim({ [101] = { 100 }, [102] = { 800 } }), hero, "He was killed by a hero and a dragon." },
			{ "three creatures", victim({ [101] = { 100 }, [102] = { 800 }, [103] = { 50 } }), hero, "He was killed by a hero and a dragon and others." },
			{ "a creature's last hit, a player's most damage", victim({ [101] = { 100 }, [201] = { 600 } }), hero, "He was killed by a hero and Bob." },
			{ "a player's summon alone", victim({ [301] = { 700 } }), elemental, "He was killed by a fire elemental." },
			{ "a summon's last hit, its master's most damage", victim({ [301] = { 200 }, [201] = { 600 } }), elemental, "He was killed by a fire elemental and Bob." },
			{ "a summon's last hit and most damage, its master a little (a named one's master is not one of the others)", victim({ [301] = { 700 }, [201] = { 100, now - 3000 } }), elemental, "He was killed by a fire elemental." },
			{ "a summon alone, a creature's: its own name", victim({ [303] = { 700 } }), demonsElemental, "He was killed by a fire elemental." },
			{ "a field or poison with nobody behind it (no last hitter, no damage)", victim({}), nil, "He was killed by something evil." },
			{ "the last hitter gone (it poisoned, then was killed), alone", victim({ [104] = { 500 } }), nil, "He was killed by something evil." },
			{ "the last hitter gone, a living hero's damage before (the most)", victim({ [104] = { 200 }, [101] = { 300, now - 5000 } }), nil, "He was killed by something evil and a hero." },
			{ "the last hitter gone, another gone creature's damage before", victim({ [104] = { 500 }, [105] = { 100, now - 5000 } }), nil, "He was killed by something evil and others." },
			{ "the player's own damage and a hero", victim({ [1] = { 900 }, [101] = { 100 } }), hero, "He was killed by a hero." },
			{ "a rat's damage older than the window", victim({ [101] = { 500 }, [103] = { 50, now - window - 1000 } }), hero, "He was killed by a hero." },
			{ "a female character, no pronoun chosen", victim({ [101] = { 500 } }, PLAYERSEX_FEMALE), hero, "She was killed by a hero." },
			{ "the pronoun they", victim({ [101] = { 500 } }, PLAYERSEX_MALE, PLAYERPRONOUN_THEY), hero, "They were killed by a hero." },
			{ "the pronoun she", victim({ [101] = { 500 } }, PLAYERSEX_MALE, PLAYERPRONOUN_SHE), hero, "She was killed by a hero." },
			{ "the pronoun he", victim({ [101] = { 500 } }, PLAYERSEX_FEMALE, PLAYERPRONOUN_HE), hero, "He was killed by a hero." },
			{ "the pronoun ze", victim({ [101] = { 500 } }, PLAYERSEX_MALE, PLAYERPRONOUN_ZE), hero, "Ze was killed by a hero." },
			{ "the name as pronoun", victim({ [101] = { 500 } }, PLAYERSEX_MALE, PLAYERPRONOUN_NAME), hero, "Tester was killed by a hero." },
		}
		for _, case in ipairs(cases) do
			local text = D.corpseText(case[2], case[3])
			t.check(text == "You recognize Tester. " .. case[4], case[1] .. ": \"" .. tostring(text) .. "\"")
		end

		-- the death list's names: killed_by (and is_player), its summon column
		local function info(fn, ...)
			local name, byPlayer, summon = fn(...)
			return string.format("%s|%s|%s", tostring(name), tostring(byPlayer), tostring(summon))
		end
		local lists = {
			{ "the last hit by a player's summon: its master, and its own name beside", info(D.killerInfo, elemental), "Bob|1|a fire elemental" },
			{ "the last hit by a staff character's summon: a plain creature", info(D.killerInfo, gmSummon), "a demon|0|" },
			{ "the last hit by a creature: as before", info(D.killerInfo, hero), "a hero|0|" },
			{ "no last hitter: as before", info(D.killerInfo, nil), "field item|0|" },
			{ "the most damage by a player's summon (the engine passes its master)", info(D.mostDamageInfo, bob, elemental), "Bob|1|a fire elemental" },
			{ "the most damage by a staff character's summon: a plain creature", info(D.mostDamageInfo, gm, gmSummon), "a demon|0|" },
			{ "the last hit by a creature's summon: its own name, as before", info(D.killerInfo, demonsElemental), "a fire elemental|0|" },
			{ "the most damage by a creature's summon (the engine passes its master): its own name", info(D.mostDamageInfo, demon, demonsElemental), "a fire elemental|0|" },
			{ "the most damage by a creature that has summons: its own name", info(D.mostDamageInfo, demon, demon), "a demon|0|" },
			{ "the most damage by the player itself", info(D.mostDamageInfo, bob, bob), "Bob|1|" },
			{ "the most damage by a creature", info(D.mostDamageInfo, hero, hero), "a hero|0|" },
		}
		for _, case in ipairs(lists) do
			t.check(case[2] == case[3], case[1] .. " (" .. case[2] .. ")")
		end
		local top = D.topDealer(victim({ [101] = { 300 }, [301] = { 700 }, [201] = { 100 }, [102] = { 900, now - window - 1000 } }))
		t.check(top ~= nil and top:getId() == 301, "the most damage within the window, before the engine puts the master in its place (" .. tostring(top and top:getName()) .. ")")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	t.done()
end
