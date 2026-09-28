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
ownerEmail = ""
location = "USA"

-- World
worldType = "no-pvp"

-- Rates (experience/skill/magic stages are in data/stages.lua)
rateUseStages = false
rateExp = 1
rateSkill = 1
rateMagic = 1
rateLoot = 1
rateSpawn = 1
lowLevelBonusExp = 50

-- Premium and loyalty
freePremium = false
loyaltyEnabled = true
loyaltyPointsPerCreationDay = 1
loyaltyPointsPerPremiumDaySpent = 0
loyaltyPointsPerPremiumDayPurchased = 0
loyaltyBonusPercentageMultiplier = 1.0

-- Stamina
staminaSystem = true
staminaPz = false
staminaOrangeDelay = 1
staminaGreenDelay = 5
staminaPzGain = 1
staminaTrainer = false
staminaTrainerDelay = 5
staminaTrainerGain = 1

-- Houses
toggleCyclopediaHouseAuction = true
daysToCloseBid = 7
houseRentPeriod = "monthly"
houseRentRate = 1.0
houseBuyLevel = 100
houseLoseAfterInactivity = 30

-- Blessings
adventurersBlessingLevel = 21

-- Quality of life
autoLoot = false
autoBank = false
kickIdlePlayerAfterMinutes = 15

-- Server save (server-local time; the VPS runs in America/New_York)
globalServerSaveTime = "06:00:00"
globalServerSaveShutdown = true
