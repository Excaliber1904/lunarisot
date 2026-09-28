-- Q3-018: only the writing desk tiles hand out the ancient map (any exit portal did); the expel timer is ten minutes.
return function(t)
	local objects = t.capture("data-otservbr-global/scripts/quests/the_secret_library_quest/the_lament_asuras/movements_elemental_portals.lua")
	local event
	for _, o in ipairs(objects) do
		if o.kind == "MoveEvent" then
			event = o
		end
	end
	local quest = Storage.Quest.U11_80.TheSecretLibrary.Asuras.Questline
	local saved = t.player:getStorageValue(quest)
	local maps = t.player:getItemCount(28908)
	local home = t.player:getPosition()
	t.player:setStorageValue(quest, 5)
	local tileItem = { actionid = 4914, itemid = 0 }
	event.onStepIn(t.player, tileItem, Position(32857, 32739, 11), home)
	t.check(t.player:getItemCount(28908) == maps and t.player:getStorageValue(quest) == 5, "an exit portal gives no map")
	event.onStepIn(t.player, tileItem, Position(32881, 32820, 11), home)
	t.check(t.player:getItemCount(28908) == maps + 1 and t.player:getStorageValue(quest) == 6, "the writing desk gives the map")
	t.player:removeItem(28908, t.player:getItemCount(28908) - maps)
	t.player:setStorageValue(quest, saved)
	local file = io.open(DATA_DIRECTORY .. "/scripts/quests/the_secret_library_quest/the_lament_asuras/movements_elemental_portals.lua", "r")
	local text = file:read("*a")
	file:close()
	t.check(text:find("addEvent(expelPlayerFromRoom, 10 * 60 * 1000", 1, true) ~= nil, "expel timer: 10 minutes")
	t.after(1600, function(t)
		t.player:teleportTo(home)
		t.done()
	end)
end
