-- (km6b_wine_setup's second step: see its header.) The wine used by GOD's real client where no listed statue stands:
-- TibiaWiki BR's message, nothing counted, the wine kept. Then GOD beside Kematef's statue (Issavi's third floor, the
-- statue at 33933,31477,3) for the second "@use".
local K = Storage.Quest.U12_20.KilmareshQuest
local OK = K.Oracle or {}
local STATUES_KEY = OK.Statues or 46950
local WINE = 36601
local WRONG = "Sacrificing the wine here will not bestow the blessing of any Anuma on the amulet." -- (TibiaWiki BR)
local BESIDE = Position(33932, 31477, 3) -- west of Kematef's statue

return function(t)
	local god = t.player
	local state = KM6B
	if not t.check(state ~= nil and state.godId == god:getId(), "km6b_wine_setup ran first") then
		return t.done()
	end
	local wrong = 0
	for _, h in ipairs(state.heard) do
		if h == WRONG then
			wrong = wrong + 1
		end
	end
	t.check(wrong == 1 and god:getStorageValue(STATUES_KEY) == 0 and god:getItemCount(WINE) == state.wine + 1, string.format("where no listed statue stands the client's use says: %s (heard %d; nothing counted: %s; the wine kept: %s)", WRONG, wrong, tostring(god:getStorageValue(STATUES_KEY) == 0), tostring(god:getItemCount(WINE) == state.wine + 1)))
	god:teleportTo(BESIDE)
	t.check(god:getPosition() == BESIDE, "GOD beside Kematef's statue")
	t.done()
end
