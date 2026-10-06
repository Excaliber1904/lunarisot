-- LunarisOT (engine chat J, 2026-10-05): the Resting Areas (owner D45, D83). TibiaWiki "Resting Area" (oldid 989399 of
-- 2023-01-13): "Resting Areas can be found inside Depots (except in Krailos, Feyrist and Bounac), Temples, all rentable
-- buildings, and the Adventurers' Guild." The engine (j04, Player::isInRestingArea) counts a protection-zone square of a
-- house or guildhall (its own house flag) or one of these squares: the walkable protection zone of every depot room (from
-- its lockers), temple and the Adventurers' Guild, found on the loaded map by deploy/tests/j04_resting_scan.lua and
-- written here by deploy/tests/j04_resting_make.php (the rectangles may also take in walls, houses and ground outside
-- the protection zone, which count by their own rules; never another place's walkable protection zone). Krailos and
-- Feyrist have none (their temple positions lie in a depot room and an open village); Gnomebase Alpha only its depot
-- room. Generated: do not edit by hand; after a map change run the scan and the generator again (headers of both).
local AREAS = {
	-- temple Dawnport Tutorial, 28 squares
	{ 32068, 31899, 32075, 31902, 6 },
	-- temple Dawnport, 241 squares
	{ 32048, 31877, 32074, 31880, 6 },
	{ 32053, 31881, 32061, 31895, 6 },
	{ 32067, 31881, 32075, 31895, 6 },
	{ 32063, 31889, 32066, 31894, 6 },
	{ 32062, 31890, 32062, 31894, 6 },
	-- temple Rookgaard, 52 squares
	{ 32093, 32216, 32101, 32222, 7 },
	-- temple Ab'Dendriel, 85 squares
	{ 32730, 31629, 32733, 31629, 7 },
	{ 32729, 31630, 32734, 31639, 7 },
	{ 32735, 31632, 32736, 31637, 7 },
	{ 32718, 31633, 32728, 31637, 7 },
	-- temple Carlin, 60 squares
	{ 32359, 31777, 32363, 31787, 7 },
	{ 32358, 31778, 32358, 31786, 7 },
	{ 32357, 31779, 32357, 31785, 7 },
	-- temple Kazordoon, 141 squares
	{ 32661, 31920, 32662, 31925, 11 },
	{ 32643, 31921, 32660, 31929, 11 },
	{ 32642, 31922, 32642, 31929, 11 },
	-- temple Thais, 181 squares
	{ 32367, 32231, 32380, 32248, 7 },
	{ 32364, 32232, 32366, 32243, 7 },
	{ 32358, 32239, 32363, 32243, 7 },
	-- temple Venore, 90 squares
	{ 32954, 32072, 32963, 32081, 7 },
	{ 32953, 32075, 32953, 32081, 7 },
	-- temple Ankrahmun, 128 squares
	{ 33189, 32844, 33201, 32857, 8 },
	{ 33188, 32845, 33188, 32856, 8 },
	-- temple Edron, 181 squares
	{ 33210, 31804, 33225, 31819, 8 },
	{ 33209, 31807, 33209, 31819, 8 },
	{ 33208, 31810, 33208, 31818, 8 },
	-- temple Farmine, 145 squares
	{ 33028, 31514, 33032, 31528, 11 },
	{ 33026, 31515, 33027, 31530, 11 },
	{ 33025, 31516, 33025, 31529, 11 },
	{ 33019, 31520, 33024, 31531, 11 },
	{ 33018, 31521, 33018, 31523, 11 },
	-- temple Darashia, 53 squares
	{ 33211, 32450, 33217, 32457, 1 },
	{ 33210, 32451, 33210, 32453, 1 },
	-- temple Liberty Bay, 94 squares
	{ 32317, 32817, 32322, 32830, 7 },
	{ 32313, 32818, 32316, 32830, 7 },
	{ 32312, 32823, 32312, 32823, 7 },
	-- temple Port Hope, 89 squares
	{ 32591, 32740, 32599, 32750, 7 },
	{ 32590, 32741, 32590, 32748, 7 },
	-- temple Svargrond, 71 squares
	{ 32210, 31128, 32217, 31138, 7 },
	{ 32209, 31131, 32209, 31135, 7 },
	{ 32208, 31132, 32208, 31135, 7 },
	-- temple Yalahar, 22 squares
	{ 32786, 31274, 32788, 31279, 7 },
	{ 32785, 31276, 32785, 31279, 7 },
	-- temple Gray Beach, 125 squares
	{ 33446, 31312, 33454, 31327, 9 },
	{ 33444, 31313, 33445, 31326, 9 },
	{ 33443, 31315, 33443, 31323, 9 },
	{ 33442, 31319, 33442, 31321, 9 },
	-- temple Rathleton, 84 squares
	{ 33590, 31896, 33603, 31902, 6 },
	{ 33586, 31897, 33589, 31900, 6 },
	-- temple Roshamuul, 27 squares
	{ 33512, 32361, 33517, 32366, 6 },
	{ 33511, 32362, 33511, 32364, 6 },
	{ 33509, 32363, 33510, 32363, 6 },
	-- temple Issavi, 71 squares
	{ 33916, 31474, 33926, 31481, 5 },
	-- temple Bounac, 16 squares
	{ 32424, 32444, 32425, 32449, 7 },
	{ 32422, 32448, 32423, 32449, 7 },
	{ 32421, 32449, 32421, 32449, 7 },
	-- temple Gnomprona, 34 squares
	{ 33515, 32854, 33520, 32859, 14 },
	{ 33514, 32856, 33514, 32857, 14 },
	-- temple Silvertides, 53 squares
	{ 33781, 32837, 33782, 32841, 7 },
	{ 33773, 32838, 33780, 32846, 7 },
	-- the Adventurers' Guild, 177 squares
	{ 32196, 32292, 32211, 32306, 6 },
	{ 32195, 32293, 32195, 32300, 6 },
	{ 32190, 32296, 32194, 32297, 6 },
	-- depot Rookgaard (the nearest temple's town), 54 squares
	{ 32052, 32366, 32063, 32370, 6 },
	{ 32051, 32367, 32051, 32370, 6 },
	{ 32050, 32368, 32050, 32369, 6 },
	-- depot Svargrond (the nearest temple's town), 122 squares
	{ 32253, 31138, 32275, 31145, 6 },
	-- depot Svargrond (the nearest temple's town), 126 squares
	{ 32253, 31138, 32276, 31145, 7 },
	-- depot Carlin (the nearest temple's town), 106 squares
	{ 32326, 31775, 32343, 31785, 8 },
	-- depot Liberty Bay (the nearest temple's town), 137 squares
	{ 32336, 32831, 32341, 32848, 6 },
	{ 32327, 32832, 32335, 32848, 6 },
	-- depot Liberty Bay (the nearest temple's town), 117 squares
	{ 32327, 32832, 32334, 32838, 7 },
	{ 32335, 32835, 32341, 32848, 7 },
	{ 32334, 32839, 32334, 32847, 7 },
	{ 32332, 32841, 32333, 32847, 7 },
	-- depot Carlin (the nearest temple's town), 42 squares
	{ 32332, 31778, 32338, 31785, 5 },
	-- depot Carlin (the nearest temple's town), 49 squares
	{ 32332, 31778, 32338, 31785, 6 },
	{ 32330, 31780, 32331, 31783, 6 },
	-- depot Carlin (the nearest temple's town), 104 squares
	{ 32332, 31778, 32339, 31787, 7 },
	{ 32329, 31779, 32331, 31786, 7 },
	{ 32324, 31782, 32328, 31787, 7 },
	-- depot Thais (the nearest temple's town), 137 squares
	{ 32341, 32222, 32359, 32234, 8 },
	-- depot Thais (the nearest temple's town), 72 squares
	{ 32344, 32219, 32354, 32231, 5 },
	-- depot Thais (the nearest temple's town), 70 squares
	{ 32344, 32219, 32354, 32231, 6 },
	-- depot Thais (the nearest temple's town), 114 squares
	{ 32344, 32218, 32348, 32231, 7 },
	{ 32343, 32219, 32343, 32226, 7 },
	{ 32342, 32220, 32342, 32226, 7 },
	{ 32341, 32221, 32350, 32227, 7 },
	{ 32352, 32226, 32354, 32230, 7 },
	{ 32349, 32228, 32351, 32231, 7 },
	-- depot Port Hope (the nearest temple's town), 48 squares
	{ 32620, 32737, 32625, 32748, 7 },
	-- depot Port Hope (the nearest temple's town), 48 squares
	{ 32629, 32737, 32634, 32748, 7 },
	-- depot Kazordoon (the nearest temple's town), 268 squares
	{ 32653, 31899, 32664, 31920, 8 },
	{ 32647, 31904, 32652, 31920, 8 },
	{ 32645, 31907, 32646, 31919, 8 },
	-- depot Ab'Dendriel (the nearest temple's town), 23 squares
	{ 32679, 31683, 32682, 31690, 3 },
	-- depot Ab'Dendriel (the nearest temple's town), 23 squares
	{ 32679, 31683, 32682, 31690, 4 },
	-- depot Ab'Dendriel (the nearest temple's town), 23 squares
	{ 32679, 31683, 32682, 31690, 5 },
	-- depot Ab'Dendriel (the nearest temple's town), 23 squares
	{ 32679, 31683, 32682, 31690, 6 },
	-- depot Ab'Dendriel (the nearest temple's town), 30 squares
	{ 32679, 31683, 32683, 31690, 7 },
	-- depot Ab'Dendriel (the nearest temple's town), 30 squares
	{ 32679, 31683, 32684, 31689, 8 },
	-- depot Yalahar (the nearest temple's town), 111 squares
	{ 32777, 31244, 32796, 31251, 6 },
	-- depot Yalahar (the nearest temple's town), 113 squares
	{ 32777, 31244, 32796, 31251, 7 },
	-- depot Gnomebase Alpha, 283 squares (Gnomebase Alpha outside its depot room left out)
	{ 32822, 31745, 32822, 31749, 10 },
	{ 32820, 31750, 32823, 31769, 10 },
	{ 32829, 31750, 32834, 31770, 10 },
	{ 32817, 31751, 32828, 31774, 10 },
	{ 32816, 31752, 32816, 31756, 10 },
	{ 32813, 31753, 32815, 31755, 10 },
	{ 32811, 31754, 32812, 31756, 10 },
	-- depot Venore (the nearest temple's town), 177 squares
	{ 32915, 32069, 32930, 32073, 7 },
	{ 32908, 32072, 32913, 32073, 7 },
	{ 32907, 32073, 32907, 32073, 7 },
	{ 32908, 32074, 32916, 32074, 7 },
	{ 32921, 32074, 32932, 32081, 7 },
	{ 32909, 32075, 32917, 32081, 7 },
	{ 32918, 32077, 32920, 32081, 7 },
	-- depot Venore (the nearest temple's town), 89 squares
	{ 33014, 32046, 33022, 32060, 7 },
	-- depot Farmine (the nearest temple's town), 157 squares
	{ 33025, 31444, 33033, 31461, 11 },
	{ 33023, 31445, 33024, 31459, 11 },
	{ 33022, 31446, 33022, 31459, 11 },
	{ 33020, 31449, 33021, 31459, 11 },
	{ 33019, 31458, 33019, 31459, 11 },
	-- depot Ankrahmun (the nearest temple's town), 117 squares
	{ 33121, 32837, 33132, 32850, 7 },
	{ 33120, 32845, 33120, 32848, 7 },
	-- depot Ankrahmun (the nearest temple's town), 222 squares
	{ 33118, 32835, 33135, 32852, 6 },
	-- depot Ankrahmun (the nearest temple's town), 126 squares
	{ 33120, 32837, 33133, 32850, 5 },
	-- depot Edron (the nearest temple's town), 229 squares
	{ 33161, 31796, 33175, 31814, 8 },
	-- depot Edron (the nearest temple's town), 95 squares
	{ 33163, 31803, 33173, 31813, 10 },
	-- depot Edron (the nearest temple's town), 95 squares
	{ 33163, 31803, 33173, 31813, 9 },
	-- depot Darashia (the nearest temple's town), 152 squares
	{ 33213, 32455, 33223, 32465, 8 },
	{ 33205, 32456, 33212, 32465, 8 },
	-- depot Gray Beach (the nearest temple's town), 167 squares
	{ 33452, 31308, 33453, 31324, 8 },
	{ 33451, 31309, 33451, 31325, 8 },
	{ 33442, 31310, 33450, 31327, 8 },
	{ 33440, 31312, 33441, 31322, 8 },
	-- depot Roshamuul (the nearest temple's town), 169 squares
	{ 33556, 32373, 33561, 32388, 6 },
	{ 33545, 32374, 33555, 32389, 6 },
	-- depot Rathleton (the nearest temple's town), 235 squares
	{ 33618, 31890, 33648, 31899, 7 },
	-- depot Moonfall (the nearest temple's town), 51 squares
	{ 33793, 32746, 33800, 32757, 4 },
	-- depot Moonfall (the nearest temple's town), 50 squares
	{ 33798, 32748, 33806, 32757, 3 },
	-- depot Issavi (the nearest temple's town), 91 squares
	{ 33916, 31475, 33926, 31485, 7 },
}

local started = os.clock()
local zone = Zone("resting-area")
for _, area in ipairs(AREAS) do
	zone:addArea(Position(area[1], area[2], area[5]), Position(area[3], area[4], area[5]))
end
logger.info("[RestingAreas] {} areas in {} ms", #AREAS, math.floor((os.clock() - started) * 1000))
