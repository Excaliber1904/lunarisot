local startRaid = TalkAction("/raid")

function startRaid.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	if param == "" then
		player:sendCancelMessage("Command param required.")
		return true
	end

	if Raid.registry[param] then
		local raid = Raid.registry[param]
		if raid:tryStart(true) then
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Raid " .. param .. " started.")
		else
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Raid " .. param .. " could not be started.")
		end
		return true
	end

	local returnValue = Game.startRaid(param)
	if returnValue ~= RETURNVALUE_NOERROR then
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, Game.getReturnMessage(returnValue))
	else
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Raid started.")
	end
	return true
end

startRaid:separator(" ")
startRaid:groupType("god")
startRaid:register()

local simulator = TalkAction("/simraid")

function simulator.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)
	-- initialChance,targetChancePerDay,maxChancePerCheck
	local zone = Zone("raid.simzone")
	local params = param:split(",")
	local initialChance = tonumber(params[1])
	local targetChancePerDay = tonumber(params[2])
	local maxChancePerCheck = tonumber(params[3])
	-- TibiaOT (A5): missing values raised a Lua error and chances of 0 never trigger, so the loop below never ended
	-- and froze the whole server; now three numbers are needed and the simulation stops after 10 years of checks
	if not initialChance or not targetChancePerDay or not maxChancePerCheck or initialChance < 0 or targetChancePerDay <= 0 or maxChancePerCheck <= 0 then
		player:sendCancelMessage("Usage: /simraid <initial chance>, <target chance per day>, <max chance per check> (the last two above 0).")
		return true
	end
	local raid = Raid("simraid", {
		zone = zone,
		allowedDays = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" },
		minActivePlayers = 0,
		initialChance = initialChance == 0 and nil or initialChance,
		targetChancePerDay = targetChancePerDay,
		maxChancePerCheck = maxChancePerCheck,
	})
	raid.kv:set("failed-attempts", 0)
	raid.kv:set("trigger-when-possible", false)
	raid.kv:set("last-occurrence", 0)
	raid.kv:set("checks-today", 0)

	local triggerCount = 0
	local rolls = 0

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Simulating raid with initialChance=" .. initialChance .. ", targetChancePerDay=" .. targetChancePerDay .. ", maxChancePerCheck=" .. maxChancePerCheck .. "...")

	-- the whole server waits while this runs: at most 10 years of checks and 2 seconds of work
	local checksPerDay = ParseDuration("23h") / ParseDuration(Raid.checkInterval)
	local maxRolls = math.ceil(checksPerDay * 3650)
	local started = os.clock()
	while triggerCount < 10 and rolls < maxRolls and os.clock() - started < 2 do
		rolls = rolls + 1
		if raid:tryStart() then
			triggerCount = triggerCount + 1
			raid:reset()
		end
	end

	if triggerCount == 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("The raid never triggered in %d rolls (%.0f days of checks).", rolls, rolls / checksPerDay))
		return true
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Raid triggered " .. triggerCount .. " times in " .. rolls .. " rolls (" .. rolls / checksPerDay .. " days or once every " .. (rolls / checksPerDay) / triggerCount .. " days)")
	return true
end

simulator:separator(" ")
simulator:groupType("god")
simulator:register()

local listRaid = TalkAction("/listraid")

function listRaid.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	local raids = {}
	for name, raid in pairs(Raid.registry) do
		table.insert(raids, name)
	end
	table.sort(raids)

	local message = "Registered raids: "
	for _, name in ipairs(raids) do
		message = message .. name .. ", "
	end
	message = message:sub(1, -3)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
	return true
end

listRaid:separator(" ")
listRaid:groupType("god")
listRaid:register()
