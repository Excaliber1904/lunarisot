-- C2 map chat (2026-10-05): al0_tour.lua with the website's views only (the design's screenshot list, section 12):
-- each in full light and with a light spell's light, then the wing with the moon's road.
--   powershell -ExecutionPolicy Bypass -File deploy\maps\hall-of-phases\tour\run-tour.ps1 -Test al0_tour_web
AL0_TOUR_WEB = true
local run = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al0_tour.lua")
return function(t)
	AL0_TOUR_WEB = true
	return run(t)
end
