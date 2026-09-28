-- Q2-022: The Primal Menace lever uses the normal boss cooldown (it had none).
return function(t)
	local realBossLever, config = BossLever, nil
	BossLever = function(c)
		config = c
		return { position = function() end, register = function() end }
	end
	local ok, err = pcall(dofile, "data-otservbr-global/scripts/quests/primal_ordeal_quest/the_primal_menace.lua")
	BossLever = realBossLever
	t.check(ok and config, "lever script loaded " .. (ok and "" or tostring(err)))
	t.check(config and not config.disableCooldown, "the cooldown is not disabled")
	t.check(rawget(_G, "lever") == nil, "no global 'lever' leaked")
	-- the real lever object built from this config enforces a cooldown
	local lever = BossLever(config)
	t.check(lever.timeToFightAgain and lever.timeToFightAgain > 0, "cooldown " .. tostring(lever.timeToFightAgain) .. " s")
	t.done()
end
