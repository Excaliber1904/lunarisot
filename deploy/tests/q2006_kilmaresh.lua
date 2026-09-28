-- MAP-016 / Q2-006: Kilmaresh Quest, Midnight Rituals and Alyxo's missions can be done. The tools, the omens and the
-- lyre bag are found on the map, the ingredient NPCs count the items, Kallimae's last report opens Alyxo's missions,
-- and Alyxo answers each report (her first block used to reset every later "yes").
local KQ = Storage.Quest.U12_20.KilmareshQuest
local DIR = "data-otservbr-global/scripts/quests/kilmaresh_quest/"
local KEYS = {
	KQ.Set.Ritual, KQ.Nine.Owl, KQ.Tem.Bleeds, KQ.Eleven.Basin, KQ.Twelve.Boss, KQ.Twelve.Bragrumol, KQ.Twelve.Mozradek,
	KQ.Twelve.Xogixath, KQ.Thirteen.Fafnar, KQ.Thirteen.Lyre, KQ.Thirteen.Presente, KQ.Eighth.Yonan,
}
local ITEMS = { 31327, 31328, 31431, 31447, 31572, 31445, 9651, 31325, 31333 }

local function registeredAt(object, pos)
	for _, call in ipairs(object.calls) do
		if call[1] == "position" and call[2] == pos then
			return true
		end
	end
	return false
end

-- uses the object at pos through the script (as the engine does for a position-registered action)
local function useAt(t, file, pos, itemId)
	local action = t.capture(DIR .. file)[1]
	local item = Tile(pos) and Tile(pos):getItemById(itemId)
	t.check(registeredAt(action, pos) and item ~= nil, string.format("%s: registered on %d,%d,%d where item %d is", file, pos.x, pos.y, pos.z, itemId))
	if item then
		local ok, err = pcall(action.onUse, t.player, item, pos, nil, pos, false)
		t.check(ok, file .. ": no Lua error " .. (ok and "" or tostring(err)))
	end
end

local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
	return false
end

-- runs the dialogues one after another: { npc, lines, before(t), check(t) }
local function dialogues(t, list, index, finish)
	local step = list[index]
	if not step then
		return finish(t)
	end
	if step.before then
		step.before(t)
	end
	if not t.check(standNextTo(t, step.npc), "standing next to " .. step.npc) then
		return finish(t)
	end
	t.talk(step.lines, function(t)
		step.check(t)
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1500, function(t) -- also keeps the engine's teleport rate limit happy
			dialogues(t, list, index + 1, finish)
		end)
	end, 800)
end

return function(t)
	local home = t.player:getPosition()
	local saved, counts = {}, {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end
	for _, id in ipairs(ITEMS) do
		counts[id] = t.player:getItemCount(id)
	end
	local function gained(id)
		return t.player:getItemCount(id) - counts[id]
	end

	-- the tools
	t.player:setStorageValue(KQ.Set.Ritual, 1)
	useAt(t, "actions_scissors.lua", Position(33873, 31446, 8), 1995)
	t.check(gained(31327) == 1 and t.player:getStorageValue(KQ.Set.Ritual) == 2, "sarcophagus gives the ritual scissors")
	useAt(t, "actions_peeler.lua", Position(33895, 31477, 7), 2471)
	t.check(gained(31328) == 1 and t.player:getStorageValue(KQ.Set.Ritual) == 3, "crate gives the bark peeler")

	-- the Midnight Pilgrimage
	t.player:setStorageValue(KQ.Nine.Owl, 1)
	useAt(t, "actions_coruja.lua", Position(33817, 31458, 7), 25507)
	t.check(t.player:getStorageValue(KQ.Nine.Owl) == 2, "owl found")
	useAt(t, "actions_sangra.lua", Position(33862, 31616, 7), 5783)
	t.check(t.player:getStorageValue(KQ.Tem.Bleeds) == 1, "bleeding sequoia found")
	useAt(t, "actions_basin.lua", Position(33865, 31442, 9), 31432)
	t.check(t.player:getStorageValue(KQ.Eleven.Basin) == 1 and gained(31431) == 1, "blood basin gives the golden symbol")

	-- the lyre bag (uid 57529 at startup, so it cannot be carried away)
	local bag = Tile(Position(33792, 31472, 9)):getItemById(2853)
	if t.check(bag ~= nil and bag:getUniqueId() == 57529, "lyre bag at 33792,31472,9 has uid 57529") then
		t.player:setStorageValue(KQ.Thirteen.Lyre, 2)
		local lyre = t.capture(DIR .. "actions_lyre.lua")[1]
		lyre.onUse(t.player, bag, bag:getPosition(), nil, bag:getPosition(), false)
		t.check(gained(31447) == 1 and t.player:getStorageValue(KQ.Thirteen.Lyre) == 3, "lyre bag gives the ivory lyre")
	end

	dialogues(t, {
		{ npc = "Yonan", lines = { "hi", "mission", "yes" }, before = function(t)
			t.player:setStorageValue(KQ.Eighth.Yonan, 2)
			t.player:addItem(9651, 3)
			t.player:addItem(31325, 1) -- 1 of the 12 veldt flowers
			t.player:addItem(31333, 10)
		end, check = function(t)
			t.check(t.player:getStorageValue(KQ.Eighth.Yonan) == 2, "Yonan refuses 1 veldt flower instead of 12")
		end },
		{ npc = "Yonan", lines = { "hi", "mission", "yes" }, before = function(t)
			t.player:addItem(31325, 11)
		end, check = function(t)
			t.check(t.player:getStorageValue(KQ.Eighth.Yonan) == 3 and gained(31325) == 0 and gained(9651) == 0 and gained(31333) == 0, "Yonan takes his full list")
		end },
		{ npc = "Kallimae", lines = { "hi", "mission", "yes" }, check = function(t)
			t.check(t.player:getStorageValue(KQ.Twelve.Boss) == 1 and gained(31572) == 1, "Kallimae takes the report: Alyxo's missions open (Twelve.Boss = 1)")
		end },
		{ npc = "Alyxo", lines = { "hi", "mission", "yes" }, check = function(t)
			t.check(t.player:getStorageValue(KQ.Twelve.Boss) == 2, "Alyxo gives the three demons (Boss = 2)")
		end },
		{ npc = "Alyxo", lines = { "hi", "mission", "yes", "mission", "yes" }, before = function(t)
			for _, key in ipairs({ KQ.Twelve.Bragrumol, KQ.Twelve.Mozradek, KQ.Twelve.Xogixath }) do
				t.player:setStorageValue(key, 2)
			end
		end, check = function(t)
			t.check(t.player:getStorageValue(KQ.Twelve.Boss) == 4 and t.player:getStorageValue(KQ.Thirteen.Presente) == 1, "Alyxo takes the demons report and gives the three tasks (Boss = 4)")
		end },
		{ npc = "Alyxo", lines = { "hi", "report", "yes" }, before = function(t)
			t.player:setStorageValue(KQ.Thirteen.Lyre, 3)
		end, check = function(t)
			t.check(t.player:getStorageValue(KQ.Thirteen.Lyre) == 4 and gained(31447) == 0, "Alyxo takes the ivory lyre (Lyre = 4)")
		end },
		{ npc = "Alyxo", lines = { "hi", "report", "yes" }, before = function(t)
			t.player:addItem(31445, 1)
		end, check = function(t)
			t.check(t.player:getStorageValue(KQ.Thirteen.Presente) == 3 and gained(31445) == 0, "Alyxo takes a small tortoise from loot (Presente = 3)")
		end },
	}, 1, function(t)
		for key, value in pairs(saved) do
			t.player:setStorageValue(key, value)
		end
		for id in pairs(counts) do
			if gained(id) > 0 then
				t.player:removeItem(id, gained(id))
			end
		end
		t.player:teleportTo(home)
		t.done()
	end)
end
