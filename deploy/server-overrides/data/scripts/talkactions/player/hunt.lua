-- TibiaOT: !hunt shows a character's Moon Hunts (data/libs/systems/moon_hunts.lua): the running hunts with their
-- kills, the rank, the Moon Marks. The hunts are taken, claimed and dropped at Orion in the Adventurers' Guild.
local hunt = TalkAction("!hunt")

function hunt.onSay(player, words, param)
	player:showTextDialog(9604, MoonHunts.statusText(player))
	return true
end

hunt:groupType("normal")
hunt:register()
