-- The Lua fixes chat (2026-10-16, part C1; engine chat M's finding (213), Astra 03's (2)): a rule-violation report
-- (Player:onReportRuleViolation, data/events/scripts/player.lua) put the target name the client sends into its file's
-- path unchecked ("..\", "/", "\" and a NUL byte reached io.open), and its "already reported" check never matched
-- (Player(guid) is nil; the name with "_" against a file written with spaces). Canary 3.6.1 never reads the client's
-- report packet (0xF2, protocolgame.cpp), so this guards the day an engine change reads it. Outside the server, with
-- LuaJIT: io.open and FS.mkdir_p are stand-ins that record the paths. Run by lf_report_path.php:
--   luajit lf_report_path.lua <data/events/scripts/player.lua>
local playerFile = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- the report functions: from the first helper above onReportRuleViolation to that function's end
local f = assert(io.open(playerFile, "rb"))
local src = f:read("*a"):gsub("\r\n", "\n")
f:close()
local s = src:find("local function reportPath(", 1, true) or src:find("local function hasPendingReport(", 1, true)
local fn = assert(src:find("function Player:onReportRuleViolation(", 1, true), "no onReportRuleViolation")
local e = assert(src:find("\nend\n", fn, true))
assert(s and s < fn, "no report helper above onReportRuleViolation")

CORE_DIRECTORY = "C:/core"
MESSAGE_EVENT_ADVANCE = 19
REPORT_TYPE_BOT = 2
configKeys = { SERVER_NAME = "SERVER_NAME" }
configManager = { getString = function() return "LunarisOT" end }
Player = setmetatable({}, { __call = function() return nil end }) -- Player(guid): no creature has a guid as its id

local files, opened, made = {}, {}, {}
FS = { mkdir_p = function(path) made[#made + 1] = path end }
local realOpen = io.open
io.open = function(path, mode)
	opened[#opened + 1] = { path = path, mode = mode }
	if mode == "r" then
		if files[path] then
			return { close = function() end }
		end
		return nil
	end
	files[path] = files[path] or ""
	return {
		write = function(self, text)
			files[path] = files[path] .. text
		end,
		close = function() end,
	}
end
local realClose = io.close
io.close = function(file)
	if type(file) == "table" then
		return true
	end
	return realClose(file)
end
local realOutput, realWrite = io.output, io.write
local current
io.output = function(file)
	current = file
end
io.write = function(...)
	if current and current.write then
		for _, v in ipairs({ ... }) do
			current:write(tostring(v))
		end
	end
end

assert(loadstring(src:sub(s, e + 4), "=report"))()

local function reporter()
	local me = { messages = {} }
	function me:getName() return "Bot Tester" end
	function me:getGuid() return 14 end
	function me:sendTextMessage(_, text) self.messages[#self.messages + 1] = text end
	return me
end

local function report(target, kind)
	opened, made = {}, {}
	local me = reporter()
	local ok, err = pcall(Player.onReportRuleViolation, me, target, kind or 1, "Offensive Name", "comment", "translation")
	return ok, me.messages[#me.messages], err
end

local function anyPathHas(text)
	for _, o in ipairs(opened) do
		if o.path:find(text, 1, true) then
			return true
		end
	end
	for _, m in ipairs(made) do
		if m:find(text, 1, true) then
			return true
		end
	end
	return false
end

-- a normal report, then the same again
local ok, said = report("Some Player")
local path = "C:/core/reports/players/Bot_Tester-Some_Player-1.txt"
local written = false
for p, text in pairs(files) do
	written = written or (p:find("Some", 1, true) ~= nil and text:find("Target: Some Player", 1, true) ~= nil)
end
check(ok and written and said and said:find("Thank you for reporting Some Player", 1, true) ~= nil, "a report of \"Some Player\" is written and thanked (" .. tostring(said) .. ")")
check(files[path] ~= nil, "[dup] its file is " .. path .. " (the one the duplicate check reads)")
ok, said = report("Some Player")
check(ok and said == "Your report is being processed.", "[dup] the same report again: \"Your report is being processed.\" (" .. tostring(said) .. ")")
ok, said = report("Some Player", 3)
check(ok and said and said:find("Thank you", 1, true) ~= nil, "the same target for another reason: a report of its own")

-- targets that are not a character name never reach a path
for _, bad in ipairs({ "..\\..\\..\\config", "../../x", "Some/Player", "Some\\Player", "Bad\0Name", "", " ", "Name ", "A" .. string.rep("b", 29), "Robert'); DROP", "Joe2" }) do
	ok, said = report(bad)
	local shown = bad:gsub("%z", "\\0"):gsub("\\", "\\\\")
	check(ok and not anyPathHas(bad) and said == "There was an error when processing your report, please contact a gamemaster.", string.format("[path] the target %q is refused before any path is made (%s)", shown, tostring(said)))
end

-- a report never leaves Lua's default output on a closed file
check(current == nil, "[output] io.output is not left on the report's file")

io.open, io.close, io.output, io.write = realOpen, realClose, realOutput, realWrite
print("DONE")
