-- LunarisOT (2026-10-04): The Curse Spreads, the Grimvale Quest mission of Edron and Cormaya (TibiaWiki "Grimvale
-- Quest/Spoiler", CipSoft's Daniel Steelsoul and Milos transcripts; design, sources and the choices to confirm:
-- deploy/quests/the-curse-spreads.md). Shared by Daniel Steelsoul, Milos and Yoem, the mission's scripts
-- (scripts/quests/grimvale/curse_spreads_*.lua), the pick (onUsePick), the reward chest (the five alpha leaders) and
-- the Quest Log (lib/core/quests/catalog/054_grimvale_quest.lua, mission 3).
CurseSpreads = {}
local CS = CurseSpreads
local GRIMVALE = Storage.Quest.U10_80.GrimvaleQuest

CS.STORAGE = GRIMVALE.CurseSpreads
CS.STARTED = GRIMVALE.Started -- the "Grimvale Quest" shows in the Quest Log (either mission, D-CS4)

CS.STAGE = {
	MILOS = 1, -- Daniel: visit the Magic Academy
	NOTES = 2, -- Milos: find my four notes
	BREW = 3, -- Milos gave the crimson blossoms and the tablet: brew the distillate
	YOEM = 4, -- Daniel has the cure: talk to Yoem
	SANCTUM = 5, -- Yoem: investigate the tunnels
	TAINTED = 6, -- the basin: the water turns bad there
	ASK_MILOS = 7, -- Yoem: ask somebody at the academy
	TOTEMS = 8, -- Milos: the symbol of Suon on the three totems
	CLEANSED = 9, -- the basin stays clean
	REPORT = 10, -- Yoem: tell Daniel
	ALPHAS = 11, -- Daniel: the five alpha leaders
	DONE = 12, -- the foxtail amulet
}

CS.ITEM = {
	NOTE_GOLD = 27372, NOTE_SILVER = 27371, NOTE_SHADOW = 27443, NOTE_HASTY = 27370,
	CRIMSON = 27465, TABLET = 27464,
	GOLD_NUGGET = 27488, SILVER_NUGGET = 27489, -- the veins on the map
	GOLD_NUGGETS = 27444, SILVER_NUGGETS = 27445, GOLD_DUST = 27446, SILVER_DUST = 27447,
	PLANT = 27459, BERRIES = 27460, DISTILLATE = 27461,
	GRINDER = 21573, DEVICE = 8993, BOX = 2469, BOX_UID = 45170,
	LEVER = 9125, LEVER_PULLED = 9126, TILE_WHITE = 463, TILE_STONE = 429,
	FLAME = 1959, TOTEM = 27323, TOTEM_2 = 27324, SYMBOL = 27499,
	EDRON_PORTAL = 25047, CORMAYA_PORTAL = 25048,
	AMULET = 27565,
}
CS.ACHIEVEMENT = "Over the Moon" -- id 437 (D-CS3)

local function P(x, y, z)
	return Position(x, y, z)
end

local function rows(list, z)
	local out = {}
	for _, r in ipairs(list) do
		for x = r[1], r[2] do
			for y = r[3], r[4] do
				out[#out + 1] = P(x, y, z)
			end
		end
	end
	return out
end

-- the central tower's bookcases: { x1, x2, y1, y2 }
local Z3 = { { 33263, 33263, 31834, 31836 }, { 33265, 33266, 31831, 31831 }, { 33267, 33269, 31830, 31830 }, { 33264, 33264, 31832, 31833 }, { 33266, 33270, 31833, 31833 }, { 33264, 33264, 31837, 31838 }, { 33266, 33268, 31836, 31836 }, { 33266, 33268, 31838, 31838 }, { 33269, 33270, 31836, 31836 } }
local Z4 = { { 33271, 33271, 31833, 31833 }, { 33269, 33270, 31838, 31838 } }
CS.POS = {
	bookcasesGold = rows(Z3, 3), -- floor +4: the gold parchment
	bookcasesSilver = rows(Z3, 4), -- floor +3: the silver one, then the shadow bite one
	-- near Puffels (created at startup: our map has none), on CipSoft's square (TibiaWiki BR's "4 nota.png" matched to
	-- the room; it stood at 33270,31849 until playtest chat A, A4)
	box = P(33269, 31844, 8),
	grinder = P(33259, 31826, 5), -- two floors below Milos (created at startup)
	-- the shadow bite plant of the Edron Earth Elemental cave, missing from our map (created at startup; TibiaWiki
	-- "Shadow Bite Plant" and TibiaWiki BR's screenshot; the owner's playtest of 2026-10-14). The lycanthrope cave's
	-- plants are on the map
	plant = P(33156, 31715, 9),
	device = P(33268, 31830, 2), -- the north weird machine in Sinclair's lab
	goldVeins = { P(33051, 32084, 12), P(33051, 32085, 12) },
	silverVeins = { P(33039, 32036, 13), P(33040, 32036, 13) },
	levers = { P(33446, 31573, 11), P(33447, 31573, 11), P(33448, 31573, 11), P(33449, 31573, 11), P(33450, 31573, 11) },
	gridTop = 31574, gridRows = 5, -- the Moonshadow Temple's 5x5 grid, columns x 33446-33450
	flame = P(33399, 32025, 9), sanctum = P(33407, 32020, 9),
	basinFrom = P(33342, 32069, 10), basinTo = P(33356, 32077, 10),
	-- Krailos, Banuta, Vengoth (bits 1, 2, 4); Krailos on TibiaMaps' marker of the live game (TibiaWiki "Ley Line" one
	-- square off; the spoiler's "around" 33680,31630 until playtest chat A, A4)
	totems = { P(33675, 31627, 7), P(32809, 32583, 7), P(32949, 31489, 6) },
	edronPortal = P(33064, 31977, 9), cormayaPortal = P(33429, 32083, 9),
	edronPortalTo = P(33429, 32082, 9), cormayaPortalTo = P(33065, 31977, 9),
}
for _, pos in ipairs(rows(Z4, 4)) do
	CS.POS.bookcasesSilver[#CS.POS.bookcasesSilver + 1] = pos
end
CS.TOTEM_NAMES = { "Krailos (north-east of the village)", "Banuta (the southernmost building)", "Vengoth (west of the castle gate)" }
CS.ALPHAS = { -- the reward bosses (monster/quests/the_curse_spreads), bits of CS.STORAGE.Alphas
	{ name = "bloodback", bit = 1, log = "Bloodback (wereboars)" },
	{ name = "darkfang", bit = 2, log = "Darkfang (werewolves)" },
	{ name = "sharpclaw", bit = 4, log = "Sharpclaw (werebadgers)" },
	{ name = "shadowpelt", bit = 8, log = "Shadowpelt (werebears)" },
	{ name = "black vixen", bit = 16, log = "Black Vixen (werefoxes)" },
}
CS.ALL_ALPHAS = 31
CS.ALL_TOTEMS = 7
CS.V = { 1, 2, 3, 2, 1 } -- the white tiles' rows (1 = top) that form the V (TibiaWiki's picture)

-- every line, copied by script (no line retyped). Their {highlights} by part A2's rule (owner D108; playtest chat A,
-- A4, 2026-10-15): CipSoft's where TibiaWiki records the line with marks (Daniel:96, DanielTW:473, MilosTW:453, 463,
-- 464), else the words the same NPC answers (its own keywords, its N3 block, this file), less the words the player just
-- said, once an answer (tools/npc-audit/n3-marks-lib.php, n3m_mark_text). Ours, for the owner to confirm: Daniel
-- Banor, Cormaya, Edron, lion, Maeryn, monsters, strange; Milos academy, brew, crimson, enhanced, ley, notes (the
-- owner's playtest: "once notes are collected, notes should be highlighted"), potion, powder, silver; Yoem Daniel
-- Steelsoul; Maeryn Cornell, curse, Grimvale
CurseSpreads.T = {
	["Daniel:94"] = "Yes, recently we have a major problem here on {Edron}. {Strange} proceedings are troubling me as well as the common citizens. With each full moon, {monsters} are roaming the woods - monsters that we only knew from tales until now. ...",
	["Daniel:95"] = "They look like badgers and foxes who are transforming into humans. Unfortunately, it's the other way round: Peaceful citizens transform into feral beasts as soon as the moon is full. ...",
	["Daniel:96"] = "Some hunters even claim that they have spotted monstrous humanoid boars, wolves and bears. I know what is going on on {Grimvale} so I sent a messenger to {Maeryn}. She confirmed what I already feared: Those creatures are were-beasts. ...",
	["Daniel:97"] = "The so-called Curse of the Full Moon is spreading and reached Edron. I asked Maeryn for help but she has plenty of trouble on Grimvale and can't leave the island. ...",
	["Daniel:98"] = "Do you know something about this curse and - even more important - would you be willing to help us?",
	["Daniel:100"] = "I'm very relieved to hear that. The most important thing right now is to cure the curse of as many affected people as possible. {Maeryn} already told me that the purple nightshade is able to revert the effects of lycanthropy. ...",
	["Daniel:101"] = "We tried this but it worked only partially. Strangely, we were able to cure the people living outside the town in the more rural parts of {Edron}. But there are also some affected people in the town itself and the nightshade doesn't have any effect. ...",
	["Daniel:102"] = "I'm neither a sage nor a magician. But I'm the one who is supposed to find a solution for this problem. Please pay a visit to the Magic Academy of Edron. Perhaps one of the mages there can help you.",
	["Daniel:104"] = "I'm very happy that you could help the people of {Cormaya}. May {Banor} bless you. But I have one last request: The were-beasts are led by alpha leaders. ...",
	["Daniel:105"] = "Please seek out the subterranean caves of the lycanthropes on {Edron} and Cormaya and kill the alpha leader of each kind of were-beast, five altogether. This should weaken them enough to hold them at bay for quite a while.",
	["Daniel:107"] = "You defeated the five alpha leaders! Well done, this should weaken them enough to hold them at bay for quite a while. Please take this pendant in return, it may be of use for you. ...",
	["Daniel:108"] = "The were-sickness won't disappear completely but it will be easier for us now. At least I hope so! Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half {lion}. ...",
	["Daniel:109"] = "{Banor} grant that this is just unfounded gossip and that the curse didn't spread further. Well, I guess, we will find out soon. {Edron}, for the time being, is a safer place now, thanks to you.",
	["Daniel:111"] = "Thank you again for your assistance, |PLAYERNAME|! The Curse of the Full Moon still exists on {Edron}. But thanks to your heroic deeds we can keep it within certain bounds. At least I hope so! ...",
	["Daniel:112"] = "Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half {lion}. {Banor} grant that this is just unfounded gossip and that the curse didn't spread further. ...",
	["Daniel:113"] = "Well, I guess, we will find out soon. Edron, for the time being, is a safer place now, thanks to you.",
	["DanielTW:472"] = "You did a great job! I really have hope that this potion may cure the infected people here in town. At least I have trust in Master Milos' experience. But there's another problem: Cormaya. ...",
	["DanielTW:473"] = "The curse reached {Cormaya}, too. Please go there and talk to {Yoem}.",
	["Milos:47"] = "Well done! I hope this will assuage the impact of the curse on Edron and Cormaya.",
	["Milos:49"] = "Just have a look at my notes. The required components are listed there.",
	["MilosTW:453"] = "I heard about this problem. It is, indeed, very strange that only the people who live inside the town cannot be healed by purple nightshade blossoms. But I have a theory: I have done some research on {ley} lines. ...",
	["MilosTW:454"] = "You could call them ancient, straight 'paths' in the landscape which have spiritual and arcane significance. This means, on a ley line spells could be {enhanced} or weakened, potions or artefacts might work differently than expected. ...",
	["MilosTW:455"] = "One of those ley lines is crossing the town of Edron and I heavily suppose that this is the reason why the purple nightshade doesn't suffice to cure the curse. You have to find a way to potentiate the purple nightshade's efficacy. ...",
	["MilosTW:456"] = "I once did some research on the question 'How to increase the potency of herbal substances'. If you find my old {notes} they might help you.",
	["MilosTW:463"] = "You discovered my notes! Well done! If you find the recommended {ingredients} you can brew a potion that might cure the ley line enhanced form of the curse. ...",
	["MilosTW:464"] = "But as basic ingredient you need a special kind of nightshade. Not the purple but the {crimson} one. It is even rarer than the purple nightshade but Maeryn sent me one sample from Grimvale. Here, take it and put it to good use. ...",
	["MilosTW:465"] = "In addition, take this ancient inscription. It is a map of some of the known Tibian {ley} lines. Perhaps it can be of use for you.",
	["MilosTW:497"] = "This is a very interesting discovery! Somehow, the lycanthropes created tainted statues at the terminal points of the three {ley} lines intersecting underneath Cormaya. But the most powerful point of a ley line is its point of origin. ...",
	["MilosTW:498"] = "Thus I assume that there is a second statue at the source of each ley line. Those statues cause the evil that is tainting Cormaya's ground water. You have to travel along the three ley lines to find the source of each one. ...",
	["MilosTW:499"] = "Use the map I gave you earlier. It shows the point of origin of each listed ley line. If you reach those points I'm sure you will discover statues there, similar to those in the temple underneath Cormaya. ...",
	["MilosTW:500"] = "As it is a curse related to the moon, you will need a sun artefact to reverse it. A holy symbol of Suon should serve this purpose. Here, take mine for this mission.",
	["S:alchemy1"] = "With the aid of the alchemical devices you create a distillate of the crimson nightshade. You can add the silver dust now.",
	["S:alchemy2"] = "With the aid of the alchemical devices you add silver dust to the distillate. You can add the gold dust now.",
	["S:alchemy3"] = "With the aid of the alchemical devices you add gold dust to the distillate. You can add the shadow bite berries now.",
	["S:alchemy4"] = "With the aid of the alchemical devices you add the shadow bite berries to the distillate. The cure is complete!",
	["S:parchment"] = "You have found a piece of parchment.",
	["S:shadowBite"] = "You pluck a tuft of shadow bite.",
	["TW:basinClean"] = "The water that flows into the basin stays fresh and clean now. Obviously the curse is lifted.",
	["TW:basinTainted"] = "The clean water changes as soon as it flows into the basin. Obviously this is the spot where Cormaya's water gets tainted.",
	["TW:click"] = "*click*",
	["TW:lastSanctum"] = "In the Moonshadow Temple you proved to be worthy. As you enter each wall mirror shows the reflection of a different were-beast.",
	["TW:totem"] = "You remove the curse that was put on this statue.",
	["Yoem:481"] = "Yes, the Curse of the Full Moon has reached Cormaya, too. More and more people are affected but something is really strange: Some of them weren't bitten by were-beasts. So far we thought this is the only way to be infected. ...",
	["Yoem:482"] = "But now it's obvious that there has to be another way. If you ask me: I guess it's the ground water. Someone has to enter the caverns underneath Cormaya and investigate. ...",
	["Yoem:483"] = "In the east of the island there are tunnels where we often spot were-beasts at night. Perhaps you should start there.",
	["Yoem:490"] = "So I was right, it is the ground water! Please try to reverse this contamination. Unfortunately, I don't know anything about magic or arcane matters. But you could ask somebody at the Magic Academy of Edron.",
	["Yoem:507"] = "You succeeded! Thank you very much for your help, my friend. Please return to Edron and tell {Daniel Steelsoul} about it, he will be interested in this outcome, too.",
	-- LunarisOT (playtest chat A, part A4, 2026-10-15: the truth sheet deploy/quests/truth/grimvale-quest.md): the
	-- mission's lines it lacked, copied by script from CipSoft's transcripts (s2ward commit 8824eb38: <Name>C:<line>) and
	-- TibiaWiki BR ("Milos" rev 391930: MilosBR; "Grimvale Quest" rev 423388: MilosBRQ). Neither source marks a word in
	-- them: the {braces} are ours (owner D108: the words the same NPC answers). Yoem's, Sinclair's and Puffels' plain
	-- topics are N3 keywords (deploy/n3/curse_spreads.json)
	["YoemC:12"] = "I guess, {Daniel Steelsoul} in Edron has a graver problem. Please visit him first.",
	["MaerynC:72"] = "We tried to prevent this really hard. {Cornell} won't ferry anyone affected by the {curse} back to Edron. But somehow one or more cursed people must have slipped through the cracks. Now the curse reached Edron, maybe even Cormaya! ...",
	["MaerynC:73"] = "This is a catastrophe. Please talk to Daniel Steelsoul in Edron.",
	["MaerynC:86"] = "This is a catastrophe. I'm sure they need help in Edron but I can't leave {Grimvale}. The curse is very strong here and my people need me. Would you be willing to travel to Edron and aid them there?",
	["MaerynC:88"] = "I'm sad to hear that. Come back, if you change opinions.",
	["MaerynC:90"] = "Thank you so much! Please travel to Edron and talk to Daniel Steelsoul. I'm sure he can tell you more about the spreading of the {curse}.",
	["MilosBR:86"] = "We scholars call it the were-sickness or the Curse of the Full Moon, but whether it is a disease or a curse is still unclear. Some claim it is similar to a contagious malady, others take the view that it is a curse in the classical magical sense.",
	["MilosBRQ:384"] = "Now you can {brew} a {potion} that might cure the {ley} line {enhanced} form of the curse. You have to distil the {crimson} nightshade first. You can use the alchemical devices in Sinclair's laboratory, here in the {Academy}. ...",
	["MilosBRQ:385"] = "Then you have to add the {silver} and gold {powder}, in this order! At last you add the Shadow Bite Berries.",
	-- server messages read from TibiaWiki BR's screenshots (2017-12-06; the truth sheet: "Silvernuggets.png",
	-- "Shimmeringdust.png", the three "... Ley Line.png")
	["S:quarrySilver"] = "You quarry some silver nuggets.",
	["S:grindSilver"] = "You grind the silver nuggets into fine, shimmering dust.",
	["S:tablet"] = "This location is the source of a ley line.",
}
local T = CS.T

-- the book text of the hastily scribbled note (TibiaWiki "How to Increase the Potency of Herbal Substances (Book)")
CurseSpreads.NOTE_TEXT = "How to increase the potency of herbal substances - basic thoughts and notes\n\npotentiator -  reagent (herbal or chemical) that enhances the efficacy of a substance\npotentiation - must take place at any part of the distillation process\nreagent -  substance or compound added to a system to cause a chemical reaction\nUse the following reagents -\n\n[Underneath the last article, you spot two hastily drawn symbols: a crescent moon and a circle with a dot in its centre. \"In powder form!\" is scribbled underneath the symbols. Besides those two symbols you can read the word \"Shadow Bite\".]"

-- written by us where no source has one (D-CS lines; deploy/quests/the-curse-spreads.md "Lines written by us")
CS.OURS = {
	-- (CipSoft's screenshot reads "You have found hastily scribbled note.": its typo is not copied, D-CS14's way)
	hasty = "You have found a hastily scribbled note.",
	-- the gold lines as CipSoft's silver ones (S:quarrySilver, S:grindSilver; no source shows the gold ones: A4)
	mineGold = "You quarry some gold nuggets.",
	grindGold = "You grind the gold nuggets into fine, shimmering dust.",
	wrongIngredient = "That is not the next ingredient.",
	flameRefused = "The flame does not let you pass.",
}
CS.PORTAL_REFUSED = "You don't have the permission to use this portal." -- the datapack's Forgotten Knowledge line (D-CS6)

-- the NPC lines (D-CS12: between steps, one part of the step's line)
CS.LINES = {
	DQ = { T["Daniel:94"], T["Daniel:95"], T["Daniel:96"], T["Daniel:97"], T["Daniel:98"] },
	DY = { T["Daniel:100"], T["Daniel:101"], T["Daniel:102"] },
	DP = { T["DanielTW:472"], T["DanielTW:473"] },
	DA = { T["Daniel:104"], T["Daniel:105"] },
	DR = { T["Daniel:107"], T["Daniel:108"], T["Daniel:109"] },
	DT = { T["Daniel:111"], T["Daniel:112"], T["Daniel:113"] },
	M1 = { T["MilosTW:453"], T["MilosTW:454"], T["MilosTW:455"], T["MilosTW:456"] },
	M2 = { T["MilosTW:463"], T["MilosTW:464"], T["MilosTW:465"] },
	M3 = { T["MilosTW:497"], T["MilosTW:498"], T["MilosTW:499"], T["MilosTW:500"] },
	MNotes = T["Milos:49"], -- "enhanced / potion": just have a look at my notes
	MDone = T["Milos:47"], -- "Well done! ..."
	M0 = T["MilosBR:86"], -- before the mission (TibiaWiki BR's Milos)
	MBrew = { T["MilosBRQ:384"], T["MilosBRQ:385"] }, -- "curse" while brewing (TibiaWiki BR)
	Y0 = T["YoemC:12"], -- before Daniel sends the player (CipSoft)
	Y1 = { T["Yoem:481"], T["Yoem:482"], T["Yoem:483"] },
	Y2 = T["Yoem:490"],
	Y3 = T["Yoem:507"],
	-- Maeryn's "spread" (CipSoft): the question before the mission, the short pointer once it runs (which comes when is
	-- not recorded: the truth sheet's open question)
	MaerynAsk = { T["MaerynC:72"], T["MaerynC:86"] },
	MaerynPoint = { T["MaerynC:72"], T["MaerynC:73"] },
	MaerynNo = T["MaerynC:88"],
	MaerynYes = T["MaerynC:90"],
}
CS.TOPIC_DANIEL = 40
CS.TOPIC_MAERYN = 41
CS.SYMBOL_RANGE = 2 -- the golden symbol works "next to" a totem (TibiaWiki): our range, in squares on its floor
CS.TABLET_RANGE = 4 -- the stone tablet at a ley line's source (TibiaWiki BR's Krailos screenshot: about four squares)

-- ------------------------------------------------------------------------------------------------- the state

function CS.stage(player)
	return math.max(player:getStorageValue(CS.STORAGE.Questline), 0)
end

function CS.setStage(player, stage)
	player:setStorageValue(CS.STORAGE.Questline, stage)
	if stage >= 1 and player:getStorageValue(CS.STARTED) ~= 1 then
		player:setStorageValue(CS.STARTED, 1)
	end
end

--- The mission's Quest Log text now (CS.questLog), to hand to CS.refresh after a change; nil for a player not online (a
--- reward boss's participant: no message to send).
function CS.logNow(player)
	local online = Player(player:getId())
	return online and CS.questLog(online) or nil
end

--- Flags, bits and items are no quest keys: setting the stage again refreshes the tracker (as AncientFeud.refresh). The
--- Quest Log's text changes with them (the notes found, the ingredients, the ritual, the totems, the leaders) while the
--- stage stays, so when it changed from `before` (CS.logNow before the change) the player also gets "Your questlog has
--- been updated.", as for a quest key (part A3's rule; real Tibia says it when a pick finds the gold nuggets: TibiaWiki
--- BR's screenshot). The same text again: no message.
function CS.refresh(player, before)
	local stage = CS.stage(player)
	if stage > 0 then
		player:setStorageValue(CS.STORAGE.Questline, stage)
		local online = Player(player:getId())
		if online and before and CS.questLog(online) ~= before then
			online:sendQuestLogUpdate()
		end
	end
end

function CS.hasBit(value, bit)
	return math.floor(math.max(0, value) / bit) % 2 == 1
end

local function bits(player, key)
	return math.max(0, player:getStorageValue(CS.STORAGE[key]))
end

local function addBit(player, key, bit)
	local value = bits(player, key)
	if not CS.hasBit(value, bit) then
		value = value + bit
		player:setStorageValue(CS.STORAGE[key], value)
	end
	return value
end

local function samePos(a, b)
	return a and b and a.x == b.x and a.y == b.y and a.z == b.z
end

local function posIn(list, pos)
	for _, p in ipairs(list) do
		if samePos(p, pos) then
			return true
		end
	end
	return false
end

-- the index of the first totem `range` squares or fewer from `pos` on its floor (nil when none)
local function totemNear(pos, range)
	for i, p in ipairs(CS.POS.totems) do
		if p.z == pos.z and math.max(math.abs(p.x - pos.x), math.abs(p.y - pos.y)) <= range then
			return i
		end
	end
	return nil
end

local function hasAllNotes(player)
	for _, id in ipairs({ CS.ITEM.NOTE_GOLD, CS.ITEM.NOTE_SILVER, CS.ITEM.NOTE_SHADOW, CS.ITEM.NOTE_HASTY }) do
		if player:getItemCount(id) == 0 then
			return false
		end
	end
	return true
end
CS.hasAllNotes = hasAllNotes

-- ------------------------------------------------------------------------------------------------- the NPCs

--- Daniel Steelsoul (at the top of his message callback): "curse"/"moon"/"were", "potion", and "yes"/"no" to his
--- question (topic 40). Returns true when he answered.
function CS.onDaniel(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local stage = CS.stage(player)
	if npcHandler:getTopic(playerId) == CS.TOPIC_DANIEL then
		if MsgContains(message, "yes") then
			npcHandler:setTopic(playerId, 0)
			CS.setStage(player, CS.STAGE.MILOS)
			npcHandler:say(CS.LINES.DY, npc, creature)
			return true
		elseif MsgContains(message, "no") then
			npcHandler:setTopic(playerId, 0) -- no line in any source (as "lion" -> "no")
			return true
		end
	end
	if MsgContains(message, "potion") then
		if stage >= CS.STAGE.MILOS and stage <= CS.STAGE.BREW and player:removeItem(CS.ITEM.DISTILLATE, 1) then
			CS.setStage(player, CS.STAGE.YOEM)
			npcHandler:say(CS.LINES.DP, npc, creature)
			return true
		end
		return false
	end
	if not (MsgContains(message, "curse") or MsgContains(message, "moon") or MsgContains(message, "were")) then
		return false
	end
	npcHandler:setTopic(playerId, 0)
	if stage == 0 then
		npcHandler:say(CS.LINES.DQ, npc, creature)
		npcHandler:setTopic(playerId, CS.TOPIC_DANIEL)
	elseif stage <= CS.STAGE.BREW then
		npcHandler:say(CS.LINES.DY[3], npc, creature)
	elseif stage <= CS.STAGE.CLEANSED then
		npcHandler:say(CS.LINES.DP[2], npc, creature)
	elseif stage == CS.STAGE.REPORT then
		CS.setStage(player, CS.STAGE.ALPHAS)
		npcHandler:say(CS.LINES.DA, npc, creature)
	elseif stage == CS.STAGE.ALPHAS and bits(player, "Alphas") < CS.ALL_ALPHAS then
		npcHandler:say(CS.LINES.DA[2], npc, creature)
	elseif stage == CS.STAGE.ALPHAS then
		player:addItem(CS.ITEM.AMULET, 1)
		player:addAchievement(CS.ACHIEVEMENT)
		CS.setStage(player, CS.STAGE.DONE)
		npcHandler:say(CS.LINES.DR, npc, creature)
	else
		npcHandler:say(npcHandler:parseMessage(table.concat(CS.LINES.DT, "\n"), { [TAG_PLAYERNAME] = player:getName() }):split("\n"), npc, creature)
	end
	return true
end

--- Milos (CALLBACK_MESSAGE_DEFAULT): "curse"/"moon"/"werewolf" and "notes". Returns true when he answered. With the
--- four notes both words bring the ingredients: "notes" (TibiaWiki's spoiler) and the mission's own (TibiaWiki BR:
--- "The Curse Spreads"; "curse" kept repeating his "find my notes" line: playtest chat A, A4). Before the mission his
--- word on the curse (TibiaWiki BR's Milos), while brewing his brewing line (TibiaWiki BR).
function CS.onMilos(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local stage = CS.stage(player)
	local curse = MsgContains(message, "curse") or MsgContains(message, "moon") or MsgContains(message, "werewolf")
	if stage == CS.STAGE.NOTES and (curse or MsgContains(message, "notes")) then
		if hasAllNotes(player) then
			player:addItem(CS.ITEM.CRIMSON, 1)
			player:addItem(CS.ITEM.TABLET, 1)
			CS.setStage(player, CS.STAGE.BREW)
			npcHandler:say(CS.LINES.M2, npc, creature)
		else
			npcHandler:say(CS.LINES.M1[4], npc, creature)
		end
		return true
	end
	if not curse then
		return false
	end
	if stage == 0 then
		npcHandler:say(CS.LINES.M0, npc, creature)
	elseif stage == CS.STAGE.MILOS then
		CS.setStage(player, CS.STAGE.NOTES)
		npcHandler:say(CS.LINES.M1, npc, creature)
	elseif stage == CS.STAGE.BREW then
		npcHandler:say(CS.LINES.MBrew, npc, creature)
	elseif stage == CS.STAGE.ASK_MILOS then
		player:addItem(CS.ITEM.SYMBOL, 1)
		CS.setStage(player, CS.STAGE.TOTEMS)
		npcHandler:say(CS.LINES.M3, npc, creature)
	elseif stage == CS.STAGE.TOTEMS then
		npcHandler:say(CS.LINES.M3[3], npc, creature)
	else
		npcHandler:say(CS.LINES.MDone, npc, creature)
	end
	return true
end

--- Yoem (CALLBACK_MESSAGE_DEFAULT): "lycanthropy"/"were"/"curse", CipSoft's words. Returns true when he answered.
--- Before Daniel sends the player here, CipSoft's Yoem sends them to Daniel first (A4).
function CS.onYoem(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player or not (MsgContains(message, "curse") or MsgContains(message, "were") or MsgContains(message, "lycanthropy")) then
		return false
	end
	local stage = CS.stage(player)
	if stage < CS.STAGE.YOEM then
		npcHandler:say(CS.LINES.Y0, npc, creature)
	elseif stage == CS.STAGE.YOEM then
		CS.setStage(player, CS.STAGE.SANCTUM)
		npcHandler:say(CS.LINES.Y1, npc, creature)
	elseif stage == CS.STAGE.SANCTUM then
		npcHandler:say(CS.LINES.Y1[3], npc, creature)
	elseif stage <= CS.STAGE.TOTEMS then
		if stage == CS.STAGE.TAINTED then
			CS.setStage(player, CS.STAGE.ASK_MILOS)
		end
		npcHandler:say(CS.LINES.Y2, npc, creature)
	else
		if stage == CS.STAGE.CLEANSED then
			CS.setStage(player, CS.STAGE.REPORT)
		end
		npcHandler:say(CS.LINES.Y3, npc, creature)
	end
	return true
end

--- Maeryn (at the top of her message callback): "spread", CipSoft's word (TibiaWiki BR starts the mission with her:
--- "The Curse Spreads"). Before the mission her question, then "yes" or "no" to it (topic 41; anything else drops it);
--- once the mission runs her short pointer. CipSoft's transcript has both versions but not when each comes (the truth
--- sheet's open question: ours). Her "yes" starts nothing: Daniel's question does (TibiaWiki EN; CipSoft's Daniel never
--- sends the player to her first). Returns true when she answered.
function CS.onMaeryn(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	if npcHandler:getTopic(playerId) == CS.TOPIC_MAERYN then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") then
			npcHandler:say(CS.LINES.MaerynYes, npc, creature)
			return true
		elseif MsgContains(message, "no") then
			npcHandler:say(CS.LINES.MaerynNo, npc, creature)
			return true
		end
	end
	if not (MsgContains(message, "spread") or MsgContains(message, "spreads")) then
		return false
	end
	if CS.stage(player) == 0 then
		npcHandler:say(CS.LINES.MaerynAsk, npc, creature)
		npcHandler:setTopic(playerId, CS.TOPIC_MAERYN)
	else
		npcHandler:say(CS.LINES.MaerynPoint, npc, creature)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the items

--- A bookcase of the central tower (stage 2, D-CS8): z3 the gold parchment, z4 the silver one, then the shadow bite
--- one; each only when the player holds none of it. Returns false (the engine's refusal) otherwise.
function CS.onBookcase(player, pos)
	if CS.stage(player) ~= CS.STAGE.NOTES then
		return false
	end
	local give
	if posIn(CS.POS.bookcasesGold, pos) then
		give = player:getItemCount(CS.ITEM.NOTE_GOLD) == 0 and CS.ITEM.NOTE_GOLD
	elseif posIn(CS.POS.bookcasesSilver, pos) then
		if player:getItemCount(CS.ITEM.NOTE_SILVER) == 0 then
			give = CS.ITEM.NOTE_SILVER
		elseif player:getItemCount(CS.ITEM.NOTE_SHADOW) == 0 then
			give = CS.ITEM.NOTE_SHADOW
		end
	end
	if not give then
		return false
	end
	local before = CS.logNow(player)
	player:addItem(give, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["S:parchment"])
	CS.refresh(player, before)
	return true
end

--- The box near Puffels (stage 2): the hastily scribbled note.
function CS.onNoteBox(player)
	if CS.stage(player) ~= CS.STAGE.NOTES or player:getItemCount(CS.ITEM.NOTE_HASTY) > 0 then
		return false
	end
	local before = CS.logNow(player)
	player:addItem(CS.ITEM.NOTE_HASTY, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, CS.OURS.hasty)
	CS.refresh(player, before)
	return true
end

--- Reading the hastily scribbled note.
function CS.readNote(player, item)
	player:showTextDialog(item:getId(), CS.NOTE_TEXT)
	return true
end

--- The pick on a gold or silver vein (stages 1-3, only without nuggets or dust of that metal, D-CS9). Called first in
--- onUsePick: true = handled. The Quest Log lists the ingredients on the brewing step, so there the questlog message
--- follows (real Tibia sends it when the pick finds the gold: TibiaWiki BR's screenshot).
function CS.onMine(player, target, toPosition)
	if not target or not target.isItem or not target:isItem() then
		return false
	end
	local id = target:getId()
	local gold = id == CS.ITEM.GOLD_NUGGET and posIn(CS.POS.goldVeins, toPosition)
	local silver = id == CS.ITEM.SILVER_NUGGET and posIn(CS.POS.silverVeins, toPosition)
	if not gold and not silver then
		return false
	end
	local stage = CS.stage(player)
	local nuggets, dust = gold and CS.ITEM.GOLD_NUGGETS or CS.ITEM.SILVER_NUGGETS, gold and CS.ITEM.GOLD_DUST or CS.ITEM.SILVER_DUST
	if stage < CS.STAGE.MILOS or stage > CS.STAGE.BREW or player:getItemCount(nuggets) > 0 or player:getItemCount(dust) > 0 then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return true
	end
	local before = CS.logNow(player)
	player:addItem(nuggets, 1)
	toPosition:sendMagicEffect(CONST_ME_HITAREA)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, gold and CS.OURS.mineGold or T["S:quarrySilver"])
	CS.refresh(player, before)
	return true
end

--- Nuggets on any wooden grinder (any time).
function CS.onGrind(player, item, target)
	if not target or not target.isItem or not target:isItem() or target:getId() ~= CS.ITEM.GRINDER then
		return false
	end
	local gold = item:getId() == CS.ITEM.GOLD_NUGGETS
	local before = CS.logNow(player)
	item:remove(1)
	player:addItem(gold and CS.ITEM.GOLD_DUST or CS.ITEM.SILVER_DUST, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, gold and CS.OURS.grindGold or T["S:grindSilver"])
	CS.refresh(player, before)
	return true
end

--- The shadow bite plant (stages 1-3, only without berries).
function CS.onPluck(player, item)
	local stage = CS.stage(player)
	if stage < CS.STAGE.MILOS or stage > CS.STAGE.BREW or player:getItemCount(CS.ITEM.BERRIES) > 0 then
		return false
	end
	local before = CS.logNow(player)
	player:addItem(CS.ITEM.BERRIES, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["S:shadowBite"])
	CS.refresh(player, before)
	return true
end

-- the device's order: the item, the Distillate value before it, its message
CS.BREW_ORDER = {
	{ id = CS.ITEM.CRIMSON, before = 0, text = T["S:alchemy1"] },
	{ id = CS.ITEM.SILVER_DUST, before = 1, text = T["S:alchemy2"] },
	{ id = CS.ITEM.GOLD_DUST, before = 2, text = T["S:alchemy3"] },
	{ id = CS.ITEM.BERRIES, before = 3, text = T["S:alchemy4"] },
}

--- An ingredient on the north weird machine in Sinclair's lab (stages 1-3, strict order; the distillate can be brewed
--- again).
function CS.onAlchemy(player, item, target, toPosition)
	if not samePos(toPosition, CS.POS.device) or not target or not target.isItem or not target:isItem() or target:getId() ~= CS.ITEM.DEVICE then
		return false
	end
	local stage = CS.stage(player)
	if stage < CS.STAGE.MILOS or stage > CS.STAGE.BREW then
		return false
	end
	local done = math.max(0, player:getStorageValue(CS.STORAGE.Distillate))
	for _, step in ipairs(CS.BREW_ORDER) do
		if step.id == item:getId() then
			if step.before ~= done then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, CS.OURS.wrongIngredient)
				return true
			end
			local before = CS.logNow(player)
			item:remove(1)
			if step.before == 3 then
				player:setStorageValue(CS.STORAGE.Distillate, 0)
				player:addItem(CS.ITEM.DISTILLATE, 1)
			else
				player:setStorageValue(CS.STORAGE.Distillate, done + 1)
			end
			toPosition:sendMagicEffect(CONST_ME_MAGIC_GREEN)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, step.text)
			CS.refresh(player, before)
			return true
		end
	end
	return false
end

-- ------------------------------------------------------------------------------------------------- the riddle

--- The row (1-5) of the white tile in column `x` (nil when none: the map changed).
function CS.whiteRow(x)
	for row = 1, CS.POS.gridRows do
		local tile = Tile(P(x, CS.POS.gridTop + row - 1, 11))
		if tile and tile:getGround() and tile:getGround():getId() == CS.ITEM.TILE_WHITE then
			return row
		end
	end
	return nil
end

local function setGround(x, row, id)
	local tile = Tile(P(x, CS.POS.gridTop + row - 1, 11))
	local ground = tile and tile:getGround()
	if ground then
		ground:transform(id)
	end
end

function CS.isV()
	for i, lever in ipairs(CS.POS.levers) do
		if CS.whiteRow(lever.x) ~= CS.V[i] then
			return false
		end
	end
	return true
end

--- Every column's white tile back on the top row.
function CS.resetGrid()
	for _, lever in ipairs(CS.POS.levers) do
		local row = CS.whiteRow(lever.x)
		if row and row ~= 1 then
			setGround(lever.x, row, CS.ITEM.TILE_STONE)
			setGround(lever.x, 1, CS.ITEM.TILE_WHITE)
		end
	end
end

--- A lever of the Moonshadow Temple (D-CS11): while the V stands any lever clicks, lights the five tiles, puts them
--- back on the top row and opens the Last Sanctum's flame for the player who pulled; else its column's white tile
--- moves one row south (from the bottom back to the top).
function CS.onLever(player, item)
	local pos = item:getPosition()
	item:transform(item:getId() == CS.ITEM.LEVER and CS.ITEM.LEVER_PULLED or CS.ITEM.LEVER)
	if CS.isV() then
		player:say(T["TW:click"], TALKTYPE_MONSTER_SAY, false, player, pos)
		for _, lever in ipairs(CS.POS.levers) do
			P(lever.x, CS.POS.gridTop + CS.whiteRow(lever.x) - 1, 11):sendMagicEffect(CONST_ME_HOLYAREA)
		end
		CS.resetGrid()
		if player:getStorageValue(CS.STORAGE.Ritual) ~= 1 then
			local before = CS.logNow(player)
			player:setStorageValue(CS.STORAGE.Ritual, 1)
			CS.refresh(player, before)
		end
		return true
	end
	local row = CS.whiteRow(pos.x)
	if row then
		local nextRow = row % CS.POS.gridRows + 1
		setGround(pos.x, row, CS.ITEM.TILE_STONE)
		setGround(pos.x, nextRow, CS.ITEM.TILE_WHITE)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- the gates

local function pushBack(player, fromPosition, text)
	player:teleportTo(fromPosition, true)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
end

--- The Last Sanctum's mystic flame (its map destination removed at startup, D-CS5): through only after the ritual.
function CS.onFlame(player, fromPosition)
	if player:getStorageValue(CS.STORAGE.Ritual) == 1 then
		player:teleportTo(CS.POS.sanctum)
		CS.POS.sanctum:sendMagicEffect(CONST_ME_TELEPORT)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:lastSanctum"])
	else
		pushBack(player, fromPosition, CS.OURS.flameRefused)
	end
end

--- The two death portals (their map destinations removed at startup, D-CS6): only after the quest.
function CS.onPortal(player, portalPos, fromPosition)
	if CS.stage(player) < CS.STAGE.DONE then
		pushBack(player, fromPosition, CS.PORTAL_REFUSED)
		return
	end
	local to = samePos(portalPos, CS.POS.edronPortal) and CS.POS.edronPortalTo or CS.POS.cormayaPortalTo
	player:teleportTo(to)
	to:sendMagicEffect(CONST_ME_TELEPORT)
end

--- Entering the basin room in the Last Sanctum (D-CS15: each message once, it moves the stage). The line first, then
--- the stage, so "Your questlog has been updated." comes after it (TibiaWiki BR: the quest log is updated there).
function CS.onBasin(player)
	local stage = CS.stage(player)
	if stage == CS.STAGE.SANCTUM then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:basinTainted"])
		CS.setStage(player, CS.STAGE.TAINTED)
	elseif stage == CS.STAGE.TOTEMS and bits(player, "Totems") == CS.ALL_TOTEMS then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:basinClean"])
		CS.setStage(player, CS.STAGE.CLEANSED)
	end
end

--- The golden symbol of Suon used beside a dark stone totem (stage 8, once per totem and player; the symbol stays). The
--- item has no "use with" in the client, so a player only uses it and no target comes: as in real Tibia it counts
--- where the player stands (TibiaWiki: "after using the Suon Symbol next to a totem"), CS.SYMBOL_RANGE squares or fewer
--- from the totem on its floor (the Banuta one stands in water), and the holy effect is on the player (TibiaWiki BR).
--- Returns false (the engine's refusal) elsewhere.
function CS.onSymbol(player)
	local at = player:getPosition()
	local i = totemNear(at, CS.SYMBOL_RANGE)
	if not i or CS.stage(player) ~= CS.STAGE.TOTEMS then
		return false
	end
	local bit = 2 ^ (i - 1)
	if CS.hasBit(bits(player, "Totems"), bit) then
		return false
	end
	local before = CS.logNow(player)
	addBit(player, "Totems", bit)
	at:sendMagicEffect(CONST_ME_HOLYDAMAGE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:totem"])
	CS.refresh(player, before)
	return true
end

--- The stone tablet with ley lines used (a plain use, any stage): beside a ley line's source, CS.TABLET_RANGE squares or
--- fewer from its totem, its line (TibiaWiki BR's screenshots at the three totems). What it says anywhere else is not
--- recorded: the engine's refusal there.
function CS.onTablet(player)
	if not totemNear(player:getPosition(), CS.TABLET_RANGE) then
		return false
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["S:tablet"])
	return true
end

--- A reward boss died (data/scripts/systems/reward_chest.lua, for each participant that gets loot): an alpha leader
--- counts for a participant on the leaders' step (D-CS2). `player` may be an offline player object.
function CS.onAlphaKill(monsterType, player)
	if not monsterType or not player or CS.stage(player) ~= CS.STAGE.ALPHAS then
		return
	end
	local name = monsterType:name():lower()
	for _, alpha in ipairs(CS.ALPHAS) do
		if alpha.name == name then
			if not CS.hasBit(bits(player, "Alphas"), alpha.bit) then
				local before = CS.logNow(player)
				addBit(player, "Alphas", alpha.bit)
				CS.refresh(player, before)
			end
			return
		end
	end
end

-- ------------------------------------------------------------------------------------------------- startup

--- The map objects our map lacks (D-CS7) and the three gates' destinations removed (Canary skips a teleport to
--- 0,0,0, so the step-in decides; the engine teleports before onStepIn).
function CS.startup()
	local function ensure(pos, id)
		local tile = Tile(pos)
		if not tile then
			logger.warn("[CurseSpreads] no tile at {}", pos:toString())
			return nil
		end
		return tile:getItemById(id) or Game.createItem(id, 1, pos)
	end
	ensure(CS.POS.grinder, CS.ITEM.GRINDER)
	ensure(CS.POS.plant, CS.ITEM.PLANT)
	local box = ensure(CS.POS.box, CS.ITEM.BOX)
	if box then
		box:setAttribute(ITEM_ATTRIBUTE_UNIQUEID, CS.ITEM.BOX_UID)
	end
	for _, pos in ipairs(CS.POS.totems) do
		local tile = Tile(pos)
		if tile and not tile:getItemById(CS.ITEM.TOTEM_2) then
			ensure(pos, CS.ITEM.TOTEM)
		end
	end
	for _, gate in ipairs({ { CS.POS.flame, CS.ITEM.FLAME }, { CS.POS.edronPortal, CS.ITEM.EDRON_PORTAL }, { CS.POS.cormayaPortal, CS.ITEM.CORMAYA_PORTAL } }) do
		local tile = Tile(gate[1])
		local teleport = tile and tile:getItemById(gate[2])
		if teleport and teleport.setDestination then
			teleport:setDestination(Position(0, 0, 0))
		else
			logger.warn("[CurseSpreads] teleport {} not found at {}", gate[2], gate[1]:toString())
		end
	end
end

-- ------------------------------------------------------------------------------------------------- Quest Log

local function yesNo(flag)
	return flag and "yes" or "no"
end

--- The Quest Log text of mission 3 (D-CS17, our words).
function CS.questLog(player)
	local stage = CS.stage(player)
	if stage == CS.STAGE.MILOS then
		return "Daniel Steelsoul told you that the Curse of the Full Moon has reached Edron. Purple nightshade heals the people outside the town, but not those in it.\n\nAsk the mages of the Magic Academy of Edron for help. Milos, high up in the north-west tower, studies such things."
	elseif stage == CS.STAGE.NOTES then
		local lines = {
			"Parchment (gold): " .. yesNo(player:getItemCount(CS.ITEM.NOTE_GOLD) > 0),
			"Parchment (silver): " .. yesNo(player:getItemCount(CS.ITEM.NOTE_SILVER) > 0),
			"Parchment (shadow bite): " .. yesNo(player:getItemCount(CS.ITEM.NOTE_SHADOW) > 0),
			"Hastily scribbled note: " .. yesNo(player:getItemCount(CS.ITEM.NOTE_HASTY) > 0),
		}
		local text = "Milos thinks that a ley line under the town weakens the nightshade. His old notes tell how to make herbs stronger. They lie in bookcases of the central tower, three and four floors up, and in a box in the cellar of the south tower.\n\n" .. table.concat(lines, "\n")
		if hasAllNotes(player) then
			text = text .. "\n\nBring them to Milos."
		end
		return text
	elseif stage == CS.STAGE.BREW then
		local text = "Brew a cure with the alchemical devices in Sinclair's laboratory in the central tower: first the crimson nightshade blossoms, then silver dust, then gold dust and at last shadow bite berries.\n\nMine gold and silver nuggets in the Corym mines under the Venore swamps and grind them into dust at the wooden grinder two floors below Milos. Shadow bite grows in the caves under Edron: the lycanthrope cave and the earth elemental cave in the north.\n\n"
		if player:getItemCount(CS.ITEM.DISTILLATE) > 0 then
			text = text .. "You have the nightshade distillate."
		else
			-- each ingredient: added to the brew, held (nuggets count: the grinder makes them dust), or not yet
			local done = math.max(0, player:getStorageValue(CS.STORAGE.Distillate))
			local function state(added, ...)
				if added then
					return "added"
				end
				for _, id in ipairs({ ... }) do
					if player:getItemCount(id) > 0 then
						return "yes"
					end
				end
				return "no"
			end
			text = text .. table.concat({
				"Crimson nightshade blossoms: " .. state(done >= 1, CS.ITEM.CRIMSON),
				"Silver nuggets or dust: " .. state(done >= 2, CS.ITEM.SILVER_NUGGETS, CS.ITEM.SILVER_DUST),
				"Gold nuggets or dust: " .. state(done >= 3, CS.ITEM.GOLD_NUGGETS, CS.ITEM.GOLD_DUST),
				"Shadow bite berries: " .. state(false, CS.ITEM.BERRIES),
			}, "\n")
		end
		return text .. "\n\nBring the nightshade distillate to Daniel Steelsoul."
	elseif stage == CS.STAGE.YOEM then
		return "Daniel Steelsoul has the cure for Edron. But the curse has reached Cormaya too.\n\nTalk to Yoem in Cormaya."
	elseif stage == CS.STAGE.SANCTUM then
		return "Yoem thinks that the ground water spreads the curse. Investigate the tunnels in the east of Cormaya.\n\nA mystic flame deep down lets only those pass who solved the riddle of the Moonshadow Temple, under Grimvale.\n\nMoonshadow Temple: " .. (player:getStorageValue(CS.STORAGE.Ritual) == 1 and "solved" or "not yet")
	elseif stage == CS.STAGE.TAINTED then
		return "The clean water turns bad where it flows into the basin in the Last Sanctum.\n\nTell Yoem."
	elseif stage == CS.STAGE.ASK_MILOS then
		return "Yoem knows nothing about magic. Ask Milos at the Magic Academy of Edron."
	elseif stage == CS.STAGE.TOTEMS then
		local value = bits(player, "Totems")
		local lines = {}
		for i, name in ipairs(CS.TOTEM_NAMES) do
			lines[#lines + 1] = name .. ": " .. (CS.hasBit(value, 2 ^ (i - 1)) and "done" or "not yet")
		end
		local text = "Tainted statues at the start of three ley lines spoil Cormaya's water. Use the golden symbol of Suon on each of them:\n\n" .. table.concat(lines, "\n")
		if value == CS.ALL_TOTEMS then
			text = text .. "\n\nLook at the water in the Last Sanctum again."
		end
		return text
	elseif stage == CS.STAGE.CLEANSED then
		return "The water in the Last Sanctum stays clean now.\n\nTell Yoem."
	elseif stage == CS.STAGE.REPORT then
		return "Cormaya's water is clean again.\n\nTell Daniel Steelsoul in Edron."
	elseif stage == CS.STAGE.ALPHAS then
		local value = bits(player, "Alphas")
		local lines = {}
		for _, alpha in ipairs(CS.ALPHAS) do
			lines[#lines + 1] = alpha.log .. ": " .. yesNo(CS.hasBit(value, alpha.bit))
		end
		local text = "Kill the alpha leader of each kind of were-beast. Their portals are in the caves under Edron and in the Last Sanctum. Each one is fought alone, once every 20 hours.\n\n" .. table.concat(lines, "\n")
		if value == CS.ALL_ALPHAS then
			text = text .. "\n\nTell Daniel Steelsoul."
		end
		return text
	end
	return "Edron and Cormaya are safer now. Daniel Steelsoul gave you a foxtail amulet.\n\nThe death portals link the Last Sanctum with the lycanthrope cave under Edron."
end
