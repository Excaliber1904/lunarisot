-- The update signature check (client launch chat, 2026-10-04; brief Security 2; deploy/CLIENT-LAUNCH-RESEARCH.md 1.3):
-- RSA-3072, e = 65537, PKCS#1 v1.5 with SHA-256. OpenSSL does the big-number work (OutputMessage:encryptRsa is the raw
-- public operation); Lua builds the whole expected block and compares it byte for byte, never parsing it. Proven in
-- the launch probe (deploy/ltc/feasibility/launch_probe) with .NET's signatures, good and bad.

LunarisRsa = {}

local function hex2bin(h)
	return (h:gsub('..', function(c) return string.char(tonumber(c, 16)) end))
end
LunarisRsa.hex2bin = hex2bin

-- a < b for two byte strings of the same length (big-endian numbers)
local function lessThan(a, b)
	for i = 1, #a do
		local x, y = a:byte(i), b:byte(i)
		if x ~= y then
			return x < y
		end
	end
	return false
end

-- DigestInfo for SHA-256 (RFC 8017 9.2)
local DIGEST_INFO = hex2bin('3031300d060960864801650304020105000420')

-- true when sig is key's signature of message. key = { hex = <modulus, upper-case hex>, decimal = <the same number> }
function LunarisRsa.verify(key, message, sig)
	if type(key) ~= 'table' or type(key.hex) ~= 'string' or #key.hex ~= 768 or type(sig) ~= 'string' then
		return false, 'no key or no signature'
	end
	local n = key.bin
	if not n then
		n = hex2bin(key.hex)
		key.bin = n
	end
	-- a signature of the wrong size, or not below n, would make OpenSSL throw: refused here first (a C++ exception in a
	-- Lua call corrupts the release exe's heap)
	if #sig ~= #n or not lessThan(sig, n) then
		return false, 'size or s >= n'
	end
	g_crypt.rsaSetPublicKey(key.decimal, '65537')
	local ok, em = pcall(function()
		if g_crypt.rsaGetSize() ~= #n then
			error('key size ' .. tostring(g_crypt.rsaGetSize()))
		end
		local m = OutputMessage.create()
		m:setBuffer(sig)
		m:encryptRsa()
		return m:getBuffer()
	end)
	-- the game login shares this key: the game's goes back at once
	g_crypt.rsaSetPublicKey((G and G.currentRsa) or OTSERV_RSA, '65537')
	if not ok then
		return false, tostring(em)
	end
	local expected = '\0\1' .. string.rep('\255', #n - 3 - #DIGEST_INFO - 32) .. '\0' .. DIGEST_INFO .. hex2bin(g_crypt.sha256(message))
	return em == expected, 'compared ' .. #em .. ' bytes'
end
