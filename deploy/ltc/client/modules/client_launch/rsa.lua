-- The update signature check (client launch chat, 2026-10-04; brief Security 2; deploy/CLIENT-LAUNCH-RESEARCH.md 1.3):
-- RSA-3072, e = 65537, PKCS#1 v1.5 with SHA-256. The big-number work is done here in Lua (Montgomery multiplication on
-- 22-bit limbs, every value exact in a double); Lua builds the whole expected block and compares it byte for byte,
-- never parsing it.
-- Not OTClient's g_crypt RSA: it keeps one OpenSSL RSA object, and OpenSSL keeps the speed-up table of the first key
-- that object used (RSA_FLAG_CACHE_PUBLIC; RSA_set0_key never clears it). An update check with our 3072-bit key before
-- the game login made the login's own RSA use that table: every login after an update check failed (found by the
-- update suite's spare-key case, 2026-10-04). Here nothing is shared.

LunarisRsa = {}

local floor = math.floor
local B = 4194304 -- 2^22: one limb
local LIMBS = 140 -- 140 x 22 = 3080 bits, room for a 3072-bit modulus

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

-- a big-endian byte string as LIMBS limbs, the lowest first
local function toLimbs(bytes)
	local limbs = {}
	for i = 1, LIMBS do
		limbs[i] = 0
	end
	local limb, bit = 1, 0
	for i = #bytes, 1, -1 do
		local v = bytes:byte(i)
		limbs[limb] = limbs[limb] + v * 2 ^ bit
		bit = bit + 8
		if bit >= 22 then
			-- the byte's high bits go on to the next limb
			local over = limbs[limb] - limbs[limb] % B
			limbs[limb] = limbs[limb] % B
			limb = limb + 1
			bit = bit - 22
			if limb <= LIMBS then
				limbs[limb] = over / B
			end
		end
	end
	return limbs
end

-- limbs back to a big-endian byte string of n bytes
local function toBytes(limbs, n)
	local out = {}
	local acc, bits, limb = 0, 0, 1
	for i = n, 1, -1 do
		while bits < 8 do
			acc = acc + (limbs[limb] or 0) * 2 ^ bits
			bits = bits + 22
			limb = limb + 1
		end
		local byte = acc % 256
		out[i] = string.char(byte)
		acc = (acc - byte) / 256
		bits = bits - 8
	end
	return table.concat(out)
end

-- a >= b for two LIMBS-limb numbers
local function atLeast(a, b)
	for i = LIMBS, 1, -1 do
		if a[i] ~= b[i] then
			return a[i] > b[i]
		end
	end
	return true
end

local function subtract(a, b)
	local borrow = 0
	for i = 1, LIMBS do
		local v = a[i] - b[i] - borrow
		if v < 0 then
			a[i] = v + B
			borrow = 1
		else
			a[i] = v
			borrow = 0
		end
	end
end

-- -n^-1 mod 2^22 (n is odd)
local function negInverse(n1)
	local x = 1
	for _ = 1, 5 do
		local t = (n1 * x) % B
		x = (x * ((2 - t) % B)) % B
	end
	return (B - x) % B
end

-- a * b * R^-1 mod n (R = 2^3080), for a, b < n. The products of a row are added lazily: each position collects at most
-- 2 x 140 products under 2^44 and 140 carries under 2^31, below 2^53, so every value stays an exact integer in a double
local function montmul(a, b, key)
	local n, n0 = key.limbs, key.n0
	local t = {}
	for j = 1, LIMBS + 1 do
		t[j] = 0
	end
	for i = 1, LIMBS do
		local ai = a[i]
		for j = 1, LIMBS do
			t[j] = t[j] + ai * b[j]
		end
		local m = ((t[1] % B) * n0) % B
		for j = 1, LIMBS do
			t[j] = t[j] + m * n[j]
		end
		-- t[1] is a multiple of 2^22 now: one limb down
		local carry = t[1] / B
		for j = 1, LIMBS do
			t[j] = t[j + 1]
		end
		t[1] = t[1] + carry
		t[LIMBS + 1] = 0
	end
	-- carries through, then one subtraction of n at most (the result is below 2n)
	local carry = 0
	for j = 1, LIMBS do
		local v = t[j] + carry
		carry = floor(v / B)
		t[j] = v - carry * B
	end
	t[LIMBS + 1] = nil
	if carry > 0 or atLeast(t, n) then
		subtract(t, n)
	end
	return t
end

-- the key's limbs, its -n^-1 and R^2 mod n (by 6160 doublings from 1), once per key
local function prepare(key, n)
	if key.limbs then
		return
	end
	local limbs = toLimbs(n)
	local r2 = {}
	for i = 1, LIMBS do
		r2[i] = 0
	end
	r2[1] = 1
	for _ = 1, 2 * 22 * LIMBS do
		local carry = 0
		for i = 1, LIMBS do
			local v = r2[i] * 2 + carry
			if v >= B then
				r2[i] = v - B
				carry = 1
			else
				r2[i] = v
				carry = 0
			end
		end
		if carry > 0 or atLeast(r2, limbs) then
			subtract(r2, limbs)
		end
	end
	key.limbs, key.r2, key.n0 = limbs, r2, negInverse(limbs[1])
end

-- s^65537 mod n as a byte string as long as n
local function publicOp(key, n, s)
	prepare(key, n)
	local x = montmul(toLimbs(s), key.r2, key) -- s R mod n
	local y = x
	for _ = 1, 16 do
		y = montmul(y, y, key)
	end
	y = montmul(y, x, key) -- s^65537 R mod n
	local one = {}
	for i = 1, LIMBS do
		one[i] = 0
	end
	one[1] = 1
	return toBytes(montmul(y, one, key), #n) -- out of Montgomery form
end
LunarisRsa.publicOp = publicOp

-- DigestInfo for SHA-256 (RFC 8017 9.2)
local DIGEST_INFO = hex2bin('3031300d060960864801650304020105000420')

-- true when sig is key's signature of message. key = { hex = <modulus, upper-case hex> } (decimal: the same number,
-- unused here)
function LunarisRsa.verify(key, message, sig)
	if type(key) ~= 'table' or type(key.hex) ~= 'string' or #key.hex ~= 768 or type(sig) ~= 'string' then
		return false, 'no key or no signature'
	end
	local n = key.bin
	if not n then
		n = hex2bin(key.hex)
		key.bin = n
	end
	if n:byte(#n) % 2 == 0 or n:byte(1) < 0x80 then
		return false, 'not a 3072-bit odd modulus'
	end
	if #sig ~= #n or not lessThan(sig, n) then
		return false, 'size or s >= n'
	end
	local ok, em = pcall(publicOp, key, n, sig)
	if not ok then
		return false, tostring(em)
	end
	local expected = '\0\1' .. string.rep('\255', #n - 3 - #DIGEST_INFO - 32) .. '\0' .. DIGEST_INFO .. hex2bin(g_crypt.sha256(message))
	return em == expected, 'compared ' .. #em .. ' bytes'
end
