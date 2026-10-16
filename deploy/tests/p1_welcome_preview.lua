-- Tool: a preview for the owner run by hand (run.ps1 p1_welcome_preview), not a check (R1, 2026-10-16).
-- Shows the first-login welcome window (tibiaot_welcome.lua) to every online player who is not staff or a test bot,
-- e.g. for the owner to look at it without making a new character. Since 2026-10-07 (client chat 2) every button also
-- opens Customise Character, as after a first login: Cancel closes it.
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
