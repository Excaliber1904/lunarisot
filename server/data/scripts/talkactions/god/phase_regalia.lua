-- LunarisOT (C4, 2026-10-07): /regalia (god) - the Phase Regalia for playtests and support
-- (data/libs/systems/phase_regalia.lua, deploy/quests/phase-regalia.md):
--   /regalia list                 the 26 pieces, their ids and whether each can drop now
--   /regalia chance <name>        the character's chance now (and the fights without a piece behind it)
--   /regalia give <piece name>    the piece into your backpack: no finder's line, no ledger row, no message; its Look says
--                                 "Given by a gamemaster."
-- The art rounds (C4b, 2026-10-07; the owner's R11): a piece drops only once the owner has approved its round's
-- pictures, and only while the outdated-client check is on (S1's D-S1.3). Kept in the database (a restart keeps them):
--   /regalia rounds                                   every switch, who set it and when
--   /regalia round <set> <armor|weapons> <on|off>     e.g. /regalia round zenith armor on (after the owner's OK)
--   /regalia clientcheck <on|off>                     on once clients without the 26 objects are refused at login
local regalia = TalkAction("/regalia")

local USAGE = "Use: /regalia list, chance <name>, give <piece name>, rounds, round <set> <armor|weapons> <on|off>, clientcheck <on|off>"

local function switchLine(PR, name)
	local switch = PR.switches[name]
	local state = PR.switchOn(name) and "on" or "off"
	if switch and switch.at and switch.at > 0 then
		state = string.format("%s (set by %s on %s)", state, switch.by ~= "" and switch.by or "?", os.date("%Y-%m-%d %H:%M", switch.at))
	end
	return string.format("%s: %s", name, state)
end

local function setSwitch(player, PR, name, word)
	if word ~= "on" and word ~= "off" then
		player:sendTextMessage(MESSAGE_FAILURE, USAGE)
		return
	end
	local ok, why = PR.setSwitch(name, word == "on", player:getName())
	if ok then
		local note = ""
		if name == PR.CLIENT_CHECK and word == "off" then
			note = " No piece drops now, whatever the rounds say."
		elseif name == PR.CLIENT_CHECK then
			-- the owner's R12: Lua cannot see the Market rows, so the order is said here
			note = " Check that the pieces have their Market rows back on the server (S2, R12): without them a piece cannot be sold or stowed."
		elseif name ~= PR.CLIENT_CHECK and word == "on" then
			note = string.format(" %d pieces can drop now.", #PR.droppable())
		end
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("%s is %s.%s", name, word, note))
	elseif why == "client-check" then
		player:sendTextMessage(MESSAGE_FAILURE, "No round goes on before the client check: first /regalia clientcheck on, once clients without the 26 objects are refused at login.")
	elseif why == "unknown" then
		player:sendTextMessage(MESSAGE_FAILURE, "No round called " .. name .. ". /regalia rounds lists them.")
	else
		player:sendTextMessage(MESSAGE_FAILURE, name .. " could not be saved: it stays " .. (PR.switchOn(name) and "on" or "off") .. ".")
	end
end

function regalia.onSay(player, words, param)
	logCommand(player, words, param)
	local PR = PhaseRegalia
	local verb, rest = param:match("^%s*(%S+)%s*(.-)%s*$")
	verb = verb and verb:lower() or ""
	if verb == "list" then
		local have, can, lines = 0, {}, {}
		for _, piece in ipairs(PR.droppable()) do
			can[piece.name] = true
		end
		for _, piece in ipairs(PR.PIECE_LIST) do
			if piece.id then
				have = have + 1
			end
			lines[#lines + 1] = string.format("%s (%s, %s)%s%s", piece.name, piece.set, piece.perk, piece.id and (" id " .. piece.id) or "", can[piece.name] and ", drops" or "")
		end
		local dropping = 0
		for _ in pairs(can) do
			dropping = dropping + 1
		end
		player:showTextDialog(2821, string.format("Phase Regalia: %d of 26 pieces exist in the game, %d can drop now.\n\n%s", have, dropping, table.concat(lines, "\n")))
		return true
	elseif verb == "chance" then
		local target = rest ~= "" and Player(rest) or nil
		if not target then
			player:sendTextMessage(MESSAGE_FAILURE, rest == "" and USAGE or (rest .. " is not online."))
			return true
		end
		local fights = PR.fightsWithout(target)
		local chance = PR.chanceFor(fights)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("%s: %d fights without a piece, chance %s (%s under the full moon); %d pieces found so far.", target:getName(), fights, PR.formatChance(chance), PR.formatChance(chance * PR.DROP.fullMoon), tonumber(target:kv():scoped(PR.KV_SCOPE):get("pieces")) or 0))
		return true
	elseif verb == "give" then
		local piece = PR.BY_NAME[rest:lower()]
		if not piece then
			player:sendTextMessage(MESSAGE_FAILURE, "No piece called \"" .. rest .. "\". /regalia list shows them.")
			return true
		end
		if not piece.id then
			player:sendTextMessage(MESSAGE_FAILURE, piece.name .. " does not exist in the game yet (its object comes with the art, S2).")
			return true
		end
		local item = player:addItem(piece.id, 1)
		if item then
			-- told apart from a found piece on its Look ("Given by a gamemaster.")
			item:setCustomAttribute("regalia-gm", player:getName())
		end
		local warning = PR.switchOn(PR.CLIENT_CHECK) and "" or " Keep it off the Market: clients without the 26 objects cannot read its price at login."
		player:sendTextMessage(item and MESSAGE_ADMINISTRATOR or MESSAGE_FAILURE, item and ("You have " .. PR.label(piece) .. " (no finder's line; its Look says a gamemaster gave it)." .. warning) or "No room for it.")
		return true
	elseif verb == "rounds" then
		local lines = {}
		for _, name in ipairs(PR.switchNames()) do
			lines[#lines + 1] = switchLine(PR, name)
		end
		player:showTextDialog(2821, string.format("Phase Regalia: what can drop.\n\nA round goes on once the owner approves its pictures; none drops while the client check is off.\n\n%s\n\n%d pieces can drop now.", table.concat(lines, "\n"), #PR.droppable()))
		return true
	elseif verb == "round" then
		local set, kind, word = rest:lower():match("^(%S+)%s+(%S+)%s+(%S+)$")
		if not set or (kind ~= "armor" and kind ~= "weapons") then
			player:sendTextMessage(MESSAGE_FAILURE, USAGE)
			return true
		end
		setSwitch(player, PR, set .. "-" .. kind, word)
		return true
	elseif verb == "clientcheck" then
		setSwitch(player, PR, PR.CLIENT_CHECK, rest:lower())
		return true
	end
	player:sendTextMessage(MESSAGE_FAILURE, USAGE)
	return true
end

regalia:separator(" ")
regalia:groupType("god")
regalia:register()
