-- The quality gate's Lua syntax check (tools/quality-gate/gate.php, check lua-syntax): one LuaJIT process loads every
-- file named in the list file arg[1] (one path a line) with loadfile(), which compiles it without running it.
--   luajit tools\quality-gate\lua-syntax.lua <list file>
-- Prints "FAIL <path>\t<error>" for each file that does not compile, then a summary; exit 1 when one failed.
local list = assert(io.open(arg[1], "r"))
local n, bad = 0, 0
for path in list:lines() do
	path = path:gsub("\r$", "")
	if path ~= "" then
		n = n + 1
		local chunk, err = loadfile(path)
		if not chunk then
			bad = bad + 1
			io.write("FAIL ", path, "\t", (tostring(err):gsub("[\r\n]+", " ")), "\n")
		end
	end
end
list:close()
io.write(("lua-syntax: %d files, %d failed\n"):format(n, bad))
os.exit(bad == 0 and 0 or 1)
