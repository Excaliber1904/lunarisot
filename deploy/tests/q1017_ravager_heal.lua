-- Q1-017: The Ravager heals on stepping onto a rune tile, at most every 10 seconds, and not while standing still.
return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/dark_trails/creaturescripts_think_the_ravager_heal.lua")[1]
	local health, heals = 20000, 0
	local pos = Position(100, 100, 7)
	local ravager = {
		getName = function() return "The Ravager" end,
		getId = function() return 424242 end,
		getPosition = function() return pos end,
		getHealth = function() return health end,
		getMaxHealth = function() return 53500 end,
		addHealth = function(_, n) health = health + n heals = heals + 1 end,
		say = function() end,
	}
	local originalTile, originalTime = Tile, os.time
	local now = originalTime()
	Tile = function() return { getItemById = function(_, id) return id == 519 end } end
	os.time = function() return now end
	event.onThink(ravager)
	t.check(heals == 1, "stepping onto a rune: healed")
	event.onThink(ravager)
	t.check(heals == 1, "standing still: not healed again")
	pos = Position(101, 100, 7)
	event.onThink(ravager)
	t.check(heals == 1, "next rune within 10 s: not healed")
	now = now + 11
	pos = Position(102, 100, 7)
	event.onThink(ravager)
	t.check(heals == 2, "next rune after 10 s: healed")
	Tile, os.time = originalTile, originalTime
	t.done()
end
