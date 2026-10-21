-- TibiaOT: Moon Hunts, LunarisOT's own task system (Phase 3 #5, D27; the owner-approved design is
-- deploy/TASK-SYSTEM.md). Orion the Moonhunter (Adventurers' Guild, reached from every major temple with the
-- Adventurer's Stone) gives kill tasks ("hunts") on one hunting ground, from six lists by level; three at once.
--
-- A kill counts for every player who damaged the creature (a summon's damage counts for its master) and, when such a
-- player's party shares experience, for the whole party: the rule of Tibia's own hunting tasks. Summons, Soul Pit
-- creatures and staff never count. The same kill also counts for Grizzly Adams, prey and the bestiary (real Tibia).
-- A finished hunt is claimed at Orion: a quarter of the hunt's base experience times the player's experience stage,
-- and Moon Marks (the list's number, double the first time a character finishes that hunt). No gold (D21). The
-- claimed hunt rests restSeconds; dropping a hunt keeps its kills. Moon Marks earned for life give the rank, which
-- unlocks Orion's shop (earned-only outfits and mounts, a bound backpack, prey wildcards with a weekly cap).
--
-- Data: `lunaris_hunts_players` (Marks to spend, earned, spent, hunts finished, first clears, the week's wildcards) and
-- `lunaris_hunts_progress` (one row per character and hunt touched: slot, kills, base experience, rest, times done)
-- are the truth, loaded at login. Kills are counted in memory and written every flushSeconds, at logout and at
-- shutdown; takes, drops, claims and purchases are written at once, claims and purchases with a line in
-- `lunaris_hunts_log` (earned = Marks + spent always adds up). The lists, hunts, ranks and offers are written to
-- `lunaris_hunts_catalog`, `_offers`, `_ranks` and `_meta` at start-up for the website (one source for both).
MoonHunts = {
	settings = {
		slots = 3,
		restSeconds = 20 * 60 * 60,
		expShare = 0.25, -- of the hunt's base experience, times the player's stage when claiming
		flushSeconds = 60,
		milestones = { 25, 50, 75 }, -- percent of the kills: a line on the status bar
		wildcardsPerWeek = 10, -- prey wildcards bought from Orion, per character and week (Monday to Sunday)
		wildcardMax = 50, -- the game's own limit (the store refuses above it too)
		npcName = "Orion",
		npcRange = 6, -- window buttons only work this close to Orion
	},
	lists = {
		{ level = 8, marks = 1 },
		{ level = 50, marks = 2 },
		{ level = 100, marks = 3 },
		{ level = 200, marks = 4 },
		{ level = 300, marks = 5 },
		{ level = 500, marks = 6 },
	},
	ranks = {
		{ name = "Wanderer", earned = 0 },
		{ name = "Tracker", earned = 50 },
		{ name = "Hunter", earned = 200 },
		{ name = "Moonhunter", earned = 500, key = "moonhunter" },
		{ name = "Night Warden", earned = 1000, key = "night-warden" },
		{ name = "Lunar Legend", earned = 2000, key = "lunar-legend" },
	},
	-- creature names as in the monster files (lower case); one hunt = one hunting ground (deploy/TASK-SYSTEM.md)
	hunts = {
		-- List 1, level 8+
		{ id = "rotworms", list = 1, name = "Rotworms", kills = 250, creatures = { "rotworm", "carrion worm" } },
		{ id = "trolls", list = 1, name = "Trolls", kills = 250, creatures = { "troll", "swamp troll", "frost troll", "island troll", "troll champion", "troll legionnaire", "furious troll" } },
		{ id = "orcs", list = 1, name = "Orcs", kills = 300, creatures = { "orc", "orc spearman", "orc warrior", "orc shaman", "orc rider", "orc berserker", "orc leader", "orc warlord", "orc marauder" } },
		{ id = "minotaurs", list = 1, name = "Minotaurs", kills = 300, creatures = { "minotaur", "minotaur archer", "minotaur mage", "minotaur guard" } },
		{ id = "dwarves", list = 1, name = "Dwarves", kills = 300, creatures = { "dwarf", "dwarf soldier", "dwarf guard", "dwarf geomancer" } },
		{ id = "amazons", list = 1, name = "Amazons", kills = 250, creatures = { "amazon", "valkyrie", "witch" } },
		{ id = "crypts", list = 1, name = "Crypts", kills = 300, creatures = { "skeleton", "skeleton warrior", "ghoul", "ghost", "crypt shambler", "mummy" } },
		{ id = "desert-insects", list = 1, name = "Desert Insects", kills = 300, creatures = { "larva", "scarab", "scorpion" } },
		{ id = "cyclopes", list = 1, name = "Cyclopes", kills = 250, creatures = { "cyclops", "cyclops drone", "cyclops smith" } },
		{ id = "elves", list = 1, name = "Elves", kills = 250, creatures = { "elf", "elf scout", "elf arcanist" } },
		{ id = "pirates", list = 1, name = "Pirates", kills = 300, creatures = { "pirate marauder", "pirate cutthroat", "pirate buccaneer", "pirate corsair", "pirate skeleton", "pirate ghost" } },
		{ id = "barbarians", list = 1, name = "Barbarians", kills = 250, creatures = { "barbarian headsplitter", "barbarian skullhunter", "barbarian brutetamer", "barbarian bloodwalker" } },
		-- List 2, level 50+
		{ id = "dragons", list = 2, name = "Dragons", kills = 400, creatures = { "dragon", "dragon hatchling" } },
		{ id = "coryms", list = 2, name = "Coryms", kills = 500, creatures = { "corym charlatan", "corym skirmisher", "corym vanguard" } },
		{ id = "ancient-scarabs", list = 2, name = "Ancient Scarabs", kills = 350, creatures = { "ancient scarab" } },
		{ id = "quaras", list = 2, name = "Quaras", kills = 400, creatures = { "quara constrictor", "quara mantassin", "quara hydromancer", "quara pincher", "quara predator", "quara constrictor scout", "quara mantassin scout", "quara hydromancer scout", "quara pincher scout", "quara predator scout" } },
		{ id = "the-cult", list = 2, name = "The Cult", kills = 400, creatures = { "novice of the cult", "acolyte of the cult", "adept of the cult", "enlightened of the cult" } },
		{ id = "yalahar-mutants", list = 2, name = "Yalahar Mutants", kills = 400, creatures = { "mutated rat", "mutated bat", "mutated tiger", "mutated human" } },
		{ id = "wyverns", list = 2, name = "Wyverns", kills = 400, creatures = { "wyvern" } },
		{ id = "vampires", list = 2, name = "Vampires", kills = 400, creatures = { "vampire", "vampire bride", "vampire viscount" } },
		{ id = "zzaion-lizards", list = 2, name = "Zzaion Lizards", kills = 400, creatures = { "lizard templar", "lizard sentinel", "lizard snakecharmer", "lizard legionnaire", "lizard dragon priest" } },
		{ id = "djinns", list = 2, name = "Djinns", kills = 400, creatures = { "blue djinn", "green djinn", "marid", "efreet" } },
		{ id = "giant-spiders", list = 2, name = "Giant Spiders", kills = 300, creatures = { "giant spider" } },
		{ id = "necromancers", list = 2, name = "Necromancers", kills = 400, creatures = { "necromancer", "priestess", "bonebeast", "demon skeleton", "lich" } },
		-- List 3, level 100+
		{ id = "dragon-lords", list = 3, name = "Dragon Lords", kills = 500, creatures = { "dragon lord", "dragon lord hatchling" } },
		{ id = "frost-dragons", list = 3, name = "Frost Dragons", kills = 500, creatures = { "frost dragon", "frost dragon hatchling" } },
		{ id = "hydras", list = 3, name = "Hydras", kills = 400, creatures = { "hydra" } },
		{ id = "wyrms", list = 3, name = "Wyrms", kills = 500, creatures = { "wyrm", "elder wyrm" } },
		{ id = "werecreatures", list = 3, name = "Werecreatures", kills = 500, creatures = { "werewolf", "werebear", "wereboar", "werebadger", "werefox" } },
		{ id = "nightmares", list = 3, name = "Nightmares", kills = 400, creatures = { "nightmare", "nightmare scion" } },
		{ id = "zao-lizards", list = 3, name = "Zao Lizards", kills = 600, creatures = { "lizard chosen", "lizard high guard", "lizard zaogun", "lizard legionnaire", "lizard dragon priest" } },
		{ id = "deeplings", list = 3, name = "Deeplings", kills = 500, creatures = { "deepling warrior", "deepling spellsinger", "deepling guard", "deepling elite", "deepling scout", "deepling brawler", "deepling worker" } },
		{ id = "sea-serpents", list = 3, name = "Sea Serpents", kills = 500, creatures = { "sea serpent", "young sea serpent" } },
		{ id = "oramond-minotaurs", list = 3, name = "Oramond Minotaurs", kills = 500, creatures = { "minotaur hunter", "mooh'tah warrior", "worm priestess", "moohtant", "execowtioner" } },
		{ id = "glooth-factory", list = 3, name = "Glooth Factory", kills = 500, creatures = { "glooth bandit", "glooth brigand", "glooth golem", "rustheap golem", "glooth anemone", "glooth blob" } },
		{ id = "lost-dwarves", list = 3, name = "Lost Dwarves", kills = 600, creatures = { "lost basher", "lost thrower", "lost husher" } },
		{ id = "behemoths", list = 3, name = "Behemoths", kills = 400, creatures = { "behemoth" } },
		-- List 4, level 200+
		{ id = "grim-reapers", list = 4, name = "Grim Reapers", kills = 600, creatures = { "grim reaper" } },
		{ id = "demons", list = 4, name = "Demons", kills = 400, creatures = { "demon" } },
		{ id = "demon-hordes", list = 4, name = "Demon Hordes", kills = 700, creatures = { "destroyer", "hellspawn", "dark torturer", "hellhound", "diabolic imp", "plaguesmith", "hellfire fighter" } },
		{ id = "asuras", list = 4, name = "Asuras", kills = 700, creatures = { "dawnfire asura", "midnight asura", "frost flower asura" } },
		{ id = "medusas", list = 4, name = "Medusas", kills = 600, creatures = { "medusa", "serpent spawn" } },
		{ id = "draken", list = 4, name = "Draken", kills = 700, creatures = { "draken warmaster", "draken spellweaver", "draken elite", "draken abomination" } },
		-- the Hyaena Lairs are open; the Lion Sanctum since 2026-10-02 through the An Ancient Feud quest (Domizian's phrase
		-- opens its door, his Lion Ring the lower floor; data-otservbr-global/lib/quests/ancient_feud.lua)
		{ id = "werelions", list = 4, name = "Werelions and Werehyaenas", kills = 700, creatures = { "werelion", "werelioness", "white lion", "werehyaena", "werehyaena shaman" } },
		{ id = "the-hive", list = 4, name = "The Hive", kills = 700, creatures = { "kollos", "spidris", "spidris elite", "hive overseer", "crawler", "spitter", "waspoid", "swarmer", "insectoid worker" } },
		{ id = "roshamuul", list = 4, name = "Roshamuul", kills = 700, creatures = { "frazzlemaw", "guzzlemaw", "silencer", "retching horror", "choking fear", "shock head" } },
		{ id = "lost-souls", list = 4, name = "Lost Souls", kills = 700, creatures = { "lost soul", "flimsy lost soul", "mean lost soul", "freakish lost soul" } },
		{ id = "spectres", list = 4, name = "Spectres", kills = 600, creatures = { "gazer spectre", "ripper spectre", "burster spectre" } },
		{ id = "ogres", list = 4, name = "Ogres", kills = 600, creatures = { "ogre rowdy", "ogre ruffian", "ogre sage" } },
		-- LunarisOT's own (2026-10-05): the catacombs of the Hall of Phases below Drefia (The Almanac of the Dark Orders).
		-- `requires`: offered and taken only by characters who have entered the crypt once (nobody takes a hunt whose
		-- ground they cannot reach)
		{ id = "hall-of-phases", list = 4, name = "Hall of Phases", kills = 700, creatures = { "moonbound werehyaena", "moonbound shaman", "phase keeper", "moonwailer" }, requires = function(player)
			return Almanac ~= nil and Almanac.hasEntered(player)
		end, requiresText = "You have not found the Hall of Phases yet." },
		-- List 5, level 300+
		-- reachable since 2026-10-01: the boat at the broken bridge north of Ankrahmun, level 250+ (cobra_bastion/actions_boat.lua)
		{ id = "cobra-bastion", list = 5, name = "Cobra Bastion", kills = 800, creatures = { "cobra assassin", "cobra scout", "cobra vizier" } },
		{ id = "falcon-bastion", list = 5, name = "Falcon Bastion", kills = 800, creatures = { "falcon knight", "falcon paladin" } },
		{ id = "issavi-sphinxes", list = 5, name = "Issavi Sphinxes", kills = 800, creatures = { "sphinx", "feral sphinx", "lamassu", "manticore", "black sphinx acolyte", "priestess of the wild sun" } },
		{ id = "infernal-demons", list = 5, name = "Infernal Demons", kills = 800, creatures = { "vexclaw", "grimeleech", "hellflayer" } },
		{ id = "ingol", list = 5, name = "Ingol", kills = 800, creatures = { "boar man", "carnivostrich", "harpy", "liodile", "rhindeer", "crape man" } },
		{ id = "kilmaresh-ruins", list = 5, name = "Kilmaresh Ruins", kills = 800, creatures = { "bashmu", "juvenile bashmu", "girtablilu warrior", "venerable girtablilu" } },
		{ id = "true-asuras", list = 5, name = "True Asuras", kills = 800, creatures = { "true dawnfire asura", "true midnight asura", "true frost flower asura" } },
		{ id = "nagas", list = 5, name = "Nagas", kills = 700, creatures = { "naga warrior", "naga archer", "makara" } },
		-- closed: the breeding ground is only reached through the 20 Years a Cook quest, not in this datapack yet
		{ id = "nimmersatts-dragons", list = 5, name = "Nimmersatt's Dragons", kills = 800, creatures = { "dragolisk", "mega dragon", "wardragon" }, closed = "the 20 Years a Cook quest is not built yet" },
		-- List 6, level 500+
		{ id = "secret-library", list = 6, name = "Secret Library", kills = 1000, creatures = { "cursed book", "energetic book", "icecold book", "burning book", "biting book", "guardian of tales", "energuardian of tales", "knowledge elemental", "brain squid", "rage squid", "squid warden", "ink blob", "animated feather" } },
		{ id = "soul-war", list = 6, name = "Soul War", kills = 1000, creatures = { "branchy crawler", "capricious phantom", "mould phantom", "distorted phantom", "vibrant phantom", "many faces", "rotten golem", "turbulent elemental", "bony sea devil", "cloak of terror", "courage leech" } },
		{ id = "brachiodemons", list = 6, name = "Brachiodemons", kills = 1000, creatures = { "brachiodemon", "infernal demon", "infernal phantom" } },
		{ id = "rotten-blood", list = 6, name = "Rotten Blood", kills = 1000, creatures = { "oozing corpus", "oozing carcass", "sopping corpus", "sopping carcass", "darklight emitter", "darklight construct", "darklight striker", "darklight matter", "darklight source", "mycobiontic beetle", "converter", "bloated man-maggot", "rotten man-maggot", "meandering mushroom", "wandering pillar", "walking pillar" } },
		{ id = "gnomprona", list = 6, name = "Gnomprona", kills = 1000, creatures = { "sulphur spouter", "stalking stalk", "mantosaurus", "sabretooth", "headpecker", "mercurial menace", "emerald tortoise", "gore horn", "nighthunter", "hulking prehemoth", "gorerilla", "noxious ripptor", "sulphider", "undertaker", "shrieking cry-stal" } },
		{ id = "inferniarchs", list = 6, name = "Inferniarchs", kills = 1000, creatures = { "sineater inferniarch", "gorger inferniarch", "broodrider inferniarch", "hellhunter inferniarch", "spellreaper inferniarch", "brinebrute inferniarch" } },
	},
	-- Orion's shop. rank = the index in `ranks`; outfits are { male, female } look types (outfits.xml)
	offers = {
		{ id = "moon-backpack", name = "Moon Backpack", price = 50, rank = 2, item = 9604 },
		{ id = "boisterous-bull", name = "Boisterous Bull", price = 150, rank = 2, mount = 213 },
		{ id = "surly-steer", name = "Surly Steer", price = 300, rank = 3, mount = 214 },
		{ id = "obstinate-ox", name = "Obstinate Ox", price = 450, rank = 4, mount = 215 },
		-- owner 2026-10-01: the Darklight Evoker is the top outfit (real Tibia's store: 1,500 coins against the Doom
		-- Knight's 600), so it takes the Night Warden tier and the Doom Knight the Hunter/Moonhunter one
		{ id = "doom-knight", name = "Doom Knight", price = 400, rank = 3, outfit = { 1713, 1714 } },
		{ id = "doom-knight-1", name = "Doom Knight addon 1", price = 250, rank = 4, outfit = { 1713, 1714 }, addon = 1 },
		{ id = "doom-knight-2", name = "Doom Knight addon 2", price = 250, rank = 4, outfit = { 1713, 1714 }, addon = 2 },
		{ id = "darklight-evoker", name = "Darklight Evoker", price = 600, rank = 5, outfit = { 1675, 1676 } },
		{ id = "darklight-evoker-1", name = "Darklight Evoker addon 1", price = 350, rank = 5, outfit = { 1675, 1676 }, addon = 1 },
		{ id = "darklight-evoker-2", name = "Darklight Evoker addon 2", price = 350, rank = 5, outfit = { 1675, 1676 }, addon = 2 },
		{ id = "glacier-wyrm", name = "Glacier Wyrm", price = 700, rank = 5, mount = 228 },
		{ id = "bog-tyrant", name = "Bog Tyrant", price = 700, rank = 5, mount = 229 },
		{ id = "crimson-fang", name = "Crimson Fang", price = 1000, rank = 6, mount = 230 },
		{ id = "wildcards", name = "5 Prey Wildcards", price = 20, rank = 1, wildcards = 5 },
	},
	STORAGE_STARTED = Storage.MoonHunts.Started, -- the Quest Log entry
	STORAGE_SLOTS = { Storage.MoonHunts.Slot1, Storage.MoonHunts.Slot2, Storage.MoonHunts.Slot3 }, -- 0 empty, 1 hunting, 2 done

	-- state
	players = {}, -- guid -> state (MoonHunts.load)
	byId = {}, -- hunt id -> hunt
	byCreature = {}, -- creature name (lower case) -> { hunt, ... }
	offerById = {},
	lastFlush = 0,
}

local MH = MoonHunts

-- a hunt whose hunting ground nobody can reach yet stays in the file with `closed` (the reason), and is offered again
-- by removing that one field once the way in exists (deploy/LAUNCH-PLAN.md lists what is missing)
MH.closed = {}
do
	local open = {}
	for _, hunt in ipairs(MH.hunts) do
		if hunt.closed then
			MH.closed[#MH.closed + 1] = hunt
		else
			open[#open + 1] = hunt
		end
	end
	MH.hunts = open
end

for position, hunt in ipairs(MH.hunts) do
	hunt.position = position
	hunt.level = MH.lists[hunt.list].level
	hunt.marks = MH.lists[hunt.list].marks
	MH.byId[hunt.id] = hunt
	for _, name in ipairs(hunt.creatures) do
		local list = MH.byCreature[name] or {}
		list[#list + 1] = hunt
		MH.byCreature[name] = list
	end
end
for position, offer in ipairs(MH.offers) do
	offer.position = position
	MH.offerById[offer.id] = offer
end

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_players` (
	`player_id` INT NOT NULL,
	`marks` INT UNSIGNED NOT NULL DEFAULT 0,
	`earned` INT UNSIGNED NOT NULL DEFAULT 0,
	`spent` INT UNSIGNED NOT NULL DEFAULT 0,
	`finished` INT UNSIGNED NOT NULL DEFAULT 0,
	`first_clears` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`wildcard_week` INT UNSIGNED NOT NULL DEFAULT 0,
	`wildcards_bought` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`updated_at` INT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`player_id`),
	KEY `earned` (`earned`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_progress` (
	`player_id` INT NOT NULL,
	`hunt_id` VARCHAR(32) NOT NULL,
	`slot` TINYINT UNSIGNED NOT NULL DEFAULT 0,
	`kills` INT UNSIGNED NOT NULL DEFAULT 0,
	`base_exp` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`rest_until` INT UNSIGNED NOT NULL DEFAULT 0,
	`times_done` INT UNSIGNED NOT NULL DEFAULT 0,
	`first_done_at` INT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`player_id`, `hunt_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- kind: claim (marks > 0, experience), buy (marks < 0), gm (a GM's correction), quest (a quest's reward: MH.addMarks)
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_log` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`player_id` INT NOT NULL,
	`kind` VARCHAR(8) NOT NULL,
	`subject` VARCHAR(32) NOT NULL,
	`marks` INT NOT NULL,
	`experience` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`created_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	KEY `player` (`player_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_catalog` (
	`hunt_id` VARCHAR(32) NOT NULL,
	`list` TINYINT UNSIGNED NOT NULL,
	`position` SMALLINT UNSIGNED NOT NULL,
	`name` VARCHAR(64) NOT NULL,
	`kills` INT UNSIGNED NOT NULL,
	`marks` TINYINT UNSIGNED NOT NULL,
	`min_level` SMALLINT UNSIGNED NOT NULL,
	`creatures` TEXT NOT NULL,
	PRIMARY KEY (`hunt_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_offers` (
	`offer_id` VARCHAR(32) NOT NULL,
	`position` SMALLINT UNSIGNED NOT NULL,
	`name` VARCHAR(64) NOT NULL,
	`price` INT UNSIGNED NOT NULL,
	`rank` TINYINT UNSIGNED NOT NULL,
	`kind` VARCHAR(10) NOT NULL,
	`look_male` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`look_female` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`addon` TINYINT UNSIGNED NOT NULL DEFAULT 0,
	`mount_id` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`mount_look` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	`item_id` INT UNSIGNED NOT NULL DEFAULT 0,
	`amount` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`offer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_ranks` (
	`position` TINYINT UNSIGNED NOT NULL,
	`name` VARCHAR(32) NOT NULL,
	`earned` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`position`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_hunts_meta` (
	`name` VARCHAR(32) NOT NULL,
	`value` VARCHAR(255) NOT NULL,
	PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- ------------------------------------------------------------------------------------------------------ helpers

local function plural(n, one, many)
	return n == 1 and one or (many or one .. "s")
end

local function number(n)
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return formatted:sub(1, 1) == "," and formatted:sub(2) or formatted
end
MH.number = number

--- The week the wildcard cap counts in (Monday to Sunday, server time): e.g. 202649.
function MH.weekId(time)
	time = time or os.time()
	return tonumber(os.date("%Y", time)) * 100 + tonumber(os.date("%W", time))
end

function MH.rankIndex(earned)
	local index = 1
	for i, rank in ipairs(MH.ranks) do
		if earned >= rank.earned then
			index = i
		end
	end
	return index
end

function MH.state(player)
	return MH.players[player:getGuid()]
end

function MH.counts(player)
	return not player:getGroup():getAccess()
end

--- A hunt's line for windows and !hunt: "Dragons 123/400".
function MH.progressText(hunt, entry)
	return string.format("%s %d/%d", hunt.name, math.min(entry.kills, hunt.kills), hunt.kills)
end

function MH.isComplete(hunt, entry)
	return entry.slot > 0 and entry.kills >= hunt.kills
end

function MH.restLeft(entry, now)
	return math.max(0, (entry.restUntil or 0) - (now or os.time()))
end

function MH.duration(seconds)
	local hours = math.floor(seconds / 3600)
	local minutes = math.ceil((seconds % 3600) / 60)
	if minutes == 60 then
		hours, minutes = hours + 1, 0
	end
	if hours > 0 then
		return minutes > 0 and string.format("%dh %dmin", hours, minutes) or string.format("%dh", hours)
	end
	return string.format("%dmin", math.max(1, minutes))
end

-- ------------------------------------------------------------------------------------------------------ saving

local function entryRow(guid, huntId, e)
	return string.format("(%d, %s, %d, %d, %d, %d, %d, %d)", guid, db.escapeString(huntId), e.slot, e.kills, e.exp, e.restUntil, e.done, e.firstAt)
end

local UPSERT_PROGRESS = "INSERT INTO `lunaris_hunts_progress` (`player_id`, `hunt_id`, `slot`, `kills`, `base_exp`, `rest_until`, `times_done`, `first_done_at`) VALUES %s ON DUPLICATE KEY UPDATE `slot` = VALUES(`slot`), `kills` = VALUES(`kills`), `base_exp` = VALUES(`base_exp`), `rest_until` = VALUES(`rest_until`), `times_done` = VALUES(`times_done`), `first_done_at` = VALUES(`first_done_at`)"

--- Writes the changed hunts of one character (or of everyone online) in one query, on the game thread (see below).
function MH.flush(guid, sync)
	local rows, owners = {}, {}
	local function collect(id, s)
		-- LunarisOT (cloud T2-02, the steward's review): Marks the database refused are written again (MH.savePlayer)
		if s.marksUnsaved then
			MH.savePlayer(id)
		end
		for huntId in pairs(s.dirty) do
			local e = s.hunts[huntId]
			if e then
				rows[#rows + 1] = entryRow(id, huntId, e)
				owners[#rows] = { s, huntId }
			end
		end
		s.dirty = {}
	end
	if guid then
		local s = MH.players[guid]
		if s then
			collect(guid, s)
		end
	else
		for id, s in pairs(MH.players) do
			collect(id, s)
		end
	end
	-- Written at once, in order (2026-10-06, the Astra 03 chat's scan): Canary runs every db.asyncQuery as its own
	-- thread-pool task with no order between them, and these rows are absolute values, so an older upsert landing last
	-- (the minute's flush against a claim's) could bring back kills already claimed. A batch of at most 200 small rows
	-- costs the dispatcher a few milliseconds. (`sync` is kept for the callers that pass it.) A batch the database
	-- refused stays to be written: its hunts are marked changed again (the next flush retries them).
	for i = 1, #rows, 200 do
		local last = math.min(i + 199, #rows)
		if not db.query(string.format(UPSERT_PROGRESS, table.concat(rows, ", ", i, last))) then
			for k = i, last do
				local s, huntId = owners[k][1], owners[k][2]
				s.dirty[huntId] = true
			end
			logger.error("[MoonHunts] {} hunt progress row(s) were not saved; they are kept for the next flush", last - i + 1)
		end
	end
	return #rows
end

--- A character's Marks and counts, written at once (absolute values: see MH.flush; claims and purchases come back
--- to back and must reach the database in their order).
function MH.savePlayer(guid)
	local s = MH.players[guid]
	if not s then
		return
	end
	-- LunarisOT (cloud T2-02, the steward's review): a write the database refused is kept for the next flush (the
	-- minute's MH.tick, the logout; the state stays in memory until then). What the Marks paid for is saved with the
	-- player at once (MH.buy), so Marks left unwritten would come back at the next login with the goods kept.
	if db.query(string.format("INSERT INTO `lunaris_hunts_players` (`player_id`, `marks`, `earned`, `spent`, `finished`, `first_clears`, `wildcard_week`, `wildcards_bought`, `updated_at`) VALUES (%d, %d, %d, %d, %d, %d, %d, %d, %d) ON DUPLICATE KEY UPDATE `marks` = VALUES(`marks`), `earned` = VALUES(`earned`), `spent` = VALUES(`spent`), `finished` = VALUES(`finished`), `first_clears` = VALUES(`first_clears`), `wildcard_week` = VALUES(`wildcard_week`), `wildcards_bought` = VALUES(`wildcards_bought`), `updated_at` = VALUES(`updated_at`)",
		guid, s.marks, s.earned, s.spent, s.finished, s.firsts, s.wildcardWeek, s.wildcardsBought, os.time())) then
		s.marksUnsaved = nil
		return true
	end
	s.marksUnsaved = true
	logger.error("[MoonHunts] the Moon Marks of player {} were not saved; the next flush writes them again", guid)
	return false
end

function MH.log(guid, kind, subject, marks, experience)
	db.asyncQuery(string.format("INSERT INTO `lunaris_hunts_log` (`player_id`, `kind`, `subject`, `marks`, `experience`, `created_at`) VALUES (%d, %s, %s, %d, %d, %d)",
		guid, db.escapeString(kind), db.escapeString(subject), marks, experience or 0, os.time()))
end

-- ------------------------------------------------------------------------------------------------------ loading

--- Loads a character's Moon Hunts at login (two small indexed queries) and puts the Quest Log storages in step.
function MH.load(player)
	local guid = player:getGuid()
	if MH.players[guid] then
		-- logged out and back in before the tick let the state go: memory is newer than the queued writes
		MH.syncQuestLog(player)
		return MH.players[guid]
	end
	local s = { marks = 0, earned = 0, spent = 0, finished = 0, firsts = 0, wildcardWeek = 0, wildcardsBought = 0, hunts = {}, slots = {}, dirty = {} }
	local resultId = db.storeQuery(string.format("SELECT `marks`, `earned`, `spent`, `finished`, `first_clears`, `wildcard_week`, `wildcards_bought` FROM `lunaris_hunts_players` WHERE `player_id` = %d", guid))
	if resultId then
		s.marks = Result.getNumber(resultId, "marks")
		s.earned = Result.getNumber(resultId, "earned")
		s.spent = Result.getNumber(resultId, "spent")
		s.finished = Result.getNumber(resultId, "finished")
		s.firsts = Result.getNumber(resultId, "first_clears")
		s.wildcardWeek = Result.getNumber(resultId, "wildcard_week")
		s.wildcardsBought = Result.getNumber(resultId, "wildcards_bought")
		Result.free(resultId)
	end
	resultId = db.storeQuery(string.format("SELECT `hunt_id`, `slot`, `kills`, `base_exp`, `rest_until`, `times_done`, `first_done_at` FROM `lunaris_hunts_progress` WHERE `player_id` = %d", guid))
	if resultId then
		repeat
			local huntId = Result.getString(resultId, "hunt_id")
			local e = {
				slot = Result.getNumber(resultId, "slot"),
				kills = Result.getNumber(resultId, "kills"),
				exp = Result.getNumber(resultId, "base_exp"),
				restUntil = Result.getNumber(resultId, "rest_until"),
				done = Result.getNumber(resultId, "times_done"),
				firstAt = Result.getNumber(resultId, "first_done_at"),
			}
			s.hunts[huntId] = e
			if not MH.byId[huntId] then
				e.slot = 0 -- a hunt removed from the lists: its kills stay saved, its slot is free again
				s.dirty[huntId] = true
			elseif e.slot > 0 then
				if e.slot <= MH.settings.slots and not s.slots[e.slot] then
					s.slots[e.slot] = huntId
				else
					e.slot = 0
					s.dirty[huntId] = true
				end
			end
		until not Result.next(resultId)
		Result.free(resultId)
	end
	MH.players[guid] = s
	MH.syncQuestLog(player)
	return s
end

--- At logout: write the kills now (the state leaves memory at the next tick, see MH.tick).
function MH.unload(player)
	MH.flush(player:getGuid())
end

--- The Quest Log's three slot missions: 0 empty, 1 hunting, 2 ready to claim. Setting the same value again refreshes
--- the client's quest tracker (Grizzly Adams' tasks do the same).
function MH.syncQuestLog(player)
	local s = MH.state(player)
	if not s then
		return
	end
	local any = false
	for slot, key in ipairs(MH.STORAGE_SLOTS) do
		local huntId = s.slots[slot]
		local value = 0
		if huntId then
			any = true
			value = MH.isComplete(MH.byId[huntId], s.hunts[huntId]) and 2 or 1
		end
		player:setStorageValue(key, value)
	end
	if any or s.earned > 0 then
		player:setStorageValue(MH.STORAGE_STARTED, 1)
	end
end

function MH.questDescription(player, slot)
	local s = MH.state(player)
	local huntId = s and s.slots[slot]
	if not huntId then
		return "This hunt slot is free. Ask Orion in the Adventurers' Guild for a hunt."
	end
	local hunt, e = MH.byId[huntId], s.hunts[huntId]
	local text = string.format("%s (list %d): %d of %d killed.", hunt.name, hunt.list, math.min(e.kills, hunt.kills), hunt.kills)
	if MH.isComplete(hunt, e) then
		text = text .. " Done! Claim your reward from Orion in the Adventurers' Guild."
	end
	return text .. "\n\nCounts: " .. table.concat(hunt.creatures, ", ") .. "."
end

function MH.rankDescription(player)
	local s = MH.state(player)
	if not s then
		return ""
	end
	local index = MH.rankIndex(s.earned)
	local text = string.format("Rank: %s. Moon Marks: %s to spend, %s earned in all. Hunts finished: %s.", MH.ranks[index].name, number(s.marks), number(s.earned), number(s.finished))
	local nextRank = MH.ranks[index + 1]
	if nextRank then
		text = text .. string.format(" Next rank: %s at %s Moon Marks earned.", nextRank.name, number(nextRank.earned))
	end
	return text
end

-- ------------------------------------------------------------------------------------------------------ hunts

--- The hunts this character may take now: list level reached, not running, not resting. Highest list first.
function MH.available(player)
	local s, level, now = MH.state(player), player:getLevel(), os.time()
	local hunts, resting = {}, 0
	if not s then
		return hunts, resting
	end
	for _, hunt in ipairs(MH.hunts) do
		if level >= hunt.level and (not hunt.requires or hunt.requires(player)) then
			local e = s.hunts[hunt.id]
			if e and e.slot > 0 then
				-- running
			elseif e and MH.restLeft(e, now) > 0 then
				resting = resting + 1
			else
				hunts[#hunts + 1] = hunt
			end
		end
	end
	table.sort(hunts, function(a, b)
		if a.list ~= b.list then
			return a.list > b.list
		end
		return a.position < b.position
	end)
	return hunts, resting
end

function MH.freeSlot(s)
	for slot = 1, MH.settings.slots do
		if not s.slots[slot] then
			return slot
		end
	end
	return nil
end

--- Takes a hunt. Returns true or false and the sentence for the player.
function MH.take(player, huntId)
	local s, hunt = MH.state(player), MH.byId[huntId]
	if not s or not hunt then
		return false, "I know no such hunt."
	end
	if player:getLevel() < hunt.level then
		return false, string.format("The %s hunt is for level %d and up.", hunt.name, hunt.level)
	end
	if hunt.requires and not hunt.requires(player) then
		return false, hunt.requiresText or "I know no such hunt."
	end
	local e = s.hunts[huntId]
	if e and e.slot > 0 then
		return false, string.format("You are already on the %s hunt.", hunt.name)
	end
	local rest = e and MH.restLeft(e) or 0
	if rest > 0 then
		return false, string.format("The %s hunt rests for %s more.", hunt.name, MH.duration(rest))
	end
	local slot = MH.freeSlot(s)
	if not slot then
		return false, string.format("You already have %d hunts. Finish or drop one first.", MH.settings.slots)
	end
	if not e then
		e = { slot = 0, kills = 0, exp = 0, restUntil = 0, done = 0, firstAt = 0 }
		s.hunts[huntId] = e
	end
	e.slot = slot
	s.slots[slot] = huntId
	s.dirty[huntId] = true
	MH.flush(player:getGuid())
	MH.syncQuestLog(player)
	local kept = e.kills > 0 and string.format(" Your %d kills from before still count.", math.min(e.kills, hunt.kills)) or ""
	if MH.isComplete(hunt, e) then
		return true, string.format("Your %s hunt is already done. Claim your reward!", hunt.name)
	end
	return true, string.format("The %s hunt is yours: %d kills of %s.%s", hunt.name, hunt.kills, table.concat(hunt.creatures, ", "), kept)
end

--- Drops a running hunt; its kills stay saved for next time.
function MH.drop(player, huntId)
	local s, hunt = MH.state(player), MH.byId[huntId]
	local e = s and hunt and s.hunts[huntId]
	if not e or e.slot == 0 then
		return false, "You are not on that hunt."
	end
	s.slots[e.slot] = nil
	e.slot = 0
	s.dirty[huntId] = true
	MH.flush(player:getGuid())
	MH.syncQuestLog(player)
	return true, string.format("You dropped the %s hunt. Its %d kills are kept for when you take it again.", hunt.name, math.min(e.kills, hunt.kills))
end

--- Claims a finished hunt: experience, Moon Marks, the rest time, a rank-up. Returns true/false, the sentence.
function MH.claim(player, huntId)
	local s, hunt = MH.state(player), MH.byId[huntId]
	local e = s and hunt and s.hunts[huntId]
	if not e or e.slot == 0 then
		return false, "You are not on that hunt."
	end
	if e.kills < hunt.kills then
		return false, string.format("Your %s hunt is not done yet: %d of %d.", hunt.name, e.kills, hunt.kills)
	end
	local guid, now = player:getGuid(), os.time()
	local first = e.done == 0
	local marks = hunt.marks * (first and 2 or 1)
	local experience = math.floor(e.exp * MH.settings.expShare * player:getStageRateExperience())
	local oldRank = MH.rankIndex(s.earned)

	s.slots[e.slot] = nil
	e.slot, e.kills, e.exp = 0, 0, 0
	e.done = e.done + 1
	e.restUntil = now + MH.settings.restSeconds
	if first then
		e.firstAt = now
		s.firsts = s.firsts + 1
	end
	s.marks = s.marks + marks
	s.earned = s.earned + marks
	s.finished = s.finished + 1
	s.dirty[huntId] = true
	MH.flush(guid)
	MH.savePlayer(guid)
	MH.log(guid, "claim", huntId, marks, experience)

	if experience > 0 then
		player:addExperience(experience, true)
	end
	-- LunarisOT (cloud T2-02): the Marks and the hunt's reset are in the database now, the experience only in memory
	-- until the player's next save (a crash before it lost the claim's experience for good): saved now, as the Store does
	-- (each claim of MH.claimAll too: at most one save per slot, and a claim that fails later saves the ones before it)
	player:save()
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	MH.syncQuestLog(player)

	local text = string.format("The %s hunt is done! You earn %s experience and %d Moon %s%s.", hunt.name, number(experience), marks, plural(marks, "Mark"), first and " (double: your first time)" or "")
	local newRank = MH.rankIndex(s.earned)
	if newRank > oldRank then
		MH.rankUp(player, newRank)
	end
	return true, text
end

--- Every finished hunt at once (the "claim" keyword).
function MH.claimAll(player)
	local s = MH.state(player)
	local lines = {}
	if s then
		for slot = 1, MH.settings.slots do
			local huntId = s.slots[slot]
			if huntId and MH.isComplete(MH.byId[huntId], s.hunts[huntId]) then
				local _, text = MH.claim(player, huntId)
				lines[#lines + 1] = text
			end
		end
	end
	return lines
end

function MH.rankUp(player, index)
	local rank = MH.ranks[index]
	local unlocked = {}
	for _, offer in ipairs(MH.offers) do
		if offer.rank == index then
			unlocked[#unlocked + 1] = offer.name
		end
	end
	local text = string.format("You are now a %s of the Moon Hunts!", rank.name)
	if #unlocked > 0 then
		text = text .. " New in Orion's shop: " .. table.concat(unlocked, ", ") .. "."
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_BLUE)
	if rank.key and HallOfFame then
		HallOfFame.reach(player, "hunt:moon-" .. rank.key, "hunt", string.format("become a %s of the Moon Hunts", rank.name))
	end
end

-- ------------------------------------------------------------------------------------------------------ kills

--- Who a kill counts for: every player in the damage map (a summon's damage for its master) and, when such a
--- player's party really shares experience at that moment, the whole party. Staff never.
function MH.creditedPlayers(monster)
	local players, seen = {}, {}
	local function add(player)
		if player and not seen[player:getId()] then
			seen[player:getId()] = true
			if MH.counts(player) then
				players[#players + 1] = player
			end
		end
	end
	for attackerId in pairs(monster:getDamageMap()) do
		local player = Player(attackerId)
		if not player then
			local summon = Monster(attackerId)
			local master = summon and summon:getMaster()
			player = master and Player(master:getId())
		end
		if player and not seen[player:getId()] then
			add(player)
			-- switched on AND working (everyone in range, active, levels close enough): the engine's own rule
			-- (Creature::onDeath gives Tibia's hunting task kills to the party the same way)
			local party = player:getParty()
			if party and party:isSharedExperienceActive() and party:isSharedExperienceEnabled() then
				add(party:getLeader())
				for _, member in ipairs(party:getMembers()) do
					add(member)
				end
			end
		end
	end
	return players
end

function MH.onKill(monster)
	if monster:getMaster() or monster:soulPit() then
		return
	end
	local name = monster:getName():lower()
	local hunts = MH.byCreature[name]
	if not hunts then
		return
	end
	local mType = monster:getType()
	local baseExp = mType and mType:experience() or 0
	for _, player in ipairs(MH.creditedPlayers(monster)) do
		local s = MH.players[player:getGuid()]
		if s then
			for _, hunt in ipairs(hunts) do
				local e = s.hunts[hunt.id]
				if e and e.slot > 0 and e.kills < hunt.kills then
					e.kills = e.kills + 1
					e.exp = e.exp + baseExp
					s.dirty[hunt.id] = true
					if e.kills >= hunt.kills then
						player:setStorageValue(MH.STORAGE_SLOTS[e.slot], 2)
						player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Moon Hunt done: %s, %d of %d. Claim your reward from Orion in the Adventurers' Guild.", hunt.name, hunt.kills, hunt.kills))
					else
						player:setStorageValue(MH.STORAGE_SLOTS[e.slot], 1) -- refreshes the quest tracker
						for _, percent in ipairs(MH.settings.milestones) do
							if e.kills == math.floor(hunt.kills * percent / 100) then
								player:sendTextMessage(MESSAGE_STATUS, string.format("Moon Hunt %s: %d of %d.", hunt.name, e.kills, hunt.kills))
								break
							end
						end
					end
				end
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------------ shop

function MH.wildcardsLeft(s)
	if s.wildcardWeek ~= MH.weekId() then
		return MH.settings.wildcardsPerWeek
	end
	return math.max(0, MH.settings.wildcardsPerWeek - s.wildcardsBought)
end

function MH.ownsOffer(player, offer)
	if offer.mount then
		return player:hasMount(offer.mount)
	end
	if offer.outfit then
		local look = player:getSex() == PLAYERSEX_FEMALE and offer.outfit[2] or offer.outfit[1]
		return player:hasOutfit(look, offer.addon or 0)
	end
	return false
end

--- Why this character cannot buy the offer now (nil when it can).
function MH.cannotBuy(player, offer)
	local s = MH.state(player)
	if not s then
		return "Come back in a moment."
	end
	if MH.rankIndex(s.earned) < offer.rank then
		return string.format("The %s is for the rank of %s (%s Moon Marks earned).", offer.name, MH.ranks[offer.rank].name, number(MH.ranks[offer.rank].earned))
	end
	if MH.ownsOffer(player, offer) then
		return string.format("You already have the %s.", offer.name)
	end
	if offer.addon then
		local look = player:getSex() == PLAYERSEX_FEMALE and offer.outfit[2] or offer.outfit[1]
		if not player:hasOutfit(look) then
			return "You need the outfit itself before its addons."
		end
	end
	if offer.wildcards then
		if MH.wildcardsLeft(s) < offer.wildcards then
			return string.format("You can buy %d prey wildcards a week. The week starts again on Monday.", MH.settings.wildcardsPerWeek)
		end
		if player:getPreyCards() + offer.wildcards > MH.settings.wildcardMax then
			return string.format("You can hold at most %d prey wildcards.", MH.settings.wildcardMax)
		end
	end
	if s.marks < offer.price then
		return string.format("The %s costs %s Moon Marks. You have %s.", offer.name, number(offer.price), number(s.marks))
	end
	return nil
end

--- Buys an offer. Returns true/false and the sentence.
function MH.buy(player, offerId)
	local offer = MH.offerById[offerId]
	if not offer then
		return false, "I sell no such thing."
	end
	local reason = MH.cannotBuy(player, offer)
	if reason then
		return false, reason
	end
	local s, guid = MH.state(player), player:getGuid()
	if offer.item then
		local inbox = player:getStoreInbox()
		local item = inbox and Game.createItem(offer.item, 1)
		if not item then
			return false, "Your Store inbox cannot take it right now."
		end
		-- a store item: it stays the buyer's, it cannot be traded or sold. TibiaOT (Astra 02 A-30): nil when the inbox refused
		-- it, and then no Moon Marks are taken (they were, for nothing)
		if not player:addItemStoreInboxEx(item, false) then
			return false, "Your Store inbox cannot take it right now."
		end
		if player.syncStoreInboxCapacity then
			player:syncStoreInboxCapacity()
		end
	elseif offer.mount then
		player:addMount(offer.mount)
	elseif offer.outfit then
		for _, look in ipairs(offer.outfit) do
			if offer.addon then
				player:addOutfitAddon(look, offer.addon)
			else
				player:addOutfit(look)
			end
		end
	elseif offer.wildcards then
		if s.wildcardWeek ~= MH.weekId() then
			s.wildcardWeek, s.wildcardsBought = MH.weekId(), 0
		end
		s.wildcardsBought = s.wildcardsBought + offer.wildcards
		player:addPreyCards(offer.wildcards)
	end
	s.marks = s.marks - offer.price
	s.spent = s.spent + offer.price
	MH.savePlayer(guid)
	MH.log(guid, "buy", offer.id, -offer.price, 0)
	-- LunarisOT (cloud T2-02): the Marks left the database at once, while what they bought (the mount, the outfit, the
	-- wildcards, the backpack in the Store inbox) waited in memory for the player's next save: a crash before it lost
	-- the goods with the Marks gone. Saved now, after the last of them, as the Store does (engine chat M's (187)).
	player:save()
	player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
	local where = offer.item and " It is in your Store inbox." or ""
	return true, string.format("Here is your %s, for %s Moon Marks. You have %s left.%s", offer.name, number(offer.price), number(s.marks), where)
end

-- ------------------------------------------------------------------------------------------------------ GM

--- /moonhunts <name>, finish: the character's running hunts get all their kills (playtests, and support after a
--- crash lost kills). The missing kills count the first creature's base experience each.
function MH.gmFinish(target)
	local s = MH.state(target)
	if not s then
		return false, target:getName() .. " has no Moon Hunts loaded yet."
	end
	local names = {}
	for slot = 1, MH.settings.slots do
		local huntId = s.slots[slot]
		if huntId then
			local hunt, e = MH.byId[huntId], s.hunts[huntId]
			if e.kills < hunt.kills then
				local mType = MonsterType(hunt.creatures[1])
				e.exp = e.exp + (hunt.kills - e.kills) * (mType and mType:experience() or 0)
				e.kills = hunt.kills
				s.dirty[huntId] = true
			end
			names[#names + 1] = hunt.name
		end
	end
	if #names == 0 then
		return false, target:getName() .. " has no running hunt."
	end
	MH.flush(target:getGuid())
	MH.syncQuestLog(target)
	target:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A gamemaster finished your Moon Hunts: " .. table.concat(names, ", ") .. ". Claim them at Orion.")
	return true, string.format("%s's hunts are done: %s.", target:getName(), table.concat(names, ", "))
end

--- /moonhunts <name>, marks <n>: adds (or with a minus takes) Moon Marks to spend and earned, logged as a GM correction.
function MH.gmMarks(target, amount, gmName)
	local s = MH.state(target)
	if not s then
		return false, target:getName() .. " has no Moon Hunts loaded yet."
	end
	amount = math.max(amount, -s.marks, -s.earned)
	if amount == 0 then
		return false, "Nothing to change."
	end
	local oldRank = MH.rankIndex(s.earned)
	s.marks = s.marks + amount
	s.earned = s.earned + amount
	MH.savePlayer(target:getGuid())
	MH.log(target:getGuid(), "gm", (gmName or "gm"):sub(1, 32), amount, 0)
	local newRank = MH.rankIndex(s.earned)
	if newRank > oldRank then
		MH.rankUp(target, newRank)
	end
	MH.syncQuestLog(target)
	return true, string.format("%s: %+d Moon Marks (now %s to spend, %s earned, rank %s).", target:getName(), amount, number(s.marks), number(s.earned), MH.ranks[newRank].name)
end

--- Moon Marks a quest gives (The Almanac of the Dark Orders: 25 at Suhayla's last reading): to spend and earned, logged
--- as kind "quest" with the quest's key; a new rank is told and recorded like a claimed one. Returns true when given.
function MH.addMarks(player, amount, reason)
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return false
	end
	local s = MH.state(player) or MH.load(player)
	local oldRank = MH.rankIndex(s.earned)
	s.marks = s.marks + amount
	s.earned = s.earned + amount
	MH.savePlayer(player:getGuid())
	MH.log(player:getGuid(), "quest", (reason or "quest"):sub(1, 32), amount, 0)
	local newRank = MH.rankIndex(s.earned)
	if newRank > oldRank then
		MH.rankUp(player, newRank)
	end
	MH.syncQuestLog(player)
	return true
end

-- ------------------------------------------------------------------------------------------------------ text

function MH.lookText(player, lookDistance)
	local s = MH.players[player:getGuid()]
	if not s then
		return nil
	end
	local index = MH.rankIndex(s.earned)
	if index < 2 then
		return nil
	end
	local subject = lookDistance == -1 and "You are" or (player:getSex() == PLAYERSEX_FEMALE and "She is" or "He is")
	return string.format("%s a %s of the Moon Hunts.", subject, MH.ranks[index].name)
end

--- The !hunt window text (lines of at most 30 letters: the client's window wraps there).
function MH.statusText(player)
	local s = MH.state(player)
	if not s then
		return "Come back in a moment."
	end
	local lines = {}
	local function add(text)
		lines[#lines + 1] = text
	end
	local index = MH.rankIndex(s.earned)
	add("Your Hunts")
	add("")
	local any = false
	for slot = 1, MH.settings.slots do
		local huntId = s.slots[slot]
		if huntId then
			any = true
			local hunt, e = MH.byId[huntId], s.hunts[huntId]
			add(string.format("- %s", hunt.name))
			add(MH.isComplete(hunt, e) and "  done: claim at Orion" or string.format("  %d of %d killed", e.kills, hunt.kills))
		end
	end
	if not any then
		add("No hunts right now.")
		add("Orion gives them in the")
		add("Adventurers' Guild.")
	end
	add("")
	add("Your Rank")
	add("")
	add(MH.ranks[index].name)
	add(string.format("Moon Marks: %s", number(s.marks)))
	add(string.format("Earned in all: %s", number(s.earned)))
	local nextRank = MH.ranks[index + 1]
	if nextRank then
		add(string.format("%s at %s.", nextRank.name, number(nextRank.earned)))
	end
	add(string.format("Hunts finished: %s", number(s.finished)))
	return table.concat(lines, "\n")
end

-- ------------------------------------------------------------------------------------------------------ start-up

--- Checks every listed creature exists, registers the death event on each, and writes the catalog for the website.
function MH.onStartup()
	local started = os.clock()
	local registered, missing = 0, {}
	local done = {}
	for name in pairs(MH.byCreature) do
		local mType = MonsterType(name)
		if not mType then
			missing[#missing + 1] = name
		elseif not done[name] then
			done[name] = true
			mType:registerEvent("TibiaOTMoonHuntsDeath")
			registered = registered + 1
		end
	end
	table.sort(missing)
	for _, name in ipairs(missing) do
		logger.warn("[MoonHunts] creature '{}' of a hunt does not exist", name)
	end

	local rows = {}
	for _, hunt in ipairs(MH.hunts) do
		local names = {}
		for _, name in ipairs(hunt.creatures) do
			local mType = MonsterType(name)
			names[#names + 1] = mType and mType:name() or name
		end
		rows[#rows + 1] = string.format("(%s, %d, %d, %s, %d, %d, %d, %s)", db.escapeString(hunt.id), hunt.list, hunt.position, db.escapeString(hunt.name), hunt.kills, hunt.marks, hunt.level, db.escapeString(table.concat(names, "|")))
	end
	db.query("DELETE FROM `lunaris_hunts_catalog`")
	db.query("INSERT INTO `lunaris_hunts_catalog` (`hunt_id`, `list`, `position`, `name`, `kills`, `marks`, `min_level`, `creatures`) VALUES " .. table.concat(rows, ", "))

	rows = {}
	for _, offer in ipairs(MH.offers) do
		local kind = offer.mount and "mount" or (offer.outfit and (offer.addon and "addon" or "outfit")) or (offer.wildcards and "wildcards") or "item"
		local mountLook = 0
		if offer.mount then
			local mount = Mount(offer.mount)
			mountLook = mount and mount:getClientId() or 0
		end
		rows[#rows + 1] = string.format("(%s, %d, %s, %d, %d, %s, %d, %d, %d, %d, %d, %d, %d)", db.escapeString(offer.id), offer.position, db.escapeString(offer.name), offer.price, offer.rank, db.escapeString(kind),
			offer.outfit and offer.outfit[1] or 0, offer.outfit and offer.outfit[2] or 0, offer.addon or 0, offer.mount or 0, mountLook, offer.item or 0, offer.wildcards or 0)
	end
	db.query("DELETE FROM `lunaris_hunts_offers`")
	db.query("INSERT INTO `lunaris_hunts_offers` (`offer_id`, `position`, `name`, `price`, `rank`, `kind`, `look_male`, `look_female`, `addon`, `mount_id`, `mount_look`, `item_id`, `amount`) VALUES " .. table.concat(rows, ", "))

	rows = {}
	for i, rank in ipairs(MH.ranks) do
		rows[#rows + 1] = string.format("(%d, %s, %d)", i, db.escapeString(rank.name), rank.earned)
	end
	db.query("DELETE FROM `lunaris_hunts_ranks`")
	db.query("INSERT INTO `lunaris_hunts_ranks` (`position`, `name`, `earned`) VALUES " .. table.concat(rows, ", "))

	local meta = {
		slots = MH.settings.slots,
		rest_hours = MH.settings.restSeconds / 3600,
		exp_share = MH.settings.expShare,
		wildcards_per_week = MH.settings.wildcardsPerWeek,
		npc = MH.settings.npcName,
	}
	rows = {}
	for key, value in pairs(meta) do
		rows[#rows + 1] = string.format("(%s, %s)", db.escapeString(key), db.escapeString(tostring(value)))
	end
	db.query("DELETE FROM `lunaris_hunts_meta`")
	db.query("INSERT INTO `lunaris_hunts_meta` (`name`, `value`) VALUES " .. table.concat(rows, ", "))

	logger.info("[MoonHunts] {} hunts ({} closed until their hunting ground can be reached), {} creatures, {} offers ready in {} ms", #MH.hunts, #MH.closed, registered, #MH.offers, math.floor((os.clock() - started) * 1000))
end

--- Every flushSeconds: the kills to the database, and the characters that logged out leave memory (their state is
--- kept until then, so a logout another script cancels never leaves a character online without it).
function MH.tick()
	local now = os.time()
	if now - MH.lastFlush < MH.settings.flushSeconds then
		return
	end
	MH.lastFlush = now
	MH.flush()
	local online = {}
	for _, player in ipairs(Game.getPlayers()) do
		online[player:getGuid()] = true
	end
	for guid, s in pairs(MH.players) do
		-- (LunarisOT, cloud T2-02: Marks or hunts the database refused stay until a flush writes them; a claim's reset
		-- dropped unwritten would let the hunt be claimed again after a relog)
		if not online[guid] and not s.marksUnsaved and next(s.dirty) == nil then
			MH.players[guid] = nil
		end
	end
end
