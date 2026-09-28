-- Phase 1: shared experience bonus (data/events/scripts/party.lua) is real Tibia's (tibia.com Support): +20% for one
-- vocation, +30% for two, +60% for three, +100% for four or five, whatever the party size. Canary's formula gave
-- parties of 4+ members 0.1 less. Canary runs events in their own Lua state, so the test loads the real file here.
return function(t)
	local before = {}
	for k in pairs(Party) do
		before[k] = true
	end
	local ok, err = pcall(dofile, "data/events/scripts/party.lua")
	if not t.check(ok, "loaded data/events/scripts/party.lua (" .. tostring(err) .. ")") then
		return t.done()
	end
	local cases = {
		-- vocations, party size, expected multiplier
		{ 1, 2, 1.2 },
		{ 1, 4, 1.2 },
		{ 1, 10, 1.2 },
		{ 2, 2, 1.3 },
		{ 2, 5, 1.3 },
		{ 3, 3, 1.6 },
		{ 3, 6, 1.6 },
		{ 4, 4, 2.0 },
		{ 4, 8, 2.0 },
	}
	for _, c in ipairs(cases) do
		local fake = {
			getUniqueVocationsCount = function()
				return c[1]
			end,
			getMemberCount = function()
				return c[2] - 1
			end,
		}
		local exp = 12000
		local got = Party.onShareExperience(fake, exp)
		local want = math.ceil(exp * c[3] / c[2])
		t.check(got == want, string.format("%d vocation(s), %d members: %d each (x%.1f; got %d)", c[1], c[2], want, c[3], got))
	end
	for k in pairs(Party) do
		if not before[k] then
			Party[k] = nil
		end
	end
	t.done()
end
