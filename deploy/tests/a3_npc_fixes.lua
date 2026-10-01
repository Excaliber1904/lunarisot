-- A3 (2026-10-01): small NPC fixes. Peter (Yalahar gate) only opens his gate after "pass"/"gate" and a destination
-- (TibiaWiki), "trade quarter" after "pass" takes you there; the Adventurers' Guild's Jorge, Yana, Rotem Valos and Zethra
-- greet and say goodbye as in TibiaWiki's transcripts (Canary's default "Greetings, <name>." before); the Blind Orc
-- answers a plain "hi" with "Buta humak!" (CipSoft) and talks after "charach". Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 120 a3_npc_fixes).
local GATE_FACTORY, GATE_TRADE = Position(32859, 31302, 7), Position(32854, 31302, 7)

local function stays(text)
	return function(answers, bot)
		local found = false
		for _, a in ipairs(answers) do
			found = found or a == text
		end
		local p = bot and bot:getPosition()
		local moved = p and ((p.x == GATE_FACTORY.x and p.y == GATE_FACTORY.y) or (p.x == GATE_TRADE.x and p.y == GATE_TRADE.y))
		return found and not moved, table.concat(answers, " | ") .. (moved and " (went through the gate)" or " (stayed)")
	end
end

local function through(text, to)
	return function(answers, bot)
		local found = false
		for _, a in ipairs(answers) do
			found = found or a == text
		end
		local p = bot and bot:getPosition()
		local there = p and p.x == to.x and p.y == to.y and p.z == to.z
		return found and there, table.concat(answers, " | ") .. (p and string.format(" (at %d,%d,%d)", p.x, p.y, p.z) or "")
	end
end

local NO_CHAT = "Listen, I don't get paid enough to chat with citizens. Move on."

return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Peter", lines = {
		{ "hi", "Hello. Unless you have official business here or want to pass the gate, please move on." },
		{ "trade", stays(NO_CHAT) },
		{ "factory", stays(NO_CHAT) },
		{ "trade quarter", stays("The leader of their pack is the biggest criminal among them all.") },
		{ "pass", "Pass the gate? If it must be. Are you headed for the {factory} or the former {trade quarter}?" },
		{ "trade quarter", through("Be on your guard. Some people are nice, some... aren't.", GATE_TRADE) },
	} },
	{ npc = "Jorge", lines = {
		{ "hi", table.concat({
			"Hi there! You have surely come here because you have heard of me, and what a great {replicating} artist I am, right? ...",
			"Or could it be that you haven't heard of me? Anyway, I am always on the hunt for beautiful and rare items. Almost a collector, you could say. ...",
			"My grandfather taught me the art of carving and replicating. In my younger years I have also developed a knack for hunting. I once started to catalogue all the monsters in this world. ...",
			"So I resorted to copying interesting artefacts that were found inside all those monsters. Just look at my display here. They look just like the real ones, eh? ...",
			"Anyway, can you help me, please? You seem to be eager to fight against any monster that comes your way!",
		}, " ") },
		{ "bye", "Take care!" },
	} },
	{ npc = "Yana", lines = {
		{ "hi", "Blessings, Bot Tester 1! How may I help you? Do you wish to trade some {tokens}, prove your {worth} to receive powerful imbuements, or do you need some {information}?" },
		{ "bye", "Farewell, Bot Tester 1." },
	} },
	{ npc = "Rotem Valos", lines = {
		{ "hi", "Welcome to the Adventurers' Guild, my friend." },
		{ "bye", "Good bye, young adventurer." },
	} },
	{ npc = "Zethra", lines = {
		{ "hi", "Greetings Bot Tester 1. If you need some {equipment} for your adventures, just ask me for a {trade}." },
		{ "bye", "Good bye, Bot Tester 1." },
	} },
	{ npc = "Blind Orc", lines = {
		{ "hi", "Buta humak!" },
		{ "charach", "Ikem Charach maruk.", channel = "say" },
		{ "goshak", "Ba goshak maruk?" },
		{ "futchi", "Futchi!" },
	} },
})
