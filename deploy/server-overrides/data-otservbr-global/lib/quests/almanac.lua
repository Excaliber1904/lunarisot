-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, the flagship exclusive quest (Track B). The design, approved
-- by the owner: deploy/quests/almanac-of-the-dark-orders.md (decisions D-AL); the crypt as mapped: world/custom/
-- lunaris-hall-of-phases.otbm and deploy/quests/almanac-map-notes.md. Built by the C3 chat. Every NPC line, book,
-- message and Quest Log text here is ours (no source has them; D-AL20: the voice approved by the owner).
-- This file: ids, positions, texts, the state, the Quest Log, the quest items, the NPC talks and the altar. The Hall of
-- Phases (the moon's road, the wings, the doors, the lectern): almanac_hall.lua; the binding circle and Antirra
-- Grayhound: almanac_fight.lua (both extend `Almanac`).
-- Scripts: data-otservbr-global/scripts/quests/almanac/; tests: deploy/tests/al*.lua.
Almanac = {}
local A = Almanac
local AS = Storage.LunarisOT.Almanac
local AF = AncientFeud

A.STORAGE = AS
A.KV_SCOPE = "lunaris-almanac"

-- the stage (Storage.LunarisOT.Almanac.Questline, design 3.1)
A.STAGE = {
	ASHES = 1, -- Domizian: search the ashes of the bone shrine
	PAGE = 2, -- the scorched page found: bring it to Suhayla
	SEARCH = 3, -- Suhayla's reading: the two libraries and the two hills
	CHART = 4, -- Suhayla's reveal: Antaly's chart, the seal of the Hall of Phases
	ROAD = 5, -- the moon's road walked: the seal of the inner hall is open
	ECHO = 6, -- the lectern: the almanac in its chains, Antirra's echo; tell Domizian
	HELIODOR = 7, -- Domizian: tell Heliodor
	ALTAR = 8, -- Heliodor: the werelions' words at the altar
	BINDING = 9, -- the ring is blessed: face Antirra in the binding circle
	DESTROYED = 10, -- Antirra destroyed: take her almanac to Suhayla
	COPY = 11, -- Suhayla's fair copy: Domizian may have news
	DONE = 12, -- Domizian's epilogue
}

A.LEVEL = 130 -- to start (Domizian)
A.BOSS_LEVEL = 200 -- the binding circle (BossLever's own check)

-- action ids 41100-41149 (design 7.4; map notes 5). 41103 and 41134-41149 stay spare.
A.AID = {
	SHRINE = 41100, SCROLL = 41101, BOOKCASE = 41102, FIRES = 41104, GATE = 41105, MOONLIGHT_DOWN = 41106,
	STATUE = 41107, MIRROR = 41108, SEAL = 41109, LECTERN = 41110, LEVER = 41111, ONE_WAY = 41112, DOOR = 41113,
	HALL_EXIT = 41114, CIRCLE_MIRROR_FIRST = 41115, CIRCLE_MIRROR_LAST = 41118, KENNEL = 41119,
	PAGE = 41120, KEY = 41121, SLIP = 41122, PIECE = 41123, CHART = 41124, DARK_ALMANAC = 41125, MOON_ALMANAC = 41126,
	RELIEF = 41127, SLIT = 41128, TELESCOPE = 41129, MOONLIGHT_UP = 41130, WAY_OUT = 41131, CIRCLE_OUT = 41132,
	WING_BACK = 41133,
	FIRST = 41100, LAST = 41133, -- the guards keep every map object of the quest in place
	ITEMS_FIRST = 41120, ITEMS_LAST = 41126, -- the quest items players carry (never guarded)
}

A.ITEM = {
	LION_RING = 34080, -- An Ancient Feud's ring (AncientFeud.ITEM.RING)
	TELESCOPE = 750, -- huge telescope
	MIRROR_BACKSLASH = 2453, -- standing mirror, the "\" setting (map notes 5)
	MIRROR_SLASH = 2454, -- standing mirror, the "/" setting
	SEAL_CLOSED = 9567, SEAL_OPEN = 9568, -- quest door (the wings' seals and the Door of Phases)
	STATUE_BASE = 43496, STATUE_TOP = 43495, -- moon phase statue (one picture over two floors)
	RELIEF = 543, -- ornamented floor (the four reliefs)
	MAGIC_FIELD = 21463, -- every way in and out (not a teleport: a step-in script by action id)
	MOSAIC_MOON = { 34001, 34003 }, -- the moon half of the Lion Sanctum's mosaic (the binding circle's centre too)
	BASINS = { 19092, 19093, 19094, 19095 }, -- blazing altar basin (2x2: north-west, north-east, south-west, south-east)
	SCROLL = 639, BOOKCASE = 6367, -- Antaly's scroll and Antirra's bookcase on the real map
}

-- the quest items (design section 6): existing objects with our name, look text and action id; no Market entry, no
-- NPC buyer. `text` is shown when the item is used (books and papers), never set as the item's text (look stays short).
A.ITEMS = {
	page = { id = 28461, aid = 41120, article = "a", name = "scorched page", description = "Its edges are blackened. Small star-signs run across it, painted over with crude runes." },
	key = { id = 2820, aid = 41121, article = "a", name = "star key", description = "Rows of small signs, each with its meaning written beside it in a careful hand." },
	slip = { id = 639, aid = 41122, article = "a", name = "slip of parchment", description = "A narrow slip, covered in small star-signs." },
	piece = { id = 24946, aid = 41123, article = "a", name = "torn piece of a chart", description = "Painted over with crude runes. Beneath the paint you see rows of tiny moons." },
	-- (an item's article attribute cannot be empty, the engine drops it and the base's "an" shows: "Antaly's" is the
	-- article, so the look reads "You see Antaly's chart.")
	chart = { id = 22705, aid = 41124, article = "Antaly's", name = "chart", description = "Two torn pieces joined by a careful hand. Four moons are drawn around its edge." },
	darkAlmanac = { id = 28702, aid = 41125, article = "the", name = "almanac of the Dark Orders", description = "Bound in grey leather and cold iron. The pages feel like frost." },
	moonAlmanac = { id = 23985, aid = 41126, article = "an", name = "almanac of the moon", description = "A fair copy by Suhayla of Darashia, without the pages that were burnt." },
}
A.ITEM_BY_AID = {}
for key, def in pairs(A.ITEMS) do
	def.key = key
	A.ITEM_BY_AID[def.aid] = def
end

-- the texts of the quest items (design 5.1-5.7)
A.TEXT = {
	page = "(The page is scorched at the edges. Rows of small signs cover it: circles, half circles, crescents and stars. At the head of the page, in plain letters, what the fire left of a title:)\n\n...of Living Organisms, by the Dark Priestess Antirra Grayhound\n\n(Over the signs someone has painted crude runes in a reddish-brown paint. In the margin, in a smaller and newer hand, more signs have been added.)",
	key = "A Key to the Star-Writing of Old Drefia\nby Suhayla of Darashia, for young eyes and old patience\n\nA circle: the full moon.\nA circle, its right half dark: the waning moon.\nA black circle: the new moon.\nA circle, its left half dark: the waxing moon.\nA star above a moon: a house.\nA star below a moon: an ascendant.\nA crescent under a crossed star: the hour of binding.\n\nHold this key against anything written in these signs, and you will at least know what you are looking at.",
	slip = "(Small star-signs fill the slip. Held against Suhayla's key, they read:)\n\nCut for the pack, to be copied.\nThe rest to the Hall of Phases, to be bound anew.\n\n- A. G.",
	slipUnread = "(Small star-signs fill the slip. You cannot read them.)",
	chart = "Houses, Ascendants, Phases of the Moon in the different Dark Orders\n(joined from two torn pieces; the gaps drawn in by Suhayla of Darashia)\n\nAround the edge, four moons, in this order:\nthe full moon - the waning moon - the new moon - the waxing moon.\n\nIn the margin, in Suhayla's hand:\n\"This is the order of the moon's road. A seal of the Dark Orders opens for nothing else. - S.\"",
	darkAlmanac = "(The writing seems to crawl away from your eyes. Here and there a line holds still long enough to be read:)\n\n...the third night of the waning: the hyaena forgets its name in the second hour after midnight...\n\n...of the lions of the desert: their will does not sleep, even at the dark of the moon. Leave them. For now...\n\n...the light of four faces upon one circle, and the beast belongs to the circle...",
	moonAlmanac = "An Almanac of the Moon\nafter the Dark Orders of Drefia,\ncopied fairly by Suhayla of Darashia\n\nThe moon walks a road of four stones: full, waning, new and waxing. She stands on each for some nights, and no two months are quite alike.\n\nShe is fullest from the twelfth to the fifteenth day of each month. On those nights the cursed of the land change, and some of them do not change back.\n\nThe Dark Orders believed that a cursed beast forgets it was a man at a certain hour of each night, and they wrote those hours down. I have burnt those pages. The hours are not lost; they are simply nobody's business.\n\nWhat remains are the tables of the moon, as honest as any I have made, and three pieces of advice:\nLook up more often.\nDo not trust a book that is colder than the room.\nIf a dead woman signs her name, she is not finished.\n\n- S.",
	moonFull = "The tables say: the moon is full now, until the fifteenth.",
	moonNext = "The tables say: the next full moon begins on the twelfth.",
}
-- the torn pieces carry their hill (a custom attribute; the Quest Log reads the flag, the drop the pieces held)
A.PIECE_ATTRIBUTE = "almanac-hill"

-- the map objects that get a name and a look text at startup (design 5.8; the reliefs by phase, map notes 5)
A.LOOK = {
	basin = "The fire burns low and steady. A moon is scratched into the rim of the basin.",
	statue = "Its rings turn so slowly that you only notice they have moved when you look away.",
	relief = {
		full = "It shows the full moon.",
		waning = "It shows the waning moon.",
		new = "It shows the new moon. It is barely visible in the dark.",
		waxing = "It shows the waxing moon.",
	},
	slit = "A narrow slit. Moonlight could pass through it. You could not.",
	mirror = "It turns on an iron pin.",
	seal = "A door of black granite with four moons carved around a fifth. The fifth is a hole.",
	lectern = "A heavy lectern of black granite. Pale light gathers around it.",
	circle = "Lines of silver run through the stone and gather at its centre.",
	circleMirror = "Moonlight pours out of it.",
	circleMirrorClouded = "Its glass is clouded, as if by breath.",
	gate = "Five worn stones before a wall of black granite. Four moons are carved above them.",
}

-- every server message (design sections 3 and 5.9); Antirra's own lines are in almanac_fight.lua
A.MSG = {
	ASHES_PAGE = "You sift through the cold ashes of the bone shrine. Beneath the soot lies a page, scorched at the edges.",
	ASHES_NOTHING = "You find nothing in the ashes but splinters of bone.",
	SCROLL_SLIP = "You hold the star key against the scroll. The signs along its edge match the key, but the chart itself is gone: someone has cut it out with a fine blade. Tucked into the binding is a slip of parchment.",
	SCROLL_AGAIN = "The chart has been cut out of this scroll.",
	BOOKCASE_FOUND = "Among the dusty volumes you find a binding with star-signs on its spine: 'Phases of the Moon and Their Influences on Living Organisms'. Its pages have been cut out, not long ago.",
	BOOKCASE_AGAIN = "Antirra's treatise is an empty binding.",
	SHAMAN_PIECE = "Clutched in the shaman's paw you find a torn piece of a chart, painted over with runes.",
	FIRES_CHART = "You hold Antaly's chart up between the four fires. One after another they flare - north, east, south, west - and the floor between them gives way to light.",
	FIRES_PLAIN = "The fire burns with an ordinary, unhelpful light.",
	FIRES_REMEMBER = "The four fires lean towards you, as if they remembered your chart.",
	MOONLIGHT_DOWN = "The moonlight carries you down to the Gate of Phases.",
	MOONLIGHT_UP = "The moonlight carries you back up to the vestibule.",
	WAY_OUT = "The pale light carries you back to the four fires of Drefia.",
	LECTERN_FROST = "As you reach for the almanac, the moonlight around it hardens like frost. You cannot touch it.",
	LECTERN_TAKE = "The frost is gone. You take the almanac of the Dark Orders.",
	ALTAR_BLESSED = "The sun of the mosaic begins to glow. Warmth flows into your lion ring.",
	ALTAR_NO_RING = "Nothing happens. Perhaps the ring Domizian gave you should be on your finger.",
	RING_DESCRIPTION = "It is warm to the touch, as if it held a little of the sun.",
	-- the beta (D-AL32; ours, plain words)
	BETA_CLOSED = "During the beta this part of the Hall of Phases is open only to invited testers.",
}

-- every NPC line of the quest (design section 4). Messages of one answer are separate entries (CipSoft's " ...").
A.LINES = {
	suhayla = {
		greet = "Daraman's blessings, |PLAYERNAME|. Catch your breath; the stairs are the price of the view. Have you come for the {stars}, or for an old woman's {advice}?",
		greetPage = "Daraman's blessings, |PLAYERNAME|. You smell of smoke and old ink. Domizian sent you, didn't he? Show me that {page}.",
		farewell = "May your nights be clear, |PLAYERNAME|.",
		walkaway = "Gone, like a shooting star. They never say goodbye either.",
		almanac = "Every stargazer keeps an almanac: the courses of the moon and the suns, written down night after night, so that those who come after need not climb these stairs.",
		domizianBefore = "The scholar by the harbour? Polite, learned, and awake at the strangest hours. On nights of the full moon his lamp burns until dawn. I have never asked him why. A woman who spends her nights on a roof should not ask others about their sleep.",
		domizianAfter = "He sent you? Then he trusts you. He trusts very few people, and he is right to.",
		antirra = "Antirra Grayhound, Dark Priestess of the House of Howls. She wrote a book about the moon and the living, and then she stopped being one of them.",
		antaly = "Antaly of Drefia made the tidiest charts I have ever seen, and I have seen my own.",
		howls = "One of the Dark Orders of Drefia. The House of Howls studied the living: blood, bone and beast. An unpleasant house. I am glad it fell down.",
		noTask = "Unless you can carry the moon up these stairs, I have no task for you.",
		ashes = "Domizian's errand? Then go and search those ashes. I will be here. I am always here; that is the advantage of old knees and a long staircase.",
		noPage = "Bring me the page first. My eyes are old, but they cannot read what is not here.",
		search = "Antirra's treatise and Antaly's chart are in the libraries below Drefia: with the star books north of the great library, and in a small library walled up beside the hall of the five altars, one floor further down. Dig down to it from the floor above, where the stones lie loose. Carry my {star key} when you look at them, and take a shovel and a rope. And bring me whatever the shamans on the Wyrm Hills carry at night.",
		starKey = "My key to the star-writing of old Drefia. Carry it, and you will know the signs when you see them, even if you cannot read them as I do.",
		lostKey = "Lost it already? Here. I drew a second one while you were climbing; I know adventurers.",
		missingAll = "You bring me neither the slip nor the pieces. The libraries and the hills are waiting.",
		missingTreatise = "And Antirra's treatise? Look at its binding before you tell me it is empty.",
		missingSlip = "I see the pieces, but not the slip from Antaly's scroll.",
		missingPieces = "I see the slip, but not both pieces of the chart.",
		chart = "Carry Antaly's chart to the four fires south of the star books and hold it up between them. And mind what waits beyond them.",
		road = "So the seal opened for you. Then go and see what she keeps behind it.",
		lostChart = "Lost? I made a copy, of course. I make copies of everything; it is a habit of old women and good archivists.",
		afterRoad = "Domizian will know what to do about her moonlight, or whom to ask. I only know how to read it.",
		inboxFull = "Your hands are too full for an old woman's gifts. Make some room, child, and ask me again.",
		noAlmanac = "Bring me her almanac, child. I want to see what kept a dead woman busy for so long.",
		done = "Keep my copy well. And if anyone offers to buy the other one from you, tell them it burnt. It did.",
		reading = {
			"Let me see that page. Hm. Scorched, and older than both of us together. This is not the shamans' scrawl, child: it is star-writing, the old notation of Drefia's astrologers. ...",
			"Here, at the head of the page, what the fire left of a title: '...of Living Organisms', by the Dark Priestess Antirra Grayhound. That is 'Phases of the Moon and Their Influences on Living Organisms', a treatise of the House of Howls. The old catalogues say it stood in Drefia's libraries. ...",
			"The page counts the nights of the moon and marks, for each night, the hour when 'the man sleeps and the beast is masterless'. And in the margin someone has added signs from another work: houses, ascendants, phases. That is Antaly of Drefia's comparative chart; nobody else was ever that tidy. ...",
			"Someone is joining the two into one book: an almanac of the nights on which a cursed beast can be bound. And this ink in the margin, child, is not old. By the standards of a library it is barely dry. ...",
			"Find the rest. Antaly's chart lay with the star books north of Drefia's great library, and Antirra's treatise in a small library walled up beside the hall of the five altars, one floor below, if the catalogues are right. Dig down to it from above, where the stones lie loose, and take a rope; the dead bury their libraries too. ...",
			"And the shamans: I see them from up here through my telescope, on the two Wyrm Hills north of the city, every night - one on each hill, as still as sentries. Whatever they copied their signs from, they carry it still. Take my {star key}, carry it when you look at their books, and do not lose it.",
		},
		reveal = {
			"The slip and both pieces. Give them here. ... Yes. The pieces fit, and the gaps are only rows of moons; I can draw those in my sleep. This is Antaly's chart again, or most of it. ...",
			"And the slip: 'Cut for the pack, to be copied. The rest to the Hall of Phases, to be bound anew. A. G.' Antirra Grayhound signed her treatise just so. And it is the same hand as the new ink in the margin of your page. ...",
			"Either the Dark Priestess had a very patient copyist, or she is not as dead as a woman of her age ought to be. I know which I believe, and so do you. ...",
			"Look at the chart's edge: four moons, full, waning, new and waxing. That is a key, not a decoration. South of the star books, where you found Antaly's scroll, four fires burn around an empty floor; the old catalogues call that room the seal of the Hall of Phases. Hold the chart up between the fires.",
		},
		lastReading = {
			"So this is the almanac of the Dark Orders. Heavier than it looks, and colder. Let me read. ...",
			"Tables of the moon, night after night, as good as any I have made. And between them the rites: the words, the signs, the hour of binding for every night of the year. This is not knowledge, child. It is a leash. ...",
			"<tears out page after page and holds each to the candle flame> There. The rites are ash, and the stars will not miss them. The tables I have copied fairly into a book of my own. Take it; it belongs to the one who brought it out of the dark. ...",
			"The rest I will lock away, where no living hand will find it and no dead one will want it. ...",
			"Open it whenever you like; it will tell you when the moon is full, and when she will be full again. Keep it where you can see it from your bed. And look up more often. Now go and tell Domizian; I suspect he has news of his own.",
		},
	},
	antaly = {
		greet = "A visitor! And a living one, by the smell. Come in, come in. Mind the dust; some of it was the last visitor.",
		farewell = "Go, then. And take your heartbeat with you; it echoes terribly in here.",
		walkaway = "Leaving without a word. The living have no manners. The dead have nothing else.",
		antirra = {
			"Antirra Grayhound. She asked me for my {chart} very politely, the way a cat asks a mouse for a moment of its time. Then she bound my shade to her hall, so that the chart's author would always be at hand. She is very thorough. ...",
			"Dead? Antirra? She became a lich before the {djinns} buried the city. The dead are patient, and she has an {almanac}'s worth of nights.",
		},
		gate = "The Gate of Phases is in the hall below. Step into the moonlight beside me and it will take you down. Stand on the gate's stones with your friends, and it will give you a wing of the hall to yourselves.",
		gateKnown = "The gate knows you now; you have walked the moon's road. The door beside it will open for you and spare you the walk.",
		mission = "Mission? I am a shade, not a quartermaster. But if you wish to reach Antirra's inner hall, the gate will send you along the moon's {road}. Try not to fall over anything sacred.",
		afterRoad = "You have seen the inner hall, then. And her. Only sunlight breaks a ward of moonlight; the lions of the desert are said to keep some in their blood.",
		lions = "The lions, yes. Go on. I am not going anywhere.",
		sunlight = "Is that sunlight in your ring? Then go and use it. The binding circle is behind the inner hall. Bring friends; she does.",
		destroyed = {
			"She is gone? For tonight, at least. The dead are patient, and she will try again tomorrow. ...",
			"But tonight the hall is quiet, and that is your doing. Come back whenever you wish to destroy her again. I find that I enjoy it.",
		},
	},
	domizian = {
		offer = {
			"You helped Darashia once, and my pride too, though my king would not put it that way. I have no right to ask you for more. And yet. ...",
			"The pact is broken, the shrine is ash. But I do not sleep well. The undead do not give talismans for nothing, and liches do not visit hyaenas for the conversation. Something was paid for, and I would like to know what. ...",
			"Fire is good at bones. It is not so good at ink. Would you search the ashes of the bone shrine in the Hyaena Lairs for anything that survived the fire?",
		},
		yes = "Thank you. If you find anything written, do not bring it to me: I can read the hearts of lions, not the script of the dead. Take it to {Suhayla}, the old stargazer at the top of the caliph's palace. She reads older things than I do, and she is older than most of them.",
		no = "I understand. Some fires are better left cold.",
		tooWeak = "You have the heart for this, but not yet the strength. The dead of Drefia are less forgiving than I am. Come back when you are stronger.",
		suhayla = "The old stargazer at the top of the palace. She has looked at the sky so long that I believe the sky has started to look back. She knows I do not sleep on nights of the full moon. She has never asked why. I like her very much.",
		ashes = "Search the ashes of the bone shrine in the Hyaena Lairs, and take whatever you find to Suhayla at the top of the caliph's palace.",
		suhaylaStep = "Suhayla is the one to help you now. I am only a scholar of lions.",
		warning = {
			"A lich who binds cursed beasts by the moon, and an almanac that tells her when. I feared something like this when I first saw the shamans' runes, but I hoped to be wrong. ...",
			"Listen. We werelions control the curse because our will holds on every night of the moon. But a will can be tired. If her almanac can bind a werehyaena on the right night, who says it cannot bind one of us on a worse one? ...",
			"A moon's work is broken by a sun's light. My pride keeps the sun in its sanctum, and only my king can wake it. He will not do it for me; I am still the impudent exile. But he might do it for you, if you tell him what you have seen. ...",
			"Go to Heliodor in the lower sanctum. And tell him... tell him I was right twice. No. Do not tell him that. Tell him the truth, and let him count for himself.",
		},
		toKing = "Go to my king in the lower sanctum and tell him about the almanac. Your ring will take you down.",
		sunInRing = "The sun is in your ring now. Go, and end what she began.",
		toSuhayla = "Take her book to Suhayla. She will know what to keep and what to burn.",
		epilogue = {
			"You are back, and Darashia's nights are quieter. I heard the hyaenas last night: only hyaenas, laughing at nothing. It was the most beautiful sound. ...",
			"And there is news. A messenger came from the sanctum, a white lioness who would not give her name. My king thanks the human who carried my warning to him. ...",
			"And he asks whether I still wear my mane short, in the fashion of the city. My king does not ask idle questions.",
		},
		mane = "My king asked about my mane. I have not cut it since.",
	},
	heliodor = {
		almanac = {
			"You again, human. The pride does not forget a face that brought it the truth. So the priestess of the dead has an almanac of the moon, and in it the hour when every cursed beast forgets itself. ...",
			"We werelions do not sleep through the moon. Our will holds; that is the Gift. But I have lived long enough to know that every will can be tired, and every king can be wrong. ...",
			"Domizian warned me of Drefia's dead, and I called it impudence. Now he warns me again, through you. A king may be wrong once. Twice is a habit, and I do not keep habits I dislike. ...",
			"Go up to the altar of the sun and the moon. Wear the ring Domizian gave you, stand before the altar and speak our words. If the pride accepts you, the sun will answer.",
		},
		altar = "Wear the ring, stand before the altar of the sun and the moon above, and speak our words: 'The sun guides our hearts. The moon guards our dreams.'",
		go = "Then go, and end what that priestess began. A werelion would come with you, if a werelion were permitted to care about humans.",
		domizian = "I have sent word to him. Whether he understands it is his own affair.",
	},
	-- optional lines for the curious (design 4.5, D-AL21)
	rhargu = {
		before = "Grr. The dead one came back. After the fire. Sniffed the ashes. Took nothing. Left angry. Good.",
		after = "Grr. The cold one is quiet now. My shamans sleep without dreams. Bring food next time.",
	},
	skull = "The lich? Her voice was like frost on a grave. She asked the hyaena about the moon. Always the moon.",
	omrabas = {
		antirra = "Antirra? That Grayhound woman from the House of Howls? She borrowed my copy of 'The Nature of the Undead' three hundred years ago and never gave it back! If you see her, tell her Omrabas wants his book. With interest.",
		almanac = "An almanac? Bah. The Howlers were forever counting the moon. I count bones. Bones do not wax.",
	},
	shalmar = "My teacher. She taught me to read the stars, and she has never quite forgiven me for using it to teach spells.",
	kazzan = "Suhayla read the heavens for my father and for me. Now she reads them for herself, in the rooms at the top of my palace, and I am wise enough to let her.",
}

-- ------------------------------------------------------------------------------------------------- positions

local function P(x, y, z)
	return Position(x, y, z)
end

A.POS = {
	domizian = P(33262, 32463, 6),
	suhayla = P(33221, 32400, 5), -- the study at the top of the caliph's palace (design 7.1)
	telescope = P(33223, 32396, 5), -- by the railing of her gallery (created at startup)
	scroll = P(33019, 32352, 10), -- Antaly's scroll in the star study (canon text)
	bookcase = P(32992, 32443, 11), -- the first bookcase of Omrabas' old library
	-- the four fires of the ritual room (z10), in the moon's order around the chart: north, east, south, west
	fires = {
		{ from = P(33022, 32358, 10), to = P(33023, 32359, 10) },
		{ from = P(33027, 32363, 10), to = P(33028, 32364, 10) },
		{ from = P(33022, 32368, 10), to = P(33023, 32369, 10) },
		{ from = P(33017, 32363, 10), to = P(33018, 32364, 10) },
	},
	ritualRoom = P(33022, 32363, 10), -- the floor between the four fires: where the way out of the crypt arrives
	-- the crypt (world/custom/lunaris-hall-of-phases.otbm, site G11; map notes 4-6)
	crypt = { from = P(33000, 33032, 11), to = P(33159, 33191, 12) },
	vestibule = P(33018, 33057, 11), -- the arrival dais (from the four fires, and back up from the gate hall)
	moonlightDown = P(33024, 33048, 11), -- aid 41106
	gateHall = P(33093, 33109, 12), -- arrival from the vestibule's moonlight
	moonlightUp = P(33091, 33109, 12), -- aid 41130
	wayOut = P(33018, 33059, 11), -- aid 41131
	gate = P(33098, 33098, 12), -- the Gate of Phases (aid 41105 on its middle stone)
	gateStones = { P(33096, 33099, 12), P(33097, 33099, 12), P(33098, 33099, 12), P(33099, 33099, 12), P(33100, 33099, 12) },
	gateHallBack = P(33098, 33108, 12), -- after the binding circle, a wing's way back, a wing's time out
	door = P(33089, 33105, 12), -- the Door of Phases (aid 41113, in the gate hall's west wall)
	innerHall = P(33081, 33111, 12), -- arrival from a wing's one-way moonlight
	hallExit = P(33088, 33112, 12), -- aid 41114, to the gate hall
	lectern = P(33081, 33100, 12), -- aid 41110 (sacrificial stone 3522 and large book 11440)
	lever = P(33074, 33110, 12), -- aid 41111
	leverSquares = { P(33075, 33110, 12), P(33076, 33110, 12), P(33077, 33110, 12), P(33078, 33110, 12), P(33079, 33110, 12) },
	-- the binding circle (BossLever's room)
	circle = { from = P(33046, 33098, 12), to = P(33062, 33114, 12) },
	boss = P(33054, 33106, 12),
	teamSquares = { P(33052, 33111, 12), P(33053, 33111, 12), P(33054, 33111, 12), P(33055, 33111, 12), P(33056, 33111, 12) },
	kennels = { P(33049, 33101, 12), P(33059, 33101, 12), P(33049, 33111, 12), P(33059, 33111, 12) },
	circleOut = P(33054, 33114, 12), -- aid 41132
	-- the four wall mirrors of the circle (aids 41115-41118): north wall x2, west wall x2
	circleMirrors = { P(33050, 33097, 12), P(33058, 33097, 12), P(33045, 33102, 12), P(33045, 33110, 12) },
	-- the three wings (design 3.8, map notes 4): their origins (wing square 0,0) on z12
	wings = { P(33014, 33150, 12), P(33047, 33150, 12), P(33080, 33150, 12) },
	altar = AF and AF.POS.altar or P(33097, 32267, 11), -- the north-east mosaic square before the altar of the sun and the moon
	-- the whole mosaic (34000-34003: the sun on the west half, the moon on the east half): the werelions' words count on
	-- any of its four squares ("stand on the mosaic before the altar", the Quest Log)
	altarMosaic = { from = P(33096, 32267, 11), to = P(33097, 32268, 11) },
	circleCentre = { P(33054, 33105, 12), P(33054, 33106, 12) }, -- the moon mosaic at the boss's place
}

-- the moon's four faces, in the moon's order (the chambers and their reliefs)
A.PHASES = { "full", "waning", "new", "waxing" }

-- one wing, in wing squares (x east 0-20, y south 0-20 from its origin; design 3.8, map notes 5)
A.WING = {
	statue = { 3, 3 }, -- the moon phase statue's base (43496); its top (43495) on the floor above
	seal = { 0, 17 }, -- quest door 9567 (aid 41109)
	oneWay = { -3, 17 }, -- the passage's moonlight into the inner hall (aid 41112)
	wayBack = { 1, 9 }, -- the moonlight back to the gate hall (aid 41133)
	mirrors = { a = { 8, 3 }, b = { 8, 5 }, c = { 5, 5 }, d = { 13, 5 }, e = { 13, 8 }, f = { 15, 8 }, g = { 15, 13 }, h = { 17, 13 }, i = { 17, 15 }, j = { 6, 15 }, k = { 6, 17 }, l = { 13, 2 }, m = { 17, 2 } },
	reliefs = { full = { 6, 3 }, waning = { 13, 7 }, new = { 14, 15 }, waxing = { 3, 17 } },
	slits = { { 5, 10 }, { 15, 10 }, { 17, 10 }, { 10, 5 }, { 10, 15 } },
	-- where the gate puts a team (FULL, off every square a beam can cross)
	arrival = { { 2, 8 }, { 3, 8 }, { 4, 8 }, { 2, 7 }, { 3, 7 } },
	-- the start settings (design 3.8): every mirror on the wrong setting except a and i; the decoys c "\", l "/", m "\"
	start = { a = "\\", b = "/", c = "\\", d = "/", e = "/", f = "/", g = "/", h = "/", i = "/", j = "\\", k = "\\", l = "/", m = "\\" },
}
A.MIRROR_ID = { ["\\"] = 2453, ["/"] = 2454 }
A.MIRROR_SETTING = { [2453] = "\\", [2454] = "/" }

--- A wing square as a world position.
function A.wingPos(wing, square)
	local o = A.POS.wings[wing]
	return Position(o.x + square[1], o.y + square[2], o.z)
end

-- ------------------------------------------------------------------------------------------------- the state

function A.stage(player)
	return math.max(player:getStorageValue(AS.Questline), 0)
end

function A.setStage(player, stage)
	player:setStorageValue(AS.Questline, stage)
end

--- Flags that are not the Questline (Library, Hills, Seal, Ring): setting the stage again (the same value) refreshes
--- the quest tracker without a "questlog updated" message (as AncientFeud.refresh).
function A.refresh(player)
	local stage = A.stage(player)
	if stage > 0 then
		player:setStorageValue(AS.Questline, stage)
	end
end

function A.value(player, key)
	return math.max(player:getStorageValue(AS[key]), 0)
end

function A.hasBit(value, bit)
	return math.floor(math.max(0, value) / bit) % 2 == 1
end

--- Sets a bit of Library or Hills (and refreshes the Quest Log). Returns true when it was not set before.
function A.addBit(player, key, bit)
	local value = A.value(player, key)
	if A.hasBit(value, bit) then
		return false
	end
	player:setStorageValue(AS[key], value + bit)
	A.refresh(player)
	return true
end

function A.seal(player)
	return A.value(player, "Seal")
end

--- Raises Seal to `value` (never lowers it).
function A.setSeal(player, value)
	if A.seal(player) < value then
		player:setStorageValue(AS.Seal, value)
	end
end

--- Has the player been inside the crypt (the Moon Hunts entry, the four fires without the chart)?
function A.hasEntered(player)
	return A.seal(player) >= 1
end

--- An Ancient Feud done (Domizian's reward taken).
function A.feudDone(player)
	return AF ~= nil and AF.stage(player) >= AF.STAGE.DONE
end

function A.kv(player)
	return player:kv():scoped(A.KV_SCOPE)
end

function A.isNight()
	return AF.isNight()
end

--- A gamemaster's moon for testers ("/almanac moon full|normal", almanac_hall.lua): "full" or "normal" and until when,
--- or nil when none is set or it ran out.
function A.moonOverride()
	local store = kv.scoped(A.KV_SCOPE)
	local mode = store:get("moon")
	local untilTime = tonumber(store:get("moon-until")) or 0
	if (mode == "full" or mode == "normal") and untilTime > os.time() then
		return mode, untilTime
	end
	return nil
end

function A.isFullMoon()
	local override = A.moonOverride()
	if override then
		return override == "full"
	end
	return GrimvaleMoon ~= nil and GrimvaleMoon.isFull ~= nil and GrimvaleMoon.isFull() or false
end

function A.inArea(pos, area)
	return pos.z >= area.from.z and pos.z <= area.to.z and pos.x >= area.from.x and pos.x <= area.to.x and pos.y >= area.from.y and pos.y <= area.to.y
end

function A.inCrypt(player)
	return A.inArea(player:getPosition(), A.POS.crypt)
end

-- ------------------------------------------------------------------------------------------------- the beta (D-AL32)

--- While the beta runs (until the launch: HallOfFame.settings.launch) the Gate of Phases, the Door of Phases and the
--- lever open only for testers a GM invited (/almanac invite <name>); the catacombs stay open to everyone. A GM can
--- switch the gate off or on early (/almanac gate off|on|auto; a server-wide key).
function A.betaGateActive()
	local mode = kv.scoped(A.KV_SCOPE):get("beta-gate")
	if mode == "off" then
		return false
	elseif mode == "on" then
		return true
	end
	local launch = HallOfFame and HallOfFame.settings and HallOfFame.settings.launch or 0
	return os.time() < launch
end

function A.betaAllowed(player)
	if not A.betaGateActive() then
		return true
	end
	if player:getGroup():getId() >= GROUP_TYPE_GAMEMASTER then
		return true
	end
	return player:getStorageValue(AS.BetaInvite) == 1
end

-- ------------------------------------------------------------------------------------------------- the quest items

--- Every item the player carries (equipment and containers, deep), until fn returns true.
function A.forEachCarried(player, fn)
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			if fn(item) then
				return true
			end
			if item:isContainer() then
				for _, child in ipairs(item:getItems(true)) do
					if fn(child) then
						return true
					end
				end
			end
		end
	end
	return false
end

--- The first carried item with this action id (a quest item), or nil.
function A.carried(player, aid, test)
	local found
	A.forEachCarried(player, function(item)
		if item:getActionId() == aid and (not test or test(item)) then
			found = item
			return true
		end
		return false
	end)
	return found
end

function A.carries(player, aid)
	return A.carried(player, aid) ~= nil
end

function A.countCarried(player, aid)
	local n = 0
	A.forEachCarried(player, function(item)
		if item:getActionId() == aid then
			n = n + item:getCount()
		end
		return false
	end)
	return n
end

--- Gives the quest item `key` (A.ITEMS) with its name, look text and action id. A player without room or capacity
--- gets it at their feet (Player:addItem), as every quest NPC does. Returns the item.
function A.giveItem(player, key, hill)
	local def = A.ITEMS[key]
	local item = player:addItem(def.id, 1)
	if not item then
		logger.error("[Almanac] could not give {} to {}", key, player:getName())
		return nil
	end
	A.dress(item, def)
	if hill then
		item:setCustomAttribute(A.PIECE_ATTRIBUTE, hill)
	end
	return item
end

--- Puts the quest item's name, article, look text and action id on an item.
function A.dress(item, def)
	item:setAttribute(ITEM_ATTRIBUTE_NAME, def.name)
	item:setAttribute(ITEM_ATTRIBUTE_ARTICLE, def.article)
	item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, def.description)
	item:setActionId(def.aid)
end

--- Removes one carried quest item by action id (and, for the pieces, by hill). Returns true when one was removed.
function A.takeItem(player, aid, hill)
	local item = A.carried(player, aid, hill and function(i)
		return i:getCustomAttribute(A.PIECE_ATTRIBUTE) == hill
	end or nil)
	if item then
		return item:remove(1)
	end
	return false
end

function A.hasPiece(player, hill)
	return A.carried(player, A.AID.PIECE, function(i)
		return i:getCustomAttribute(A.PIECE_ATTRIBUTE) == hill
	end) ~= nil
end

--- Using a quest item: its text (the slip is legible only while the star key is carried; the almanac of the moon adds
--- the tables' line, design 5.7).
function A.readItem(player, item)
	local def = A.ITEM_BY_AID[item:getActionId()]
	if not def then
		return false
	end
	local text = A.TEXT[def.key]
	if not text then
		return false -- the torn pieces have no text (design section 6: a look text only)
	end
	if def.key == "slip" and not A.carries(player, A.ITEMS.key.aid) then
		text = A.TEXT.slipUnread
	elseif def.key == "moonAlmanac" then
		text = text .. "\n\n" .. (A.isFullMoon() and A.TEXT.moonFull or A.TEXT.moonNext)
	end
	player:showTextDialog(item:getId(), text)
	return true
end

-- ------------------------------------------------------------------------------------------------- the Quest Log

local function found(flag)
	return flag and "found" or "not yet"
end

--- The Quest Log text of mission `n` (design section 3): the step's text, or the done text once the stage is past it.
function A.questLog(player, n)
	local stage = A.stage(player)
	local S = A.STAGE
	if n == 1 then
		if stage >= S.PAGE then
			return "You found a scorched page in the ashes of the bone shrine."
		end
		return "Domizian fears that the dead of Drefia have not given up on the werehyaenas. Something was paid for with the shamans' talismans.\n\nSearch the ashes of the bone shrine you burnt in the Hyaena Lairs, by the dragon skeleton. Domizian asked you to take anything written to Suhayla, the old stargazer at the top of the caliph's palace in Darashia."
	elseif n == 2 then
		if stage >= S.SEARCH then
			return "Suhayla read the scorched page: a page of 'Phases of the Moon and Their Influences on Living Organisms' by the Dark Priestess Antirra Grayhound, with signs from Antaly of Drefia's chart in the margin. Someone is joining them into one almanac, and the ink is new."
		end
		return "You found a scorched page in the ashes of the bone shrine.\n\nBring it to Suhayla, the old stargazer. She lives in the study at the top of the caliph's palace in Darashia."
	elseif n == 3 then
		if stage >= S.CHART then
			return "Both works were cut out of their bindings. A slip in Antaly's scroll read: 'Cut for the pack, to be copied. The rest to the Hall of Phases, to be bound anew. - A. G.'"
		end
		local library = A.value(player, "Library")
		local text = "Find Antirra Grayhound's treatise and Antaly of Drefia's chart in the libraries below Drefia, and look at them while you carry Suhayla's star key.\n\nAntaly's chart lay with the star books north of the great library of the Necromancer Halls. Antirra's treatise is in a small library walled up beside the hall of the five altars, one floor further down: dig down to it from the floor above, where the stones lie loose, and bring a rope.\n\n"
			.. "Antaly's chart: " .. found(A.hasBit(library, 1)) .. "\nAntirra's treatise: " .. found(A.hasBit(library, 2))
		if A.hasBit(library, 1) and A.hasBit(library, 2) then
			text = text .. "\n\nBring the slip to Suhayla, with what the shamans carry."
		end
		return text
	elseif n == 4 then
		if stage >= S.CHART then
			return "You took two torn pieces of a chart from the shamans of the Wyrm Hills."
		end
		local hills = A.value(player, "Hills")
		local text = "Suhayla sees werehyaena shamans on the tops of the two Wyrm Hills north of Darashia at night. Whatever they copied their runes from, they carry it still.\n\nThey come out only at night: from 18:00 to 6:00 by the world's clock.\n\n"
			.. "North hill: " .. (A.hasBit(hills, 1) and "piece found" or "not yet") .. "\nSouth hill: " .. (A.hasBit(hills, 2) and "piece found" or "not yet")
		if A.hasBit(hills, 1) and A.hasBit(hills, 2) then
			text = text .. "\n\nBring both pieces to Suhayla."
		end
		return text
	elseif n == 5 then
		if stage >= S.HELIODOR then
			return "You saw the almanac of the Dark Orders in its chains of moonlight. Domizian sent you to his king for the light of the sun."
		elseif stage == S.ECHO then
			return "Antirra Grayhound's almanac lies in the inner hall, chained in moonlight. She is a lich, and she means to bind the werehyaenas on one of the coming nights.\n\nTell Domizian."
		elseif stage == S.ROAD then
			return "The seal of the inner hall is open.\n\nSee what Antirra keeps there."
		elseif A.inCrypt(player) then
			return "Antaly of Drefia's shade haunts the Hall of Phases.\n\nWalk the moon's road: turn the mirrors so that the light of the moon statue crosses the four chambers in the moon's order - full, waning, new, waxing - and reaches the seal of the inner hall."
		end
		return "Suhayla joined the pieces into Antaly's chart. Its four moons are the key to the Hall of Phases, a crypt of the House of Howls below Drefia.\n\nCarry the chart to the ritual room south of the star study in the Necromancer Halls and use one of its four fires."
	elseif n == 6 then
		if stage >= S.BINDING then
			return "The sun answered at the altar. Your lion ring holds its warmth."
		elseif stage == S.ALTAR then
			return "Heliodor lets the pride's sun answer you.\n\nWear the lion ring, stand on the mosaic before the altar of the sun and the moon in the sanctum and speak the werelions' words: 'The sun guides our hearts. The moon guards our dreams.'"
		end
		return "Only sunlight breaks a ward of moonlight. Domizian asked you to tell Heliodor, the werelions' king, what you saw.\n\nHeliodor is in the lower part of the Lion Sanctum."
	elseif n == 7 then
		if stage >= S.DONE then
			return "The werehyaenas of Darama howl only at the moon again. Heliodor sent Domizian a messenger: not a pardon, not yet, but a question about his mane."
		elseif stage == S.COPY then
			return "Suhayla burnt the binding rites and gave you a fair copy of the almanac's tables.\n\nDomizian may have news."
		elseif stage == S.DESTROYED then
			return "Antirra Grayhound is destroyed, for tonight.\n\nTake the almanac of the Dark Orders from the lectern in the inner hall and bring it to Suhayla."
		end
		return "Antirra Grayhound draws her strength from the moonlight of four mirrors and from the werehyaenas she binds. Wear your lion ring and touch her lit mirrors: its sunlight clouds them and frees any bound werehyaena standing near.\n\nFace her in the binding circle behind the inner hall: a team of two to five, everyone level 200 or higher. Under the full moon, from the 12th to the 15th, she is stronger."
	end
	return ""
end

-- ------------------------------------------------------------------------------------------------- the map objects

--- Is this a map object of the quest that nobody may move, pick up or turn (design 10.4)? The quest items players
--- carry (41120-41126) are not.
function A.isGuarded(item)
	local aid = item:getActionId()
	return aid >= A.AID.FIRST and aid <= A.AID.LAST and not (aid >= A.AID.ITEMS_FIRST and aid <= A.AID.ITEMS_LAST)
end

--- Suhayla's telescope (aid 41129, design 5.8): one line by the time of night and the moon.
A.TELESCOPE = {
	fullMoon = "The full moon fills the whole lens. No wonder she climbs these stairs.",
	night = "Through the lens the stars look close enough to count.",
	day = "In daylight the lens shows you nothing but sky.",
}
function A.onTelescope(player)
	local text = A.TELESCOPE.day
	if A.isNight() then
		text = A.isFullMoon() and A.TELESCOPE.fullMoon or A.TELESCOPE.night
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
	return true
end

-- the objects of the startup list that were missing (a map change would show here and in the log)
A.missing = {}

local function note(what, pos)
	A.missing[#A.missing + 1] = string.format("%s at %s", what, pos:toString())
	logger.warn("[Almanac] {} not found at {}", what, pos:toString())
end

local function itemsOn(pos, ids)
	local tile = Tile(pos)
	local list = {}
	if not tile then
		return list
	end
	local ground = tile:getGround()
	if ground and table.contains(ids, ground:getId()) then
		list[#list + 1] = ground
	end
	for _, item in ipairs(tile:getItems() or {}) do
		if table.contains(ids, item:getId()) then
			list[#list + 1] = item
		end
	end
	return list
end
A.itemsOn = itemsOn

--- Name, article and look text on a map object (map items cannot carry them in the .otbm: design 10.4).
local function dressObject(item, name, article, description)
	if name then
		item:setAttribute(ITEM_ATTRIBUTE_NAME, name)
		item:setAttribute(ITEM_ATTRIBUTE_ARTICLE, article or "a")
	end
	if description then
		item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, description)
	end
end
A.dressObject = dressObject

--- At startup (scripts/quests/almanac/almanac_places.lua): the action ids on the real map's objects (the shrine,
--- Antaly's scroll, Antirra's bookcase, the four fires), Suhayla's telescope, and the crypt's names and look texts.
--- Returns how many objects it set.
function A.startup()
	A.missing = {}
	local set = 0
	local function aid(pos, ids, value, what, description)
		local list = itemsOn(pos, ids)
		if #list == 0 then
			note(what, pos)
		end
		for _, item in ipairs(list) do
			item:setActionId(value)
			if description then
				dressObject(item, nil, nil, description)
			end
			set = set + 1
		end
	end
	-- mission 1: the five items of the bone shrine (An Ancient Feud's, by the dragon skeleton)
	for x = AF.SHRINE.from.x, AF.SHRINE.to.x do
		for y = AF.SHRINE.from.y, AF.SHRINE.to.y do
			local list = itemsOn(Position(x, y, AF.SHRINE.from.z), AF.SHRINE.items)
			for _, item in ipairs(list) do
				item:setActionId(A.AID.SHRINE)
				set = set + 1
			end
		end
	end
	-- mission 3: Antaly's scroll and Antirra's bookcase
	aid(A.POS.scroll, { A.ITEM.SCROLL }, A.AID.SCROLL, "Antaly's scroll")
	aid(A.POS.bookcase, { A.ITEM.BOOKCASE }, A.AID.BOOKCASE, "Antirra's bookcase")
	-- mission 5: the 16 basin items of the four fires
	for _, fire in ipairs(A.POS.fires) do
		for x = fire.from.x, fire.to.x do
			for y = fire.from.y, fire.to.y do
				aid(Position(x, y, fire.from.z), A.ITEM.BASINS, A.AID.FIRES, "a basin of the four fires", A.LOOK.basin)
			end
		end
	end
	-- Suhayla's telescope on her gallery (the palace has none)
	local tile = Tile(A.POS.telescope)
	if tile then
		local telescope = tile:getItemById(A.ITEM.TELESCOPE) or Game.createItem(A.ITEM.TELESCOPE, 1, A.POS.telescope)
		if telescope then
			telescope:setActionId(A.AID.TELESCOPE)
			set = set + 1
		else
			note("Suhayla's telescope", A.POS.telescope)
		end
	else
		note("the square of Suhayla's telescope", A.POS.telescope)
	end
	-- the crypt: the wings' objects
	for wing = 1, #A.POS.wings do
		for _, item in ipairs(itemsOn(A.wingPos(wing, A.WING.statue), { A.ITEM.STATUE_BASE })) do
			dressObject(item, nil, nil, A.LOOK.statue)
			set = set + 1
		end
		for phase, square in pairs(A.WING.reliefs) do
			local list = itemsOn(A.wingPos(wing, square), { A.ITEM.RELIEF })
			if #list == 0 then
				note("the relief of the " .. phase .. " moon (wing " .. wing .. ")", A.wingPos(wing, square))
			end
			for _, item in ipairs(list) do
				dressObject(item, "relief of the " .. phase .. " moon", "a", A.LOOK.relief[phase])
				set = set + 1
			end
		end
		for _, square in ipairs(A.WING.slits) do
			for _, item in ipairs(itemsOn(A.wingPos(wing, square), { 9569, 9570 })) do
				dressObject(item, "light slit", "a", A.LOOK.slit)
				set = set + 1
			end
		end
		for letter, square in pairs(A.WING.mirrors) do
			local list = itemsOn(A.wingPos(wing, square), { A.ITEM.MIRROR_BACKSLASH, A.ITEM.MIRROR_SLASH })
			if #list == 0 then
				note("mirror " .. letter .. " (wing " .. wing .. ")", A.wingPos(wing, square))
			end
			for _, item in ipairs(list) do
				dressObject(item, nil, nil, A.LOOK.mirror)
				set = set + 1
			end
		end
		local seals = itemsOn(A.wingPos(wing, A.WING.seal), { A.ITEM.SEAL_CLOSED, A.ITEM.SEAL_OPEN })
		if #seals == 0 then
			note("the seal (wing " .. wing .. ")", A.wingPos(wing, A.WING.seal))
		end
		for _, item in ipairs(seals) do
			dressObject(item, "seal of the inner hall", "the", A.LOOK.seal)
			set = set + 1
		end
	end
	-- the inner hall's lectern (the stone and the book on it), the Gate of Phases, the Door of Phases
	for _, item in ipairs(itemsOn(A.POS.lectern, { 3522, 11440 })) do
		dressObject(item, "lectern", "a", A.LOOK.lectern)
		set = set + 1
	end
	for _, item in ipairs(itemsOn(A.POS.gate, { 12191 })) do
		dressObject(item, "Gate of Phases", "the", A.LOOK.gate)
		set = set + 1
	end
	for _, item in ipairs(itemsOn(A.POS.door, { A.ITEM.SEAL_CLOSED, A.ITEM.SEAL_OPEN })) do
		dressObject(item, "Door of Phases", "the", nil)
		set = set + 1
	end
	-- the binding circle: its four mirrors and the moon at its centre
	for _, pos in ipairs(A.POS.circleMirrors) do
		local list = itemsOn(pos, { 8667, 8689, 8753, 8754 })
		if #list == 0 then
			note("a mirror of the binding circle", pos)
		end
		for _, item in ipairs(list) do
			dressObject(item, nil, nil, A.LOOK.circleMirror)
			set = set + 1
		end
	end
	for _, pos in ipairs(A.POS.circleCentre) do
		for _, item in ipairs(itemsOn(pos, A.ITEM.MOSAIC_MOON)) do
			dressObject(item, "binding circle", "the", A.LOOK.circle)
			set = set + 1
		end
	end
	return set
end

-- ------------------------------------------------------------------------------------------------- the NPCs

local function says(message, words)
	for _, word in ipairs(words) do
		if MsgContains(message, word) then
			return true
		end
	end
	return false
end
A.says = says

local function say(npcHandler, text, npc, creature)
	npcHandler:say(text, npc, creature)
	return true
end

local MISSION = { "mission", "quest" }

--- Suhayla greets a player who brings the scorched page with her own line (design 4.1).
function A.suhaylaPageGreeting(player)
	return A.stage(player) == A.STAGE.PAGE and A.carries(player, A.ITEMS.page.aid)
end

--- Gives the almanac of the moon into the Store inbox, bound to its owner (the Moon Hunts' way: it cannot be traded
--- or sold, and it may stand in its owner's house). Returns the item, or nil when the inbox cannot take it.
function A.giveMoonAlmanac(player)
	local def = A.ITEMS.moonAlmanac
	local item = Game.createItem(def.id, 1)
	if not item then
		return nil
	end
	A.dress(item, def)
	if not player:addItemStoreInboxEx(item, false) then
		item:remove()
		return nil
	end
	return item
end

--- Suhayla (CALLBACK_MESSAGE_DEFAULT; her plain topics are the N3 block). Returns true when she answered.
function A.onSuhayla(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local L = A.LINES.suhayla
	local S = A.STAGE
	local stage = A.stage(player)
	local started = A.feudDone(player) and stage > 0
	-- the lost things first (multi-word keywords before their single words)
	if says(message, { "lost star key", "lost key" }) then
		if stage >= S.SEARCH and stage <= S.CHART and not A.carries(player, A.ITEMS.key.aid) then
			A.giveItem(player, "key")
			return say(npcHandler, L.lostKey, npc, creature)
		end
		return true -- holding the key: no answer
	end
	if MsgContains(message, "lost chart") then
		if stage >= S.CHART and A.seal(player) == 0 and not A.carries(player, A.ITEMS.chart.aid) then
			A.giveItem(player, "chart")
			return say(npcHandler, L.lostChart, npc, creature)
		end
		return true
	end
	-- the reading (stage 2, with the page)
	if stage == S.PAGE and A.carries(player, A.ITEMS.page.aid) and says(message, { "page", "mission", "quest", "domizian", "almanac" }) then
		A.takeItem(player, A.ITEMS.page.aid)
		A.giveItem(player, "key")
		A.setStage(player, S.SEARCH)
		return say(npcHandler, L.reading, npc, creature)
	end
	-- the reveal (stage 3: the slip, both pieces and the treatise found)
	if stage == S.SEARCH and says(message, { "mission", "quest", "chart", "slip", "pieces", "almanac" }) then
		local library = A.value(player, "Library")
		local slip = A.carries(player, A.ITEMS.slip.aid)
		local north, south = A.hasPiece(player, "north"), A.hasPiece(player, "south")
		local treatise = A.hasBit(library, 2)
		if slip and north and south and treatise then
			A.takeItem(player, A.ITEMS.slip.aid)
			A.takeItem(player, A.ITEMS.piece.aid, "north")
			A.takeItem(player, A.ITEMS.piece.aid, "south")
			A.giveItem(player, "chart")
			A.setStage(player, S.CHART)
			return say(npcHandler, L.reveal, npc, creature)
		end
		local bringing = says(message, { "chart", "slip", "pieces" }) or (A.hasBit(library, 1) and treatise)
		if not bringing then
			return say(npcHandler, L.search, npc, creature) -- where to look (mission, almanac)
		end
		if not slip and not north and not south then
			return say(npcHandler, L.missingAll, npc, creature)
		elseif not treatise then
			return say(npcHandler, L.missingTreatise, npc, creature)
		elseif not slip then
			return say(npcHandler, L.missingSlip, npc, creature)
		end
		return say(npcHandler, L.missingPieces, npc, creature)
	end
	if stage == S.SEARCH and says(message, { "star key", "key" }) then
		return say(npcHandler, L.starKey, npc, creature)
	end
	-- the last reading (stage 10, with the almanac of the Dark Orders)
	if stage == S.DESTROYED and says(message, { "almanac", "mission", "quest" }) then
		if not A.carries(player, A.ITEMS.darkAlmanac.aid) then
			return say(npcHandler, L.noAlmanac, npc, creature)
		end
		if not A.giveMoonAlmanac(player) then
			return say(npcHandler, L.inboxFull, npc, creature)
		end
		A.takeItem(player, A.ITEMS.darkAlmanac.aid)
		if MoonHunts and MoonHunts.addMarks then
			MoonHunts.addMarks(player, A.MOON_MARKS, "almanac")
		end
		player:addAchievement(A.ACHIEVEMENT.BOUND)
		A.setStage(player, S.COPY)
		return say(npcHandler, L.lastReading, npc, creature)
	end
	if stage >= S.COPY and says(message, { "almanac", "mission", "quest" }) then
		return say(npcHandler, L.done, npc, creature)
	end
	-- "mission" by stage
	if says(message, MISSION) then
		if not started then
			return say(npcHandler, L.noTask, npc, creature)
		elseif stage == S.ASHES then
			return say(npcHandler, L.ashes, npc, creature)
		elseif stage == S.PAGE then
			return say(npcHandler, L.noPage, npc, creature)
		elseif stage == S.CHART then
			return say(npcHandler, L.chart, npc, creature)
		elseif stage == S.ROAD then
			return say(npcHandler, L.road, npc, creature)
		end
		return say(npcHandler, L.afterRoad, npc, creature) -- stages 6-9
	end
	if MsgContains(message, "page") and stage == S.PAGE then
		return say(npcHandler, L.noPage, npc, creature)
	end
	if MsgContains(message, "almanac") then
		return say(npcHandler, L.almanac, npc, creature)
	end
	if MsgContains(message, "domizian") then
		return say(npcHandler, started and L.domizianAfter or L.domizianBefore, npc, creature)
	end
	if stage >= S.SEARCH then
		if says(message, { "antirra", "grayhound" }) then
			return say(npcHandler, L.antirra, npc, creature)
		elseif MsgContains(message, "antaly") then
			return say(npcHandler, L.antaly, npc, creature)
		elseif says(message, { "howls", "house" }) then
			return say(npcHandler, L.howls, npc, creature)
		end
	end
	return false
end

--- The shade of Antaly of Drefia (CALLBACK_MESSAGE_DEFAULT; his plain topics are the N3 block).
function A.onAntaly(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local L = A.LINES.antaly
	local S = A.STAGE
	local stage = A.stage(player)
	if MsgContains(message, "antirra") then
		return say(npcHandler, stage >= S.DESTROYED and L.destroyed or L.antirra, npc, creature)
	end
	if MsgContains(message, "gate") then
		return say(npcHandler, A.seal(player) >= 2 and L.gateKnown or L.gate, npc, creature)
	end
	if says(message, MISSION) then
		if stage == S.CHART then
			return say(npcHandler, L.mission, npc, creature)
		elseif stage == S.ROAD or stage == S.ECHO then
			return say(npcHandler, L.afterRoad, npc, creature)
		elseif stage == S.HELIODOR or stage == S.ALTAR then
			return say(npcHandler, L.lions, npc, creature)
		elseif stage == S.BINDING then
			return say(npcHandler, L.sunlight, npc, creature)
		elseif stage >= S.DESTROYED then
			return say(npcHandler, L.destroyed, npc, creature)
		end
		return false
	end
	return false
end

A.TOPIC_DOMIZIAN = 61

--- Domizian (at the top of his message callback, after "lost lion ring"): the Almanac takes over "mission" once An
--- Ancient Feud is done (and "king" from stage 11); his other words keep An Ancient Feud's lines.
function A.onDomizian(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local L = A.LINES.domizian
	local S = A.STAGE
	local playerId = player:getId()
	if npcHandler:getTopic(playerId) == A.TOPIC_DOMIZIAN then
		npcHandler:setTopic(playerId, 0)
		if MsgContains(message, "yes") and A.stage(player) == 0 then
			A.setStage(player, S.ASHES)
			return say(npcHandler, L.yes, npc, creature)
		end
		return say(npcHandler, L.no, npc, creature)
	end
	if MsgContains(message, "suhayla") then
		return say(npcHandler, L.suhayla, npc, creature)
	end
	if not A.feudDone(player) then
		return false
	end
	local stage = A.stage(player)
	local mission = says(message, MISSION)
	if stage == 0 then
		if not mission then
			return false
		end
		if player:getLevel() < A.LEVEL then
			return say(npcHandler, L.tooWeak, npc, creature)
		end
		npcHandler:setTopic(playerId, A.TOPIC_DOMIZIAN)
		return say(npcHandler, L.offer, npc, creature)
	elseif stage == S.ECHO and (mission or says(message, { "almanac", "antirra", "lich" })) then
		A.setStage(player, S.HELIODOR)
		return say(npcHandler, L.warning, npc, creature)
	elseif stage == S.COPY and (mission or says(message, { "king", "heliodor", "news" })) then
		A.setStage(player, S.DONE)
		return say(npcHandler, L.epilogue, npc, creature)
	elseif stage >= S.DONE and (mission or says(message, { "king", "heliodor" })) then
		return say(npcHandler, L.mane, npc, creature)
	end
	if not mission then
		return false
	end
	if stage == S.ASHES then
		return say(npcHandler, L.ashes, npc, creature)
	elseif stage <= S.ROAD then
		return say(npcHandler, L.suhaylaStep, npc, creature) -- stages 2-5
	elseif stage == S.HELIODOR or stage == S.ALTAR then
		return say(npcHandler, L.toKing, npc, creature)
	elseif stage == S.BINDING then
		return say(npcHandler, L.sunInRing, npc, creature)
	elseif stage == S.DESTROYED then
		return say(npcHandler, L.toSuhayla, npc, creature)
	end
	return false
end

--- Heliodor (at the top of his message callback): on Almanac stages 7-12 the Almanac answers first; his An Ancient
--- Feud "curse" stays for An Ancient Feud's own steps.
function A.onHeliodor(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local L = A.LINES.heliodor
	local S = A.STAGE
	local stage = A.stage(player)
	if stage == S.HELIODOR and says(message, { "mission", "quest", "almanac", "domizian", "curse", "antirra" }) then
		A.setStage(player, S.ALTAR)
		return say(npcHandler, L.almanac, npc, creature)
	elseif stage == S.ALTAR and says(message, { "almanac", "mission", "quest", "altar", "words" }) then
		return say(npcHandler, L.altar, npc, creature)
	elseif (stage == S.BINDING or stage == S.DESTROYED) and says(message, { "almanac", "mission", "quest" }) then
		return say(npcHandler, L.go, npc, creature)
	elseif stage >= S.COPY and MsgContains(message, "domizian") then
		return say(npcHandler, L.domizian, npc, creature)
	end
	return false
end

--- Rhargu: "dead", "lich" (Almanac stages 1-9, and 10+). Her An Ancient Feud word "undead" is another word.
function A.onRhargu(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player or not says(message, { "dead", "lich" }) then
		return false
	end
	local stage = A.stage(player)
	if stage >= A.STAGE.DESTROYED then
		return say(npcHandler, A.LINES.rhargu.after, npc, creature)
	elseif stage >= A.STAGE.ASHES then
		return say(npcHandler, A.LINES.rhargu.before, npc, creature)
	end
	return false
end

--- A Skull (night only, as its other words): "lich", once An Ancient Feud is done.
function A.onSkull(npcHandler, npc, creature, message)
	local player = Player(creature)
	if player and MsgContains(message, "lich") and A.feudDone(player) then
		return say(npcHandler, A.LINES.skull, npc, creature)
	end
	return false
end

--- Omrabas: "antirra" and "almanac" (any time).
function A.onOmrabas(npcHandler, npc, creature, message)
	if MsgContains(message, "antirra") then
		return say(npcHandler, A.LINES.omrabas.antirra, npc, creature)
	elseif MsgContains(message, "almanac") then
		return say(npcHandler, A.LINES.omrabas.almanac, npc, creature)
	end
	return false
end

-- rewards (design 9): achievements only (ids 4001-4003, secret so the Standard Client shows them), 25 Moon Marks
A.ACHIEVEMENT = { BOUND = "Bound to Fail", FULL_MOON = "Once in a Full Moon", OFF_THE_LEASH = "Off the Leash" }
A.MOON_MARKS = 25

-- ------------------------------------------------------------------------------------------------- missions 1 and 3

--- Mission 1: the ashes of the bone shrine (aid 41100 on its five items). Before An Ancient Feud's fire the shrine is
--- what it always was (false: the engine's own answer); after it, the ashes give the scorched page on stage 1, and
--- again on stage 2 to a player who holds none; else only splinters.
function A.onAshes(player, item)
	if AF.stage(player) < AF.STAGE.SHRINE_BURNT then
		return false
	end
	local stage = A.stage(player)
	if stage == A.STAGE.ASHES or (stage == A.STAGE.PAGE and not A.carries(player, A.ITEMS.page.aid)) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.ASHES_PAGE)
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
		A.giveItem(player, "page")
		if stage == A.STAGE.ASHES then
			A.setStage(player, A.STAGE.PAGE)
		end
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.ASHES_NOTHING)
	return true
end

--- Mission 3: Antaly's scroll used while the star key is carried (stage 3): the slip, and again while none is held.
--- Otherwise false: the scroll shows its canon text.
function A.onScroll(player, item)
	if A.stage(player) ~= A.STAGE.SEARCH or not A.carries(player, A.ITEMS.key.aid) then
		return false
	end
	if A.carries(player, A.ITEMS.slip.aid) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.SCROLL_AGAIN)
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.SCROLL_SLIP)
	A.giveItem(player, "slip")
	A.addBit(player, "Library", 1)
	return true
end

--- Mission 3: Antirra's bookcase used while the star key is carried (stage 3). Otherwise false: the bookcase opens.
function A.onBookcase(player, item)
	if A.stage(player) ~= A.STAGE.SEARCH or not A.carries(player, A.ITEMS.key.aid) then
		return false
	end
	if A.hasBit(A.value(player, "Library"), 2) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.BOOKCASE_AGAIN)
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.BOOKCASE_FOUND)
		A.addBit(player, "Library", 2)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------- mission 4: the Wyrm Hills

-- The Darashia Wyrm Hills at night (design 10.7; TibiaWiki "Darashia Wyrm Hills", "Werehyaena": since 12.40 one
-- werehyaena and one werehyaena shaman on top of each hill at night, instead of the wyrms). Four slots on today's wyrm
-- squares; by day a wyrm, by night the hill's werehyaena or shaman; 90 s respawn; a period's creature leaves at the
-- change once it is out of a fight; a player on a slot's square moves the spawn to the nearest free square of that
-- hilltop (nobody holds a spawn shut).
A.HILLS = {
	north = { bit = 1, area = { from = P(33239, 32263, 5), to = P(33248, 32274, 5) } },
	south = { bit = 2, area = { from = P(33252, 32323, 6), to = P(33258, 32327, 6) } },
}
A.HILL_SLOTS = {
	{ pos = P(33244, 32267, 5), hill = "north", day = "wyrm", night = "werehyaena" },
	{ pos = P(33243, 32271, 5), hill = "north", day = "wyrm", night = "werehyaena shaman" },
	{ pos = P(33256, 32325, 6), hill = "south", day = "wyrm", night = "werehyaena" },
	{ pos = P(33253, 32327, 6), hill = "south", day = "wyrm", night = "werehyaena shaman" },
}
A.HILL_RESPAWN = 90 -- seconds (the wyrms' spawn time, TibiaWiki's)
A.hillShamans = {} -- creature id -> hill, for the shamans the spawner made
A.hillPaused = false -- tests stop the background tick while they drive it themselves

local function hillSquareFree(pos)
	local tile = Tile(pos)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE)
		and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and tile:getTopCreature() == nil
end

--- A creature for a slot: on its own square, or on the nearest free square of the same hilltop.
local function spawnOnHill(slot, name)
	local monster = hillSquareFree(slot.pos) and Game.createMonster(name, slot.pos, false, false) or nil
	if not monster then
		local area, best, bestDist = A.HILLS[slot.hill].area, nil, nil
		for x = area.from.x, area.to.x do
			for y = area.from.y, area.to.y do
				local pos = Position(x, y, area.from.z)
				if hillSquareFree(pos) then
					local d = math.max(math.abs(x - slot.pos.x), math.abs(y - slot.pos.y))
					if not bestDist or d < bestDist then
						best, bestDist = pos, d
					end
				end
			end
		end
		monster = best and Game.createMonster(name, best, false, false) or nil
	end
	if monster and name == "werehyaena shaman" then
		A.hillShamans[monster:getId()] = slot.hill
		monster:registerEvent("AlmanacHillShamanDeath")
	end
	return monster
end
A.spawnOnHill = spawnOnHill

--- One tick of the spawner (every 10 s; `now` and `night` can be given by a test). Returns what it did, for tests.
function A.hillTick(now, night)
	now = now or os.time()
	if night == nil then
		night = A.isNight()
	end
	local done = {}
	for i, slot in ipairs(A.HILL_SLOTS) do
		local wanted = night and slot.night or slot.day
		local monster = slot.creatureId and Monster(slot.creatureId) or nil
		if monster and monster:getName():lower() ~= wanted then
			-- the other period's creature leaves once it is out of a fight
			if not monster:getTarget() then
				A.hillShamans[monster:getId()] = nil
				monster:getPosition():sendMagicEffect(CONST_ME_POFF)
				monster:remove()
				monster, slot.creatureId, slot.respawnAt = nil, nil, now
				done[#done + 1] = i .. ":left"
			end
		elseif not monster and slot.creatureId then
			-- killed: the slot waits for its respawn
			slot.creatureId, slot.respawnAt = nil, now + A.HILL_RESPAWN
			done[#done + 1] = i .. ":died"
		end
		if not monster and not slot.creatureId and (slot.respawnAt or 0) <= now then
			local created = spawnOnHill(slot, wanted)
			if created then
				slot.creatureId, slot.respawnAt = created:getId(), nil
				done[#done + 1] = i .. ":" .. wanted
			end
		end
	end
	return done
end

--- A shaman of the Wyrm Hills died (the spawner's shamans only): every player the Moon Hunts rule credits (the damage
--- map, a summon's damage for its master, a party really sharing experience; staff never) who is on stage 3 and holds
--- no piece from that hill gets one.
function A.onHillShamanDeath(monster)
	local hill = A.hillShamans[monster:getId()]
	A.hillShamans[monster:getId()] = nil
	if not hill or monster:getMaster() then
		return 0
	end
	local given = 0
	for _, player in ipairs(MoonHunts and MoonHunts.creditedPlayers(monster) or {}) do
		if A.stage(player) == A.STAGE.SEARCH and not A.hasPiece(player, hill) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.SHAMAN_PIECE)
			A.giveItem(player, "piece", hill)
			A.addBit(player, "Hills", A.HILLS[hill].bit)
			given = given + 1
		end
	end
	return given
end

-- ------------------------------------------------------------------------------------------------- mission 6: the altar

-- the werelions' words, as An Ancient Feud's listener compares them (AncientFeud.normalize: lower case, letters only)
A.ALTAR_PHRASE = "the sun guides our hearts the moon guards our dreams"

--- On the Lion Sanctum's mosaic before the altar of the sun and the moon (the 2x2 picture the Quest Log names)?
function A.atAltar(pos)
	return A.inArea(pos, A.POS.altarMosaic)
end

--- Something said in normal chat (An Ancient Feud's phrase listener, ancient_feud_events.lua, design 3.9): the
--- werelions' words on the mosaic before the altar from Almanac stage 8 on. Wearing the lion ring: the sun answers
--- (the ring's description, `Ring` 1, stage 8 -> 9); a new ring from Domizian is blessed the same way later. Without the
--- ring on the finger: the hint, only on stage 8. Returns true when the altar answered.
function A.onAltarPhrase(player, text, talkType)
	if talkType ~= TALKTYPE_SAY and talkType ~= TALKTYPE_WHISPER and talkType ~= TALKTYPE_YELL then
		return false
	end
	if AF.normalize(text) ~= A.ALTAR_PHRASE or not A.atAltar(player:getPosition()) then
		return false
	end
	local stage = A.stage(player)
	if stage < A.STAGE.ALTAR then
		return false
	end
	local ring = player:getSlotItem(CONST_SLOT_RING)
	if not ring or ring:getId() ~= A.ITEM.LION_RING then
		if stage ~= A.STAGE.ALTAR then
			return false
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.ALTAR_NO_RING)
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end
	ring:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, A.MSG.RING_DESCRIPTION)
	-- the sun half of the mosaic glows, and the light reaches the ring
	local mosaic = A.POS.altarMosaic
	for y = mosaic.from.y, mosaic.to.y do
		Position(mosaic.from.x, y, mosaic.from.z):sendMagicEffect(CONST_ME_HOLYAREA)
	end
	local pos = player:getPosition()
	if pos.x ~= mosaic.from.x then
		pos:sendMagicEffect(CONST_ME_HOLYAREA)
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, A.MSG.ALTAR_BLESSED)
	if player:getStorageValue(AS.Ring) ~= 1 then
		player:setStorageValue(AS.Ring, 1)
	end
	if stage == A.STAGE.ALTAR then
		A.setStage(player, A.STAGE.BINDING)
	end
	return true
end
