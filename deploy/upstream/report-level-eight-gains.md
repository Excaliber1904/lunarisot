# Upstream report: losing a level takes back the wrong gains at levels 8 and 9 (for the owner to post)

Written 2026-10-05 by the P0-E2 chat (owner D42: "it must not stay", report it upstream). **Not posted:** the owner posts
it if they want to (GitHub, as an issue on https://github.com/opentibiabr/canary/issues). Checked against Canary `main` on
2026-10-05: both places are still there (`src/creatures/players/player.cpp`, about lines 3787 and 4159 on `main`; 3705 and
4074 in v3.6.1). Our fix: `deploy/canary/fixes/i04-level-eight-gains.diff` (PATCHES "P0-E2's engine fixes"); our tests:
`deploy/tests/p0e2_level_eight.lua`, `lv2_death_setup.lua` + `p0e2_level_death_check.lua`.

Everything below the line is the text to paste. Title:

> Losing a level at level 8/9 takes back the wrong health, mana and capacity (removeExperience and death)

---

**Bug**

`Player::addExperience` gives levels 2-8 the no-vocation gains (5 health, 5 mana, 10 capacity) and level 9 and up the
vocation's. Taking a level away should take back the gains of the level that is lost, but:

1. `Player::removeExperience` lowers the level first and then checks it:

```cpp
while (level > 1 && experience < currLevelExp) {
	--level;
	// Player stats loss for vocations level <= 8
	if (vocation->getId() != VOCATION_NONE && level <= 8) {
```

So going from level 9 to 8 takes off only the no-vocation gains, although level 9 was gained with the vocation's.

2. `Player::death` always takes off the vocation's gains:

```cpp
while (level > 1 && experience < Player::getExpForLevel(level)) {
	--level;
	healthMax = std::max<int32_t>(0, healthMax - vocation->getHPGain());
```

So a death from level 8 to 7 takes off the vocation's gains, although level 8 was gained with the no-vocation ones.

Both leave the character's base health, mana and capacity wrong for good. A paladin (10/15/20 a level):

- level 8 (185/90/470) -> 9 by experience (195/105/490) -> 8 by `removeExperience`: **190/100/480**, should be 185/90/470;
- level 8 -> 7 by a death: **175/75/450**, should be 180/85/460.

**Steps to reproduce**

1. A level 8 paladin at the level's first experience point (185 health, 90 mana, 470 capacity).
2. `player:addExperience(Game.getExperienceForLevel(9) - player:getExperience())`: 195/105/490 (right).
3. `player:removeExperience(player:getExperience() - Game.getExperienceForLevel(8))`: 190/100/480 (wrong).
4. Or let a level 8 character die and lose a level: 175/75/450 at level 7 (wrong).

**Fix**

Take the gains of the level being lost, decided before lowering the level, in both places:

```cpp
// removeExperience
while (level > 1 && experience < currLevelExp) {
	const bool noVocationGains = vocation->getId() != VOCATION_NONE && level <= 8;
	--level;
	if (noVocationGains) {
		// the no-vocation gains, as now
	} else {
		// the vocation's gains, as now
	}
	currLevelExp = Player::getExpForLevel(level);
}

// death
while (level > 1 && experience < Player::getExpForLevel(level)) {
	const auto &gains = (vocation->getId() != VOCATION_NONE && level <= 8) ? g_vocations().getVocation(VOCATION_NONE) : vocation;
	--level;
	healthMax = std::max<int32_t>(0, healthMax - gains->getHPGain());
	manaMax = std::max<int32_t>(0, manaMax - gains->getManaGain());
	capacity = std::max<int32_t>(0, capacity - gains->getCapGain());
}
```

Tested on our server (v3.6.1 with this change): 8 -> 9 -> 8 -> 7 -> 8 by experience gives 185/90/470, 195/105/490,
185/90/470, 180/85/460, 185/90/470, and a real death from 8 to 7 saves 180/85/460.
