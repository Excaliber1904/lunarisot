-- MON-007: every scheduled raid name is a registered raid and the schedule starts it; the Thais rats / wild horses
-- raids have one definition (monsters/, minActivePlayers 2 and 3).
return function(t)
	local event = t.capture("data-otservbr-global/scripts/globalevents/others/raids_schedule.lua")[1]
	local schedule = {
		{ "Tuesday", "16:00", "tiquanda.midnight-panther" },
		{ "Wednesday", "12:00", "farmine.draptor" },
		{ "Thursday", "19:00", "undead-cavebear" },
		{ "Saturday", "20:00", "farmine.draptor" },
		{ "Sunday", "15:00", "tiquanda.midnight-panther" },
		{ "Sunday", "13:00", "Orc Backpack" },
	}
	local started = {}
	local saved = {}
	for name, raid in pairs(Raid.registry) do
		saved[name] = raid.tryStart
		raid.tryStart = function(self, force)
			started[#started + 1] = self.name
			return true
		end
	end
	local osDate, realTime = os.date, getRealTime
	for _, entry in ipairs(schedule) do
		t.check(Raid.registry[entry[3]] ~= nil, entry[3] .. " is a registered raid")
		started = {}
		os.date = function(format, ...)
			if format == "%A" then
				return entry[1]
			end
			return osDate(format, ...)
		end
		getRealTime = function()
			return entry[2]
		end
		event.onThink(60000, 0)
		t.check(#started == 1 and started[1] == entry[3], entry[1] .. " " .. entry[2] .. " starts " .. entry[3] .. " (" .. table.concat(started, ",") .. ")")
	end
	os.date, getRealTime = osDate, realTime
	for name, raid in pairs(Raid.registry) do
		raid.tryStart = saved[name]
	end
	t.check(Raid.registry["thais.rats"].minActivePlayers == 2, "thais.rats uses the monsters/ settings")
	t.check(Raid.registry["thais.wild-horses"].minActivePlayers == 3, "thais.wild-horses uses the monsters/ settings")
	t.done()
end
