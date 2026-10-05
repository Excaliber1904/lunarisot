-- run.ps1 -Server 2 -Bots 1 -Seconds 20 p0e2_titles_b (right after p0e2_titles_a, no restart in between)
-- P0-E2 (2026-10-05), D1 (`i01-titles-load-first`): the second login kept every title's and badge's date and lists no
-- title twice. Reads what p0e2_titles_a recorded in the Lua global P0E2TitlesProbe.
local function readUnlocked(bot, scope)
	local kv = bot:kv():scoped(scope):scoped("unlocked")
	local out = {}
	for _, key in ipairs(kv:keys() or {}) do
		out[key] = kv:get(key)
	end
	return out
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local before = P0E2TitlesProbe
	if not t.check(before and before.titles ~= nil, "p0e2_titles_a ran before in this server run") then
		return t.done()
	end
	t.check(bot:getLastLoginSaved() ~= before.login, "this is a new login (" .. tostring(bot:getLastLoginSaved()) .. " after " .. tostring(before.login) .. ")")
	for _, scope in ipairs({ "titles", "badges" }) do
		local now = readUnlocked(bot, scope)
		for name, date in pairs(before[scope]) do
			t.check(now[name] == date, string.format("%s %s keeps its date %s (now %s)", scope:sub(1, -2), name, tostring(date), tostring(now[name])))
		end
	end
	local seen, dup = {}, {}
	for _, title in ipairs(bot:getTitles() or {}) do
		if seen[title.id] then
			table.insert(dup, title.name)
		end
		seen[title.id] = true
	end
	t.check(#dup == 0, "no title listed twice in the Cyclopedia list" .. (#dup > 0 and (": " .. table.concat(dup, ", ")) or ""))
	t.done()
end
