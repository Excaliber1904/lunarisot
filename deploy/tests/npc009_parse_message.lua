-- NPC-009: NpcHandler:parseMessage leaves a shared message table untouched (it wrote the first player's name or price
-- into it for everyone after).
return function(t)
	local shared = { "Hello |PLAYERNAME|.", "It costs |TRAVELCOST|." }
	local first = NpcHandler:parseMessage(shared, { ["|PLAYERNAME|"] = "Alice", ["|TRAVELCOST|"] = "50 gold" })
	local second = NpcHandler:parseMessage(shared, { ["|PLAYERNAME|"] = "Bob", ["|TRAVELCOST|"] = "80 gold" })
	t.check(first[1] == "Hello Alice." and first[2] == "It costs 50 gold.", "first: " .. first[1] .. " " .. first[2])
	t.check(second[1] == "Hello Bob." and second[2] == "It costs 80 gold.", "second: " .. second[1] .. " " .. second[2])
	t.check(shared[1] == "Hello |PLAYERNAME|.", "the shared table keeps its placeholders")
	t.check(NpcHandler:parseMessage("Hi |PLAYERNAME|", { ["|PLAYERNAME|"] = function() return "Carol" end }) == "Hi Carol", "strings and function replacements still work")
	t.done()
end
