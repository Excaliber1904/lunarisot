-- NPC-024: spell teachers' lists by level ("For level 300 I have {Restoration} for 500000 gold ...") quoted prices
-- although spells come with the level (D29, toggleLearnSpells = false). They now name the spells without prices and say
-- the spells come with the level (SpellTeaching.levelList, used by StdModule.say). Other texts stay as they are.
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
end

local TAIL = " Every spell of your vocation is yours once you reach its level, no teacher needed."

return function(t)
	t.check(SpellTeaching.isAutomatic(), "spells come with the level (toggleLearnSpells = false)")
	local cases = {
		{ "For level 8 I have {Find Person} for 80 gold, {Light} for free, {Light Healing} for free and {Wound Cleansing} for free.", "At level 8: {Find Person}, {Light}, {Light Healing} and {Wound Cleansing}." .. TAIL },
		{ "For level 17 I have {Destroy Field} Rune for 700 gold.", "At level 17: {Destroy Field} Rune." .. TAIL },
		{ "For level 45 I can teach you {Disintegrate} Rune for 900 gold.", "At level 45: {Disintegrate} Rune." .. TAIL },
		{ "I have spells for level {1}, {8} and {10}.", "I have spells for level {1}, {8} and {10}." },
		{ "Would you like to learn {light} magic spell for free?", "Would you like to learn {light} magic spell for free?" },
	}
	for i, case in ipairs(cases) do
		local got = SpellTeaching.levelList(case[1])
		t.check(got == case[2], string.format("text %d: %s", i, got))
	end
	-- a text of several messages (a table) comes back as it is (it once raised an error, so long answers vanished)
	local several = { "For level 8 I have {Light} for free. ...", "Second message." }
	local ok, got = pcall(SpellTeaching.levelList, several)
	t.check(ok and got == several, "a text of several messages is left alone: " .. tostring(ok and "same table" or got))

	local heard = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, npc, player, ...)
	end
	local home = t.player:getPosition()
	local function finish(t)
		NpcHandler.say = originalSay
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "Azalea"), "standing next to Azalea") then
		return finish(t)
	end
	t.talk({ "hi", "level", "300" }, function(t)
		local want = "At level 300: {Nature's Embrace} and {Restoration}." .. TAIL
		t.check(heard[#heard] == want, "Azalea, level 300: " .. tostring(heard[#heard]))
		local prices = false
		for _, line in ipairs(heard) do
			prices = prices or line:find("%d+ gold") ~= nil
		end
		t.check(not prices, "no gold price heard")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, finish)
	end, 900)
end
