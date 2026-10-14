-- The /i tests (playtest chat C, part C2, 2026-10-14; deploy/tests/gi_create_item.ps1 runs them):
--   local GI = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gi_lib.lua")
-- GOD types each case's real "/i ..." between gi_setup and gi_check (run.ps1's "@say", GOD's own client): /i is a god
-- command (its account type). gi_precheck runs first, alone: GOD carries none of the two test items, nothing marked and
-- no empty backpack inside his bags, and his main backpack has a free place; only then does the runner say anything,
-- and the run is "armed": every test item, empty backpack and marked item found from then on is the run's own. gi_setup
-- arranges GOD's bags for the next case with items of its own (marked "gi-test": a bag or a quiver, labels that fill
-- free places) and records GOD's messages; gi_check counts where the test item went, compares the message, and takes
-- away everything the case added, also when its setup stopped half-way. GOD's own items are never moved or changed;
-- his position is not changed (the items "at your feet" land on his square and are taken away again).
-- The edge cases (capacity, no backpack, nan, a full square, squares that pass items on) run without a server:
-- deploy/tests/gi_create_item_logic.php.
local GI = {}

GI.TAG = "gi-test"
GI.STACKABLE = 238 -- great mana potion (stackable, 100 a stack)
GI.SINGLE = 2817 -- blank parchment (not stackable, worn in no slot: only a bag or the floor takes it)
GI.BAG = 2853 -- a bag: 8 places
GI.QUIVER = 35562 -- a quiver: 6 places, ammunition only
GI.LABEL = 3507 -- a label (not stackable): fills a free place
GI.STATE = "GiTestState" -- the global the cases share between gi_setup and gi_check

-- The cases, in the order gi_create_item.ps1 says their commands. room: "bags" = GOD's main backpack full and a bag of the
-- test's inside it with its 8 places free; "none" = every free place in GOD's bags filled; "one" = exactly one free
-- place left in his bags; "quiver" = a quiver of the test's with its 6 places free, and one free place elsewhere.
-- expect: how many test items in his bags and on his square, and the message.
GI.CASES = {
	{
		say = "/i great mana potion, 500", room = "bags", id = GI.STACKABLE,
		bags = 500, feet = 0, message = "Made 500 great mana potions: 500 in your bags.",
		why = "a full main backpack with room in a bag inside it (the owner's case: Canary made nothing)",
	},
	{
		say = "/i great mana potion, 300", room = "none", id = GI.STACKABLE,
		bags = 0, feet = 300, message = "Made 300 great mana potions: 300 at your feet.",
		why = "no room anywhere: the stacks go onto GOD's square, and he is told",
	},
	{
		say = "/i great mana potion, 250", room = "one", id = GI.STACKABLE,
		bags = 250, feet = 0, message = "Made 250 great mana potions: 250 in your bags (1 new backpack).",
		why = "one free place and three stacks: a new backpack in that place holds them",
	},
	{
		say = "/i great mana potion 120", room = "bags", id = GI.STACKABLE,
		bags = 120, feet = 0, message = "Made 120 great mana potions: 120 in your bags.",
		why = "a count written without the comma",
	},
	{
		say = "/i blank parchment, 2", room = "none", id = GI.SINGLE,
		bags = 0, feet = 2, message = "Made 2 blank parchments: 2 at your feet.",
		why = "a non-stackable item with no room: on GOD's square (as Canary did), now with the message",
	},
	{
		say = "/i great mana potion, 500", room = "quiver", id = GI.STACKABLE,
		bags = 500, feet = 0, message = "Made 500 great mana potions: 500 in your bags (1 new backpack).",
		why = "a quiver takes no potions: its places don't count, and the one free place becomes a new backpack",
	},
	{
		say = "/i great mana potion, 50001", room = "bags", id = GI.STACKABLE,
		bags = 0, feet = 0, message = "At most 50000 at once.",
		why = "more than 500 stacks: refused, nothing made",
	},
}

function GI.god()
	return Player("GOD")
end

--- GOD's containers, the main backpack first, then the bags inside it, breadth first.
function GI.containers(p)
	local list = {}
	local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
	if bp and bp:isContainer() then
		list[1] = bp
	end
	local i = 1
	while list[i] do
		for _, inner in ipairs(list[i]:getItems(false)) do
			if inner:isContainer() then
				list[#list + 1] = inner
			end
		end
		i = i + 1
	end
	return list
end

--- How many of item `id` GOD carries (every container, every slot) and how many lie on his square.
function GI.count(p, id)
	local carried = 0
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = p:getSlotItem(slot)
		if item and item:getId() == id then
			carried = carried + item:getCount()
		end
	end
	for _, container in ipairs(GI.containers(p)) do
		for _, item in ipairs(container:getItems(false)) do
			if item:getId() == id then
				carried = carried + item:getCount()
			end
		end
	end
	local onSquare = 0
	local tile = Tile(p:getPosition())
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getId() == id then
			onSquare = onSquare + item:getCount()
		end
	end
	return carried, onSquare
end

--- Fills free places with marked labels: every one but `leave`, in no container marked "keep" (the case's own bag);
--- returns how many it added.
function GI.fill(p, leave)
	local containers = {}
	local free = 0
	for _, container in ipairs(GI.containers(p)) do
		if container:getCustomAttribute(GI.TAG) ~= "keep" then
			containers[#containers + 1] = container
			free = free + container:getCapacity() - container:getSize()
		end
	end
	local toFill = free - (leave or 0)
	local added = 0
	for _, container in ipairs(containers) do
		while toFill > 0 and container:getSize() < container:getCapacity() do
			local label = Game.createItem(GI.LABEL, 1)
			label:setCustomAttribute(GI.TAG, "label")
			if container:addItemEx(label) ~= RETURNVALUE_NOERROR then
				break
			end
			added = added + 1
			toFill = toFill - 1
		end
	end
	return added
end

--- The free places in GOD's bags.
function GI.free(p)
	local free = 0
	for _, container in ipairs(GI.containers(p)) do
		free = free + container:getCapacity() - container:getSize()
	end
	return free
end

--- Empty plain backpacks inside GOD's bags (gi_setup finds none before a case; /i's new ones are empty once their stacks
--- are taken away).
function GI.emptyBackpacks(p)
	local list = {}
	for i, container in ipairs(GI.containers(p)) do
		if i > 1 and container:getId() == 2854 and container:getSize() == 0 and not container:getCustomAttribute(GI.TAG) then
			list[#list + 1] = container
		end
	end
	return list
end

--- Everything marked "gi-test" in GOD's bags, in breadth-first order (so the deepest come last).
function GI.marked(p)
	local marked = {}
	for _, container in ipairs(GI.containers(p)) do
		for _, item in ipairs(container:getItems(false)) do
			if item:getCustomAttribute(GI.TAG) then
				marked[#marked + 1] = item
			end
		end
	end
	return marked
end

--- What must hold before a run says any "/i": GOD carries none of the test items (none on his square either), nothing
--- marked and no empty backpack inside his bags, and his main backpack has a free place (for a case's bag or quiver).
--- Logs a check for each; true when all hold.
function GI.precheck(t, p)
	local carriedA, squareA = GI.count(p, GI.STACKABLE)
	local carriedB, squareB = GI.count(p, GI.SINGLE)
	local ok = t.check(carriedA + squareA + carriedB + squareB == 0, "GOD carries no great mana potion and no blank parchment (none on his square either)")
	ok = t.check(#GI.marked(p) == 0 and #GI.emptyBackpacks(p) == 0, "nothing marked and no empty backpack inside GOD's bags") and ok
	local main = p:getSlotItem(CONST_SLOT_BACKPACK)
	ok = t.check(main ~= nil and main:isContainer() and main:getSize() < main:getCapacity(), "GOD's main backpack has a free place") and ok
	ok = t.check(ItemType(GI.STACKABLE):isStackable() and not ItemType(GI.SINGLE):isStackable() and not ItemType(GI.LABEL):isStackable() and ItemType(GI.QUIVER):isQuiver(), "the test items are as the cases assume (great mana potions stack; blank parchments and labels don't; the quiver is a quiver)") and ok
	return ok
end

--- Takes away everything the case added: every test item in GOD's bags and on his square (he had none), the empty
--- backpacks /i made, and everything marked (deepest first, so a marked bag goes after what it holds).
function GI.clean(p)
	local removed = 0
	-- a worn one too (an item /i made can land in an empty slot)
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = p:getSlotItem(slot)
		if item and (item:getId() == GI.STACKABLE or item:getId() == GI.SINGLE) then
			item:remove()
			removed = removed + 1
		end
	end
	for _, container in ipairs(GI.containers(p)) do
		for _, item in ipairs(container:getItems(false)) do
			if item:getId() == GI.STACKABLE or item:getId() == GI.SINGLE then
				item:remove()
				removed = removed + 1
			end
		end
	end
	local tile = Tile(p:getPosition())
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getId() == GI.STACKABLE or item:getId() == GI.SINGLE then
			item:remove()
			removed = removed + 1
		end
	end
	-- (again until none is left: a new backpack can hold another one, which only then is empty)
	local empty, rounds = GI.emptyBackpacks(p), 0
	while #empty > 0 and rounds < 20 do
		for i = #empty, 1, -1 do
			empty[i]:remove()
			removed = removed + 1
		end
		empty, rounds = GI.emptyBackpacks(p), rounds + 1
	end
	local marked = GI.marked(p)
	for i = #marked, 1, -1 do
		marked[i]:remove()
		removed = removed + 1
	end
	return removed
end

--- Records GOD's messages (sendTextMessage, sendCancelMessage) while a case runs; returns the restore function.
function GI.recordMessages(godId, into)
	local realText, realCancel = Player.sendTextMessage, Player.sendCancelMessage
	local ownText, ownCancel = rawget(Player, "sendTextMessage"), rawget(Player, "sendCancelMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == godId then
			into[#into + 1] = tostring(text)
		end
		return realText(self, kind, text, ...)
	end)
	rawset(Player, "sendCancelMessage", function(self, message, ...)
		if self:getId() == godId then
			into[#into + 1] = type(message) == "number" and Game.getReturnMessage(message) or tostring(message)
		end
		return realCancel(self, message, ...)
	end)
	return function()
		rawset(Player, "sendTextMessage", ownText)
		rawset(Player, "sendCancelMessage", ownCancel)
	end
end

return GI
