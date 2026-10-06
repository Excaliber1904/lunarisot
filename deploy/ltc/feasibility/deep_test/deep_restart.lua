-- The deep check, part 3 (phase "restart"): the client closed with its window's close button and started again; what a
-- player set must still be there. Loaded last: it starts the steps (deep_lib.lua's T.init).
local T = DeepTest
if not T then
	return
end
if T.active and T.PHASE == 'restart' and T.restartSteps then
	T.restartSteps()
end
T.init()
