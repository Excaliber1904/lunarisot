-- Lunaris Client: the real wheel's own icons (CipSoft's art, from the Standard Client; owner D56, 2026-10-03: shipped
-- with CipSoft's permission). The build unpacks the icon strips into images/lunaris/wheel/cip (build-ltc.ps1 step 5b,
-- never into git); this file only says which icon of which strip shows what. The slice icons follow the Standard
-- Client's own slice table (client 15.11: each slice's conviction perk is an index into the medium strip, its
-- dedication an index into the small strip), turned here into a table by perk, so our server's own layout (its monk
-- spell pairs differ) always shows the right icon. Without the strips the wheel shows our own painted icons.

WheelCip = {}
local C = WheelCip
local DIR = "/images/lunaris/wheel/cip/"

C.STRIPS = {
	small = { file = DIR .. "icons-skillwheel-smallperks", cell = 16 },
	medium = { file = DIR .. "icons-skillwheel-mediumperks", cell = 30 },
	large = { file = DIR .. "icons-skillwheel-largeperks", cell = 34 },
	basic = { file = DIR .. "icons-skillwheel-basicmods", cell = 30 },
	supreme = { file = DIR .. "icons-skillwheel-suprememods", cell = 35 },
	gems = { file = DIR .. "icons-gematelier-gemvariants", cell = 32 },
	domains = { file = DIR .. "icons-gematelier-domainaffinity", cell = 26 },
}

local available
function C.available()
	if available == nil then
		available = g_resources.fileExists(DIR .. "icons-skillwheel-mediumperks.png")
	end
	return available
end

function C.file(name)
	return DIR .. name
end

-- the medium strip: a slice's full perk, by our perk key, spell name or vessel domain
local PERK = {
	manaLeech = 5, lifeLeech = 6, melee = 7, battleInstinct = 8, battleHealing = 9, distance = 15, ballisticMastery = 16,
	positionalTactics = 17, focusMastery = 23, healingLink = 28, magic = 34, runicMastery = 35, sanctuary = 41,
	guidingPresence = 42, fist = 43,
}
local VESSEL = { [0] = 37, 38, 39, 40 }
local SPELL = {
	["Fierce Berserk"] = 10, ["Intense Wound Cleansing"] = 11, ["Front Sweep"] = 12, ["Groundshaker"] = 13,
	["Chivalrous Challenge"] = 14, ["Divine Caldera"] = 18, ["Swift Foot"] = 19, ["Divine Dazzle"] = 20,
	["Strong Ethereal Spear"] = 21, ["Sharpshooter"] = 22, ["Great Fire Wave"] = 24, ["Energy Wave"] = 25,
	["Sap Strength"] = 26, ["Focus Spells"] = 27, ["Heal Friend"] = 29, ["Terra Wave"] = 30, ["Strong Ice Wave"] = 31,
	["Mass Healing"] = 32, ["Nature's Embrace"] = 33, ["Magic Shield"] = 36, ["Sweeping Takedown"] = 44,
	["Mass Spirit Mend"] = 45, ["Mystic Repulse"] = 46, ["Chained Penance"] = 47, ["Flurry of Blows"] = 48,
}
-- the large strip: the revelation perks (Gift of Life, then each vocation's red, blue and purple perk)
local REVELATION = {
	giftOfLife = 0, executionersThrow = 1, combatMastery = 2, steel = 3, divineGrenade = 4, divineEmpowerment = 5,
	light = 6, beamMastery = 7, drainBody = 8, storm = 9, blessingOfTheGrove = 10, twinBurst = 11, nature = 12,
	spiritualOutburst = 13, ascetic = 14, balance = 15,
}

local function strip(name, index)
	local s = C.STRIPS[name]
	return s.file, { x = index * s.cell, y = 0, width = s.cell, height = s.cell }
end

-- a slice's full perk (WheelView.perk): file, clip; nil when the strip has none
function C.slice(perk)
	local index
	if perk.kind == "spell" then
		index = SPELL[perk.name]
	elseif perk.kind == "vessel" then
		index = VESSEL[perk.domain]
	elseif perk.icon then
		index = PERK[perk.icon.glyph]
	end
	if index then
		return strip("medium", index)
	end
	return nil
end

-- what each point of a slice gives (its dedication: 0 hit points, 1 mana, 2 both, 3 capacity, 4 mitigation)
function C.dedication(perPoint)
	local p = perPoint or {}
	local index
	if (p.health or 0) ~= 0 and (p.mana or 0) ~= 0 then
		index = 2
	elseif (p.health or 0) ~= 0 then
		index = 0
	elseif (p.mana or 0) ~= 0 then
		index = 1
	elseif (p.capacity or 0) ~= 0 then
		index = 3
	elseif (p.mitigation or 0) ~= 0 then
		index = 4
	end
	if index then
		return strip("small", index)
	end
	return nil
end

function C.revelation(key)
	local index = REVELATION[key]
	if index then
		return strip("large", index)
	end
	return nil
end

-- a mod's icon: the basic and supreme strips are in the server's own mod order
function C.mod(id, supreme)
	return strip(supreme and "supreme" or "basic", id)
end

-- a revealed gem's picture: each vocation's own cut, by domain (green, red, blue, purple) and quality
function C.gem(vocation, domain, quality)
	return strip("gems", (math.max(1, math.min(5, vocation)) - 1) * 12 + domain * 3 + quality)
end

function C.domain(domain)
	return strip("domains", domain)
end

-- shows a strip icon on a widget (smooth when it is drawn at another size than its own)
function C.show(widget, file, clip, size)
	widget:setImageSmooth(size ~= nil and size ~= clip.width)
	widget:setImageSource(file)
	widget:setImageClip(clip)
	if size then
		widget:setSize({ width = size, height = size })
	end
	widget:setVisible(true)
end
