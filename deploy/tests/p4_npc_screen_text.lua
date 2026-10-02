-- Lunaris Client: what an NPC says shows on the game screen without the braces of its keywords ("{sail}" -> "sail"),
-- word for word (owner 2026-10-02: Cornell showed "{sail? you today, to {Grimvale? or {Edron??"). The client is not in
-- this server: the test runs the client's own Lua (the same string library as the client's LuaJIT) against every NPC
-- line with keywords in the datapack:
--   * the fix deploy/ltc/fixes/npc-text-keywords.diff: its new code must show every line right, and its old code
--     (OTClient 4.1) must show Cornell's line as the owner saw it (proof the test sees the bug);
--   * every built client found (deploy/out/LunarisClient, deploy/out/dev/LunarisClient): has the fix, and its code
--     shows every line right on screen and highlights every keyword in the console.
-- NPC lines are read from the Lua files (string literals; pieces joined by ".." with a word for what goes between;
-- %s/%d as a word), so a line built at run time from other parts may differ. No bots (run.ps1 p4_npc_screen_text).
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local FIX = DEPLOY .. "/ltc/fixes/npc-text-keywords.diff"
local CLIENTS = { "out/LunarisClient", "out/dev/LunarisClient" } -- in deploy/
local NPC_COLOR = "#5FF7F7"

local function readFile(path)
	local file = io.open(path, "rb")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

local function listFiles(dir)
	local files = {}
	local pipe = io.popen('dir /s /b "' .. dir:gsub("/", "\\") .. '\\*.lua" 2>nul')
	for line in pipe:lines() do
		files[#files + 1] = line
	end
	pipe:close()
	return files
end

-- the string literals of a Lua file; literals joined by ".." become one line ("Word" for an expression between them)
local function literals(src)
	local out, chain, chainEnd = {}, nil, nil
	local i, n = 1, #src
	while true do
		i = src:find("[\"'%-%[]", i)
		if not i then
			break
		end
		local c = src:sub(i, i)
		if c == "-" then
			if src:sub(i, i + 1) == "--" then
				local level = src:match("^%-%-%[(=*)%[", i)
				local close = level and src:find("]" .. level .. "]", i, true)
				if level then
					i = (close or n) + #level + 2
				else
					i = (src:find("\n", i, true) or n) + 1
				end
			else
				i = i + 1
			end
		elseif c == "[" then
			local level = src:match("^%[(=*)%[", i)
			if level then
				local close = src:find("]" .. level .. "]", i, true) or n
				if chain then
					out[#out + 1] = chain
					chain = nil
				end
				out[#out + 1] = src:sub(i + #level + 2, close - 1)
				chainEnd = nil
				i = close + #level + 2
			else
				i = i + 1
			end
		else
			local j, buf = i + 1, {}
			while j <= n do
				local d = src:sub(j, j)
				if d == "\\" then
					local e = src:sub(j + 1, j + 1)
					buf[#buf + 1] = e == "n" and "\n" or e == "t" and "\t" or e
					j = j + 2
				elseif d == c or d == "\n" then
					break
				else
					local k = src:find("[\\\n" .. c .. "]", j) or n + 1
					buf[#buf + 1] = src:sub(j, k - 1)
					j = k
				end
			end
			local text = table.concat(buf)
			local gap = chainEnd and src:sub(chainEnd + 1, i - 1)
			if chain and gap:match("^%s*%.%.%s*$") then
				chain = chain .. text
			elseif chain and gap:match("^%s*%.%.[^\"'\n]-%.%.%s*$") then
				chain = chain .. "Word" .. text
			else
				if chain then
					out[#out + 1] = chain
				end
				chain = text
			end
			chainEnd = j
			i = j + 1
		end
	end
	if chain then
		out[#out + 1] = chain
	end
	return out
end

-- the keywords of a line, or nil when its braces do not pair up ("{" inside "{...}", a "}" without "{", no "}")
local function keywords(line)
	local found, open = {}, nil
	for pos = 1, #line do
		local c = line:sub(pos, pos)
		if c == "{" then
			if open then
				return nil
			end
			open = pos
		elseif c == "}" then
			if not open then
				return nil
			end
			found[#found + 1] = line:sub(open + 1, pos - 1)
			open = nil
		end
	end
	return not open and found or nil
end

-- what the screen must show: the line without its braces; a keyword is the text before a comma, trimmed (as the
-- console highlights it)
local function expected(line)
	local parts, pos = {}, 1
	while true do
		local open = line:find("{", pos, true)
		if not open then
			break
		end
		local close = line:find("}", open, true)
		local content = line:sub(open + 1, close - 1)
		local comma = content:find(",", 1, true)
		parts[#parts + 1] = line:sub(pos, open - 1)
		parts[#parts + 1] = (comma and comma > 1 and content:sub(1, comma - 1) or content):match("^%s*(.-)%s*$")
		pos = close + 1
	end
	parts[#parts + 1] = line:sub(pos)
	return table.concat(parts)
end

-- the code from "if isNpcMode then" to its "end" (8 spaces), from console.lua or from one side of the fix
local function npcBlock(text)
	local first = text:find("        if isNpcMode then\n", 1, true)
	local last = first and text:find("\n        end\n", first, true)
	return last and text:sub(first, last + 12) or nil
end

local function fixSides(diff)
	local old, new, hunk = {}, {}, false
	for line in (diff:gsub("\r\n", "\n")):gmatch("([^\n]*)\n") do
		local mark, rest = line:sub(1, 1), line:sub(2)
		hunk = hunk or line:sub(1, 2) == "@@"
		if hunk then
			if mark == " " or mark == "-" then
				old[#old + 1] = rest
			end
			if mark == " " or mark == "+" then
				new[#new + 1] = rest
			end
		end
	end
	return npcBlock(table.concat(old, "\n") .. "\n"), npcBlock(table.concat(new, "\n") .. "\n")
end

local function compile(source, env, name)
	local chunk, err = loadstring(source, "=" .. name)
	if not chunk then
		return nil, err
	end
	setfenv(chunk, env)
	return chunk()
end

-- the client's getHighlightedText (console highlighting) from its console.lua
local function highlighter(console)
	local first = console:find("function getHighlightedText(", 1, true)
	local last = first and console:find("\nend\n", first, true)
	if not last then
		return nil
	end
	local env = setmetatable({ showHighlightedUnderline = false }, { __index = _G })
	compile(console:sub(first, last + 4), env, "getHighlightedText")
	return env.getHighlightedText
end

-- the on-screen text for a line, through a block of the client's onTalk
local function screen(block, highlight)
	local env = setmetatable({ getHighlightedText = highlight }, { __index = _G })
	return compile("return function(message)\nlocal isNpcMode, speaktype = true, { color = '" .. NPC_COLOR .. "' }\nlocal staticText = { setColor = function() end }\nlocal staticMessage = message\n" .. block .. "\nreturn staticMessage\nend", env, "onTalk")
end

return function(t)
	-- 1. the NPC lines with keywords
	local lines, seen, files, odd = {}, {}, 0, {}
	for _, dir in ipairs({ DATA_DIRECTORY .. "/npc", CORE_DIRECTORY .. "/npclib", DATA_DIRECTORY .. "/lib", DATA_DIRECTORY .. "/scripts" }) do
		for _, path in ipairs(listFiles(dir)) do
			files = files + 1
			for _, text in ipairs(literals(readFile(path) or "")) do
				if text:find("[{}]") then
					text = text:gsub("%%[sdi]", "Word")
					if keywords(text) then
						if not seen[text] and #keywords(text) > 0 then
							seen[text] = true
							lines[#lines + 1] = text
						end
					elseif dir:find("/npc", 1, true) and not odd[text] then
						odd[text] = path:match("[^/\\]+$")
					end
				end
			end
		end
	end
	table.sort(lines)
	t.check(files > 2500 and #lines > 2000,string.format("%d files read: %d different NPC lines with keywords", files, #lines))
	local oddList = {}
	for text, file in pairs(odd) do
		oddList[#oddList + 1] = string.format("%s: %q", file, text)
	end
	table.sort(oddList)
	t.log(string.format("%d pieces in NPC files whose braces do not pair up (code, or a line split around a keyword)%s", #oddList, #oddList > 60 and ", the first 60:" or ":"))
	for i = 1, math.min(#oddList, 60) do
		t.log("  " .. oddList[i])
	end

	-- 2. the fix: the new code shows every line right; the old code shows Cornell's line as the owner saw it
	local diff = readFile(FIX)
	local oldBlock, newBlock = fixSides(diff or "")
	if not t.check(oldBlock and newBlock and oldBlock ~= newBlock, "the fix has OTClient's code and ours (" .. FIX .. ")") then
		return t.done()
	end
	local cornell = "Welcome on board, Bot Tester 1. Where can I {sail} you today, to {Grimvale} or {Edron}?"
	t.check(seen[cornell:gsub("Bot Tester 1", "|PLAYERNAME|")] == true, "Cornell's greeting is among the lines")

	local function run(block, highlight, label)
		local show, err = screen(block, highlight)
		if not show then
			t.check(false, label .. ": the code compiles (" .. tostring(err) .. ")")
			return nil
		end
		local wrong, lost, examples, lostExamples = 0, 0, {}, {}
		for _, line in ipairs(lines) do
			local ok, result = pcall(show, line)
			if not ok then
				lost = lost + 1
				if #lostExamples < 3 then
					lostExamples[#lostExamples + 1] = string.format("%q -> error %s", line, tostring(result))
				end
			elseif result ~= expected(line) then
				wrong = wrong + 1
				if #examples < 3 then
					examples[#examples + 1] = string.format("%q -> %q", line, result)
				end
			end
		end
		for _, example in ipairs(lostExamples) do
			examples[#examples + 1] = example
		end
		return show, wrong, lost, examples
	end

	-- OTClient 4.1's getHighlightedText (the old code calls it), from the first built client found
	local anyHighlight
	for _, dir in ipairs(CLIENTS) do
		local console = readFile(DEPLOY .. "/" .. dir .. "/modules/game_console/console.lua")
		anyHighlight = anyHighlight or (console and highlighter((console:gsub("\r\n", "\n"))))
	end
	if not t.check(anyHighlight ~= nil, "a built client to take getHighlightedText from") then
		return t.done()
	end

	local newShow, newWrong, newLost, newExamples = run(newBlock, anyHighlight, "the fix")
	t.check(newShow and newWrong == 0 and newLost == 0, string.format("with the fix every line shows right on screen (%d wrong, %d lost) %s", newWrong or -1, newLost or -1, table.concat(newExamples or {}, " | ")))
	local oldShow, oldWrong, oldLost, oldExamples = run(oldBlock, anyHighlight, "OTClient 4.1")
	if oldShow then
		t.log(string.format("OTClient 4.1 got %d of %d lines wrong on screen and lost %d (an error stops the whole message), e.g. %s", oldWrong, #lines, oldLost, table.concat(oldExamples, " | ")))
		local ok, result = pcall(oldShow, cornell)
		t.check(ok and result == "Welcome on board, Bot Tester 1. Where can I {sail? you today, to {Grimvale? or {Edron??", "OTClient 4.1 shows Cornell's line as the owner saw it: " .. tostring(result))
		local okQuiz, quizError = pcall(oldShow, "Would you {A}) say yes. {B}) say no.")
		t.check(not okQuiz, "OTClient 4.1 loses a line with a ) after a keyword, like the gnomes' test (" .. tostring(quizError) .. ")")
	end

	-- 3. odd lines through the fix
	local cases = {
		{ cornell, "Welcome on board, Bot Tester 1. Where can I sail you today, to Grimvale or Edron?" },
		{ "Say {yes}.", "Say yes." },
		{ "Would you {A}) say yes. {B}) say no.", "Would you A) say yes. B) say no." },
		{ "{a}{b}", "ab" },
		{ "It costs 100% {more} (really", "It costs 100% more (really" },
		{ "Ask about {trade} [and more", "Ask about trade [and more" },
		{ "Do you want {%1}? (yes)", "Do you want %1? (yes)" },
		{ "{ hi }", "hi" },
		{ "{word, other}", "word" },
		{ "{}", "" },
		{ "no keywords at all", "no keywords at all" },
		{ "an open {brace", "an open {brace" },
	}
	if newShow then
		for _, case in ipairs(cases) do
			local ok, result = pcall(newShow, case[1])
			t.check(ok and result == case[2], string.format("%q shows %q (%s)", case[1], case[2], tostring(result)))
		end
	end

	-- 4. every built client: has the fix; its own code shows every line right and highlights every keyword
	for _, dir in ipairs(CLIENTS) do
		local console = readFile(DEPLOY .. "/" .. dir .. "/modules/game_console/console.lua")
		if console then
			console = console:gsub("\r\n", "\n")
			local block = npcBlock(console)
			t.check(block == newBlock, dir .. ": the client has the fix")
			local highlight = highlighter(console)
			local show, wrong, lost, examples = run(block or "", highlight, dir)
			t.check(show and wrong == 0 and lost == 0, string.format("%s: every line shows right on screen (%d wrong, %d lost) %s", dir, wrong or -1, lost or -1, table.concat(examples or {}, " | ")))
			local missed = {}
			for _, line in ipairs(lines) do
				local ok, colored = pcall(highlight, line, NPC_COLOR, "#1f9ffe")
				for _, word in ipairs(keywords(line)) do
					local part = (word:find(",", 1, true) and word:sub(1, word:find(",", 1, true) - 1) or word):match("^%s*(.-)%s*$")
					if part ~= "" and not (ok and colored:find("[text-event]" .. string.char(1) .. part .. "[/text-event]", 1, true)) then
						missed[#missed + 1] = string.format("%q", line)
						break
					end
				end
			end
			t.check(#missed == 0, string.format("%s: the console highlights every keyword (%d lines missed) %s", dir, #missed, table.concat(missed, " | ", 1, math.min(#missed, 5))))
		else
			t.log(dir .. ": not built here, skipped")
		end
	end
	t.done()
end
