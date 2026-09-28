-- NPC-003: no jeweller sells the bounty talisman (51978), an item the 15.11 client does not have; every other shop
-- item of these NPCs exists.
local npcs = { "augustin", "briasol", "carina", "chantalle", "edmund", "gail", "giri", "hanna", "ishina", "iwan", "jessica", "odemara", "oiriz", "talila", "tesha", "tezila", "valindara", "yonan" }

return function(t)
	for _, name in ipairs(npcs) do
		local config = t.npcConfig("data-otservbr-global/npc/" .. name .. ".lua")
		local bad = {}
		for _, item in ipairs(config.shop or {}) do
			local id = item.clientId or item.clientid
			if id == 51978 or not id or ItemType(id):getId() == 0 then
				bad[#bad + 1] = tostring(item.itemName or item.itemname) .. " (" .. tostring(id) .. ")"
			end
		end
		t.check(#config.shop > 0 and #bad == 0, name .. ": " .. #config.shop .. " shop items, unknown: " .. table.concat(bad, ", "))
	end
	t.done()
end
