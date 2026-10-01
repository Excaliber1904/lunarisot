-- TibiaOT: /moonhunts (gamemasters) - Moon Hunts support and playtests (data/libs/systems/moon_hunts.lua):
--   /moonhunts <name>, finish        the character's running hunts get all their kills (then claim at Orion)
--   /moonhunts <name>, marks <n>     adds Moon Marks to spend and earned (a minus takes them), logged as a GM line
--                                    in lunaris_hunts_log; a new rank is told and recorded like an earned one
local moonhunts = TalkAction("/moonhunts")

local USAGE = "Use: /moonhunts <name>, finish  or  /moonhunts <name>, marks <amount>"

function moonhunts.onSay(player, words, param)
	logCommand(player, words, param)
	local parts = param:split(",")
	local name = parts[1] and parts[1]:trim() or ""
	local action = parts[2] and parts[2]:trim():lower() or ""
	local target = name ~= "" and Player(name)
	if not target then
		player:sendTextMessage(MESSAGE_FAILURE, name == "" and USAGE or (name .. " is not online."))
		return true
	end
	local ok, text
	if action == "finish" then
		ok, text = MoonHunts.gmFinish(target)
	else
		local amount = tonumber(action:match("^marks%s+(%-?%d+)$") or (action == "marks" and parts[3] and parts[3]:trim()) or "")
		if not amount then
			player:sendTextMessage(MESSAGE_FAILURE, USAGE)
			return true
		end
		ok, text = MoonHunts.gmMarks(target, math.floor(amount), player:getName())
	end
	player:sendTextMessage(ok and MESSAGE_ADMINISTRATOR or MESSAGE_FAILURE, text)
	return true
end

moonhunts:separator(" ")
moonhunts:groupType("gamemaster")
moonhunts:register()
