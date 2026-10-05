-- The update signature check apart from OpenSSL's shared RSA (test only: build-ltc.ps1 -TestMods, never shipped; client
-- launch chat, 2026-10-04; modules/client_launch/rsa.lua). deploy/ltc/feasibility/rsa-test.ps1 writes vectors.lua beside
-- this file (fresh .NET keys and signatures, and the step) and runs the client; this mod does the step and writes
-- "<name> <value>" lines into the settings folder's rsa-results.txt, then the client closes:
--   new  LunarisRsa.verify on every case, then the game login's RSA (g_game.setRsa and OutputMessage:encryptRsa with the
--        game key, as the login does), a later check with the second key, the game key again
--   old  the way it was (g_crypt.rsaSetPublicKey with the update key, then encryptRsa): OpenSSL keeps the table of the
--        first key it used, so the game key's result after it comes out wrong (or refused)
-- Nothing has used OpenSSL's RSA before this mod runs (this test build has no update feed; the login comes later).
LunarisRsaTest = {}

local lines = {}

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.warning('[RSA] ' .. name .. ' ' .. tostring(value))
end

local function hex(s)
	return (s:gsub('.', function(c) return string.format('%02x', c:byte()) end))
end

local function bin(h)
	return (h:gsub('..', function(c) return string.char(tonumber(c, 16)) end))
end

-- what the game login does with its key: the 0 byte first keeps the block below n
local function gameKey()
	g_game.setRsa(OTSERV_RSA)
	local size = g_crypt.rsaGetSize()
	local ok, out = pcall(function()
		local m = OutputMessage.create()
		m:setBuffer('\0' .. string.rep('L', size - 1))
		m:encryptRsa()
		return m:getBuffer()
	end)
	if ok then
		return hex(out)
	end
	return 'refused:' .. (tostring(out):match('^[^\n]*'):gsub('%s+', '_'))
end

-- the check as it was before 2026-10-04 (the old rsa.lua)
local DIGEST_INFO = bin('3031300d060960864801650304020105000420')
local function oldVerify(key, message, sig)
	g_crypt.rsaSetPublicKey(key.decimal, '65537')
	local ok, em = pcall(function()
		local m = OutputMessage.create()
		m:setBuffer(sig)
		m:encryptRsa()
		return m:getBuffer()
	end)
	g_crypt.rsaSetPublicKey(OTSERV_RSA, '65537')
	if not ok then
		return 'refused'
	end
	local expected = '\0\1' .. string.rep('\255', #sig - 3 - #DIGEST_INFO - 32) .. '\0' .. DIGEST_INFO .. bin(g_crypt.sha256(message))
	return em == expected
end

local function newKey(i)
	local k = LunarisRsaVectors.keys[i]
	return { hex = k.hex, decimal = k.decimal }
end

local steps = {
	new = function()
		fact('api', type(LunarisRsa) == 'table' and type(LunarisRsa.verify) == 'function' and 'present' or 'missing')
		local keys = { newKey(1), newKey(2) }
		for _, c in ipairs(LunarisRsaVectors.cases) do
			local t0 = g_clock.realMillis()
			local got = LunarisRsa.verify(keys[c.key], bin(c.msg), bin(c.sig))
			fact('case_' .. c.name, tostring(got) .. ' ' .. (g_clock.realMillis() - t0))
		end
		-- the time of a check with a key not seen before (its R^2 mod n is made on the way) and with a known one
		local g = LunarisRsaVectors.good[1]
		local t0 = g_clock.realMillis()
		LunarisRsa.verify(newKey(1), bin(g.msg), bin(g.sig))
		local t1 = g_clock.realMillis()
		LunarisRsa.verify(keys[1], bin(g.msg), bin(g.sig))
		fact('ms', (t1 - t0) .. ' ' .. (g_clock.realMillis() - t1))
		fact('jit', jit and jit.status and tostring((jit.status())) or 'none')
		fact('game_n', OTSERV_RSA)
		fact('game1', gameKey())
		-- an update check later in the session (the client checks again while it runs)
		local g2 = LunarisRsaVectors.good[2]
		fact('later', LunarisRsa.verify(keys[2], bin(g2.msg), bin(g2.sig)))
		fact('game2', gameKey())
	end,
	old = function()
		local g1, g2 = LunarisRsaVectors.good[1], LunarisRsaVectors.good[2]
		fact('old_first', oldVerify(newKey(1), bin(g1.msg), bin(g1.sig)))
		fact('game_n', OTSERV_RSA)
		fact('old_game', gameKey())
		fact('old_second', oldVerify(newKey(2), bin(g2.msg), bin(g2.sig)))
	end,
}

function LunarisRsaTest.init()
	scheduleEvent(function()
		local step = LunarisRsaVectors and LunarisRsaVectors.step or 'none'
		fact('step', step)
		local ok, err = pcall(steps[step] or function() error('no step') end)
		if not ok then
			fact('error', (tostring(err):gsub('%s+', '_')))
		end
		fact('done', 1)
		pcall(g_resources.writeFileContents, '/rsa-results.txt', table.concat(lines, '\n') .. '\n')
		scheduleEvent(function() g_app.exit() end, 300)
	end, 3000)
end
