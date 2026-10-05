-- Seymour's destiny guess (Rookgaard Academy), all four for real: his random pick is forced to each vocation in turn
-- (math.random(1, 4) only), and each guess must be its exact line and stored (Storage.RookgaardDestiny). The paladin's
-- is our line, approved by the owner on 2026-10-05 (no source has the four guesses; Canary showed a placeholder); then
-- "destiny" again repeats it in his words. The storage and math.random are put back. Run: run.ps1 -Seconds 60 seymour1_destiny
local LINES = {
	"Hmmm, let me look at you. You got that intelligent sparkle in your eyes and you'd love to handle great power - that must be a future sorcerer!",
	"Hmmm, let me look at you. You have an aura of great wisdom and may have healing hands as well as a sense for the powers of nature - I think you're a natural born druid!",
	"Hmmm, let me look at you. Keen eyes, a steady hand and a strong sense of justice - you'd make a fine paladin!",
	"Hmmm, let me look at you. Strong and sturdy, with a determined look in your eyes - no doubt the knight profession would be suited for you!",
}
local NAMES = { "sorcerer", "druid", "paladin", "knight" }
local AGAIN = "Well, like I told you before, I really think you got that spirit of a paladin in you. But of course it's completely up to you!"

local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
	return false
end

return function(t)
	local heard = {}
	local originalSay = NpcHandler.say
	local realRandom = math.random
	local forced = nil
	NpcHandler.say = function(self, message, npc, player, ...)
		if player then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return originalSay(self, message, npc, player, ...)
	end
	-- every other call goes through unchanged, with exactly its own arguments: passing an explicit nil breaks
	-- math.random(n) and math.random() in every other script while the test runs (found the hard way)
	math.random = function(...)
		if forced and select("#", ...) == 2 then
			local a, b = ...
			if a == 1 and b == 4 then
				return forced
			end
		end
		return realRandom(...)
	end
	local home = t.player:getPosition()
	local destiny = t.player:getStorageValue(Storage.RookgaardDestiny)
	local restored = false
	local function restore()
		if restored then
			return
		end
		restored = true
		NpcHandler.say = originalSay
		math.random = realRandom
	end
	-- the fakes go away even if a step fails
	addEvent(restore, 50000)
	local function finish(t)
		restore()
		local p = Player(t.player:getId())
		if p then
			p:setStorageValue(Storage.RookgaardDestiny, destiny)
			p:teleportTo(home)
		end
		t.done()
	end
	local function has(line)
		for _, h in ipairs(heard) do
			if h == line then
				return true
			end
		end
		return false
	end
	local function guess(t, i)
		if i > 4 then
			return finish(t)
		end
		forced = i
		heard = {}
		t.player:setStorageValue(Storage.RookgaardDestiny, -1)
		-- "yes" first: his greeting asks whether he may sign you up as a student, and anything else gets his default answer
		t.talk({ "hi", "yes", "destiny", "yes" }, function(t)
			forced = nil
			t.check(has(LINES[i]) and t.player:getStorageValue(Storage.RookgaardDestiny) == i, string.format("the %s guess: its line, stored %d (%s)", NAMES[i], t.player:getStorageValue(Storage.RookgaardDestiny), heard[#heard] or "nothing heard"))
			local function nextGuess(t)
				t.player:say("bye", TALKTYPE_PRIVATE_PN)
				t.after(1600, function(t)
					guess(t, i + 1)
				end)
			end
			if i == 3 then
				-- a later talk: "destiny" again gets his reminder in his own words
				t.player:say("bye", TALKTYPE_PRIVATE_PN)
				t.after(1600, function(t)
					heard = {}
					t.talk({ "hi", "yes", "destiny" }, function(t)
						t.check(has(AGAIN), "asked again in a later talk, he repeats the paladin guess in his words (" .. (heard[#heard] or "nothing heard") .. ")")
						nextGuess(t)
					end, 900)
				end)
			else
				nextGuess(t)
			end
		end, 900)
	end
	if not t.check(standNextTo(t, "Seymour"), "standing next to Seymour") then
		return finish(t)
	end
	guess(t, 1)
end
