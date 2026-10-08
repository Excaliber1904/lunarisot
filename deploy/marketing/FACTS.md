# LunarisOT Facts Sheet

Every fact our marketing texts use, with the place it comes from. Written 2026-10-03 (launch kit chat).

- **Use only these facts** in listings, Discord posts, news, social posts and the creator kit.
- **Check them** before you post anything: `tools\php\php.exe deploy\marketing\check-facts.php`
  (add `--site=http://localhost:8080` to also check the website's pages).
- **A changed rate or price** makes the check fail. Fix the text first, then this sheet.
- **A moved line** (someone edited the source) only warns: `check-facts.php --fix-lines` updates the line numbers here.

How the table works: the first column is the fact's name (the checker looks it up), the second is the value exactly as
the source has it today, the third is where it comes from (`file:line`, or `computed`, or a website page).

## Name and World

| Fact | Value | Source |
|---|---|---|
| `name.server` | LunarisOT | deploy/config-settings.lua:10 |
| `name.tagline` | Real map. Fair play. No wipes. | deploy/WEBSITE-PLAN.md:306 |
| `name.coin` | Lunari | deploy/LAUNCH-PLAN.md:60 |
| `world.type` | Optional PvP | deploy/config-settings.lua:17 |
| `world.client` | 15.11 | deploy/SERVER-INFO.md:21 |
| `world.location` | USA | deploy/config-settings.lua:14 |
| `world.save` | 06:00 US Eastern | deploy/config-settings.lua:100 |

Say it like this: "LunarisOT: the real map, Optional PvP, client 15.11. One English-speaking world, hosted in the US
(East)." Optional PvP means players can't attack each other outside arenas: **no skulls and no guild wars**.

**Always "LunarisOT", never "Lunara"** (owner, 2026-10-03: "our Server is LunarisOT"). Lunara was D1's name for
world 1; the game itself calls the world LunarisOT (`serverName`, the character list), and so do all our texts.
`check-facts.php` fails a text that says "Lunara".

## Clients

| Fact | Value | Source |
|---|---|---|
| `client.official` | Lunaris Client | website/plugins/lunaris-client/pages/downloads.php:93 |
| `client.recommended` | Lunaris Client | website/plugins/lunaris-client/pages/downloads.php:92 |
| `client.wheel` | Wheel of Destiny, Gem Atelier and Fragment Workshop | website/plugins/lunaris-client/pages/downloads.php:93 |
| `client.standard` | Standard Client | website/plugins/lunaris-client/pages/downloads.php:95 |
| `client.classic` | Classic Experience | website/plugins/lunaris-client/pages/downloads.php:95 |
| `client.pc-only` | PC clients only | website/plugins/lunaris-client/lib/Downloads.php:13 |

- **The Lunaris Client is "our official client" and the recommended one** (owner, D32 and D59, 2026-10-03): the first
  card on the Downloads page, badge "Recommended". CipSoft's 15.11 client is the **Standard Client**, badge "Classic
  Experience": never "the official client", never "recommended". `check-facts.php` fails a text that calls the
  Standard Client recommended.
- **The Wheel of Destiny** is in the Lunaris Client now, with the Gem Atelier and the Fragment Workshop (D59; the
  Downloads page lists them). It is also in the Standard Client.
- **The self-update** (the Lunaris Client updating itself) is still a todo (D44): don't promise it.
- **No phone app at the launch** (owner, D66, 2026-10-04: first "lets halt for now", then "remove the android references
  from the website for now ... They will come later"). The website names no phone app anywhere: Downloads offers the two
  PC clients only. Promise no phone app and no phone play; the website itself still works on phones.
- **Download sizes change with every build:** don't quote them in texts; link the Downloads page.

## The Launch Moment

| Fact | Value | Source |
|---|---|---|
| `launch.unix` | 1797051600 | deploy/discord.example.php:46 |
| `launch.landing` | 2026-12-12T05:00:00Z | website/plugins/lunaris-site/lib/Landing.php:28 |
| `launch.statusbar` | 2026-12-12T05:00:00Z | website/templates/tibiacom/config.ini:13 |
| `launch.founder` | 2026-12-12 00:00 | website/plugins/lunaris-payments/lib/offers.php:30 |
| `launch.hof` | 2026-12-12 00:00 | server/data/libs/systems/hall_of_fame.lua:34 |
| `launch.calendar` | 2026-12-12 00:00 | server/data/json/eventscheduler/events.json:4 |
| `launch.discord` | 1797051600 | deploy/DISCORD.md:370 |

The checker also makes sure all seven say the same moment (WEBSITE-PLAN section 8 counts five places; the Discord
guide and `discord.local.php` on the VPS hold it too).

**In each time zone our players live in** (computed with PHP's DateTimeZone, tz database 2026.1; December is winter
time everywhere on this list):

| Fact | Value | Source |
|---|---|---|
| `time.utc` | Sat 12 Dec 2026, 05:00 | computed: UTC |
| `time.us-eastern` | Sat 12 Dec 2026, 00:00 | computed: America/New_York |
| `time.us-pacific` | Fri 11 Dec 2026, 21:00 | computed: America/Los_Angeles |
| `time.brazil` | Sat 12 Dec 2026, 02:00 | computed: America/Sao_Paulo |
| `time.mexico` | Fri 11 Dec 2026, 23:00 | computed: America/Mexico_City |
| `time.poland` | Sat 12 Dec 2026, 06:00 | computed: Europe/Warsaw |
| `time.uk` | Sat 12 Dec 2026, 05:00 | computed: Europe/London |
| `time.portugal` | Sat 12 Dec 2026, 05:00 | computed: Europe/Lisbon |
| `time.germany` | Sat 12 Dec 2026, 06:00 | computed: Europe/Berlin |

Say it like this:

```
Saturday 12 December 2026, 00:00 US Eastern
= Friday 11 Dec, 21:00 US Pacific
= Friday 11 Dec, 23:00 Mexico City
= Saturday 12 Dec, 02:00 Brasília
= Saturday 12 Dec, 05:00 London and Lisbon
= Saturday 12 Dec, 06:00 Warsaw and Berlin
```

On Discord write `<t:1797051600:F>`: every reader sees it in their own time. `<t:1797051600:R>` shows "in 10 days".

**The daily server save** (06:00 US Eastern) in December: 03:00 US Pacific, 05:00 Mexico City, 08:00 Brasília,
11:00 London and Lisbon, 12:00 Warsaw and Berlin (computed the same way).

## Our Dates (Owner, D-L2 and D-L3)

| Fact | Value | Source |
|---|---|---|
| `date.announce` | Tue 3 Nov 2026, 14:00 | deploy/marketing/README.md:13 |
| `date.beta-start` | Sat 14 Nov 2026, 14:00 | deploy/marketing/README.md:14 |
| `date.beta-end` | Mon 30 Nov 2026, 06:00 | deploy/marketing/README.md:14 |
| `date.stress-start` | Fri 4 Dec 2026, 14:00 | deploy/marketing/README.md:14 |
| `date.stress-end` | Mon 7 Dec 2026, 06:00 | deploy/marketing/README.md:14 |

All US Eastern. On Discord: the announcement `<t:1793732400:F>`, the beta `<t:1794682800:F>` to `<t:1796036400:F>`,
the stress test `<t:1796410800:F>` to `<t:1796641200:F>`. The checker allows only these, the launch, the first server
save (`<t:1797073200>`) and the calendar's event times in the texts, so a mistyped timestamp fails.

## Rates

| Fact | Value | Source |
|---|---|---|
| `exp.1-8` | x50 | server/data/stages.lua:7 |
| `exp.9-50` | x80 | server/data/stages.lua:8 |
| `exp.51-100` | x60 | server/data/stages.lua:9 |
| `exp.101-150` | x40 | server/data/stages.lua:10 |
| `exp.151-200` | x30 | server/data/stages.lua:11 |
| `exp.201-300` | x15 | server/data/stages.lua:12 |
| `exp.301-400` | x12 | server/data/stages.lua:13 |
| `exp.401-500` | x8 | server/data/stages.lua:15 |
| `exp.501-600` | x5.6 | server/data/stages.lua:16 |
| `exp.601-700` | x4.8 | server/data/stages.lua:17 |
| `exp.701-800` | x4 | server/data/stages.lua:18 |
| `exp.801-900` | x3.2 | server/data/stages.lua:19 |
| `exp.901-1000` | x2.4 | server/data/stages.lua:20 |
| `exp.1001-1200` | x1.6 | server/data/stages.lua:21 |
| `exp.1201-1400` | x1.2 | server/data/stages.lua:22 |
| `exp.1401+` | x1 | server/data/stages.lua:23 |
| `skill.0-80` | x10 | server/data/stages.lua:27 |
| `skill.81-100` | x7 | server/data/stages.lua:28 |
| `skill.101-120` | x4 | server/data/stages.lua:29 |
| `skill.121+` | x2 | server/data/stages.lua:30 |
| `magic.0-80` | x10 | server/data/stages.lua:34 |
| `magic.81-100` | x7 | server/data/stages.lua:35 |
| `magic.101-120` | x4 | server/data/stages.lua:36 |
| `magic.121-130` | x3 | server/data/stages.lua:37 |
| `magic.131+` | x2 | server/data/stages.lua:38 |
| `exp.lowlevel` | +50% up to level 50 | deploy/config-settings.lua:31 |
| `rate.loot` | x1 | deploy/config-settings.lua:29 |
| `rate.spawn` | x1 | deploy/config-settings.lua:30 |
| `premium` | free for everyone | deploy/config-settings.lua:34 |
| `bless.free` | all blessings free up to level 50 | deploy/config-settings.lua:75 |
| `party` | +20% / +30% / +60% / +100% | deploy/SERVER-INFO.md:18 |
| `stamina.happy` | +50% between 42:00 and 39:00 | deploy/SERVER-INFO.md:40 |
| `loyalty.points` | 1 per 30 days of account age, +1 per 30 days of VIP bought | server/data/libs/systems/loyalty.lua:13 |
| `loyalty.max` | +50% at 24 points (Luminary of Lunaris) | server/data/libs/systems/loyalty.lua:27 |
| `house.offline` | 7 days | deploy/config-settings.lua:72 |
| `house.auction` | 3 days | deploy/config-settings.lua:68 |
| `house.rent` | every 7 days | deploy/SERVER-INFO.md:114 |
| `idle` | 15 minutes | deploy/config-settings.lua:89 |
| `spells` | learned automatically at their level | deploy/config-settings.lua:79 |
| `autoloot` | opt-in | deploy/config-settings.lua:87 |
| `prey.reroll` | 150 gold per level | deploy/config-settings.lua:93 |
| `start` | level 8 in Thais, Carlin or Venore | deploy/SERVER-INFO.md:159 |
| `vocations` | five | deploy/SERVER-INFO.md:159 |

Say it like this: "Experience x50 at levels 1-8, x80 from 9 to 50, then lower by level down to x1 from level 1401;
+50% up to level 50. Skills and magic x10 at the start, down to x2. Loot x1."
In a short line: "x80 → x1 stages, +50% up to level 50". Never "x80 server" alone (only levels 9-50 are x80).

Premium for everyone means all boats, carpets, spells and promotion. The five vocations: knight, paladin, sorcerer,
druid, monk.

## VIP, Lunari and Founder Packs

| Fact | Value | Source |
|---|---|---|
| `vip.exp` | +10% | server/data/libs/systems/vip.lua:25 |
| `vip.house` | 10 days | server/data/libs/systems/vip.lua:26 |
| `vip.exercise` | 10% faster | server/data/libs/systems/vip.lua:27 |
| `vip.regen` | +10 health, +20 mana every 3 seconds | server/data/libs/systems/vip.lua:28 |
| `vip.outfit` | Celestial Avenger | server/data/libs/systems/vip.lua:33 |
| `vip.crit` | +2.5% critical hit chance | server/data/libs/systems/vip.lua:38 |
| `vip.familiar` | +25% familiar damage | server/data/libs/systems/vip.lua:40 |
| `vip.fullprotection` | all seven blessings at Henricus, without the surcharge | deploy/SERVER-INFO.md:134 |
| `vip.proficiency` | +8% weapon proficiency experience | deploy/canary/fixes/g02-vip-proficiency.diff:11 |
| `vip.wheel` | Gift of Life and Avatar cooldowns -20% | deploy/canary/fixes/g03-vip-wheel-cooldown.diff:53 |
| `vip.imbuements` | every imbuement pauses in protection zones | deploy/canary/fixes/g04-vip-imbuements.diff:11 |
| `vip.queue` | VIP first in the login queue | deploy/canary/fixes/g05-vip-login-queue.diff:22 |
| `vip.mounts` | Dawnbringer Pegasus, Wrathfire Pegasus, Skybreaker Pegasus | server/data/libs/systems/vip.lua:35 |
| `vip.30` | 300 Lunari | website/plugins/lunaris-payments/lib/offers.php:24 |
| `vip.90` | 850 Lunari | website/plugins/lunaris-payments/lib/offers.php:25 |
| `vip.180` | 1,600 Lunari | website/plugins/lunaris-payments/lib/offers.php:26 |
| `vip.360` | 3,000 Lunari | website/plugins/lunaris-payments/lib/offers.php:27 |
| `coin.per` | $0.04 | website/plugins/lunaris-payments/lib/offers.php:17 |
| `coin.p250` | 250 Lunari for $9.99 | website/plugins/lunaris-payments/lib/offers.php:17 |
| `coin.p750` | 790 Lunari (750 + 40) for $29.99 | website/plugins/lunaris-payments/lib/offers.php:18 |
| `coin.p1500` | 1,650 Lunari (1,500 + 150) for $59.99 | website/plugins/lunaris-payments/lib/offers.php:19 |
| `coin.p3000` | 3,450 Lunari (3,000 + 450) for $119.99 | website/plugins/lunaris-payments/lib/offers.php:20 |
| `coin.p6000` | 7,200 Lunari (6,000 + 1,200) for $239.99 | website/plugins/lunaris-payments/lib/offers.php:21 |
| `founder.crescent` | $19.99: 500 Lunari, Jousting Eagle | website/plugins/lunaris-payments/lib/offers.php:32 |
| `founder.halfmoon` | $49.99: 1,300 Lunari, Jousting Eagle, Lion of War | website/plugins/lunaris-payments/lib/offers.php:34 |
| `founder.fullmoon` | $99.99: 2,700 Lunari, 30 days of VIP, Jousting Eagle, Cerberus Champion, Lion of War | website/plugins/lunaris-payments/lib/offers.php:36 |
| `founder.addons` | both addons | server/data/libs/systems/founder.lua:154 |
| `founder.refund` | refundable until the launch | setup/trust-pages.php:147 |

- **VIP's perks are the `vip.*` facts above**: since D78 (2026-10-05) also +2.5% critical hit chance, a familiar 25%
  stronger, Full Protection, and in the engine +8% weapon proficiency, Gift of Life and Avatar cooldowns -20%, every
  imbuement paused in protection zones and VIP first in the login queue, so "comfort, looks and +10% experience,
  nothing you can't earn" is no longer true (the
  owner words the new one-line description: tracker Owner to-do). VIP is for the whole account; the outfit and mounts
  are yours while VIP lasts; every 30 days of VIP bought also add 1 loyalty point, while time alone reaches every loyalty
  title too. Never call VIP "pay to win" or the opposite in a way that promises more than the list above.
- **Say it like this (owner, 2026-10-07, the VIP & Loyalty page's own words):** "VIP is optional and paid, for your
  whole account: more experience, a little extra power and comfort, and its own outfit and mounts." Short: "VIP adds
  more experience, a little extra power and comfort." Loyalty: "Every loyalty title comes with time; VIP bought only
  gets you there faster." Bigger VIP packs add more points only because they hold more days (90 days = 3 points, 360
  days = 12): no pack has a loyalty bonus of its own. `check-facts.php` fails a text that still says VIP is "comfort,
  looks and +10% experience", "nothing you can't earn", or that loyalty is never sold.
- **Founder packs are sold only until the launch** (Sat 12 Dec 2026, 00:00 US Eastern), delivered at the first login
  after it, every pack has the Founder mark ("He is a Full Moon Founder." on look), and their outfits and mounts are
  never sold or given again.
- **Prices are in US dollars.** Card and PayPal at the launch; crypto is off at the launch (D-W11: the provider's
  terms exclude US and EU buyers); Apple Pay is off.

## Moon Hunts

| Fact | Value | Source |
|---|---|---|
| `mh.hunts` | 64 | server/data/libs/systems/moon_hunts.lua:50 |
| `mh.lists` | 6: level 8, 50, 100, 200, 300, 500 | server/data/libs/systems/moon_hunts.lua:31 |
| `mh.slots` | 3 | server/data/libs/systems/moon_hunts.lua:21 |
| `mh.rest` | 20 hours | server/data/libs/systems/moon_hunts.lua:22 |
| `mh.ranks` | Wanderer 0, Tracker 50, Hunter 200, Moonhunter 500, Night Warden 1,000, Lunar Legend 2,000 | server/data/libs/systems/moon_hunts.lua:39 |
| `mh.shop` | 5,550 Moon Marks | server/data/libs/systems/moon_hunts.lua:131 |

Say it like this: "Moon Hunts: Orion the Moonhunter in the Adventurers' Guild sends you on 64 hunts in six lists,
three at a time. Finish one for experience and Moon Marks. Marks raise your hunter rank and buy outfits and mounts no
coins can buy." The shop is earned only: no gold reward, nothing sold for Lunari.

## Hall of Fame

| Fact | Value | Source |
|---|---|---|
| `hof.levels` | 100, 150, 200, 250, 300, 350, 400, 450, 500, then every 100 | server/data/libs/systems/hall_of_fame.lua:25 |
| `hof.vocations` | every 100 per vocation | server/data/libs/systems/hall_of_fame.lua:27 |
| `hof.magic` | 50, 70, 90, 100, then every 10 | server/data/libs/systems/hall_of_fame.lua:28 |
| `hof.skills` | 80, 90, 100, then every 10 | server/data/libs/systems/hall_of_fame.lua:29 |
| `hof.bestiary` | 100, 250, 500, all | server/data/libs/systems/hall_of_fame.lua:31 |
| `hof.quests` | 11 | server/data/libs/systems/hall_of_fame.lua:37 |
| `hof.bosses` | 243 (83 nemeses, 99 archfoes, 61 banes) | page /halloffame, less the release list's held bosses |
| `hof.beta` | beta firsts are emptied at the launch | server/data/libs/systems/hall_of_fame.lua:22 |

Say it like this: "The Hall of Fame keeps the first player to reach a level or a skill, defeat each of the 243
Bosstiary bosses or finish one of ten classic quests or our own The Almanac of the Dark Orders. Recognition only: no item, no power. It starts empty at the
launch."

(The release build chat, 2026-10-08; the owner: "No antirra release planned so fix it". This PC's Hall of Fame counts
every boss its server loads, the held ones too (D93 keeps them here): 244 with Antirra Grayhound, an archfoe of ours.
The players' server will not have her (D100, D101), so the fact takes the release list's held bosses off: 243, as the
release server listed them on 2026-10-08.)

## Events (the first weeks)

| Fact | Value | Source |
|---|---|---|
| `ev.launch` | LunarisOT Launch: Sat 12 Dec 00:00 to Sun 13 Dec 06:00 | server/data/json/eventscheduler/events.json:4 |
| `ev.fullmoon-dec` | Full Moon: Sat 12 Dec 06:00 to Tue 15 Dec 06:00 | server/data/json/eventscheduler/events.json:21 |
| `ev.feroxa-dec` | Feroxa: Sun 13 Dec 06:00 to Mon 14 Dec 06:00 | server/data/json/eventscheduler/events.json:38 |
| `ev.holiday` | Holiday Double XP & Skill: Wed 23 Dec 06:00 to Mon 28 Dec 06:00 | server/data/json/eventscheduler/events.json:55 |
| `ev.bestiary-jan` | Double Bestiary: Fri 1 Jan 06:00 to Mon 4 Jan 06:00 | server/data/json/eventscheduler/events.json:76 |
| `ev.respawn-jan` | Rapid Respawn: Fri 8 Jan 06:00 to Mon 11 Jan 06:00 | server/data/json/eventscheduler/events.json:98 |
| `ev.fullmoon-jan` | Full Moon: Tue 12 Jan 06:00 to Fri 15 Jan 06:00 | server/data/json/eventscheduler/events.json:118 |
| `ev.exercise-jan` | Fast Exercise: Fri 15 Jan 06:00 to Mon 18 Jan 06:00 | server/data/json/eventscheduler/events.json:152 |
| `ev.forge-jan` | Forge Time: Fri 22 Jan 06:00 to Mon 25 Jan 06:00 | server/data/json/eventscheduler/events.json:172 |
| `ev.doublexp-feb` | Double XP & Skill: Fri 5 Feb 06:00 to Mon 8 Feb 06:00 | server/data/json/eventscheduler/events.json:212 |

All times US Eastern. Holiday Double XP & Skill: +100% experience, skills twice as fast. Double XP comes about every
two months, like real Tibia (D20); the launch weekend has only the Full Moon (and Feroxa on Sunday 13 Dec). There is
no event on the weekend of 18-21 December. **Double Loot only as compensation** after a long unplanned downtime.

## Rules Players Ask About

| Fact | Value | Source |
|---|---|---|
| `rule.multiclient` | up to 2 characters online at the same time | setup/trust-pages.php:40 |
| `rule.helper.away` | attacks stop after 5 minutes away; after 15 minutes everything but exercise training | setup/trust-pages.php:37 |
| `rule.helper.never` | never walks, never attacks players, pauses in arenas | setup/trust-pages.php:38 |
| `rule.teamcheck` | say !here within 5 minutes | setup/trust-pages.php:70 |
| `rule.report` | !report from level 20, up to 5 players a day | setup/trust-pages.php:82 |
| `rule.rmt` | real-money trading bans every account involved | setup/trust-pages.php:63 |
| `rule.nowipe` | We never wipe characters after the launch. The beta before the launch may be reset. | setup/trust-pages.php:126 |
| `rule.refund` | unspent Lunari within 14 days | setup/trust-pages.php:143 |
| `live.bonus` | +5% | deploy/config-settings.lua:84 |
| `live.level` | 200 | server/config.lua:520 |
| `live.viewers` | 20 a stream, 2 from one internet address | server/config.lua:519 |
| `discord.high` | Saturday 12 December to Saturday 19 December 2026 | deploy/DISCORD.md:174 |
| `discord.deaths` | from level 150 | deploy/discord.example.php:29 |

- **The Helper** (Lunaris Client only): heals and cures, uses potions, runes and food, keeps haste, magic shield, a
  ring and an amulet up, changes gold, skins corpses, trains skills and magic level, and **attacks monsters only while
  the player is at the keyboard**. It never walks. Cavebots and other bots stay banned.
- **Livestreams:** a level 200+ player streams with `!livestream on`; +5% experience while streaming without a
  password; viewers log in with the e-mail `@livestream` and any word as password, **in the same client as the
  streamer**; the website's Livestreams page lists who is live. `live.level` and `live.viewers` are Canary's own
  values in `server/config.lua` (not changed by us; the VPS gets the same file's defaults).

## Never Promise (things the game does not do)

Checked against the tracker on 2026-10-03. If one of these changes, the tracker row named says so first.

| Don't say | Why | Tracker |
|---|---|---|
| Guild wars, PvP, skulls | Optional PvP: no player attacks outside arenas | D2, Blocked "Guild wars on world 1" |
| A second world, or a date for it | Planned (Open PvP) when world 1 stays above ~250 peak for 3 weeks | D2, Phase 8 |
| One account and coins across worlds | Engine-blocked today | Blocked table |
| A Lunaris Client that updates itself | Not built yet; a new version is a new download | D44 |
| Portuguese or Spanish website, support or channels | English first; PT/ES later | D4, DISCORD.md "Later" |
| Crypto or Apple Pay at the launch | Crypto off (provider terms), Apple Pay off | D-W11 |
| Double Loot weekends | Only as compensation | D20 |
| A "Founder" title in the Cyclopedia | Titles are hard-coded; the look text shows it | Blocked "Founder as a Cyclopedia title" |
| ~~Login queue priority, crit chance,~~ loot bonus for VIP | ~~Not VIP perks here~~ Not a VIP perk here (correction 2026-10-07, the website and boosts chat: since D78 VIP has +2.5% critical hit chance and the first place in the login queue, the `vip.crit` and `vip.queue` facts above; a loot bonus is still none, `VipPerks` in vip.lua) | D12, D78 |
| "Never any downtime", "100% uptime", "DDoS-proof" | No host bought yet (Phase 6) | Phase 6 |
| A fixed player count ("500 online at launch") | Nobody knows | |
| Promotion scrolls for the wheel | No source until the taint system exists | D38, D55 |
| Rewards for streamers (coins, outfits, revenue share) | Not decided; only the +5% bonus and the Content Creator role exist | D38, DISCORD.md |
| "Bots allowed" | Only our Helper, while at the keyboard | D6, D43 |
| The house level requirement | None here | SERVER-INFO.md:94 |

## Words to Use

- **LunarisOT** (one word, the server and its world), **Lunari** (the store coins), **Moon Hunts**, **Moon Marks**,
  **Hall of Fame**, **Founder Packs**, **the Lunaris Client** (our official client), **the Standard Client**.
- **Not affiliated:** where a full description is given (list descriptions, the OTLand thread, YouTube's About):
  "LunarisOT is a fan-made server, not affiliated with CipSoft GmbH." (the website's footer:
  "Not affiliated with CipSoft GmbH.", website/templates/tibiacom/index.php:293). Never "Tibia" in our names, handles
  or channel names.
