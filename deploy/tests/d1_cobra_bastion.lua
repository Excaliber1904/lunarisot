-- Part D (2026-10-01): the way onto the Cobra Bastion island (data-otservbr-global/scripts/quests/grave_danger_quest/
-- cobra_bastion/actions_boat.lua), on the real map items: the boat (action id 30255 on the map) refuses a player below
-- level 250 and takes a level 250 player to the island, onto a free square; the hawser there (30256) brings anyone
-- back; the Cobra Bastion Moon Hunt is offered again. The level is shown to the script through a stand-in for Bot
-- Tester 1 (everything else is the real bot). Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 d1_cobra_bastion).
local BOAT, HAWSER = Position(33315, 32647, 6), Position(33384, 32626, 7)

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()

	local handlers = {}
	for _, c in ipairs(t.capture("data-otservbr-global/scripts/quests/grave_danger_quest/cobra_bastion/actions_boat.lua")) do
		for _, call in ipairs(c.calls) do
			if call[1] == "aid" then
				handlers[call[2]] = c.onUse
			end
		end
	end
	t.check(handlers[30255] and handlers[30256], "the script handles the boat (30255) and the hawser (30256)")

	local function mapItem(pos, actionId)
		local tile = Tile(pos)
		for _, item in ipairs(tile and tile:getItems() or {}) do
			if item:getActionId() == actionId then
				return item
			end
		end
	end
	-- the bot as the script sees it, at a chosen level
	local function atLevel(level)
		return setmetatable({}, {
			__index = function(_, key)
				if key == "getLevel" then
					return function()
						return level
					end
				end
				return function(_, ...)
					local p = Player(botId)
					return p[key](p, ...)
				end
			end,
		})
	end

	local messages = {}
	local realText = Player.sendTextMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == botId and type(text) == "string" then
			messages[#messages + 1] = text
		end
		return realText(self, kind, text, ...)
	end
	local function finish(t)
		Player.sendTextMessage = realText
		local p = Player(botId)
		if p then
			p:teleportTo(home)
		end
		t.done()
	end
	local function step(fn, nextStep)
		return function(t)
			local ok, err = pcall(fn)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				return finish(t)
			end
			if nextStep then
				t.after(1600, nextStep)
			else
				finish(t)
			end
		end
	end

	step(function()
		local boat = mapItem(BOAT, 30255)
		t.check(boat ~= nil, "the boat at the broken bridge carries action id 30255")
		local bridge = CobraBastionBoat.bridge[1]
		Player(botId):teleportTo(bridge)
		handlers[30255](atLevel(249), boat, bridge, nil, BOAT, false)
		t.check(Player(botId):getPosition() == bridge and messages[#messages] == "Only adventurers of level 250 or higher may sail to the Cobra Bastion.", "level 249: refused, stays (" .. tostring(messages[#messages]) .. ")")
	end, step(function()
		local boat = mapItem(BOAT, 30255)
		handlers[30255](atLevel(250), boat, CobraBastionBoat.bridge[1], nil, BOAT, false)
		local at = Player(botId):getPosition()
		t.check(at == CobraBastionBoat.island[1] or at == CobraBastionBoat.island[2], "level 250: on the island (" .. at:toString() .. ")")
		t.check(Tile(at):hasFlag(TILESTATE_PROTECTIONZONE), "the landing square is a protection zone")
	end, step(function()
		local hawser = mapItem(HAWSER, 30256)
		t.check(hawser ~= nil, "the hawser on the island carries action id 30256")
		handlers[30256](atLevel(8), hawser, Player(botId):getPosition(), nil, HAWSER, false)
		local at = Player(botId):getPosition()
		t.check(at == CobraBastionBoat.bridge[1] or at == CobraBastionBoat.bridge[2], "the hawser: back on the bridge at any level (" .. at:toString() .. ")")
		local hunt = MoonHunts.byId["cobra-bastion"]
		local closed = false
		for _, h in ipairs(MoonHunts.closed) do
			closed = closed or h.id == "cobra-bastion"
		end
		t.check(hunt ~= nil and not hunt.closed and not closed, "the Cobra Bastion Moon Hunt is offered again")
	end)))(t)
end
