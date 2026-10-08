-- A familiar's clock runs again when its master dies in a room the familiar may not enter, and the familiar goes on time
-- while its master is dead (the reward wall chat, 2026-10-08; owner D98 (4); the adversarial review of the familiar's
-- clock). Canary runs the rooms' afterLeave at a death (creature.cpp, "Game::executeDeath"), then Player::death takes
-- the dead out of the game at once (despawn: Player(id) is nil until the respawn or the next login; the summons stay),
-- and the respawn runs no login: the clock had to run again right there (FamiliarTimer.leaveRoom), and the familiar's
-- removal had to work with its master out of the game (RemoveFamiliar). Part 1 of 2: Bot Tester 3 (level 8 with a
-- vocation: the adventurer's blessing keeps its blessings, and five or more of them: nothing drops) gets its familiar for
-- 4 seconds, goes into Lady Tenebris's room (checked empty; the familiar waits by the lever) and dies there to damage
-- nobody is behind. Right after the death the clock runs (its events are there and the familiar too); 4 seconds later
-- the familiar is gone, its master still dead. The corpse is removed; what the death changes is kept in a file
-- (logs/server2/sz_familiar_room_death_state.lua) and part 2 (sz_familiar_room_death_b, after the bot's new login) puts
-- everything back. Server 2.
--   run.ps1 -Server 2 -Bots 3 -Seconds 20 sz_familiar_room_death_a
--   run.ps1 -Server 2 -Bots 3 -Seconds 20 sz_familiar_room_death_b
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/kt_death_lib.lua")
KtDeath.FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/sz_familiar_room_death_state.lua"

return function(t)
	local bot = Player("Bot Tester 3")
	if not t.check(bot ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	if KtDeath.read() then
		t.log("a run cut short left its state: put back first")
		KtDeath.putBack(t, bot, KtDeath.read())
	end
	local snap = KtDeath.snapshot(bot)
	if not t.check(KtDeath.write(snap), "the state to put back is in its file") then
		return t.done()
	end
	-- (no death after all: the familiar gone, everything put back as the snapshot says, its familiar keys too)
	local familiarId
	local function giveUp(t)
		local f = familiarId and Creature(familiarId)
		if f then
			f:remove()
		end
		if FamiliarTimer then
			FamiliarTimer.stop(bot:getId())
		end
		KtDeath.putBack(t, bot, snap)
		return t.done()
	end
	local adventurer = bot:getLevel() < configManager.getNumber(configKeys.ADVENTURERSBLESSING_LEVEL) and bot:getVocation():getId() ~= VOCATION_NONE
	if not t.check(adventurer and #bot:getBlessings() >= 5 and bot:getSkull() == SKULL_NONE, string.format("Bot Tester 3 (level %d) keeps its %d blessings by the adventurer's blessing and has no skull: nothing drops", bot:getLevel(), #bot:getBlessings())) then
		return giveUp(t)
	end
	local lever = BossLever and BossLever["lady tenebris"]
	local zone = lever and lever:getZone()
	local square = lever and lever.playerPositions and lever.playerPositions[1] and lever.playerPositions[1].teleport
	if not t.check(zone ~= nil and square ~= nil and #zone:getMonsters() == 0 and #zone:getPlayers() == 0, "Lady Tenebris's room is there and empty") then
		return giveUp(t)
	end
	local name = bot:getFamiliarName()
	local pid = bot:getId()
	if not t.check(name ~= nil and bot:createFamiliar(name, 4), "Bot Tester 3's familiar for 4 seconds") then
		return giveUp(t)
	end
	local familiar
	for _, summon in ipairs(bot:getSummons()) do
		if summon:getName():lower() == name:lower() then
			familiar = summon
		end
	end
	familiarId = familiar and familiar:getId()
	bot:teleportTo(square)
	-- (the familiar waits by the lever, 21 squares from the room's square, in the same tick: Canary removes a summon that
	-- moves while its master is more than 30 squares away, Creature::isLostSummon)
	local byLever = lever.playerPositions[3] and lever.playerPositions[3].pos
	if familiar and byLever then
		familiar:teleportTo(byLever)
	end
	if not t.check(familiarId ~= nil and type(bot:kv():get("familiar-time-left")) == "number", "in the room: its clock stands (" .. tostring(bot:kv():get("familiar-time-left")) .. " s kept), the familiar by the lever") then
		return giveUp(t)
	end
	snap.died = square
	KtDeath.write(snap)
	doTargetCombatHealth(0, bot, COMBAT_PHYSICALDAMAGE, -5000, -5000, CONST_ME_NONE)
	t.after(800, function(t)
		t.check(Player(pid) == nil, "Bot Tester 3 died in the room and is out of the game (before the respawn)")
		t.check(FamiliarTimer ~= nil and FamiliarTimer.events[pid] ~= nil and Creature(familiarId) ~= nil, "right after the death its clock runs again: its end is set, the familiar still there")
		t.after(4500, function(t)
			local f = Creature(familiarId)
			t.check(f == nil and Player(pid) == nil, "4 seconds later the familiar is gone, its master still dead")
			if f then
				f:remove()
			end
			-- the corpse in the room
			local tile = Tile(square)
			for _, item in ipairs(tile and tile:getItems() or {}) do
				local look = item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
				if type(look) == "string" and look:find("You recognize Bot Tester 3.", 1, true) == 1 then
					item:remove()
				end
			end
			t.done()
		end)
	end)
end
