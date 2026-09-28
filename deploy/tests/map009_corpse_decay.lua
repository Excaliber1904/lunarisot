-- MAP-009: these monsters' corpses decay away (their corpse ids had no items.xml entry, or decayed into ids the 15.11
-- client does not have, so every corpse stayed until the restart). Also a real corpse is created and seen to change.
local MONSTERS = { "Hellhunter Inferniarch", "Spellreaper Inferniarch", "Pirat Bombardier", "Pirat Mate", "Goggle Cake", "Nibblemaw",
	"Honey Elemental", "Chocolate Blob", "Cream Blob", "Fruit Drop", "Truffle", "Truffle Cook", "Angry Sugar Fairy", "Sugar Daddy",
	"Glooth Bomb", "Candy Horror", "Elder Bloodjaw" }

return function(t)
	for _, name in ipairs(MONSTERS) do
		local mt = MonsterType(name)
		local id = mt and mt:corpseId() or 0
		local chain, ok, steps = { id }, id ~= 0, 0
		while ok and id ~= 0 and steps < 10 do
			local it = ItemType(id)
			if it:getId() == 0 or it:getName() == "" or it:getDecayTime() <= 0 then
				ok = false
				break
			end
			id = it:getDecayId()
			chain[#chain + 1] = id
			steps = steps + 1
		end
		t.check(ok and id == 0, string.format("%s corpse decays away: %s", name, table.concat(chain, " > ")))
	end
	-- the real thing: a fresh Hellhunter Inferniarch corpse turns into its next stage after 10 seconds
	local pos = Position(33380, 31537, 11)
	local corpse = Game.createItem(49994, 1, pos)
	corpse:decay()
	t.after(12000, function(t)
		t.check(Tile(pos):getItemById(49994) == nil and Tile(pos):getItemById(49993) ~= nil, "a fresh Hellhunter Inferniarch corpse becomes its next stage after 10 s")
		local left = Tile(pos):getItemById(49993)
		if left then
			left:remove()
		end
		t.done()
	end)
end
