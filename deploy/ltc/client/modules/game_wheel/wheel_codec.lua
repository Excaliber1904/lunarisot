-- Lunaris Client: Wheel of Destiny build codes, our own code (wheel chat, D52). The format is the official planner's,
-- decoded and tested in deploy/WHEEL-RESEARCH.md section 4 ("Build codes"); CipSoft's compiled codec is never used.
--
--   v0 code:     <vocation letter K P S D M> "0" <base64url (no padding) of the raw DEFLATE of 48 bytes>
--   the bytes:   0-35 the 36 slices' points (byte i = our server's slot i+1), 36-47 the four vessels (Green, Red, Blue,
--                Purple) as [basic mod 1, basic mod 2, supreme mod], 0xFF for none (the quality follows the count)
--   legacy code: two letters (EK RP MS ED EM) and 48 base64 characters = the 36 slice bytes, no vessels (2023)
--   planner link: https://www.tibia.com/community/?subtopic=wheelofdestinyplanner&code=<code>
--
-- OTClient gives Lua no zlib, so the DEFLATE reader (stored, fixed and dynamic blocks; RFC 1951) and writer (fixed
-- Huffman with a small LZ77 search, as short as CipSoft's codes) are written here. Pure Lua with LuaJIT's bit library:
-- the server's tests run this file too (deploy/tests/p4_wheel_codec.lua).

WheelCodec = {}
local C = WheelCodec
local band, bor, lshift, rshift = bit.band, bit.bor, bit.lshift, bit.rshift

C.LETTERS = { "K", "P", "S", "D", "M" }
C.LEGACY = { EK = 1, RP = 2, MS = 3, ED = 4, EM = 5 }
C.PLANNER = "https://www.tibia.com/community/?subtopic=wheelofdestinyplanner&code="
C.NONE = 0xFF

-- ------------------------------------------------------------------------------------------- base64
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local VALUE = {}
for i = 1, 64 do
	VALUE[ALPHABET:sub(i, i)] = i - 1
end
VALUE["+"], VALUE["/"] = 62, 63 -- (the standard alphabet too: legacy codes and pasted variants)

function C.base64Encode(bytes)
	local out = {}
	local n = #bytes
	for i = 1, n, 3 do
		local a, b, c = bytes[i], bytes[i + 1] or 0, bytes[i + 2] or 0
		local v = bor(lshift(a, 16), lshift(b, 8), c)
		out[#out + 1] = ALPHABET:sub(rshift(v, 18) + 1, rshift(v, 18) + 1)
		out[#out + 1] = ALPHABET:sub(band(rshift(v, 12), 63) + 1, band(rshift(v, 12), 63) + 1)
		if i + 1 <= n then
			out[#out + 1] = ALPHABET:sub(band(rshift(v, 6), 63) + 1, band(rshift(v, 6), 63) + 1)
		end
		if i + 2 <= n then
			out[#out + 1] = ALPHABET:sub(band(v, 63) + 1, band(v, 63) + 1)
		end
	end
	return table.concat(out)
end

-- bytes, or nil and why
function C.base64Decode(text)
	text = text:gsub("=+$", "")
	local bytes, acc, bits = {}, 0, 0
	for i = 1, #text do
		local v = VALUE[text:sub(i, i)]
		if v == nil then
			return nil, "a sign that is not part of a code"
		end
		acc = bor(lshift(band(acc, 0xFFFF), 6), v)
		bits = bits + 6
		if bits >= 8 then
			bits = bits - 8
			bytes[#bytes + 1] = band(rshift(acc, bits), 0xFF)
		end
	end
	return bytes
end

-- ------------------------------------------------------------------------------------------- DEFLATE tables (RFC 1951)
local LENGTH_BASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LENGTH_EXTRA = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DIST_BASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DIST_EXTRA = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local CL_ORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

-- ------------------------------------------------------------------------------------------- inflate
-- a canonical Huffman table from code lengths: counts per length and the symbols in code order (as zlib's puff)
local function huffman(lengths, n)
	local count, symbol, offs = {}, {}, {}
	for len = 0, 15 do
		count[len] = 0
	end
	for s = 0, n - 1 do
		count[lengths[s] or 0] = count[lengths[s] or 0] + 1
	end
	offs[1] = 0
	for len = 1, 14 do
		offs[len + 1] = offs[len] + count[len]
	end
	for s = 0, n - 1 do
		local len = lengths[s] or 0
		if len ~= 0 then
			symbol[offs[len]] = s
			offs[len] = offs[len] + 1
		end
	end
	return { count = count, symbol = symbol }
end

local fixedLit, fixedDist
local function fixedTables()
	if not fixedLit then
		local l = {}
		for s = 0, 143 do l[s] = 8 end
		for s = 144, 255 do l[s] = 9 end
		for s = 256, 279 do l[s] = 7 end
		for s = 280, 287 do l[s] = 8 end
		fixedLit = huffman(l, 288)
		local d = {}
		for s = 0, 29 do d[s] = 5 end
		fixedDist = huffman(d, 30)
	end
	return fixedLit, fixedDist
end

-- bytes (a list) from a raw DEFLATE stream, or nil and why
function C.inflate(input)
	local pos, bitbuf, bitcnt = 1, 0, 0
	local out = {}
	local function need(n)
		while bitcnt < n do
			local byte = input[pos]
			if byte == nil then
				error("the code ends too early", 0)
			end
			pos = pos + 1
			bitbuf = bor(bitbuf, lshift(byte, bitcnt))
			bitcnt = bitcnt + 8
		end
		local v = band(bitbuf, lshift(1, n) - 1)
		bitbuf = rshift(bitbuf, n)
		bitcnt = bitcnt - n
		return v
	end
	local function decode(h)
		local code, first, index = 0, 0, 0
		for len = 1, 15 do
			code = bor(code, need(1))
			local count = h.count[len]
			if code - count < first then
				return h.symbol[index + (code - first)]
			end
			index = index + count
			first = (first + count) * 2
			code = code * 2
		end
		error("a broken code", 0)
	end
	local function codes(lit, dist)
		while true do
			local sym = decode(lit)
			if sym < 256 then
				out[#out + 1] = sym
			elseif sym == 256 then
				return
			else
				sym = sym - 257
				if sym >= 29 then
					error("a broken length", 0)
				end
				local len = LENGTH_BASE[sym + 1] + need(LENGTH_EXTRA[sym + 1])
				local dsym = decode(dist)
				if dsym >= 30 then
					error("a broken distance", 0)
				end
				local d = DIST_BASE[dsym + 1] + need(DIST_EXTRA[dsym + 1])
				if d > #out then
					error("a distance too far back", 0)
				end
				for _ = 1, len do
					out[#out + 1] = out[#out - d + 1]
				end
			end
			if #out > 4096 then
				error("too long for a wheel code", 0)
			end
		end
	end
	local ok, err = pcall(function()
		local last
		repeat
			last = need(1)
			local kind = need(2)
			if kind == 0 then
				-- stored: skip to the byte, then LEN and NLEN
				bitbuf, bitcnt = 0, 0
				local len = (input[pos] or 0) + 256 * (input[pos + 1] or 0)
				local nlen = (input[pos + 2] or 0) + 256 * (input[pos + 3] or 0)
				if band(len, 0xFFFF) ~= band(bit.bnot(nlen), 0xFFFF) then
					error("a broken stored block", 0)
				end
				pos = pos + 4
				for i = 0, len - 1 do
					local byte = input[pos + i]
					if byte == nil then
						error("the code ends too early", 0)
					end
					out[#out + 1] = byte
				end
				pos = pos + len
			elseif kind == 1 then
				local lit, dist = fixedTables()
				codes(lit, dist)
			elseif kind == 2 then
				local nlen, ndist, ncode = need(5) + 257, need(5) + 1, need(4) + 4
				local lengths = {}
				for i = 1, 19 do
					lengths[CL_ORDER[i]] = i <= ncode and need(3) or 0
				end
				local lencode = huffman(lengths, 19)
				local all, index = {}, 0
				while index < nlen + ndist do
					local sym = decode(lencode)
					if sym < 16 then
						all[index] = sym
						index = index + 1
					else
						-- 16: the last length again, 17 and 18: zeros
						local len = 0
						local rep
						if sym == 16 then
							if index == 0 then
								error("a broken table", 0)
							end
							len = all[index - 1]
							rep = 3 + need(2)
						elseif sym == 17 then
							rep = 3 + need(3)
						else
							rep = 11 + need(7)
						end
						for _ = 1, rep do
							all[index] = len
							index = index + 1
						end
					end
				end
				local litLengths, distLengths = {}, {}
				for s = 0, nlen - 1 do
					litLengths[s] = all[s]
				end
				for s = 0, ndist - 1 do
					distLengths[s] = all[nlen + s]
				end
				codes(huffman(litLengths, nlen), huffman(distLengths, ndist))
			else
				error("a broken block", 0)
			end
		until last == 1
	end)
	if not ok then
		return nil, err
	end
	return out
end

-- ------------------------------------------------------------------------------------------- deflate
-- one fixed-Huffman block with a greedy LZ77 search (the input is 48 bytes: plenty)
local function reverse(code, len)
	local r = 0
	for _ = 1, len do
		r = bor(lshift(r, 1), band(code, 1))
		code = rshift(code, 1)
	end
	return r
end

function C.deflate(bytes)
	local out, acc, nbits = {}, 0, 0
	local function put(value, n)
		acc = bor(acc, lshift(value, nbits))
		nbits = nbits + n
		while nbits >= 8 do
			out[#out + 1] = band(acc, 0xFF)
			acc = rshift(acc, 8)
			nbits = nbits - 8
		end
	end
	local function putCode(code, len)
		put(reverse(code, len), len)
	end
	local function literal(sym)
		if sym <= 143 then
			putCode(0x30 + sym, 8)
		elseif sym <= 255 then
			putCode(0x190 + sym - 144, 9)
		elseif sym <= 279 then
			putCode(sym - 256, 7)
		else
			putCode(0xC0 + sym - 280, 8)
		end
	end
	put(1, 1) -- the last block
	put(1, 2) -- fixed Huffman
	local i, n = 1, #bytes
	while i <= n do
		local bestLen, bestDist = 0, 0
		for d = 1, math.min(i - 1, 32768) do
			local len = 0
			while len < 258 and i + len <= n and bytes[i + len] == bytes[i + len - d] do
				len = len + 1
			end
			if len > bestLen then
				bestLen, bestDist = len, d
			end
		end
		if bestLen >= 3 then
			local code = 29
			for c = 1, 29 do
				if LENGTH_BASE[c] > bestLen then
					code = c - 1
					break
				end
			end
			literal(256 + code)
			put(bestLen - LENGTH_BASE[code], LENGTH_EXTRA[code])
			local dcode = 30
			for c = 1, 30 do
				if DIST_BASE[c] > bestDist then
					dcode = c - 1
					break
				end
			end
			putCode(dcode - 1, 5)
			put(bestDist - DIST_BASE[dcode], DIST_EXTRA[dcode])
			i = i + bestLen
		else
			literal(bytes[i])
			i = i + 1
		end
	end
	literal(256)
	if nbits > 0 then
		out[#out + 1] = band(acc, 0xFF)
	end
	return out
end

-- ------------------------------------------------------------------------------------------- codes
-- a wheel as a v0 code: vocation 1-5, slots[1..36], vessels[0..3] = { mod ids } or nil
function C.encode(vocation, slots, vessels)
	local bytes = {}
	for i = 1, 36 do
		bytes[i] = math.max(0, math.min(255, slots[i] or 0))
	end
	for domain = 0, 3 do
		local mods = vessels and vessels[domain] or {}
		for k = 1, 3 do
			bytes[36 + domain * 3 + k] = mods[k] ~= nil and mods[k] or C.NONE
		end
	end
	return C.LETTERS[vocation] .. "0" .. C.base64Encode(C.deflate(bytes))
end

-- a code or a planner link -> { vocation, slots[1..36], vessels[0..3] = { mod ids } or nil, legacy, short } or nil, why
C.MAX_TEXT = 512 -- (a planner link is about 130 characters: a longer text is no code)

function C.decode(text)
	text = tostring(text or "")
	-- (refused before the trim: trimming a long run of spaces or "=" costs the square of its length, and a pasted text of
	-- a few hundred thousand froze the client)
	if #text > C.MAX_TEXT then
		return nil, "This is not a wheel code."
	end
	text = text:gsub("^%s+", ""):gsub("%s+$", "")
	local fromLink = text:match("[?&]code=([%w%-_%.~]+)")
	if fromLink then
		text = fromLink
	end
	if #text < 3 then
		return nil, "This is not a wheel code."
	end
	local legacy = C.LEGACY[text:sub(1, 2):upper()]
	if legacy and #text == 50 then
		local bytes, err = C.base64Decode(text:sub(3))
		if not bytes or #bytes < 36 then
			return nil, err or "This old-style code is too short."
		end
		local slots = {}
		for i = 1, 36 do
			slots[i] = bytes[i]
		end
		return { vocation = legacy, slots = slots, vessels = {}, legacy = true }
	end
	local vocation
	for v, letter in ipairs(C.LETTERS) do
		if text:sub(1, 1):upper() == letter then
			vocation = v
		end
	end
	if not vocation then
		return nil, "The code does not start with a vocation letter (K, P, S, D or M)."
	end
	if text:sub(2, 2) ~= "0" then
		return nil, "This code is in a newer format than LunarisOT reads."
	end
	local packed, err = C.base64Decode(text:sub(3))
	if not packed then
		return nil, "This is not a wheel code (" .. err .. ")."
	end
	local bytes, why = C.inflate(packed)
	if not bytes then
		return nil, "This code is damaged (" .. why .. ")."
	end
	if #bytes < 36 then
		return nil, "This code is too short."
	end
	local slots, vessels = {}, {}
	for i = 1, 36 do
		slots[i] = bytes[i]
	end
	for domain = 0, 3 do
		local mods = {}
		for k = 1, 3 do
			local b = bytes[36 + domain * 3 + k]
			if b ~= nil and b ~= C.NONE then
				mods[k] = b
			end
		end
		-- (as the official decoder: a mod 2 without mod 1, or a supreme without both, is no gem)
		if mods[1] and (mods[2] or not mods[3]) then
			vessels[domain] = { mods[1], mods[2], mods[2] and mods[3] or nil }
		end
	end
	return { vocation = vocation, slots = slots, vessels = vessels, short = #bytes < 48 }
end

function C.link(code)
	return C.PLANNER .. code
end
