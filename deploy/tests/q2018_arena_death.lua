-- Q2-018: Svargrond Arena, the death event is registered at login, and dying in the arena ends the attempt (pit
-- progress reset, the pending 10-minute kick cancelled).
local PIT = Storage.Quest.U8_0.BarbarianArena.PitDoor

return function(t)
	local login = t.capture("data-otservbr-global/scripts/creaturescripts/others/login_events.lua")[1]
	local registered = {}
	login.onLogin({ registerEvent = function(_, name)
		registered[name] = true
	end })
	t.check(registered.SvargrondArenaPlayerDeath, "SvargrondArenaPlayerDeath is registered at login")

	local death = t.capture("data-otservbr-global/scripts/quests/svargrond_arena/creaturescripts_player_death.lua")[1]
	local saved = t.player:getStorageValue(PIT)
	local cid = t.player:getId()
	t.player:setStorageValue(PIT, 3)
	local kicked = false
	SvargrondArena.kickEvents[cid] = { pitId = 3, eventId = addEvent(function()
		kicked = true
	end, 500) }
	local ok, err = pcall(death.onDeath, t.player)
	t.check(ok, "death: no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getStorageValue(PIT) == 0 and SvargrondArena.kickEvents[cid] == nil, "dying resets the pit progress and removes the kick")
	t.after(1000, function(t)
		t.check(not kicked, "the kick does not fire after the death")
		t.player:setStorageValue(PIT, saved)
		t.done()
	end)
end
