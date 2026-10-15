-- run.ps1 -Server 2 -Seconds 60 em05_store_floor (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m05 (the reward wall chat's finding (11), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A4): a
-- Store item carried out of its owner's house in a slot could be dropped on any square, and anyone could pick it up
-- there: "cannot be traded" bypassed. Game::checkMoveItemToCylinder checks a Store item that goes onto a square or into
-- a player's slots (a slot counts as its player's square) only when it comes out of a container; Game::playerMoveItem
-- keeps one on a house's floor in that house, and trades refuse them. In the owner's house a Store item may go from the
-- store inbox into a hand; out of the house, nothing stopped it from leaving the hand. Real Tibia keeps Store items to the
-- Store inbox, the depot, the inbox and the character's house (TibiaWiki "Your Store Inbox"). With m05 the check holds
-- wherever the item comes from: a Store item, or a container holding one, goes onto a square or into a slot only in a
-- house its mover owns.
-- The scripted client plays every move with the packets a player's client sends. The Store items are swords and a label
-- marked as Store items (ITEM_ATTRIBUTE_STORE, as the Store marks its items), put in place by the test as if carried
-- there (S1, S3, S4) or dropped there before m05 (S2).
-- S1: from the hand onto the tester's square outside any house: refused. S2: from that square into the hand: refused.
-- S3: from the hand onto the backpack (the backpack slot: the engine puts it into the backpack): refused outside a
-- house. S4: the backpack holding a Store label, from its slot onto the square: refused. S5, in a house the tester may
-- edit as its owner (the Community Manager group's CanEditHouses, set for the case only; no house changes hands):
-- square to square, square to hand, hand to square: allowed; S8, there too, from the hand onto the backpack's slot (into
-- the backpack): refused, no Store item goes into a bag (the container rule); S10, the same drop with the slot sent in
-- the 16 bits of a modified client (0x0103: the move takes its byte). S7, a player's whole path: in that house the client
-- takes a Store sword from the store inbox into the hand (allowed), the tester leaves the house with it, and the client
-- drops it on the street: refused; S9, then onto the store inbox's slot: back in the inbox, allowed. S11: a subowner of
-- the house (its list set for the case) drags a Store sword of the house's floor onto its own store inbox's slot:
-- refused. S6, the control: from the store inbox straight onto the floor outside a house: refused, as before.
-- On the engine before m05 (exe 79C7FE86) S1-S4, S8, S10, S11 and S7's drop fail; S5, S7's way into the hand, S9 and S6
-- pass on both (what must not change). m05's reviews found its first version refusing S9, its second letting S10 and
-- S11 through.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SWORD = 3264
local INBOX_CID = 12
local OWNER_GROUP = 5 -- community manager: CanEditHouses, so House::getHouseAccessLevel answers HOUSE_OWNER
local REFUSED = "This item cannot be moved there."
local NOT_POSSIBLE = "Sorry, not possible."

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil and not Tile(spot):getHouse(), "a quiet square near the temple, outside any house") then
		return t.done()
	end
	p:teleportTo(spot)
	if not t.check(p:getPosition() == spot, "the tester stands on the quiet square " .. spot:toString()) then
		return t.done()
	end
	if not t.check(p:getStoreInbox() ~= nil, "the tester has its store inbox") then
		return t.done()
	end
	local groupBefore = p:getGroup():getId()
	local editFlag = PlayerFlag_CanEditHouses or CanEditHouses

	-- two free squares side by side in a house nobody owns (S5): nothing on them but their ground; the nearest to the temple
	local function freeHouseSquares()
		local best
		for _, house in ipairs(Game.getHouses() or {}) do
			if house:getOwnerGuid() == 0 then
				local squares = {}
				for _, tile in ipairs(house:getTiles() or {}) do
					local pos = tile:getPosition()
					if tile:getGround() and #(tile:getItems() or {}) == 0 and not tile:getTopCreature() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) then
						squares[pos.x .. ":" .. pos.y .. ":" .. pos.z] = pos
					end
				end
				for _, pos in pairs(squares) do
					local east = squares[(pos.x + 1) .. ":" .. pos.y .. ":" .. pos.z]
					if east then
						local d = pos:getDistance(EM.CENTER) + (pos.z == EM.CENTER.z and 0 or 1000)
						if not best or d < best.d then
							best = { a = pos, b = east, d = d, house = house }
						end
					end
				end
			end
		end
		return best
	end

	local function tagged(item)
		return item and item:getCustomAttribute(EM.TAG) ~= nil
	end
	local function storeItem(item)
		item:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
		item:setCustomAttribute(EM.TAG, 1)
		return item
	end
	local function onSquare(pos)
		local tile = Tile(pos)
		for _, item in ipairs(tile and tile:getItems() or {}) do
			if tagged(item) then
				return item
			end
		end
		return nil
	end
	-- where the case's Store item is: "left" (the hand), "in the backpack" (worn), "inbox" (and its index), a square's
	-- name (on it, or in a container on it), or nil
	local function whereIs(tester, squares)
		if tagged(tester:getSlotItem(CONST_SLOT_LEFT)) then
			return "left"
		end
		local bp = tester:getSlotItem(CONST_SLOT_BACKPACK)
		if bp and bp:isContainer() then
			for _, item in ipairs(bp:getItems()) do
				if tagged(item) then
					return "in the backpack"
				end
			end
		end
		local box = tester:getStoreInbox()
		for index = 0, box:getSize() - 1 do
			if tagged(box:getItem(index)) then
				return "inbox", index
			end
		end
		for name, pos in pairs(squares) do
			if onSquare(pos) then
				return name
			end
		end
		return nil
	end
	local function cleanup(tester, squares)
		if tester then
			EM.clear(tester, spot)
			local box = tester:getStoreInbox()
			for index = box:getSize() - 1, 0, -1 do
				local item = box:getItem(index)
				if tagged(item) then
					item:remove()
				end
			end
		end
		for _, pos in pairs(squares) do
			local item = onSquare(pos)
			while item do
				item:remove()
				item = onSquare(pos)
			end
		end
	end
	-- a drag request: from a square or a slot, to a square or a slot
	local function drag(from, to, id)
		local fields = { id = id, count = 1 }
		if type(from) == "number" then
			fields.fromx, fields.fromy, fields.fromz, fields.stack = 65535, from, 0, 0
		else
			fields.fromx, fields.fromy, fields.fromz, fields.stack = from.x, from.y, from.z, 1
		end
		if type(to) == "number" then
			fields.tox, fields.toy, fields.toz = 65535, to, 0
		else
			fields.tox, fields.toy, fields.toz = to.x, to.y, to.z
		end
		return EM.send("move", fields)
	end

	local outside = { street = spot }
	local house
	local n
	local steps = {
		-- S1: a Store sword in the left hand (carried out of the owner's house); the client drops it on the tester's square
		function()
			local tester = EM.tester()
			cleanup(tester, outside)
			local ret = tester:addItemEx(storeItem(Game.createItem(SWORD, 1)), false, CONST_SLOT_LEFT)
			if not t.check(ret == RETURNVALUE_NOERROR and whereIs(tester, outside) == "left", "S1: a Store sword in the tester's left hand (" .. tostring(ret) .. ")") then
				return
			end
			n = drag(CONST_SLOT_LEFT, spot, SWORD)
			return 1500
		end,
		function()
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "left", "S1: dropped outside a house from a hand, the Store sword stays in the hand (" .. tostring(whereIs(tester, outside)) .. ")")
			t.check(EM.hasText(texts, REFUSED), "S1: the player reads \"" .. REFUSED .. "\" (" .. table.concat(texts, " | ") .. ")")
		end,
		-- S2: a Store sword lying on the tester's square (dropped there before m05); the client picks it up into the hand
		function()
			local tester = EM.tester()
			cleanup(tester, outside)
			local sword = Game.createItem(SWORD, 1, spot)
			if not t.check(sword ~= nil, "S2: a sword on the tester's square") then
				return
			end
			storeItem(sword)
			n = drag(spot, CONST_SLOT_LEFT, SWORD)
			return 1500
		end,
		function()
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "street", "S2: a Store sword outside a house cannot be picked up; it stays on the square (" .. tostring(whereIs(tester, outside)) .. ")")
			t.check(EM.hasText(texts, REFUSED), "S2: the player reads \"" .. REFUSED .. "\" (" .. table.concat(texts, " | ") .. ")")
		end,
		-- S3: a Store sword in the left hand, an empty backpack worn; the client drops the sword onto the backpack slot
		function()
			local tester = EM.tester()
			cleanup(tester, outside)
			if not t.check(EM.pack(tester, {}, 0) ~= nil, "S3: an empty backpack worn") then
				return
			end
			local ret = tester:addItemEx(storeItem(Game.createItem(SWORD, 1)), false, CONST_SLOT_LEFT)
			if not t.check(ret == RETURNVALUE_NOERROR and whereIs(tester, outside) == "left", "S3: a Store sword in the tester's left hand (" .. tostring(ret) .. ")") then
				return
			end
			n = drag(CONST_SLOT_LEFT, CONST_SLOT_BACKPACK, SWORD)
			return 1500
		end,
		function()
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "left", "S3: outside a house the Store sword does not go into the backpack; it stays in the hand (" .. tostring(whereIs(tester, outside)) .. ")")
			t.check(EM.hasText(texts, REFUSED), "S3: the player reads \"" .. REFUSED .. "\" (" .. table.concat(texts, " | ") .. ")")
		end,
		-- S4: the worn backpack holds a Store label; the client drops the backpack on the tester's square
		function()
			local tester = EM.tester()
			cleanup(tester, outside)
			local bp = EM.pack(tester, {}, 0)
			if not t.check(bp ~= nil, "S4: an empty backpack worn") then
				return
			end
			local label = bp:addItem(EM.FILLER, 1)
			if not t.check(label ~= nil, "S4: a label in the backpack") then
				return
			end
			storeItem(label)
			if not t.check(whereIs(tester, outside) == "in the backpack", "S4: the worn backpack holds the Store label (" .. tostring(whereIs(tester, outside)) .. ")") then
				return
			end
			n = drag(CONST_SLOT_BACKPACK, spot, EM.BACKPACK)
			return 1500
		end,
		function()
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "in the backpack", "S4: a backpack holding a Store item is not dropped outside a house; it stays worn (" .. tostring(whereIs(tester, outside)) .. ")")
			t.check(EM.hasText(texts, NOT_POSSIBLE), "S4: the player reads \"" .. NOT_POSSIBLE .. "\" (" .. table.concat(texts, " | ") .. ")")
			cleanup(tester, outside)
		end,
		-- S5: in a house the tester may edit as its owner: the Store sword moves on the house's floor and in and out of a hand
		function()
			local tester = EM.tester()
			house = freeHouseSquares()
			if not t.check(house ~= nil, "S5: two free squares side by side in a house nobody owns") then
				return
			end
			local near = Game.getSpectators(house.a, false, true, 2, 2, 2, 2)
			local group = Group(OWNER_GROUP)
			if not t.check(#near == 0, "S5: nobody stands by the house's squares (" .. #near .. ")") or not t.check(group ~= nil and editFlag ~= nil and group:hasFlag(editFlag), "S5: group " .. OWNER_GROUP .. " may edit houses") then
				house = nil
				return
			end
			tester:setGroup(group)
			tester:teleportTo(house.a)
			if not t.check(tester:getPosition() == house.a, "S5: the tester stands in the house " .. house.house:getName() .. " at " .. house.a:toString()) then
				return
			end
			local sword = Game.createItem(SWORD, 1, house.b)
			if not t.check(sword ~= nil, "S5: a sword on the house's square beside the tester") then
				return
			end
			storeItem(sword)
			n = drag(house.b, house.a, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, squares) == "a", "S5: in the owner's house, the Store sword moves from square to square, as before (" .. tostring(whereIs(tester, squares)) .. "; " .. table.concat(texts, " | ") .. ")")
			n = drag(house.a, CONST_SLOT_LEFT, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, squares) == "left", "S5: in the owner's house, the Store sword goes into the hand, as before (" .. tostring(whereIs(tester, squares)) .. "; " .. table.concat(texts, " | ") .. ")")
			n = drag(CONST_SLOT_LEFT, house.b, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, squares) == "b", "S5: in the owner's house, the Store sword goes from the hand onto the floor, as before (" .. tostring(whereIs(tester, squares)) .. "; " .. table.concat(texts, " | ") .. ")")
			cleanup(tester, squares)
			-- S8: in the house, a Store sword in the hand and an empty backpack worn; the client drops the sword onto the
			-- backpack's slot (the engine would put it into the backpack: no Store item goes into a bag, the house too)
			if not t.check(EM.pack(tester, {}, 0) ~= nil, "S8: an empty backpack worn") then
				return
			end
			local ret = tester:addItemEx(storeItem(Game.createItem(SWORD, 1)), false, CONST_SLOT_LEFT)
			if not t.check(ret == RETURNVALUE_NOERROR and whereIs(tester, squares) == "left", "S8: a Store sword in the tester's left hand (" .. tostring(ret) .. ")") then
				return
			end
			n = drag(CONST_SLOT_LEFT, CONST_SLOT_BACKPACK, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, squares) == "left", "S8: in the owner's house too, the Store sword does not go into the backpack; it stays in the hand (" .. tostring(whereIs(tester, squares)) .. ")")
			t.check(EM.hasText(texts, REFUSED), "S8: the player reads \"" .. REFUSED .. "\" (" .. table.concat(texts, " | ") .. ")")
			-- S10: the same drop sent as a modified client may send it, the slot's byte in a 16-bit field (0x0103: the move
			-- takes the byte, 3, the backpack's slot; m05's second version asked about slot 259, "the player itself"). Its own
			-- sword and backpack (S8's may be in the backpack on the engine before m05)
			cleanup(tester, squares)
			local bp = EM.pack(tester, {}, 0)
			local ret10 = tester:addItemEx(storeItem(Game.createItem(SWORD, 1)), false, CONST_SLOT_LEFT)
			if not t.check(bp ~= nil and ret10 == RETURNVALUE_NOERROR and whereIs(tester, squares) == "left", "S10: a Store sword in the hand, an empty backpack worn (" .. tostring(ret10) .. ")") then
				return
			end
			n = drag(CONST_SLOT_LEFT, 0x0100 + CONST_SLOT_BACKPACK, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, squares) == "left", "S10: sent as slot 0x0103, the Store sword does not go into the backpack either (" .. tostring(whereIs(tester, squares)) .. ")")
			t.check(EM.hasText(texts, REFUSED), "S10: the player reads \"" .. REFUSED .. "\" (" .. table.concat(texts, " | ") .. ")")
			cleanup(tester, squares)
			-- S7, a player's whole path: in the house, a Store sword from the store inbox into the hand (the client opens the inbox)
			local sword = tester:getStoreInbox():addItem(SWORD, 1)
			if not t.check(sword ~= nil, "S7: a Store sword in the store inbox") then
				return
			end
			storeItem(sword)
			n = EM.send("use", { x = 65535, y = CONST_SLOT_STORE_INBOX, z = 0, id = tester:getStoreInbox():getId(), stack = 0, index = INBOX_CID })
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local where, index = whereIs(tester, squares)
			if not t.check(where == "inbox", "S7: the sword is in the store inbox, which the client opened (" .. tostring(where) .. ")") then
				return
			end
			n = EM.send("move", { fromx = 65535, fromy = 64 + INBOX_CID, fromz = index, id = SWORD, stack = index, tox = 65535, toy = CONST_SLOT_LEFT, toz = 0, count = 1 })
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { a = house.a, b = house.b }
			local texts = EM.textsOf(n) or {}
			if not t.check(whereIs(tester, squares) == "left", "S7: in the owner's house, the Store sword goes from the store inbox into the hand, as before (" .. tostring(whereIs(tester, squares)) .. "; " .. table.concat(texts, " | ") .. ")") then
				return
			end
			-- out of the house with it, as on foot; then the client drops it on the street
			tester:setGroup(Group(groupBefore))
			tester:teleportTo(spot)
			if not t.check(tester:getPosition() == spot, "S7: the tester left the house with the sword in its hand") then
				return
			end
			n = drag(CONST_SLOT_LEFT, spot, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "left", "S7: carried out of the house, the Store sword is not dropped on the street; it stays in the hand (" .. tostring(whereIs(tester, outside)) .. ")")
			t.check(EM.hasText(texts, REFUSED), "S7: the player reads \"" .. REFUSED .. "\" (" .. table.concat(texts, " | ") .. ")")
			-- S9: outside the house, a Store sword in the hand (a new one: S7's may lie on the street on the engine before
			-- m05); the client drops it onto the store inbox's slot: it goes back into the inbox, as before
			cleanup(tester, outside)
			local ret = tester:addItemEx(storeItem(Game.createItem(SWORD, 1)), false, CONST_SLOT_LEFT)
			if not t.check(ret == RETURNVALUE_NOERROR and whereIs(tester, outside) == "left", "S9: a Store sword in the tester's left hand (" .. tostring(ret) .. ")") then
				return
			end
			n = drag(CONST_SLOT_LEFT, CONST_SLOT_STORE_INBOX, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "inbox", "S9: outside a house, the Store sword goes from the hand into the store inbox (its slot), as before (" .. tostring(whereIs(tester, outside)) .. "; " .. table.concat(texts, " | ") .. ")")
			cleanup(tester, outside)
			-- S11: a subowner of the house (its list, set for the case: the tester's own group) drags a Store sword of the
			-- house's floor onto its own store inbox's slot: refused (the owner's Store item; as into the inbox's window)
			house.house:setAccessList(SUBOWNER_LIST, EM.NAME)
			tester:teleportTo(house.a)
			if not t.check(tester:getPosition() == house.a, "S11: the tester, a subowner now, stands in the house") then
				return
			end
			local sword = Game.createItem(SWORD, 1, house.b)
			if not t.check(sword ~= nil, "S11: a Store sword on the house's square beside it") then
				return
			end
			storeItem(sword)
			n = drag(house.b, CONST_SLOT_STORE_INBOX, SWORD)
			return 1500
		end,
		function()
			if not house then
				return
			end
			local tester = EM.tester()
			local squares = { b = house.b }
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, squares) == "b", "S11: a subowner does not take the owner's Store sword into its store inbox; it stays on the floor (" .. tostring(whereIs(tester, squares)) .. ")")
			t.check(EM.hasText(texts, NOT_POSSIBLE), "S11: the player reads \"" .. NOT_POSSIBLE .. "\" (" .. table.concat(texts, " | ") .. ")")
			cleanup(tester, { a = house.a, b = house.b })
			tester:teleportTo(spot)
			house.house:setAccessList(SUBOWNER_LIST, "")
			n = EM.send("close", { cid = INBOX_CID })
			return 1500
		end,
		-- S6, the control: a Store sword from the store inbox straight onto the floor outside a house: refused, as before
		function()
			local tester = EM.tester()
			if tester:getGroup():getId() ~= groupBefore then
				tester:setGroup(Group(groupBefore))
			end
			if tester:getPosition() ~= spot then
				tester:teleportTo(spot)
			end
			cleanup(tester, outside)
			local sword = tester:getStoreInbox():addItem(SWORD, 1)
			if not t.check(sword ~= nil, "S6: a Store sword in the store inbox") then
				return
			end
			storeItem(sword)
			n = EM.send("use", { x = 65535, y = CONST_SLOT_STORE_INBOX, z = 0, id = tester:getStoreInbox():getId(), stack = 0, index = INBOX_CID })
			return 1500
		end,
		function()
			local tester = EM.tester()
			local where, index = whereIs(tester, outside)
			if not t.check(where == "inbox", "S6: the sword is in the store inbox, which the client opened (" .. tostring(where) .. ")") then
				return
			end
			n = EM.send("move", { fromx = 65535, fromy = 64 + INBOX_CID, fromz = index, id = SWORD, stack = index, tox = spot.x, toy = spot.y, toz = spot.z, count = 1 })
			return 1500
		end,
		function()
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(whereIs(tester, outside) == "inbox", "S6: from the store inbox straight to the floor: refused, as before (" .. tostring(whereIs(tester, outside)) .. "; " .. table.concat(texts, " | ") .. ")")
		end,
		-- the end: the test's items gone, the store inbox closed, the tester's group and square as they were
		function()
			local tester = EM.tester()
			if tester:getGroup():getId() ~= groupBefore then
				tester:setGroup(Group(groupBefore))
			end
			if tester:getPosition() ~= spot then
				tester:teleportTo(spot)
			end
			cleanup(tester, outside)
			if house then
				cleanup(nil, { a = house.a, b = house.b })
			end
			EM.send("close", { cid = INBOX_CID })
			t.check(whereIs(tester, outside) == nil and tester:getGroup():getId() == groupBefore, "the test's items are gone and the tester's group is " .. groupBefore .. " again")
			return 1200
		end,
		function()
			t.done()
		end,
	}
	EM.run(t, steps, 400)
end
