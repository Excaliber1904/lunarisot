-- LunarisOT (engine chat J, 2026-10-05): the daily reward streak's stamina and soul bonuses in Resting Areas (owner D45;
-- D83: "Yes, as real Tibia"). TibiaWiki "Daily Reward System" (oldid 905700): day 4 stamina regeneration, day 7 soul
-- regeneration, premium only, inside a Resting Area (player:isInRestingArea(), engine j04; the health and mana bonuses of
-- days 2, 3, 5 and 6 are the engine's). Rates as real Tibia: stamina as when logged out, 1 minute per 3 minutes and per
-- 6 minutes in the bonus hours from 39 h (TibiaWiki "Stamina" oldid 1071529; the numbers of Canary's offline
-- regeneration, creaturescripts/player/regenerate_stamina.lua); soul as after a kill, the vocation's soul gain ticks
-- (2 minutes, 15 seconds promoted: TibiaWiki BR "Soul Points"; TibiaWiki "Soul Point" oldid 800424 says 16 seconds, so
-- vocations.xml keeps Canary's 15). They replace Canary's own timers (Player.loadDailyRewardBonuses, started at login
-- and at a claim: RegenStamina and RegenSoul in data/libs/systems/daily_reward.lua), which gave both on every
-- protection-zone square, to free accounts too, with a message at every point (see the override below).
-- Stamina only while the server's own online refill is off: config staminaPz (PATCHES "Launch changes", premium, every
-- protection zone, 1.5 times real Tibia's resting-area rate) already gives more than the day-4 bonus, and both together
-- would refill 2.5 times as fast as real Tibia (engine chat J's choice, LAUNCH-PLAN Owner to-do: to confirm).
if not Player.isInRestingArea then
	-- an engine without j04 (a rollback): no Resting Areas, no bonus
	logger.info("[RestingAreas] the engine has no Resting Areas: the stamina and soul bonuses are off")
	return
end

TibiaOTRestingBonuses = TibiaOTRestingBonuses or { stamina = {}, soul = {}, last = {} }
local R = TibiaOTRestingBonuses

-- Canary's timers for the same two bonuses would add a second soul point on a resting area (and stamina on every
-- protection-zone square): with the Resting Areas this script gives them, so the login and a claim start no timer and
-- stop one already running (only here: an engine without j04 returns above and keeps Canary's)
function Player.loadDailyRewardBonuses(self)
	if not DailyRewardBonus then
		return
	end
	local id = self:getId()
	for _, events in ipairs({ DailyRewardBonus.Stamina, DailyRewardBonus.Soul }) do
		if events[id] then
			stopEvent(events[id])
			events[id] = nil
		end
	end
end

R.STAMINA_FULL = 2520 -- minutes (42 hours)
R.STAMINA_BONUS_FROM = 2340 -- minutes (39 hours): the bonus hours come back half as fast
R.STAMINA_EVERY = 180000 -- ms per minute of stamina
R.STAMINA_BONUS_EVERY = 360000
R.STAMINA_DAY = 4
R.SOUL_DAY = 7

function R.streak(player)
	return player:kv():scoped("daily-reward"):get("streak") or 0
end

-- the server's own online stamina refill in protection zones (a function: tests switch it off)
function R.staminaPzOn()
	return configManager.getBoolean(configKeys.STAMINA_PZ)
end

-- the time spent resting since the last point: how many points it makes, the rest kept for the next think
local function due(store, id, interval, every)
	local ms = (store[id] or 0) + interval
	local points = math.floor(ms / every)
	store[id] = ms - points * every
	return points
end

function R.tick(player, interval)
	local id = player:getId()
	-- a gap (a logout, a think missed) starts the count again: time is never carried over
	local now = os.time()
	if not R.last[id] or now - R.last[id] > 5 then
		R.stamina[id], R.soul[id] = nil, nil
	end
	R.last[id] = now
	if not player:isInRestingArea() or not player:isPremium() then
		R.stamina[id], R.soul[id] = nil, nil
		return
	end
	local streak = R.streak(player)

	local stamina = player:getStamina()
	if streak >= R.STAMINA_DAY and stamina < R.STAMINA_FULL and configManager.getBoolean(configKeys.STAMINA_SYSTEM) and not R.staminaPzOn() then
		local minutes = due(R.stamina, id, interval, stamina >= R.STAMINA_BONUS_FROM and R.STAMINA_BONUS_EVERY or R.STAMINA_EVERY)
		if minutes > 0 then
			player:setStamina(math.min(R.STAMINA_FULL, stamina + minutes))
		end
	else
		R.stamina[id] = nil
	end

	local soul, maxSoul = player:getSoul(), player:getMaxSoul()
	local every = player:getVocation():getSoulGainTicks()
	if streak >= R.SOUL_DAY and soul < maxSoul and every > 0 then
		local points = due(R.soul, id, interval, every)
		if points > 0 then
			player:addSoul(math.min(points, maxSoul - soul))
		end
	else
		R.soul[id] = nil
	end
end

local callback = EventCallback("PlayerOnThinkRestingBonuses")

function callback.playerOnThink(player, interval)
	R.tick(player, interval)
end

callback:register()

-- a player's counts leave with the player (tables keyed by player are emptied at logout)
local logout = CreatureEvent("TibiaOTRestingBonusesLogout")

function logout.onLogout(player)
	local id = player:getId()
	R.stamina[id], R.soul[id], R.last[id] = nil, nil, nil
	return true
end

logout:register()
