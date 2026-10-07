-- Killing in the Name of... (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/killing-in-the-name-of.md):
-- the Quest Log (lib/core/quests/catalog/011_killing_in_the_name_of.lua) against the tasks (lib/quests/
-- killing_in_the_name_of.lua). Every Grizzly Adams task has its mission (storage KILLSSTORAGE_BASE + id); its count
-- reads the key the kills write (KillCount + id: creaturescripts_monster_kill.lua; LAUNCH-PLAN finding (19) said the
-- log read keys nothing writes, which was wrong) and names the task's own total; the finished states name it too; and
-- no mission of the quest shows a negative count to a character who never killed one (unset keys are -1). Reads
-- only: a stand-in player answers the storage questions. No bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 kn_quest_log (lane 2: -Server 2)
return function(t)
	local ok, quest = pcall(dofile, DATA_DIRECTORY .. "/lib/core/quests/catalog/011_killing_in_the_name_of.lua")
	if not t.check(ok and type(quest) == "table" and type(quest.missions) == "table", "catalog 011 loads: " .. tostring(ok and "" or quest)) then
		return t.done()
	end
	local KILLS = Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.KillCount

	-- a stand-in player: every key answers `value`; the keys asked are noted
	local function standIn(value)
		local asked = {}
		local p = {}
		function p.getStorageValue(_, key)
			asked[#asked + 1] = key
			return value
		end
		return setmetatable(p, {
			__index = function()
				return function()
					return 0
				end
			end,
		}), asked
	end

	local function text(entry, player)
		if type(entry) == "function" then
			local fine, s = pcall(entry, player)
			return fine and tostring(s) or ("(error: " .. tostring(s) .. ")")
		end
		return entry
	end

	local function hasNumber(s, n)
		return (" " .. s .. " "):find("[^%d]" .. n .. "[^%d]") ~= nil
	end

	-- no negative count anywhere in the quest, for a character with nothing set
	local negative = {}
	for index, m in pairs(quest.missions) do
		local entries = { m.description }
		for _, state in pairs(m.states or {}) do
			entries[#entries + 1] = state
		end
		for _, e in ipairs(entries) do
			local s = text(e, standIn(-1))
			if s and ((" " .. s):find("[^%w]%-%d") or s:find("(error:", 1, true)) then
				negative[#negative + 1] = string.format("#%d %s: %s", index, m.name, s:sub(1, 80))
			end
		end
	end
	t.check(#negative == 0, "no mission shows a negative count (or an error) before the first kill" .. (#negative > 0 and (": " .. table.concat(negative, " | "):sub(1, 600)) or ""))

	-- every Grizzly Adams task: its mission, the key its count reads, its total
	local byStorage = {}
	for index, m in pairs(quest.missions) do
		if type(m.storageId) == "number" then
			byStorage[m.storageId] = byStorage[m.storageId] or { index = index, mission = m }
		end
	end
	local missing, wrongKey, wrongTotal, checked = {}, {}, {}, 0
	for id, task in ipairs(tasks.GrizzlyAdams) do
		local found = byStorage[KILLSSTORAGE_BASE + id]
		if not found then
			missing[#missing + 1] = task.raceName
		else
			checked = checked + 1
			local m = found.mission
			local states = m.states or {}
			local player, asked = standIn(7)
			local running = text(states[0], player) or ""
			if #task.creatures == 1 then
				-- one creature: "You already hunted 7/<total> ..." from KillCount + id
				if not (#asked == 1 and asked[1] == KILLS + id) then
					wrongKey[#wrongKey + 1] = string.format("%s reads %s (want %d)", task.raceName, table.concat(asked, ","), KILLS + id)
				end
				if not running:find("7/" .. task.killsRequired, 1, true) then
					wrongTotal[#wrongTotal + 1] = string.format("%s: \"%s\" (want 7/%d)", task.raceName, running, task.killsRequired)
				end
			elseif not hasNumber(running, task.killsRequired) then
				-- several creatures: their own counts, and the task's total in the text
				wrongTotal[#wrongTotal + 1] = string.format("%s: \"%s\" (want the total %d)", task.raceName, running, task.killsRequired)
			end
			for _, state in ipairs({ 1, 2 }) do
				local s = text(states[state], player)
				if s and not hasNumber(s, task.killsRequired) then
					wrongTotal[#wrongTotal + 1] = string.format("%s state %d: \"%s\" (want %d)", task.raceName, state, s, task.killsRequired)
				end
			end
		end
	end
	t.check(#missing == 0, string.format("every Grizzly Adams task has its Quest Log mission (%d checked)%s", checked, #missing > 0 and (", missing: " .. table.concat(missing, ", ")) or ""))
	t.check(#wrongKey == 0, "each single-creature mission counts from the key the kills write (KillCount + the task's id)" .. (#wrongKey > 0 and (": " .. table.concat(wrongKey, " | ")) or ""))
	t.check(#wrongTotal == 0, "each mission names its task's total" .. (#wrongTotal > 0 and (": " .. table.concat(wrongTotal, " | "):sub(1, 900)) or ""))
	t.done()
end
