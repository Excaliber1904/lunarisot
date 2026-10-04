-- Helpers for the Wheel of Destiny tests (D52): reading Canary's C++ source and running the wheel's own functions.
-- The wheel's values sit in C++ (io_wheel.cpp, player_wheel.cpp, wheel_gems.cpp). Instead of typing them, the tests
-- translate the functions that hold them into Lua and run them with stand-ins. The translator covers exactly what those
-- functions use: if / else if / else, for loops (a range or a list), switch with case labels, return, declarations,
-- assignments (=, +=, -=), calls, enum references (as strings, or numbers for the point and stage enums), casts and
-- std::round, the ternary operator, and C++'s float arithmetic for "<integer> * gradeMultiplier" (a float product).
-- Anything else makes the translated chunk fail to load, so a change in the source is noticed, never guessed.
local W = {}

function W.readFile(path)
	local file = io.open(path, "rb")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

function W.listFiles(dir, pattern)
	local files = {}
	local pipe = io.popen('dir /b /o:n "' .. dir:gsub("/", "\\") .. "\\" .. (pattern or "*") .. '" 2>nul')
	for line in pipe:lines() do
		files[#files + 1] = line
	end
	pipe:close()
	return files
end

-- the end of a string or char literal starting at i (the quote)
local function skipString(src, i)
	local quote = src:sub(i, i)
	local j = i + 1
	while j <= #src do
		local c = src:sub(j, j)
		if c == "\\" then
			j = j + 2
		elseif c == quote then
			return j
		else
			j = j + 1
		end
	end
	return #src
end

-- the source without comments (strings kept as they are)
function W.stripComments(src)
	local out, i, n = {}, 1, #src
	while i <= n do
		local c = src:sub(i, i)
		local two = src:sub(i, i + 1)
		if c == '"' or c == "'" then
			local j = skipString(src, i)
			out[#out + 1] = src:sub(i, j)
			i = j + 1
		elseif two == "//" then
			i = (src:find("\n", i, true) or n + 1)
		elseif two == "/*" then
			local j = src:find("*/", i + 2, true) or n - 1
			out[#out + 1] = " "
			i = j + 2
		else
			out[#out + 1] = c
			i = i + 1
		end
	end
	return table.concat(out)
end

-- the matching closing brace of the brace at i
local function matchBrace(src, i)
	local depth = 0
	while i <= #src do
		local c = src:sub(i, i)
		if c == '"' or c == "'" then
			i = skipString(src, i)
		elseif c == "{" then
			depth = depth + 1
		elseif c == "}" then
			depth = depth - 1
			if depth == 0 then
				return i
			end
		end
		i = i + 1
	end
	error("unbalanced braces")
end

-- the body of a function (inside its outer braces); signature: the text its definition starts with
function W.body(src, signature)
	local s = src:find(signature, 1, true)
	assert(s, "not in the source: " .. signature)
	local open = src:find("{", s, true)
	local close = matchBrace(src, open)
	return src:sub(open + 1, close - 1)
end

-- the text between "<marker>" and the "}" that closes the "{" after it (an initializer list or an enum)
function W.braced(src, marker)
	local s = src:find(marker, 1, true)
	assert(s, "not in the source: " .. marker)
	local open = src:find("{", s, true)
	return src:sub(open + 1, matchBrace(src, open) - 1)
end

-- an if / else if / else chain that starts at position s (its "if"), as text: for a chain inside a longer function that
-- the translator cannot take as a whole
function W.ifChain(src, s)
	local i = s
	while true do
		local close = matchBrace(src, src:find("{", i, true))
		local nextElse = src:match("^%s*()else", close + 1)
		if not nextElse then
			return src:sub(s, close)
		end
		i = nextElse
	end
end

-- an enum's names and values (implicit values count on from the last one)
function W.enum(src, name)
	local inner = W.braced(src, "enum class " .. name)
	local values, order, nextValue = {}, {}, 0
	for entry in (inner .. ","):gmatch("([^,]+),") do
		entry = entry:gsub("^%s+", ""):gsub("%s+$", "")
		if entry ~= "" then
			local key, value = entry:match("^([%w_]+)%s*=%s*(%-?%d+)$")
			key = key or entry:match("^([%w_]+)$")
			assert(key, name .. ": cannot read the entry " .. entry)
			if value then
				nextValue = tonumber(value)
			end
			values[key] = nextValue
			order[#order + 1] = key
			nextValue = nextValue + 1
		end
	end
	return values, order
end

-- the enum names listed in an initializer ("Enum_t::A, Enum_t::B, ...")
function W.enumList(src, marker, enumName)
	local list = {}
	for name in W.braced(src, marker):gmatch(enumName .. "::([%w_]+)") do
		list[#list + 1] = name
	end
	return list
end

-- ------------------------------------------------------------------------------------------- the arithmetic
-- C++'s float: a double rounded to the nearest float (24-bit significand, ties to even)
function W.f32(x)
	if x == 0 or x ~= x or x == math.huge or x == -math.huge then
		return x
	end
	local m, e = math.frexp(x)
	local scaled = m * 16777216
	local r = math.floor(scaled + 0.5)
	if r - scaled == 0.5 and r % 2 == 1 then
		r = r - 1
	end
	return math.ldexp(r, e - 24)
end
-- an integer times a float in C++: the product as a float
function W.f32mul(a, b)
	return W.f32(W.f32(a) * b)
end
-- a float or double turned into an int: towards zero
function W.itrunc(x)
	if x >= 0 then
		return math.floor(x)
	end
	return math.ceil(x)
end
-- std::round: halves away from zero
function W.cround(x)
	if x >= 0 then
		return math.floor(x + 0.5)
	end
	return -math.floor(-x + 0.5)
end

-- ------------------------------------------------------------------------------------------- the translator
local TYPES = { auto = true, float = true, double = true, int = true, bool = true, uint8_t = true, uint16_t = true, int32_t = true, uint32_t = true }
local INT_CASTS = { int = true, uint8_t = true, uint16_t = true, int32_t = true, uint32_t = true, int8_t = true }

-- items: statements, block openings (with their header), block closings and case labels
local function items(body)
	local list, buf, depth, i, n = {}, {}, 0, 1, #body
	local function pending()
		return (table.concat(buf):gsub("^%s+", ""))
	end
	local function flush(kind)
		local text = table.concat(buf):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
		buf = {}
		if kind == "stmt" and text == "" then
			return
		end
		list[#list + 1] = { kind = kind, text = text }
	end
	while i <= n do
		local c = body:sub(i, i)
		if c == '"' or c == "'" then
			local j = skipString(body, i)
			buf[#buf + 1] = body:sub(i, j)
			i = j + 1
		else
			if c == "(" or c == "[" then
				depth = depth + 1
			elseif c == ")" or c == "]" then
				depth = depth - 1
			end
			if depth == 0 and c == ";" then
				flush("stmt")
			elseif depth == 0 and c == "{" then
				local p = pending()
				if p:match("^return") or p:match("=%s*$") then
					-- an initializer ("return {}", "x = { ... }")
					local j = matchBrace(body, i)
					buf[#buf + 1] = body:sub(i, j)
					i = j
				else
					flush("open")
				end
			elseif depth == 0 and c == "}" then
				flush("stmt")
				list[#list + 1] = { kind = "close" }
			elseif depth == 0 and c == ":" and body:sub(i + 1, i + 1) ~= ":" and body:sub(i - 1, i - 1) ~= ":" and (pending():match("^case%s") or pending():match("^default%s*$")) then
				flush("label")
			else
				buf[#buf + 1] = c
			end
			i = i + 1
		end
	end
	flush("stmt")
	return list
end

-- numericEnums: { Enum_t = { NAME = value } } for enums used as numbers; every other Enum_t::NAME becomes "NAME"
local function makeExpr(numericEnums)
	return function(e)
		local strings = {}
		e = e:gsub('"[^"]*"', function(s)
			strings[#strings + 1] = s
			return "\1" .. #strings .. "\2"
		end)
		e = e:gsub("m_strategies%.emplace_back%(", "emplace(")
		e = e:gsub("std::make_unique<([%w_]+)>%(", 'make_unique("%1", ')
		e = e:gsub("std::make_tuple%(", "make_tuple(")
		e = e:gsub("static_cast<([%w_]+)>%(", function(t)
			if INT_CASTS[t] then
				return "itrunc("
			elseif t == "float" then
				return "f32("
			elseif t == "double" then
				return "("
			end
			error("cast to " .. t)
		end)
		e = e:gsub("std::round%(", "cround(")
		e = e:gsub("WheelGemUtils::", "")
		e = e:gsub("m_wheel%.", "")
		e = e:gsub("m_player%.", "")
		e = e:gsub("fmt::underlying(%b())", "%1")
		e = e:gsub("([%a_][%w_]*)::([%a_][%w_]*)", function(enum, name)
			local numeric = numericEnums and numericEnums[enum]
			if numeric then
				assert(numeric[name], enum .. "::" .. name .. " is unknown")
				return tostring(numeric[name])
			end
			return '"' .. name .. '"'
		end)
		e = e:gsub("(%d)[uU]%f[^%w]", "%1")
		e = e:gsub("(%d+%.%d+)f%f[^%w]", "%1")
		-- an integer times the grade multiplier (a float): a float product in C++
		e = e:gsub("%f[%w%.](%d+)%s*%*%s*gradeMultiplier", "f32mul(%1, gradeMultiplier)")
		e = e:gsub("(get%w+Value%b())%s*%*%s*gradeMultiplier", "f32mul(%1, gradeMultiplier)")
		e = e:gsub("&&", " and ")
		e = e:gsub("||", " or ")
		e = e:gsub("!=", " ~= ")
		e = e:gsub("!", " not ")
		e = e:gsub("nullptr", "nil")
		-- the ternary operator (one, at the top level of the expression)
		local cond, a, b = e:match("^(.-)%s*%?%s*(.-)%s*:%s*(.-)$")
		if cond then
			e = string.format("((%s) and (%s) or (%s))", cond, a, b)
		end
		e = e:gsub("\1(%d+)\2", function(k)
			return strings[tonumber(k)]
		end)
		return e
	end
end

-- a function body as Lua source; it errors on any construct the translator does not know
function W.translate(body, numericEnums)
	local expr = makeExpr(numericEnums)
	local list = items(W.stripComments(body))
	local out, stack, floats = {}, {}, {}
	local function statement(s)
		local r = s:match("^return%s*(.*)$")
		if r then
			if r == "{}" or r == "" then
				return "do return nil end"
			end
			return "do return " .. expr(r) .. " end"
		end
		if s == "WheelSpells::Bonus bonus" then
			return "local bonus = newBonus()"
		end
		local typ, name, value = s:gsub("^const%s+", ""):match("^([%w_]+)%s*&?%s*([%w_]+)%s*=%s*(.+)$")
		if typ and TYPES[typ] then
			if typ == "float" then
				floats[name] = true
				return "local " .. name .. " = f32(" .. expr(value) .. ")"
			end
			return "local " .. name .. " = " .. expr(value)
		end
		local lhs, op, rhs = s:match("^([%w_%.%[%]]+)%s*([%+%-])=%s*(.+)$")
		if lhs then
			return lhs .. " = " .. lhs .. " " .. op .. " (" .. expr(rhs) .. ")"
		end
		lhs, rhs = s:match("^([%w_%.%[%]]+)%s*=%s*([^=].*)$")
		if lhs then
			if floats[lhs] then
				return lhs .. " = f32(" .. expr(rhs) .. ")"
			end
			return lhs .. " = " .. expr(rhs)
		end
		assert(s:match("^[%w_%.:]+%b()$"), "a statement the translator does not know: " .. s)
		return expr(s)
	end
	local i = 1
	while i <= #list do
		local it = list[i]
		if it.kind == "open" then
			local h = it.text
			local cond = h:match("^if%s*(%b())$")
			local elseCond = h:match("^else if%s*(%b())$")
			if cond then
				out[#out + 1] = "if " .. expr(cond) .. " then"
				stack[#stack + 1] = { kind = "if" }
			elseif elseCond then
				out[#out + 1] = "elseif " .. expr(elseCond) .. " then"
			elseif h == "else" then
				out[#out + 1] = "else"
			elseif h:match("^for") then
				local var, list2 = h:match("^for%s*%(%s*const%s+[%w_:]+%s*&%s*([%w_]+)%s*:%s*(.+)%)$")
				local v, from, cmp, to = h:match("^for%s*%(%s*[%w_]+%s+([%w_]+)%s*=%s*(.-);%s*[%w_]+%s*(<=?)%s*(.-);%s*%+%+[%w_]+%s*%)$")
				if var then
					out[#out + 1] = "for _, " .. var .. " in ipairs(" .. expr(list2) .. ") do"
				elseif v then
					out[#out + 1] = "for " .. v .. " = " .. expr(from) .. ", " .. (cmp == "<" and ("(" .. expr(to) .. ") - 1") or expr(to)) .. " do"
				else
					error("a for loop the translator does not know: " .. h)
				end
				stack[#stack + 1] = { kind = "for" }
			else
				local sw = h:match("^switch%s*(%b())$")
				assert(sw, "a block the translator does not know: " .. h)
				out[#out + 1] = "do local __sw = " .. expr(sw)
				stack[#stack + 1] = { kind = "switch", opened = false }
			end
		elseif it.kind == "close" then
			local top = stack[#stack]
			local nxt = list[i + 1]
			assert(top, "a closing brace without its block")
			if top.kind == "if" and nxt and nxt.kind == "open" and (nxt.text == "else" or nxt.text:match("^else if")) then
				-- the chain goes on: no end
			else
				stack[#stack] = nil
				if top.kind == "switch" then
					out[#out + 1] = top.opened and "end end" or "end"
				else
					out[#out + 1] = "end"
				end
			end
		elseif it.kind == "label" then
			local sw = stack[#stack]
			assert(sw and sw.kind == "switch", "a case label outside a switch")
			local conds, isDefault = {}, false
			while true do
				local value = it.text:match("^case%s+(.+)$")
				if value then
					conds[#conds + 1] = "__sw == " .. expr(value)
				else
					isDefault = true
				end
				local nxt = list[i + 1]
				if nxt and nxt.kind == "label" then
					i = i + 1
					it = nxt
				else
					break
				end
			end
			if isDefault then
				out[#out + 1] = sw.opened and "else" or "if true then"
			else
				out[#out + 1] = (sw.opened and "elseif " or "if ") .. table.concat(conds, " or ") .. " then"
			end
			sw.opened = true
		else
			local s = it.text
			if s == "break" or s:match("^g_logger%(%)") then
				-- (break ends a case; log lines say nothing about values)
			else
				out[#out + 1] = statement(s)
			end
		end
		i = i + 1
	end
	assert(#stack == 0, "unclosed blocks")
	return table.concat(out, "\n")
end

-- runs translated source with an environment (the stand-ins); returns what it returns
function W.run(lua, env, name)
	local chunk, err = loadstring(lua, "=" .. (name or "translated"))
	assert(chunk, (name or "translated") .. ": " .. tostring(err) .. "\n" .. lua)
	setfenv(chunk, setmetatable(env, { __index = function(_, k)
		local v = rawget(_G, k)
		if v == nil and type(k) == "string" and not ({ ipairs = 1, pairs = 1 })[k] then
			error((name or "translated") .. ": uses " .. k .. ", which the stand-ins do not have", 2)
		end
		return v
	end }))
	return chunk()
end

-- a struct of ints (WheelSpells::Bonus): every number written into it is cut to an int, as C++ does
function W.newBonus()
	local function intStruct()
		local values = {}
		return setmetatable({}, {
			__index = function(_, k)
				return values[k] or 0
			end,
			__newindex = function(_, k, v)
				values[k] = type(v) == "number" and W.itrunc(v) or v
			end,
			__values = values,
		}), values
	end
	local increase, inc = intStruct()
	local decrease, dec = intStruct()
	local leech, lee = intStruct()
	return { increase = increase, decrease = decrease, leech = leech, raw = { increase = inc, decrease = dec, leech = lee } }
end

-- a deterministic Lua text for a value (sorted keys)
function W.serialize(value, indent)
	indent = indent or ""
	local kind = type(value)
	if kind == "number" then
		if value == math.floor(value) then
			return string.format("%d", value)
		end
		return (string.format("%.6f", value):gsub("0+$", ""))
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "string" then
		return string.format("%q", value)
	end
	local keys, n = {}, #value
	for k in pairs(value) do
		keys[#keys + 1] = k
	end
	if n > 0 and #keys == n then
		local inline, parts = true, {}
		for _, v in ipairs(value) do
			if type(v) == "table" then
				inline = false
			end
			parts[#parts + 1] = W.serialize(v, indent .. "\t")
		end
		if inline then
			return "{ " .. table.concat(parts, ", ") .. " }"
		end
		return "{\n" .. indent .. "\t" .. table.concat(parts, ",\n" .. indent .. "\t") .. ",\n" .. indent .. "}"
	end
	table.sort(keys, function(a, b)
		if type(a) == type(b) then
			return a < b
		end
		return type(a) == "number"
	end)
	local parts, inline = {}, true
	for _, k in ipairs(keys) do
		local key = type(k) == "number" and ("[" .. k .. "]") or (k:match("^[%a_][%w_]*$") and k or string.format("[%q]", k))
		local v = W.serialize(value[k], indent .. "\t")
		if type(value[k]) == "table" then
			inline = false
		end
		parts[#parts + 1] = key .. " = " .. v
	end
	if #parts == 0 then
		return "{}"
	end
	if inline and #parts <= 6 then
		return "{ " .. table.concat(parts, ", ") .. " }"
	end
	return "{\n" .. indent .. "\t" .. table.concat(parts, ",\n" .. indent .. "\t") .. ",\n" .. indent .. "}"
end

return W
