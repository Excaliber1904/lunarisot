-- The update feed's address check on its own (client chat 3, 2026-10-07; lesson L44's sweep): feedKind in a built client's
-- modules/client_launch/launch.lua, taken from the file as it is and run here with LuaJIT. A feed is https, or plain http
-- to this computer's own address only (127.0.0.1 or [::1]; never a name, which the hosts file can point elsewhere) for the
-- test channel, read as IXWebSocket reads it (its UrlParser lowercases the scheme, ends the authority at the first '/' or
-- '?', and takes "user@" off it: "http://127.0.0.1:80@other.host/" goes to other.host). Run by deploy/ltc/build-ltc.ps1
-- (step 4e, on every build):
--   luajit update_feed_address_test.lua <client folder>\modules\client_launch\launch.lua
-- Prints "PASS ..." or "FAIL ..." per case and "DONE <passed> passed, <failed> failed"; exit code 1 on a failure.
local path = arg[1] or ''
local file = io.open(path, 'rb')
if not file then
	print('FAIL no launch.lua at ' .. path)
	os.exit(1)
end
local text = file:read('*a'):gsub('\r\n', '\n')
file:close()
local source = text:match('\n(local function feedKind%(url%)\n.-\nend)\n')
local feedKind
if source then
	feedKind = assert(loadstring(source .. '\nreturn feedKind', 'feedKind'))()
else
	-- (a client from before: the update check's own line, which took a feed for this computer by how its address
	-- starts, run on the same cases)
	local line = text:match('\n[ \t]*(local isLocal = feed:find[^\n]+)\n')
	if not line then
		print('FAIL this client has neither feedKind nor the update check before it')
		print('DONE 0 passed, 1 failed')
		os.exit(1)
	end
	print('NOTE no feedKind: the check before client chat 3, ' .. line)
	feedKind = assert(loadstring('return function(feed)\n\tfeed = tostring(feed or \'\')\n\t' .. line ..
		'\n\tif feed:find(\'^https://\') then return \'https\' end\n\treturn isLocal and \'local\' or nil\nend', 'before'))()
end

local passed, failed = 0, 0
local function case(url, want, why)
	local ok, got = pcall(feedKind, url)
	if ok and got == want then
		passed = passed + 1
		print(string.format('PASS %-46s %s (%s)', tostring(url), tostring(want), why))
	else
		failed = failed + 1
		print(string.format('FAIL %-46s wanted %s, got %s (%s)', tostring(url), tostring(want),
			ok and tostring(got) or ('an error: ' .. tostring(got)), why))
	end
end

-- https: any test or players' build
case('https://lunarisot.com/files/update/', 'https', 'the website')
case('HTTPS://lunarisot.com/files/update/', 'https', 'IX lowercases the scheme: still TLS')
case('https://lunarisot.com:443/files/update/', 'https', 'https with its port')
-- this computer: the test channel only
case('http://127.0.0.1:8099/', 'local', 'the update suite\'s local feed')
case('http://127.0.0.1/', 'local', 'this computer without a port')
case('HTTP://127.0.0.1:8099/', 'local', 'the scheme in capitals')
case('http://[::1]:8099/', 'local', 'this computer by IPv6')
case('http://127.0.0.1:8099', 'local', 'no path')
-- refused
case('http://127.0.0.1:80@other.host/', nil, 'a user part: IX sends it to other.host')
case('http://127.0.0.1@other.host/', nil, 'a user part without a port')
case('https://user@lunarisot.com/files/update/', nil, 'a user part on https: no feed needs one')
case('http://localhost:8099/', nil, 'a name: the hosts file can point it elsewhere')
case('http://127.0.0.1.evil.example/', nil, 'a name that starts like this computer')
case('http://127.1/', nil, 'a short form: not 127.0.0.1 to IX')
case('http://2130706433/', nil, 'one number: not 127.0.0.1 to IX')
case('http://127.0.0.1\\@other.host/', nil, "a '\\' in the authority")
case('http://127.0.0.1 /', nil, 'a space in the authority')
case('http://lunarisot.com/files/update/', nil, 'plain http to the website')
case('ftp://127.0.0.1/', nil, 'another scheme')
case(' http://127.0.0.1/', nil, 'a space before the scheme')
case('http:///files/update/', nil, 'no host')
case('', nil, 'empty')
case(nil, nil, 'nil')

print(string.format('DONE %d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
