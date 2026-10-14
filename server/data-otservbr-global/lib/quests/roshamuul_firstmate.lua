-- LunarisOT (P0-G2, quest lane 1, 2026-10-14): Lower Roshamuul's The First Mate (truth sheet
-- deploy/quests/truth/roshamuul-quest.md, "The First Mate"; TibiaWiki's spoiler, TibiaWiki BR). Eleven messages in
-- bottles float off the shores of Lower Roshamuul and Guzzlemaw Valley; a fishing rod on one fishes its letter out now
-- and then (it stays for others). All eleven: a pick on the mossy ground between three stones east of Guzzlemaw Valley
-- (33677,32511,7) opens the way down into the first mate's cave (BR: only after all eleven, with a pick). There, Han's
-- chained skeleton, used: the achievement Nevermending Story and his two pages (TibiaWiki's spoiler has their text). The
-- hooks: scripts/actions/other/fishing.lua (the rod on a bottle) and scripts/lib/register_actions.lua (onUsePick); the
-- skeleton is scripts/quests/roshamuul_quest/actions_firstmate.lua's; the eight bottles our map lacks are placed at
-- startup (lib/quests/roshamuul.lua, RS.UPPER_OBJECTS); the cave is world/custom/real-roshamuul.otbm's
-- (deploy/maps/roshamuul/rs_maps.php; owner D-RS4).
-- Ours, no source giving them: a catch's chance (one in three), the bottles' exact squares (the open water nearest to
-- TibiaWiki BR's marks; our map had three of them), all eleven floating at once (TibiaWiki: one after each server save),
-- the cave's shape (after TibiaWiki BR's screenshot) and its ladder out, the pages given once, the Quest Log's texts.
local RS = Roshamuul
RS.FirstMate = RS.FirstMate or {}
local F = RS.FirstMate
local K = Storage.Quest.U10_30.RoshamuulQuest

F.BOTTLE = 20168
F.FOUND, F.ALL, F.HAN = 1, 2, 3 -- FirstMate
F.CATCH = 33 -- out of 100 (ours)
-- the eleven bottles by square, clockwise from the south of the human camp (TibiaWiki's spoiler), each with its word
F.BOTTLES = {
	["33497,32567,7"] = { word = "Three", bit = 1 },
	["33490,32542,7"] = { word = "green", bit = 2 },
	["33493,32531,7"] = { word = "you", bit = 4 },
	["33498,32468,7"] = { word = "will", bit = 8 },
	["33519,32439,7"] = { word = "show", bit = 16 },
	["33729,32462,7"] = { word = "where", bit = 32 },
	["33699,32508,7"] = { word = "in", bit = 64 },
	["33685,32526,7"] = { word = "to", bit = 128 },
	["33676,32533,7"] = { word = "bedded", bit = 256 },
	["33616,32539,7"] = { word = "stones", bit = 512 },
	["33575,32564,7"] = { word = "dig.", bit = 1024 },
}
F.ALL_BOTTLES = 2047
F.LINES = {
	cast = "You cast your fishing rod to see if you can catch the bottle.",
	letter = "You find a letter inside the bottle. It says: '%s'",
	all = "You have found all messages in this puzzle, now you can piece together all the clues.",
}

-- the dig spot between the three stones, the cave below it (the arrival on the ladder up), Han's skeleton
F.DIG = Position(33677, 32511, 7)
F.CAVE_ARRIVAL = Position(33677, 32511, 8)
F.CAVE_BOX = { from = Position(33673, 32506, 8), to = Position(33686, 32514, 8) }
F.HAN_UID = 41220
-- his two pages: parchments with an action id each (41221, 41222), read as a text window that cannot be written (no
-- takeable paper of 15.11 is read-only: the writable ones would let a player write over his text)
F.PAGE = 9171
F.PAGE_AIDS = { 41221, 41222 }
F.PAGE_LOOKS = { "<page 1 of some scribblings>", "<page 2 of some scribblings>" }
F.PAGES = {
	"<page 1 of some scribblings>\n\nI do not how you found this place, obviously it was not me who told you. I will probably not be far away from where you found these pages. Just take a look around if nobody answers. Because I may just as well be dead already. I do not know why Marv has left me a piece of paper and a quill, that bastard. When we landed on this island, there were barely 20 of us. Marv as our captain ordered us to scout the place. It didn't go well. Not far from our landing point we spotted creatures with bigger teeth than our heads and large feet. Without any eyes they just smelled us. They attacked as soon as we layed eyes on them. A dozen other sailors died on the first day, like flies. We were about to retreat, go back home, get backup - but Marv kept on pushing. He ordered us... <illegible part> commanded us to breach that large wall. That wretched wall. He wanted to get deeper into the island. He wanted us to make it fall.\n\nI always suspected he found something, he knew something. He was hiding something from us and now I know. He showed me, and then he left me here to rot. Never to spill his secret. There's just enough ink left to... <the next part is unreadable> So I will just write about what may be most important to you. There are creatures on this island which are so wretched and evil that they carry death itself. And somehow he managed to hunt one down or maybe it has surrendered to him willingly. Whatever the case, he got his hands on something nobody should ever have.\n\nBut I need to tell the whole story to make whoever reads this understand. In some gods-forsaken harbour, Marv came by a broken ring. He won a gamble and the other guy didn't want to pay. He talked about how he found this in another dimension or something. About how it was an extremely mighty ring but that broke and that a creature was carrying it. Whatever fantasies that man had, Marv killed him and all he got was that stupid piece of metal. This tainted place was a perfect match for our captain, I can tell.\n\n<there seems to be another page which continues the scribblings>",
	"<page 2 of some scribblings>\n\nOn this dark corner of the world, Marv found a way to actually mend the ring. Whatever Marv did to wrestle this... thing from the abominations on this island, he would never be the same again. It was a simple string of a dark shade, not very large and unnaturally smooth. It looked like it was a shiny piece of metal, yet did not seem to reflect a thing, not even Fafna and Suon's healing gaze. When he picket up that piece of rope it suddenly got a life of its own. It wrapped itself around his arm, while he was still wearing that cursed ring. At first he was shocked but that feeling lifted soon, as he began to fantasise about strength, speed and power. He babbled about seeing things and hearing unspeakable sounds. I do not know if it was still our captain or just something else. Then he seemed to struggle in pain, he screamed and winded himself. We did not dare approach him. After some time he seemed to stop doing anything at all, no more moving, no more talking, not even a single breath. And then he just got up. Removed some dust from his coat and walked away, with a laugh on his lips and a pat on my shoulder.\n\nI am sure it is connected to the ring as he showed me the piece of string briefly afterwards. It did nothing at all to me and I was quick to return it, not wanting to have anything to do with that for it surely meant bad fortune for us all. And it did. Maybe even touching it was my demise. I do not know, nor do I care anymore. All I have to do now is to warn whoever else walks the blood-soaked soils of this isle. The ring turned him into something far more treacherous than what we saw up until this point it seems. When we found out he does not intend to leave this island, the others raised a mutiny. I remained petrified by fear of his reaction, as I was one of the few who witnessed first hand what that ring had done to him. And I knew that no good would come of it anyway.\n\nIn the end he killed every soul opposing him. Except for me.\n\nNow here I lie. For he did only destroy my body and chained me to the very walls of this cave. He gave me quill and paper. Why? Maybe to write all of this down.\n\nHan, former First Mate of the S.S. Primordia\n\nPS.: I have some ink left and I have to say I am unsure of why he wants me to write this. I guess it's days since I saw daylight, only the small glimpse reaching into this cave from far above. If feels as my life is fading. But why did he made me write this down? As a warning? Probably not. Maybe he wanted to torture me <illegible> and he gave me barely enough ink to write it all down, why? <an unfinished sentence and then an abrupt fullstop> Maybe he wanted me to - now I know w... <illegible, the quill seems to run dry> THERE ARE OTHER RINGS! HE WANTS YOU TO- <the next letters were written without ink and by too weak a hand to recognise them>",
}

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function hasBit(value, bit)
	return math.floor(value / bit) % 2 == 1
end

function F.state(player)
	return math.max(0, player:getStorageValue(K.FirstMate))
end

function F.found(player)
	return math.max(0, player:getStorageValue(K.FirstMateBottles))
end

-- how many of the eleven were fished
function F.count(player)
	local found, n = F.found(player), 0
	for _, b in pairs(F.BOTTLES) do
		if hasBit(found, b.bit) then
			n = n + 1
		end
	end
	return n
end

-- the rod on a bottle (scripts/actions/other/fishing.lua): "letter" (the word read), "missed", or false (not one of the
-- eleven)
function F.fish(player, bottle, toPosition)
	local b = bottle and bottle:getId() == F.BOTTLE and F.BOTTLES[key(toPosition or bottle:getPosition())]
	if not b then
		return false
	end
	toPosition:sendMagicEffect(CONST_ME_LOSEENERGY)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, F.LINES.cast)
	if math.random(100) > F.CATCH then
		return "missed"
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(F.LINES.letter, b.word))
	local found = F.found(player)
	if not hasBit(found, b.bit) then
		found = found + b.bit
		player:setStorageValue(K.FirstMateBottles, found)
		RS.startLower(player)
		if F.state(player) < F.FOUND then
			player:setStorageValue(K.FirstMate, F.FOUND)
		end
		if found == F.ALL_BOTTLES and F.state(player) < F.ALL then
			player:setStorageValue(K.FirstMate, F.ALL)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, F.LINES.all)
		end
	end
	return "letter"
end

-- a pick on the dig spot (scripts/lib/register_actions.lua, onUsePick): with all eleven found, down into the cave
-- (true); anything else: false (the pick's usual answer)
function F.dig(player, toPosition)
	if not toPosition or toPosition ~= F.DIG or F.state(player) < F.ALL then
		return false
	end
	if not player:teleportTo(F.CAVE_ARRIVAL) then
		return false
	end
	toPosition:sendMagicEffect(CONST_ME_POFF)
	F.CAVE_ARRIVAL:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

-- Han's skeleton used: Nevermending Story and his two pages, once ("given"); afterwards, or for a player who never found
-- the eleven (a gamemaster's visit), the skeleton's emptiness ("empty"); "room" without room for the pages
function F.han(player, skeleton)
	if F.state(player) ~= F.ALL then
		QuestChest.empty(player, skeleton:getId())
		return "empty"
	end
	if not RS.room(player, F.PAGE, 2) then
		QuestChest.noRoom(player, "two pages of scribblings")
		return "room"
	end
	local pages = {}
	for i, aid in ipairs(F.PAGE_AIDS) do
		local page = player:addItem(F.PAGE, 1, false)
		if page then
			page:setActionId(aid)
			page:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, F.PAGE_LOOKS[i])
			pages[#pages + 1] = page
		end
	end
	if #pages < #F.PAGE_AIDS then
		-- one page did not fit after all: none given, the skeleton keeps them
		for _, page in ipairs(pages) do
			page:remove()
		end
		QuestChest.noRoom(player, "two pages of scribblings")
		return "room"
	end
	player:setStorageValue(K.FirstMate, F.HAN)
	player:addAchievement("Nevermending Story")
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found two pages of scribblings.")
	return "given"
end

-- one of his pages used: its text, to read only (false: not one of them)
function F.readPage(player, page)
	for i, aid in ipairs(F.PAGE_AIDS) do
		if page:getActionId() == aid then
			player:showTextDialog(page:getId(), F.PAGES[i], false)
			return true
		end
	end
	return false
end

-- The Quest Log's text (ours: no source records it; catalog 061_roshamuul_lower.lua)
function F.questLog(player)
	local state = F.state(player)
	if state >= F.HAN then
		return "In a cave below three stones on mossy ground you found the remains of Han, the first mate of the S.S. Primordia, and his last pages."
	end
	if state == F.ALL then
		return "You have found all eleven messages in bottles. Piece together their clues."
	end
	return string.format("Messages in bottles float along the shores of Roshamuul. Fish them out with a fishing rod. Found: %d/11.", F.count(player))
end
