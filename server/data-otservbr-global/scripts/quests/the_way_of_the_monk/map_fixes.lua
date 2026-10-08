-- LunarisOT (P0-B, quest lane 2, 2026-10-05): The Way of the Monk's map as at 15.11 (truth sheet
-- deploy/quests/truth/the-way-of-the-monk.md, "Items and Positions"). Each fix checks the item it changes first and is
-- logged; a square that is not as expected is left alone and logged as a warning, so a later map change is never
-- overwritten. The main map is never edited (D-QC3).

-- Shrine 3, Respect (Tyrsung): the snow steps up to the plateau carry mountain wall pieces, so the shrine could not be
-- reached (Canary issue #4057). CipSoft's own 15.11 minimap (client/assets) shows all eleven squares as walkable snow;
-- the wall pieces would show grey.
-- Shrine 10, Eternity (Kilmaresh Mountains): the square a pilgrim levitates from and the one leading to it, the same.
local WALL_PIECES = {
	{ pos = Position(32412, 31280, 6), id = 6720 },
	{ pos = Position(32413, 31280, 6), id = 6723 },
	{ pos = Position(32413, 31279, 6), id = 6724 },
	{ pos = Position(32412, 31279, 5), id = 6723 },
	{ pos = Position(32412, 31278, 5), id = 6724 },
	{ pos = Position(32413, 31278, 5), id = 6723 },
	{ pos = Position(32413, 31277, 5), id = 6724 },
	{ pos = Position(32414, 31277, 5), id = 6723 },
	{ pos = Position(32412, 31277, 4), id = 6723 },
	{ pos = Position(32412, 31276, 4), id = 6724 },
	{ pos = Position(32413, 31276, 4), id = 6723 },
	{ pos = Position(33843, 31623, 4), id = 6719 },
	{ pos = Position(33843, 31624, 4), id = 6723 },
}

-- Shrine 9, Serenity (the Barkless trial grounds under Ab'Dendriel): its room's door was a locked key door no key opens.
-- TibiaWiki: the Barkless purification trial opens it (owner D-WM2): the quest door of the same wall (5131/5132), keyed to
-- the purification's storage, as the three other Barkless doors it opens (startup/tables/door_quest.lua).
local SERENITY_DOOR = { pos = Position(32767, 31525, 9), from = 5124, to = 5131 }

-- The Adventurers' Guild: the enhanced guarded crystal sphere to the Blue Valley, beside the Reward Shrine (TibiaWiki BR,
-- Crystal Server 4.1.7's 15.11 map); the square's action is blue_valley_teleport.lua's "adventurer".
local GUILD_SPHERE = { pos = Position(32203, 32303, 6), id = 50310 }
-- LunarisOT (P0-F, 2026-10-08): the quest audit (tools/quest-audit) reads this list: the sphere blocks its square once
-- placed below, so that square's Action (blue_valley_teleport.lua's "adventurer") may go by the square (lesson L63)
StartupItems = rawget(_G, "StartupItems") or {}
for i = #StartupItems, 1, -1 do -- (a reload of this file replaces its own entry)
	if StartupItems[i].by == "TheWayOfTheMonk.GUILD_SPHERE" then
		table.remove(StartupItems, i)
	end
end
StartupItems[#StartupItems + 1] = { itemId = GUILD_SPHERE.id, itemPos = GUILD_SPHERE.pos, by = "TheWayOfTheMonk.GUILD_SPHERE" }

local mapFixes = GlobalEvent("TheWayOfTheMonkMapFixes")

function mapFixes.onStartup()
	local T = TheWayOfTheMonk
	local done, already, skipped = 0, 0, 0
	local function skip(what, pos)
		skipped = skipped + 1
		logger.warn("[TibiaOT] The Way of the Monk map fixes: {} at {} is not as expected, left as it is", what, pos:toString())
	end

	for _, wall in ipairs(WALL_PIECES) do
		local tile = Tile(wall.pos)
		local item = tile and tile:getItemById(wall.id)
		if item then
			item:remove()
			done = done + 1
		elseif tile and tile:getGround() then
			already = already + 1
		else
			skip("a wall piece's square", wall.pos)
		end
	end

	-- the shrines are unlit until used (our map had the ten mainland shrines lit)
	for _, shrine in ipairs(T.SHRINES) do
		local tile = Tile(shrine.pos)
		local lit = tile and tile:getItemById(T.SHRINE_LIT)
		if lit then
			lit:transform(T.SHRINE_UNLIT)
			done = done + 1
		elseif tile and tile:getItemById(T.SHRINE_UNLIT) then
			already = already + 1
		else
			skip("shrine " .. shrine.name, shrine.pos)
		end
	end

	local doorTile = Tile(SERENITY_DOOR.pos)
	local door = doorTile and doorTile:getItemById(SERENITY_DOOR.from)
	local aid = Storage.Quest.U11_40.CultsOfTibia.Barkless.AccessDoor
	if door then
		door:transform(SERENITY_DOOR.to)
		local questDoor = doorTile:getItemById(SERENITY_DOOR.to)
		if questDoor then
			questDoor:setActionId(aid)
		end
		done = done + 1
	elseif doorTile and doorTile:getItemById(SERENITY_DOOR.to) and doorTile:getItemById(SERENITY_DOOR.to):getActionId() == aid then
		already = already + 1
	else
		skip("Serenity's door", SERENITY_DOOR.pos)
	end

	local sphereTile = Tile(GUILD_SPHERE.pos)
	if sphereTile and sphereTile:getItemById(GUILD_SPHERE.id) then
		already = already + 1
	elseif sphereTile and sphereTile:getGround() and #(sphereTile:getItems() or {}) == 0 and not sphereTile:getTopCreature() then
		if Game.createItem(GUILD_SPHERE.id, 1, GUILD_SPHERE.pos) then
			done = done + 1
		else
			skip("the Adventurers' Guild sphere", GUILD_SPHERE.pos)
		end
	else
		skip("the Adventurers' Guild sphere's square", GUILD_SPHERE.pos)
	end

	logger.info("[TibiaOT] The Way of the Monk map fixes: {} change(s) (Respect's and Eternity's ways, the shrines unlit, Serenity's door, the Adventurers' Guild sphere), {} already as 15.11, {} not as expected", done, already, skipped)

	-- (P0-B review; not a map fix, the quest's one startup check) the engine gives the 10 Wheel of Destiny points once
	-- ShrinesCount reaches monkQuestTotalShrines (player_wheel.cpp); Enpa-Deia Pema's report sets 11, so another value
	-- gives them too early or never
	local total = configManager.getNumber(configKeys.MONK_QUEST_TOTAL_SHRINES)
	if total ~= TheWayOfTheMonk.TOTAL then
		logger.error("[TibiaOT] monkQuestTotalShrines is {} in config.lua, The Way of the Monk needs {}: the Wheel of Destiny points would come {}", total, TheWayOfTheMonk.TOTAL, total < TheWayOfTheMonk.TOTAL and "before the report" or "never")
	end
	return true
end

mapFixes:register()
