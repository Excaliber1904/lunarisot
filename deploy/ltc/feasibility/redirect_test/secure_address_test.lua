-- The login's address check on its own (client chat 3, 2026-10-07; Astra 04's B-04): secureAddress in a built client's
-- modules/client_entergame/entergame.lua (deploy/ltc/fixes/login-tokens.diff), taken from the file as it is and run here
-- with LuaJIT. Every address a login, a token or a forget may go to: https, or plain http to this computer's own address
-- only (127.0.0.1 or [::1]; never a name, which the hosts file can point elsewhere), read as IXWebSocket reads it (its
-- UrlParser lowercases the scheme, ends the authority at the first '/' or '?', and takes "user@" off it). Run by
-- deploy/ltc/build-ltc.ps1 (step 4e, on every build) and deploy/ltc/feasibility/redirect-run.ps1:
--   luajit secure_address_test.lua <client folder>\modules\client_entergame\entergame.lua
-- Prints "PASS ..." or "FAIL ..." per case and "DONE <passed> passed, <failed> failed"; exit code 1 on a failure.
local path = arg[1] or ''
local file = io.open(path, 'rb')
if not file then
	print('FAIL no entergame.lua at ' .. path)
	os.exit(1)
end
local text = file:read('*a'):gsub('\r\n', '\n')
file:close()
local source = text:match('\n(local function secureAddress%(url%)\n.-\nend)\n')
if not source then
	print('FAIL this client has no secureAddress (the login before part C)')
	print('DONE 0 passed, 1 failed')
	os.exit(1)
end
local chunk = assert(loadstring(source .. '\nreturn secureAddress', 'secureAddress'))
local secureAddress = chunk()

local passed, failed = 0, 0
local function case(url, want, why)
	local ok, got = pcall(secureAddress, url)
	if ok and got == want then
		passed = passed + 1
		print(string.format('PASS %-46s %s (%s)', tostring(url), want and 'allowed' or 'refused', why))
	else
		failed = failed + 1
		print(string.format('FAIL %-46s wanted %s, got %s (%s)', tostring(url), want and 'allowed' or 'refused',
			ok and (got and 'allowed' or 'refused') or ('an error: ' .. tostring(got)), why))
	end
end

-- allowed
case('https://lunarisot.com/login.php', true, 'the VPS')
case('HTTPS://lunarisot.com/login.php', true, 'IX lowercases the scheme: still TLS')
case('https://lunarisot.com:443/login.php', true, 'https with its port')
case('http://127.0.0.1:8088/login', true, 'this computer: the local login server')
case('http://127.0.0.1/login', true, 'this computer without a port')
case('HTTP://127.0.0.1:8088/login', true, 'this computer, the scheme in capitals')
case('http://[::1]:8088/login', true, 'this computer over IPv6')
case('http://127.0.0.1:8095/login/307', true, 'the redirect test\'s redirector')
case('http://127.0.0.1:8088?type=login', true, 'a query right after the port')
-- refused
case('http://localhost:8088/login', false, 'a name: the hosts file can point it elsewhere')
case('http://LOCALHOST:8088/login', false, 'a name, in capitals')
case('http://lunarisot.com/login.php', false, 'plain http to another computer')
case('http://192.0.2.1:9/login', false, 'plain http to an address that is not this computer')
case('http://127.0.0.2:8088/login', false, 'another loopback address: not the one our tests use')
case('http://127.1:8088/login', false, 'a short form of 127.0.0.1 (Windows reads it as this computer; IX connects to it as written)')
case('http://2130706433:8088/login', false, '127.0.0.1 as one number')
case('http://[::ffff:127.0.0.1]:8088/login', false, 'an IPv4-mapped IPv6 address')
case('http://127.0.0.1.:8088/login', false, 'a trailing dot')
case('http://127.0.0.1%2f@evil.example/login', false, 'percent-encoding and a user part')
case('http://127.0.0.1:80@evil.example/login', false, 'a user part: IX goes to evil.example')
case('http://localhost:8088@evil.example/', false, 'a user part after localhost')
case('https://lunarisot.com#@evil.example/', false, 'a user part behind "#": IX goes to evil.example')
case('http://127.0.0.1:8088\\@evil.example/', false, 'a backslash and a user part')
case('http://127.0.0.1.evil.example/login', false, 'a name that starts like this computer\'s address')
case('http://localhost.evil.example/', false, 'a name that starts like localhost')
case('http://127.0.0.1:/login', false, 'a colon without a port')
case('http://127.0.0.1:80x/login', false, 'a port that is not a number')
case('http:/127.0.0.1/login', false, 'one slash: no address')
case(' https://lunarisot.com/login.php', false, 'a space before the address')
case('https:// lunarisot.com/login.php', false, 'a space in the authority')
case('http://127.0.0.1:8088\r\n@evil.example/', false, 'a line break and a user part')
case('ftp://127.0.0.1/login', false, 'not http')
case('ws://127.0.0.1:8088/login', false, 'not http')
case('', false, 'empty')
case(nil, false, 'nil')

print(string.format('DONE %d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
