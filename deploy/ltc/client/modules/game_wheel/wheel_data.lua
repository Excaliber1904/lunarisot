-- Lunaris Client Wheel of Destiny (D52): data made from our server's C++ source by deploy/tests/p4_wheel_data.lua
-- (run.ps1 p4_wheel_data_write). Do not edit by hand: run.ps1 p4_wheel_data fails when this file and the server
-- no longer match. Vocations: 1 Knight, 2 Paladin, 3 Sorcerer, 4 Druid, 5 Monk. Domains: 0 Green (top left),
-- 1 Red (top right), 2 Blue (bottom left), 3 Purple (bottom right). Mod grades: index 1-4 = Canary's grades 0-3.
WheelData = {
	focusSpells = { "Eternal Winter", "Hell's Core", "Rage of the Skies", "Wrath of Nature" },
	gems = {
		fragments = { greater = 46626, lesser = 46625 },
		items = {
			{ 44602, 44603, 44604 },
			{ 44605, 44606, 44607 },
			{ 44608, 44609, 44610 },
			{ 44611, 44612, 44613 },
			{ 49371, 49372, 49373 },
		},
		reveal = { 125000, 1000000, 6000000 },
		rotate = { 125000, 250000, 500000 },
	},
	levelBase = 50,
	minLevel = 51,
	mods = {
		basic = {
			[0] = {
				grades = {
					{
						{ element = "physical", kind = "resist", value = 100 },
					},
					{
						{ element = "physical", kind = "resist", value = 110 },
					},
					{
						{ element = "physical", kind = "resist", value = 120 },
					},
					{
						{ element = "physical", kind = "resist", value = 150 },
					},
				},
				key = "General_PhysicalResistance",
			},
			[1] = {
				grades = {
					{
						{ element = "holy", kind = "resist", value = 100 },
					},
					{
						{ element = "holy", kind = "resist", value = 110 },
					},
					{
						{ element = "holy", kind = "resist", value = 120 },
					},
					{
						{ element = "holy", kind = "resist", value = 150 },
					},
				},
				key = "General_HolyResistance",
			},
			[2] = {
				grades = {
					{
						{ element = "death", kind = "resist", value = 100 },
					},
					{
						{ element = "death", kind = "resist", value = 110 },
					},
					{
						{ element = "death", kind = "resist", value = 120 },
					},
					{
						{ element = "death", kind = "resist", value = 150 },
					},
				},
				key = "General_DeathResistance",
			},
			[3] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 200 },
					},
					{
						{ element = "fire", kind = "resist", value = 220 },
					},
					{
						{ element = "fire", kind = "resist", value = 240 },
					},
					{
						{ element = "fire", kind = "resist", value = 300 },
					},
				},
				key = "General_FireResistance",
			},
			[4] = {
				grades = {
					{
						{ element = "earth", kind = "resist", value = 200 },
					},
					{
						{ element = "earth", kind = "resist", value = 220 },
					},
					{
						{ element = "earth", kind = "resist", value = 240 },
					},
					{
						{ element = "earth", kind = "resist", value = 300 },
					},
				},
				key = "General_EarthResistance",
			},
			[5] = {
				grades = {
					{
						{ element = "ice", kind = "resist", value = 200 },
					},
					{
						{ element = "ice", kind = "resist", value = 220 },
					},
					{
						{ element = "ice", kind = "resist", value = 240 },
					},
					{
						{ element = "ice", kind = "resist", value = 300 },
					},
				},
				key = "General_IceResistance",
			},
			[6] = {
				grades = {
					{
						{ element = "energy", kind = "resist", value = 200 },
					},
					{
						{ element = "energy", kind = "resist", value = 220 },
					},
					{
						{ element = "energy", kind = "resist", value = 240 },
					},
					{
						{ element = "energy", kind = "resist", value = 300 },
					},
				},
				key = "General_EnergyResistance",
			},
			[7] = {
				grades = {
					{
						{ element = "holy", kind = "resist", value = 150 },
						{ element = "death", kind = "resist", value = -100 },
					},
					{
						{ element = "holy", kind = "resist", value = 165 },
						{ element = "death", kind = "resist", value = -100 },
					},
					{
						{ element = "holy", kind = "resist", value = 180 },
						{ element = "death", kind = "resist", value = -100 },
					},
					{
						{ element = "holy", kind = "resist", value = 225 },
						{ element = "death", kind = "resist", value = -100 },
					},
				},
				key = "General_HolyResistance_DeathWeakness",
			},
			[8] = {
				grades = {
					{
						{ element = "death", kind = "resist", value = 150 },
						{ element = "holy", kind = "resist", value = -100 },
					},
					{
						{ element = "death", kind = "resist", value = 165 },
						{ element = "holy", kind = "resist", value = -100 },
					},
					{
						{ element = "death", kind = "resist", value = 180 },
						{ element = "holy", kind = "resist", value = -100 },
					},
					{
						{ element = "death", kind = "resist", value = 225 },
						{ element = "holy", kind = "resist", value = -100 },
					},
				},
				key = "General_DeathResistance_HolyWeakness",
			},
			[9] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 100 },
						{ element = "earth", kind = "resist", value = 100 },
					},
					{
						{ element = "fire", kind = "resist", value = 110 },
						{ element = "earth", kind = "resist", value = 110 },
					},
					{
						{ element = "fire", kind = "resist", value = 120 },
						{ element = "earth", kind = "resist", value = 120 },
					},
					{
						{ element = "fire", kind = "resist", value = 150 },
						{ element = "earth", kind = "resist", value = 150 },
					},
				},
				key = "General_FireResistance_EarthResistance",
			},
			[10] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 100 },
						{ element = "ice", kind = "resist", value = 100 },
					},
					{
						{ element = "fire", kind = "resist", value = 110 },
						{ element = "ice", kind = "resist", value = 110 },
					},
					{
						{ element = "fire", kind = "resist", value = 120 },
						{ element = "ice", kind = "resist", value = 120 },
					},
					{
						{ element = "fire", kind = "resist", value = 150 },
						{ element = "ice", kind = "resist", value = 150 },
					},
				},
				key = "General_FireResistance_IceResistance",
			},
			[11] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 100 },
						{ element = "energy", kind = "resist", value = 100 },
					},
					{
						{ element = "fire", kind = "resist", value = 110 },
						{ element = "energy", kind = "resist", value = 110 },
					},
					{
						{ element = "fire", kind = "resist", value = 120 },
						{ element = "energy", kind = "resist", value = 120 },
					},
					{
						{ element = "fire", kind = "resist", value = 150 },
						{ element = "energy", kind = "resist", value = 150 },
					},
				},
				key = "General_FireResistance_EnergyResistance",
			},
			[12] = {
				grades = {
					{
						{ element = "earth", kind = "resist", value = 100 },
						{ element = "ice", kind = "resist", value = 100 },
					},
					{
						{ element = "earth", kind = "resist", value = 110 },
						{ element = "ice", kind = "resist", value = 110 },
					},
					{
						{ element = "earth", kind = "resist", value = 120 },
						{ element = "ice", kind = "resist", value = 120 },
					},
					{
						{ element = "earth", kind = "resist", value = 150 },
						{ element = "ice", kind = "resist", value = 150 },
					},
				},
				key = "General_EarthResistance_IceResistance",
			},
			[13] = {
				grades = {
					{
						{ element = "earth", kind = "resist", value = 100 },
						{ element = "energy", kind = "resist", value = 100 },
					},
					{
						{ element = "earth", kind = "resist", value = 110 },
						{ element = "energy", kind = "resist", value = 110 },
					},
					{
						{ element = "earth", kind = "resist", value = 120 },
						{ element = "energy", kind = "resist", value = 120 },
					},
					{
						{ element = "earth", kind = "resist", value = 150 },
						{ element = "energy", kind = "resist", value = 150 },
					},
				},
				key = "General_EarthResistance_EnergyResistance",
			},
			[14] = {
				grades = {
					{
						{ element = "ice", kind = "resist", value = 100 },
						{ element = "energy", kind = "resist", value = 100 },
					},
					{
						{ element = "ice", kind = "resist", value = 110 },
						{ element = "energy", kind = "resist", value = 110 },
					},
					{
						{ element = "ice", kind = "resist", value = 120 },
						{ element = "energy", kind = "resist", value = 120 },
					},
					{
						{ element = "ice", kind = "resist", value = 150 },
						{ element = "energy", kind = "resist", value = 150 },
					},
				},
				key = "General_IceResistance_EnergyResistance",
			},
			[15] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 300 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 330 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 360 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 450 },
						{ element = "earth", kind = "resist", value = -200 },
					},
				},
				key = "General_FireResistance_EarthWeakness",
			},
			[16] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 300 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 330 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 360 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 450 },
						{ element = "ice", kind = "resist", value = -200 },
					},
				},
				key = "General_FireResistance_IceWeakness",
			},
			[17] = {
				grades = {
					{
						{ element = "fire", kind = "resist", value = 300 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 330 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 360 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "fire", kind = "resist", value = 450 },
						{ element = "energy", kind = "resist", value = -200 },
					},
				},
				key = "General_FireResistance_EnergyWeakness",
			},
			[18] = {
				grades = {
					{
						{ element = "earth", kind = "resist", value = 300 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 330 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 360 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 450 },
						{ element = "fire", kind = "resist", value = -200 },
					},
				},
				key = "General_EarthResistance_FireWeakness",
			},
			[19] = {
				grades = {
					{
						{ element = "earth", kind = "resist", value = 300 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 330 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 360 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 450 },
						{ element = "ice", kind = "resist", value = -200 },
					},
				},
				key = "General_EarthResistance_IceWeakness",
			},
			[20] = {
				grades = {
					{
						{ element = "earth", kind = "resist", value = 300 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 330 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 360 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "earth", kind = "resist", value = 450 },
						{ element = "energy", kind = "resist", value = -200 },
					},
				},
				key = "General_EarthResistance_EnergyWeakness",
			},
			[21] = {
				grades = {
					{
						{ element = "ice", kind = "resist", value = 300 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 330 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 360 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 450 },
						{ element = "earth", kind = "resist", value = -200 },
					},
				},
				key = "General_IceResistance_EarthWeakness",
			},
			[22] = {
				grades = {
					{
						{ element = "ice", kind = "resist", value = 300 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 330 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 360 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 450 },
						{ element = "fire", kind = "resist", value = -200 },
					},
				},
				key = "General_IceResistance_FireWeakness",
			},
			[23] = {
				grades = {
					{
						{ element = "ice", kind = "resist", value = 300 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 330 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 360 },
						{ element = "energy", kind = "resist", value = -200 },
					},
					{
						{ element = "ice", kind = "resist", value = 450 },
						{ element = "energy", kind = "resist", value = -200 },
					},
				},
				key = "General_IceResistance_EnergyWeakness",
			},
			[24] = {
				grades = {
					{
						{ element = "energy", kind = "resist", value = 300 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 330 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 360 },
						{ element = "earth", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 450 },
						{ element = "earth", kind = "resist", value = -200 },
					},
				},
				key = "General_EnergyResistance_EarthWeakness",
			},
			[25] = {
				grades = {
					{
						{ element = "energy", kind = "resist", value = 300 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 330 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 360 },
						{ element = "ice", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 450 },
						{ element = "ice", kind = "resist", value = -200 },
					},
				},
				key = "General_EnergyResistance_IceWeakness",
			},
			[26] = {
				grades = {
					{
						{ element = "energy", kind = "resist", value = 300 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 330 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 360 },
						{ element = "fire", kind = "resist", value = -200 },
					},
					{
						{ element = "energy", kind = "resist", value = 450 },
						{ element = "fire", kind = "resist", value = -200 },
					},
				},
				key = "General_EnergyResistance_FireWeakness",
			},
			[27] = {
				grades = {
					{
						{ element = "manadrain", kind = "resist", value = 300 },
					},
					{
						{ element = "manadrain", kind = "resist", value = 330 },
					},
					{
						{ element = "manadrain", kind = "resist", value = 360 },
					},
					{
						{ element = "manadrain", kind = "resist", value = 450 },
					},
				},
				key = "General_ManaDrainResistance",
			},
			[28] = {
				grades = {
					{
						{ element = "lifedrain", kind = "resist", value = 300 },
					},
					{
						{ element = "lifedrain", kind = "resist", value = 330 },
					},
					{
						{ element = "lifedrain", kind = "resist", value = 360 },
					},
					{
						{ element = "lifedrain", kind = "resist", value = 450 },
					},
				},
				key = "General_LifeDrainResistance",
			},
			[29] = {
				grades = {
					{
						{ element = "manadrain", kind = "resist", value = 150 },
						{ element = "lifedrain", kind = "resist", value = 150 },
					},
					{
						{ element = "manadrain", kind = "resist", value = 165 },
						{ element = "lifedrain", kind = "resist", value = 165 },
					},
					{
						{ element = "manadrain", kind = "resist", value = 180 },
						{ element = "lifedrain", kind = "resist", value = 180 },
					},
					{
						{ element = "manadrain", kind = "resist", value = 225 },
						{ element = "lifedrain", kind = "resist", value = 225 },
					},
				},
				key = "General_ManaDrainResistance_LifeDrainResistance",
			},
			[30] = {
				grades = {
					{
						{ kind = "stat", stat = "mitigation", value = 500 },
					},
					{
						{ kind = "stat", stat = "mitigation", value = 550 },
					},
					{
						{ kind = "stat", stat = "mitigation", value = 600 },
					},
					{
						{ kind = "stat", stat = "mitigation", value = 750 },
					},
				},
				key = "General_MitigationMultiplier",
			},
			[31] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "health", value = 300 },
						},
						{
							{ kind = "stat", stat = "health", value = 330 },
						},
						{
							{ kind = "stat", stat = "health", value = 360 },
						},
						{
							{ kind = "stat", stat = "health", value = 450 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 200 },
						},
						{
							{ kind = "stat", stat = "health", value = 220 },
						},
						{
							{ kind = "stat", stat = "health", value = 240 },
						},
						{
							{ kind = "stat", stat = "health", value = 300 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 200 },
						},
						{
							{ kind = "stat", stat = "health", value = 220 },
						},
						{
							{ kind = "stat", stat = "health", value = 240 },
						},
						{
							{ kind = "stat", stat = "health", value = 300 },
						},
					},
				},
				key = "Vocation_Health",
			},
			[33] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "mana", value = 50 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 55 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 60 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 75 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 165 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 180 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 225 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 100 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 110 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 120 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Mana_FireResistance",
			},
			[34] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "mana", value = 50 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 55 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 60 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 75 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 165 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 180 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 225 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 100 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 110 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 120 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Mana_EnergyResistance",
			},
			[35] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "mana", value = 50 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 55 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 60 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 75 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 165 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 180 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 225 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 100 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 110 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 120 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Mana_Earth_Resistance",
			},
			[36] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "mana", value = 50 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 55 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 60 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 75 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 165 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 180 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 225 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 100 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 110 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 120 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 150 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Mana_Ice_Resistance",
			},
			[37] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "mana", value = 100 },
						},
						{
							{ kind = "stat", stat = "mana", value = 110 },
						},
						{
							{ kind = "stat", stat = "mana", value = 120 },
						},
						{
							{ kind = "stat", stat = "mana", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 300 },
						},
						{
							{ kind = "stat", stat = "mana", value = 330 },
						},
						{
							{ kind = "stat", stat = "mana", value = 360 },
						},
						{
							{ kind = "stat", stat = "mana", value = 450 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 600 },
						},
						{
							{ kind = "stat", stat = "mana", value = 660 },
						},
						{
							{ kind = "stat", stat = "mana", value = 720 },
						},
						{
							{ kind = "stat", stat = "mana", value = 900 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 600 },
						},
						{
							{ kind = "stat", stat = "mana", value = 660 },
						},
						{
							{ kind = "stat", stat = "mana", value = 720 },
						},
						{
							{ kind = "stat", stat = "mana", value = 900 },
						},
					},
					{
						{
							{ kind = "stat", stat = "mana", value = 200 },
						},
						{
							{ kind = "stat", stat = "mana", value = 220 },
						},
						{
							{ kind = "stat", stat = "mana", value = 240 },
						},
						{
							{ kind = "stat", stat = "mana", value = 300 },
						},
					},
				},
				key = "Vocation_Mana",
			},
			[38] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 165 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 180 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 225 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Health_FireResistance",
			},
			[39] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 165 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 180 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 225 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Health_EnergyResistance",
			},
			[40] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 165 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 180 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 225 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Health_EarthResistance",
			},
			[41] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 165 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 180 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 225 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 50 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 55 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 60 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 75 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "health", value = 100 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "health", value = 110 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "health", value = 120 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "health", value = 150 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Health_IceResistance",
			},
			[44] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "capacity", value = 250 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 275 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 375 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 200 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 220 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 240 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "fire", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "fire", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "fire", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "fire", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Capacity_FireResistance",
			},
			[45] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "capacity", value = 250 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 275 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 375 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 200 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 220 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 240 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "energy", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "energy", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "energy", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "energy", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Capacity_EnergyResistance",
			},
			[46] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "capacity", value = 250 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 275 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 375 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 200 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 220 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 240 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "earth", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "earth", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "earth", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "earth", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Capacity_EarthResistance",
			},
			[47] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "capacity", value = 250 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 275 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 375 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 200 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 220 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 240 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 100 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 110 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 120 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 150 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "ice", kind = "resist", value = 100 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "ice", kind = "resist", value = 110 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "ice", kind = "resist", value = 120 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
							{ element = "ice", kind = "resist", value = 150 },
						},
					},
				},
				key = "Vocation_Capacity_IceResistance",
			},
			[48] = {
				byVocation = {
					{
						{
							{ kind = "stat", stat = "capacity", value = 500 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 550 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 600 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 750 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 400 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 440 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 480 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 600 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 200 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 220 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 240 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 200 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 220 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 240 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 300 },
						},
					},
					{
						{
							{ kind = "stat", stat = "capacity", value = 0 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
						},
						{
							{ kind = "stat", stat = "capacity", value = 0 },
						},
					},
				},
				key = "Vocation_Capacity",
			},
		},
		basicOrder = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 33, 34, 35, 36, 37, 38, 39, 40, 41, 44, 45, 46, 47, 48 },
		gradeMultipliers = { 1, 1.1, 1.2, 1.5 },
		pool1 = { 3, 5, 6, 4, 30, 31, 37, 48, 38, 41, 39, 40, 33, 34, 35, 36, 44, 45, 46, 47 },
		pool2 = { 3, 5, 6, 4, 0, 1, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30 },
		supreme = {
			[0] = {
				grades = {
					{
						{ kind = "stat", stat = "dodge", value = 28 },
					},
					{
						{ kind = "stat", stat = "dodge", value = 30 },
					},
					{
						{ kind = "stat", stat = "dodge", value = 33 },
					},
					{
						{ kind = "stat", stat = "dodge", value = 42 },
					},
				},
				key = "General_Dodge",
				vocations = { 1, 2, 3, 4, 5 },
			},
			[1] = {
				grades = {
					{
						{ kind = "stat", stat = "critical_damage", value = 200 },
					},
					{
						{ kind = "stat", stat = "critical_damage", value = 220 },
					},
					{
						{ kind = "stat", stat = "critical_damage", value = 240 },
					},
					{
						{ kind = "stat", stat = "critical_damage", value = 300 },
					},
				},
				key = "General_CriticalDamage",
				vocations = { 1, 2, 3, 4, 5 },
			},
			[2] = {
				grades = {
					{
						{ kind = "stat", stat = "life_leech", value = 200 },
					},
					{
						{ kind = "stat", stat = "life_leech", value = 220 },
					},
					{
						{ kind = "stat", stat = "life_leech", value = 240 },
					},
					{
						{ kind = "stat", stat = "life_leech", value = 300 },
					},
				},
				key = "General_LifeLeech",
				vocations = { 1, 2, 3, 4, 5 },
			},
			[3] = {
				grades = {
					{
						{ kind = "stat", stat = "mana_leech", value = 80 },
					},
					{
						{ kind = "stat", stat = "mana_leech", value = 88 },
					},
					{
						{ kind = "stat", stat = "mana_leech", value = 96 },
					},
					{
						{ kind = "stat", stat = "mana_leech", value = 120 },
					},
				},
				key = "General_ManaLeech",
				vocations = { 1, 2, 3, 4, 5 },
			},
			[4] = {
				grades = {
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Ultimate Healing",
						},
					},
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Ultimate Healing",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Ultimate Healing",
						},
					},
					{
						{
							bonus = { heal = 7 },
							kind = "spell",
							spell = "Ultimate Healing",
						},
					},
				},
				key = "SorcererDruid_UltimateHealing",
				vocations = { 3, 4 },
			},
			[5] = {
				grades = {
					{
						{ domain = 0, kind = "revelation", value = 150 },
						{ direct = true, domain = 0, kind = "revelation", value = 150 },
					},
					{
						{ domain = 0, kind = "revelation", value = 165 },
						{ direct = true, domain = 0, kind = "revelation", value = 165 },
					},
					{
						{ domain = 0, kind = "revelation", value = 180 },
						{ direct = true, domain = 0, kind = "revelation", value = 180 },
					},
					{
						{ domain = 0, kind = "revelation", value = 225 },
						{ direct = true, domain = 0, kind = "revelation", value = 225 },
					},
				},
				key = "General_RevelationMastery_GiftOfLife",
				vocations = { 1, 2, 3, 4, 5 },
			},
			[6] = {
				grades = {
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Steel",
						},
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Steel",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Steel",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Steel",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Knight_AvatarOfSteel_Cooldown",
				vocations = { 1 },
			},
			[7] = {
				grades = {
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Knight_ExecutionersThrow_Cooldown",
				vocations = { 1 },
			},
			[8] = {
				grades = {
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
				},
				key = "Knight_ExecutionersThrow_DamageIncrease",
				vocations = { 1 },
			},
			[9] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Executioner's Throw",
						},
					},
				},
				key = "Knight_ExecutionersThrow_CriticalExtraDamage",
				vocations = { 1 },
			},
			[10] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
				},
				key = "Knight_Fierce_Berserk_DamageIncrease",
				vocations = { 1 },
			},
			[11] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Fierce Berserk",
						},
					},
				},
				key = "Knight_Fierce_Berserk_CriticalExtraDamage",
				vocations = { 1 },
			},
			[12] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Berserk",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Berserk",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Berserk",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Berserk",
						},
					},
				},
				key = "Knight_Berserk_DamageIncrease",
				vocations = { 1 },
			},
			[13] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Berserk",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Berserk",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Berserk",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Berserk",
						},
					},
				},
				key = "Knight_Berserk_CriticalExtraDamage",
				vocations = { 1 },
			},
			[14] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
				},
				key = "Knight_Front_Sweep_DamageIncrease",
				vocations = { 1 },
			},
			[15] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Front Sweep",
						},
					},
				},
				key = "Knight_Front_Sweep_CriticalExtraDamage",
				vocations = { 1 },
			},
			[16] = {
				grades = {
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
				},
				key = "Knight_Groundshaker_DamageIncrease",
				vocations = { 1 },
			},
			[17] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Groundshaker",
						},
					},
				},
				key = "Knight_Groundshaker_CriticalExtraDamage",
				vocations = { 1 },
			},
			[18] = {
				grades = {
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
					{
						{
							bonus = { damage = 13 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
					{
						{
							bonus = { damage = 14 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
					{
						{
							bonus = { damage = 18 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
				},
				key = "Knight_Annihilation_DamageIncrease",
				vocations = { 1 },
			},
			[19] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 15 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
					{
						{
							bonus = { criticalDamage = 16 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
					{
						{
							bonus = { criticalDamage = 22 },
							kind = "spell",
							spell = "Annihilation",
						},
					},
				},
				key = "Knight_Annihilation_CriticalExtraDamage",
				vocations = { 1 },
			},
			[20] = {
				grades = {
					{
						{
							bonus = { heal = 10 },
							kind = "spell",
							spell = "Fair Wound Cleansing",
						},
					},
					{
						{
							bonus = { heal = 11 },
							kind = "spell",
							spell = "Fair Wound Cleansing",
						},
					},
					{
						{
							bonus = { heal = 12 },
							kind = "spell",
							spell = "Fair Wound Cleansing",
						},
					},
					{
						{
							bonus = { heal = 15 },
							kind = "spell",
							spell = "Fair Wound Cleansing",
						},
					},
				},
				key = "Knight_FairWoundCleansing_HealingIncrease",
				vocations = { 1 },
			},
			[21] = {
				grades = {
					{
						{ domain = 3, kind = "revelation", value = 150 },
						{ direct = true, domain = 3, kind = "revelation", value = 150 },
					},
					{
						{ domain = 3, kind = "revelation", value = 165 },
						{ direct = true, domain = 3, kind = "revelation", value = 165 },
					},
					{
						{ domain = 3, kind = "revelation", value = 180 },
						{ direct = true, domain = 3, kind = "revelation", value = 180 },
					},
					{
						{ domain = 3, kind = "revelation", value = 225 },
						{ direct = true, domain = 3, kind = "revelation", value = 225 },
					},
				},
				key = "Knight_RevelationMastery_AvatarOfSteel",
				vocations = { 1 },
			},
			[22] = {
				grades = {
					{
						{ domain = 1, kind = "revelation", value = 150 },
						{ direct = true, domain = 1, kind = "revelation", value = 150 },
					},
					{
						{ domain = 1, kind = "revelation", value = 165 },
						{ direct = true, domain = 1, kind = "revelation", value = 165 },
					},
					{
						{ domain = 1, kind = "revelation", value = 180 },
						{ direct = true, domain = 1, kind = "revelation", value = 180 },
					},
					{
						{ domain = 1, kind = "revelation", value = 225 },
						{ direct = true, domain = 1, kind = "revelation", value = 225 },
					},
				},
				key = "Knight_RevelationMastery_ExecutionersThrow",
				vocations = { 1 },
			},
			[23] = {
				grades = {
					{
						{ domain = 2, kind = "revelation", value = 150 },
						{ direct = true, domain = 2, kind = "revelation", value = 150 },
					},
					{
						{ domain = 2, kind = "revelation", value = 165 },
						{ direct = true, domain = 2, kind = "revelation", value = 165 },
					},
					{
						{ domain = 2, kind = "revelation", value = 180 },
						{ direct = true, domain = 2, kind = "revelation", value = 180 },
					},
					{
						{ domain = 2, kind = "revelation", value = 225 },
						{ direct = true, domain = 2, kind = "revelation", value = 225 },
					},
				},
				key = "Knight_RevelationMastery_CombatMastery",
				vocations = { 1 },
			},
			[24] = {
				grades = {
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Light",
						},
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Light",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Light",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Light",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Paladin_AvatarOfLight_Cooldown",
				vocations = { 2 },
			},
			[25] = {
				grades = {
					{
						{
							bonus = { cooldown = 4 },
							kind = "spell",
							spell = "Divine Dazzle",
						},
					},
					{
						{
							bonus = { cooldown = 4 },
							kind = "spell",
							spell = "Divine Dazzle",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 4 },
							kind = "spell",
							spell = "Divine Dazzle",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 4 },
							kind = "spell",
							spell = "Divine Dazzle",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Paladin_DivineDazzle_Cooldown",
				vocations = { 2 },
			},
			[26] = {
				grades = {
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
				},
				key = "Paladin_DivineGrenade_DamageIncrease",
				vocations = { 2 },
			},
			[27] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
				},
				key = "Paladin_DivineGrenade_CriticalExtraDamage",
				vocations = { 2 },
			},
			[28] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
				},
				key = "Paladin_DivineCaldera_DamageIncrease",
				vocations = { 2 },
			},
			[29] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Divine Caldera",
						},
					},
				},
				key = "Paladin_DivineCaldera_CriticalExtraDamage",
				vocations = { 2 },
			},
			[30] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
				},
				key = "Paladin_DivineMissile_DamageIncrease",
				vocations = { 2 },
			},
			[31] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Divine Missile",
						},
					},
				},
				key = "Paladin_DivineMissile_CriticalExtraDamage",
				vocations = { 2 },
			},
			[32] = {
				grades = {
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
					{
						{
							bonus = { damage = 11 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
					{
						{
							bonus = { damage = 15 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
				},
				key = "Paladin_EtherealSpear_DamageIncrease",
				vocations = { 2 },
			},
			[33] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 15 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
					{
						{
							bonus = { criticalDamage = 16 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
					{
						{
							bonus = { criticalDamage = 22 },
							kind = "spell",
							spell = "Ethereal Spear",
						},
					},
				},
				key = "Paladin_EtherealSpear_CriticalExtraDamage",
				vocations = { 2 },
			},
			[34] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
				},
				key = "Paladin_StrongEtherealSpear_DamageIncrease",
				vocations = { 2 },
			},
			[35] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Strong Ethereal Spear",
						},
					},
				},
				key = "Paladin_StrongEtherealSpear_CriticalExtraDamage",
				vocations = { 2 },
			},
			[36] = {
				grades = {
					{
						{
							bonus = { cooldown = 6 },
							kind = "spell",
							spell = "Divine Empowerment",
						},
					},
					{
						{
							bonus = { cooldown = 6 },
							kind = "spell",
							spell = "Divine Empowerment",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 6 },
							kind = "spell",
							spell = "Divine Empowerment",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 6 },
							kind = "spell",
							spell = "Divine Empowerment",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Paladin_DivineEmpowerment_Cooldown",
				vocations = { 2 },
			},
			[37] = {
				grades = {
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Divine Grenade",
						},
					},
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Divine Grenade",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Divine Grenade",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 2 },
							kind = "spell",
							spell = "Divine Grenade",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Paladin_DivineGrenade_Cooldown",
				vocations = { 2 },
			},
			[38] = {
				grades = {
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Salvation",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Salvation",
						},
					},
					{
						{
							bonus = { heal = 7 },
							kind = "spell",
							spell = "Salvation",
						},
					},
					{
						{
							bonus = { heal = 9 },
							kind = "spell",
							spell = "Salvation",
						},
					},
				},
				key = "Paladin_Salvation_HealingIncrease",
				vocations = { 2 },
			},
			[39] = {
				grades = {
					{
						{ domain = 3, kind = "revelation", value = 150 },
						{ direct = true, domain = 3, kind = "revelation", value = 150 },
					},
					{
						{ domain = 3, kind = "revelation", value = 165 },
						{ direct = true, domain = 3, kind = "revelation", value = 165 },
					},
					{
						{ domain = 3, kind = "revelation", value = 180 },
						{ direct = true, domain = 3, kind = "revelation", value = 180 },
					},
					{
						{ domain = 3, kind = "revelation", value = 225 },
						{ direct = true, domain = 3, kind = "revelation", value = 225 },
					},
				},
				key = "Paladin_RevelationMastery_AvatarOfLight",
				vocations = { 2 },
			},
			[40] = {
				grades = {
					{
						{ domain = 1, kind = "revelation", value = 150 },
						{ direct = true, domain = 1, kind = "revelation", value = 150 },
					},
					{
						{ domain = 1, kind = "revelation", value = 165 },
						{ direct = true, domain = 1, kind = "revelation", value = 165 },
					},
					{
						{ domain = 1, kind = "revelation", value = 180 },
						{ direct = true, domain = 1, kind = "revelation", value = 180 },
					},
					{
						{ domain = 1, kind = "revelation", value = 225 },
						{ direct = true, domain = 1, kind = "revelation", value = 225 },
					},
				},
				key = "Paladin_RevelationMastery_DivineGrenade",
				vocations = { 2 },
			},
			[41] = {
				grades = {
					{
						{ domain = 2, kind = "revelation", value = 150 },
						{ direct = true, domain = 2, kind = "revelation", value = 150 },
					},
					{
						{ domain = 2, kind = "revelation", value = 165 },
						{ direct = true, domain = 2, kind = "revelation", value = 165 },
					},
					{
						{ domain = 2, kind = "revelation", value = 180 },
						{ direct = true, domain = 2, kind = "revelation", value = 180 },
					},
					{
						{ domain = 2, kind = "revelation", value = 225 },
						{ direct = true, domain = 2, kind = "revelation", value = 225 },
					},
				},
				key = "Paladin_RevelationMastery_DivineEmpowerment",
				vocations = { 2 },
			},
			[42] = {
				grades = {
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Storm",
						},
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Storm",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Storm",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Storm",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Sorcerer_AvatarOfStorm_Cooldown",
				vocations = { 3 },
			},
			[43] = {
				grades = {
					{
						{
							bonus = { cooldown = 1 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { cooldown = 1 },
							kind = "spell",
							spell = "Energy Wave",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 1 },
							kind = "spell",
							spell = "Energy Wave",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 1 },
							kind = "spell",
							spell = "Energy Wave",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Sorcerer_EnergyWave_Cooldown",
				vocations = { 3 },
			},
			[44] = {
				grades = {
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
					{
						{
							bonus = { damage = 11 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
					{
						{
							bonus = { damage = 15 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
				},
				key = "Sorcerer_GreatDeathBeam_DamageIncrease",
				vocations = { 3 },
			},
			[45] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 15 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
					{
						{
							bonus = { criticalDamage = 16 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
					{
						{
							bonus = { criticalDamage = 22 },
							kind = "spell",
							spell = "Great Death Beam",
						},
					},
				},
				key = "Sorcerer_GreatDeathBeam_CriticalExtraDamage",
				vocations = { 3 },
			},
			[46] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
				},
				key = "Sorcerer_HellsCore_DamageIncrease",
				vocations = { 3 },
			},
			[47] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Hell's Core",
						},
					},
				},
				key = "Sorcerer_HellsCore_CriticalExtraDamage",
				vocations = { 3 },
			},
			[48] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
				},
				key = "Sorcerer_EnergyWave_DamageIncrease",
				vocations = { 3 },
			},
			[49] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Energy Wave",
						},
					},
				},
				key = "Sorcerer_EnergyWave_CriticalExtraDamage",
				vocations = { 3 },
			},
			[50] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
				},
				key = "Sorcerer_GreatFireWave_DamageIncrease",
				vocations = { 3 },
			},
			[51] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Great Fire Wave",
						},
					},
				},
				key = "Sorcerer_GreatFireWave_CriticalExtraDamage",
				vocations = { 3 },
			},
			[52] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
				},
				key = "Sorcerer_RageOfTheSkies_DamageIncrease",
				vocations = { 3 },
			},
			[53] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Rage of the Skies",
						},
					},
				},
				key = "Sorcerer_RageOfTheSkies_CriticalExtraDamage",
				vocations = { 3 },
			},
			[54] = {
				grades = {
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
					{
						{
							bonus = { damage = 11 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
					{
						{
							bonus = { damage = 15 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
				},
				key = "Sorcerer_GreatEnergyBeam_DamageIncrease",
				vocations = { 3 },
			},
			[55] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 15 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
					{
						{
							bonus = { criticalDamage = 16 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
					{
						{
							bonus = { criticalDamage = 22 },
							kind = "spell",
							spell = "Great Energy Beam",
						},
					},
				},
				key = "Sorcerer_GreatEnergyBeam_CriticalExtraDamage",
				vocations = { 3 },
			},
			[56] = {
				grades = {
					{
						{ domain = 3, kind = "revelation", value = 150 },
						{ direct = true, domain = 3, kind = "revelation", value = 150 },
					},
					{
						{ domain = 3, kind = "revelation", value = 165 },
						{ direct = true, domain = 3, kind = "revelation", value = 165 },
					},
					{
						{ domain = 3, kind = "revelation", value = 180 },
						{ direct = true, domain = 3, kind = "revelation", value = 180 },
					},
					{
						{ domain = 3, kind = "revelation", value = 225 },
						{ direct = true, domain = 3, kind = "revelation", value = 225 },
					},
				},
				key = "Sorcerer_RevelationMastery_AvatarOfStorm",
				vocations = { 3 },
			},
			[57] = {
				grades = {
					{
						{ domain = 1, kind = "revelation", value = 150 },
						{ direct = true, domain = 1, kind = "revelation", value = 150 },
					},
					{
						{ domain = 1, kind = "revelation", value = 165 },
						{ direct = true, domain = 1, kind = "revelation", value = 165 },
					},
					{
						{ domain = 1, kind = "revelation", value = 180 },
						{ direct = true, domain = 1, kind = "revelation", value = 180 },
					},
					{
						{ domain = 1, kind = "revelation", value = 225 },
						{ direct = true, domain = 1, kind = "revelation", value = 225 },
					},
				},
				key = "Sorcerer_RevelationMastery_BeamMastery",
				vocations = { 3 },
			},
			[58] = {
				grades = {
					{
						{ domain = 2, kind = "revelation", value = 150 },
						{ direct = true, domain = 2, kind = "revelation", value = 150 },
					},
					{
						{ domain = 2, kind = "revelation", value = 165 },
						{ direct = true, domain = 2, kind = "revelation", value = 165 },
					},
					{
						{ domain = 2, kind = "revelation", value = 180 },
						{ direct = true, domain = 2, kind = "revelation", value = 180 },
					},
					{
						{ domain = 2, kind = "revelation", value = 225 },
						{ direct = true, domain = 2, kind = "revelation", value = 225 },
					},
				},
				key = "Sorcerer_RevelationMastery_DrainBody",
				vocations = { 3 },
			},
			[59] = {
				grades = {
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Nature",
						},
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Nature",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Nature",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Nature",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Druid_AvatarOfNature_Cooldown",
				vocations = { 4 },
			},
			[60] = {
				grades = {
					{
						{
							bonus = { cooldown = 5 },
							kind = "spell",
							spell = "Nature's Embrace",
						},
					},
					{
						{
							bonus = { cooldown = 5 },
							kind = "spell",
							spell = "Nature's Embrace",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 5 },
							kind = "spell",
							spell = "Nature's Embrace",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 5 },
							kind = "spell",
							spell = "Nature's Embrace",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Druid_NaturesEmbrace_Cooldown",
				vocations = { 4 },
			},
			[61] = {
				grades = {
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
				},
				key = "Druid_TerraBurst_DamageIncrease",
				vocations = { 4 },
			},
			[62] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Terra Burst",
						},
					},
				},
				key = "Druid_TerraBurst_CriticalExtraDamage",
				vocations = { 4 },
			},
			[63] = {
				grades = {
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
				},
				key = "Druid_IceBurst_DamageIncrease",
				vocations = { 4 },
			},
			[64] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Ice Burst",
						},
					},
				},
				key = "Druid_IceBurst_CriticalExtraDamage",
				vocations = { 4 },
			},
			[65] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
				},
				key = "Druid_EternalWinter_DamageIncrease",
				vocations = { 4 },
			},
			[66] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Eternal Winter",
						},
					},
				},
				key = "Druid_EternalWinter_CriticalExtraDamage",
				vocations = { 4 },
			},
			[67] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
				},
				key = "Druid_TerraWave_DamageIncrease",
				vocations = { 4 },
			},
			[68] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 13 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 14 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Terra Wave",
						},
					},
				},
				key = "Druid_TerraWave_CriticalExtraDamage",
				vocations = { 4 },
			},
			[69] = {
				grades = {
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
					{
						{
							bonus = { damage = 8 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
				},
				key = "Druid_StrongIceWave_DamageIncrease",
				vocations = { 4 },
			},
			[70] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 15 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 16 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 18 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
					{
						{
							bonus = { criticalDamage = 22 },
							kind = "spell",
							spell = "Strong Ice Wave",
						},
					},
				},
				key = "Druid_StrongIceWave_CriticalExtraDamage",
				vocations = { 4 },
			},
			[71] = {
				grades = {
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Heal Friend",
						},
					},
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Heal Friend",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Heal Friend",
						},
					},
					{
						{
							bonus = { heal = 7 },
							kind = "spell",
							spell = "Heal Friend",
						},
					},
				},
				key = "Druid_HealFriend_HealingIncrease",
				vocations = { 4 },
			},
			[72] = {
				grades = {
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Mass Healing",
						},
					},
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Mass Healing",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Mass Healing",
						},
					},
					{
						{
							bonus = { heal = 7 },
							kind = "spell",
							spell = "Mass Healing",
						},
					},
				},
				key = "Druid_MassHealing_HealingIncrease",
				vocations = { 4 },
			},
			[73] = {
				grades = {
					{
						{ domain = 3, kind = "revelation", value = 150 },
						{ direct = true, domain = 3, kind = "revelation", value = 150 },
					},
					{
						{ domain = 3, kind = "revelation", value = 165 },
						{ direct = true, domain = 3, kind = "revelation", value = 165 },
					},
					{
						{ domain = 3, kind = "revelation", value = 180 },
						{ direct = true, domain = 3, kind = "revelation", value = 180 },
					},
					{
						{ domain = 3, kind = "revelation", value = 225 },
						{ direct = true, domain = 3, kind = "revelation", value = 225 },
					},
				},
				key = "Druid_RevelationMastery_AvatarOfNature",
				vocations = { 4 },
			},
			[74] = {
				grades = {
					{
						{ domain = 1, kind = "revelation", value = 150 },
						{ direct = true, domain = 1, kind = "revelation", value = 150 },
					},
					{
						{ domain = 1, kind = "revelation", value = 165 },
						{ direct = true, domain = 1, kind = "revelation", value = 165 },
					},
					{
						{ domain = 1, kind = "revelation", value = 180 },
						{ direct = true, domain = 1, kind = "revelation", value = 180 },
					},
					{
						{ domain = 1, kind = "revelation", value = 225 },
						{ direct = true, domain = 1, kind = "revelation", value = 225 },
					},
				},
				key = "Druid_RevelationMastery_BlessingOfTheGrove",
				vocations = { 4 },
			},
			[75] = {
				grades = {
					{
						{ domain = 2, kind = "revelation", value = 150 },
						{ direct = true, domain = 2, kind = "revelation", value = 150 },
					},
					{
						{ domain = 2, kind = "revelation", value = 165 },
						{ direct = true, domain = 2, kind = "revelation", value = 165 },
					},
					{
						{ domain = 2, kind = "revelation", value = 180 },
						{ direct = true, domain = 2, kind = "revelation", value = 180 },
					},
					{
						{ domain = 2, kind = "revelation", value = 225 },
						{ direct = true, domain = 2, kind = "revelation", value = 225 },
					},
				},
				key = "Druid_RevelationMastery_TwinBursts",
				vocations = { 4 },
			},
			[76] = {
				grades = {
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Balance",
						},
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Balance",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Balance",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 900 },
							kind = "spell",
							spell = "Avatar of Balance",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Monk_AvatarOfBalance_Cooldown",
				vocations = { 5 },
			},
			[77] = {
				grades = {
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Spirit Mend",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Spirit Mend",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Spirit Mend",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Spirit Mend",
						},
					},
				},
				key = "Monk_SpiritMend_HealingIncreased",
				vocations = { 5 },
			},
			[78] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
				},
				key = "Monk_SpiritualOutburst_DamageIncrease",
				vocations = { 5 },
			},
			[79] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Spiritual Outburst",
						},
					},
				},
				key = "Monk_SpiritualOutburst_CriticalExtraDamage",
				vocations = { 5 },
			},
			[80] = {
				grades = {
					{
						{
							bonus = { damage = 10 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
					{
						{
							bonus = { damage = 11 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
					{
						{
							bonus = { damage = 12 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
					{
						{
							bonus = { damage = 15 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
				},
				key = "Monk_ForcefulUppercut_DamageIncrease",
				vocations = { 5 },
			},
			[81] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Forceful Uppercut",
						},
					},
				},
				key = "Monk_ForcefulUppercut_CriticalExtraDamage",
				vocations = { 5 },
			},
			[82] = {
				grades = {
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
					{
						{
							bonus = { damage = 9 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
				},
				key = "Monk_FlurryOfBlows_DamageIncrease",
				vocations = { 5 },
			},
			[83] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Flurry of Blows",
						},
					},
				},
				key = "Monk_FlurryOfBlows_CriticalExtraDamage",
				vocations = { 5 },
			},
			[84] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
				},
				key = "Monk_GreaterFlurryOfBlows_DamageIncrease",
				vocations = { 5 },
			},
			[85] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Greater Flurry of Blows",
						},
					},
				},
				key = "Monk_GreaterFlurryOfBlows_CriticalExtraDamage",
				vocations = { 5 },
			},
			[86] = {
				grades = {
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
					{
						{
							bonus = { damage = 5 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
					{
						{
							bonus = { damage = 6 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
					{
						{
							bonus = { damage = 7 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
				},
				key = "Monk_SweepingTakedown_DamageIncrease",
				vocations = { 5 },
			},
			[87] = {
				grades = {
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
					{
						{
							bonus = { criticalDamage = 8 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
					{
						{
							bonus = { criticalDamage = 9 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
					{
						{
							bonus = { criticalDamage = 12 },
							kind = "spell",
							spell = "Sweeping Takedown",
						},
					},
				},
				key = "Monk_SweepingTakedown_CriticalExtraDamage",
				vocations = { 5 },
			},
			[88] = {
				grades = {
					{
						{
							bonus = { cooldown = 300 },
							kind = "spell",
							spell = "Focus Serenity",
						},
					},
					{
						{
							bonus = { cooldown = 300 },
							kind = "spell",
							spell = "Focus Serenity",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 300 },
							kind = "spell",
							spell = "Focus Serenity",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 300 },
							kind = "spell",
							spell = "Focus Serenity",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Monk_FocusSerenity_Cooldown",
				vocations = { 5 },
			},
			[89] = {
				grades = {
					{
						{
							bonus = { cooldown = 30 },
							kind = "spell",
							spell = "Focus Harmony",
						},
					},
					{
						{
							bonus = { cooldown = 30 },
							kind = "spell",
							spell = "Focus Harmony",
						},
						{ kind = "momentum", value = 0.33 },
					},
					{
						{
							bonus = { cooldown = 30 },
							kind = "spell",
							spell = "Focus Harmony",
						},
						{ kind = "momentum", value = 0.66 },
					},
					{
						{
							bonus = { cooldown = 30 },
							kind = "spell",
							spell = "Focus Harmony",
						},
						{ kind = "momentum", value = 1 },
					},
				},
				key = "Monk_FocusHarmony_Cooldown",
				vocations = { 5 },
			},
			[90] = {
				grades = {
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Mass Spirit Mend",
						},
					},
					{
						{
							bonus = { heal = 5 },
							kind = "spell",
							spell = "Mass Spirit Mend",
						},
					},
					{
						{
							bonus = { heal = 6 },
							kind = "spell",
							spell = "Mass Spirit Mend",
						},
					},
					{
						{
							bonus = { heal = 7 },
							kind = "spell",
							spell = "Mass Spirit Mend",
						},
					},
				},
				key = "Monk_MassSpiritMend_HealingIncrease",
				vocations = { 5 },
			},
			[91] = {
				grades = {
					{
						{ domain = 3, kind = "revelation", value = 150 },
						{ direct = true, domain = 3, kind = "revelation", value = 150 },
					},
					{
						{ domain = 3, kind = "revelation", value = 165 },
						{ direct = true, domain = 3, kind = "revelation", value = 165 },
					},
					{
						{ domain = 3, kind = "revelation", value = 180 },
						{ direct = true, domain = 3, kind = "revelation", value = 180 },
					},
					{
						{ domain = 3, kind = "revelation", value = 225 },
						{ direct = true, domain = 3, kind = "revelation", value = 225 },
					},
				},
				key = "Monk_RevelationMastery_AvatarOfBalance",
				vocations = { 5 },
			},
			[92] = {
				grades = {
					{
						{ domain = 1, kind = "revelation", value = 150 },
						{ direct = true, domain = 1, kind = "revelation", value = 150 },
					},
					{
						{ domain = 1, kind = "revelation", value = 165 },
						{ direct = true, domain = 1, kind = "revelation", value = 165 },
					},
					{
						{ domain = 1, kind = "revelation", value = 180 },
						{ direct = true, domain = 1, kind = "revelation", value = 180 },
					},
					{
						{ domain = 1, kind = "revelation", value = 225 },
						{ direct = true, domain = 1, kind = "revelation", value = 225 },
					},
				},
				key = "Monk_RevelationMastery_SpiritualBurst",
				vocations = { 5 },
			},
			[93] = {
				grades = {
					{
						{ domain = 2, kind = "revelation", value = 150 },
						{ direct = true, domain = 2, kind = "revelation", value = 150 },
					},
					{
						{ domain = 2, kind = "revelation", value = 165 },
						{ direct = true, domain = 2, kind = "revelation", value = 165 },
					},
					{
						{ domain = 2, kind = "revelation", value = 180 },
						{ direct = true, domain = 2, kind = "revelation", value = 180 },
					},
					{
						{ domain = 2, kind = "revelation", value = 225 },
						{ direct = true, domain = 2, kind = "revelation", value = 225 },
					},
				},
				key = "Monk_RevelationMastery_Ascetic",
				vocations = { 5 },
			},
		},
		supremeOrder = {
			{ 0, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 14, 16, 17, 19, 18, 20, 21, 22, 23 },
			{ 0, 1, 2, 3, 5, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41 },
			{ 0, 1, 2, 3, 4, 5, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58 },
			{ 0, 1, 2, 3, 4, 5, 59, 60, 61, 62, 63, 64, 66, 65, 67, 68, 69, 70, 71, 72, 73, 74, 75 },
			{ 0, 1, 2, 3, 5, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93 },
		},
		upgrade = {
			basic = {
				{ fragments = 5, gold = 2000000 },
				{ fragments = 15, gold = 5000000 },
				{ fragments = 30, gold = 30000000 },
			},
			supreme = {
				{ fragments = 5, gold = 5000000 },
				{ fragments = 15, gold = 12000000 },
				{ fragments = 30, gold = 75000000 },
			},
		},
	},
	monkQuest = { monksOnly = true, points = 10, shrines = 11 },
	pointsPerLevel = 1,
	revelation = {
		[0] = {
			{
				group = "stages",
				key = "giftOfLife",
				spellsByStage = { 0, 0, 0 },
			},
			{
				group = "stages",
				key = "giftOfLife",
				spellsByStage = { 0, 0, 0 },
			},
			{
				group = "stages",
				key = "giftOfLife",
				spellsByStage = { 0, 0, 0 },
			},
			{
				group = "stages",
				key = "giftOfLife",
				spellsByStage = { 0, 0, 0 },
			},
			{
				group = "stages",
				key = "giftOfLife",
				spellsByStage = { 0, 0, 0 },
			},
		},
		[1] = {
			{
				group = "stages",
				key = "executionersThrow",
				spell = "Executioner's Throw",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "stages",
				key = "divineGrenade",
				spell = "Divine Grenade",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "stages",
				key = "beamMastery",
				spell = "Great Death Beam",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "stages",
				key = "blessingOfTheGrove",
				spellsByStage = { 0, 0, 0 },
			},
			{
				group = "stages",
				key = "spiritualOutburst",
				spell = "Spiritual Outburst",
				spellsByStage = { 1, 2, 3 },
			},
		},
		[2] = {
			{
				group = "stages",
				key = "combatMastery",
				spellsByStage = { 0, 0, 0 },
			},
			{
				group = "stages",
				key = "divineEmpowerment",
				spell = "Divine Empowerment",
				spellsByStage = { 2, 3, 4 },
			},
			{
				group = "stages",
				key = "drainBody",
				spell = "Drain_Body_Spells",
				spellsByStage = { 2, 3, 4 },
			},
			{
				group = "stages",
				key = "twinBurst",
				spell = "Terra Burst",
				spellsByStage = { 2, 4, 6 },
			},
			{
				group = "stages",
				key = "ascetic",
				spellsByStage = { 0, 0, 0 },
			},
		},
		[3] = {
			{
				group = "avatar",
				key = "steel",
				spell = "Avatar of Steel",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "avatar",
				key = "light",
				spell = "Avatar of Light",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "avatar",
				key = "storm",
				spell = "Avatar of Storm",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "avatar",
				key = "nature",
				spell = "Avatar of Nature",
				spellsByStage = { 1, 2, 3 },
			},
			{
				group = "avatar",
				key = "balance",
				spell = "Avatar of Balance",
				spellsByStage = { 1, 2, 3 },
			},
		},
	},
	scrolls = {
		{ item = 43946, name = "abridged", points = 3 },
		{ item = 43947, name = "basic", points = 5 },
		{ item = 43948, name = "revised", points = 9 },
		{ item = 43949, name = "extended", points = 13 },
		{ item = 43950, name = "advanced", points = 20 },
	},
	slots = {
		{
			domain = 0,
			full = {
				{ instant = "battleInstinct" },
				{ instant = "positionalTactics" },
				{ instant = "runicMastery" },
				{ instant = "healingLink" },
				{ instant = "guidingPresence" },
			},
			max = 200,
			minTotal = 375,
			name = "GREEN_200",
			openedBy = { 2, 7 },
			perPoint = {
				{ health = 3, mana = 1 },
				{ health = 2, mana = 3 },
				{ health = 1, mana = 6 },
				{ health = 1, mana = 6 },
				{ health = 2, mana = 2 },
			},
			ring = 4,
		},
		{
			domain = 0,
			full = {
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
			},
			max = 150,
			minTotal = 225,
			name = "GREEN_TOP_150",
			openedBy = { 3, 8, 7 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 3,
		},
		{
			askedTwice = { 8 },
			domain = 0,
			full = {
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
			},
			max = 100,
			minTotal = 125,
			name = "GREEN_TOP_100",
			openedBy = { 4, 9, 8 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 2,
		},
		{
			domain = 1,
			full = {
				{ skill = "melee", skillValue = 1 },
				{ skill = "distance", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "fist", skillValue = 1 },
			},
			max = 100,
			minTotal = 125,
			name = "RED_TOP_100",
			openedBy = { 10, 3, 11, 5 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 2,
		},
		{
			domain = 1,
			full = {
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
			},
			max = 150,
			minTotal = 225,
			name = "RED_TOP_150",
			openedBy = { 4, 11, 12 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 3,
		},
		{
			domain = 1,
			full = {
				{
					spells = { "Front Sweep" },
				},
				{
					spells = { "Sharpshooter" },
				},
				{
					spells = { "Eternal Winter", "Hell's Core", "Rage of the Skies", "Wrath of Nature" },
				},
				{
					spells = { "Strong Ice Wave" },
				},
				{
					spells = { "Sweeping Takedown" },
				},
			},
			max = 200,
			minTotal = 375,
			name = "RED_200",
			openedBy = { 5, 12 },
			perPoint = {
				{ health = 3, mana = 1 },
				{ health = 2, mana = 3 },
				{ health = 1, mana = 6 },
				{ health = 1, mana = 6 },
				{ health = 2, mana = 2 },
			},
			ring = 4,
		},
		{
			domain = 0,
			full = {
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
			},
			max = 150,
			minTotal = 225,
			name = "GREEN_BOTTOM_150",
			openedBy = { 8, 13, 2 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 3,
		},
		{
			domain = 0,
			full = {
				{
					spells = { "Groundshaker" },
				},
				{
					spells = { "Strong Ethereal Spear" },
				},
				{
					spells = { "Magic Shield" },
				},
				{
					spells = { "Mass Healing" },
				},
				{
					spells = { "Mass Spirit Mend" },
				},
			},
			max = 100,
			minTotal = 125,
			name = "GREEN_MIDDLE_100",
			openedBy = { 3, 9, 14, 13 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 2,
		},
		{
			domain = 0,
			full = {
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
			},
			max = 75,
			minTotal = 50,
			name = "GREEN_TOP_75",
			openedBy = { 15, 10, 14, 8, 3 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 1,
		},
		{
			domain = 1,
			full = {
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
			},
			max = 75,
			minTotal = 50,
			name = "RED_TOP_75",
			openedBy = { 16, 9, 4, 11, 17 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 1,
		},
		{
			domain = 1,
			full = {
				{
					spells = { "Chivalrous Challenge" },
				},
				{
					spells = { "Divine Dazzle" },
				},
				{
					spells = { "Sap Strength" },
				},
				{
					spells = { "Nature's Embrace" },
				},
				{
					spells = { "Mystic Repulse" },
				},
			},
			max = 100,
			minTotal = 125,
			name = "RED_MIDDLE_100",
			openedBy = { 10, 17, 18, 4 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 2,
		},
		{
			domain = 1,
			full = {
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
			},
			max = 150,
			minTotal = 225,
			name = "RED_BOTTOM_150",
			openedBy = { 11, 18, 5 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 3,
		},
		{
			domain = 0,
			full = {
				{
					spells = { "Intense Wound Cleansing" },
				},
				{
					spells = { "Swift Foot" },
				},
				{
					spells = { "Energy Wave" },
				},
				{
					spells = { "Terra Wave" },
				},
				{
					spells = { "Chained Penance" },
				},
			},
			max = 100,
			minTotal = 125,
			name = "GREEN_BOTTOM_100",
			openedBy = { 8, 14, 19, 7 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 2,
		},
		{
			domain = 0,
			full = {
				{ skill = "melee", skillValue = 1 },
				{ skill = "distance", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "fist", skillValue = 1 },
			},
			max = 75,
			minTotal = 50,
			name = "GREEN_BOTTOM_75",
			openedBy = { 15, 20, 8, 13, 9 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 1,
		},
		{
			alwaysOpen = true,
			domain = 0,
			full = {
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
				{ vessel = 0 },
			},
			max = 50,
			minTotal = 0,
			name = "GREEN_50",
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 0,
		},
		{
			alwaysOpen = true,
			domain = 1,
			full = {
				{
					spells = { "Fierce Berserk" },
				},
				{
					spells = { "Divine Caldera" },
				},
				{
					spells = { "Great Fire Wave" },
				},
				{
					spells = { "Heal Friend" },
				},
				{
					spells = { "Flurry of Blows" },
				},
			},
			max = 50,
			minTotal = 0,
			name = "RED_50",
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 0,
		},
		{
			domain = 1,
			full = {
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
			},
			max = 75,
			minTotal = 50,
			name = "RED_BOTTOM_75",
			openedBy = { 16, 23, 18, 11, 10 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 1,
		},
		{
			domain = 1,
			full = {
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
				{ vessel = 1 },
			},
			max = 100,
			minTotal = 125,
			name = "RED_BOTTOM_100",
			openedBy = { 17, 24, 11, 12 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 2,
		},
		{
			domain = 2,
			full = {
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
			},
			max = 100,
			minTotal = 125,
			name = "BLUE_TOP_100",
			openedBy = { 20, 13, 26, 25 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 2,
		},
		{
			domain = 2,
			full = {
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
			},
			max = 75,
			minTotal = 50,
			name = "BLUE_TOP_75",
			openedBy = { 21, 14, 27, 26, 19 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 1,
		},
		{
			alwaysOpen = true,
			domain = 2,
			full = {
				{
					spells = { "Front Sweep" },
				},
				{
					spells = { "Sharpshooter" },
				},
				{
					spells = { "Eternal Winter", "Hell's Core", "Rage of the Skies", "Wrath of Nature" },
				},
				{
					spells = { "Strong Ice Wave" },
				},
				{
					spells = { "Sweeping Takedown" },
				},
			},
			max = 50,
			minTotal = 0,
			name = "BLUE_50",
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 0,
		},
		{
			alwaysOpen = true,
			domain = 3,
			full = {
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
			},
			max = 50,
			minTotal = 0,
			name = "PURPLE_50",
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 0,
		},
		{
			domain = 3,
			full = {
				{ skill = "melee", skillValue = 1 },
				{ skill = "distance", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "fist", skillValue = 1 },
			},
			max = 75,
			minTotal = 50,
			name = "PURPLE_TOP_75",
			openedBy = { 22, 17, 28, 29, 24 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 1,
		},
		{
			domain = 3,
			full = {
				{
					spells = { "Groundshaker" },
				},
				{
					spells = { "Strong Ethereal Spear" },
				},
				{
					spells = { "Magic Shield" },
				},
				{
					spells = { "Mass Healing" },
				},
				{
					spells = { "Mass Spirit Mend" },
				},
			},
			max = 100,
			minTotal = 125,
			name = "PURPLE_TOP_100",
			openedBy = { 23, 18, 29, 30 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 2,
		},
		{
			domain = 2,
			full = {
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
			},
			max = 150,
			minTotal = 225,
			name = "BLUE_TOP_150",
			openedBy = { 26, 19, 32 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 3,
		},
		{
			domain = 2,
			full = {
				{
					spells = { "Chivalrous Challenge" },
				},
				{
					spells = { "Divine Dazzle" },
				},
				{
					spells = { "Sap Strength" },
				},
				{
					spells = { "Nature's Embrace" },
				},
				{
					spells = { "Mystic Repulse" },
				},
			},
			max = 100,
			minTotal = 125,
			name = "BLUE_MIDDLE_100",
			openedBy = { 20, 27, 33, 19 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 2,
		},
		{
			domain = 2,
			full = {
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
			},
			max = 75,
			minTotal = 50,
			name = "BLUE_BOTTOM_75",
			openedBy = { 21, 28, 20, 26, 33 },
			perPoint = {
				{ health = 3 },
				{ health = 2 },
				{ health = 1 },
				{ health = 1 },
				{ health = 2 },
			},
			ring = 1,
		},
		{
			domain = 3,
			full = {
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
				{ manaLeech = 0.25 },
			},
			max = 75,
			minTotal = 50,
			name = "PURPLE_BOTTOM_75",
			openedBy = { 22, 27, 23, 29, 34 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 1,
		},
		{
			domain = 3,
			full = {
				{
					spells = { "Intense Wound Cleansing" },
				},
				{
					spells = { "Swift Foot" },
				},
				{
					spells = { "Energy Wave" },
				},
				{
					spells = { "Terra Wave" },
				},
				{
					spells = { "Chained Penance" },
				},
			},
			max = 100,
			minTotal = 125,
			name = "PURPLE_MIDDLE_100",
			openedBy = { 23, 28, 34, 24 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 2,
		},
		{
			domain = 3,
			full = {
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
			},
			max = 150,
			minTotal = 225,
			name = "PURPLE_TOP_150",
			openedBy = { 29, 24, 35 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 3,
		},
		{
			domain = 2,
			full = {
				{
					spells = { "Fierce Berserk" },
				},
				{
					spells = { "Divine Caldera" },
				},
				{
					spells = { "Great Fire Wave" },
				},
				{
					spells = { "Heal Friend" },
				},
				{
					spells = { "Flurry of Blows" },
				},
			},
			max = 200,
			minTotal = 375,
			name = "BLUE_200",
			openedBy = { 25, 32 },
			perPoint = {
				{ health = 3, mana = 1 },
				{ health = 2, mana = 3 },
				{ health = 1, mana = 6 },
				{ health = 1, mana = 6 },
				{ health = 2, mana = 2 },
			},
			ring = 4,
		},
		{
			domain = 2,
			full = {
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
				{ vessel = 2 },
			},
			max = 150,
			minTotal = 225,
			name = "BLUE_BOTTOM_150",
			openedBy = { 26, 33, 25 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 3,
		},
		{
			domain = 2,
			full = {
				{ skill = "melee", skillValue = 1 },
				{ skill = "distance", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "magic", skillValue = 1 },
				{ skill = "fist", skillValue = 1 },
			},
			max = 100,
			minTotal = 125,
			name = "BLUE_BOTTOM_100",
			openedBy = { 27, 34, 26, 32 },
			perPoint = {
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
				{ mitigation = 0.03 },
			},
			ring = 2,
		},
		{
			domain = 3,
			full = {
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
				{ vessel = 3 },
			},
			max = 100,
			minTotal = 125,
			name = "PURPLE_BOTTOM_100",
			openedBy = { 28, 33, 29, 35 },
			perPoint = {
				{ capacity = 5 },
				{ capacity = 4 },
				{ capacity = 2 },
				{ capacity = 2 },
				{ capacity = 5 },
			},
			ring = 2,
		},
		{
			domain = 3,
			full = {
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
				{ lifeLeech = 0.75 },
			},
			max = 150,
			minTotal = 225,
			name = "PURPLE_BOTTOM_150",
			openedBy = { 29, 34, 30 },
			perPoint = {
				{ mana = 1 },
				{ mana = 3 },
				{ mana = 6 },
				{ mana = 6 },
				{ mana = 2 },
			},
			ring = 3,
		},
		{
			domain = 3,
			full = {
				{ instant = "battleHealing" },
				{ instant = "ballisticMastery" },
				{ instant = "focusMastery" },
				{ instant = "runicMastery" },
				{ instant = "sanctuary" },
			},
			max = 200,
			minTotal = 375,
			name = "PURPLE_200",
			openedBy = { 30, 35 },
			perPoint = {
				{ health = 3, mana = 1 },
				{ health = 2, mana = 3 },
				{ health = 1, mana = 6 },
				{ health = 1, mana = 6 },
				{ health = 2, mana = 2 },
			},
			ring = 4,
		},
	},
	source = {
		canary = "3.6.1",
		fixes = {},
	},
	spells = {
		{
			{
				grades = {
					{ lifeLeech = 5 },
					{ damage = 14 },
				},
				name = "Front Sweep",
				slots = { 6, 21 },
			},
			{
				grades = {
					{ damage = 13 },
					{ cooldown = 2 },
				},
				name = "Groundshaker",
				slots = { 8, 24 },
			},
			{
				grades = {
					{ manaCost = 20 },
					{ additionalTarget = 1 },
				},
				name = "Chivalrous Challenge",
				slots = { 11, 26 },
			},
			{
				grades = {
					{ heal = 125 },
					{ cooldown = 300 },
				},
				name = "Intense Wound Cleansing",
				slots = { 13, 29 },
			},
			{
				grades = {
					{ manaCost = 30 },
					{ damage = 10 },
				},
				name = "Fierce Berserk",
				slots = { 16, 31 },
			},
		},
		{
			{
				grades = {
					{ secondaryGroupCooldown = 8 },
					{ cooldown = 6 },
				},
				name = "Sharpshooter",
				slots = { 6, 21 },
			},
			{
				grades = {
					{ cooldown = 2 },
					{ damage = 380 },
				},
				name = "Strong Ethereal Spear",
				slots = { 8, 24 },
			},
			{
				grades = {
					{ additionalTarget = 1 },
					{ cooldown = 4, duration = 4 },
				},
				name = "Divine Dazzle",
				slots = { 11, 26 },
			},
			{
				grades = {
					{ secondaryGroupCooldown = 8 },
					{ cooldown = 6 },
				},
				name = "Swift Foot",
				slots = { 13, 29 },
			},
			{
				grades = {
					{ manaCost = 20 },
					{ damage = 9 },
				},
				name = "Divine Caldera",
				slots = { 16, 31 },
			},
		},
		{
			{
				grades = {
					{},
					{ cooldown = 6 },
				},
				inScript = { 1 },
				name = "Magic Shield",
				slots = { 8, 24 },
			},
			{
				grades = {
					{ area = true },
					{ damageReduction = 1 },
				},
				name = "Sap Strength",
				slots = { 11, 26 },
			},
			{
				grades = {
					{ damage = 5 },
					{ area = true },
				},
				name = "Energy Wave",
				slots = { 13, 29 },
			},
			{
				grades = {
					{ criticalChance = 10, criticalDamage = 15 },
					{ damage = 5 },
				},
				name = "Great Fire Wave",
				slots = { 16, 31 },
			},
			{
				focus = true,
				grades = {
					{ damage = 5 },
					{ cooldown = 4, secondaryGroupCooldown = 4 },
				},
				name = "Focus Spells",
				slots = { 6, 21 },
			},
		},
		{
			{
				grades = {
					{ manaLeech = 3 },
					{ damage = 10 },
				},
				name = "Strong Ice Wave",
				slots = { 6, 21 },
			},
			{
				grades = {
					{ heal = 4 },
					{ area = true },
				},
				name = "Mass Healing",
				slots = { 8, 24 },
			},
			{
				grades = {
					{ heal = 11 },
					{ cooldown = 10 },
				},
				name = "Nature's Embrace",
				slots = { 11, 26 },
			},
			{
				grades = {
					{ damage = 7 },
					{ lifeLeech = 5 },
				},
				name = "Terra Wave",
				slots = { 13, 29 },
			},
			{
				grades = {
					{ manaCost = 10 },
					{ heal = 6 },
				},
				name = "Heal Friend",
				slots = { 16, 31 },
			},
		},
		{
			{
				grades = {
					{ heal = 8 },
					{ area = true },
				},
				name = "Mass Spirit Mend",
				slots = { 8, 24 },
			},
			{
				grades = {
					{ cooldown = 4 },
					{ damage = 40 },
				},
				name = "Mystic Repulse",
				slots = { 11, 26 },
			},
			{
				grades = {
					{ additionalTarget = 1 },
					{ additionalTarget = 2 },
				},
				name = "Chained Penance",
				slots = { 13, 29 },
			},
			{
				grades = {
					{ lifeLeech = 5 },
					{ damage = 12 },
				},
				name = "Flurry of Blows",
				slots = { 16, 31 },
			},
			{
				grades = {
					{ manaLeech = 3 },
					{ criticalChance = 10, criticalDamage = 25 },
				},
				name = "Sweeping Takedown",
				slots = { 6, 21 },
			},
		},
	},
	stageBonus = {
		{ damage = 4, healing = 4 },
		{ damage = 9, healing = 9 },
		{ damage = 20, healing = 20 },
	},
	thresholds = { 250, 500, 1000 },
}
