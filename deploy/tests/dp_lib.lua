-- Dawnport tests (P0-A2 Dawnport start, quest lane 1, 2026-10-05): shared helpers, loaded with
--   local DPT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dp_lib.lua")
-- Bot Tester 1 is a level 48 knight on the mainland: what Dawnport would do to a new character (a vocation change, a new
-- town, the training gear in its hands, a teleport off the island) is faked for the bot only and recorded, and every
-- fake is put back by DPT.undoAll() (also from the walkthrough's finish). Nothing here touches other players.
local DPT = {}
DPT.SRC = os.getenv("TIBIAOT_TEST_DIR") .. "/../n3/src/dawnport/"

-- every Dawnport storage (Storage.Dawnport.*, Storage.Quest.U10_55.Dawnport.*) and the dorm key's
DPT.KEYS = { Storage.Quest.Key.ID0010 }
for _, block in ipairs({ Storage.Dawnport, Storage.Quest.U10_55.Dawnport }) do
	for _, v in pairs(block) do
		if type(v) == "number" then
			DPT.KEYS[#DPT.KEYS + 1] = v
		end
	end
end

--- CipSoft's line that starts with `start` (said by `who`) in a file of deploy/n3/src/dawnport, with its following
--- parts (" ..." endings), joined with spaces as qw_lib and n3_lib hear a several-message answer.
--- The parts (messages) of that answer, as a list.
function DPT.parts(file, who, start)
	local lines = {}
	local f = assert(io.open(DPT.SRC .. file, "r"))
	for l in f:lines() do
		lines[#lines + 1] = l
	end
	f:close()
	local prefix = "^" .. who:gsub("%p", "%%%0") .. ": (.*)$"
	for i, l in ipairs(lines) do
		local text = l:match(prefix)
		if text and text:sub(1, #start) == start then
			local parts, j = { text }, i + 1
			while parts[#parts]:match("%.%.%.$") and lines[j] and lines[j]:match(prefix) do
				parts[#parts + 1] = lines[j]:match(prefix)
				j = j + 1
			end
			return parts
		end
	end
	error(string.format('no line of %s starting "%s" in %s', who, start, file))
end

function DPT.src(file, who, start)
	return table.concat(DPT.parts(file, who, start), " ")
end

--- An expect function for qw_lib: some answer equals `text` once the keyword braces ({yes}) are taken out.
function DPT.exact(text)
	return function(answers)
		for _, a in ipairs(answers) do
			if a:gsub("[{}]", "") == text then
				return true, a
			end
		end
		return false, string.format('expected "%s", got %s', text, #answers == 0 and "(nothing)" or table.concat(answers, " | "))
	end
end

local undo = {}

--- Replaces Player[name] for the bot only: fn(real, self, ...) answers; every other player gets the real method.
--- Returns the undo (DPT.undoAll() runs every one left).
function DPT.fake(bot, name, fn, class)
	class = class or Player
	local botId = bot:getId()
	local own, real = rawget(class, name), class[name]
	rawset(class, name, function(self, ...)
		if type(self) == "userdata" and self.getId and self:getId() == botId then
			return fn(real, self, ...)
		end
		return real(self, ...)
	end)
	local function back()
		rawset(class, name, own)
	end
	undo[#undo + 1] = back
	return back
end

--- Fakes a value for the bot (getLevel, getMoney, getBankBalance...).
function DPT.value(bot, name, value)
	return DPT.fake(bot, name, function()
		return value
	end)
end

--- Records the bot's teleports to the given squares instead of doing them (other teleports go through: the
--- walkthrough's own moves). Returns the list of recorded positions.
function DPT.recordTeleports(bot, squares)
	local went = {}
	local wanted = {}
	for _, p in ipairs(squares) do
		wanted[string.format("%d,%d,%d", p.x, p.y, p.z)] = true
	end
	DPT.fake(bot, "teleportTo", function(real, self, pos, ...)
		local key = string.format("%d,%d,%d", pos.x, pos.y, pos.z)
		if wanted[key] then
			went[#went + 1] = key
			return true
		end
		return real(self, pos, ...)
	end)
	return went
end

--- Puts every fake back (latest first).
function DPT.undoAll()
	for i = #undo, 1, -1 do
		pcall(undo[i])
		undo[i] = nil
	end
end

--- Saves the Dawnport storages; returns the restore (which also checks they are back).
function DPT.saveStorages(bot)
	local saved = {}
	for _, key in ipairs(DPT.KEYS) do
		saved[key] = bot:getStorageValue(key)
	end
	return function(b)
		local ok = true
		for key, value in pairs(saved) do
			b:setStorageValue(key, value)
			ok = ok and b:getStorageValue(key) == value
		end
		return ok
	end, saved
end

function DPT.clearStorages(bot)
	for _, key in ipairs(DPT.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

--- The script's handler of the given kind (t.capture loads the script without registering it).
function DPT.handler(t, path, kind, index)
	local n = 0
	for _, object in ipairs(t.capture(path)) do
		if object.kind == kind then
			n = n + 1
			if n == (index or 1) then
				return object
			end
		end
	end
end

return DPT
