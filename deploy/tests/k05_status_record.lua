-- run.ps1 -Server 2 -Bots 5 -Seconds 25 k05_status_record   (deploy\tests\k05_status_record.ps1 runs it, records reset
-- to 0 first, and reads the status port during the run)
-- Engine chat K (2026-10-07), `k05-status-record` (launch kit chat finding (1)(a)), the cap: five bots and GOD log in
-- from one address, six characters, of which otservlist counts four (Canary's getPlayerStats: connected, active in the
-- last 15 minutes, at most 4 per address). The status port's own record (lunaris_status_record, k05) is then 4: never
-- above that count. Canary's players_record (the website's "Online Record" and the in-game record message, beside
-- their own count of every character) still counts all six. Before k05 the status port reported players_record (6);
-- the first k05 made players_record itself the filtered count (4), so the website's record fell below its own list.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	local players = Game.getPlayers()
	local perAddress, counted = {}, 0
	for _, player in ipairs(players) do
		local ip = player:getIp()
		if ip ~= 0 then
			perAddress[ip] = (perAddress[ip] or 0) + 1
		end
	end
	local addresses = 0
	for _, n in pairs(perAddress) do
		addresses = addresses + 1
		counted = counted + math.min(n, 4)
	end
	local record = KTest.count("SELECT CAST(`value` AS UNSIGNED) AS `n` FROM `server_config` WHERE `config` = 'players_record'")
	local statusRecord = KTest.count("SELECT CAST(`value` AS UNSIGNED) AS `n` FROM `server_config` WHERE `config` = 'lunaris_status_record'")
	t.log(#players .. " characters online from " .. addresses .. " address(es); otservlist counts " .. counted .. "; players_record " .. record .. ", the status port's record " .. statusRecord)
	-- (more than the 4 an address counts for; one bot client of the five may fail to log in without making the test wrong)
	t.check(#players >= 5 and addresses == 1, "five characters or more online from one address (five bots and GOD started)")
	t.check(record >= #players, "Canary's own record (players_record " .. record .. ") counts every character (" .. #players .. ")")
	t.check(statusRecord >= 1 and statusRecord <= counted, "the status port's record (" .. statusRecord .. ") is not above the count otservlist uses (" .. counted .. ")")
	t.done()
end
