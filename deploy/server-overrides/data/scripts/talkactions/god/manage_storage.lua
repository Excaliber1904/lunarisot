-- TibiaOT (A5): Canary v3.6.1 has no storage names, so a name answered "-1"/"is not a number". A storage can now also be
-- given as its path in the scripts, e.g. Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard (or without "Storage.",
-- or a global like JOIN_STOR); the value is stored as a number.
local function storageKeyFrom(text)
	text = (text or ""):trim()
	local number = tonumber(text)
	if number then
		return number
	end
	for _, root in ipairs({ _G, Storage }) do
		local node = root
		for part in text:gmatch("[^%.]+") do
			node = type(node) == "table" and node[part] or nil
		end
		if type(node) == "number" then
			return node
		end
	end
	return nil
end

function Player.getStorageValueTalkaction(self, param)
	-- Sanity check for parameters
	-- Example: /getstorage god, wheel.scroll.abridged
	-- Example: /getstorage god, 10000
	if not HasValidTalkActionParams(self, param, "Usage: /getstorage <playername>, <storage key or name>") then
		return true
	end

	local split = param:split(",")
	if not split[2] then
		self:sendCancelMessage("Insufficient parameters.")
		return true
	end

	local target = Player(split[1]:trim())
	if not target then
		self:sendCancelMessage("A player with that name is not online.")
		return true
	end

	-- Storage key Validation
	local storageKey = storageKeyFrom(split[2])
	if not storageKey then
		self:sendCancelMessage("Unknown storage: " .. split[2]:trim() .. " (a number or a path like Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard).")
		return true
	end

	-- Get the storage key
	local storageValue = target:getStorageValue(storageKey)
	if storageValue == nil then
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The storage " .. split[2]:trim() .. " (" .. storageKey .. ") does not exist or is not set for player " .. target:getName() .. ".")
	else
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The storage " .. split[2]:trim() .. " (" .. storageKey .. ") of player " .. target:getName() .. " is: " .. storageValue .. ".")
	end

	return true
end

local storageGet = TalkAction("/getstorage")

function storageGet.onSay(player, words, param)
	return player:getStorageValueTalkaction(param)
end

storageGet:separator(" ")
storageGet:groupType("gamemaster")
storageGet:register()
---------------- // ----------------
function Player.setStorageValueTalkaction(self, param)
	-- Sanity check for parameters
	-- Example: /setstorage wheel.scroll.abridged, 1, god
	-- Example: /setstorage 10001, 1
	-- If you don't add the player's name, the storage will be added to whoever is using the talkaction (self)
	if not HasValidTalkActionParams(self, param, "Usage: /setstorage <storagekey or name>, <value>, <player name>=default self") then
		return true
	end

	local split = param:split(",")
	local value = 1
	if split[2] then
		value = split[2]
	end

	-- Try to convert the first parameter to a number. If it's not a number, treat it as a storage name
	value = tonumber(value) or value
	local storageKey = storageKeyFrom(split[1])
	if storageKey == nil or type(value) ~= "number" then
		self:sendCancelMessage("Unknown storage or value: use a number or a path like Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard, and a number as the value.")
	else
		-- The key is a number, so call setStorageValue as before
		if split[3] then
			local targetPlayer = Player(string.trim(split[3]))
			if not targetPlayer then
				self:sendCancelMessage("Player not found.")
				return true
			else
				local message = "Set storage: " .. storageKey .. " to player " .. split[3] .. " newValue: " .. value .. "."
				self:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
				targetPlayer:setStorageValue(storageKey, value)
				targetPlayer:save()
				return true
			end
		else
			local message = "Set storage: " .. storageKey .. " to player " .. self:getName() .. ", newValue: " .. value .. "."
			self:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
			self:setStorageValue(storageKey, value)
			self:save()
		end
	end
	return true
end

local talkaction = TalkAction("/setstorage")

function talkaction.onSay(player, words, param)
	return player:setStorageValueTalkaction(param)
end

talkaction:separator(" ")
talkaction:groupType("god")
talkaction:register()
