-- Koshei the Deathless Quest: the quest bookcase in Darashia's library (33219,32401,5; action id 40532 set at startup
-- from startup/tables/item.lua). TibiaOT (P0-E, 2026-10-05): no map item carried 40532, so the pages could never be
-- found; the bag held only page 2 as a "document" and the storage was set without a value (taken again and again).
-- TibiaWiki "Famous Inhabitants of Darashia I/II/III (Book)" (revisions of 2023-07-28): three wrinkled parchments in
-- a bag, once per character.
local PAGES = {
	{
		name = "Famous Inhabitants of Darashia, Page 1",
		text = [[
PAGE 1

Famous inhabitants of Darashia

<You have found this very old book that seems out of place among the other books.
As you leaf through the yellowed pages you see the description of a person on each left side and the painted portrait of this person on the right side. One person catches your attention. Not only does he have an inappropriate title, also his appearance is strange - on the one hand, he looks friendly, almost funny - on the other hand, his eyes seem to look directly into your soul. Eye-catching is the amulet he is wearing. You read the following and feel very uncomfortable with the portrait staring at you. You tear out those two pages and take them with you after having made sure nobody is watching you.>]],
	},
	{
		name = "Famous Inhabitants of Darashia, Page 2",
		text = [[
PAGE 2

Lord Koshei the Curious
-_-_-_-_-_-_-_-_-_-_-_-

Date of birth: unknown
Age: unknown
Hometown: unknown
Date of death: unknown

There are not many things known about this man. He appeared out of nowhere and lived here for nearly ten years. Even though he was communicative, he never told anything about his profession or what he did for a living. First he lived in Darashia 2, Flat 11 for about two years. During that time he was roaming around, travelling the lands of Darama and often visiting the Bath of Dreams and the minotaur pyramid in the North.
Then it was discovered that he had built a tower south of the mountains. It is unexplained how he managed to do that because no one has been seen to help him. Anyway, the remains of his tower are still there. ...]],
	},
	{
		name = "Famous Inhabitants of Darashia, Page 3",
		text = [[
PAGE 3

...He often paid Drefia a visit which was a blooming haven during this time. Rumour has it that he has something to do with it turning into an undead city. These rumours are mainly based on his interest in the pyramid to the north, which is known to have been created by the bonelord race. Needless to say that these creatures are also linked with the appearance of undead creatures.
His interceders say that he was always a man of belief that never had anything evil in mind. He was often seen in the crypta of Darashia to pray to the gods.
As quickly as he had come, as quickly he disappeared and was never seen again.]],
	},
}
local PARCHMENT, BAG = 4846, 2853
local STORAGE = Storage.Quest.U8_1.KosheiTheDeathless.PagesBag

local kosheiBag = Action()
function kosheiBag.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(STORAGE) == 1 then
		QuestChest.empty(player, item.itemid)
		return true
	end
	local bag = Game.createItem(BAG, 1)
	for i = #PAGES, 1, -1 do -- a container puts what it gets first: page 1 ends up on top
		local page = bag:addItem(PARCHMENT, 1)
		if page then
			page:setAttribute(ITEM_ATTRIBUTE_NAME, PAGES[i].name)
			page:setAttribute(ITEM_ATTRIBUTE_TEXT, PAGES[i].text)
		end
	end
	local what = QuestChest.describe(BAG)
	if player:addItemEx(bag) ~= RETURNVALUE_NOERROR then
		if player:getFreeCapacity() < bag:getWeight() then
			QuestChest.tooHeavy(player, what, bag:getWeight() / 100)
		else
			QuestChest.noRoom(player, what)
		end
		return true
	end
	player:setStorageValue(STORAGE, 1)
	QuestChest.found(player, what)
	return true
end

kosheiBag:aid(40532)
kosheiBag:register()
