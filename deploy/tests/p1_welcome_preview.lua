-- Shows the first-login welcome window (tibiaot_welcome.lua) to every online player who is not staff or a test bot,
-- e.g. for the owner to look at it without making a new character.
return function(t)
	local shown = {}
	for _, p in ipairs(Game.getPlayers()) do
		if not p:getGroup():getAccess() and not p:getName():find("^Bot Tester") then
			TibiaOTWelcome.window(p):sendToPlayer(p)
			shown[#shown + 1] = p:getName()
		end
	end
	t.check(#shown > 0, "welcome window shown to: " .. (#shown > 0 and table.concat(shown, ", ") or "nobody online"))
	t.done()
end
