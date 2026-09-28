-- VIP that ended stays ended across logins (data/libs/systems/vip.lua, Player.removeOutfitsForever). The engine saves
-- outfits as numbered storage keys and never deletes the old last keys when the list shrinks, so the VIP outfit taken
-- away at VIP's end came back at the next login (Bot Tester 10 had three saved copies of it). deploy/tests/
-- p2_payments.ps1 ends the bot's VIP on the website (vip_until = 0) and runs this at two logins in a row: the first
-- takes the VIP perks away, the second must not see them again.
local BOT = "Bot Tester 10"

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	local look = p:getSex() == PLAYERSEX_FEMALE and VipPerks.outfits[2] or VipPerks.outfits[1]
	t.check(not p:isVip(), "the account has no VIP")
	t.check(not p:hasOutfit(look), "no VIP outfit after login")
	t.check(not p:hasMount(VipPerks.mounts[1]), "no VIP mount after login")
	p:save()
	local saved = 0
	local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `player_storage` WHERE `player_id` = %d AND `key` > 10001000 AND `key` <= 10001500 AND (`value` >> 16) IN (%d, %d)", p:getGuid(), VipPerks.outfits[1], VipPerks.outfits[2]))
	if resultId then
		saved = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	t.check(saved == 0, "the saved outfits hold no VIP outfit (" .. saved .. " copies)")
	t.done()
end
