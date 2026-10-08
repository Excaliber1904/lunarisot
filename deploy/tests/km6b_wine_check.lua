-- (km6b_wine_setup's last step: see its header.) The wine used by GOD's real client beside Kematef's statue: TibiaWiki's
-- message, Kematef's sacrifice counted (the fifth statue of the parchment: bit 16), the step unchanged (one of seven),
-- the wine kept for the others. Then GOD as before.
local K = Storage.Quest.U12_20.KilmareshQuest
local OK = K.Oracle or {}
local MISSION_KEY, STATUES_KEY = OK.Mission or 46949, OK.Statues or 46950
local WINE = 36601
local POURED = "You pour out the sacramental wine in front of Kematef's statue." -- (TibiaWiki's spoiler)
local KEMATEF_BIT = 16
local SACRIFICES = 3

return function(t)
	local god = t.player
	local state = KM6B
	if not t.check(state ~= nil and state.godId == god:getId(), "km6b_wine_setup ran first") then
		return t.done()
	end
	local poured = 0
	for _, h in ipairs(state.heard) do
		if h == POURED then
			poured = poured + 1
		end
	end
	local bits = god:getStorageValue(STATUES_KEY)
	t.check(poured == 1 and bits == KEMATEF_BIT and god:getStorageValue(MISSION_KEY) == SACRIFICES and god:getItemCount(WINE) == state.wine + 1, string.format("beside Kematef's statue the client's use counts: %s (heard %d, statues %d, the wine kept: %s)", POURED, poured, bits, tostring(god:getItemCount(WINE) == state.wine + 1)))
	local back = state.putBack(state)
	KM6B = nil
	t.check(back, "GOD is as before (his place, his keys, his necklace, the wine and the Eye)")
	t.done()
end
