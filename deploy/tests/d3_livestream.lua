-- Part D (2026-10-01): livestreams, the game side (data/scripts/talkactions/player/livestream_system.lua and the
-- engine's viewers). Run by deploy/tests/d3_livestream.ps1, which logs real viewers in (setup/bot.php "@livestream") and
-- checks the login server and the website between the phases this test writes to logs/livestream-phase.txt:
--   open      Bot Tester 1 streams (raised to level 200 for the run: the engine checks the streamer's level when a
--             viewer joins; its experience, health, mana and capacity are put back at the end): status 1, +5% bonus,
--             its client recorded; a viewer joins: the viewer count reaches the database, experience +5%
--   password  a password: the viewer is kicked, the bonus ends, status 3; a viewer with the password joins
--   done      "off": status 0, no bonus; a stream the engine stopped by itself (a dropped connection) is cleaned up
--             by the 10-second check (it kept the bonus and the website entry before)
-- Everything is put back (stream off, no password). Needs 1 bot (the wrapper runs run.ps1 -Bots 1 -Seconds 150).
local PHASE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/livestream-phase.txt"

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, guid = bot:getId(), bot:getGuid()

	local onSay, think, gain
	for _, c in ipairs(t.capture("data/scripts/talkactions/player/livestream_system.lua")) do
		if c.kind == "TalkAction" and c.args[1] == "!livestream" then
			onSay = c.onSay
		elseif c.kind == "GlobalEvent" and c.args[1] == "LivestreamThink" then
			think = c.onThink
		elseif c.kind == "EventCallback" and c.args[1] == "LivestreamSystemGainExperience" then
			gain = c.playerOnGainExperience
		end
	end
	if not t.check(onSay and think and gain, "the script's !livestream, its 10-second check and its experience bonus load") then
		return t.done()
	end

	local function phase(name)
		local file = io.open(PHASE, "w")
		if file then
			file:write(name .. "\n")
			file:close()
		end
		t.log("phase " .. name)
	end
	-- the streaming level for the run (a test account: no Hall of Fame first); everything put back in finish()
	local saved = { experience = bot:getExperience(), maxHealth = bot:getMaxHealth(), maxMana = bot:getMaxMana(), capacity = bot:getCapacity() }
	local function experienceFor(level)
		local l = level - 1
		return math.floor((50 * l * l * l - 150 * l * l + 400 * l) / 3)
	end
	local minLevel = configManager.getNumber(configKeys.LIVESTREAM_CASTER_MIN_LEVEL)
	bot:addExperience(experienceFor(minLevel) - bot:getExperience(), false)
	t.check(bot:getLevel() == minLevel, "Bot Tester 1 raised to level " .. minLevel .. " for the run (" .. bot:getLevel() .. ")")
	local function say(param)
		onSay(Player(botId), "!livestream", param)
	end
	local function row()
		local result = db.storeQuery("SELECT `livestream_status`, `livestream_viewers` FROM `active_livestream_casters` WHERE `caster_id` = " .. guid)
		if not result then
			return nil, nil
		end
		local status, viewers = Result.getNumber(result, "livestream_status"), Result.getNumber(result, "livestream_viewers")
		Result.free(result)
		return status, viewers
	end
	local function kv(key)
		return Player(botId):kv():scoped("livestream-system"):get(key)
	end
	local function viewers()
		local p = Player(botId)
		return p and p:getLivestreamViewersCount() or 0
	end
	local function finish(t)
		local p = Player(botId)
		if p then
			say("off")
			say("password off")
			say("desc, remove")
			p:kv():scoped("livestream-system"):remove("experience-bonus")
			p:removeExperience(p:getExperience() - saved.experience, false)
			p:setMaxHealth(saved.maxHealth)
			p:setMaxMana(saved.maxMana)
			p:setCapacity(saved.capacity)
			p:addHealth(p:getMaxHealth())
			p:addMana(p:getMaxMana())
			t.check(p:getExperience() == saved.experience and p:getMaxHealth() == saved.maxHealth, "Bot Tester 1 is back to its own level and stats (level " .. p:getLevel() .. ")")
		end
		phase("done")
		t.done()
	end
	-- calls fn every second until it returns true or seconds run out, then next(t, ok)
	local function waitFor(seconds, fn, nextStep)
		local left = seconds
		local function poll(t)
			local ok, result = pcall(fn)
			if not ok then
				t.check(false, "Lua error: " .. tostring(result))
				return finish(t)
			end
			if result or left <= 0 then
				return nextStep(t, result == true)
			end
			left = left - 1
			t.after(1000, poll)
		end
		poll(t)
	end
	local function guarded(fn)
		return function(t, ...)
			local ok, err = pcall(fn, t, ...)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				finish(t)
			end
		end
	end

	-- a clean start
	say("off")
	say("password off")
	t.check(kv("experience-bonus") == nil, "no stream and no bonus to start with")

	say("on")
	local status = row()
	t.check(status == 1 and kv("experience-bonus") == true, "!livestream on: an open stream (status 1) and the bonus on")
	t.check(kv("client") == "official" or kv("client") == "lunaris", "the streamer's client is recorded for the website (" .. tostring(kv("client")) .. ")")
	t.check(gain(Player(botId), nil, 1000, 1000) == 1050, "experience while streaming openly: 1000 -> " .. tostring(gain(Player(botId), nil, 1000, 1000)) .. " (+5%)")
	phase("open")

	waitFor(70, function()
		return viewers() >= 1
	end, guarded(function(t, joined)
		t.check(joined, "a viewer logged in with @livestream and watches (" .. viewers() .. ")")
		think(10000)
		local _, count = row()
		t.check(count == viewers() and count >= 1, "the 10-second check writes the viewer count to the database (" .. tostring(count) .. ")")

		say("password, secret")
		t.after(2000, guarded(function(t)
			local status = row()
			t.check(viewers() == 0, "a password kicks the viewers who came without it (" .. viewers() .. " left)")
			t.check(status == 3 and kv("experience-bonus") == nil, "with a password: status 3 and no bonus")
			t.check(gain(Player(botId), nil, 1000, 1000) == 1000, "experience with a password: no bonus")
			phase("password")

			waitFor(70, function()
				return viewers() >= 1
			end, guarded(function(t, joined)
				t.check(joined, "a viewer with the password watches (" .. viewers() .. ")")
				-- the viewer leaves by itself after 15 s; then the stream ends
				t.after(20000, guarded(function(t)
					say("off")
					local status = row()
					t.check(status == 0 and kv("experience-bonus") == nil, "!livestream off: status 0, no bonus")

					-- a stream the engine stops by itself (the connection dropped): the check cleans it up
					say("password off")
					say("on")
					t.check(kv("experience-bonus") == true and row() == 1, "streaming again, openly")
					local data = Player(botId):getLivestreamViewers()
					data.broadcast = false
					Player(botId):setLivestreamViewers(data)
					think(10000)
					local after = row()
					t.check(after == 0 and kv("experience-bonus") == nil, "a stream the engine stopped: the check ends the bonus and the website entry (status " .. tostring(after) .. ")")
					finish(t)
				end))
			end))
		end))
	end))
end
