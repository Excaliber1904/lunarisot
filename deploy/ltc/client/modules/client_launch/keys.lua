-- The update keys this build trusts. deploy/ltc/build-ltc.ps1 writes this file for each build from the public halves in
-- %USERPROFILE%\LunarisOT-signing\update-keys (stable builds: stable-a and the spare stable-b; test builds: test). This
-- copy in the overlay trusts nothing: a client built without keys never takes an update.
LunarisKeys = { channel = nil, trusted = {} }
