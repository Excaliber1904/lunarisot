-- LunarisOT (engine chat J, 2026-10-05): the daily reward streak's stamina and soul bonuses in Resting Areas (owner D45;
-- D83: "Yes, as real Tibia"). TibiaWiki "Daily Reward System" (oldid 905700): day 4 stamina regeneration, day 7 soul
-- regeneration, premium only, inside a Resting Area (player:isInRestingArea(), engine j04; the health and mana bonuses of
-- days 2, 3, 5 and 6 are the engine's). Rates as real Tibia: stamina as when logged out, 1 minute per 3 minutes and per
-- 6 minutes in the bonus hours from 39 h (TibiaWiki "Stamina" oldid 1071529; the numbers of Canary's offline
-- regeneration, creaturescripts/player/regenerate_stamina.lua); soul as after a kill, the vocation's soul gain ticks
-- (2 minutes, 15 seconds promoted: TibiaWiki BR "Soul Points"; TibiaWiki "Soul Point" oldid 800424 says 16 seconds, so
-- vocations.xml keeps Canary's 15). Canary listed both in the Resting Area tooltip but never gave them.
if not Player.isInRestingArea then
	-- an engine without j04 (a rollback): no Resting Areas, no bonus
	logger.info("[RestingAreas] the engine has no Resting Areas: the stamina and soul bonuses are off")
	return
end

TibiaOTRestingBonuses = TibiaOTRestingBonuses or { stamina = {}, soul = {}, last = {} }
local R = TibiaOTRestingBonuses

R.STAMINA_FULL = 2520 -- minutes (42 hours)
R.STAMINA_BONUS_FROM = 2340 -- minutes (39 hours): the bonus hours come back half as fast
R.STAMINA_EVERY = 180000 -- ms per minute of stamina
R.STAMINA_BONUS_EVERY = 360000
R.STAMINA_DAY = 4
R.SOUL_DAY = 7

function R.streak(player)
	return player:kv():scoped("daily-reward"):get("streak") or 0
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
	if streak >= R.STAMINA_DAY and stamina < R.STAMINA_FULL and configManager.getBoolean(configKeys.STAMINA_SYSTEM) then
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
