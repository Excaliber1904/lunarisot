-- LunarisOT (2026-10): Child of Destiny, the Isle of Destiny route of real Tibia 15.11 (deploy/quests/isle-of-destiny.md;
-- the owner's choice: as 15.11, D-IoD1/D-IoD2; the rest "to confirm"). The Oracle sends level 8-9 players without a
-- vocation to the Isle; the Festival of Initiates (Neill, Tylius, Shanoya, Salbra) shows each vocation; one of the four
-- masters gives the vocation and the key to the cellar of the house (its chests, the Weaponmaster for knights); Captain
-- Kurt sails the new adventurer to a home city. Monk is chosen on Dawnport only, as in 15.11.
-- The NPCs talk through IsleOfDestiny.dialogue (lib/others/isle_of_destiny.lua): this file fills IsleOfDestiny.route.
-- Every CipSoft and TibiaWiki line below is copied by script from the sources (ChildOfDestiny.T); our own lines are
-- marked "ours" in the design.
ChildOfDestiny = {}
local COD = ChildOfDestiny

COD.STORAGE = Storage.Quest.U9_80.ChildOfDestiny

ChildOfDestiny.T = {
	["Estrella:6"] = "You did not learn all there is to know at the festival. Come back when you did.",
	["Estrella:109"] = "Are you sure that you are wise enough to become one of us sorcerers and gathered all the needed information?",
	["Estrella:111"] = "Be aware that this decision is final, |PLAYERNAME|! Step in front of me and announce it proudly: DO YOU WANT TO BE A SORCERER?",
	["Estrella:113"] = "SO BE IT! Rise and feel the power, sorcerer |PLAYERNAME|! Learn the words of your first three spells: 'UTEVO LUX', 'EXURA' and 'EXORI MIN FLAM'! Light, light healing, Apprentice's strike, ...",
	["Estrella:114"] = "You may cast it by saying the magic words 'UTEVO LUX', 'EXURA' or 'EXORI MIN FLAM' while you have enough mana. Also, you have earned the right to enter the cellar of this house. What you find inside the chests there, is yours to take. ...",
	["Estrella:115"] = "Equip yourself well and gather some experience in the caves below. You may stay there for a while, but you should leave for the main continent soon. ...",
	["Estrella:116"] = "The captain on the ship to the north will bring you to a city of your choice when you are prepared. Farewell, young sorcerer, and don't hesitate to ask me if you have any questions.",
	["Hykrion:101"] = "Are you sure that you can fulfil the duties of a {knight} and that you have all needed information?",
	["Hykrion:107"] = "Yes, that's the attitude you need as a knight - strong-willed and determined! I can either grant you {knighthood} immediately or give you some more {information} about us. What's your wish?",
	["Hykrion:111"] = "In short: Knights are melee fighters using sword, axe and club {weapons}. We are good tanks, but for stronger {monsters} we rely heavily on health {potions} or magicians healing us. Easy to learn, hard to master {vocation}. Alright?",
	["Hykrion:165"] = "Well, I won't talk you into it. Maybe you would like to hear what {Narai}, {Estrella} and {Yandur} have to say about the other vocations. Ask me about information anytime.",
	["Kurt:4"] = "Harrr, first get your adventurer's stone from the chest here matey. Then we can talk.",
	["Kurt:6"] = "How cute, a freshly hatched newcomer. Harr. Can't leave this island without a {vocation}, y'know? Y'should talk to the four vocation {masters} first, |PLAYERNAME|.",
	["Kurt:8"] = "Harrr, a new |VOCATION|! Can't wait to get off this lousy island and head for adventure, eh? Want me to bring ya somewhere nice, |PLAYERNAME|?",
	["Kurt:12"] = "Nope, yer not going anywhere. Can't transport ya without a vocation, y'know?",
	["Kurt:48"] = "So it's Ab'Dendriel the tree city of the elves y'wanna live in? What y'say, yes or no?",
	["Kurt:52"] = "So it's Ankrahmun, the pyramid city in the desert y'wanna live in? What y'say, yes or no?",
	["Kurt:56"] = "So it's Carlin, the city under womens rule, a rival to Thais y'wanna live in? What y'say, yes or no?",
	["Kurt:60"] = "So it's oasis town of Darashia y'wanna live in? What y'say, yes or no?",
	["Kurt:64"] = "So it's Edron, the sactle city of knightly valor and the academy of magic y'wanna live in? What y'say, yes or no?",
	["Kurt:68"] = "So it's Liberty Bay, the sailors city y'wanna live in? What y'say, yes or no?",
	["Kurt:72"] = "So it's Port Hope, the pioneers city in the jungle y'wanna live in? What y'say, yes or no?",
	["Kurt:76"] = "So it's Thais, the oldest of the human kingdoms y'wanna live in? What y'say, yes or no?",
	["Kurt:80"] = "So it's Venore, the rich swampcity of traders y'wanna live in? What y'say, yes or no?",
	["Kurt:96"] = "Hrrrm. Then what'd ya want? Learn about the main Tibian cities?",
	["Kurt:98"] = "So ya know it all, eh? Where'd ya want me to bring ya then, kid? Ab'Dendriel, Ankrahmun, Carlin, Darashia, Edron, Liberty Bay, Port Hope, Thais, Thais Peninsula or Venore? ...",
	["Kurt:99"] = "Also know that as a new adventurer ya can travel between cities six times for free via the adventures guild. Just speak to old Charos in the guild.",
	["Kurt:101"] = "Kid, one thing y'should learn. Answer with yes or no and ya'll get much farther than with random babbling.",
	["Kurt:103"] = "So, y'chose your new home city? Which one's it gonna be?",
	["Kurt:105"] = "So it's Hector's Peninsula to the east of Thais, recommended for new heroes, as yer new home? I can sail there if ya like.",
	["Kurt:107"] = "Changed yer mind? What city d'ya wanna head to, Ab'Dendriel, Ankrahmun, Carlin, Darashia, Edron, Liberty Bay, Port Hope, Thais, Thais Peninsula or Venore?",
	["Kurt:109"] = "And off we go! If yer lost, dun forget t'talk to Hector at the port for directions to get a head start!",
	["Narai:175"] = "Anyway um... you just took the basic tour, but if you like, I could turn you into a paladin right away. What do you think, yes or no?",
	["Neill:10"] = "Hello again! I trust you are having fun? Since you completed your close combat training, feel free to proceed to the next tent, friend. ...",
	["Neill:11"] = "Or did you lose your sword and need a new one? Or do you require me to tell you again what this Festival is all about?",
	["Neill:13"] = "Hello there! Having fun, I see. Just proceed to the other combat training tents or to a vocation trainer if you're certain about your destiny.",
	["Neill:42"] = "Of course. Here you go, friend.",
	["Neill:44"] = "Sorry, friend, it takes me five minutes at least to carve a new training sword. Come back later.",
	["Neill:46"] = "Of course, if you already know which vocation to choose, you can also skip the tour. What do you say?",
	["Neill:48"] = "Alright! Choose well!",
	["Oracle:2"] = "CHILD! COME BACK WHEN YOU HAVE GROWN UP!",
	["Oracle:4"] = "|PLAYERNAME|, I CAN'T LET YOU LEAVE - YOU ARE TOO STRONG ALREADY! YOU CAN ONLY LEAVE WITH LEVEL 8 OR 9.",
	["Oracle:6"] = "|PLAYERNAME|, ARE YOU PREPARED TO FACE YOUR DESTINY?",
	["Oracle:8"] = "I WILL BRING YOU TO THE ISLAND OF DESTINY AND YOU WILL BE UNABLE TO RETURN HERE! ARE YOU SURE?",
	["Oracle:10"] = "COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!",
	["Oracle:12"] = "SO BE IT!",
	["Oracle:14"] = "COME BACK WHEN YOU ARE PREPARED TO FACE YOUR DESTINY!",
	["Ours:Hykrion:1"] = "SO BE IT! Rise, knight |PLAYERNAME|! Strength and courage be with you! Your first two spells are 'UTEVO LUX' and 'EXURA ICO' - light and wound cleansing. ...",
	["Ours:Hykrion:2"] = "Say their magic words while you have enough mana. From now on, the cellar of this house is open to you. Take what you find in the chests down there, and ask the Weaponmaster for your first weapon. ...",
	["Ours:Hykrion:3"] = "Prove yourself in the caves below, but do not linger too long - your place is on the main continent. ...",
	["Ours:Hykrion:4"] = "The captain on the ship to the north will take you to a city of your choice. Farewell, young knight, and keep your blade clean!",
	["Ours:Narai:1"] = "Yaaay! SO BE IT! You're a paladin now, |PLAYERNAME|! Your first two spells are 'UTEVO LUX' and 'EXURA' - light and light healing. Teehee! ...",
	["Ours:Narai:2"] = "Just say the magic words when you have enough mana. Oh, and the cellar of this house is all yours now! Grab what's in the chests down there - a bow, arrows and more! ...",
	["Ours:Narai:3"] = "Then go and hunt some trolls in the caves below! Run run run! But don't stay forever, the main continent is waiting for you! ...",
	["Ours:Narai:4"] = "Captain Kurt's ship is up north, he'll bring you to any city you like. Seeeeee you out there, ranger!",
	["Ours:gate:1"] = "The festival is over for you.",
	["Salbra:6"] = "Hi there! Why don't you talk to the others first?",
	["Salbra:12"] = "Hi there! Do you want to hear again what I just said or do you prefer to proceed to the next chapter: distance fight runes?",
	["Salbra:14"] = "Hi there! Do you want to proceed to healing, or do you want to hear what I said again, and get a new rune?",
	["Salbra:16"] = "Welcome. Why don't you take a seat? You can't? Always in a hurry, hmm? But I have some things to teach you before you really get going - about runes and spells for sorcerers and druids. ...",
	["Salbra:17"] = "Are you ready?",
	["Salbra:19no"] = "Hmm. But you really need to hear this: There are two types of casting magic: spells and runes. Runes are magic spells stored in special stones. To cast a spell, you need to have learned the spell first. To use a rune, you only need to use the rune. ...",
	["Salbra:19ready"] = "Lovely! There are two types of casting magic: spells and runes. Runes are magic spells stored in special stones. To cast a spell, you need to have learned the spell first. To use a rune, you only need to use the rune. ...",
	["Salbra:20"] = "But only DRUIDS and SORCERERS have a high enough MAGIC LEVEL to use spells or runes properly ...",
	["Salbra:21"] = "Now, spells, they have to be learned before you can use them. Later on, you will have to find your specific spell teachers, but for now, I know some fine spells to teach you the principle. Ready?",
	["Salbra:23"] = "Aww, come on. You need to hear this. Your new spell can be cast anytime by saying 'exevo dis flam hur'. But I can show you a much more convenient way. First, open your spell list in the general controls menu, OK?",
	["Salbra:25"] = "No isn't the answer I want to hear. Next, please select the spell 'Practise fire wave'. OK?",
	["Salbra:27"] = "No isn't the answer I wanted to hear. Well then, drag and drop this spell onto a hotkey on the quickbar that's underneath your game window. OK?",
	["Salbra:29"] = "'No' isn't an option here. Now you should have a small fire wave spell ready to use on the hotkey you chose. Go and test it on the monsters over there, then come back!",
	["Salbra:31"] = "Very well. I can start from the beginning. Are you ready?",
	["Salbra:33"] = "Your new spell can be cast anytime by saying 'exevo dis flam hur'. But I can show you a much more convenient way. First, open your spell list in the general controls menu, OK?",
	["Salbra:35"] = "Good. Next, please select the spell 'Practise fire wave'. OK?",
	["Salbra:37"] = "Good. Now, drag and drop this spell onto a hotkey on the quickbar that's underneath your game window. OK?",
	["Salbra:39"] = "Great! Now you should have a small fire wave spell ready to use when on the hotkey you chose. Go and test it on the monsters over there, then come back!",
	["Salbra:41"] = "Very well, now we'll talk about attack runes, this will be fun! Are you ready?",
	["Salbra:43"] = "Well, then not. Please tell me when you are ready.",
	["Salbra:45"] = "Using attack runes is simple: just right-click on the rune. If it's a rune that needs a target like a missile or healing rune, you need to click on the target on the map or battle list afterwards. Other runes need no target ...",
	["Salbra:46"] = "Just walk to the counter and see if you can hit the monsters from there.",
	["Salbra:48"] = "Sorry, I can only bake you a new rune every 5 minutes!",
	["Salbra:50"] = "Of course! I will now tell you something about healing yourself. Are you ready?",
	["Salbra:52"] = "I wouldn't quit now, because now we're talking about healing. Ready?",
	["Salbra:54"] = "Come on, we're almost done. You see that typiong a spell works also. And now, please select the spell 'exura dis' in your spell list in the general controls menu, OK?",
	["Salbra:56"] = "We're almost done, stay with me please. Drag and drop the spell onto a hotkey on the quickbar that's underneath your game window, OK?",
	["Salbra:58"] = "I didn't hear that! BAM! Now heal yourself! ...",
	["Salbra:59"] = "If it doesn't work, please make sure you have the right settings and enough mana. There's a mana potion in the chest, just in case you need it. ...",
	["Salbra:60"] = "It worked, yes?",
	["Salbra:62"] = "Not? But now you can of course use some healing spells on OTHERS, too. But keep in mind, ONLY A DRUID can HEAL OTHERS with a SPELL. Why would you want this? Well, other players will want to have you in their party if you are a druid! ...",
	["Salbra:63"] = "Now that was about all I had to tell you. Please proceed east and then north through the Gate of Initiates! ...",
	["Salbra:64"] = "Good luck, and find a vocation that suits your style at the 4 vocation trainers: Sorcerer Estrella, Knight Hykrion, Druid Yandur and Paladin Narai! ...",
	["Salbra:65"] = "One more thing: you can always skip this tutorial by saying 'skip tutorial' to any of us here at this festival. Good bye!",
	["Salbra:67"] = "That's easy, you have just learned 'exura dis', an easy healing spell. Now, type in the spell's magic words, 'exura dis', in your chatbar, OK?",
	["Salbra:69"] = "Great, you see that works too! And now please select the spell 'exura dis' in your spell list in the general controls menu, OK?",
	["Salbra:71"] = "Great, now please drag and drop the spell onto a hotkey on the quickbar that's underneath your game window, OK?",
	["Salbra:73"] = "BAM! Now heal yourself! ...",
	["Salbra:74"] = "If it doesn't work, please make sure you have the right settings and enough mana. There's a mana potion in the chest, just in case you need it. ...",
	["Salbra:75"] = "It worked, yes?",
	["Salbra:77"] = "Great! You can of course use some healing spells on OTHERS, too. But keep in mind, ONLY A DRUID can HEAL OTHERS with a SPELL. Why would you want this? Well, other players will want to have you in their party if you are a druid! ...",
	["Salbra:78"] = "Now that was about all I had to tell you. Please proceed east and then north through the Gate of Initiates! ...",
	["Salbra:79"] = "Good luck, and find a vocation that suits your style at the 4 vocation trainers: Sorcerer Estrella, Knight Hykrion, Druid Yandur and Paladin Narai!",
	["Seer:8"] = "Hello, child. Ask, and I will answer with a {question}.",
	["Seer:10"] = "I am {the Destiny Seer}, child. I can tell you your future.",
	["Seer:12"] = "I help all who are lost. All who cannot decide. All who do not know what to choose. Just ask me your {question}.",
	["Seer:16"] = "The vocation trainers live close by. Follow the path to the north and you will reach the square where their houses stand around a lively fountain.",
	["Seer:26"] = "Tell me: Do you like to keep your {distance}, or do you like {close} combat?",
	["Seer:28"] = "Tell me: Do you prefer to fight with {bow} and {spear}, or do you want to cast {magic}?",
	["Seer:30"] = "Your destiny is this: Go seek the {Paladin} Narai on this island to join the ranks of the paladins, noble hunters and rangers of the wild.",
	["Seer:32"] = "Tell me: Do you prefer to {heal} and defend with the power of nature, or cast fire and {death}?",
	["Seer:34"] = "Your destiny is this: Go seek the {druid} Yandur on this island to be taught the ways of the sage healers and powerful masters of natural magic.",
	["Seer:36"] = "Your destiny is this: Go seek the {sorcerer} Estrella on this island to become a sorcerer, a mighty wielder of deathly energies and arcane fire.",
	["Shanoya:6"] = "Hey there! Didn't you visit Tylius first? I don't teach what he does, you know. You'd better go back and talk to him.",
	["Shanoya:8"] = "Hello again. Spears are in the chest, you can open it every 60 seconds. Or do you want me to explain it all again to you?",
	["Shanoya:14"] = "You see, we paladins are the true distance fighter vocation. Nobody covers a long distance like we do! Spears, bow and arrow, throwing stars... you name it, we master it. ...",
	["Shanoya:15"] = "See that chest there? Take some spears from it and aim at the party skeletons. If a spear breaks, you can get a new one from the chest every 60 seconds. ...",
	["Shanoya:16"] = "Drag your spear to your weapon slot, right-click on a monster on the map or battle list, and choose 'attack'. If you mastered the principle, just go to the next tent while I - clean up the mess. <sigh>",
	["TW:book"] = "Brave adventurer,\n\nthe Adventurers Guild bids you welcome as a new hero of the land.\n\nWe are a fellowship which endeavours to help new heroes such as you taking their first steps in a hostile and sometimes confusing world.\nPlease take this adventurer's stone as a gift and first part of the help that we provide.\nYou can use the stone in any greater temple of the main cities of the land to instantly travel to our guild hall.\nThere, we will humbly provide you with some basic services and information.\nThe city guide, whom you should find near the place of your arrival in the city of your choice, will provide you not only with valuable advice but also with directions, so it should be easy to find a temple in any town.\nIf you should ever lose your adventurer's stone you can replace it by talking to a priest in the temple.\nI hope you will  be visiting us soon.\n\nKind regards,\nRotem, Head of the Adventurers Guild",
	["TW:congratulations"] = "Congratulations, initiate! Go to a vocation trainer and choose your destiny!",
	["TW:festivalItems"] = "Your Festival items just miraculously disappeared! In the distance, you hear Tylius chuckle.",
	["TW:level10a"] = "Congratulations to level 10! You should talk to Captain Kurt and head to the mainland now.",
	["TW:level10b"] = "Please leave this dungeon now. Only players below level 10 may hunt here.",
	["TW:level10c"] = "You are ready for the mainland now. Talk to Captain Kurt and choose a city where you'd like to live in.",
	["TW:salbraFull"] = "Sorry, you need to free up some space in your backpack!",
	["TW:seerBye"] = "Goodbye, child.",
	["TW:seerClose"] = "Your destiny is this: go seek the {knight} Hykrion on this island to join the knights and become a noble defender of Tibia, a feared fighter with sword and shield.",
	["Tylius:7"] = "Hello again! Do you want me to explain how distance fighting for mages works again, or did you lose your staff?",
	["Tylius:25"] = "Alright, let's get started! <snaps fingers> Here's your staff! Just drag it from your inventory to your weapon slot to use it. ...",
	["Tylius:26"] = "<chuckles> Have a blast and just visit Shanoya next door to try out mundane distance weapons, too, afterwards.",
	["Tylius:43"] = "<snaps fingers> Here's your staff! Just drag it from your inventory to your weapon slot to use it. ...",
	["Tylius:44"] = "<chuckles> Have a blast and just visit Shanoya next door if you fancy mundane distance weapons, afterwards.",
	["Tylius:46"] = "Sorry, only one staff every 5 minutes per initiate permitted! Festival regulations.",
	["Tylius:48"] = "So you already know your future vocation and are sure you want to skip the tutorial, yes?",
	["Tylius:50"] = "No? <chuckles> OK, we'll proceed as planned, then.",
	["Tylius:52"] = "Alright then. Choose well!",
	["Weaponmaster:2"] = "Hello |PLAYERNAME|! I have already heard about you! As our newest member you are eligible to be granted a weapon of your {choice}!",
	["Weaponmaster:4"] = "You can choose a {daramian mace}, a {steel axe} or a {jagged sword}!",
	["Weaponmaster:6"] = "The first rule of club fighting is: you do not talk about club fighting! But let us ignore this rule for a moment. ...",
	["Weaponmaster:7"] = "The daramian mace is obviously used in the mace fighting style. Maces tend to be a bit more defensive then other weapon category. ...",
	["Weaponmaster:8"] = "This becomes especially interesting when using two handed weapons without the protection of a shield. So shall the daramian mace become your weapon of choice?",
	["Weaponmaster:10"] = "The steel axe suits the style of axe fighters well. Axes tend to be better for attacking then for defense, which becomes most important while using two handed weapons. Do you really want to choose the steel axe as your weapon?",
	["Weaponmaster:12"] = "Sword fighting is a balanced style, not giving up attack power for defense or the other way round. Swords are not as damaging as comparable axes or defensive as comparable maces but does neither share their weaknesses. ...",
	["Weaponmaster:13"] = "Do you want to take the jagged sword as your first weapon?",
	["Weaponmaster:15"] = "And here it is! Your first weapon of knighthood! May it serve you well. Remember this choice does not restrict you to this weapon type. You can train your weapon skills freely as it pleases you.",
	["Weaponmaster:19"] = "Greetings |PLAYERNAME|! Now that you have your weapon, waste no time and seek out adventure. Farewell!",
	["Yandur:6"] = "You did not learn all there is to know at the festival. Come back when you did.",
	["Yandur:105"] = "In short: {Druids} are focused on {ice}, {earth} and healing {magic}. We use {runes}, {spells} and {rods} to hunt our enemies and usually try to avoid body contact. Easy, right?",
	["Yandur:165"] = "Well, anyway |PLAYERNAME|, after having learnt a few basic things about druids, do you think that vocation would be fine for you?",
	["Yandur:169"] = "Are you sure that you have all needed information and are ready to become a druid forever?",
	["Yandur:173"] = "SO BE IT! Let the energy of nature fill you, druid |PLAYERNAME|! Learn the words of your first three spells: 'UTEVO LUX', 'EXURA' and 'EXORI MIN FLAM' ! Light, Light healing and Apprentice's strike. ...",
	["Yandur:174"] = "You may cast it by saying the magic words 'UTEVO LUX', 'EXURA' and ' EXORI MIN FLAM' while you have enough mana. Also, you have earned the right to enter the cellar of this house. What you will find inside the chests there is yours to take. ...",
	["Yandur:175"] = "Equip yourself well and gather some experience in the caves below. You may stay there for a while, but you should leave for the main continent soon. ...",
	["Yandur:176"] = "The captain on the ship to the north will bring you to a city of your choice when you are prepared. Farewell, young druid, and don't hesitate to ask me if you have any questions.",
}
local T = COD.T

COD.STEP = {
	ISLE = 1, -- the Oracle sent the player to the Isle
	FESTIVAL = 2, -- the festival finished or skipped
	VOCATION = 3, -- a master gave the vocation
	SAILED = 4, -- Captain Kurt brought the player to a home city
}
COD.FEST = { NEILL = 1, TYLIUS = 2, SHANOYA = 3, SPELLS = 4, RUNES = 5, HEALING = 6, SKIPPED = 7 }

-- town ids as numbers: lib/tables/town.lua (TOWNS_LIST) loads after the quest libraries
COD.TOWN = 4 -- Island of Destiny
COD.TEMPLE = Position(32091, 32027, 7)

COD.ITEM = {
	SWORD = 17109, -- mean knight sword (Neill)
	STAFF = 17111, -- sorcerer and druid staff (Tylius)
	SPEARS = 17110, -- mean paladin spear (the spear box)
	RUNES = 17512, -- lightest magic missile rune (Salbra)
	SHIELD = 3426, -- studded shield (the box in Neill's tent)
	MEAT = 3577,
	MANA_POTION = 268,
	BAG = 2853,
	STONE = 16277, -- adventurer's stone
	PARCHMENT = 2835,
	CHEST = 2472,
	BOX = 2469,
	HOLE = 8144,
	YANDUR_RUNE = 8091,
	WEAPONS = { mace = 3327, axe = 7773, sword = 7774 }, -- daramian mace, steel axe, jagged sword
}
-- the training items vanish at Kurt (TW CoD)
COD.FESTIVAL_ITEMS = { 17109, 17110, 17111, 17512 }

COD.COOLDOWN = { sword = 5 * 60, staff = 5 * 60, runes = 5 * 60, spears = 60 }
COD.HEALING_DAMAGE = 85 -- Salbra's lesson (TW CoD), never below 1 health

COD.POS = {
	shieldBox = Position(32070, 32024, 7),
	foodChest = Position(32079, 32014, 7),
	spearBox = Position(32085, 32009, 7),
	manaBox = Position(32097, 32010, 7),
	yandurRune = Position(32110, 31999, 7),
	kurtChest = Position(32102, 31963, 6), -- missing on our map: created at startup
	hole = Position(32084, 32017, 8), -- the sorcerer dungeon's way down, missing on our map: created at startup (D-IoD15)
	gate = { Position(32107, 32012, 7), Position(32108, 32012, 7) }, -- the Gate of Initiates
	-- the island (its surface, houses, cellars and dungeons): the level-10 rule only counts here
	isleFrom = Position(32030, 31955, 5),
	isleTo = Position(32160, 32050, 11),
}

-- the cellar door keys by base vocation (door_quest.lua)
COD.DOOR = {
	[VOCATION.BASE_ID.SORCERER] = COD.STORAGE.SorcererDoor,
	[VOCATION.BASE_ID.DRUID] = COD.STORAGE.DruidDoor,
	[VOCATION.BASE_ID.PALADIN] = COD.STORAGE.PaladinDoor,
	[VOCATION.BASE_ID.KNIGHT] = COD.STORAGE.KnightDoor,
}

-- the 16 cellar chests by unique id: one item each, the potion with the weapon or shield, 100 arrows with the bow
-- (TW IoD's lists; which chest holds what is ours, D-IoD10)
COD.CHESTS = {
	[61900] = { { 3375, 1 } }, -- soldier helmet
	[61901] = { { 3359, 1 } }, -- brass armor
	[61902] = { { 3372, 1 } }, -- brass legs
	[61903] = { { 3409, 1 }, { 266, 1 } }, -- steel shield, health potion
	[61907] = { { 3571, 1 } }, -- ranger's cloak
	[61908] = { { 8095, 1 } }, -- ranger legs
	[61909] = { { 3350, 1 }, { 3447, 100 }, { 266, 1 } }, -- bow, arrows, health potion
	[61910] = { { 3277, 1 } }, -- spear
	[61911] = { { 7992, 1 } }, -- mage hat
	[61912] = { { 7991, 1 } }, -- magician's robe
	[61913] = { { 3059, 1 } }, -- spellbook
	[61914] = { { 3074, 1 }, { 268, 1 } }, -- wand of vortex, mana potion
	[61915] = { { 7992, 1 } }, -- mage hat
	[61916] = { { 7991, 1 } }, -- magician's robe
	[61917] = { { 3059, 1 } }, -- spellbook
	[61918] = { { 3066, 1 }, { 268, 1 } }, -- snakebite rod, mana potion
}

-- Kurt's ports: Captain Dreadnought's harbour squares (Dawnport), Thais Peninsula = the pier by Hector the Mentor
-- (D-IoD12); words in the order they are tried ("thais peninsula" before "thais")
COD.PORTS = {
	{ key = "peninsula", words = { "thais peninsula", "hector's peninsula", "hectors peninsula", "peninsula", "hector" }, line = "Kurt:105", town = 8, pos = Position(32476, 32292, 7), name = "Thais Peninsula" },
	{ key = "abdendriel", words = { "ab'dendriel", "abdendriel" }, line = "Kurt:48", town = 5, pos = Position(32734, 31668, 6), name = "Ab'Dendriel" },
	{ key = "ankrahmun", words = { "ankrahmun" }, line = "Kurt:52", town = 10, pos = Position(33092, 32883, 6), name = "Ankrahmun" },
	{ key = "carlin", words = { "carlin" }, line = "Kurt:56", town = 6, pos = Position(32387, 31820, 6), name = "Carlin" },
	{ key = "darashia", words = { "darashia" }, line = "Kurt:60", town = 13, pos = Position(33289, 32481, 6), name = "Darashia" },
	{ key = "edron", words = { "edron" }, line = "Kurt:64", town = 11, pos = Position(33175, 31764, 6), name = "Edron" },
	{ key = "libertybay", words = { "liberty bay" }, line = "Kurt:68", town = 14, pos = Position(32285, 32892, 6), name = "Liberty Bay" },
	{ key = "porthope", words = { "port hope" }, line = "Kurt:72", town = 15, pos = Position(32527, 32784, 6), name = "Port Hope" },
	{ key = "thais", words = { "thais" }, line = "Kurt:76", town = 8, pos = Position(32310, 32210, 6), name = "Thais" },
	{ key = "venore", words = { "venore" }, line = "Kurt:80", town = 9, pos = Position(32954, 32022, 6), name = "Venore" },
}

-- the level-10 rule's delays in ms (TW IoD: 5 and 10 minutes; a test may shorten them)
COD.LEVEL_TEN_DELAYS = { 5 * 60 * 1000, 10 * 60 * 1000 }

-- ------------------------------------------------------------------------------------------------------- state

local function value(player, key)
	return player:getStorageValue(COD.STORAGE[key])
end

function COD.step(player)
	return math.max(value(player, "Questline"), 0)
end

function COD.setStep(player, step)
	player:setStorageValue(COD.STORAGE.Questline, step)
end

function COD.festival(player)
	return math.max(value(player, "Festival"), 0)
end

--- Moves the festival on (never back).
function COD.reachFestival(player, stage)
	if COD.festival(player) < stage then
		player:setStorageValue(COD.STORAGE.Festival, stage)
	end
end

function COD.noVocation(player)
	return player:getVocation():getBaseId() == VOCATION.BASE_ID.NONE
end

local function hasBit(player, key, bit)
	local v = math.max(value(player, key), 0)
	return math.floor(v / 2 ^ bit) % 2 == 1
end

local function setBit(player, key, bit)
	if not hasBit(player, key, bit) then
		player:setStorageValue(COD.STORAGE[key], math.max(value(player, key), 0) + 2 ^ bit)
	end
end

--- The Quest Log reads the festival stage: setting the step again (the same value) refreshes the quest tracker without
--- a "questlog updated" message.
function COD.refresh(player)
	local step = COD.step(player)
	if step > 0 then
		COD.setStep(player, step)
	end
end

-- ------------------------------------------------------------------------------------------------------- items

--- "You have found a studded shield." / "You have found 3 meats." (the form of Canary's quest chests) and the weight in
--- oz.
local function describe(items)
	local parts, weight = {}, 0
	for _, entry in ipairs(items) do
		local itemType = ItemType(entry[1])
		if entry[2] > 1 then
			parts[#parts + 1] = string.format("%d %s", entry[2], itemType:getPluralName())
		elseif itemType:getArticle() ~= "" then
			parts[#parts + 1] = string.format("%s %s", itemType:getArticle(), itemType:getName())
		else
			parts[#parts + 1] = itemType:getName() -- "brass legs" has no article
		end
		weight = weight + itemType:getWeight(itemType:isStackable() and entry[2] or 1) * (itemType:isStackable() and 1 or entry[2])
	end
	local text = parts[1]
	if #parts > 1 then
		text = table.concat(parts, ", ", 1, #parts - 1) .. " and " .. parts[#parts]
	end
	return "You have found " .. text, weight / 100
end

--- Gives the items after a room check for every stack and Canary's weight check (Canary's words); false when nothing
--- was given.
function COD.give(player, items, quiet)
	local message, weight = describe(items)
	local slots = 0
	for _, entry in ipairs(items) do
		slots = slots + (ItemType(entry[1]):isStackable() and math.ceil(entry[2] / 100) or entry[2])
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack or backpack:getEmptySlots(true) < slots then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message .. ", but you have no room to take it.")
		return false
	end
	if not checkWeightAndBackpackRoom(player, weight, message) then
		return false
	end
	for _, entry in ipairs(items) do
		local itemType = ItemType(entry[1])
		if itemType:isStackable() then
			player:addItem(entry[1], entry[2])
		else
			for _ = 1, entry[2] do
				player:addItem(entry[1], itemType:getCharges() > 0 and itemType:getCharges() or 1)
			end
		end
	end
	if not quiet then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message .. ".")
	end
	return true
end

--- No room or capacity for a festival gift: Canary's own refusal (no NPC line records one, except Salbra's).
function COD.noRoom(player)
	player:sendCancelMessage(RETURNVALUE_NOTENOUGHROOM)
end

-- a training item from a festival NPC: only to players without a vocation, one every few minutes (Neill's sword,
-- Tylius' staff, Salbra's runes); returns true when given, false on the cooldown, nil when there was no room
local GIFTS = {
	sword = { key = "SwordTime", items = { { 17109, 1 } } },
	staff = { key = "StaffTime", items = { { 17111, 1 } } },
	runes = { key = "RuneTime", items = { { 17512, 10 } } },
}
function COD.gift(player, kind)
	local gift = GIFTS[kind]
	local last = value(player, gift.key)
	if last > 0 and os.time() - last < COD.COOLDOWN[kind] then
		return false
	end
	local _, weight = describe(gift.items)
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack or backpack:getEmptySlots(true) < 1 or player:getFreeCapacity() / 100 < weight then
		return nil
	end
	for _, entry in ipairs(gift.items) do
		player:addItem(entry[1], entry[2])
	end
	player:setStorageValue(COD.STORAGE[gift.key], os.time())
	return true
end

--- Takes the training items wherever the player carries them; true when any were taken.
function COD.removeFestivalItems(player)
	local any = false
	for _, id in ipairs(COD.FESTIVAL_ITEMS) do
		local count = player:getItemCount(id)
		if count > 0 then
			player:removeItem(id, count)
			any = true
		end
	end
	return any
end

-- ------------------------------------------------------------------------------------------------------- steps

--- The Oracle's "SO BE IT!": to the Isle, its town, the quest started. The player keeps everything.
function COD.toIsle(player)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:setTown(Town(COD.TOWN))
	player:teleportTo(COD.TEMPLE)
	COD.TEMPLE:sendMagicEffect(CONST_ME_TELEPORT)
	COD.setStep(player, COD.STEP.ISLE)
	player:registerEvent("ChildOfDestinyAdvance") -- the level-10 rule (child_of_destiny_events.lua)
end

--- "skip" (Neill) / "skip tutorial" (Tylius): the festival is over for this player.
function COD.skipFestival(player)
	player:setStorageValue(COD.STORAGE.Festival, COD.FEST.SKIPPED)
	if COD.step(player) < COD.STEP.FESTIVAL then
		COD.setStep(player, COD.STEP.FESTIVAL)
	end
end

--- Salbra's last chapter: the festival is finished.
function COD.finishFestival(player)
	player:setStorageValue(COD.STORAGE.Festival, COD.FEST.HEALING)
	if COD.step(player) < COD.STEP.FESTIVAL then
		COD.setStep(player, COD.STEP.FESTIVAL)
	end
end

--- A master's "SO BE IT!": the vocation (skills and magic level stay, D-IoD3), level 8/9 base stats by the formula, the
--- key to the cellar door, step 3.
function COD.becomeVocation(player, vocationId)
	player:setVocation(Vocation(vocationId))
	if LevelStats and LevelStats.check then
		LevelStats.check(player)
	end
	local door = COD.DOOR[Vocation(vocationId):getBaseId()]
	if door then
		player:setStorageValue(door, 1)
	end
	COD.setStep(player, COD.STEP.VOCATION)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
end

--- Kurt's "And off we go!": the training items vanish (TW CoD's message), the new home town and its harbour, step 4,
--- and the account counts as having reached the Mainland (as Captain Dreadnought does).
function COD.sail(player, port)
	if COD.removeFestivalItems(player) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:festivalItems"])
	end
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:setTown(Town(port.town))
	player:teleportTo(port.pos)
	port.pos:sendMagicEffect(CONST_ME_TELEPORT)
	player:setStorageValue(Storage.Dawnport.Mainland, 1)
	COD.setStep(player, COD.STEP.SAILED)
end

-- ------------------------------------------------------------------------------------------------- the places

-- the action id our startup sets on the festival's chests and boxes, Kurt's chest and Yandur's rune (free: Child of
-- Destiny's reserved numbers, no map item has it). The chests and boxes can be moved, picked up and turned in the
-- client's data: our move and rotate callbacks (scripts/quests/child_of_destiny/child_of_destiny_places.lua) refuse
-- that for this id, so nobody can take a gift box away from everyone else.
COD.AID = 44017

local function samePos(a, b)
	return a.x == b.x and a.y == b.y and a.z == b.z
end

local function empty(player, item)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("The %s is empty.", ItemType(item:getId()):getName()))
	return true
end

--- A cellar chest (the used item, unique id 61900-61918): its items once per character (bit uid - 61900 of `Chests`).
--- The item comes from the action: Item(uid) finds a unique item only once its tile was loaded (Canary's map cache).
function COD.onCellarChest(player, item)
	local uid = item and item:getAttribute(ITEM_ATTRIBUTE_UNIQUEID) or 0
	local items = COD.CHESTS[uid]
	if not items then
		return false
	end
	local bit = uid - 61900
	if hasBit(player, "Chests", bit) then
		return empty(player, item)
	end
	if COD.give(player, items) then
		setBit(player, "Chests", bit)
	end
	return true
end

--- Kurt's chest: a bag with the adventurer's stone and the Adventurers' Guild's letter (TibiaWiki "New Hero (Book)"),
--- once per character.
local function kurtChest(player, item)
	if value(player, "StoneChest") == 1 then
		return empty(player, item)
	end
	local weight = ItemType(COD.ITEM.BAG):getWeight() + ItemType(COD.ITEM.STONE):getWeight() + ItemType(COD.ITEM.PARCHMENT):getWeight()
	if not checkWeightAndBackpackRoom(player, weight / 100, "You have found a bag") then
		return true
	end
	local bag = player:addItem(COD.ITEM.BAG, 1)
	if not bag then
		return true
	end
	bag:addItem(COD.ITEM.STONE, 1)
	local letter = bag:addItem(COD.ITEM.PARCHMENT, 1)
	if letter then
		letter:setAttribute(ITEM_ATTRIBUTE_TEXT, T["TW:book"])
	end
	player:setStorageValue(COD.STORAGE.StoneChest, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a bag.")
	return true
end

--- The festival's chests and boxes, Kurt's chest, Yandur's rune (by the square of the used item).
function COD.onPlace(player, item)
	local pos = item:getPosition()
	local id = item:getId()
	if samePos(pos, COD.POS.shieldBox) and id == COD.ITEM.CHEST then
		-- a studded shield for a player without a vocation who carries none (D-IoD24)
		if not COD.noVocation(player) or player:getItemCount(COD.ITEM.SHIELD) > 0 then
			return empty(player, item)
		end
		COD.give(player, { { COD.ITEM.SHIELD, 1 } })
		return true
	elseif samePos(pos, COD.POS.foodChest) and id == COD.ITEM.CHEST then
		if hasBit(player, "Boxes", 1) then
			return empty(player, item)
		end
		if COD.give(player, { { COD.ITEM.MEAT, 3 } }) then
			setBit(player, "Boxes", 1)
		end
		return true
	elseif samePos(pos, COD.POS.spearBox) and id == COD.ITEM.BOX then
		local last = value(player, "SpearTime")
		if not COD.noVocation(player) or (last > 0 and os.time() - last < COD.COOLDOWN.spears) then
			return empty(player, item)
		end
		if COD.give(player, { { COD.ITEM.SPEARS, 3 } }) then
			player:setStorageValue(COD.STORAGE.SpearTime, os.time())
		end
		return true
	elseif samePos(pos, COD.POS.manaBox) and id == COD.ITEM.BOX then
		if hasBit(player, "Boxes", 2) then
			return empty(player, item)
		end
		if COD.give(player, { { COD.ITEM.MANA_POTION, 1 } }) then
			setBit(player, "Boxes", 2)
		end
		return true
	elseif samePos(pos, COD.POS.kurtChest) and id == COD.ITEM.CHEST then
		return kurtChest(player, item)
	elseif samePos(pos, COD.POS.yandurRune) and id == COD.ITEM.YANDUR_RUNE then
		-- Yandur's everlasting healing rune: to full health, anyone, any time (D-IoD19)
		player:addHealth(player:getMaxHealth() - player:getHealth())
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
		return true
	end
	return false
end

--- The Gate of Initiates (32107-32108,32012): northwards after the festival the congratulation (TW CoD), once; then
--- (or with a vocation) the way back south is closed (D-IoD8). Staff walk freely.
function COD.onGate(player, position, fromPosition)
	if player:getGroup():getAccess() then
		return
	end
	if fromPosition.y > position.y then
		if COD.step(player) >= COD.STEP.FESTIVAL and value(player, "Gate") ~= 1 then
			player:setStorageValue(COD.STORAGE.Gate, 1)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:congratulations"])
		end
	elseif fromPosition.y < position.y then
		if value(player, "Gate") == 1 or not COD.noVocation(player) then
			player:teleportTo(fromPosition, true)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["Ours:gate:1"])
		end
	end
end

--- At startup: Kurt's chest and the sorcerer dungeon's hole (both missing on our map), the action id on the festival's
--- chests and boxes, Kurt's chest and Yandur's rune.
function COD.startup()
	local function ensure(pos, id)
		local tile = Tile(pos)
		if not tile then
			logger.warn("[ChildOfDestiny] no tile at {}", pos:toString())
			return nil
		end
		return tile:getItemById(id) or Game.createItem(id, 1, pos)
	end
	ensure(COD.POS.hole, COD.ITEM.HOLE)
	for _, place in ipairs({ { COD.POS.shieldBox, COD.ITEM.CHEST }, { COD.POS.foodChest, COD.ITEM.CHEST }, { COD.POS.spearBox, COD.ITEM.BOX }, { COD.POS.manaBox, COD.ITEM.BOX }, { COD.POS.kurtChest, COD.ITEM.CHEST }, { COD.POS.yandurRune, COD.ITEM.YANDUR_RUNE } }) do
		local item = place[1] == COD.POS.kurtChest and ensure(place[1], place[2]) or (Tile(place[1]) and Tile(place[1]):getItemById(place[2]))
		if item then
			item:setActionId(COD.AID)
		else
			logger.warn("[ChildOfDestiny] item {} not found at {}", place[2], place[1]:toString())
		end
	end
end

-- ------------------------------------------------------------------------------------------------- level 10

function COD.onIsle(pos)
	return pos.x >= COD.POS.isleFrom.x and pos.x <= COD.POS.isleTo.x and pos.y >= COD.POS.isleFrom.y and pos.y <= COD.POS.isleTo.y and pos.z >= COD.POS.isleFrom.z and pos.z <= COD.POS.isleTo.z
end

--- In one of the Isle's dungeons (below the cellars)? (public so a test can stand in for it)
function COD.inDungeon(player)
	local pos = player:getPosition()
	return pos.z >= 9 and COD.onIsle(pos)
end

--- Level 10 on the Isle (TW IoD): the first message at once; after 5 minutes, still in a dungeon, the second; after 10
--- minutes, still in a dungeon, the third and out to the temple. Once per character.
function COD.onLevelTen(player)
	if value(player, "LevelTen") == 1 or not COD.onIsle(player:getPosition()) then
		return false
	end
	player:setStorageValue(COD.STORAGE.LevelTen, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:level10a"])
	local playerId = player:getId()
	addEvent(function()
		local p = Player(playerId)
		if p and COD.inDungeon(p) then
			p:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:level10b"])
		end
	end, COD.LEVEL_TEN_DELAYS[1])
	addEvent(function()
		local p = Player(playerId)
		if p and COD.inDungeon(p) then
			p:teleportTo(COD.TEMPLE)
			COD.TEMPLE:sendMagicEffect(CONST_ME_TELEPORT)
			p:sendTextMessage(MESSAGE_EVENT_ADVANCE, T["TW:level10c"])
		end
	end, COD.LEVEL_TEN_DELAYS[2])
	return true
end

-- ------------------------------------------------------------------------------------------------- the Quest Log

local function done(player, stage)
	local f = COD.festival(player)
	return (f >= stage and f ~= COD.FEST.SKIPPED) and "done" or "not yet"
end

--- "The Festival of Initiates" (our own words, D-IoD18).
function COD.festivalLog(player)
	if COD.step(player) >= COD.STEP.FESTIVAL then
		return COD.festival(player) == COD.FEST.SKIPPED and "You skipped the festival tour." or "You finished the festival."
	end
	return "You came to the Isle of Destiny to choose your vocation.\n\nThe Festival of Initiates in the tents near the temple shows how each vocation fights. Neill, in front of the first tent, starts the tour.\n\n"
		.. string.format("Close combat (Neill): %s\nStaff (Tylius): %s\nDistance (Shanoya): %s\nSpells (Salbra): %s\nRunes (Salbra): %s\nHealing (Salbra): %s", done(player, COD.FEST.NEILL), done(player, COD.FEST.TYLIUS), done(player, COD.FEST.SHANOYA), done(player, COD.FEST.SPELLS), done(player, COD.FEST.RUNES), done(player, COD.FEST.HEALING))
		.. "\n\nIf you already know your vocation, say \"skip tutorial\" to Neill or Tylius."
end

local MASTERS = {
	[VOCATION.BASE_ID.SORCERER] = "Sorcerer Estrella",
	[VOCATION.BASE_ID.DRUID] = "Druid Yandur",
	[VOCATION.BASE_ID.PALADIN] = "Paladin Narai",
	[VOCATION.BASE_ID.KNIGHT] = "Knight Hykrion",
}

--- "Choose Your Vocation" (our own words, D-IoD18).
function COD.vocationLog(player)
	local step = COD.step(player)
	if step >= COD.STEP.SAILED then
		return string.format("Captain Kurt brought you to %s. Your adventure begins!", player:getTown():getName())
	elseif step == COD.STEP.VOCATION then
		local base = player:getVocation():getBaseId()
		local text = string.format("You are a %s now.\n\nYour equipment waits in the chests in the cellar of %s's house.", Vocation(base):getName():lower(), MASTERS[base] or "your master")
		if base == VOCATION.BASE_ID.KNIGHT then
			text = text .. " The Weaponmaster down there gives you your first weapon."
		end
		return text .. "\n\nWhen you are ready, ask Captain Kurt for a passage. His ship lies north of the houses. Take your adventurer's stone from the chest on his ship first."
	end
	return "Talk to one of the four masters. Their houses stand around the fountain north of the festival: Knight Hykrion, Paladin Narai, Sorcerer Estrella and Druid Yandur.\n\nNot sure? Ask the Destiny Seer in the last tent."
end

-- ------------------------------------------------------------------------------------------------------ routes

local route = IsleOfDestiny.route

local function noVocation(player)
	return COD.noVocation(player)
end

-- the greeting of a master to a player without a vocation who did not finish the festival (Estrella:6, the same text
-- at Yandur's; D-IoD5): the talk ends
local function masterGreet(player)
	if COD.noVocation(player) and COD.step(player) < COD.STEP.FESTIVAL then
		return T["Estrella:6"], nil, true
	end
	return nil
end

-- Neill: the welcome (N3), then by stage; "skip" in every tour question and at any time; the sword with the last tour
-- line and on request (D-IoD6, D-IoD7)
do
	local skip = { words = { "skip" }, text = T["Neill:46"], next = "skip", need = noVocation }
	local function giveSword(npc, player)
		local given = COD.gift(player, "sword")
		if given == false then
			return T["Neill:44"]
		elseif given == nil then
			COD.noRoom(player)
			return false -- no sword handed over: he says nothing
		end
	end
	route["Neill"] = {
		greet = function(player)
			if not COD.noVocation(player) or COD.festival(player) >= COD.FEST.TYLIUS then
				return T["Neill:13"]
			elseif COD.festival(player) == COD.FEST.NEILL then
				return { T["Neill:10"], T["Neill:11"] }
			end
			return nil
		end,
		states = {
			f1 = { answers = { skip } },
			f2 = { answers = { skip } },
			f3 = { answers = { skip } },
			f4 = { answers = { skip } },
			skip = { answers = {
				{ words = { "yes" }, text = T["Neill:48"], action = function(npc, player)
					COD.skipFestival(player)
				end },
				{ words = { "no" }, pass = true },
			} },
		},
		after = {
			f4 = function(npc, player)
				if COD.noVocation(player) then
					-- no room: Canary's refusal; the lesson counts, "sword" gives one later
					if COD.gift(player, "sword") == nil then
						COD.noRoom(player)
					end
					COD.reachFestival(player, COD.FEST.NEILL)
					COD.refresh(player)
				end
			end,
		},
		entries = {
			skip,
			{ words = { "sword" }, text = T["Neill:42"], need = function(player)
				return COD.noVocation(player) and COD.festival(player) >= COD.FEST.NEILL
			end, action = giveSword },
		},
	}
end

-- Tylius: the staff after his lesson ("Ready for the staff?"), "staff" later, "skip tutorial"
do
	local skip = { words = { "skip tutorial", "skip" }, text = T["Tylius:48"], next = "skip", need = noVocation }
	local function giveStaff(npc, player)
		local given = COD.gift(player, "staff")
		COD.reachFestival(player, COD.FEST.TYLIUS)
		COD.refresh(player)
		if given == nil then
			COD.noRoom(player)
			return false -- no staff handed over: he says nothing ("staff" gives one later)
		end
	end
	route["Tylius"] = {
		greet = function(player)
			if not COD.noVocation(player) or COD.festival(player) >= COD.FEST.TYLIUS then
				return T["Tylius:7"]
			end
			return nil
		end,
		states = {
			ready = { answers = {
				{ words = { "ready", "yes" }, text = { T["Tylius:25"], T["Tylius:26"] }, need = noVocation, action = giveStaff },
			} },
			skip = { answers = {
				{ words = { "yes" }, text = T["Tylius:52"], action = function(npc, player)
					COD.skipFestival(player)
				end },
				{ words = { "no" }, text = T["Tylius:50"] },
			} },
		},
		after = {
			intro = function(npc, player, answer)
				if table.contains(answer.words, "yes") and COD.noVocation(player) then
					return "ready"
				end
			end,
		},
		entries = {
			skip,
			{ words = { "staff" }, text = { T["Tylius:43"], T["Tylius:44"] }, need = function(player)
				return COD.noVocation(player) and COD.festival(player) >= COD.FEST.TYLIUS
			end, action = function(npc, player)
				local given = COD.gift(player, "staff")
				if given == false then
					return T["Tylius:46"]
				elseif given == nil then
					COD.noRoom(player)
					return false
				end
			end },
		},
	}
end

-- Shanoya: not before Tylius; her lesson moves the festival on
route["Shanoya"] = {
	greet = function(player)
		local f = COD.festival(player)
		if COD.noVocation(player) and f < COD.FEST.TYLIUS then
			return T["Shanoya:6"], nil, true
		elseif not COD.noVocation(player) or f >= COD.FEST.SHANOYA then
			return T["Shanoya:8"], "intro"
		end
		return nil
	end,
	states = {
		-- "yes / again" (CipSoft): "again" is also one of her keywords, so the route answers it here to count the
		-- lesson; the question stays for a "yes" after it
		intro = { answers = {
			{ words = { "again" }, text = { T["Shanoya:14"], T["Shanoya:15"], T["Shanoya:16"] }, next = "intro", action = function(npc, player)
				COD.reachFestival(player, COD.FEST.SHANOYA)
				COD.refresh(player)
			end },
		} },
	},
	after = {
		intro = function(npc, player, answer)
			if table.contains(answer.words, "yes") then
				COD.reachFestival(player, COD.FEST.SHANOYA)
				COD.refresh(player)
			end
		end,
	},
}

-- Salbra: three chapters (spells, runes, healing), each answer of hers by the transcript (state names ours)
do
	local function ok(...)
		return { ... }
	end
	local function giveRunes(npc, player)
		if not COD.noVocation(player) then
			return nil, "c2done"
		end
		local given = COD.gift(player, "runes")
		if given == false then
			return T["Salbra:48"], "c2done"
		elseif given == nil then
			return T["TW:salbraFull"], "c2done"
		end
		COD.reachFestival(player, COD.FEST.RUNES)
		COD.refresh(player)
	end
	local function hurt(npc, player)
		local damage = math.min(COD.HEALING_DAMAGE, player:getHealth() - 1)
		if damage > 0 then
			player:addHealth(-damage)
			player:getPosition():sendMagicEffect(CONST_ME_DRAWBLOOD)
		end
	end
	local function finish(npc, player)
		COD.finishFestival(player)
	end
	local function chapterOne(npc, player)
		COD.reachFestival(player, COD.FEST.SPELLS)
		COD.refresh(player)
	end
	route["Salbra"] = {
		greet = function(player)
			local f = COD.festival(player)
			if COD.noVocation(player) and f < COD.FEST.SHANOYA then
				return T["Salbra:6"], nil, true
			elseif COD.noVocation(player) and f == COD.FEST.SHANOYA then
				return { T["Salbra:16"], T["Salbra:17"] }, "c1"
			elseif COD.noVocation(player) and f == COD.FEST.SPELLS then
				return T["Salbra:12"], "c1done"
			end
			return T["Salbra:14"], "c2done"
		end,
		states = {
			-- chapter 1: spells
			c1 = { answers = {
				{ words = { "ready", "yes" }, text = ok(T["Salbra:19ready"], T["Salbra:20"], T["Salbra:21"]), next = "c1a" },
				{ words = { "no" }, text = ok(T["Salbra:19no"], T["Salbra:20"], T["Salbra:21"]), next = "c1a" },
			} },
			c1a = { answers = {
				{ words = { "ready", "yes", "ok" }, text = T["Salbra:33"], next = "c1b" },
				{ words = { "no" }, text = T["Salbra:23"], next = "c1b" },
			} },
			c1b = { answers = {
				{ words = { "ok", "yes" }, text = T["Salbra:35"], next = "c1c" },
				{ words = { "no" }, text = T["Salbra:25"], next = "c1c" },
			} },
			c1c = { answers = {
				{ words = { "ok", "yes" }, text = T["Salbra:37"], next = "c1d" },
				{ words = { "no" }, text = T["Salbra:27"], next = "c1d" },
			} },
			c1d = { answers = {
				{ words = { "ok", "yes" }, text = T["Salbra:39"], next = "c1done", action = chapterOne },
				{ words = { "no" }, text = T["Salbra:29"], next = "c1done", action = chapterOne },
			} },
			c1done = { answers = {
				{ words = { "again" }, text = T["Salbra:31"], next = "c1a" },
				{ words = { "proceed" }, text = T["Salbra:41"], next = "c2" },
			} },
			-- chapter 2: attack runes
			c2 = { answers = {
				{ words = { "no" }, text = T["Salbra:43"], next = "c2" },
				{ words = { "ready", "yes", "again" }, text = ok(T["Salbra:45"], T["Salbra:46"]), next = "c2done", action = giveRunes },
			} },
			c2done = { answers = {
				{ words = { "again" }, text = ok(T["Salbra:45"], T["Salbra:46"]), next = "c2done", action = giveRunes },
				{ words = { "proceed" }, text = T["Salbra:50"], next = "c3" },
			} },
			-- chapter 3: healing (she hurts the player 85, never below 1 health)
			c3 = { answers = {
				{ words = { "ready", "yes" }, text = T["Salbra:67"], next = "c3b" },
				{ words = { "no" }, text = T["Salbra:52"], next = "c3a" },
			} },
			c3a = { answers = {
				{ words = { "ready", "yes" }, text = T["Salbra:67"], next = "c3b" },
				{ words = { "no" }, text = T["Salbra:54"], next = "c3c" },
			} },
			c3b = { answers = {
				{ words = { "ok", "yes" }, text = T["Salbra:69"], next = "c3c" },
				{ words = { "no" }, text = T["Salbra:54"], next = "c3c" },
			} },
			c3c = { answers = {
				{ words = { "ok", "yes" }, text = T["Salbra:71"], next = "c3d" },
				{ words = { "no" }, text = T["Salbra:56"], next = "c3d" },
			} },
			c3d = { answers = {
				{ words = { "ok", "yes" }, text = ok(T["Salbra:73"], T["Salbra:74"], T["Salbra:75"]), next = "c3e", action = hurt },
				{ words = { "no" }, text = ok(T["Salbra:58"], T["Salbra:59"], T["Salbra:60"]), next = "c3e", action = hurt },
			} },
			c3e = { answers = {
				{ words = { "yes" }, text = ok(T["Salbra:77"], T["Salbra:78"], T["Salbra:79"]), action = finish },
				{ words = { "no" }, text = ok(T["Salbra:62"], T["Salbra:63"], T["Salbra:64"], T["Salbra:65"]), action = finish },
			} },
		},
	}
end

-- the four masters: the greeting before the festival, the ways to the vocation (D-IoD11, D-IoD21)
local function becomes(vocationId)
	return function(npc, player)
		COD.becomeVocation(player, vocationId)
	end
end

route["Sorcerer Estrella"] = {
	greet = masterGreet,
	states = {
		q5 = { answers = { { words = { "yes" }, text = T["Estrella:109"], next = "sure", need = noVocation } } },
		sure = { answers = { { words = { "yes" }, text = T["Estrella:111"], next = "announce", need = noVocation } } },
		announce = { answers = {
			{ words = { "yes" }, text = { T["Estrella:113"], T["Estrella:114"], T["Estrella:115"], T["Estrella:116"] }, need = noVocation, action = becomes(VOCATION.ID.SORCERER) },
			{ words = { "no" }, pass = true },
		} },
	},
}

route["Druid Yandur"] = {
	greet = masterGreet,
	states = {
		lecture = { answers = { { words = { "short" }, text = T["Yandur:105"], next = "shortq" } } },
		shortq = { answers = { { words = { "yes", "no" }, text = T["Yandur:165"], next = "q6" } } },
		sure = { answers = { { words = { "yes" }, text = { T["Yandur:173"], T["Yandur:174"], T["Yandur:175"], T["Yandur:176"] }, need = noVocation, action = becomes(VOCATION.ID.DRUID) } } },
	},
}

route["Knight Hykrion"] = {
	greet = masterGreet,
	states = {
		choice = { answers = { { words = { "knighthood" }, text = T["Hykrion:101"], next = "sure" } } },
		q5 = { answers = { { words = { "yes" }, text = T["Hykrion:101"], next = "sure" } } },
		lecture = { answers = { { words = { "short" }, text = T["Hykrion:111"], next = "shortq" } } },
		shortq = { answers = {
			{ words = { "yes" }, text = T["Hykrion:107"], next = "choice" },
			{ words = { "no" }, text = T["Hykrion:165"] },
		} },
		sure = { answers = {
			{ words = { "yes" }, text = { T["Ours:Hykrion:1"], T["Ours:Hykrion:2"], T["Ours:Hykrion:3"], T["Ours:Hykrion:4"] }, need = noVocation, action = becomes(VOCATION.ID.KNIGHT) },
			{ words = { "no" }, pass = true },
		} },
	},
}

route["Paladin Narai"] = {
	greet = masterGreet,
	states = {
		shortq = { answers = { { words = { "yes" }, text = T["Narai:175"], next = "turn" } } },
		turn = { answers = { { words = { "yes" }, text = { T["Ours:Narai:1"], T["Ours:Narai:2"], T["Ours:Narai:3"], T["Ours:Narai:4"] }, need = noVocation, action = becomes(VOCATION.ID.PALADIN) } } },
	},
}

-- the Weaponmaster (knights' cellar): one weapon per knight (D-IoD23)
do
	local function isKnight(player)
		return player:getVocation():getBaseId() == VOCATION.BASE_ID.KNIGHT
	end
	local function take(kind)
		return function(npc, player)
			if not COD.give(player, { { COD.ITEM.WEAPONS[kind], 1 } }, true) then
				return false -- Canary's room/weight message was sent; he says nothing
			end
			player:setStorageValue(COD.STORAGE.Weapon, 1)
		end
	end
	local states = {}
	for kind in pairs(COD.ITEM.WEAPONS) do
		states["confirm_" .. kind] = { answers = {
			{ words = { "yes" }, text = T["Weaponmaster:15"], need = isKnight, action = take(kind) },
			{ words = { "no" }, pass = true },
		} }
	end
	route["Weaponmaster"] = {
		greet = function(player)
			if value(player, "Weapon") == 1 then
				return T["Weaponmaster:19"], nil, true
			end
			return T["Weaponmaster:2"]
		end,
		states = states,
		entries = {
			{ words = { "choice" }, text = T["Weaponmaster:4"] },
			{ words = { "daramian mace", "mace" }, text = { T["Weaponmaster:6"], T["Weaponmaster:7"], T["Weaponmaster:8"] }, next = "confirm_mace" },
			{ words = { "steel axe", "axe" }, text = T["Weaponmaster:10"], next = "confirm_axe" },
			{ words = { "jagged sword", "sword" }, text = { T["Weaponmaster:12"], T["Weaponmaster:13"] }, next = "confirm_sword" },
		},
	}
end

-- Captain Kurt: the stone first, then the passage to a home city (D-IoD12, D-IoD13, D-IoD25)
do
	local function hasVocation(player)
		return not COD.noVocation(player)
	end
	local states = {
		greet = { answers = {
			{ words = { "yes", "passage", "sail", "travel" }, text = T["Kurt:103"], next = "city" },
			{ words = { "no" }, text = T["Kurt:96"], next = "learn" },
		}, any = { text = T["Kurt:101"] } },
		learn = { answers = {
			{ words = { "no" }, text = { T["Kurt:98"], T["Kurt:99"] }, next = "city" },
			{ words = { "yes" }, pass = true },
		} },
		city = { answers = {} },
	}
	for _, port in ipairs(COD.PORTS) do
		table.insert(states.city.answers, { words = port.words, text = T[port.line], next = "confirm_" .. port.key, need = hasVocation })
		states["confirm_" .. port.key] = { answers = {
			-- close: the player is gone, so the talk ends (no walk-away line after "And off we go!")
			{ words = { "yes" }, text = T["Kurt:109"], need = hasVocation, close = true, action = function(npc, player)
				COD.sail(player, port)
			end },
			{ words = { "no" }, text = T["Kurt:107"], next = "city" },
		} }
	end
	route["Captain Kurt"] = {
		greet = function(player)
			if COD.noVocation(player) then
				return nil -- N3: Kurt:6
			elseif value(player, "StoneChest") ~= 1 then
				return T["Kurt:4"], nil, true
			end
			return T["Kurt:8"], "greet"
		end,
		states = states,
		entries = {
			{ words = { "passage", "sail", "travel" }, text = T["Kurt:12"], need = COD.noVocation },
			{ words = { "passage", "sail", "travel" }, text = T["Kurt:103"], next = "city", need = hasVocation },
		},
	}
end
