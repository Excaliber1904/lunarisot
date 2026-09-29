-- Phase 3 (#4): Grizzly Adams' Paw and Fur tasks (data-otservbr-global/lib/quests/killing_in_the_name_of.lua) against
-- TibiaWiki, Killing in the Name of... Quest/Spoiler (2026-09-28): kills, level range, experience, points, the
-- creatures that count, the boss and its achievement, for every task; and every creature/achievement exists.
local REF = {
	-- raceName = { kills, level range, exp, points, creatures, boss, achievement }
	["Crocodiles"] = { 300, 6, 49, 800, 1, { "crocodile" }, "Snapper", "Blood-Red Snapper" },
	["Badgers"] = { 300, 6, 49, 500, 1, { "badger" } },
	["Tarantulas"] = { 300, 6, 49, 1500, 2, { "tarantula" }, "Hide", "No More Hiding" },
	["Carniphilas"] = { 150, 6, 49, 2500, 3, { "carniphila" }, "Deathbine", "Rootless Behaviour" },
	["Stone Golems"] = { 200, 6, 49, 2000, 3, { "stone golem" } },
	["Mammoths"] = { 300, 6, 49, 5000, 3, { "mammoth" }, "Bloodtusk", "Meat Skewer" },
	["Gnarlhounds"] = { 300, 6, 49, 1000, 2, { "gnarlhound" } },
	["Terramites"] = { 300, 6, 49, 2500, 2, { "terramite" } },
	["Apes"] = { 300, 6, 49, 1000, 2, { "kongra", "merlkin", "sibang" } },
	["Thornback Tortoises"] = { 300, 6, 49, 1500, 2, { "thornback tortoise" } },
	["Gargoyles"] = { 200, 6, 49, 1500, 2, { "gargoyle" } },
	["Ice Golems"] = { 300, 50, 79, 12000, 2, { "ice golem" }, "Shardhead", "Breaking the Ice" },
	["Quara Scouts"] = { 400, 50, 79, 10000, 2, { "quara constrictor scout", "quara hydromancer scout", "quara mantassin scout", "quara pincher scout", "quara predator scout" } },
	["Mutated Rats"] = { 400, 50, 79, 10000, 2, { "mutated rat" }, "Esmeralda", "Twisted Mutation" },
	["Ancient Scarabs"] = { 250, 50, 79, 15000, 2, { "ancient scarab" }, "Fleshcrawler", "Crawling Death" },
	["Wyverns"] = { 300, 50, 79, 12000, 2, { "wyvern" } },
	["Lancer Beetles"] = { 300, 50, 79, 8000, 2, { "lancer beetle" } },
	["Wailing Widows"] = { 400, 50, 79, 12000, 3, { "wailing widow" } },
	["Killer Caimans"] = { 250, 50, 79, 10000, 2, { "killer caiman" } },
	["Bonebeasts"] = { 300, 50, 79, 12000, 2, { "bonebeast" }, "Ribstride", "Spareribs for Dinner" },
	["Crystal Spiders"] = { 300, 50, 79, 15000, 3, { "crystal spider" }, "Bloodweb", "Arachnoise" },
	["Mutated Tigers"] = { 250, 50, 79, 12000, 3, { "mutated tiger" } },
	["Underwater Quara"] = { 600, 80, 129, 15000, 3, { "quara constrictor", "quara hydromancer", "quara mantassin", "quara pincher", "quara predator" }, "Thul", "Back into the Abyss" },
	["Giant Spiders"] = { 500, 80, 129, 20000, 3, { "giant spider" }, "Old Widow", "Choking on Her Venom" },
	["Werewolves"] = { 300, 80, 129, 30000, 4, { "werewolf" }, "Hemming", "Howly Silence" },
	["Nightmares"] = { 400, 80, 129, 25000, 3, { "nightmare", "nightmare scion" }, "Tormentor", "Dream's Over" },
	["Hellspawns"] = { 600, 80, 129, 25000, 4, { "hellspawn" }, "Flameborn", "Scorched Flames" },
	["High Class Lizards"] = { 800, 80, 129, 30000, 3, { "lizard chosen", "lizard dragon priest", "lizard high guard", "lizard legionnaire", "lizard zaogun" }, "Fazzrah", "Zzztill Zzztanding!" },
	["Stampors"] = { 600, 80, 129, 20000, 3, { "stampor" }, "Tromphonyte", "Stepped on a Big Toe" },
	["Brimstone Bugs"] = { 500, 80, 129, 15000, 3, { "brimstone bug" }, "Sulphur Scuttler", "Something Smells" },
	["Mutated Bats"] = { 400, 80, 129, 20000, 2, { "mutated bat" }, "Bruise Payne", "Kapow!" },
	["Hydras"] = { 650, 130, nil, 30000, 3, { "hydra" }, "Many", "One Less" },
	["Serpent Spawns"] = { 800, 130, nil, 30000, 4, { "serpent spawn" }, "Noxious Spawn", "Hissing Downfall" },
	["Medusae"] = { 500, 130, nil, 40000, 5, { "medusa" }, "Gorgo", "The Serpent's Bride" },
	["Behemoths"] = { 700, 130, nil, 30000, 4, { "behemoth" }, "Stonecracker", "Just Cracked Me Up!" },
	["Sea Serpents"] = { 900, 130, nil, 30000, 4, { "sea serpent", "young sea serpent" }, "Leviathan", "The Drowned Sea God" },
	["Hellhounds"] = { 250, 130, nil, 40000, 5, { "hellhound" }, "Kerberos", "The Gates of Hell" },
	["Ghastly Dragons"] = { 500, 130, nil, 30000, 5, { "ghastly dragon" }, "Ethershreck", "Beautiful Agony" },
	["Drakens"] = { 900, 130, nil, 30000, 3, { "draken abomination", "draken elite", "draken spellweaver", "draken warmaster" }, "Paiz the Pauperizer", "Enter zze Draken!" },
	["Destroyers"] = { 650, 130, nil, 30000, 4, { "destroyer" }, "Bretzecutioner", "King of the Ring" },
	["Undead Dragons"] = { 400, 130, nil, 50000, 6, { "undead dragon" }, "Zanakeph", "Back from the Dead" },
	["Demons"] = { 6666, 130, nil, 100000, 0, { "demon", "infernal demon" } },
}

local function strip(name)
	return (name or ""):lower():gsub("^the ", "")
end

return function(t)
	local seen, problems = {}, {}
	for id, task in ipairs(tasks.GrizzlyAdams) do
		local ref = REF[task.raceName]
		local p = {}
		if not ref then
			p[#p + 1] = "not in TibiaWiki's list"
		else
			seen[task.raceName] = true
			local exp, points, ach, storage = 0, 0, nil, nil
			for _, r in ipairs(task.rewards) do
				local kind = tostring(r.type):lower()
				if kind == "exp" or kind == "experience" then
					exp = exp + r.value[1]
				elseif kind == "points" or kind == "point" then
					points = points + r.value[1]
				elseif kind == "achievement" or kind == "ach" then
					ach = r.value[1]
				end
			end
			if task.killsRequired ~= ref[1] then
				p[#p + 1] = string.format("kills %d (TibiaWiki %d)", task.killsRequired, ref[1])
			end
			if task.level[1] ~= ref[2] or (ref[3] and task.level[2] ~= ref[3]) then
				p[#p + 1] = string.format("levels %d-%d (TibiaWiki %d-%s)", task.level[1], task.level[2], ref[2], tostring(ref[3] or "+"))
			end
			if exp ~= ref[4] then
				p[#p + 1] = string.format("exp %d (TibiaWiki %d)", exp, ref[4])
			end
			if points ~= ref[5] then
				p[#p + 1] = string.format("points %d (TibiaWiki %d)", points, ref[5])
			end
			local have = {}
			for _, c in ipairs(task.creatures) do
				have[c:lower()] = true
				if not MonsterType(c) then
					p[#p + 1] = "creature '" .. c .. "' does not exist"
				end
			end
			for _, c in ipairs(ref[6]) do
				if not have[c] then
					p[#p + 1] = "does not count '" .. c .. "'"
				end
			end
			if strip(task.bossName) ~= strip(ref[7]) then
				p[#p + 1] = string.format("boss %s (TibiaWiki %s)", tostring(task.bossName), tostring(ref[7]))
			end
			if ref[8] and ach ~= ref[8] then
				p[#p + 1] = string.format("achievement %s (TibiaWiki %s)", tostring(ach), ref[8])
			end
			if ach and not Game.getAchievementInfoByName(ach) then
				p[#p + 1] = "achievement '" .. ach .. "' does not exist"
			end
		end
		if #p > 0 then
			problems[#problems + 1] = string.format("#%d %s: %s", id, task.raceName, table.concat(p, "; "))
		end
	end
	for name in pairs(REF) do
		if not seen[name] then
			problems[#problems + 1] = "missing task: " .. name
		end
	end
	table.sort(problems)
	for _, line in ipairs(problems) do
		t.log("  " .. line)
	end
	t.check(#problems == 0, string.format("%d Grizzly Adams tasks match TibiaWiki (%d differences)", #tasks.GrizzlyAdams, #problems))

	-- what Grizzly Adams says about a task names the kills it really needs
	local file = io.open("data-otservbr-global/npc/grizzly_adams.lua", "r")
	local text = file and file:read("*a") or ""
	if file then
		file:close()
	end
	local said, wrong = 0, {}
	for key, line in text:gmatch('%["([%a ]+)"%] = "([^"]*)"') do
		local id = getTaskByName(key)
		local n = tonumber(line:match("(%d+)"))
		if id and n then
			said = said + 1
			if n ~= tasks.GrizzlyAdams[id].killsRequired then
				wrong[#wrong + 1] = string.format("%s says %d, needs %d", key, n, tasks.GrizzlyAdams[id].killsRequired)
			end
		end
	end
	t.check(said > 30 and #wrong == 0, string.format("Grizzly Adams' %d task texts name the right number of kills%s", said, #wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))

	-- the other task givers' creatures exist (a wrong name never counts a kill)
	local bad = {}
	for giver, list in pairs(tasks) do
		if giver ~= "GrizzlyAdams" then
			for _, task in pairs(list) do
				for _, c in ipairs(task.creatures) do
					if not MonsterType(c) then
						bad[#bad + 1] = giver .. ": '" .. c .. "'"
					end
				end
			end
		end
	end
	table.sort(bad)
	t.check(#bad == 0, "every creature of the other task givers exists" .. (#bad > 0 and (": " .. table.concat(bad, ", ")) or ""))
	t.done()
end
