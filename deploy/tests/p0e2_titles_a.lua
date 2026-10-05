-- run.ps1 -Server 2 -Bots 1 -Seconds 20 p0e2_titles_a ; then (no restart in between) run.ps1 -Server 2 -Bots 1 -Seconds 20 p0e2_titles_b
-- P0-E2 (2026-10-05), engine finding (32) / D1 (`i01-titles-load-first`): a login must keep the dates of the titles and
-- badges a character already has, and never list one twice. Part a (first login): records Bot Tester 1's unlocked
-- titles and badges with their stored dates (KV titles.unlocked.<name>, badges.unlocked.<name>) in a Lua global;
-- part b (the next login, same server run) compares. Nothing is changed.
local function readUnlocked(bot, scope)
	local kv = bot:kv():scoped(scope):scoped("unlocked")
	local out = {}
	for _, key in ipairs(kv:keys() or {}) do
		out[key] = kv:get(key)
	end
	return out
end

local function duplicates(bot)
	local seen, dup = {}, {}
	for _, title in ipairs(bot:getTitles() or {}) do
		if seen[title.id] then
			table.insert(dup, title.name)
		end
		seen[title.id] = true
	end
	return dup
end

P0E2TitlesProbe = P0E2TitlesProbe or {}

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local titles, badges = readUnlocked(bot, "titles"), readUnlocked(bot, "badges")
	local n, m = 0, 0
	for name, date in pairs(titles) do
		n = n + 1
		t.log(string.format("title %s unlocked at %s", name, tostring(date)))
	end
	for name, date in pairs(badges) do
		m = m + 1
		t.log(string.format("badge %s unlocked at %s", name, tostring(date)))
	end
	t.check(n > 0, "the bot has titles to compare (" .. n .. "), badges: " .. m)
	local dup = duplicates(bot)
	t.check(#dup == 0, "no title listed twice in the Cyclopedia list" .. (#dup > 0 and (": " .. table.concat(dup, ", ")) or ""))
	P0E2TitlesProbe = { titles = titles, badges = badges, login = bot:getLastLoginSaved(), at = os.time() }
	t.log("recorded for p0e2_titles_b (login " .. tostring(P0E2TitlesProbe.login) .. ")")
	t.done()
end
