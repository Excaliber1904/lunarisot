-- LunarisOT (2026-10-04): the Venore Daily Tasks, Norman the Foreman's three jobs in the Venore swamp (TibiaWiki
-- "Venore Daily Tasks Quest" and its spoiler, CipSoft's transcripts of Norman, Scott and Frank; design, sources and the
-- choices to confirm: deploy/quests/norman-the-foreman.md). Shared by the three NPCs (npc/norman_the_foreman.lua,
-- scott_the_scout.lua, frank_the_plank.lua), the can of oil, the cave's mud hole and the corym counter
-- (scripts/quests/venore_daily_tasks/*.lua) and the Quest Log (lib/core/quests/catalog/056_venore_daily_tasks.lua).
-- Each job: state -1 never taken, 1 running, 2 done (report to Norman), 3 paid; it can be taken again 20 hours after it
-- was paid (owner 2026-10-04, D-VD1); the bonus when all three were paid within 20 hours. Nothing at the server save.
VenoreDailyTasks = {}
local VDT = VenoreDailyTasks

VDT.STORAGE = Storage.Quest.U9_80.VenoreDailyTasks
VDT.COOLDOWN = 20 * 60 * 60
VDT.STATE = { RUNNING = 1, DONE = 2, PAID = 3 }
VDT.KILLS_NEEDED = 5
VDT.CORYM = "little corym charlatan"
VDT.REWARD = { exp = 250, gold = 250 } -- each job, and the bonus (D-VD2)

VDT.ITEM = { CAN = 17513, KIT = 17514, STONE = 17617 }

VDT.POS = {
	mudHole = Position(33029, 32141, 7), -- one step south of the rope spot below the southern site's hole
	caveArrival = Position(33029, 32141, 8),
}

-- the topics of Norman's questions: 1-3 a job's offer, 4 the bonus check after a payment, 5 after "bonus"
VDT.TOPIC = { BONUS_AFTER_PAY = 4, BONUS_ASKED = 5 }

-- CipSoft's and TibiaWiki's lines, copied by script (no line retyped)
VenoreDailyTasks.T = {
	["Frank:2"] = "Hello, friend! Norman told me someone would bring us supplies. Do you have a pathfinder kit with you?",
	["Frank:4"] = "You cannot be serious. Out of my eyes and don't return without supplies!",
	["Frank:6"] = "Er, I beg your pardon, what did you say? Do you have that pathfinder kit, yes or no?",
	["Frank:8"] = "Hello again, |PLAYERNAME|. Your job is done here for today. Thanks again and go back to Norman.",
	["Norman:32"] = "We need people for some action in the fields of {sabotage}, {maintenance} or {pathfinder} assistance. You'll get paid in cash and a solid experience reward. ...",
	["Norman:33"] = "Plus, do all three tasks in a day and there's even a bonus in it for you. Which one you're interested in for a start?",
	["Norman:35"] = "You're a man for subtle work? I need some little corym rats... disposed of. Still interested?",
	["Norman:37"] = "Don't waste my time, then. Come back when you want to make yourself useful.",
	["Norman:39"] = "Good. The charlatan outpost is at the southern production site; I put up a warning sign. Enter their cave through the hidden mud hole, next to the ropespot. ...",
	["Norman:40"] = "Inside, kill five little charlatans so they get the message to STAY OFF our property. Come back when you've succeeded.",
	["Norman:42"] = "I remember you're already busy with that. Didn't find the corym hideout entrance, did ya? It's just west of the production site, in the mud. A ropespot is one step away from it. Come back when the job's finished.",
	["Norman:44"] = "Well, look who's back. And I see some li'l corym scalps there, too. Good work. Here's a little something for your trouble. ... Let's see if you've earned that extra gold and experience, shall we?",
	["Norman:46"] = "The corym have had their fill for the day I think. Come back tomorrow, there's bound to be things to do for you again then.",
	["Norman:48"] = "Well, we do have three main production sites in the north, the center and the south. The heavy tools there like the wooden treadmill, the saws and cranes always need lubrication. ...",
	["Norman:49"] = "You want to help us maintaining our equipment?",
	["Norman:51"] = "Don't waste my time!",
	["Norman:53"] = "Very good. Here, take this can of oil and lubricate all the wooden treadmills, the saws and the cranes in each of the three production sites. Return to me when you finished your job.",
	["Norman:55"] = "Well, well, well. There is still room for more lubrication in the central production site. I need things to run smoothly. Return when you finished your work.",
	["Norman:57"] = "Good workmanship, everything's running smoothly. Take this for your effort and let's check if you've earned that extra reward, shall we?",
	["Norman:59"] = "Thanks, friend. You already played your part for today and maintained our construction equipment. Come back tomorrow!",
	["Norman:61"] = "C'mon, c'mon, we don't have all day! You want to support our pathfinder crew? They're scouting for new swamp weed areas and maintain our paths through the swamp in order to keep everything going. ...",
	["Norman:62"] = "Now, I want you to bring this grind stone to Scott the Scout and that pathfinder kit to Frank the Plank. You in?",
	["Norman:64"] = "Don't waste my time!",
	["Norman:66"] = "As you wish. Here. Take this pathfinder kit and bring it to Frank the Plank - you'll find him east of the southern production site. Scott the Scout is eagerly waiting for this grinding stone as his blades are becoming blunt. ...",
	["Norman:67"] = "You'll find Scott the Scout in the northern part of the swamp between the production site and the orc camp. Return to me when you finished your task.",
	["Norman:69"] = "Shouldn't you be looking for Scott the Scout and Frank the Plank?",
	["Norman:71"] = "Good work, |PLAYERNAME|. Take your reward and let's just see if you've earned that extra bonus, shall we?",
	["Norman:73"] = "Sorry, |PLAYERNAME|, right now I don't have a job for you. Please come back later.",
	["Norman:75"] = "Here's how it works: if you do all three jobs - sabotage, maintenance and pathfinder - in less than twenty hours' time, you'll get a bonus. ...",
	["Norman:76"] = "If you exceeded that time in a task, I'll tell you. You can always check your questlog to see which tasks you've got still running and which are done. ...",
	["Norman:77"] = "You got any questions, you come see me. Got that? Good.",
	["Norman:79"] = "Lemme see... yep, lookin' good. You went and did all three tasks in less than twenty hours. Nice job. Here's your bonus, as promised.",
	["Scott:2"] = "Hello, |PLAYERNAME|. Norman told me a young adventurer would visit. Do you have that grind stone with you?",
	["Scott:4"] = "Are you kidding me? Come back with the stone or get lost!",
	["Scott:6"] = "Hmm. It seems you lost your grind stone. Return to Norman, he may be able to help you.",
	["TW:bonus"] = "Well, if you help us in all three tasks in twenty hours' time, you'll get extra gold and experience. Check your questlog to see if you completed all tasks. Shall we check for your bonus? Yes or no.",
	["TW:crane"] = "You successfully maintained the crane. It's working without a hitch.",
	["TW:frankYes"] = "Ah, finally some food! I could really murder a sandwich. Thanks a lot and see you around.",
	["TW:saw"] = "You successfully maintained the saw. It's humming smoothly again.",
	["TW:scottYes1"] = "Aaah, finally a new grind stone. Those blades were getting awfully blunt, it's about time we sharpened them! Thanks a lot and see you around! ...",
	["TW:scottYes2"] = "Come on boys, back to work!",
	["TW:treadmill"] = "You successfully maintained the treadmill. It smoothly rotates on and on.",
}
local T = VDT.T

-- written by us where no source has one (D-VD14; deploy/quests/norman-the-foreman.md "Lines written by us")
VDT.OURS = {
	already = "You already maintained this machine.",
}

-- the three jobs in Norman's order (the topic of an open offer is the job's index)
VDT.JOBS = {
	{
		key = "Sabotage", words = { "sabotage" }, counter = "SabotageKills", done = "SabotageDone",
		offer = T["Norman:35"], no = T["Norman:37"], yes = { T["Norman:39"], T["Norman:40"] },
		busy = T["Norman:42"], paid = T["Norman:44"], resting = T["Norman:46"],
	},
	{
		key = "Maintenance", words = { "maintenance" }, counter = "MaintenanceMachines", done = "MaintenanceDone",
		offer = { T["Norman:48"], T["Norman:49"] }, no = T["Norman:51"], yes = T["Norman:53"],
		busy = T["Norman:55"], paid = T["Norman:57"], resting = T["Norman:59"],
	},
	{
		key = "Pathfinder", words = { "pathfinder" }, counter = "PathfinderDelivered", done = "PathfinderDone",
		offer = { T["Norman:61"], T["Norman:62"] }, no = T["Norman:64"], yes = { T["Norman:66"], T["Norman:67"] },
		busy = T["Norman:69"], paid = T["Norman:71"], resting = T["Norman:73"],
	},
}
VDT.JOB = {}
for index, job in ipairs(VDT.JOBS) do
	job.index = index
	VDT.JOB[job.key] = job
end

-- the nine machines (TibiaWiki's marks; a treadmill counts from any of its five squares, D-VD10)
local SAW, TREADMILL, CRANE = { 17405, 17406 }, { 16572, 17228, 17515 }, { 17407, 17408 }
VDT.MACHINES = {
	{ bit = 1, site = "north", kind = "saw", ids = SAW, squares = { { 33015, 32022, 6 } } },
	{ bit = 2, site = "north", kind = "treadmill", ids = TREADMILL, squares = { { 33016, 32026, 6 }, { 33015, 32026, 6 }, { 33017, 32026, 6 }, { 33016, 32025, 6 }, { 33016, 32027, 6 } } },
	{ bit = 4, site = "north", kind = "crane", ids = CRANE, squares = { { 33017, 32041, 6 } } },
	{ bit = 8, site = "centre", kind = "saw", ids = SAW, squares = { { 33030, 32099, 6 } } },
	{ bit = 16, site = "centre", kind = "treadmill", ids = TREADMILL, squares = { { 33016, 32098, 6 }, { 33015, 32098, 6 }, { 33017, 32098, 6 }, { 33016, 32097, 6 }, { 33016, 32099, 6 } } },
	{ bit = 32, site = "centre", kind = "crane", ids = CRANE, squares = { { 33013, 32095, 6 } } },
	{ bit = 64, site = "south", kind = "saw", ids = SAW, squares = { { 33016, 32142, 6 } } },
	{ bit = 128, site = "south", kind = "treadmill", ids = TREADMILL, squares = { { 33015, 32139, 6 }, { 33014, 32139, 6 }, { 33016, 32139, 6 }, { 33015, 32138, 6 }, { 33015, 32140, 6 } } },
	{ bit = 256, site = "south", kind = "crane", ids = CRANE, squares = { { 33022, 32147, 6 } } },
}
VDT.ALL_MACHINES = 511
VDT.machineAt = {}
for _, machine in ipairs(VDT.MACHINES) do
	for _, s in ipairs(machine.squares) do
		VDT.machineAt[string.format("%d,%d,%d", s[1], s[2], s[3])] = machine
	end
end
VDT.MACHINE_TEXT = { saw = T["TW:saw"], treadmill = T["TW:treadmill"], crane = T["TW:crane"] }
VDT.SITES = { -- Norman's "still busy" line names the first unfinished one (D-VD7), the Quest Log lists all three
	{ key = "centre", word = "central", name = "Central site" },
	{ key = "north", word = "northern", name = "Northern site" },
	{ key = "south", word = "southern", name = "Southern site" },
}

local function hasBit(mask, bit)
	return math.floor(math.max(0, mask) / bit) % 2 == 1
end
VDT.hasBit = hasBit

-- ------------------------------------------------------------------------------------------------- the state

function VDT.state(player, job)
	return player:getStorageValue(VDT.STORAGE[job.key])
end

function VDT.count(player, job)
	return math.max(0, player:getStorageValue(VDT.STORAGE[job.counter]))
end

--- Seconds since the job was last paid (nil: never paid).
function VDT.sincePaid(player, job)
	local paid = player:getStorageValue(VDT.STORAGE[job.done])
	if paid <= 0 then
		return nil
	end
	return os.time() - paid
end

--- Never taken, or paid at least 20 hours ago (a running job never expires: D-VD15).
function VDT.canTake(player, job)
	local state = VDT.state(player, job)
	if state <= 0 then
		return true
	end
	if state ~= VDT.STATE.PAID then
		return false
	end
	local since = VDT.sincePaid(player, job)
	return since == nil or since >= VDT.COOLDOWN
end

--- The Quest Log shows a counter: set the state again with the same value (as AncientFeud.refresh).
function VDT.refresh(player, job)
	local state = VDT.state(player, job)
	if state > 0 then
		player:setStorageValue(VDT.STORAGE[job.key], state)
	end
end

local function setState(player, job, state)
	player:setStorageValue(VDT.STORAGE[job.key], state)
end

--- The job one of whose words the message holds, or nil.
function VDT.jobForMessage(message)
	for _, job in ipairs(VDT.JOBS) do
		for _, word in ipairs(job.words) do
			if MsgContains(message, word) then
				return job
			end
		end
	end
	return nil
end

--- Gives back what a running job needs and the player lost (D-VD6): the can; the grind stone / the kit not yet
--- delivered.
function VDT.giveMissing(player, job)
	if job.key == "Maintenance" then
		if player:getItemCount(VDT.ITEM.CAN) == 0 then
			player:addItem(VDT.ITEM.CAN, 1)
		end
	elseif job.key == "Pathfinder" then
		local delivered = player:getStorageValue(VDT.STORAGE.PathfinderDelivered)
		if not hasBit(delivered, 1) and player:getItemCount(VDT.ITEM.STONE) == 0 then
			player:addItem(VDT.ITEM.STONE, 1)
		end
		if not hasBit(delivered, 2) and player:getItemCount(VDT.ITEM.KIT) == 0 then
			player:addItem(VDT.ITEM.KIT, 1)
		end
	end
end

function VDT.take(player, job)
	player:setStorageValue(VDT.STORAGE[job.counter], 0)
	VDT.giveMissing(player, job)
	if player:getStorageValue(VDT.STORAGE.Questline) ~= 1 then
		player:setStorageValue(VDT.STORAGE.Questline, 1)
	end
	setState(player, job, VDT.STATE.RUNNING)
end

--- Norman's pay (D-VD2): fixed experience (no stage) and gold. The can stays with the player (D-VD6).
function VDT.pay(player, job)
	player:addExperience(VDT.REWARD.exp, true)
	player:addMoney(VDT.REWARD.gold)
	player:setStorageValue(VDT.STORAGE[job.done], os.time())
	setState(player, job, VDT.STATE.PAID)
	player:setStorageValue(VDT.STORAGE.Questline, 1)
end

--- All three paid after the last bonus, the latest within 20 hours of the earliest.
function VDT.bonusReady(player)
	local claimed = player:getStorageValue(VDT.STORAGE.BonusClaimed)
	local first, last
	for _, job in ipairs(VDT.JOBS) do
		local paid = player:getStorageValue(VDT.STORAGE[job.done])
		if paid <= 0 or paid <= claimed then
			return false
		end
		first = first and math.min(first, paid) or paid
		last = last and math.max(last, paid) or paid
	end
	return last - first < VDT.COOLDOWN
end

function VDT.claimBonus(player)
	player:addExperience(VDT.REWARD.exp, true)
	player:addMoney(VDT.REWARD.gold)
	player:setStorageValue(VDT.STORAGE.BonusClaimed, os.time())
	player:setStorageValue(VDT.STORAGE.Questline, 1)
end

--- The first production site with a machine not yet oiled (central, northern, southern).
function VDT.firstOpenSite(player)
	local mask = player:getStorageValue(VDT.STORAGE.MaintenanceMachines)
	for _, site in ipairs(VDT.SITES) do
		for _, machine in ipairs(VDT.MACHINES) do
			if machine.site == site.key and not hasBit(mask, machine.bit) then
				return site
			end
		end
	end
	return VDT.SITES[1]
end

-- ------------------------------------------------------------------------------------------------- Norman

local function withName(npcHandler, player, text)
	return npcHandler:parseMessage(text, { [TAG_PLAYERNAME] = player:getName() })
end

--- Norman's job talk (CALLBACK_MESSAGE_DEFAULT, after his N3 keywords). Returns true when he answered.
function VDT.onNorman(npcHandler, npc, creature, message)
	local player = Player(creature)
	if not player then
		return false
	end
	local playerId = player:getId()
	local topic = npcHandler:getTopic(playerId)
	local offered = topic >= 1 and topic <= #VDT.JOBS and VDT.JOBS[topic] or nil
	if offered and MsgContains(message, "yes") then
		npcHandler:setTopic(playerId, 0)
		if VDT.canTake(player, offered) then
			VDT.take(player, offered)
			npcHandler:say(offered.yes, npc, creature)
		end
		return true
	end
	if offered and MsgContains(message, "no") then
		npcHandler:setTopic(playerId, 0)
		npcHandler:say(offered.no, npc, creature)
		return true
	end
	if (topic == VDT.TOPIC.BONUS_AFTER_PAY or topic == VDT.TOPIC.BONUS_ASKED) and MsgContains(message, "no") then
		npcHandler:setTopic(playerId, 0)
		npcHandler:say(T["Norman:51"], npc, creature) -- CipSoft's line reused (D-VD9)
		return true
	end
	if MsgContains(message, "yes") then
		-- the bonus check: after a payment, after "bonus", or a plain "yes" (D-VD12)
		npcHandler:setTopic(playerId, 0)
		if VDT.bonusReady(player) then
			VDT.claimBonus(player)
			npcHandler:say(T["Norman:79"], npc, creature)
		else
			npcHandler:say({ T["Norman:75"], T["Norman:76"], T["Norman:77"] }, npc, creature)
		end
		return true
	end
	if MsgContains(message, "job") then
		npcHandler:setTopic(playerId, 0)
		npcHandler:say({ T["Norman:32"], T["Norman:33"] }, npc, creature)
		return true
	end
	if MsgContains(message, "bonus") then
		npcHandler:setTopic(playerId, VDT.TOPIC.BONUS_ASKED)
		npcHandler:say(T["TW:bonus"], npc, creature)
		return true
	end
	local job = VDT.jobForMessage(message)
	if not job then
		return false
	end
	npcHandler:setTopic(playerId, 0)
	local state = VDT.state(player, job)
	if state == VDT.STATE.DONE then
		VDT.pay(player, job)
		npcHandler:say(withName(npcHandler, player, job.paid), npc, creature)
		npcHandler:setTopic(playerId, VDT.TOPIC.BONUS_AFTER_PAY)
	elseif state == VDT.STATE.RUNNING then
		VDT.giveMissing(player, job)
		local text = job.busy
		if job.key == "Maintenance" then
			text = text:gsub("the central production site", "the " .. VDT.firstOpenSite(player).word .. " production site")
		end
		npcHandler:say(text, npc, creature)
	elseif VDT.canTake(player, job) then
		npcHandler:say(job.offer, npc, creature)
		npcHandler:setTopic(playerId, job.index)
	else
		npcHandler:say(withName(npcHandler, player, job.resting), npc, creature)
	end
	return true
end

--- Norman's questions are answered right away: any other word drops them (his other keywords then answer as usual).
function VDT.dropQuestion(npcHandler, player, message)
	local topic = npcHandler:getTopic(player:getId())
	if topic >= 1 and topic <= VDT.TOPIC.BONUS_ASKED and not MsgContains(message, "yes") and not MsgContains(message, "no") and not VDT.jobForMessage(message) and not MsgContains(message, "job") and not MsgContains(message, "bonus") then
		npcHandler:setTopic(player:getId(), 0)
	end
end

function VDT.setupNorman(npcHandler)
	npcHandler:setCallback(CALLBACK_ON_SAY, function(npc, creature, type, message)
		local player = Player(creature)
		if player and npcHandler:checkInteraction(npc, creature) then
			VDT.dropQuestion(npcHandler, player, message)
		end
		return true
	end)
	npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, function(npc, creature, type, message)
		if not npcHandler:checkInteraction(npc, creature) then
			return false
		end
		return VDT.onNorman(npcHandler, npc, creature, message)
	end)
end

-- ------------------------------------------------------------------------------------------ Scott and Frank

VDT.DELIVERY = {
	scott = {
		bit = 1, item = VDT.ITEM.STONE,
		greet = T["Scott:2"], no = T["Scott:4"], without = T["Scott:6"], yes = { T["TW:scottYes1"], T["TW:scottYes2"] },
	},
	frank = {
		bit = 2, item = VDT.ITEM.KIT,
		greet = T["Frank:2"], no = T["Frank:4"], without = T["Frank:4"], -- CipSoft's "no" line reused (D-VD9)
		yes = T["TW:frankYes"], any = T["Frank:6"], doneJob = T["Frank:8"],
	},
}

--- Whether `who`'s delivery is open for the player (the pathfinder job runs and it was not delivered yet).
function VDT.deliveryOpen(player, who)
	local d = VDT.DELIVERY[who]
	return VDT.state(player, VDT.JOB.Pathfinder) == VDT.STATE.RUNNING and not hasBit(player:getStorageValue(VDT.STORAGE.PathfinderDelivered), d.bit)
end

--- The handover: the item taken, the bit set; both delivered: the job is done.
function VDT.deliver(player, who)
	local d = VDT.DELIVERY[who]
	player:removeItem(d.item, 1)
	local mask = math.max(0, player:getStorageValue(VDT.STORAGE.PathfinderDelivered)) + d.bit
	player:setStorageValue(VDT.STORAGE.PathfinderDelivered, mask)
	local job = VDT.JOB.Pathfinder
	if hasBit(mask, 1) and hasBit(mask, 2) then
		setState(player, job, VDT.STATE.DONE)
	else
		VDT.refresh(player, job)
	end
end

--- Scott's or Frank's part (D-VD5): the long greeting with the question while the delivery is open, else the N3
--- greeting; "yes"/"no" to the question; Frank: any other word while asked, "job"/"mission" once delivered. The short
--- greeting is the N3 block's, read at the first greeting (before this callback ever changes it), so the call may stand
--- before or after the block.
function VDT.setupDelivery(npcHandler, who)
	local d = VDT.DELIVERY[who]
	local shortGreeting
	local asked = {} -- player id -> true while the question is open (a topic set in the greeting would be reset)
	npcHandler:setCallback(CALLBACK_GREET, function(npc, creature)
		local player = Player(creature)
		if not player then
			return true
		end
		shortGreeting = shortGreeting or npcHandler:getMessage(MESSAGE_GREET)
		if VDT.deliveryOpen(player, who) then
			npcHandler:setMessage(MESSAGE_GREET, d.greet)
			asked[player:getId()] = true
		else
			npcHandler:setMessage(MESSAGE_GREET, shortGreeting)
			asked[player:getId()] = nil
		end
		return true
	end)
	npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, function(npc, creature, type, message)
		local player = Player(creature)
		if not player or not npcHandler:checkInteraction(npc, creature) then
			return false
		end
		local playerId = player:getId()
		if asked[playerId] then
			if MsgContains(message, "yes") then
				asked[playerId] = nil
				if VDT.deliveryOpen(player, who) and player:getItemCount(d.item) > 0 then
					VDT.deliver(player, who)
					npcHandler:say(d.yes, npc, creature)
				else
					npcHandler:say(d.without, npc, creature)
				end
				return true
			elseif MsgContains(message, "no") then
				asked[playerId] = nil
				npcHandler:say(d.no, npc, creature)
				return true
			elseif d.any then
				npcHandler:say(d.any, npc, creature)
				return true
			end
			return false
		end
		if d.doneJob and (MsgContains(message, "job") or MsgContains(message, "mission")) and VDT.state(player, VDT.JOB.Pathfinder) > 0 and hasBit(player:getStorageValue(VDT.STORAGE.PathfinderDelivered), d.bit) then
			npcHandler:say(withName(npcHandler, player, d.doneJob), npc, creature)
			return true
		end
		return false
	end)
end

-- ------------------------------------------------------------------------------------------------- the jobs

--- The can of oil on one of the nine machines (Maintenance running).
function VDT.onOil(player, target, toPosition)
	local job = VDT.JOB.Maintenance
	if VDT.state(player, job) ~= VDT.STATE.RUNNING or not toPosition then
		return false
	end
	local machine = VDT.machineAt[string.format("%d,%d,%d", toPosition.x, toPosition.y, toPosition.z)]
	if not machine or not target or not target.isItem or not target:isItem() or not table.contains(machine.ids, target:getId()) then
		return false
	end
	local mask = math.max(0, player:getStorageValue(VDT.STORAGE.MaintenanceMachines))
	if hasBit(mask, machine.bit) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, VDT.OURS.already)
		return true
	end
	mask = mask + machine.bit
	player:setStorageValue(VDT.STORAGE.MaintenanceMachines, mask)
	if mask == VDT.ALL_MACHINES then
		setState(player, job, VDT.STATE.DONE)
	else
		VDT.refresh(player, job)
	end
	-- after the state: the engine's "Your questlog has been updated." would replace it on the screen
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, VDT.MACHINE_TEXT[machine.kind])
	return true
end

--- The hidden mud hole takes a player into the corym cave while the sabotage job runs and fewer than five are killed
--- (D-VD4); otherwise nothing happens.
function VDT.onMudHole(player)
	local job = VDT.JOB.Sabotage
	if VDT.state(player, job) == VDT.STATE.RUNNING and VDT.count(player, job) < VDT.KILLS_NEEDED then
		player:teleportTo(VDT.POS.caveArrival)
	end
end

--- A little corym charlatan died: each player the Moon Hunts rule credits (Sabotage running) counts it (D-VD3).
function VDT.onKill(monster)
	if monster:getMaster() or (monster.soulPit and monster:soulPit()) then
		return
	end
	if not MoonHunts or not MoonHunts.creditedPlayers then
		return
	end
	local job = VDT.JOB.Sabotage
	for _, player in ipairs(MoonHunts.creditedPlayers(monster)) do
		if VDT.state(player, job) == VDT.STATE.RUNNING then
			local kills = VDT.count(player, job)
			if kills < VDT.KILLS_NEEDED then
				kills = kills + 1
				player:setStorageValue(VDT.STORAGE.SabotageKills, kills)
				if kills >= VDT.KILLS_NEEDED then
					setState(player, job, VDT.STATE.DONE)
				else
					VDT.refresh(player, job)
				end
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------- Quest Log

--- "You can do it again in about N hours." (rounded up), the same wording as the Goblin Merchant.
function VDT.timeLeftText(seconds)
	if seconds <= 0 then
		return "You can do it again. Ask Norman the Foreman."
	end
	if seconds < 3600 then
		return "You can do it again in less than an hour."
	end
	local hours = math.ceil(seconds / 3600)
	return string.format("You can do it again in about %d hour%s.", hours, hours == 1 and "" or "s")
end

local TELL = "Tell Norman the Foreman at the central production site."

--- The Quest Log text of a job (lib/core/quests/catalog/056_venore_daily_tasks.lua).
function VDT.questLog(player, key)
	local job = VDT.JOB[key]
	local state = VDT.state(player, job)
	if state == VDT.STATE.PAID then
		return "Norman paid you for this job.\n\n" .. VDT.timeLeftText(VDT.COOLDOWN - (VDT.sincePaid(player, job) or VDT.COOLDOWN))
	end
	if key == "Sabotage" then
		if state == VDT.STATE.DONE then
			return "You killed five little corym charlatans.\n\n" .. TELL
		end
		return "Norman the Foreman wants five little corym charlatans killed. Their cave is below the southern production site: go down the hole in the north-eastern building and step on the mud south of the rope spot.\n\n" .. string.format("Killed: %d of %d.", VDT.count(player, job), VDT.KILLS_NEEDED)
	elseif key == "Maintenance" then
		if state == VDT.STATE.DONE then
			return "You maintained all nine machines.\n\n" .. TELL
		end
		local mask = player:getStorageValue(VDT.STORAGE.MaintenanceMachines)
		local lines = {}
		for _, site in ipairs({ VDT.SITES[2], VDT.SITES[1], VDT.SITES[3] }) do -- north, centre, south
			local parts = {}
			for _, machine in ipairs(VDT.MACHINES) do
				if machine.site == site.key then
					parts[#parts + 1] = machine.kind .. " " .. (hasBit(mask, machine.bit) and "done" or "not yet")
				end
			end
			lines[#lines + 1] = site.name .. ": " .. table.concat(parts, ", ")
		end
		return "Use Norman's can of oil on the saw, the wooden treadmill and the crane of each production site in the swamp east of Venore.\n\n" .. table.concat(lines, "\n") .. "\n\nLost the can? Ask Norman."
	end
	if state == VDT.STATE.DONE then
		return "You delivered the grind stone and the pathfinder kit.\n\n" .. TELL
	end
	local delivered = player:getStorageValue(VDT.STORAGE.PathfinderDelivered)
	return "Bring the grind stone to Scott the Scout on the northern shore of the swamp, between the northern production site and the orc camp, and the pathfinder kit to Frank the Plank, east of the southern production site.\n\n"
		.. "Grind stone: " .. (hasBit(delivered, 1) and "delivered" or "not yet") .. "\n"
		.. "Pathfinder kit: " .. (hasBit(delivered, 2) and "delivered" or "not yet") .. "\n\nLost one? Ask Norman."
end

local function paidAgo(player, job)
	local since = VDT.sincePaid(player, job)
	if not since then
		return "not paid yet"
	end
	local hours = math.floor(since / 3600)
	if hours < 1 then
		return "paid less than an hour ago"
	end
	return string.format("paid %d hour%s ago", hours, hours == 1 and "" or "s")
end

--- The Bonus mission's text.
function VDT.bonusLog(player)
	local lines = {}
	local allClaimed = true
	local claimed = player:getStorageValue(VDT.STORAGE.BonusClaimed)
	for _, job in ipairs(VDT.JOBS) do
		lines[#lines + 1] = job.key .. ": " .. paidAgo(player, job)
		local paid = player:getStorageValue(VDT.STORAGE[job.done])
		allClaimed = allClaimed and paid > 0 and claimed >= paid
	end
	local text = "Do all three jobs within twenty hours and ask Norman the Foreman for a bonus.\n\n" .. table.concat(lines, "\n")
	if VDT.bonusReady(player) then
		text = text .. "\n\nYour bonus is ready. Ask Norman."
	elseif allClaimed then
		text = text .. "\n\nYou got the bonus for these jobs."
	end
	return text
end
