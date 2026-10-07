-- LunarisOT (C4, 2026-10-07): /regalia (god) - the Phase Regalia for playtests and support
-- (data/libs/systems/phase_regalia.lua, deploy/quests/phase-regalia.md):
--   /regalia list                 the 26 pieces and whether each exists in the game yet
--   /regalia chance <name>        the character's chance now (and the fights without a piece behind it)
--   /regalia give <piece name>    the piece into your backpack: no finder's line, no ledger row, no message; its Look says
--                                 "Given by a gamemaster."
local regalia = TalkAction("/regalia")

local USAGE = "Use: /regalia list  or  /regalia chance <name>  or  /regalia give <piece name>"

function regalia.onSay(player, words, param)
	logCommand(player, words, param)
	local PR = PhaseRegalia
	local verb, rest = param:match("^%s*(%S+)%s*(.-)%s*$")
	verb = verb and verb:lower() or ""
	if verb == "list" then
		local have, lines = 0, {}
		for _, piece in ipairs(PR.PIECE_LIST) do
			if piece.id then
				have = have + 1
			end
			lines[#lines + 1] = string.format("%s (%s, %s)%s", piece.name, piece.set, piece.perk, piece.id and (" id " .. piece.id) or "")
		end
		player:showTextDialog(2821, string.format("Phase Regalia: %d of 26 pieces exist in the game.\n\n%s", have, table.concat(lines, "\n")))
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
		player:sendTextMessage(item and MESSAGE_ADMINISTRATOR or MESSAGE_FAILURE, item and ("You have " .. PR.label(piece) .. " (no finder's line; its Look says a gamemaster gave it).") or "No room for it.")
		return true
	end
	player:sendTextMessage(MESSAGE_FAILURE, USAGE)
	return true
end

regalia:separator(" ")
regalia:groupType("god")
regalia:register()
