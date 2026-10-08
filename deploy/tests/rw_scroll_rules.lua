-- The temple teleport scroll's rules as real Tibia (the reward wall chat, 2026-10-08; TibiaWiki "Temple Teleport
-- Scroll": it cannot be used in a no-logout zone, nor with a logout block or a protection zone block). Every premium
-- player gets one a week since the reward lane's day 5 (e465a1de). The use script
-- (data-otservbr-global/scripts/actions/other/temple_scroll.lua) is loaded from disk with a stand-in for Action(), so an
-- old copy can be tested without a restart, and its onUse is called with Bot Tester 3 and a real scroll: in a
-- protection zone with a logout block (the code before teleported), on a no-logout square (the tile's flag stood in
-- for; the code before teleported), with no tile (stood in for), on the temple square itself (the code before used the
-- scroll up without a teleport), and with none of these (it teleports and the scroll is gone). Then, a second later
-- (the engine allows 10 teleports a second), the Store's temple teleport (data/libs/gamestore/purchases.lua, loaded
-- from disk; its offer text already said "does not work in no-logout zones") in the same cases: each refusal an error
-- with its text, which the Store turns into a refund (the code before charged on the temple square without a
-- teleport). Bot Tester 3's place, condition and the test's scroll are put back. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_scroll_rules
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

-- the script's onUse, from its file on disk
local function loadUse(path)
	local captured
	local env = setmetatable({
		Action = function()
			local action = {}
			function action.id() end
			function action.register() end
			captured = action
			return action
		end,
	}, { __index = _G })
	local chunk = assert(loadfile(path))
	setfenv(chunk, env)
	chunk()
	return captured and captured.onUse
end

-- a class method stood in for while fn runs, put back on every exit
local function with(class, name, standIn, fn)
	local real = rawget(class, name)
	rawset(class, name, standIn)
	local ok, err = pcall(fn)
	rawset(class, name, real)
	if not ok then
		error(err, 0)
	end
end

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local onUse = loadUse("data-otservbr-global/scripts/actions/other/temple_scroll.lua")
	if not t.check(onUse ~= nil, "the scroll's use script is loaded") then
		return t.done()
	end
	local pid = p:getId()
	local home = p:getPosition()
	local temple = p:getTown():getTemplePosition()
	local stand = Position(temple.x + 1, temple.y, temple.z) -- in the temple: a protection zone, not the temple square
	local said = {}
	local realCancel = Player.sendCancelMessage
	local function recordCancel(self, text, ...)
		if self:getId() == pid then
			said[#said + 1] = tostring(text)
		end
		return realCancel(self, text, ...)
	end
	local realHasFlag = Tile.hasFlag
	local function noLogoutHere(self, flag, ...)
		if flag == TILESTATE_NOLOGOUT and self:getPosition() == p:getPosition() then
			return true
		end
		return realHasFlag(self, flag, ...)
	end
	local creatureGetTile = Creature.getTile
	local function noTile(self, ...)
		if self:getId() == pid then
			return nil
		end
		return creatureGetTile(self, ...)
	end
	local fight = Condition(CONDITION_INFIGHT, CONDITIONID_DEFAULT)
	fight:setParameter(CONDITION_PARAM_TICKS, 60000)
	local scroll
	local function finish(t)
		p = Player("Bot Tester 3")
		if p then
			p:removeCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT)
			if scroll and scroll:getParent() then
				scroll:remove()
			end
		end
		-- (a moment for the teleport limit, then back where it was: a protection zone, or its temple)
		t.after(1600, function(t)
			local p2 = Player("Bot Tester 3")
			local tile = Tile(home)
			local back = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and home or temple
			if p2 then
				p2:teleportTo(back)
			end
			t.check(p2 and p2:getPosition() == back and not p2:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT), "Bot Tester 3 is back, with no logout block")
			t.done()
		end)
	end

	-- the scroll
	local function use()
		said = {}
		local ok, err = pcall(onUse, p, scroll, p:getPosition(), nil, p:getPosition(), false)
		if not ok then
			t.check(false, "error: " .. tostring(err))
		end
		return table.concat(said, " | ")
	end
	local ok, err = pcall(with, Player, "sendCancelMessage", recordCancel, function()
		p:teleportTo(stand)
		t.check(Tile(stand):hasFlag(TILESTATE_PROTECTIONZONE), "Bot Tester 3 stands in its temple (a protection zone)")
		scroll = p:getStoreInbox():addItem(25718, 1, INDEX_WHEREEVER, FLAG_NOLIMIT)

		p:addCondition(fight)
		local text = use()
		p:removeCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT)
		t.check(p:getPosition() == stand and scroll:getParent() ~= nil and text == "You can't use this when you're in a fight.",
			"a logout block in a protection zone: refused, the scroll kept (" .. text .. ")")

		with(Tile, "hasFlag", noLogoutHere, function()
			text = use()
		end)
		t.check(p:getPosition() == stand and scroll:getParent() ~= nil and text == "You can't use this here.", "a no-logout square: refused, the scroll kept (" .. text .. ")")

		with(Player, "getTile", noTile, function()
			text = use()
		end)
		t.check(p:getPosition() == stand and scroll:getParent() ~= nil and text == "You can't use this here.", "no tile: refused, the scroll kept (" .. text .. ")")

		p:teleportTo(temple)
		text = use()
		t.check(p:getPosition() == temple and scroll:getParent() ~= nil and text == "You can't use this here.", "on the temple square itself: no teleport, the scroll kept (" .. text .. ")")

		p:teleportTo(stand)
		text = use()
		t.check(p:getPosition() == temple and scroll:getParent() == nil, "none of these: to the temple, the scroll used (" .. p:getPosition():toString() .. ")")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
		return finish(t)
	end

	-- the Store's temple teleport, a second later
	t.after(1100, function(t)
		p = Player("Bot Tester 3")
		if not t.check(p ~= nil, "Bot Tester 3 is still online") then
			return t.done()
		end
		local storeTeleport = dofile("data/libs/gamestore/purchases.lua").processTempleTeleportPurchase
		local function buy()
			local bought, refusal = pcall(storeTeleport, p)
			return bought, type(refusal) == "table" and tostring(refusal.message) or tostring(refusal)
		end
		local okStore, errStore = pcall(function()
			p:teleportTo(stand)
			p:addCondition(fight)
			local bought, why = buy()
			p:removeCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT)
			t.check(not bought and why == "You can't use temple teleport in fight!" and p:getPosition() == stand, "the Store's temple teleport with a logout block in a protection zone: refused (" .. why .. ")")
			with(Tile, "hasFlag", noLogoutHere, function()
				bought, why = buy()
			end)
			t.check(not bought and why == "You can't use temple teleport here!" and p:getPosition() == stand, "on a no-logout square: refused (" .. why .. ")")
			with(Player, "getTile", noTile, function()
				bought, why = buy()
			end)
			t.check(not bought and why == "You can't use temple teleport here!" and p:getPosition() == stand, "with no tile: refused (" .. why .. ")")
			p:teleportTo(temple)
			bought, why = buy()
			t.check(not bought and why == "You can't use temple teleport here!" and p:getPosition() == temple, "on the temple square itself: refused, so refunded (" .. why .. ")")
			p:teleportTo(stand)
			bought, why = buy()
			t.check(bought and p:getPosition() == temple, "with none of these: to the temple (" .. p:getPosition():toString() .. ")")
		end)
		if not okStore then
			t.check(false, "error: " .. tostring(errStore))
		end
		finish(t)
	end)
end
