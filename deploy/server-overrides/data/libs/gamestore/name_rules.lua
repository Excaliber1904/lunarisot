-- TibiaOT: the website's name rules in the game (owner, 2026-10-04, D76/D77: the Store's Name Change, namelock renames
-- and hireling names refuse what the website refuses). A port, step by step, of
-- website/plugins/lunaris-site/lib/NameFilter.php (its header explains the rules); the lists come from it through
-- tools/name-rules-lua.php (name_rules_lists.lua, never edited by hand). Pure Lua (LuaJIT, Lua 5.1 rules), no engine
-- calls, so deploy/tests/p5_name_rules_game.php can run it outside the server and compare every answer with the website.
--
--   local NameRules = dofile(".../name_rules.lua").new(dofile(".../name_rules_lists.lua"))
--   NameRules:check(name)  -- nil, or the message: STAFF_MESSAGE (a staff-like name) or VULGAR_MESSAGE
--   NameRules:staff(name), NameRules:vulgar(name)

local NameRules = {}
NameRules.__index = NameRules

local function set(list)
	local result = {}
	for _, value in ipairs(list) do
		result[value] = true
	end
	return result
end

-- a doubled letter once (PHP: preg_replace('/([a-z])\1+/', '$1'); our texts hold letters only here)
local function merge(text)
	local out, last = {}, nil
	for char in text:gmatch(".") do
		if char ~= last then
			out[#out + 1] = char
			last = char
		end
	end
	return table.concat(out)
end

-- l and i as one letter (after the doubled letters are merged, on the names and the lists alike)
local function look(text, l)
	if l then
		return (text:gsub("l", "i"))
	end
	return text
end

local function words(text)
	local result = {}
	for word in text:gmatch("[^ ]+") do
		result[#result + 1] = word
	end
	return result
end

local function startsWith(text, prefix)
	return text:sub(1, #prefix) == prefix
end

local function endsWith(text, suffix)
	return #text >= #suffix and text:sub(-#suffix) == suffix
end

local function contains(text, part)
	return text:find(part, 1, true) ~= nil
end

-- one plain word with the letters that sound alike as one, and a doubled letter once. PHP's strtr replaces in one pass;
-- here ph and ck can't make each other, and the single letters are one pass of gsub with a table, so the result is the same
local function fold(word, q)
	word = word:gsub("ph", "f"):gsub("ck", "k")
	word = word:gsub("[qcxyv]", { q = q, c = "k", x = "ks", y = "i", v = "u" })
	return merge(word)
end

function NameRules.new(lists)
	local self = setmetatable({ lists = lists }, NameRules)
	self.STAFF_MESSAGE = lists.STAFF_MESSAGE
	self.VULGAR_MESSAGE = lists.VULGAR_MESSAGE
	self.staffAllowed = set(lists.STAFF_ALLOWED)
	self.allowed = set(lists.ALLOWED)
	self.rawWord = set(lists.RAW_WORD)
	self.endings = set(lists.ENDINGS)

	-- the staff lists read like the names: doubled letters once; in the second reading, l as i
	self.staffLists = {}
	for index, l in ipairs({ false, true }) do
		local function read(list)
			local result = {}
			for i, value in ipairs(list) do
				result[i] = look(merge(value), l)
			end
			return result
		end
		self.staffLists[index] = {
			word = set(read(lists.STAFF)),
			start = read(lists.STAFF_START),
			ending = read(lists.STAFF_END),
			inside = read(lists.STAFF_INSIDE),
			joined = read(lists.STAFF_JOINED),
		}
	end

	-- the vulgar roots folded like the names (always with q read as k, as the website does), then per reading l as i
	self.rules = {}
	for index, l in ipairs({ false, true }) do
		local function roots(...)
			local result = {}
			for _, list in ipairs({ ... }) do
				for _, root in ipairs(list) do
					result[#result + 1] = { text = look(fold(root, "k"), l), notBefore = lists.NOT_BEFORE[root] }
				end
			end
			return result
		end
		self.rules[index] = {
			any = roots(lists.ANY),
			word = roots(lists.WORD),
			start = roots(lists.START, lists.EDGE),
			ending = roots(lists.END, lists.EDGE),
		}
	end
	return self
end

-- lower case, digits read as letters, every other sign a space (PHP: strtolower, strtr with DIGITS, [^a-z]+ to " ", trim)
function NameRules:plain(text)
	text = text:lower():gsub(".", self.lists.DIGITS)
	text = text:gsub("[^a-z]+", " ")
	return (text:gsub("^ +", ""):gsub(" +$", ""))
end

-- a root anywhere in the text (a regex tries every place, so every place is tried: "fukufuk" holds "fuk" not before "u")
local function anyMatch(roots, text)
	for _, root in ipairs(roots) do
		local from = 1
		while true do
			local at = text:find(root.text, from, true)
			if not at then
				break
			end
			if not root.notBefore or text:sub(at + #root.text, at + #root.text) ~= root.notBefore then
				return true
			end
			from = at + 1
		end
	end
	return false
end

-- the whole word is a root, also with one of the endings (s, es, er, ers, ed, ing)
local function wordMatch(roots, endings, word)
	for _, root in ipairs(roots) do
		if startsWith(word, root.text) then
			local rest = word:sub(#root.text + 1)
			if (not root.notBefore or rest:sub(1, 1) ~= root.notBefore) and endings[rest] then
				return true
			end
		end
	end
	return false
end

local function startMatch(roots, word)
	for _, root in ipairs(roots) do
		if startsWith(word, root.text) and (not root.notBefore or word:sub(#root.text + 1, #root.text + 1) ~= root.notBefore) then
			return true
		end
	end
	return false
end

local function endMatch(roots, word)
	for _, root in ipairs(roots) do
		if endsWith(word, root.text) then
			return true
		end
	end
	return false
end

function NameRules:staff(name)
	local list = {}
	for _, word in ipairs(words(self:plain(name))) do
		if not self.staffAllowed[word] then
			list[#list + 1] = merge(word)
		end
	end
	if #list == 0 then
		return false
	end
	local joined = merge(table.concat(list))
	for index, l in ipairs({ false, true }) do
		local lists = self.staffLists[index]
		for _, rn in ipairs({ false, true }) do
			local function read(text)
				text = look(text, l)
				if rn then
					text = text:gsub("rn", "m")
				end
				return text
			end
			for _, value in ipairs(list) do
				local word = read(value)
				if lists.word[word] then
					return true
				end
				for _, start in ipairs(lists.start) do
					if startsWith(word, start) then
						return true
					end
				end
				for _, ending in ipairs(lists.ending) do
					if endsWith(word, ending) then
						return true
					end
				end
				for _, inside in ipairs(lists.inside) do
					if contains(word, inside) then
						return true
					end
				end
			end
			local all = read(joined)
			if #list > 1 and lists.word[all] then
				return true
			end
			for _, title in ipairs(lists.joined) do
				if contains(all, title) then
					return true
				end
			end
		end
	end
	return false
end

function NameRules:vulgar(name)
	local plainWords = words(self:plain(name))
	for _, l in ipairs({ false, true }) do
		local raw = {}
		for i, word in ipairs(plainWords) do
			raw[i] = look(word, l)
			if self.rawWord[raw[i]] then
				return true
			end
		end
		local joined = table.concat(raw)
		for _, root in ipairs(self.lists.RAW_ANY) do
			if contains(joined, root) then
				return true
			end
		end
	end
	local kept = {}
	for _, word in ipairs(plainWords) do
		if not self.allowed[word] then
			kept[#kept + 1] = word
		end
	end
	if #kept == 0 then
		return false
	end
	for _, reading in ipairs({ { "k", false }, { "g", false }, { "k", true } }) do
		local q, l = reading[1], reading[2]
		local rules = self.rules[l and 2 or 1]
		local folded, readWords = {}, {}
		for i, word in ipairs(kept) do
			folded[i] = fold(word, q)
			readWords[i] = look(folded[i], l)
		end
		local joined = look(merge(table.concat(folded)), l)
		if anyMatch(rules.any, joined) then
			return true
		end
		if #readWords > 1 then
			readWords[#readWords + 1] = joined
		end
		for _, word in ipairs(readWords) do
			if wordMatch(rules.word, self.endings, word) or startMatch(rules.start, word) or endMatch(rules.ending, word) then
				return true
			end
		end
	end
	return false
end

-- the message for a refused name, or nil when the name may be used (the website: NameFilter::check)
function NameRules:check(name)
	if self:staff(name) then
		return self.STAFF_MESSAGE
	end
	if self:vulgar(name) then
		return self.VULGAR_MESSAGE
	end
	return nil
end

return NameRules
