-- C4's finding (12), lesson L32's sweep (2026-10-07): Canary hands every onHealthChange handler the damage NEGATIVE
-- (game.cpp combatChangeHealth runs the events before its std::abs; healing stays positive), but six OTServBR handlers
-- were written for TFS's positive damage, so their damage branches never ran. Real hits from Bot Tester 1 through the
-- engine (doTargetCombatHealth), in one-tick visits outside the Thais temple (every creature is made and removed in the
-- same tick: none acts, none dies, no loot, no kill; only the two-part blow's sand vortex dies a tick later, with no
-- killer, no loot and no corpse):
-- - Goshnar's Malice reflects a death hit 100% to the bot (an energy hit: nothing, as OTServBR built it: physical and
--   death only; TibiaWiki says all damage: recorded in the tracker);
-- - a Soul Cage reflects 10% of a hit; a hit by nobody (a field without an owner) raises no Lua error;
-- - a Cloak of Terror leaves its blood (33854) under itself when a player hits it;
-- - a Sand Vortex (SandHealth) and Zarcorix of Yalahar (YalahariHealth) reflect 100% of a hit (a heal: nothing);
-- - shared life (the Sandking's copies in his last stage): the pool starts at the copies' health (half, as the Sandking
--   script sets them), not at their maximum; a hit on one lowers the other with it, a heal raises both but never the
--   pool past the maximum, the killing blow on one takes the other too, and so does a blow in two parts (an imbued
--   weapon's physical + elemental) where neither part alone would kill: the other really dies (a creature only set to
--   0 health never dies and could never be killed again).
-- The bot's reflected damage is read from its own addHealth calls (wrapped for the bot only, put back on every path)
-- and from its health; everything is put back: creatures, the blood, the shared-life pool, the creatures' Lua storage
-- and reward-boss entries, the bot's square and health. Needs 1 bot (run.ps1 -Bots 1 -Seconds 25 hc1_damage_sign).
local OUTSIDE = Position(32312, 32122, 7) -- just outside the Thais temple (no protection zone): one-tick visits only
local BLOOD = 33854 -- SoulWarQuest.theBloodOfCloakTerrorIds[1], the large pool the handler makes

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local created, bloods, hpids = {}, {}, {}
	local lingering -- the vortex the two-part blow killed, left in the world for one tick
	local calls = {}
	local ownAddHealth, realAddHealth = rawget(Player, "addHealth"), Player.addHealth
	local restored = false

	-- the bot's addHealth calls (the reflections), recorded; every call still goes through unchanged
	rawset(Player, "addHealth", function(self, ...)
		if self:getId() == botId then
			calls[#calls + 1] = (select(1, ...))
		end
		return realAddHealth(self, ...)
	end)

	local function clearCreatures()
		for _, id in ipairs(created) do
			local m = Monster(id)
			if m then
				m:remove()
			end
			if _G.GlobalBosses then
				_G.GlobalBosses[id] = nil -- a reward boss (Goshnar's Malice) gets an entry when it appears
			end
			if monsterStorage then
				monsterStorage[id] = nil -- the shared-life id lives in the creatures' Lua storage
			end
		end
		created = {}
		for _, b in ipairs(bloods) do
			local tile = Tile(b.pos)
			local item = tile and tile:getItemById(b.id)
			if item then
				item:remove()
			end
		end
		bloods = {}
		for _, id in ipairs(hpids) do
			if hpCompartilhada then
				hpCompartilhada[id] = nil
			end
		end
		hpids = {}
	end

	local function restore()
		if restored then
			return
		end
		restored = true
		rawset(Player, "addHealth", ownAddHealth)
		if lingering then
			created[#created + 1] = lingering
			lingering = nil
		end
		clearCreatures()
		local p = Player(botId)
		if p then
			if p:getPosition() ~= home then
				p:teleportTo(home)
			end
			p:addHealth(p:getMaxHealth())
		end
	end
	-- if the test stops early, the wrapper still goes (no fake left for the rest of the server's session)
	addEvent(restore, 20000)

	local function list(values)
		local s = {}
		for i, v in ipairs(values) do
			s[i] = tostring(v)
		end
		return "{" .. table.concat(s, ", ") .. "}"
	end

	--- The squares beside `center` where a creature can stand, up to `n`.
	local function freeAround(center, n)
		local found = {}
		for dx = -1, 1 do
			for dy = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature() then
						found[#found + 1] = pos
						if #found >= n then
							return found
						end
					end
				end
			end
		end
		return found
	end

	local function spawn(name, pos)
		local m = Game.createMonster(name, pos, false, true)
		if m then
			created[#created + 1] = m:getId()
		end
		return m
	end

	--- A real hit (amount < 0) or heal (amount > 0) by `casterId` (0: nobody) through the engine. Returns what the
	--- creature lost (negative: it gained), the bot's addHealth calls meanwhile and the health the bot lost.
	local function strike(casterId, m, combatType, amount)
		for i = #calls, 1, -1 do
			calls[i] = nil
		end
		local before, botBefore = m:getHealth(), bot:getHealth()
		doTargetCombatHealth(casterId, m, combatType, amount, amount, CONST_ME_NONE)
		local got = {}
		for i, v in ipairs(calls) do
			got[i] = v
		end
		return before - m:getHealth(), got, botBefore - bot:getHealth()
	end

	--- Runs fn() outside the temple and brings the bot home in the same tick; every creature made meanwhile is gone.
	local function visit(label, fn)
		bot:addHealth(bot:getMaxHealth())
		bot:teleportTo(OUTSIDE)
		local tile = Tile(bot:getPosition())
		local out = bot:getPosition() == OUTSIDE and tile and not tile:hasFlag(TILESTATE_PROTECTIONZONE)
		local ok, err = true, nil
		if t.check(out, label .. ": the bot stands outside the temple") then
			ok, err = pcall(fn)
		end
		clearCreatures()
		bot:teleportTo(home)
		bot:addHealth(bot:getMaxHealth())
		t.check(ok, label .. ": no Lua error" .. (ok and "" or (" (" .. tostring(err) .. ")")))
		t.check(bot:getPosition() == home, label .. ": the bot is home again")
	end

	local function soulWar()
		visit("Soul War", function()
			local sq = freeAround(bot:getPosition(), 3)
			if not t.check(#sq == 3, "three free squares beside the bot") then
				return
			end
			local malice = spawn("Goshnar's Malice", sq[1])
			if t.check(malice ~= nil, "Goshnar's Malice placed (a one-tick visit)") then
				local d, got, lost = strike(botId, malice, COMBAT_DEATHDAMAGE, -30)
				t.check(d > 0 and #got == 1 and got[1] == -d and lost >= d, string.format("a death hit of %d on Goshnar's Malice: the bot takes it back, 100%% (its calls %s, lost %d)", d, list(got), lost))
				d, got = strike(botId, malice, COMBAT_ENERGYDAMAGE, -30)
				t.check(d > 0 and #got == 0, string.format("an energy hit of %d: nothing reflected (OTServBR reflects physical and death only; calls %s)", d, list(got)))
			end
			local cage = spawn("Soul Cage", sq[2])
			if t.check(cage ~= nil, "a Soul Cage placed") then
				local d, got, lost = strike(botId, cage, COMBAT_ENERGYDAMAGE, -30)
				t.check(d > 0 and #got == 1 and math.abs(got[1] + d * 0.1) < 1e-6 and lost >= math.floor(d * 0.1), string.format("an energy hit of %d on the Soul Cage: 10%% reflected (calls %s, lost %d)", d, list(got), lost))
				-- a hit by nobody (a field without an owner): the handler called attacker:getPlayer() on nil (a Lua error
				-- in the server log, which the test's log check reads)
				local d0, got0 = strike(0, cage, COMBAT_ENERGYDAMAGE, -30)
				t.check(d0 > 0 and #got0 == 0, string.format("a hit of %d by nobody lands, nothing reflected", d0))
			end
			local cloak = spawn("Cloak of Terror", sq[3])
			if t.check(cloak ~= nil, "a Cloak of Terror placed") then
				local pos = cloak:getPosition()
				local had = Tile(pos):getItemById(BLOOD) ~= nil
				local d = strike(botId, cloak, COMBAT_DEATHDAMAGE, -30)
				local blood = Tile(pos):getItemById(BLOOD)
				if blood and not had then
					bloods[#bloods + 1] = { pos = pos, id = BLOOD }
				end
				t.check(not had and d > 0 and blood ~= nil, string.format("a death hit of %d on the Cloak of Terror: its blood (%d) under it", d, BLOOD))
			end
		end)
	end

	local function reflectors()
		visit("Cults of Tibia", function()
			local sq = freeAround(bot:getPosition(), 2)
			if not t.check(#sq == 2, "two free squares beside the bot") then
				return
			end
			-- as the Sandking's script makes them (creaturescripts_sandking.lua) and the lever makes Zarcorix
			local vortex = spawn("Sand Vortex", sq[1])
			if t.check(vortex ~= nil and vortex:registerEvent("SandHealth"), "a Sand Vortex placed, with SandHealth") then
				local d, got, lost = strike(botId, vortex, COMBAT_ENERGYDAMAGE, -30)
				t.check(d > 0 and #got == 1 and got[1] == -d and lost >= d, string.format("an energy hit of %d on the Sand Vortex: the bot takes it back, 100%% (calls %s, lost %d with the engine's own capped reflection)", d, list(got), lost))
				local h, hgot = strike(botId, vortex, COMBAT_HEALING, 20)
				t.check(#hgot == 0, string.format("the bot heals it: nothing reflected (calls %s, it gained %d)", list(hgot), -h))
			end
			local zarcorix = spawn("Zarcorix Of Yalahar", sq[2])
			if t.check(zarcorix ~= nil and zarcorix:registerEvent("YalahariHealth"), "Zarcorix of Yalahar placed, with YalahariHealth") then
				local d, got, lost = strike(botId, zarcorix, COMBAT_ENERGYDAMAGE, -30)
				t.check(d > 0 and #got == 1 and got[1] == -d and lost >= d, string.format("an energy hit of %d on Zarcorix: the bot takes it back, 100%% (calls %s, lost %d)", d, list(got), lost))
			end
		end)
	end

	local function sharedLife()
		visit("Shared life", function()
			local sq = freeAround(bot:getPosition(), 2)
			if not t.check(#sq == 2, "two free squares beside the bot") then
				return
			end
			local a, b = spawn("The Sandking Fake", sq[1]), spawn("The Sandking Fake", sq[2])
			if not t.check(a ~= nil and b ~= nil, "two copies of the Sandking placed") then
				return
			end
			-- the Sandking's last stage: each copy at half health, one shared pool (creaturescripts_sandking.lua)
			local half = math.floor(a:getMaxHealth() / 2)
			a:setHealth(half)
			b:setHealth(half)
			local hpid = 999000000 + math.random(1, 99999) -- far from os.time(), which real fights use
			hpids[#hpids + 1] = hpid
			for _, m in ipairs({ a, b }) do
				m:beginSharedLife(hpid)
				m:registerEvent("SharedLife")
			end
			local function pool()
				return hpCompartilhada[hpid] and hpCompartilhada[hpid].hp
			end
			t.check(pool() == half, string.format("the shared pool starts at the copies' health (%d), not their maximum (%d): %s", half, a:getMaxHealth(), tostring(pool())))
			local d = strike(botId, a, COMBAT_ENERGYDAMAGE, -30)
			t.check(d > 0 and b:getHealth() == a:getHealth() and pool() == a:getHealth(), string.format("a hit of %d on one copy: the other falls with it (%d and %d, the pool %s)", d, a:getHealth(), b:getHealth(), tostring(pool())))
			local h = strike(0, a, COMBAT_HEALING, 20)
			t.check(h < 0 and b:getHealth() == a:getHealth() and pool() == a:getHealth(), string.format("a heal of %d on one copy: both rise (%d and %d, the pool %s)", -h, a:getHealth(), b:getHealth(), tostring(pool())))
			-- a heal near full health: the event sees all 20 before Canary caps it; the pool must stop at the maximum
			local max = a:getMaxHealth()
			a:setHealth(max - 5)
			b:setHealth(max - 5)
			hpCompartilhada[hpid].hp = max - 5
			strike(0, a, COMBAT_HEALING, 20)
			t.check(a:getHealth() == max and b:getHealth() == max and pool() == max, string.format("a heal of 20 five points below the maximum: the pool stops at %d (%s)", max, tostring(pool())))
			-- the last hit points, as a fight leaves them: both copies and the pool at 10 (each hit sets the others to the
			-- pool, and the one hit loses the same amount)
			a:setHealth(10)
			b:setHealth(10)
			hpCompartilhada[hpid].hp = 10
			local k = strike(botId, a, COMBAT_ENERGYDAMAGE, -30)
			t.check(k == 10 and a:getHealth() == 0 and b:getHealth() == 0 and pool() == 0, string.format("the killing blow on one copy (10 left each): the other goes too (%d and %d, the pool %s; both removed in this tick, so no death)", a:getHealth(), b:getHealth(), tostring(pool())))
		end)
	end

	-- an imbued weapon splits one hit into a physical primary and an elemental secondary part (combat.cpp); a run of
	-- doTargetCombatHealth has no secondary part, so the shared-life handler is read from its file and called with the
	-- shape Canary gives it. Two vortexes (no loot, no corpse) share 10 hit points; a blow of 6 + 6 must kill the other
	-- one: it is left in the world for one tick, where a real death removes it and one only set to 0 stays for good
	local function twoPart()
		local handler
		for _, c in ipairs(t.capture("data-otservbr-global/scripts/creaturescripts/monster/shared_life.lua")) do
			if c.kind == "CreatureEvent" and c.args[1] == "SharedLife" then
				handler = rawget(c, "onHealthChange")
			end
		end
		if not t.check(handler ~= nil, "the shared-life handler (SharedLife) read from its file") then
			return
		end
		visit("Two-part blow", function()
			local sq = freeAround(bot:getPosition(), 2)
			if not t.check(#sq == 2, "two free squares beside the bot") then
				return
			end
			local c, d = spawn("Sand Vortex", sq[1]), spawn("Sand Vortex", sq[2])
			if not t.check(c ~= nil and d ~= nil, "two vortexes placed") then
				return
			end
			local hpid = 999100000 + math.random(1, 99999)
			hpids[#hpids + 1] = hpid
			for _, m in ipairs({ c, d }) do
				m:setHealth(10)
				m:beginSharedLife(hpid)
			end
			hpCompartilhada[hpid].hp = 10
			local ok, err = pcall(handler, c, bot, -6, COMBAT_PHYSICALDAMAGE, -6, COMBAT_FIREDAMAGE, ORIGIN_MELEE)
			t.check(ok and d:getHealth() == 0, string.format("a blow of 6 physical + 6 fire on one (10 left each): the other at 0 (%d)%s", d:getHealth(), ok and "" or (": " .. tostring(err))))
			-- the other stays in the world for one tick (it cannot act at 0)
			for i, id in ipairs(created) do
				if id == d:getId() then
					table.remove(created, i)
					break
				end
			end
			lingering = d:getId()
		end)
	end

	local function twoPartAfter()
		local m = lingering and Monster(lingering)
		t.check(lingering ~= nil and m == nil, "...a tick later it has died and is gone (a creature only set to 0 never dies)")
		if m then
			m:remove()
		end
		if lingering and monsterStorage then
			monsterStorage[lingering] = nil
		end
		lingering = nil
	end

	local function nobody()
		-- the Soul Cage's handler from the file on disk, called as a hit by nobody hands it over (no attacker)
		local handler
		for _, c in ipairs(t.capture("data-otservbr-global/scripts/quests/soul_war/soul_war_mechanics.lua")) do
			if c.kind == "CreatureEvent" and c.args[1] == "SoulCageHealthChange" then
				handler = rawget(c, "onHealthChange")
			end
		end
		if t.check(handler ~= nil, "the Soul Cage's handler (SoulCageHealthChange) read from its file") then
			local ok, value = pcall(handler, bot, nil, -30, COMBAT_ENERGYDAMAGE, 0, COMBAT_NONE, ORIGIN_SPELL)
			t.check(ok and value == -30, "...a hit by nobody (attacker nil): no error, the damage handed back unchanged (" .. tostring(value) .. ")")
		end
	end

	-- one visit at a time, 1.5 s apart (the teleport limit), then everything back
	local steps = { soulWar, reflectors, sharedLife, twoPart, twoPartAfter, nobody }
	local function runStep(i)
		local ok, err = pcall(steps[i])
		if not ok then
			t.check(false, "no Lua error in step " .. i .. ": " .. tostring(err))
		end
		if i < #steps and ok then
			t.after(1500, function()
				bot = Player(botId)
				if not bot then
					t.check(false, "Bot Tester 1 stayed online")
					restore()
					return t.done()
				end
				runStep(i + 1)
			end)
			return
		end
		restore()
		t.check(rawget(Player, "addHealth") == ownAddHealth, "after the test: Player.addHealth is the real one again")
		t.done()
	end
	runStep(1)
end
