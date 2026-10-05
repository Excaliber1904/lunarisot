local premiumCategoryName = "Premium Time"
local premiumOfferName = "Premium Time"
-- price per offer (30, 90, 180, 360 days)
local prices = { 250, 750, 1500, 3000 }

if VipPerks and VipPerks.enabled then -- TibiaOT: LunarisOT VIP (data/libs/systems/vip.lua)
	premiumCategoryName = "VIP Shop"
	premiumOfferName = "VIP"
	-- TibiaOT: VIP prices (owner decision D12, Phase 2; the same prices on the website)
	prices = { 300, 850, 1600, 3000 }
end

local premiumDescription =
	"<i>Enhance your gaming experience by gaining additional abilities and advantages:</i>\n\n&#8226; access to Premium areas\n&#8226; use Tibia's transport system (ships, carpet)\n&#8226; more spells\n&#8226; rent houses\n&#8226; found guilds\n&#8226; offline training\n&#8226; larger depots\n&#8226; and many more\n\n{usablebyallicon} valid for all characters on this account\n{activated}"

if VipPerks and VipPerks.enabled then -- TibiaOT: LunarisOT VIP (data/libs/systems/vip.lua)
	-- TibiaOT: LunarisOT's own VIP perks (data/libs/systems/vip.lua); everyone is premium already
	local vipBonusExp = VipPerks.expPercent
	local vipBonusLoot = configManager.getNumber(configKeys.VIP_BONUS_LOOT)
	local vipBonusSkill = configManager.getNumber(configKeys.VIP_BONUS_SKILL)
	local vipStayOnline = configManager.getBoolean(configKeys.VIP_STAY_ONLINE)

	premiumDescription = "<i>Everyone on " .. SERVER_NAME .. " is premium. VIP adds:</i>\n\n"
	if vipBonusExp > 0 then
		premiumDescription = premiumDescription .. "&#8226; " .. vipBonusExp .. "% more experience\n"
	end
	if VipPerks and VipPerks.exerciseSpeedPercent > 0 then
		premiumDescription = premiumDescription .. "&#8226; exercise weapons train " .. VipPerks.exerciseSpeedPercent .. "% faster\n"
	end
	if VipPerks and VipPerks.regenHealth > 0 then
		premiumDescription = premiumDescription .. string.format("&#8226; +%d health and +%d mana every %d seconds\n", VipPerks.regenHealth, VipPerks.regenMana, VipPerks.regenTicks / 1000)
	end
	-- TibiaOT (D78): the perks of VIP and Loyalty v2 (vip.lua, blessing.lua, loyalty.lua)
	if (VipPerks.critChance or 0) > 0 then
		local crit = VipPerks.critChance / 100
		premiumDescription = premiumDescription .. "&#8226; +" .. (crit == math.floor(crit) and string.format("%d", crit) or string.format("%.1f", crit)) .. "% critical hit chance\n"
	end
	if (VipPerks.familiarDamagePercent or 0) > 0 then
		premiumDescription = premiumDescription .. "&#8226; your familiar hits " .. VipPerks.familiarDamagePercent .. "% harder\n"
	end
	if Blessings and Blessings.giveFullProtection then
		premiumDescription = premiumDescription .. "&#8226; all 7 blessings from Henricus without the surcharge (after The Inquisition Quest)\n"
	end
	-- TibiaOT (D78): the engine's perks (deploy/canary/fixes g02-g05)
	if (VipPerks.proficiencyPercent or 0) > 0 then
		premiumDescription = premiumDescription .. "&#8226; +" .. VipPerks.proficiencyPercent .. "% weapon proficiency\n"
	end
	if (VipPerks.wheelCooldownPercent or 0) > 0 then
		premiumDescription = premiumDescription .. "&#8226; Gift of Life and the Avatar spells: " .. VipPerks.wheelCooldownPercent .. "% shorter cooldowns\n"
		premiumDescription = premiumDescription .. "&#8226; every imbuement pauses in protection zones\n"
		premiumDescription = premiumDescription .. "&#8226; first in the login queue when the server is full\n"
	end
	if Loyalty then
		premiumDescription = premiumDescription .. "&#8226; 1 loyalty point for every " .. Loyalty.daysPerPoint .. " days bought\n"
	end
	if VipPerks and VipPerks.houseDays > 0 then
		premiumDescription = premiumDescription .. string.format("&#8226; keep your house for %d days offline (instead of %d)\n", VipPerks.houseDays, configManager.getNumber(configKeys.HOUSE_LOSE_AFTER_INACTIVITY))
	end
	if VipPerks and #VipPerks.outfits > 0 then
		premiumDescription = premiumDescription .. "&#8226; the " .. VipPerks.outfitName .. " outfit with both addons\n"
	end
	if VipPerks and #VipPerks.mountNames > 0 then
		premiumDescription = premiumDescription .. "&#8226; the " .. table.concat(VipPerks.mountNames, ", ", 1, #VipPerks.mountNames - 1) .. " and " .. VipPerks.mountNames[#VipPerks.mountNames] .. " mounts\n"
	end
	if vipBonusSkill > 0 then
		premiumDescription = premiumDescription .. "&#8226; +" .. vipBonusSkill .. "% skill training speed\n"
	end
	if vipBonusLoot > 0 then
		premiumDescription = premiumDescription .. "&#8226; +" .. vipBonusLoot .. "% loot\n"
	end
	if vipStayOnline then
		premiumDescription = premiumDescription .. "&#8226; stay online idle without getting disconnected\n"
	end
	premiumDescription = premiumDescription .. "\nThe outfit and mounts are yours while VIP lasts.\n\n{usablebyallicon} valid for all characters on this account\n{activated}"
end

return {
	icons = { "Category_PremiumTime.png" },
	name = premiumCategoryName,
	rookgaard = true,
	state = GameStore.States.STATE_NONE,
	offers = {
		{
			icons = { "Premium_Time_30.png" },
			name = string.format("30 Days of %s", premiumOfferName),
			price = prices[1],
			id = 3030,
			validUntil = 30,
			description = premiumDescription,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
		{
			icons = { "Premium_Time_90.png" },
			name = string.format("90 Days of %s", premiumOfferName),
			price = prices[2],
			id = 3090,
			validUntil = 90,
			description = premiumDescription,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
		{
			icons = { "Premium_Time_180.png" },
			name = string.format("180 Days of %s", premiumOfferName),
			price = prices[3],
			id = 3180,
			validUntil = 180,
			description = premiumDescription,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
		{
			icons = { "Premium_Time_360.png" },
			name = string.format("360 Days of %s", premiumOfferName),
			price = prices[4],
			id = 3360,
			validUntil = 360,
			description = premiumDescription,
			type = GameStore.OfferTypes.OFFER_TYPE_PREMIUM,
		},
	},
}
