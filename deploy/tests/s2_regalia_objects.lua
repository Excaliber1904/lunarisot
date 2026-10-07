-- S2 step 1, 2026-10-07: the Phase Regalia's 26 objects (ids 64000-64025, deploy/assets/lunaris/regalia-*) are in the
-- server's appearances.dat as the clients have them: each loads under its id and its client name (a name that finds
-- exactly that id), on its slot, in its Market category (Canary takes the item's type from it), with forge
-- classification 4, and can be picked up and moved. Nothing else is read from items.xml here, so the test holds before
-- and after C4's step 4 adds their items.xml entries. No bot needed.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 s2_regalia_objects

-- fist weapons' Market category; Canary v3.6.1 has ITEM_TYPE_FIST in C++ but registers no Lua constant for it
local ITEM_TYPE_FIST_WEAPONS = 27

-- [id] = { name, Market category (= Canary's item type), slot bit or nil (weapons: their hands come from items.xml) }
local OBJECTS = {
	[64000] = { "zenith helm", ITEM_TYPE_HELMET, SLOTP_HEAD },
	[64001] = { "zenith plate", ITEM_TYPE_ARMOR, SLOTP_ARMOR },
	[64002] = { "zenith greaves", ITEM_TYPE_LEGS, SLOTP_LEGS },
	[64003] = { "ascendant coif", ITEM_TYPE_HELMET, SLOTP_HEAD },
	[64004] = { "ascendant mail", ITEM_TYPE_ARMOR, SLOTP_ARMOR },
	[64005] = { "ascendant leggings", ITEM_TYPE_LEGS, SLOTP_LEGS },
	[64006] = { "moonless cowl", ITEM_TYPE_HELMET, SLOTP_HEAD },
	[64007] = { "moonless robe", ITEM_TYPE_ARMOR, SLOTP_ARMOR },
	[64008] = { "moonless leggings", ITEM_TYPE_LEGS, SLOTP_LEGS },
	[64009] = { "waning circlet", ITEM_TYPE_HELMET, SLOTP_HEAD },
	[64010] = { "waning mantle", ITEM_TYPE_ARMOR, SLOTP_ARMOR },
	[64011] = { "waning sarong", ITEM_TYPE_LEGS, SLOTP_LEGS },
	[64012] = { "meridian mengu", ITEM_TYPE_HELMET, SLOTP_HEAD },
	[64013] = { "meridian tanko", ITEM_TYPE_ARMOR, SLOTP_ARMOR },
	[64014] = { "meridian hakama", ITEM_TYPE_LEGS, SLOTP_LEGS },
	[64015] = { "zenith blade", ITEM_TYPE_SWORD },
	[64016] = { "zenith longsword", ITEM_TYPE_SWORD },
	[64017] = { "zenith hatchet", ITEM_TYPE_AXE },
	[64018] = { "zenith greataxe", ITEM_TYPE_AXE },
	[64019] = { "zenith mace", ITEM_TYPE_CLUB },
	[64020] = { "zenith warhammer", ITEM_TYPE_CLUB },
	[64021] = { "ascendant bow", ITEM_TYPE_DISTANCE },
	[64022] = { "ascendant crossbow", ITEM_TYPE_DISTANCE },
	[64023] = { "moonless wand", ITEM_TYPE_WAND },
	[64024] = { "waning rod", ITEM_TYPE_WAND },
	[64025] = { "meridian claws", ITEM_TYPE_FIST_WEAPONS },
}

return function(t)
	local count = 0
	for id = 64000, 64025 do
		local want = OBJECTS[id]
		local name, category, slot = want[1], want[2], want[3]
		local it = ItemType(id)
		local loaded = it and it:getId() == id
		t.check(loaded, string.format("%d %s is loaded (got id %s)", id, name, tostring(it and it:getId())))
		if loaded then
			count = count + 1
			t.check(it:getName() == name, string.format("%d is named \"%s\" (got \"%s\")", id, name, it:getName()))
			local byName = ItemType(name)
			t.check(byName and byName:getId() == id, string.format("the name \"%s\" finds %d (got %s)", name, id, tostring(byName and byName:getId())))
			t.check(it:getType() == category, string.format("%s is in Market category %d (got %d)", name, category, it:getType()))
			if slot then
				t.check(bit.band(it:getSlotPosition(), slot) ~= 0, string.format("%s goes on its slot (slot bits %d)", name, it:getSlotPosition()))
			end
			t.check(it:isPickupable() and it:isMovable() and not it:isStackable(), string.format("%s can be picked up and moved, one at a time", name))
			-- the forge's classification is read from the appearances: a free item, removed at once
			local item = Game.createItem(id, 1)
			t.check(item ~= nil, string.format("%s can be created", name))
			if item then
				local ok, classification = pcall(item.getClassification, item)
				item:remove()
				t.check(ok and classification == 4, string.format("%s has forge classification 4 (got %s)", name, tostring(classification)))
			end
		end
	end
	t.check(count == 26, string.format("all 26 objects loaded (%d)", count))
	-- the next id is free: nothing of ours past the 26 by mistake
	local after = ItemType(64026)
	t.check(not after or after:getId() == 0, string.format("64026 is still free (got %s)", tostring(after and after:getId())))
	t.done()
end
