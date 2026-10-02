-- Upstream sync (Phase 6, owner D39): Canary #4133 (04b83b51), its Lua half: the blessed steak and the hireling's gourmet
-- dishes play the eating sound (SOUND_EFFECT_TYPE_ACTION_EAT) as every other food does (foods.lua); the calls exist in
-- v3.6.1 (PATCHES.md said they needed a newer engine). The real scripts' handlers with Bot Tester 1; the sounds are
-- recorded at Position:sendSingleSoundEffect. The special-foods cooldown is cleared after.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 up2_eat_sounds).
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local function handler(path, id)
		for _, object in ipairs(t.capture(path)) do
			for _, call in ipairs(object.calls) do
				if call[1] == "id" then
					for i = 2, #call do
						if call[i] == id then
							return object
						end
					end
				end
			end
		end
	end
	local steak = handler("data/scripts/actions/items/blessed_steak.lua", 9086)
	local dishes = handler("data/scripts/actions/items/hireling_foods.lua", 29416)
	t.check(steak ~= nil and dishes ~= nil, "the blessed steak's and the gourmet dishes' scripts")

	local sounds = {}
	local own = rawget(Position, "sendSingleSoundEffect")
	local real = Position.sendSingleSoundEffect
	Position.sendSingleSoundEffect = function(self, sound, ...)
		sounds[#sounds + 1] = sound
		return real(self, sound, ...)
	end
	local ok, err = pcall(function()
		local function eat(script, id)
			bot:setExhaustion("special-foods-cooldown", 0)
			sounds = {}
			bot:addItem(id, 1)
			local food = bot:getItemById(id, true)
			script.onUse(bot, food, food:getPosition(), food, food:getPosition(), false)
			local heard = false
			for _, s in ipairs(sounds) do
				heard = heard or s == SOUND_EFFECT_TYPE_ACTION_EAT
			end
			return heard and bot:getItemCount(id) == 0
		end
		t.check(eat(steak, 9086), "the blessed steak: eaten, the eating sound plays")
		t.check(eat(dishes, 29416), "a gourmet dish (29416): eaten, the eating sound plays")
	end)
	rawset(Position, "sendSingleSoundEffect", own)
	bot:setExhaustion("special-foods-cooldown", 0)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	t.done()
end
