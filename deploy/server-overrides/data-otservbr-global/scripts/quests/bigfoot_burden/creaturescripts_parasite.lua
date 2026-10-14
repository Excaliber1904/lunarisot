-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): warzone 2's barrier as TibiaWiki's spoiler tells it: "kill them 1 sqm in
-- front of the bars. If done properly the gates will be damaged. Do this 3 times in a short period and the wall will be
-- destroyed. Enter the teleport to face Gnomevil, but be fast as the wall regenerates itself to a previous damage stage
-- (not to full instantly)", and Warzone 2: "if a long time passes before another parasite is killed, the wall may
-- regenerate a stage". OTServBR's wall never regrew (a stage made by Game.createItem has no decay), a parasite killed in
-- the minute after the break counted again (the room was locked only when Gnomevil appeared: a second Gnomevil), and its
-- regrowth tested an undefined global `item`. A run is a token: a stage's regrowth, the break's timers and the reset act
-- only for the run that scheduled them. How long a stage holds is ours (no source gives it): WALL_REGROW_SECONDS.
local positionsWall = {
	{ x = 33098, y = 31979, z = 11 },
	{ x = 33098, y = 31978, z = 11 },
	{ x = 33098, y = 31977, z = 11 },
	{ x = 33098, y = 31976, z = 11 },
}
local WALL_FULL, WALL_LAST = 16169, 16171 -- the stages: 16169 whole, 16170, 16171 most damaged, then gone
local WALL_REGROW_SECONDS = 120
local BROKEN_SECONDS = 30 * 60 -- the boss room's half hour (warzoneConfig.resetRoom)

local wall = { stage = WALL_FULL, run = 0, brokenUntil = 0 }

-- every wall square to `stage` (nil: no wall)
local function setWall(stage)
	for i = 1, #positionsWall do
		local tile = Tile(positionsWall[i])
		if tile then
			for id = WALL_FULL, WALL_LAST do
				local piece = tile:getItemById(id)
				if piece and id ~= stage then
					piece:remove()
				end
			end
			if stage and not tile:getItemById(stage) then
				Game.createItem(stage, 1, positionsWall[i])
			end
		end
	end
	wall.stage = stage or WALL_LAST + 1
end

-- the wall's squares are cleared before it grows back: a player there steps two squares west, anything else goes
local function clearWallSquares()
	local spectators = Game.getSpectators(Position(33099, 31977, 11), false, false, 1, 1, 1, 2)
	for i = 1, #spectators do
		if spectators[i]:isPlayer() then
			local specPos = spectators[i]:getPosition()
			spectators[i]:teleportTo(Position(specPos.x - 2, specPos.y, specPos.z))
		else
			spectators[i]:getPosition():sendMagicEffect(CONST_ME_POFF)
			spectators[i]:remove()
		end
	end
end

-- one stage back after WALL_REGROW_SECONDS without a new hit, then the next, until the wall is whole
local function regrow(run)
	if wall.run ~= run or wall.stage <= WALL_FULL then
		return
	end
	if wall.stage > WALL_LAST then
		clearWallSquares()
	end
	setWall(math.min(wall.stage, WALL_LAST + 1) - 1)
	if wall.stage > WALL_FULL then
		addEvent(regrow, WALL_REGROW_SECONDS * 1000, run)
	end
end

local parasiteWarzone = CreatureEvent("ParasiteDeath")
function parasiteWarzone.onDeath(creature)
	local master = creature:getMaster()
	if not master or master:isPlayer() then
		return true
	end

	local pos = creature:getPosition()
	if pos.x ~= 33097 or pos.y > 31979 or pos.y < 31976 or pos.z ~= 11 then
		return true
	end

	local config = warzoneConfig.findByName("Gnomevil")
	if not config then
		return true
	end
	if config.locked or wall.brokenUntil > os.time() then
		creature:say("It seems that someone has already destroyed the walls in the last 30 minutes.", TALKTYPE_MONSTER_SAY)
		return true
	end

	wall.run = wall.run + 1
	local run = wall.run
	if wall.stage < WALL_LAST then
		setWall(wall.stage + 1)
		addEvent(regrow, WALL_REGROW_SECONDS * 1000, run)
		return true
	end

	-- the third hit: the wall is gone for the minute before Gnomevil, the room closed to further breaks for the half hour
	setWall(nil)
	wall.brokenUntil = os.time() + BROKEN_SECONDS
	addEvent(regrow, 60 * 1000, run)
	addEvent(warzoneConfig.spawnBoss, 60 * 1000, config.boss, config.bossResp)
	addEvent(warzoneConfig.resetRoom, BROKEN_SECONDS * 1000, config, "You were teleported out by the gnomish emergency device.", true)
	return true
end

parasiteWarzone:register()
