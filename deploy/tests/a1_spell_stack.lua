-- A1 (2026-10-01; P0-E2 2026-10-05, engine diff i08): spells on a shared square on our Optional PvP world.
-- Canary decides in Spell::playerSpellCheck (src/creatures/combat/spells.cpp) and, for spells around the caster, in
-- Combat::doCombat (combat.cpp), whenever Player::isFirstOnStack() (src/creatures/players/player.cpp) is false:
--  (1) the caster is not the first creature on its square: it walked through another player (on no-pvp two tries
--      within 2 s put you on their square), was teleported onto someone, or stands on a player's summon or familiar
--      (players walk through those on no-pvp). Since i08 (owner: "match Tibia"; TibiaWiki "Stacking", revision 1070427)
--      only what Tibia refuses there is refused, with "Sorry, not possible." and nothing paid: attack spells, area and
--      field runes, Heal Friend (sio) and the spells around the caster such as Mass Healing; healing oneself, support,
--      summon and conjure spells and runes on a target work. Before i08 every spell without a target was refused.
--  (2) the caster has a running cooldown of a spell without an id (condition sub-id 0): the 37 rune-making spells and
--      the 4 house spells had none, so for 2 s after making a rune or opening a house list no spell worked at all.
--      Fixed in the datapack: TibiaWiki's spell ids, or no own cooldown where there is no id (the 2 s group
--      cooldown stays).
-- Bot Tester 2 casts through the real client (setup/bot.php) while this test places it; Bot Tester 1 stands still.
-- Run both with deploy/tests/a1_spell_stack.ps1 (it also counts the bot's "Sorry, not possible." lines).
local CASTER, ANCHOR = "Bot Tester 2", "Bot Tester 1"
local DRUID = 2
local LEVEL = 40 -- Mass Healing needs 36
local KV = "tibiaot-test-a1"
local S1, S2, S3, S4 = Position(32312, 32122, 7), Position(32314, 32122, 7), Position(32316, 32122, 7), Position(32316, 32123, 7)

local function prepare(caster)
	caster:addHealth(math.floor(caster:getMaxHealth() / 2) - caster:getHealth())
	caster:addMana(caster:getMaxMana())
	caster:removeCondition(CONDITION_HASTE)
	caster:removeCondition(CONDITION_REGENERATION)
	return caster:getHealth(), caster:getMana()
end

local function healed(caster, before)
	return caster:getHealth() > before
end

local function hasted(caster)
	return caster:getCondition(CONDITION_HASTE) ~= nil
end

local function bottomName(pos)
	local tile = Tile(pos)
	local bottom = tile and tile:getBottomCreature()
	return bottom and bottom:getName() or "nobody"
end

local function manaOf(name)
	local spell = Spell(name)
	return spell and spell:mana() or -1
end

return function(t)
	local anchor = Player(ANCHOR)
	if not t.check(anchor ~= nil, ANCHOR .. " is online (run.ps1 -Bots 1)") then
		return t.done()
	end
	t.check(Game.getWorldType() == WORLD_TYPE_NO_PVP, "the world is Optional PvP (no-pvp)")
	local old = Player(CASTER)
	if old then
		t.log(CASTER .. " was still online: logged out, waiting for the casting bot")
		old:remove()
	end
	local EXURA, HASTE, MASS = manaOf("Light Healing"), manaOf("Haste"), manaOf("Mass Healing")
	t.check(EXURA > 0 and HASTE > 0 and MASS > 0, string.format("the spells' mana: exura %d, utani hur %d, exura gran mas res %d", EXURA, HASTE, MASS))

	local waited, phase = 0, nil
	local function poll(t)
		local caster = Player(CASTER)
		if not caster then
			waited = waited + 100
			if waited > 30000 then
				t.check(false, CASTER .. " logged in within 30 s (the casting bot)")
				return t.done()
			end
			return t.after(100, poll)
		end
		-- L = the casting bot's login; it starts casting 2 s later, one command a second (see a1_spell_stack.ps1)
		phase(t, caster)
	end

	phase = function(t, caster)
		local kv = caster:kv():scoped(KV)
		if not kv:get("vocation") then
			kv:set("vocation", caster:getVocation():getId())
			kv:set("experience", caster:getExperience())
			kv:set("maxHealth", caster:getMaxHealth())
			kv:set("maxMana", caster:getMaxMana())
			kv:set("capacity", caster:getCapacity())
		end
		caster:setVocation(Vocation(DRUID))
		local need = Game.getExperienceForLevel(LEVEL)
		if caster:getExperience() < need then
			caster:addExperience(need - caster:getExperience(), false)
		end
		caster:addSoul(100)
		caster:teleportTo(S1)
		anchor = Player(ANCHOR)
		anchor:teleportTo(S2)
		local before, mana = prepare(caster)
		t.log(string.format("A: %s (level %d druid) alone at %d,%d,%d, health %d/%d", CASTER, caster:getLevel(), S1.x, S1.y, S1.z, before, caster:getMaxHealth()))

		-- A: alone on the square (exura L+2, utani hur L+3, exura gran mas res L+4)
		t.after(7500, function(t)
			local caster = Player(CASTER)
			t.check(healed(caster, before), "A alone: exura and Mass Healing healed (" .. before .. " -> " .. caster:getHealth() .. ")")
			t.check(hasted(caster), "A alone: utani hur hasted")
			t.check(mana - caster:getMana() == EXURA + HASTE + MASS, string.format("A alone: all three paid (%d mana, want %d)", mana - caster:getMana(), EXURA + HASTE + MASS))

			-- B: on top of Bot Tester 1 (it was there first): exura L+9, utani hur L+10 work; exori tera L+11, exura gran
			-- mas res L+12 and exura sio L+13 are refused, unpaid
			caster:teleportTo(S2)
			before, mana = prepare(caster)
			t.log("B: " .. CASTER .. " on " .. ANCHOR .. "'s square, first on it: " .. bottomName(S2))
			t.after(8000, function(t)
				local caster = Player(CASTER)
				t.check(bottomName(S2) == ANCHOR, "B: " .. ANCHOR .. " is still the first creature on the square")
				t.check(healed(caster, before), "B on another player (as Tibia): exura healed (" .. before .. " -> " .. caster:getHealth() .. ")")
				t.check(hasted(caster), "B on another player (as Tibia): utani hur hasted")
				t.check(mana - caster:getMana() == EXURA + HASTE, string.format("B on another player: only exura and utani hur paid (%d mana, want %d): Terra Strike, Mass Healing and Heal Friend refused unpaid", mana - caster:getMana(), EXURA + HASTE))

				-- C: on a summon's square (exura L+17, utani hur L+18); the summon may not walk off it during the test
				local anchor = Player(ANCHOR)
				anchor:teleportTo(S3)
				local rat = Game.createMonster("Rat", S4, false, true)
				if rat then
					rat:setMaster(anchor)
					rat:setMoveLocked(true)
				end
				caster:teleportTo(S4)
				before = prepare(caster)
				t.log("C: " .. CASTER .. " on a summon's square, first on it: " .. bottomName(S4))
				t.after(5500, function(t)
					local caster = Player(CASTER)
					t.check(rat ~= nil and bottomName(S4) == "Rat", "C: the summoned rat is still the first creature on the square (" .. bottomName(S4) .. ")")
					t.check(healed(caster, before), "C on a summon (as Tibia): exura healed (" .. before .. " -> " .. caster:getHealth() .. ")")
					t.check(hasted(caster), "C on a summon (as Tibia): utani hur hasted")
					local summon = Creature(rat and rat:getId() or 0)
					if summon then
						summon:remove()
					end

					-- D: alone again; makes a blank rune (L+22), then exura a second later (L+23)
					caster:teleportTo(S1)
					caster:addSoul(100)
					before = prepare(caster)
					t.log("D: " .. CASTER .. " alone, makes a rune and heals a second later")
					t.after(5500, function(t)
						local caster = Player(CASTER)
						t.check(healed(caster, before), "D: exura a second after making a rune heals (" .. before .. " -> " .. caster:getHealth() .. ")")

						-- put the bot back as it was: levels off while still a druid, then the vocation and the exact totals
						-- (a vocation's health/mana per level differ, so removing levels after the switch broke them)
						local kv = caster:kv():scoped(KV)
						local saved = {}
						for _, key in ipairs({ "vocation", "experience", "maxHealth", "maxMana", "capacity" }) do
							saved[key] = kv:get(key)
							kv:remove(key)
						end
						if caster:getExperience() > saved.experience then
							caster:removeExperience(caster:getExperience() - saved.experience, false)
						end
						caster:setVocation(Vocation(saved.vocation))
						caster:setMaxHealth(saved.maxHealth)
						caster:setMaxMana(saved.maxMana)
						caster:setCapacity(saved.capacity)
						caster:addHealth(caster:getMaxHealth())
						caster:addMana(caster:getMaxMana())
						t.check(caster:getVocation():getId() == saved.vocation and caster:getExperience() == saved.experience
							and caster:getMaxHealth() == saved.maxHealth and caster:getMaxMana() == saved.maxMana and caster:getCapacity() == saved.capacity,
							string.format("the casting bot is back as it was (vocation %d, level %d, health %d, mana %d)", caster:getVocation():getId(), caster:getLevel(), caster:getMaxHealth(), caster:getMaxMana()))
						caster:teleportTo(caster:getTown():getTemplePosition())
						t.after(1600, function(t)
							local anchor = Player(ANCHOR)
							if anchor then
								anchor:teleportTo(anchor:getTown():getTemplePosition())
							end
							t.done()
						end)
					end)
				end)
			end)
		end)
	end

	poll(t)
end
