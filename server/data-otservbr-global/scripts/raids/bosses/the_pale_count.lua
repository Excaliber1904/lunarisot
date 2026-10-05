-- TibiaOT (P0-E2, 2026-10-05; LAUNCH-PLAN finding (26c)): as TibiaWiki "The Pale Count" (revision 1084173) has it, he
-- rises "initially 128.197|126.167|14" (32965,32423,14), with the raid message "The Pale Count has risen from his crypt
-- deep under Drefia. Blood will flow."; at yellow health he goes down to the mirror (32972,32418,15,
-- creaturescripts/monster/the_pale_count_kill.lua). OTServBR spawned him at the mirror, silently. The rest is Canary's.
local zone = Zone("drefia.the-pale-count")
zone:addArea(Position(32964, 32422, 14), Position(32966, 32424, 14))

local raid = Raid("drefia.the-pale-count", {
	zone = zone,
	allowedDays = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" },
	minActivePlayers = 3,
	initialChance = 0.01,
	targetChancePerDay = 0.02,
	maxChancePerCheck = 0.7,
})

raid:addBroadcast("The Pale Count has risen from his crypt deep under Drefia. Blood will flow."):autoAdvance("1s")

raid
	:addSpawnMonsters({
		{
			name = "The Pale Count",
			amount = 1,
			position = Position(32965, 32423, 14),
		},
	})
	:autoAdvance("24h")

raid:register()
