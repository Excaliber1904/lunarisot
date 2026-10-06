-- Engine chat J (2026-10-05): shared steps of the crash test j02_crash_a/b/c (`j02-kv-saved-with-player`, LAUNCH-PLAN
-- Quests finding (35)). Fixed markers (a kill loses the Lua state between the parts): a boss cooldown and a rope with a
-- description, once set before a logout ("saved") and once while online ("online").
J02Crash = {
	-- bosses with a race id whose cooldown keys the test sets (player.<guid>.boss.cooldown.<raceId>)
	SAVED_BOSS = "The Pale Count",
	ONLINE_BOSS = "Morshabaal",
	SAVED_UNTIL = 1999999901,
	ONLINE_UNTIL = 1999999902,
	ROPE = 3003,
	SAVED_TEXT = "j02 crash test: before the logout",
	ONLINE_TEXT = "j02 crash test: while online",
}

-- every item the bot carries (inventory and containers in it, recursively)
function J02Crash.items(bot)
	local out = {}
	local function walk(item)
		table.insert(out, item)
		if item:isContainer() then
			for _, inner in ipairs(Container(item.uid):getItems(true) or {}) do
				table.insert(out, inner)
			end
		end
	end
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = bot:getSlotItem(slot)
		if item then
			walk(item)
		end
	end
	return out
end

function J02Crash.ropes(bot, text)
	local found = {}
	for _, item in ipairs(J02Crash.items(bot)) do
		if item:getId() == J02Crash.ROPE and item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == text then
			table.insert(found, item)
		end
	end
	return found
end

function J02Crash.addRope(bot, text)
	local rope = bot:addItem(J02Crash.ROPE, 1)
	if rope then
		rope:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, text)
	end
	return rope
end

function J02Crash.cooldown(bot, boss)
	return bot:getBossCooldown(boss) or 0
end

-- puts the bot back: no test rope, no test cooldown (part a runs only when the bot had neither cooldown)
function J02Crash.restore(t, bot)
	for _, text in ipairs({ J02Crash.SAVED_TEXT, J02Crash.ONLINE_TEXT }) do
		for _, rope in ipairs(J02Crash.ropes(bot, text)) do
			rope:remove()
		end
	end
	for _, boss in ipairs({ J02Crash.SAVED_BOSS, J02Crash.ONLINE_BOSS }) do
		bot:kv():remove(Player.bossCooldownScope(boss))
	end
	t.check(#J02Crash.ropes(bot, J02Crash.SAVED_TEXT) + #J02Crash.ropes(bot, J02Crash.ONLINE_TEXT) == 0, "the bot carries no test rope any more")
	t.check(J02Crash.cooldown(bot, J02Crash.SAVED_BOSS) == 0 and J02Crash.cooldown(bot, J02Crash.ONLINE_BOSS) == 0, "the bot has no test cooldown any more")
end
