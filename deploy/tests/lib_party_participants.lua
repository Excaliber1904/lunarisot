-- Participants(player, true) (onDeathForParty: task and quest kill credit) gives credit to the party only with shared
-- experience active; it tested a misspelt variable, so every party member always got credit. Needs 1 bot.
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil and not t.player:getParty() and not bot:getParty(), "Bot Tester 1 is online, nobody is in a party") then
		return t.done()
	end
	local party = Party(t.player)
	party:addInvite(bot)
	party:addMember(bot)
	t.check(party:getMemberCount() == 1, "party of the god and the bot")
	party:setSharedExperience(false)
	local credited = {}
	onDeathForParty(nil, t.player, function(_, p)
		credited[#credited + 1] = p:getName()
	end)
	t.check(#credited == 1 and credited[1] == t.player:getName(), "without shared experience only the killer gets credit (" .. table.concat(credited, ", ") .. ")")
	party:disband()
	t.done()
end
