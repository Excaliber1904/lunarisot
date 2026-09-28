-- LunarisOT rates (owner decision D3, deploy/LAUNCH-PLAN.md; public copy in deploy/SERVER-INFO.md).
-- Experience: RubinOT's stages up to level 400, then every stage 20% slower (a longer high-level chase).
-- Skills and magic level: RubinOT's stages. Loot stays x1 (rateLoot in config.lua): real Tibia's economy.
-- Only used with rateUseStages = true (deploy/config-settings.lua). Levels 1-50 also get lowLevelBonusExp (+50%).
-- Minlevel and multiplier are MANDATORY; maxlevel is optional (no maxlevel = infinite). Multipliers may be decimals.
experienceStages = {
	{ minlevel = 1, maxlevel = 8, multiplier = 50 },
	{ minlevel = 9, maxlevel = 50, multiplier = 80 },
	{ minlevel = 51, maxlevel = 100, multiplier = 60 },
	{ minlevel = 101, maxlevel = 150, multiplier = 40 },
	{ minlevel = 151, maxlevel = 200, multiplier = 30 },
	{ minlevel = 201, maxlevel = 300, multiplier = 15 },
	{ minlevel = 301, maxlevel = 400, multiplier = 12 },
	-- from here RubinOT's multiplier x 0.8
	{ minlevel = 401, maxlevel = 500, multiplier = 8 },
	{ minlevel = 501, maxlevel = 600, multiplier = 5.6 },
	{ minlevel = 601, maxlevel = 700, multiplier = 4.8 },
	{ minlevel = 701, maxlevel = 800, multiplier = 4 },
	{ minlevel = 801, maxlevel = 900, multiplier = 3.2 },
	{ minlevel = 901, maxlevel = 1000, multiplier = 2.4 },
	{ minlevel = 1001, maxlevel = 1200, multiplier = 1.6 },
	{ minlevel = 1201, maxlevel = 1400, multiplier = 1.2 },
	{ minlevel = 1401, multiplier = 1 },
}

skillsStages = {
	{ minlevel = 0, maxlevel = 80, multiplier = 10 },
	{ minlevel = 81, maxlevel = 100, multiplier = 7 },
	{ minlevel = 101, maxlevel = 120, multiplier = 4 },
	{ minlevel = 121, multiplier = 2 },
}

magicLevelStages = {
	{ minlevel = 0, maxlevel = 80, multiplier = 10 },
	{ minlevel = 81, maxlevel = 100, multiplier = 7 },
	{ minlevel = 101, maxlevel = 120, multiplier = 4 },
	{ minlevel = 121, maxlevel = 130, multiplier = 3 },
	{ minlevel = 131, multiplier = 2 },
}
