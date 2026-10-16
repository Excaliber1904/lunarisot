-- LunarisOT game settings: the single tracked source for every config.lua value we change for gameplay or
-- branding. config.lua itself is git-ignored (it holds the database password).
--   Local:  powershell -ExecutionPolicy Bypass -File deploy\apply-config.ps1   (then restart Canary)
--   Check:  powershell -ExecutionPolicy Bypass -File deploy\apply-config.ps1 -Check
--   VPS:    deploy/linux/install.sh applies this file on every run (host settings such as ip/url/mysql* stay there).
-- Format: one "key = value" per line, value on one line, no | & \ or "--" inside values. What each value means and
-- why it was chosen is in deploy/SERVER-INFO.md; the change history is in deploy/PATCHES.md.

-- Branding
serverName = "LunarisOT"
serverMotd = "Welcome to LunarisOT! Say !serverinfo for the rates and rules, and !commands for every player command."
ownerName = "LunarisOT Team"
ownerEmail = "support@lunarisot.com"
location = "USA"

-- World
worldType = "no-pvp"

-- Custom maps (Q0 quest foundation chat, 2026-10-05; owner D-QC3): new areas are separate map files in
-- data-otservbr-global/world/custom/ (lunaris-*.otbm for our own areas, real-*.otbm for pieces of the real game's map),
-- loaded over the main map at startup; the main map is never edited. OTServBR's own custom map (a trading island, an
-- "Event Room" hub, a casino over the Thais temple) stays off by its '#' file names. Canary reads this only at startup
-- (a reload does not apply it). The VPS installer still forces it false (its host values win) until it renames those
-- files too: Phase 6 row in deploy/LAUNCH-PLAN.md.
toggleMapCustom = true
-- Game login (client launch chat, 2026-10-04; brief Security 11): real sessions. The login server checks the password
-- and hands the client a random session key (24 hours); the game login carries only that key, never the password.
-- Canary and the login server read it at their start: change it with both restarted together.
authType = "session"

-- Rates (experience/skill/magic stages are in data/stages.lua)
rateUseStages = true
rateExp = 1
rateSkill = 1
rateMagic = 1
rateLoot = 1
rateSpawn = 1
lowLevelBonusExp = 50

-- Premium and loyalty
freePremium = true
loyaltyEnabled = true
-- D78: LunarisOT's loyalty titles and bonus are data/libs/systems/loyalty.lua (1 point per 30 days of account age, +1
-- per 30 days of VIP bought). The engine's own points (the account's age in days here) only feed the Cyclopedia badges,
-- whose Account Age badges count them as days (points / 365 = years).
loyaltyPointsPerCreationDay = 1
loyaltyPointsPerPremiumDaySpent = 0
loyaltyPointsPerPremiumDayPurchased = 0
loyaltyBonusPercentageMultiplier = 1.0

-- VIP (D10, D12) is LunarisOT's own: VIP time in accounts.vip_until and every perk in data/libs/systems/vip.lua.
-- Canary's VIP stays off: it counts premium days as VIP, and every account keeps a year of free premium days (so the
-- client shows premium correctly), which would make everyone VIP. The other vip* keys only apply to Canary's VIP.
vipSystemEnabled = false
vipBonusExp = 0
vipBonusLoot = 0
vipBonusSkill = 0
vipAutoLootVipOnly = false
vipStayOnline = false
vipFamiliarTimeCooldownReduction = 0
vipKeepHouse = false

-- Stamina
staminaSystem = true
staminaPz = true
staminaOrangeDelay = 2
staminaGreenDelay = 4
staminaPzGain = 1
staminaTrainer = false
staminaTrainerDelay = 5
staminaTrainerGain = 1

-- Houses
toggleCyclopediaHouseAuction = true
daysToCloseBid = 3
houseRentPeriod = "never"
houseRentRate = 0.25
houseBuyLevel = 0
houseLoseAfterInactivity = 7

-- Depot (owner, 2026-10-05, P0-E2; engine fix i05): how many items a character's depot boxes hold together: 15,000, as
-- real Tibia's premium accounts (everyone is premium here, D5). A depot above its limit keeps every item and only takes
-- no new ones. Canary also caps each single box (maxItem 5,000 items, maxContainer 500 containers). Canary reads these
-- at its start only. Before i05 every depot held 2,000 at most, and only as counted when it was first opened.
freeDepotLimit = 2000
premiumDepotLimit = 15000

-- Blessings
adventurersBlessingLevel = 51

-- Spells (owner, 2026-10-01): no teacher needed. Every spell of a vocation can be cast from its level on (Canary's
-- own switch); quest and Wheel of Destiny spells (needLearn) are still earned. NPC teachers say so instead of selling.
toggleLearnSpells = false

-- Livestream (owner, 2026-10-01): +5% experience while streaming without a password (Canary's 1.15 would be a hidden
-- +15% rate for everyone 200+, with or without viewers). Viewers log in with the e-mail @livestream (website page
-- /livestreams); the other livestream keys keep Canary's values (level 200, 10/20 viewers, 2 per IP).
livestreamExperienceMultiplier = 1.05

-- Quality of life
autoLoot = true
autoBank = false
kickIdlePlayerAfterMinutes = 15

-- Prey: rerolling the creature list costs 150 gold per level, as in real Tibia (Canary's default is 200). The
-- hunting-task list reroll stays at Canary's 200 (owner decision; real Tibia's old value is no longer published).
preyRerollPricePerLevel = 150

-- Exaltation Forge (owner D62, 2026-10-04): the dust limit can be raised up to 325, as in real Tibia since 13.11
-- (February 2023; Canary's default is the old 225). Each step still costs the current limit minus 75 dust.
forgeMaxDust = 325

-- Server save (server-local time; the VPS runs in America/New_York)
globalServerSaveTime = "06:00:00"
globalServerSaveShutdown = true

-- Start-up (the quality backlog chat, 2026-10-15; the quality review's (17)): Canary writes its Lua API documentation at
-- every start, about 6.4 of 11.3 s, for nothing we use (the quality gate keeps its own list of the Lua API).
generateLuaApiDocs = false
