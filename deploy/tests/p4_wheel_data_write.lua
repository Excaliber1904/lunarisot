-- Tool: writes the Wheel of Destiny data for the Lunaris Client, run by hand before a client build; not a check (R1, 2026-10-16).
-- Writes the Lunaris Client's Wheel of Destiny data from our server's C++ source (see p4_wheel_data.lua, which checks it;
-- nothing is written while one of its checks fails, its 15.11 values included):
--   powershell -File deploy\canary\build-canary.ps1 -StageOnly   (the source with our fixes)
--   run.ps1 p4_wheel_data_write                                  then rebuild the client (deploy/ltc/build-ltc.ps1)
local check = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/p4_wheel_data.lua")
return function(t)
	return check(t, true)
end
