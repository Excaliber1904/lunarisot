-- MAP-006, in the game: stands the god next to the first Bounac chest; then the bot client opens it and
-- map006_ingame_check checks the reward. Run: run.ps1 -Seconds 8 map006_ingame_setup "@use 32411,32460,6,28827,1" map006_ingame_check
return function(t)
	MAP006_SAVED = { storage = t.player:getStorageValue(5000), count = t.player:getItemCount(9058), home = t.player:getPosition() }
	t.player:setStorageValue(5000, -1)
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local p = Position(32411 + d[1], 32460 + d[2], 6)
		t.player:teleportTo(p)
		if t.player:getPosition() == p then
			break
		end
	end
	t.log("god at " .. t.player:getPosition().x .. "," .. t.player:getPosition().y)
	t.done()
end
