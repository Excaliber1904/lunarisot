-- @Title: Lunaris Bridge
-- @Description: LunarisOT tooling (tools/rme-bridge): runs scripts/lunaris_bridge/cmd.lua and writes the result to scripts/lunaris_bridge/out.json.
-- @Author: LunarisOT (C2 map chat, 2026-10-05)
-- @Version: 1.0.0
--
-- tools\rme-bridge\rme-bridge.ps1 copies this file into the editor's scripts folder and runs it through the Scripts
-- menu (a WM_COMMAND to the editor's window), after writing the Lua to run into scripts\lunaris_bridge\cmd.lua. The
-- command sets BRIDGE_SEQ first; print() inside it is captured; its return value (plain tables, strings, numbers)
-- goes into the result. Every error is caught here, so the editor never shows a modal "Script Error" box.

local lines = {}
local realPrint = print
print = function(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[#parts + 1] = tostring((select(i, ...)))
	end
	lines[#lines + 1] = table.concat(parts, "\t")
end

BRIDGE_SEQ = -1
local result = { ok = false }
-- the helpers (lunaris_lib.lua) as the global LB; dofile() in the editor returns only true/false, loadfile() the chunk
local okLib, lib = pcall(function() return loadfile("lunaris_bridge/lunaris_lib.lua")() end)
LB = okLib and lib or nil
if not okLib then
	lines[#lines + 1] = "lunaris_lib.lua not loaded: " .. tostring(lib)
end
local okLoad, chunk = pcall(loadfile, "lunaris_bridge/cmd.lua")
if not okLoad or not chunk then
	result.err = "load: " .. tostring(chunk)
else
	local okRun, ret = pcall(chunk)
	result.ok = okRun
	if okRun then
		result.ret = ret
	else
		result.err = tostring(ret)
	end
end
print = realPrint
result.seq = BRIDGE_SEQ
result.out = lines

local store = app.storage("scripts/lunaris_bridge/out.json")
if not store:save(result) then
	-- the return value could not be encoded (userdata?): save without it
	result.ret = nil
	result.err = (result.err or "") .. " [return value not encodable]"
	store:save(result)
end
