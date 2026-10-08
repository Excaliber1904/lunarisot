-- A familiar comes with level 200, for premium only (the reward wall chat, 2026-10-08; TibiaWiki "Familiars"): the
-- advance event (data/scripts/creaturescripts/familiar/on_advance.lua) is loaded from disk in a sandbox (its
-- CreatureEvent stood in for), so an old copy can be tested without a restart, and called with Bot Tester 3 (a premium
-- sorcerer of level 8): a level advance below 200, a level lost by death (8 to 7), a skill's advance and a free
-- account's level 200 (Player's own isPremium stood in for, for one call) give no familiar (the code before unlocked one
-- and set its look at every advance of a premium character and at a free account's level 200; the next login took it
-- away again); a premium character's level 200 gives it. Bot Tester 3's familiar look and unlock are put back. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 15 sz_familiar_advance
local function loadAdvance(path)
	local captured
	local env = setmetatable({
		CreatureEvent = function()
			local event = {}
			function event.register() end
			captured = event
			return event
		end,
	}, { __index = _G })
	local chunk = assert(loadfile(path))
	setfenv(chunk, env)
	chunk()
	return captured and captured.onAdvance
end

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil and p:isPremium() and p:getLevel() < 200, "Bot Tester 3 is online, premium and below level 200") then
		return t.done()
	end
	local onAdvance = loadAdvance("data/scripts/creaturescripts/familiar/on_advance.lua")
	local familiar = FAMILIAR_ID[p:getVocation():getBaseId()]
	if not t.check(onAdvance ~= nil and familiar ~= nil, "the advance event and the vocation's familiar") then
		return t.done()
	end
	local look, had = p:getFamiliarLooktype(), p:hasFamiliar(familiar.id)
	local function unlocked()
		return p:hasFamiliar(familiar.id) and not had or p:getFamiliarLooktype() ~= look
	end
	local function putBack()
		p:setFamiliarLooktype(look)
		if not had and p:hasFamiliar(familiar.id) then
			p:removeFamiliar(familiar.id)
		end
	end
	local ok, err = pcall(function()
		onAdvance(p, SKILL_LEVEL, 8, 9)
		t.check(not unlocked(), "a level advance below 200: no familiar")
		putBack()
		onAdvance(p, SKILL_LEVEL, 8, 7)
		t.check(not unlocked(), "a level lost by death (8 to 7): no familiar")
		putBack()
		onAdvance(p, SKILL_SWORD, 10, 11)
		t.check(not unlocked(), "a skill's advance: no familiar")
		putBack()
		-- (a free account: Player's own isPremium stood in for, for this one call)
		local isPremium = rawget(Player, "isPremium")
		rawset(Player, "isPremium", function(self)
			if self:getId() == p:getId() then
				return false
			end
			return isPremium(self)
		end)
		local okFree, errFree = pcall(onAdvance, p, SKILL_LEVEL, 199, 200)
		rawset(Player, "isPremium", isPremium)
		assert(okFree, errFree)
		t.check(not unlocked(), "level 200 of a free account: no familiar")
		putBack()
		onAdvance(p, SKILL_LEVEL, 199, 200)
		t.check(p:hasFamiliar(familiar.id) and p:getFamiliarLooktype() == familiar.id, "level 200, premium: the familiar")
	end)
	putBack()
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	t.check(p:getFamiliarLooktype() == look and p:hasFamiliar(familiar.id) == had, "Bot Tester 3's familiar look and unlock as before")
	t.done()
end
