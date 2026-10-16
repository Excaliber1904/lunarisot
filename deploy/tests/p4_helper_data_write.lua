-- Tool: writes the Helper's lists for the Lunaris Client, run by hand before a client build; not a check (R1, 2026-10-16).
-- Writes the Lunaris Client Helper's lists from the server's datapack (see p4_helper_data.lua, which checks them):
--   run.ps1 p4_helper_data_write   then rebuild the client (deploy/ltc/build-ltc.ps1)
local check = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/p4_helper_data.lua")
return function(t)
	return check(t, true)
end
