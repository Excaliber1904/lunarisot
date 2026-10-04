-- MADE BY deploy/ltc/uiart/render.ps1 - do not edit by hand: the pixel sizes of the framed parts at each size step
-- (data/images/lunaris/ui, data/styles/42-lunaris-ui.otui). Used by modules/client_launch/ui.lua.
LunarisUiSteps = {
	{ name = 'S', u = 1, button = 34, pill = 44, band = 38, cap = 23, cardRadius = 6, cardBorder = 1, corner = 18, badgeW = 78, badgeH = 19, track = 8, check = 18, bar = 64, icon = 20, dot = 18, row = 64 },
	{ name = 'M', u = 1.25, button = 43, pill = 55, band = 48, cap = 29, cardRadius = 8, cardBorder = 1, corner = 23, badgeW = 98, badgeH = 24, track = 10, check = 23, bar = 80, icon = 25, dot = 21, row = 80 },
	{ name = 'L', u = 1.5, button = 51, pill = 66, band = 57, cap = 34, cardRadius = 9, cardBorder = 1, corner = 27, badgeW = 117, badgeH = 29, track = 12, check = 27, bar = 96, icon = 30, dot = 23, row = 96 },
	{ name = 'XL', u = 2, button = 68, pill = 88, band = 76, cap = 46, cardRadius = 12, cardBorder = 2, corner = 36, badgeW = 156, badgeH = 38, track = 16, check = 36, bar = 128, icon = 40, dot = 28, row = 128 },
}
-- the card's shadow picture (card_shadow, framed by 64): how far it reaches past the card on each side
LunarisUiShadow = { left = 52, top = 46, right = 52, bottom = 58, border = 64 }
